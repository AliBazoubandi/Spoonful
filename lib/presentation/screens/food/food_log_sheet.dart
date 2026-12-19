import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/domain/services/nutrition_calculator.dart';
import 'package:spoonful/presentation/state/food_providers.dart';
import 'package:spoonful/presentation/state/meal_providers.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';

/// Interactive modal sheet for configuring quantity, unit, and logging a food item.
class FoodLogSheet extends ConsumerStatefulWidget {
  final FoodWithUnits food;
  final int mealId;
  final String mealTitle;
  final MealItemEntity? existingItem;

  const FoodLogSheet({
    super.key,
    required this.food,
    required this.mealId,
    required this.mealTitle,
    this.existingItem,
  });

  static Future<bool?> show(
    BuildContext context, {
    required FoodWithUnits food,
    required int mealId,
    required String mealTitle,
    MealItemEntity? existingItem,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: FoodLogSheet(
          food: food,
          mealId: mealId,
          mealTitle: mealTitle,
          existingItem: existingItem,
        ),
      ),
    );
  }

  @override
  ConsumerState<FoodLogSheet> createState() => _FoodLogSheetState();
}

class _FoodLogSheetState extends ConsumerState<FoodLogSheet> {
  late FoodUnitType _selectedUnitType;
  late List<FoodUnitType> _availableUnits;
  double? _parsedQuantity;
  late final TextEditingController _quantityController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initUnitAndQuantity();
    _quantityController = TextEditingController(
      text: _parsedQuantity != null
          ? PersianDigits.formatQuantity(_parsedQuantity!)
          : '',
    );
  }

  @override
  void didUpdateWidget(covariant FoodLogSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.food.food.id != widget.food.food.id ||
        oldWidget.existingItem?.id != widget.existingItem?.id) {
      _initUnitAndQuantity();
      _quantityController.text = _parsedQuantity != null
          ? PersianDigits.formatQuantity(_parsedQuantity!)
          : '';
    }
  }

  void _initUnitAndQuantity() {
    final available = <FoodUnitType>{};
    if (widget.food.food.nutritionBasis == NutritionBasis.per100g) {
      available.add(FoodUnitType.gram);
    }
    for (final u in widget.food.units) {
      available.add(u.unitType);
    }
    if (available.isEmpty) {
      available.add(widget.food.food.defaultUnitType);
    }

    final item = widget.existingItem;
    if (item != null) {
      _parsedQuantity = item.quantity > 0 ? item.quantity : null;
      final existingUnit = item.parsedUnitType;
      if (existingUnit != null) {
        available.add(existingUnit);
        _selectedUnitType = existingUnit;
      } else {
        _selectedUnitType = available.first;
      }
    } else {
      // Wire user's defaultSpoonKind preference when food supports that spoon unit
      final preferredSpoon = FoodUnitType.tryFromString(
        ref.read(userSettingsProvider).defaultSpoonKind,
      );
      if (preferredSpoon != null &&
          preferredSpoon.isSpoon &&
          available.contains(preferredSpoon)) {
        _selectedUnitType = preferredSpoon;
      } else {
        _selectedUnitType = available.contains(widget.food.food.defaultUnitType)
            ? widget.food.food.defaultUnitType
            : available.first;
      }
      _parsedQuantity = _selectedUnitType == FoodUnitType.gram ? 100.0 : 1.0;
      _loadLastUsageIfAny(available);
    }

    _availableUnits = available.toList();
  }

  Future<void> _loadLastUsageIfAny(Set<FoodUnitType> available) async {
    try {
      final usage = await ref
          .read(foodRepositoryProvider)
          .getFoodUsage(widget.food.food.id);
      if (!mounted || usage == null || widget.existingItem != null) return;
      if (available.contains(usage.lastUnitType) && usage.lastQuantity > 0) {
        setState(() {
          _selectedUnitType = usage.lastUnitType;
          _parsedQuantity = usage.lastQuantity;
          _quantityController.text =
              PersianDigits.formatQuantity(usage.lastQuantity);
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  bool get _hasValidQuantity => _parsedQuantity != null && _parsedQuantity! > 0;

  void _updateQuantity(double newQty) {
    if (newQty <= 0) return;
    final rounded = (newQty * 10).round() / 10.0;
    setState(() {
      _parsedQuantity = rounded;
      _quantityController.text = PersianDigits.formatQuantity(rounded);
    });
  }

  void _onTextChanged(String text) {
    final parsed = PersianDigits.parsePersianDouble(text);
    setState(() {
      _parsedQuantity = (parsed != null && parsed > 0) ? parsed : null;
    });
  }

  Future<void> _submit({bool addAnother = false}) async {
    final parsed = PersianDigits.parsePersianDouble(_quantityController.text);
    if (parsed == null || parsed <= 0) {
      setState(() => _parsedQuantity = null);
      return;
    }

    setState(() => _isLoading = true);
    final repo = ref.read(mealRepositoryProvider);

    final computed = NutritionCalculator.calculateNutrition(
      food: widget.food,
      unitType: _selectedUnitType,
      quantity: parsed,
    );

    try {
      if (widget.existingItem != null) {
        await repo.updateMealItem(
          itemId: widget.existingItem!.id,
          quantity: parsed,
          unitType: _selectedUnitType.name,
          grams: computed.grams,
          kcal: computed.kcal,
          protein: computed.protein,
          carbs: computed.carbs,
          fat: computed.fat,
        );
      } else {
        await repo.addMealItem(
          mealId: widget.mealId,
          foodId: widget.food.food.id,
          foodNameSnapshot: widget.food.food.nameFa,
          quantity: parsed,
          unitType: _selectedUnitType.name,
          grams: computed.grams,
          kcal: computed.kcal,
          protein: computed.protein,
          carbs: computed.carbs,
          fat: computed.fat,
        );
      }

      if (mounted) {
        if (addAnother) {
          final nextDefault =
              _selectedUnitType == FoodUnitType.gram ? 100.0 : 1.0;
          setState(() {
            _parsedQuantity = nextDefault;
            _quantityController.text = PersianDigits.formatQuantity(nextDefault);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('«${widget.food.food.nameFa}» ثبت شد.'),
              duration: const Duration(milliseconds: 1500),
            ),
          );
        } else {
          Navigator.of(context).pop(true);
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEditing = widget.existingItem != null;

    final effectiveQuantity = _parsedQuantity ?? 0.0;
    final isGramMode = _selectedUnitType == FoodUnitType.gram;
    final stepLarge = isGramMode ? 10.0 : 1.0;
    final stepSmall = isGramMode ? 5.0 : 0.5;
    final presets = isGramMode
        ? const [50.0, 100.0, 150.0, 200.0, 250.0]
        : const [0.5, 1.0, 1.5, 2.0, 3.0];

    // Live calculation
    final computed = NutritionCalculator.calculateNutrition(
      food: widget.food,
      unitType: _selectedUnitType,
      quantity: effectiveQuantity,
    );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: EdgeInsets.only(
        left: AppDimensions.xl,
        right: AppDimensions.xl,
        top: AppDimensions.lg,
        bottom: AppDimensions.xl + bottomInset,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXl),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.md),

            // Header: Emoji, Food Name, Category, Close
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceSubtleDark : AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  ),
                  child: Center(
                    child: Text(
                      widget.food.food.emoji,
                      style: const TextStyle(fontSize: 26),
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.food.food.nameFa,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'ثبت در وعده «${widget.mealTitle}»',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.primaryDark,
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.lg),

            // 1. Unit Picker Section
            Text(
              'انتخاب واحد مصرف:',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: AppDimensions.xs),
            Wrap(
              spacing: AppDimensions.xs,
              runSpacing: AppDimensions.xs,
              children: _availableUnits.map((u) {
                final isSelected = _selectedUnitType == u;
                return ChoiceChip(
                  label: Text(u.labelFa),
                  selected: isSelected,
                  selectedColor: AppColors.primaryLight,
                  checkmarkColor: AppColors.primaryDark,
                  onSelected: (selected) {
                    if (selected && _selectedUnitType != u) {
                      setState(() {
                        final wasGram = _selectedUnitType == FoodUnitType.gram;
                        _selectedUnitType = u;
                        final isNowGram = u == FoodUnitType.gram;
                        if (wasGram != isNowGram) {
                          final defaultQty = isNowGram ? 100.0 : 1.0;
                          _parsedQuantity = defaultQty;
                          _quantityController.text =
                              PersianDigits.formatQuantity(defaultQty);
                        }
                      });
                    }
                  },
                  labelStyle: TextStyle(
                    color: isSelected
                        ? AppColors.primaryDark
                        : (isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight),
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppDimensions.lg),

            // 2. Quantity Input Section (Steppers + Textfield)
            Text(
              AppStrings.quantity,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: AppDimensions.xs),
            Row(
              children: [
                // Decrement buttons
                _buildStepButton(
                  label: '-${PersianDigits.formatQuantity(stepLarge)}',
                  onTap: () => _updateQuantity(effectiveQuantity - stepLarge),
                ),
                const SizedBox(width: AppDimensions.xs),
                _buildStepButton(
                  label: '-${PersianDigits.formatQuantity(stepSmall)}',
                  onTap: () => _updateQuantity(effectiveQuantity - stepSmall),
                ),
                const SizedBox(width: AppDimensions.sm),

                // Center direct text input
                Expanded(
                  child: TextField(
                    controller: _quantityController,
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                    decoration: InputDecoration(
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: AppDimensions.sm,
                        horizontal: AppDimensions.xs,
                      ),
                      suffixText: _selectedUnitType.labelFa,
                    ),
                    onChanged: _onTextChanged,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),

                // Increment buttons
                _buildStepButton(
                  label: '+${PersianDigits.formatQuantity(stepSmall)}',
                  onTap: () => _updateQuantity(effectiveQuantity + stepSmall),
                ),
                const SizedBox(width: AppDimensions.xs),
                _buildStepButton(
                  label: '+${PersianDigits.formatQuantity(stepLarge)}',
                  onTap: () => _updateQuantity(effectiveQuantity + stepLarge),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),

            // Preset Chips (gram-aware or unit-aware)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: presets.map((preset) {
                  final isSelected = _parsedQuantity != null &&
                      (_parsedQuantity! - preset).abs() < 0.05;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ActionChip(
                      label: Text(PersianDigits.formatQuantity(preset)),
                      backgroundColor: isSelected
                          ? AppColors.primaryLight
                          : (isDark ? AppColors.surfaceSubtleDark : AppColors.surfaceLight),
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.primaryDark
                            : (isDark ? AppColors.borderDark : AppColors.borderLight),
                      ),
                      onPressed: () => _updateQuantity(preset),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
                        color: isSelected ? AppColors.primaryDark : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // 3. Live Nutrition Preview Card
            if (computed.warning != null) ...[
              Container(
                padding: const EdgeInsets.all(AppDimensions.sm),
                margin: const EdgeInsets.only(bottom: AppDimensions.sm),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF332A15) : AppColors.hintSoftBg,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: AppDimensions.xs),
                    Expanded(
                      child: Text(
                        computed.warning!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: isDark
                                  ? const Color(0xFFFFD54F)
                                  : const Color(0xFF8D6E00),
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Card(
              color: isDark ? AppColors.surfaceSubtleDark : AppColors.primaryLight.withValues(alpha: 0.35),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                side: BorderSide(
                  color: isDark
                      ? AppColors.borderDark
                      : AppColors.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.md),
                child: Column(
                  children: [
                    // Main Calories & Grams Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              PersianDigits.toPersian(computed.kcal.round()),
                              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.primaryDark,
                                  ),
                            ),
                            const SizedBox(width: AppDimensions.xs),
                            Text(
                              AppStrings.kcalUnit,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ],
                        ),
                        if (computed.grams != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimensions.sm,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white10 : Colors.white70,
                              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                            ),
                            child: Text(
                              'معادل ${PersianDigits.formatMacro(computed.grams!, showUnit: true)}',
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    const Divider(),
                    const SizedBox(height: AppDimensions.xs),

                    // 3 Macros row
                    Row(
                      children: [
                        Expanded(
                          child: _buildMacroBadge(
                            context,
                            label: AppStrings.protein,
                            value: computed.protein,
                            color: AppColors.protein,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.xs),
                        Expanded(
                          child: _buildMacroBadge(
                            context,
                            label: AppStrings.carbs,
                            value: computed.carbs,
                            color: AppColors.accentSaffron,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.xs),
                        Expanded(
                          child: _buildMacroBadge(
                            context,
                            label: AppStrings.fat,
                            value: computed.fat,
                            color: AppColors.accentTerracotta,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.xl),

            // 4. Action Buttons
            FilledButton(
              onPressed: !_hasValidQuantity || _isLoading ? null : () => _submit(),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : Text(
                      isEditing
                          ? 'ذخیره تغییرات'
                          : 'ثبت در «${widget.mealTitle}»',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
            if (!isEditing) ...[
              const SizedBox(height: AppDimensions.sm),
              OutlinedButton(
                onPressed: !_hasValidQuantity || _isLoading
                    ? null
                    : () => _submit(addAnother: true),
                child: const Text(AppStrings.addAnotherItem),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStepButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 42,
      height: 42,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildMacroBadge(
    BuildContext context, {
    required String label,
    required double value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.xs,
        vertical: AppDimensions.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            PersianDigits.formatMacro(value, showUnit: true),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
