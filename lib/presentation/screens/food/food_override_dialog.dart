import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/presentation/state/food_providers.dart';

/// Allows users to override a seed food's nutrition values ("نسخه من")
/// without modifying the original seed row (F-07).
class FoodOverrideDialog extends ConsumerStatefulWidget {
  final FoodWithUnits item;

  const FoodOverrideDialog({super.key, required this.item});

  static Future<bool?> show(BuildContext context, FoodWithUnits item) {
    return showDialog<bool>(
      context: context,
      builder: (_) => FoodOverrideDialog(item: item),
    );
  }

  @override
  ConsumerState<FoodOverrideDialog> createState() => _FoodOverrideDialogState();
}

class _FoodOverrideDialogState extends ConsumerState<FoodOverrideDialog> {
  late final TextEditingController _kcalController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final f = widget.item.food;
    _kcalController = TextEditingController(
      text: f.kcalPer100g != null ? PersianDigits.formatQuantity(f.kcalPer100g!) : '',
    );
    _proteinController = TextEditingController(
      text: f.proteinPer100g != null ? PersianDigits.formatQuantity(f.proteinPer100g!) : '',
    );
    _carbsController = TextEditingController(
      text: f.carbsPer100g != null ? PersianDigits.formatQuantity(f.carbsPer100g!) : '',
    );
    _fatController = TextEditingController(
      text: f.fatPer100g != null ? PersianDigits.formatQuantity(f.fatPer100g!) : '',
    );
  }

  @override
  void dispose() {
    _kcalController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final kcal = PersianDigits.parseDouble(_kcalController.text);
    final p = PersianDigits.parseDouble(_proteinController.text);
    final c = PersianDigits.parseDouble(_carbsController.text);
    final f = PersianDigits.parseDouble(_fatController.text);
    if (kcal == null || kcal < 0) return;

    setState(() => _saving = true);
    try {
      await ref.read(foodRepositoryProvider).saveFoodOverride(
            foodId: widget.item.food.id,
            kcalPer100g: kcal,
            proteinPer100g: p,
            carbsPer100g: c,
            fatPer100g: f,
          );
      ref.invalidate(foodsListProvider);
      ref.invalidate(recentFoodsProvider);
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _reset() async {
    setState(() => _saving = true);
    try {
      await ref.read(foodRepositoryProvider).clearFoodOverride(widget.item.food.id);
      ref.invalidate(foodsListProvider);
      ref.invalidate(recentFoodsProvider);
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPerUnit = widget.item.food.nutritionBasis == NutritionBasis.perUnit;
    return AlertDialog(
      title: Text('ویرایش برای من: ${widget.item.food.nameFa}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isPerUnit
                  ? 'مقادیر به ازای هر ${widget.item.food.defaultUnitType.labelFa} (بدون تغییر داده اصلی)'
                  : 'مقادیر به ازای ۱۰۰ گرم (بدون تغییر داده اصلی)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppDimensions.md),
            TextField(
              controller: _kcalController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'کالری'),
            ),
            const SizedBox(height: AppDimensions.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _proteinController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'پروتئین'),
                  ),
                ),
                const SizedBox(width: AppDimensions.xs),
                Expanded(
                  child: TextField(
                    controller: _carbsController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'کربو'),
                  ),
                ),
                const SizedBox(width: AppDimensions.xs),
                Expanded(
                  child: TextField(
                    controller: _fatController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'چربی'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        if (widget.item.food.hasOverride)
          TextButton(
            onPressed: _saving ? null : _reset,
            child: const Text('بازگشت به مقدار اصلی'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: const Text(AppStrings.save),
        ),
      ],
    );
  }
}
