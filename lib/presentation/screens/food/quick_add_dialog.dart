import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/presentation/state/meal_providers.dart';

/// Dialog allowing user to quickly log arbitrary calories without creating a full food item.
class QuickAddDialog extends ConsumerStatefulWidget {
  final int mealId;
  final String mealTitle;
  final MealItemEntity? existingItem;

  const QuickAddDialog({
    super.key,
    required this.mealId,
    required this.mealTitle,
    this.existingItem,
  });

  static Future<bool?> show(
    BuildContext context, {
    required int mealId,
    required String mealTitle,
    MealItemEntity? existingItem,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: QuickAddDialog(
          mealId: mealId,
          mealTitle: mealTitle,
          existingItem: existingItem,
        ),
      ),
    );
  }

  @override
  ConsumerState<QuickAddDialog> createState() => _QuickAddDialogState();
}

class _QuickAddDialogState extends ConsumerState<QuickAddDialog> {
  final _nameController = TextEditingController();
  final _kcalController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingItem != null) {
      final item = widget.existingItem!;
      _nameController.text = item.foodNameSnapshot;
      _kcalController.text = item.kcal > 0
          ? (item.kcal % 1 == 0 ? item.kcal.toInt().toString() : item.kcal.toString())
          : '';
      _proteinController.text = item.protein > 0
          ? (item.protein % 1 == 0 ? item.protein.toInt().toString() : item.protein.toString())
          : '';
      _carbsController.text = item.carbs > 0
          ? (item.carbs % 1 == 0 ? item.carbs.toInt().toString() : item.carbs.toString())
          : '';
      _fatController.text = item.fat > 0
          ? (item.fat % 1 == 0 ? item.fat.toInt().toString() : item.fat.toString())
          : '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _kcalController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final kcal = PersianDigits.parsePersianDouble(_kcalController.text);
    if (kcal == null || kcal <= 0) return;

    final name = _nameController.text.trim().isEmpty
        ? 'ثبت سریع'
        : _nameController.text.trim();
    final protein = PersianDigits.parsePersianDouble(_proteinController.text) ?? 0.0;
    final carbs = PersianDigits.parsePersianDouble(_carbsController.text) ?? 0.0;
    final fat = PersianDigits.parsePersianDouble(_fatController.text) ?? 0.0;

    setState(() => _isLoading = true);
    final repo = ref.read(mealRepositoryProvider);

    try {
      if (widget.existingItem != null) {
        await repo.updateMealItem(
          itemId: widget.existingItem!.id,
          foodNameSnapshot: name,
          quantity: widget.existingItem!.quantity,
          unitType: widget.existingItem!.unitType,
          grams: widget.existingItem!.grams,
          kcal: kcal,
          protein: protein,
          carbs: carbs,
          fat: fat,
        );
      } else {
        await repo.addMealItem(
          mealId: widget.mealId,
          foodNameSnapshot: name,
          quantity: 1.0,
          unitType: FoodUnitType.piece.name,
          kcal: kcal,
          protein: protein,
          carbs: carbs,
          fat: fat,
        );
      }

      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.accentSaffron.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.flash_on_rounded,
                  color: AppColors.accentSaffron,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Text(
                  widget.existingItem != null
                      ? 'ویرایش ثبت سریع'
                      : 'ثبت سریع در ${widget.mealTitle}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            widget.existingItem != null
                ? 'ویرایش نام، کالری و ماکروهای ثبت سریع'
                : 'افزودن مستقیم کالری به این وعده (بدون ذخیره در لیست غذاها)',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
              height: 1.3,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'نام یا توضیح (اختیاری)',
                hintText: 'مثال: قهوه با شکر، کیک تولد...',
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            TextField(
              controller: _kcalController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'کالری کل (الزامی) *',
                suffixText: AppStrings.kcalUnit,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppDimensions.md),
            const Text(
              'ماکروها (اختیاری):',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppDimensions.xs),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _proteinController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: AppStrings.protein,
                      suffixText: 'گ',
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.xs),
                Expanded(
                  child: TextField(
                    controller: _carbsController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: AppStrings.carbs,
                      suffixText: 'گ',
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.xs),
                Expanded(
                  child: TextField(
                    controller: _fatController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: AppStrings.fat,
                      suffixText: 'گ',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('انصراف'),
        ),
        FilledButton(
          onPressed: () {
            final parsed = PersianDigits.parsePersianDouble(_kcalController.text);
            return parsed == null || parsed <= 0 || _isLoading;
          }()
              ? null
              : _submit,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.existingItem != null ? 'ذخیره تغییرات' : 'ثبت در وعده'),
        ),
      ],
    );
  }
}
