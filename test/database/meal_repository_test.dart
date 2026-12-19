import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/data/repositories/food_repository.dart';
import 'package:spoonful/data/repositories/meal_repository.dart';
import 'package:spoonful/domain/models/food_models.dart';
import 'package:spoonful/domain/models/meal_models.dart';

void main() {
  late AppDatabase db;
  late MealRepository mealRepo;
  late FoodRepository foodRepo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    mealRepo = MealRepository(db);
    foodRepo = FoodRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('MealRepository Tests', () {
    const testDate = '2026-09-21';

    test('Creates a meal and tracks title in MealTitleHistory', () async {
      final mealId = await mealRepo.createMeal(
        date: testDate,
        title: 'صبحانه شاهانه',
        time: '08:30',
      );
      expect(mealId, isPositive);

      final meals = await mealRepo.getMealsForDate(testDate);
      expect(meals.length, 1);
      expect(meals.first.title, 'صبحانه شاهانه');
      expect(meals.first.time, '08:30');
      expect(meals.first.items, isEmpty);

      // Suggestions should now prioritize 'صبحانه شاهانه'
      final suggestions = await mealRepo.getMealTitleSuggestions();
      expect(suggestions.first, 'صبحانه شاهانه');
    });

    test('Increments title usage count on repeated use', () async {
      await mealRepo.createMeal(date: testDate, title: 'عصرانه');
      await mealRepo.createMeal(date: '2026-09-22', title: 'عصرانه');
      await mealRepo.createMeal(date: testDate, title: 'ناهار');

      final historyRows = await db.select(db.mealTitleHistory).get();
      final asr = historyRows.firstWhere((h) => h.title == 'عصرانه');
      expect(asr.useCount, 2);

      final suggestions = await mealRepo.getMealTitleSuggestions();
      expect(suggestions.first, 'عصرانه'); // Higher useCount ranks first
    });

    test('Logs items with snapshotting, calculates totals, and verifies isolation', () async {
      // 1. Create a food in database
      final foodEntity = FoodEntity(
        id: 0,
        nameFa: 'نان بربری سنتی',
        category: FoodCategory.breads,
        defaultUnitType: FoodUnitType.piece,
        nutritionBasis: NutritionBasis.per100g,
        kcalPer100g: 260,
        proteinPer100g: 9.0,
        carbsPer100g: 50.0,
        fatPer100g: 1.5,
        emoji: '🍞',
        isCustom: false,
        isFavorite: true,
        isHidden: false,
        verified: true,
        createdAt: DateTime.now(),
      );

      final foodId = await foodRepo.insertCustomFood(
        food: foodEntity,
        units: [
          const FoodUnitEntity(
            id: 0,
            foodId: 0,
            unitType: FoodUnitType.piece,
            gramsPerUnit: 120,
          ),
        ],
      );

      // 2. Create meal and log 2 pieces of bread
      final mealId = await mealRepo.createMeal(
        date: testDate,
        title: 'صبحانه',
      );

      final itemId = await mealRepo.addMealItem(
        mealId: mealId,
        foodId: foodId,
        foodNameSnapshot: 'نان بربری سنتی',
        quantity: 2.0,
        unitType: FoodUnitType.piece.name,
        grams: 240.0,
        kcal: 624.0,
        protein: 21.6,
        carbs: 120.0,
        fat: 3.6,
      );
      expect(itemId, isPositive);

      // 3. Add a second item (e.g. quick add tea with sugar)
      await mealRepo.addMealItem(
        mealId: mealId,
        foodNameSnapshot: 'چای شیرین',
        quantity: 1.0,
        unitType: FoodUnitType.piece.name,
        kcal: 60.0,
        protein: 0.0,
        carbs: 15.0,
        fat: 0.0,
      );

      // 4. Verify meal totals
      final meals = await mealRepo.getMealsForDate(testDate);
      expect(meals.length, 1);
      final meal = meals.first;
      expect(meal.items.length, 2);
      expect(meal.totalKcal, 684.0);
      expect(meal.totalProtein, 21.6);
      expect(meal.totalCarbs, 135.0);
      expect(meal.totalFat, 3.6);
      expect(meal.totalGrams, 240.0);

      // Daily totals
      final dailyTotals = DailyTotals.fromMeals(meals);
      expect(dailyTotals.totalKcal, 684.0);
      expect(dailyTotals.mealCount, 1);
      expect(dailyTotals.itemCount, 2);

      // 5. CRITICAL SNAPSHOTTING CHECK:
      // Modify or delete original food from foods table
      await foodRepo.deleteFood(foodId);
      final deletedFood = await foodRepo.getFoodById(foodId);
      expect(deletedFood, isNull);

      // Historical meal record must remain unchanged!
      final mealsAfterFoodDeleted = await mealRepo.getMealsForDate(testDate);
      final itemAfterDelete = mealsAfterFoodDeleted.first.items.first;
      expect(itemAfterDelete.foodNameSnapshot, 'نان بربری سنتی');
      expect(itemAfterDelete.kcal, 624.0);
      expect(itemAfterDelete.protein, 21.6);
      expect(itemAfterDelete.carbs, 120.0);
      expect(itemAfterDelete.fat, 3.6);
    });

    test('Deletes item and restores with Undo', () async {
      final mealId = await mealRepo.createMeal(date: testDate, title: 'ناهار');
      final itemId = await mealRepo.addMealItem(
        mealId: mealId,
        foodNameSnapshot: 'قورمه‌سبزی با برنج',
        quantity: 1.0,
        unitType: FoodUnitType.servingSpoon.name,
        kcal: 450.0,
        protein: 22.0,
        carbs: 55.0,
        fat: 18.0,
      );

      // Delete item
      final deletedEntity = await mealRepo.deleteMealItem(itemId);
      expect(deletedEntity, isNotNull);
      expect(deletedEntity!.foodNameSnapshot, 'قورمه‌سبزی با برنج');

      var meals = await mealRepo.getMealsForDate(testDate);
      expect(meals.first.items, isEmpty);

      // Restore item (Undo)
      final restoredId = await mealRepo.restoreMealItem(deletedEntity);
      expect(restoredId, isPositive);

      meals = await mealRepo.getMealsForDate(testDate);
      expect(meals.first.items.length, 1);
      expect(meals.first.items.first.foodNameSnapshot, 'قورمه‌سبزی با برنج');
      expect(meals.first.items.first.kcal, 450.0);
    });

    test('Cascade deletes meal items when meal is deleted', () async {
      final mealId = await mealRepo.createMeal(date: testDate, title: 'شام');
      await mealRepo.addMealItem(
        mealId: mealId,
        foodNameSnapshot: 'سالاد شیرازی',
        quantity: 1.0,
        unitType: FoodUnitType.piece.name,
        kcal: 80.0,
        protein: 2.0,
        carbs: 10.0,
        fat: 4.0,
      );

      // Verify item exists
      final itemsBefore = await (db.select(db.mealItems)..where((i) => i.mealId.equals(mealId))).get();
      expect(itemsBefore.length, 1);

      // Delete meal
      await mealRepo.deleteMeal(mealId);

      final mealsAfter = await mealRepo.getMealsForDate(testDate);
      expect(mealsAfter, isEmpty);

      // Verify items were cascade deleted by SQLite
      final itemsAfter = await (db.select(db.mealItems)..where((i) => i.mealId.equals(mealId))).get();
      expect(itemsAfter, isEmpty);
    });
    test('Creating a meal after deleting an earlier meal avoids sortOrder collision', () async {
      final id1 = await mealRepo.createMeal(date: '2026-10-05', title: 'صبحانه');
      final id2 = await mealRepo.createMeal(date: '2026-10-05', title: 'ناهار');
      await mealRepo.deleteMeal(id1);
      final id3 = await mealRepo.createMeal(date: '2026-10-05', title: 'شام');

      final meals = await mealRepo.getMealsForDate('2026-10-05');
      expect(meals.length, 2);
      final meal2 = meals.firstWhere((m) => m.id == id2);
      final meal3 = meals.firstWhere((m) => m.id == id3);
      expect(meal3.sortOrder, greaterThan(meal2.sortOrder));
    });
  });
}
