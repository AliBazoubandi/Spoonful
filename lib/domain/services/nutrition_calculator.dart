import 'package:spoonful/core/utils/persian_digits.dart';
import 'package:spoonful/domain/models/food_models.dart';

/// Service for calculating nutrition values and soft validation
class NutritionCalculator {
  NutritionCalculator._();

  /// Computes calories and macros for a FoodWithUnits given quantity and unit.
  static NutritionValues calculateNutrition({
    required FoodWithUnits food,
    required FoodUnitType unitType,
    required double quantity,
  }) {
    final unit = food.units.where((u) => u.unitType == unitType).firstOrNull;
    return calculate(
      food: food.food,
      unitType: unitType,
      quantity: quantity,
      unitEntity: unit,
    );
  }

  /// Computes calories and macros for a food given quantity and unit.
  static NutritionValues calculate({
    required FoodEntity food,
    required FoodUnitType unitType,
    required double quantity,
    FoodUnitEntity? unitEntity,
  }) {
    if (quantity <= 0) {
      return const NutritionValues(
        kcal: 0,
        protein: 0,
        carbs: 0,
        fat: 0,
        grams: 0,
      );
    }

    // Direct grams
    if (unitType == FoodUnitType.gram) {
      final grams = quantity;
      if (food.nutritionBasis == NutritionBasis.per100g) {
        final factor = grams / 100.0;
        return NutritionValues(
          kcal: _round1((food.kcalPer100g ?? 0) * factor),
          protein: _round1((food.proteinPer100g ?? 0) * factor),
          carbs: _round1((food.carbsPer100g ?? 0) * factor),
          fat: _round1((food.fatPer100g ?? 0) * factor),
          grams: grams,
        );
      } else {
        // Fallback for per-unit food logged in grams
        final defaultGrams = unitEntity?.gramsPerUnit;
        if (defaultGrams == null || defaultGrams <= 0) {
          return NutritionValues(
            kcal: 0,
            protein: 0,
            carbs: 0,
            fat: 0,
            grams: grams,
            warning: 'وزن واحد مشخص نیست؛ لطفاً با واحد شمارشی ثبت کنید.',
          );
        }
        final factor = grams / defaultGrams;
        final baseKcal = unitEntity?.kcalPerUnit ?? food.kcalPer100g ?? 0;
        final baseProtein = unitEntity?.proteinPerUnit ?? food.proteinPer100g ?? 0;
        final baseCarbs = unitEntity?.carbsPerUnit ?? food.carbsPer100g ?? 0;
        final baseFat = unitEntity?.fatPerUnit ?? food.fatPer100g ?? 0;
        return NutritionValues(
          kcal: _round1(baseKcal * factor),
          protein: _round1(baseProtein * factor),
          carbs: _round1(baseCarbs * factor),
          fat: _round1(baseFat * factor),
          grams: grams,
        );
      }
    }

    // Non-gram unit (tablespoon, size, piece, etc.)
    final unit = unitEntity;

    // 1. Check if unit has direct override values
    if (unit != null && unit.kcalPerUnit != null) {
      final grams = unit.gramsPerUnit != null ? unit.gramsPerUnit! * quantity : null;
      return NutritionValues(
        kcal: _round1(unit.kcalPerUnit! * quantity),
        protein: _round1((unit.proteinPerUnit ?? 0) * quantity),
        carbs: _round1((unit.carbsPerUnit ?? 0) * quantity),
        fat: _round1((unit.fatPerUnit ?? 0) * quantity),
        grams: grams != null ? _round1(grams) : null,
      );
    }

    // 2. Derive from gramsPerUnit and per100g base
    if (food.nutritionBasis == NutritionBasis.per100g) {
      final gramsPerUnit = unit?.gramsPerUnit ?? 0;
      final totalGrams = gramsPerUnit * quantity;
      final factor = totalGrams / 100.0;

      return NutritionValues(
        kcal: _round1((food.kcalPer100g ?? 0) * factor),
        protein: _round1((food.proteinPer100g ?? 0) * factor),
        carbs: _round1((food.carbsPer100g ?? 0) * factor),
        fat: _round1((food.fatPer100g ?? 0) * factor),
        grams: totalGrams > 0 ? _round1(totalGrams) : null,
      );
    }

    // 3. Fallback perUnit without unit-level overrides: use base food fields
    // (CustomFoodEditorScreen stores per-unit values in the base columns).
    if (food.nutritionBasis == NutritionBasis.perUnit &&
        (food.kcalPer100g != null ||
            food.proteinPer100g != null ||
            food.carbsPer100g != null ||
            food.fatPer100g != null)) {
      final grams =
          unit?.gramsPerUnit != null ? _round1(unit!.gramsPerUnit! * quantity) : null;
      return NutritionValues(
        kcal: _round1((food.kcalPer100g ?? 0) * quantity),
        protein: _round1((food.proteinPer100g ?? 0) * quantity),
        carbs: _round1((food.carbsPer100g ?? 0) * quantity),
        fat: _round1((food.fatPer100g ?? 0) * quantity),
        grams: grams,
      );
    }

    // 4. Missing nutrition information
    return const NutritionValues(
      kcal: 0,
      protein: 0,
      carbs: 0,
      fat: 0,
      warning: 'اطلاعات کالری و ماکرو برای این واحد تعریف نشده است.',
    );
  }

  /// Estimates calories from macros: protein*4 + carbs*4 + fat*9
  static double estimateCaloriesFromMacros({
    required double proteinG,
    required double carbsG,
    required double fatG,
  }) {
    return (proteinG * 4.0) + (carbsG * 4.0) + (fatG * 9.0);
  }

  /// Checks if macros roughly match kcal.
  /// If difference > 25%, returns a soft non-blocking Persian hint; otherwise null.
  static String? checkMacroConsistency({
    required double kcal,
    required double proteinG,
    required double carbsG,
    required double fatG,
  }) {
    if (kcal <= 0) return null;
    final estimated = estimateCaloriesFromMacros(
      proteinG: proteinG,
      carbsG: carbsG,
      fatG: fatG,
    );

    if (estimated <= 0) return null;

    final diff = (estimated - kcal).abs();
    final diffRatio = diff / kcal;

    if (diffRatio > 0.25) {
      final estPersian = PersianDigits.toPersian(estimated.round());
      final kcalPersian = PersianDigits.toPersian(kcal.round());
      return 'توجه: مجموع کالری ماکروها ($estPersian کالری) با کالری کل ($kcalPersian کالری) کمی تفاوت دارد، اما می‌توانید ذخیره کنید.';
    }

    return null;
  }

  static double _round1(double val) {
    return (val * 10).roundToDouble() / 10;
  }
}
