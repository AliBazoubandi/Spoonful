import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/domain/services/nutrition_calculator.dart';
import 'package:spoonful/domain/services/persian_nl_parser.dart';
import 'package:spoonful/presentation/state/food_providers.dart';
import 'package:spoonful/presentation/state/meal_providers.dart';

/// Offline rule-based Persian natural-language quick-add sheet (F-12).
/// Example: «۲ قاشق برنج و ۱۰۰ گرم مرغ و ۳ عدد خرما»
class PersianNlQuickAddSheet extends ConsumerStatefulWidget {
  final int mealId;
  final String mealTitle;

  const PersianNlQuickAddSheet({
    super.key,
    required this.mealId,
    required this.mealTitle,
  });

  static Future<bool?> show(
    BuildContext context, {
    required int mealId,
    required String mealTitle,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PersianNlQuickAddSheet(
        mealId: mealId,
        mealTitle: mealTitle,
      ),
    );
  }

  @override
  ConsumerState<PersianNlQuickAddSheet> createState() =>
      _PersianNlQuickAddSheetState();
}

class _PersianNlQuickAddSheetState
    extends ConsumerState<PersianNlQuickAddSheet> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<ParsedFoodClause> _parsed = const [];
  final Map<int, FoodWithUnits> _selectedOverrides = {};
  bool _parsing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    ref.read(databaseInitProvider.future);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    if (text.trim().isEmpty) {
      setState(() {
        _selectedOverrides.clear();
        _parsed = const [];
        _parsing = false;
      });
      return;
    }
    setState(() => _parsing = true);
    _debounce = Timer(const Duration(milliseconds: 220), () async {
      await ref.read(databaseInitProvider.future);
      final repo = ref.read(foodRepositoryProvider);
      final roughClauses = PersianNlParser.parse(text, const []);
      final resolved = <ParsedFoodClause>[];
      for (final c in roughClauses) {
        final candidates = await repo.searchFoods(
          query: c.foodQuery,
          limit: 5,
        );
        final best = candidates.isNotEmpty ? candidates.first : null;
        resolved.add(
          ParsedFoodClause(
            rawText: c.rawText,
            quantity: c.quantity,
            unitType: c.unitType ?? best?.food.defaultUnitType,
            foodQuery: c.foodQuery,
            candidates: candidates,
            bestMatch: best,
          ),
        );
      }
      if (mounted) {
        setState(() {
          _selectedOverrides.clear();
          _parsed = resolved;
          _parsing = false;
        });
      }
    });
  }

  Future<void> _commit() async {
    final batch = <({
      int? foodId,
      String foodNameSnapshot,
      double quantity,
      String unitType,
      double? grams,
      double kcal,
      double protein,
      double carbs,
      double fat,
    })>[];

    for (int i = 0; i < _parsed.length; i++) {
      final clause = _parsed[i];
      final food = _selectedOverrides[i] ?? clause.bestMatch;
      if (food == null) continue;
      final unit = clause.unitType ?? food.food.defaultUnitType;
      final calc = NutritionCalculator.calculateNutrition(
        food: food,
        unitType: unit,
        quantity: clause.quantity,
      );
      batch.add((
        foodId: food.food.id,
        foodNameSnapshot: food.food.nameFa,
        quantity: clause.quantity,
        unitType: unit.name,
        grams: calc.grams,
        kcal: calc.kcal,
        protein: calc.protein,
        carbs: calc.carbs,
        fat: calc.fat,
      ));
    }

    if (batch.isEmpty) return;

    setState(() => _saving = true);
    try {
      await ref.read(mealRepositoryProvider).addMealItemsBatch(
            mealId: widget.mealId,
            items: batch,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${PersianDigits.toPersian(batch.length)} خوراکی به «${widget.mealTitle}» اضافه شد.',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final matchedCount = _parsed
        .asMap()
        .entries
        .where((e) => (_selectedOverrides[e.key] ?? e.value.bestMatch) != null)
        .length;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: EdgeInsets.only(
        left: AppDimensions.lg,
        right: AppDimensions.lg,
        top: AppDimensions.lg,
        bottom: AppDimensions.lg + bottomInset,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimensions.cardRadiusLg),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_fix_high_rounded, color: AppColors.primary),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: Text(
                    'ثبت متنی سریع در «${widget.mealTitle}»',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'کاملاً آفلاین! مثال: «۲ قاشق برنج و ۱۰۰ گرم مرغ و ۳ عدد خرما»',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppDimensions.md),
            TextField(
              controller: _controller,
              autofocus: true,
              maxLines: 3,
              minLines: 2,
              decoration: const InputDecoration(
                hintText: '۲ قاشق برنج و ۳ عدد خرما...',
              ),
              onChanged: _onChanged,
            ),
            const SizedBox(height: AppDimensions.md),
            if (_parsing)
              const Padding(
                padding: EdgeInsets.only(bottom: AppDimensions.sm),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            if (_parsed.isNotEmpty) ...[
              ..._parsed.asMap().entries.map((entry) {
                final idx = entry.key;
                final clause = entry.value;
                final chosen = _selectedOverrides[idx] ?? clause.bestMatch;
                final unit = clause.unitType ?? chosen?.food.defaultUnitType;
                final calc = (chosen != null && unit != null)
                    ? NutritionCalculator.calculateNutrition(
                        food: chosen,
                        unitType: unit,
                        quantity: clause.quantity,
                      )
                    : null;

                return Card(
                  margin: const EdgeInsets.only(bottom: AppDimensions.xs),
                  child: Padding(
                    padding: const EdgeInsets.all(AppDimensions.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                chosen != null
                                    ? '${chosen.food.emoji} ${chosen.food.nameFa} — ${PersianDigits.formatQuantity(clause.quantity)} ${unit?.labelFa ?? ''}'
                                    : 'پیدا نشد: «${clause.rawText}»',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: chosen == null
                                      ? theme.colorScheme.error
                                      : null,
                                ),
                              ),
                            ),
                            if (calc != null)
                              Text(
                                PersianDigits.formatCalories(calc.kcal, showUnit: true),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                        if (clause.candidates.length > 1) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: clause.candidates.map((cand) {
                              final isSel = chosen?.food.id == cand.food.id;
                              return ChoiceChip(
                                label: Text(
                                  cand.food.nameFa,
                                  style: const TextStyle(fontSize: 11),
                                ),
                                selected: isSel,
                                onSelected: (_) => setState(
                                  () => _selectedOverrides[idx] = cand,
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: AppDimensions.md),
            ],
            FilledButton.icon(
              onPressed: matchedCount == 0 || _saving ? null : _commit,
              icon: const Icon(Icons.check_rounded),
              label: Text(
                matchedCount > 0
                    ? 'ثبت ${PersianDigits.toPersian(matchedCount)} مورد در وعده'
                    : 'ابتدا خوراکی بنویسید',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
