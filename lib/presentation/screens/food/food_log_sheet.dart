import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/constants/app_dimensions.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/domain/services/nutrition_calculator.dart';
import 'package:spoonful/presentation/state/meal_providers.dart';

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
  late double _quantity;
  late final TextEditingController _quantityController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    if (item != null) {
      _quantity = item.quantity;
      _selectedUnitType = item.parsedUnitType ?? widget.food.food.defaultUnitType;
    } else {
      _quantity = 1.0;
      _selectedUnitType = widget.food.food.defaultUnitType;
    }

    _quantityController = TextEditingController(
      text: PersianDigits.formatQuantity(_quantity),
    );
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  void _updateQuantity(double newQty) {
    if (newQty <= 0) return;
    final rounded = (newQty * 10).round() / 10.0;
    setState(() {
      _quantity = rounded;
      _quantityController.text = PersianDigits.formatQuantity(_quantity);
    });
  }

  void _onTextChanged(String text) {
    final parsed = PersianDigits.parsePersianDouble(text);
    if (parsed != null && parsed > 0) {
      setState(() {
        _quantity = parsed;
      });
    }
  }

  Future<void> _submit({bool addAnother = false}) async {
    if (_quantity <= 0) return;

    setState(() => _isLoading = true);
    final repo = ref.read(mealRepositoryProvider);

    final computed = NutritionCalculator.calculateNutrition(
      food: widget.food,
      unitType: _selectedUnitType,
      quantity: _quantity,
    );

    try {
      if (widget.existingItem != null) {
        await repo.updateMealItem(
          itemId: widget.existingItem!.id,
          quantity: _quantity,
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
          quantity: _quantity,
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
          // Reset quantity and notify user with quick feedback
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('«${widget.food.food.nameFa}» ثبت شد.'),
              duration: const Duration(milliseconds: 1500),
            ),
          );
          Navigator.of(context).pop(false); // Pop sheet, stay on search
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

    // Available units: union of configured units and gram (if 100g basis)
    final availableUnits = <FoodUnitType>{};
    if (widget.food.food.nutritionBasis == NutritionBasis.per100g) {
      availableUnits.add(FoodUnitType.gram);
    }
    for (final u in widget.food.units) {
      availableUnits.add(u.unitType);
    }
    if (availableUnits.isEmpty) {
      availableUnits.add(widget.food.food.defaultUnitType);
    }

    // Ensure selected unit is in available list
    if (!availableUnits.contains(_selectedUnitType)) {
      _selectedUnitType = availableUnits.first;
    }

    // Live calculation
    final computed = NutritionCalculator.calculateNutrition(
      food: widget.food,
      unitType: _selectedUnitType,
      quantity: _quantity,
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
              children: availableUnits.map((u) {
                final isSelected = _selectedUnitType == u;
                return ChoiceChip(
                  label: Text(u.labelFa),
                  selected: isSelected,
                  selectedColor: AppColors.primaryLight,
                  onSelected: (selected) {
                    if (selected) {
                      setState(() => _selectedUnitType = u);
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
                  label: '-۱',
                  onTap: () => _updateQuantity(_quantity - 1.0),
                ),
                const SizedBox(width: AppDimensions.xs),
                _buildStepButton(
                  label: '-۰٫۵',
                  onTap: () => _updateQuantity(_quantity - 0.5),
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
                  label: '+۰٫۵',
                  onTap: () => _updateQuantity(_quantity + 0.5),
                ),
                const SizedBox(width: AppDimensions.xs),
                _buildStepButton(
                  label: '+۱',
                  onTap: () => _updateQuantity(_quantity + 1.0),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),

            // Preset Chips (0.5, 1, 1.5, 2, 3)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [0.5, 1.0, 1.5, 2.0, 3.0].map((preset) {
                final isSelected = (_quantity - preset).abs() < 0.05;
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
                            color: const Color(0xFF4A90E2),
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
              onPressed: _quantity <= 0 || _isLoading ? null : () => _submit(),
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
                onPressed: _quantity <= 0 || _isLoading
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
