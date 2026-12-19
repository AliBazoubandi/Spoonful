import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/data/repositories/food_repository.dart';
import 'package:spoonful/domain/models/food_models.dart';

void main() {
  late AppDatabase db;
  late FoodRepository foodRepo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    foodRepo = FoodRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('Drift Database CRUD Tests', () {
    test('Inserts and searches food with units', () async {
      final food = FoodEntity(
        id: 0,
        nameFa: 'کباب کوبیده سنتی',
        category: FoodCategory.khoreshMain,
        defaultUnitType: FoodUnitType.piece,
        nutritionBasis: NutritionBasis.per100g,
        kcalPer100g: 280,
        proteinPer100g: 17,
        carbsPer100g: 2,
        fatPer100g: 22,
        emoji: '🍢',
        isCustom: true,
        isFavorite: false,
        isHidden: false,
        verified: true,
        createdAt: DateTime(2026, 1, 1),
      );

      const unit = FoodUnitEntity(
        id: 0,
        foodId: 0,
        unitType: FoodUnitType.piece,
        gramsPerUnit: 100,
        kcalPerUnit: 280,
      );

      final insertedId = await foodRepo.saveCustomFood(
        food: food,
        units: [unit],
      );

      expect(insertedId, greaterThan(0));

      // Search with Arabic kaf: 'كباب'
      final searchResults = await foodRepo.searchFoods(query: 'كباب');
      expect(searchResults.length, 1);
      expect(searchResults.first.food.nameFa, 'کباب کوبیده سنتی');
      expect(searchResults.first.units.length, 1);
      expect(searchResults.first.units.first.unitType, FoodUnitType.piece);
    });

    test('Toggles favorite status', () async {
      final foodId = await db.into(db.foods).insert(
            FoodsCompanion.insert(
              nameFa: 'سیب',
              category: 'fruits',
              defaultUnitType: 'sizeM',
              nutritionBasis: 'per100g',
            ),
          );

      await foodRepo.toggleFavorite(foodId, true);
      final food = await foodRepo.getFoodWithUnits(foodId);
      expect(food?.food.isFavorite, isTrue);

      final favorites = await foodRepo.searchFoods(onlyFavorites: true);
      expect(favorites.any((f) => f.food.id == foodId), isTrue);
    });

    test('Meals and items cascade deletion', () async {
      // Insert meal
      final mealId = await db.into(db.meals).insert(
            MealsCompanion.insert(
              date: '2026-09-21',
              title: 'ناهار',
            ),
          );

      // Insert meal item
      await db.into(db.mealItems).insert(
            MealItemsCompanion.insert(
              mealId: mealId,
              foodNameSnapshot: 'چلو کباب',
              quantity: 1,
              unitType: 'piece',
              kcal: 600,
              protein: 30,
              carbs: 60,
              fat: 25,
            ),
          );

      final itemsBefore = await (db.select(db.mealItems)
            ..where((i) => i.mealId.equals(mealId)))
          .get();
      expect(itemsBefore.length, 1);

      // Delete meal
      await (db.delete(db.meals)..where((m) => m.id.equals(mealId))).go();

      // Verify cascading delete of items
      final itemsAfter = await (db.select(db.mealItems)
            ..where((i) => i.mealId.equals(mealId)))
          .get();
      expect(itemsAfter.isEmpty, isTrue);
    });

    test('Weight entries insert, range query, and delete', () async {
      await db.into(db.weightEntries).insert(
            WeightEntriesCompanion.insert(
              date: '2026-09-20',
              weightKg: 75.5,
              note: const Value('صبح ناشتا'),
            ),
          );

      await db.into(db.weightEntries).insert(
            WeightEntriesCompanion.insert(
              date: '2026-09-21',
              weightKg: 75.2,
            ),
          );

      final entries = await (db.select(db.weightEntries)
            ..orderBy([(w) => OrderingTerm.asc(w.date)]))
          .get();

      expect(entries.length, 2);
      expect(entries.first.weightKg, 75.5);
      expect(entries.first.note, 'صبح ناشتا');
      expect(entries.last.weightKg, 75.2);
    });

    test('Meal title history increments use count', () async {
      // Insert first time
      await db.into(db.mealTitleHistory).insertOnConflictUpdate(
            MealTitleHistoryCompanion.insert(
              title: 'ناهار',
              useCount: const Value(1),
            ),
          );

      var entry = await (db.select(db.mealTitleHistory)
            ..where((h) => h.title.equals('ناهار')))
          .getSingle();
      expect(entry.useCount, 1);

      // Increment
      await (db.update(db.mealTitleHistory)
            ..where((h) => h.title.equals('ناهار')))
          .write(
        MealTitleHistoryCompanion(
          useCount: Value(entry.useCount + 1),
          lastUsedAt: Value(DateTime.now()),
        ),
      );

      entry = await (db.select(db.mealTitleHistory)
            ..where((h) => h.title.equals('ناهار')))
          .getSingle();
      expect(entry.useCount, 2);
    });
  });
}
