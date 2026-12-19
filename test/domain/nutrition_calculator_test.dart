import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/domain/services/nutrition_calculator.dart';

void main() {
  group('NutritionCalculator Tests', () {
    final sangakBread = FoodEntity(
      id: 1,
      nameFa: 'نان سنگک',
      category: FoodCategory.breads,
      defaultUnitType: FoodUnitType.gram,
      nutritionBasis: NutritionBasis.per100g,
      kcalPer100g: 250,
      proteinPer100g: 9,
      carbsPer100g: 50,
      fatPer100g: 1.5,
      emoji: '🥖',
      isCustom: false,
      isFavorite: false,
      isHidden: false,
      verified: true,
      createdAt: DateTime(2026, 1, 1),
    );

    test('Calculates nutrition for direct grams accurately', () {
      // 80 grams of sangak bread (80% of 100g)
      final result = NutritionCalculator.calculate(
        food: sangakBread,
        unitType: FoodUnitType.gram,
        quantity: 80,
      );

      expect(result.grams, 80);
      expect(result.kcal, 200.0);
      expect(result.protein, 7.2);
      expect(result.carbs, 40.0);
      expect(result.fat, 1.2);
    });

    test('Derives nutrition from unit gramsPerUnit when basis is per100g', () {
      // 1 palm-sized slice = 30 grams
      const sliceUnit = FoodUnitEntity(
        id: 1,
        foodId: 1,
        unitType: FoodUnitType.piece,
        gramsPerUnit: 30,
      );

      // 2 slices = 60g
      final result = NutritionCalculator.calculate(
        food: sangakBread,
        unitType: FoodUnitType.piece,
        quantity: 2,
        unitEntity: sliceUnit,
      );

      expect(result.grams, 60.0);
      expect(result.kcal, 150.0);
      expect(result.protein, 5.4);
      expect(result.carbs, 30.0);
      expect(result.fat, 0.9);
    });

    test('Uses per-unit overrides when defined on the unit', () {
      final cookedRice = FoodEntity(
        id: 2,
        nameFa: 'برنج پلو کته',
        category: FoodCategory.riceGrains,
        defaultUnitType: FoodUnitType.tablespoon,
        nutritionBasis: NutritionBasis.per100g,
        kcalPer100g: 130,
        proteinPer100g: 2.7,
        carbsPer100g: 28,
        fatPer100g: 0.3,
        emoji: '🍚',
        isCustom: false,
        isFavorite: false,
        isHidden: false,
        verified: true,
        createdAt: DateTime(2026, 1, 1),
      );

      // 1 tablespoon override: 25 kcal, 0.5g protein, 5.5g carbs, 0.1g fat, 18g
      const spoonUnitWithOverride = FoodUnitEntity(
        id: 2,
        foodId: 2,
        unitType: FoodUnitType.tablespoon,
        gramsPerUnit: 18,
        kcalPerUnit: 25,
        proteinPerUnit: 0.5,
        carbsPerUnit: 5.5,
        fatPerUnit: 0.1,
      );

      // 6 tablespoons = 6 * 25 = 150 kcal
      final result = NutritionCalculator.calculate(
        food: cookedRice,
        unitType: FoodUnitType.tablespoon,
        quantity: 6,
        unitEntity: spoonUnitWithOverride,
      );

      expect(result.kcal, 150.0);
      expect(result.protein, 3.0);
      expect(result.carbs, 33.0);
      expect(result.fat, 0.6);
      expect(result.grams, 108.0);
    });

    test('Macro consistency check displays warning when discrepancy > 25%', () {
      // 10g protein (40) + 10g carbs (40) + 2g fat (18) = 98 kcal
      // But entered kcal = 200 kcal (diff > 50%)
      final warning = NutritionCalculator.checkMacroConsistency(
        kcal: 200,
        proteinG: 10,
        carbsG: 10,
        fatG: 2,
      );

      expect(warning, isNotNull);
      expect(warning, contains('توجه'));
    });

    test('Macro consistency check returns null when macros are within 25%', () {
      // 20g protein (80) + 30g carbs (120) + 5g fat (45) = 245 kcal
      // Entered kcal = 250 kcal (diff ~ 2%)
      final warning = NutritionCalculator.checkMacroConsistency(
        kcal: 250,
        proteinG: 20,
        carbsG: 30,
        fatG: 5,
      );

      expect(warning, isNull);
    });

    test('Calculates perUnit food without unit-level overrides using base fields', () {
      final dateItem = FoodEntity(
        id: 10,
        nameFa: 'خرما مضافتی',
        category: FoodCategory.fruits,
        defaultUnitType: FoodUnitType.piece,
        nutritionBasis: NutritionBasis.perUnit,
        kcalPer100g: 220,
        proteinPer100g: 14,
        carbsPer100g: 3,
        fatPer100g: 16,
        emoji: '🌴',
        isCustom: true,
        isFavorite: false,
        isHidden: false,
        verified: true,
        createdAt: DateTime(2026, 1, 1),
      );

      const pieceUnit = FoodUnitEntity(
        id: 10,
        foodId: 10,
        unitType: FoodUnitType.piece,
        gramsPerUnit: 80,
      );

      final one = NutritionCalculator.calculate(
        food: dateItem,
        unitType: FoodUnitType.piece,
        quantity: 1,
        unitEntity: pieceUnit,
      );
      expect(one.warning, isNull);
      expect(one.kcal, 220.0);
      expect(one.protein, 14.0);
      expect(one.carbs, 3.0);
      expect(one.fat, 16.0);
      expect(one.grams, 80.0);

      final oneAndHalf = NutritionCalculator.calculate(
        food: dateItem,
        unitType: FoodUnitType.piece,
        quantity: 1.5,
        unitEntity: pieceUnit,
      );
      expect(oneAndHalf.kcal, 330.0);
      expect(oneAndHalf.grams, 120.0);
    });

    test('Returns warning when perUnit food has no nutrition values anywhere', () {
      final emptyFood = FoodEntity(
        id: 11,
        nameFa: 'غذای خالی',
        category: FoodCategory.custom,
        defaultUnitType: FoodUnitType.piece,
        nutritionBasis: NutritionBasis.perUnit,
        emoji: '🥄',
        isCustom: true,
        isFavorite: false,
        isHidden: false,
        verified: true,
        createdAt: DateTime(2026, 1, 1),
      );

      final result = NutritionCalculator.calculate(
        food: emptyFood,
        unitType: FoodUnitType.piece,
        quantity: 1,
      );
      expect(result.kcal, 0.0);
      expect(result.warning, isNotNull);
    });
  });
}
