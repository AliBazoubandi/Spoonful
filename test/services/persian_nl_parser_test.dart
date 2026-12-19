import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/domain/services/persian_nl_parser.dart';

void main() {
  final now = DateTime(2026, 1, 1);
  final foods = [
    FoodWithUnits(
      food: FoodEntity(
        id: 1,
        nameFa: 'برنج پلو کته',
        category: FoodCategory.riceGrains,
        defaultUnitType: FoodUnitType.tablespoon,
        nutritionBasis: NutritionBasis.per100g,
        kcalPer100g: 130,
        emoji: '🍚',
        isCustom: false,
        isFavorite: false,
        isHidden: false,
        verified: true,
        createdAt: now,
      ),
      units: const [],
    ),
    FoodWithUnits(
      food: FoodEntity(
        id: 2,
        nameFa: 'سینه مرغ پخته',
        category: FoodCategory.proteinDairy,
        defaultUnitType: FoodUnitType.gram,
        nutritionBasis: NutritionBasis.per100g,
        kcalPer100g: 165,
        emoji: '🍗',
        isCustom: false,
        isFavorite: false,
        isHidden: false,
        verified: true,
        createdAt: now,
      ),
      units: const [],
    ),
    FoodWithUnits(
      food: FoodEntity(
        id: 3,
        nameFa: 'خرما مضافتی',
        category: FoodCategory.fruits,
        defaultUnitType: FoodUnitType.piece,
        nutritionBasis: NutritionBasis.perUnit,
        kcalPer100g: 28,
        emoji: '🌴',
        isCustom: false,
        isFavorite: false,
        isHidden: false,
        verified: true,
        createdAt: now,
      ),
      units: const [],
    ),
    FoodWithUnits(
      food: FoodEntity(
        id: 4,
        nameFa: 'قورمه‌سبزی',
        category: FoodCategory.khoreshMain,
        defaultUnitType: FoodUnitType.servingSpoon,
        nutritionBasis: NutritionBasis.per100g,
        kcalPer100g: 160,
        emoji: '🍲',
        isCustom: false,
        isFavorite: false,
        isHidden: false,
        verified: true,
        createdAt: now,
      ),
      units: const [],
    ),
  ];

  group('PersianNlParser Tests', () {
    test('Parses multi-clause sentence with Persian digits and units', () {
      final parsed = PersianNlParser.parse(
        '۲ قاشق برنج و ۱۰۰ گرم مرغ و ۳ عدد خرما',
        foods,
      );
      expect(parsed.length, 3);

      expect(parsed[0].quantity, 2.0);
      expect(parsed[0].unitType, FoodUnitType.tablespoon);
      expect(parsed[0].bestMatch?.food.id, 1);

      expect(parsed[1].quantity, 100.0);
      expect(parsed[1].unitType, FoodUnitType.gram);
      expect(parsed[1].bestMatch?.food.id, 2);

      expect(parsed[2].quantity, 3.0);
      expect(parsed[2].unitType, FoodUnitType.piece);
      expect(parsed[2].bestMatch?.food.id, 3);
    });

    test('Handles ZWNJ-free query, word numbers, and half quantities', () {
      final parsed = PersianNlParser.parse('یک و نیم کفگیر قورمه سبزی', foods);
      expect(parsed.length, 1);
      expect(parsed.first.quantity, 1.5);
      expect(parsed.first.unitType, FoodUnitType.servingSpoon);
      expect(parsed.first.bestMatch?.food.id, 4);
    });

    test('Handles ASCII digits and returns unmatched clause gracefully', () {
      final parsed = PersianNlParser.parse('150g مرغ، غذای ناشناخته', foods);
      expect(parsed.length, 2);
      expect(parsed[0].quantity, 150.0);
      expect(parsed[0].bestMatch?.food.id, 2);
      expect(parsed[1].hasMatch, isFalse);
    });
  });
}
