import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/domain/models/meal_models.dart';

class MealRepository {
  final AppDatabase db;

  MealRepository(this.db);

  /// Standard Iranian meal suggestions
  static const List<String> defaultMealSuggestions = [
    'صبحانه',
    'ناهار',
    'شام',
    'عصرانه',
    'میان‌وعده',
    'پیش از تمرین',
    'پس از تمرین',
    'میوه و تنقلات',
  ];

  /// Watches all meals and their items for a specific date (ISO: YYYY-MM-DD).
  /// Emits whenever meals or meal_items table changes.
  Stream<List<MealEntity>> watchMealsForDate(String isoDate) {
    final query = db.select(db.meals)
      ..where((m) => m.date.equals(isoDate))
      ..orderBy([
        (m) => OrderingTerm.asc(m.sortOrder),
        (m) => OrderingTerm.asc(m.createdAt),
      ]);

    final joinedQuery = query.join([
      leftOuterJoin(
        db.mealItems,
        db.mealItems.mealId.equalsExp(db.meals.id),
      ),
    ]);

    return joinedQuery.watch().map((rows) {
      return _mapRowsToMeals(rows);
    });
  }

  /// Watches all meals and their items for an ISO date range [startIso] to [endIso] inclusive.
  Stream<List<MealEntity>> watchMealsForDateRange(
    String startIso,
    String endIso,
  ) {
    final query = db.select(db.meals)
      ..where((m) =>
          m.date.isBiggerOrEqualValue(startIso) &
          m.date.isSmallerOrEqualValue(endIso))
      ..orderBy([
        (m) => OrderingTerm.asc(m.date),
        (m) => OrderingTerm.asc(m.sortOrder),
        (m) => OrderingTerm.asc(m.createdAt),
      ]);

    final joinedQuery = query.join([
      leftOuterJoin(
        db.mealItems,
        db.mealItems.mealId.equalsExp(db.meals.id),
      ),
    ]);

    return joinedQuery.watch().map((rows) {
      return _mapRowsToMeals(rows);
    });
  }

  /// Gets all meals and their items for an ISO date range [startIso] to [endIso] inclusive.
  Future<List<MealEntity>> getMealsForDateRange(
    String startIso,
    String endIso,
  ) async {
    final query = db.select(db.meals)
      ..where((m) =>
          m.date.isBiggerOrEqualValue(startIso) &
          m.date.isSmallerOrEqualValue(endIso))
      ..orderBy([
        (m) => OrderingTerm.asc(m.date),
        (m) => OrderingTerm.asc(m.sortOrder),
        (m) => OrderingTerm.asc(m.createdAt),
      ]);

    final joinedQuery = query.join([
      leftOuterJoin(
        db.mealItems,
        db.mealItems.mealId.equalsExp(db.meals.id),
      ),
    ]);

    final rows = await joinedQuery.get();
    return _mapRowsToMeals(rows);
  }

  /// Gets all meals and their items across all recorded dates (unbounded).
  Future<List<MealEntity>> getAllMeals() async {
    final query = db.select(db.meals)
      ..orderBy([
        (m) => OrderingTerm.asc(m.date),
        (m) => OrderingTerm.asc(m.sortOrder),
        (m) => OrderingTerm.asc(m.createdAt),
      ]);

    final joinedQuery = query.join([
      leftOuterJoin(
        db.mealItems,
        db.mealItems.mealId.equalsExp(db.meals.id),
      ),
    ]);

    final rows = await joinedQuery.get();
    return _mapRowsToMeals(rows);
  }

  /// Gets all meals and their items for a specific date (ISO: YYYY-MM-DD).
  Future<List<MealEntity>> getMealsForDate(String isoDate) async {
    final query = db.select(db.meals)
      ..where((m) => m.date.equals(isoDate))
      ..orderBy([
        (m) => OrderingTerm.asc(m.sortOrder),
        (m) => OrderingTerm.asc(m.createdAt),
      ]);

    final joinedQuery = query.join([
      leftOuterJoin(
        db.mealItems,
        db.mealItems.mealId.equalsExp(db.meals.id),
      ),
    ]);

    final rows = await joinedQuery.get();
    return _mapRowsToMeals(rows);
  }

  List<MealEntity> _mapRowsToMeals(List<TypedResult> rows) {
    final Map<int, Meal> mealMap = {};
    final Map<int, List<MealItemEntity>> itemsMap = {};

    for (final row in rows) {
      final meal = row.readTable(db.meals);
      mealMap[meal.id] = meal;

      final item = row.readTableOrNull(db.mealItems);
      if (item != null) {
        itemsMap.putIfAbsent(meal.id, () => []).add(
              MealItemEntity(
                id: item.id,
                mealId: item.mealId,
                foodId: item.foodId,
                foodNameSnapshot: item.foodNameSnapshot,
                quantity: item.quantity,
                unitType: item.unitType,
                grams: item.grams,
                kcal: item.kcal,
                protein: item.protein,
                carbs: item.carbs,
                fat: item.fat,
                createdAt: item.createdAt,
              ),
            );
      }
    }

    final List<MealEntity> meals = [];
    for (final meal in mealMap.values) {
      final items = itemsMap[meal.id] ?? <MealItemEntity>[];
      items.sort((a, b) => a.id.compareTo(b.id));
      meals.add(
        MealEntity(
          id: meal.id,
          date: meal.date,
          title: meal.title,
          sortOrder: meal.sortOrder,
          time: meal.time,
          createdAt: meal.createdAt,
          items: items,
        ),
      );
    }

    // Sort by sortOrder, then createdAt
    meals.sort((a, b) {
      final orderCmp = a.sortOrder.compareTo(b.sortOrder);
      if (orderCmp != 0) return orderCmp;
      return a.createdAt.compareTo(b.createdAt);
    });

    return meals;
  }

  /// Creates a new meal for a given date.
  /// Automatically records/increments title usage in history.
  Future<int> createMeal({
    required String date,
    required String title,
    String? time,
    int? sortOrder,
  }) async {
    final cleanTitle = title.trim();

    return db.transaction(() async {
      // Determine sortOrder from max existing sortOrder + 1 to avoid collisions after deletes
      int order = sortOrder ?? 0;
      if (sortOrder == null) {
        final existingMeals = await (db.select(db.meals)
              ..where((m) => m.date.equals(date)))
            .get();
        if (existingMeals.isNotEmpty) {
          order = existingMeals
                  .map((m) => m.sortOrder)
                  .reduce((a, b) => a > b ? a : b) +
              1;
        }
      }

      final mealId = await db.into(db.meals).insert(
            MealsCompanion.insert(
              date: date,
              title: cleanTitle,
              sortOrder: Value(order),
              time: Value(time),
            ),
          );

      // Record to title history inside the same transaction
      await _recordTitleHistory(cleanTitle);

      return mealId;
    });
  }

  /// Renames a meal and records the title in history.
  Future<void> updateMealTitle(int mealId, String newTitle) async {
    final cleanTitle = newTitle.trim();
    await (db.update(db.meals)..where((m) => m.id.equals(mealId))).write(
      MealsCompanion(
        title: Value(cleanTitle),
      ),
    );
    await _recordTitleHistory(cleanTitle);
  }

  /// Updates a meal's title and optional time together.
  Future<void> updateMeal({
    required int mealId,
    required String title,
    String? time,
  }) async {
    final cleanTitle = title.trim();
    await (db.update(db.meals)..where((m) => m.id.equals(mealId))).write(
      MealsCompanion(
        title: Value(cleanTitle),
        time: Value(time),
      ),
    );
    await _recordTitleHistory(cleanTitle);
  }

  /// Copies all meals and items from [sourceIso] into [targetIso] in one transaction.
  /// Returns the count of copied meals.
  Future<int> copyMealsFromDate({
    required String sourceIso,
    required String targetIso,
  }) async {
    final sourceMeals = await getMealsForDate(sourceIso);
    if (sourceMeals.isEmpty) return 0;

    return db.transaction(() async {
      final existingTarget = await (db.select(db.meals)
            ..where((m) => m.date.equals(targetIso)))
          .get();
      int nextOrder = existingTarget.isEmpty
          ? 0
          : existingTarget
                  .map((m) => m.sortOrder)
                  .reduce((a, b) => a > b ? a : b) +
              1;

      for (final meal in sourceMeals) {
        final newMealId = await db.into(db.meals).insert(
              MealsCompanion.insert(
                date: targetIso,
                title: meal.title,
                sortOrder: Value(nextOrder++),
                time: Value(meal.time),
              ),
            );
        for (final item in meal.items) {
          await db.into(db.mealItems).insert(
                MealItemsCompanion.insert(
                  mealId: newMealId,
                  foodId: Value(item.foodId),
                  foodNameSnapshot: item.foodNameSnapshot,
                  quantity: item.quantity,
                  unitType: item.unitType,
                  grams: Value(item.grams),
                  kcal: item.kcal,
                  protein: item.protein,
                  carbs: item.carbs,
                  fat: item.fat,
                ),
              );
          if (item.foodId != null) {
            await _recordFoodUsage(
              foodId: item.foodId!,
              quantity: item.quantity,
              unitType: item.unitType,
            );
          }
        }
      }
      return sourceMeals.length;
    });
  }

  /// Deletes a meal. Due to SQLite foreign keys cascade, all items are deleted too.
  Future<void> deleteMeal(int mealId) async {
    await (db.delete(db.meals)..where((m) => m.id.equals(mealId))).go();
  }

  /// Reorders meals for a date by updating sortOrder sequentially.
  Future<void> reorderMeals(List<int> mealIdsInOrder) async {
    await db.transaction(() async {
      for (int i = 0; i < mealIdsInOrder.length; i++) {
        await (db.update(db.meals)
              ..where((m) => m.id.equals(mealIdsInOrder[i])))
            .write(
          MealsCompanion(sortOrder: Value(i)),
        );
      }
    });
  }

  /// Adds an item to a meal with snapshotted nutrition values and tracks usage.
  Future<int> addMealItem({
    required int mealId,
    int? foodId,
    required String foodNameSnapshot,
    required double quantity,
    required String unitType,
    double? grams,
    required double kcal,
    required double protein,
    required double carbs,
    required double fat,
  }) async {
    return db.transaction(() async {
      final id = await db.into(db.mealItems).insert(
            MealItemsCompanion.insert(
              mealId: mealId,
              foodId: Value(foodId),
              foodNameSnapshot: foodNameSnapshot,
              quantity: quantity,
              unitType: unitType,
              grams: Value(grams),
              kcal: kcal,
              protein: protein,
              carbs: carbs,
              fat: fat,
            ),
          );
      if (foodId != null) {
        await _recordFoodUsage(
          foodId: foodId,
          quantity: quantity,
          unitType: unitType,
        );
      }
      return id;
    });
  }

  /// Inserts multiple meal items into [mealId] inside a single transaction.
  Future<void> addMealItemsBatch({
    required int mealId,
    required List<({
      int? foodId,
      String foodNameSnapshot,
      double quantity,
      String unitType,
      double? grams,
      double kcal,
      double protein,
      double carbs,
      double fat,
    })> items,
  }) async {
    if (items.isEmpty) return;
    await db.transaction(() async {
      for (final item in items) {
        await db.into(db.mealItems).insert(
              MealItemsCompanion.insert(
                mealId: mealId,
                foodId: Value(item.foodId),
                foodNameSnapshot: item.foodNameSnapshot,
                quantity: item.quantity,
                unitType: item.unitType,
                grams: Value(item.grams),
                kcal: item.kcal,
                protein: item.protein,
                carbs: item.carbs,
                fat: item.fat,
              ),
            );
        if (item.foodId != null) {
          await _recordFoodUsage(
            foodId: item.foodId!,
            quantity: item.quantity,
            unitType: item.unitType,
          );
        }
      }
    });
  }

  Future<void> _recordFoodUsage({
    required int foodId,
    required double quantity,
    required String unitType,
  }) async {
    try {
      final now = DateTime.now();
      final existing = await (db.select(db.foodUsage)
            ..where((u) => u.foodId.equals(foodId)))
          .getSingleOrNull();
      if (existing != null) {
        await (db.update(db.foodUsage)..where((u) => u.foodId.equals(foodId)))
            .write(
          FoodUsageCompanion(
            lastQuantity: Value(quantity),
            lastUnitType: Value(unitType),
            useCount: Value(existing.useCount + 1),
            lastUsedAt: Value(now),
          ),
        );
      } else {
        await db.into(db.foodUsage).insert(
              FoodUsageCompanion.insert(
                foodId: Value(foodId),
                lastQuantity: quantity,
                lastUnitType: unitType,
                useCount: const Value(1),
                lastUsedAt: Value(now),
              ),
            );
      }
    } catch (e) {
      debugPrint('Failed to record food usage: $e');
    }
  }

  /// Updates an existing meal item.
  Future<void> updateMealItem({
    required int itemId,
    required double quantity,
    required String unitType,
    double? grams,
    required double kcal,
    required double protein,
    required double carbs,
    required double fat,
    String? foodNameSnapshot,
  }) async {
    await (db.update(db.mealItems)..where((i) => i.id.equals(itemId))).write(
      MealItemsCompanion(
        foodNameSnapshot: foodNameSnapshot != null
            ? Value(foodNameSnapshot)
            : const Value.absent(),
        quantity: Value(quantity),
        unitType: Value(unitType),
        grams: Value(grams),
        kcal: Value(kcal),
        protein: Value(protein),
        carbs: Value(carbs),
        fat: Value(fat),
      ),
    );
  }

  /// Deletes an item from a meal. Returns the deleted entity for undo capability.
  Future<MealItemEntity?> deleteMealItem(int itemId) async {
    final item = await (db.select(db.mealItems)
          ..where((i) => i.id.equals(itemId)))
        .getSingleOrNull();
    if (item == null) return null;

    final entity = MealItemEntity(
      id: item.id,
      mealId: item.mealId,
      foodId: item.foodId,
      foodNameSnapshot: item.foodNameSnapshot,
      quantity: item.quantity,
      unitType: item.unitType,
      grams: item.grams,
      kcal: item.kcal,
      protein: item.protein,
      carbs: item.carbs,
      fat: item.fat,
      createdAt: item.createdAt,
    );

    await (db.delete(db.mealItems)..where((i) => i.id.equals(itemId))).go();
    return entity;
  }

  /// Restores a deleted item (used for undo SnackBar), preserving original id and createdAt.
  Future<int> restoreMealItem(MealItemEntity item) async {
    return await db.into(db.mealItems).insert(
          MealItemsCompanion.insert(
            id: Value(item.id),
            mealId: item.mealId,
            foodId: Value(item.foodId),
            foodNameSnapshot: item.foodNameSnapshot,
            quantity: item.quantity,
            unitType: item.unitType,
            grams: Value(item.grams),
            kcal: item.kcal,
            protein: item.protein,
            carbs: item.carbs,
            fat: item.fat,
            createdAt: Value(item.createdAt),
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  /// Restores a deleted meal and all its items (used for meal undo SnackBar).
  Future<void> restoreMeal(MealEntity meal) async {
    await db.transaction(() async {
      await db.into(db.meals).insert(
            MealsCompanion.insert(
              id: Value(meal.id),
              date: meal.date,
              title: meal.title,
              sortOrder: Value(meal.sortOrder),
              time: Value(meal.time),
              createdAt: Value(meal.createdAt),
            ),
            mode: InsertMode.insertOrReplace,
          );
      for (final item in meal.items) {
        await restoreMealItem(item);
      }
    });
  }

  /// Moves a meal item to another meal.
  Future<void> moveMealItem({
    required int itemId,
    required int targetMealId,
  }) async {
    await (db.update(db.mealItems)..where((i) => i.id.equals(itemId))).write(
      MealItemsCompanion(
        mealId: Value(targetMealId),
      ),
    );
  }

  /// Records title in meal title history.
  Future<void> _recordTitleHistory(String title) async {
    if (title.isEmpty) return;
    try {
      final now = DateTime.now();
      final existing = await (db.select(db.mealTitleHistory)
            ..where((h) => h.title.equals(title)))
          .getSingleOrNull();

      if (existing != null) {
        await (db.update(db.mealTitleHistory)
              ..where((h) => h.title.equals(title)))
            .write(
          MealTitleHistoryCompanion(
            useCount: Value(existing.useCount + 1),
            lastUsedAt: Value(now),
          ),
        );
      } else {
        await db.into(db.mealTitleHistory).insert(
              MealTitleHistoryCompanion.insert(
                title: title,
                useCount: const Value(1),
                lastUsedAt: Value(now),
              ),
            );
      }
    } catch (e, stack) {
      debugPrint('Failed to record title history: $e\n$stack');
    }
  }

  /// Returns meal title suggestions: combines user's frequent titles with default presets.
  Future<List<String>> getMealTitleSuggestions({int limit = 10}) async {
    final historyRows = await (db.select(db.mealTitleHistory)
          ..orderBy([
            (h) => OrderingTerm.desc(h.useCount),
            (h) => OrderingTerm.desc(h.lastUsedAt),
          ])
          ..limit(limit))
        .get();

    final historyTitles = historyRows.map((h) => h.title).toList();

    final result = <String>[...historyTitles];
    for (final def in defaultMealSuggestions) {
      if (!result.contains(def)) {
        result.add(def);
      }
    }
    return result.take(limit).toList();
  }
}
