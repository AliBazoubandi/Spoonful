import 'package:drift/drift.dart';
import 'package:spoonful/core/utils/persian_search.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/domain/models/food_models.dart';

class FoodRepository {
  final AppDatabase db;

  FoodRepository(this.db);

  /// Searches foods with Persian text normalization, category filter, and favorite filter.
  Future<List<FoodWithUnits>> searchFoods({
    String query = '',
    FoodCategory? category,
    bool onlyFavorites = false,
    bool includeHidden = false,
    int? limit,
  }) async {
    final queryBuilder = db.select(db.foods);

    if (!includeHidden) {
      queryBuilder.where((f) => f.isHidden.equals(false));
    }
    if (onlyFavorites) {
      queryBuilder.where((f) => f.isFavorite.equals(true));
    }
    if (category != null) {
      queryBuilder.where((f) => f.category.equals(category.name));
    }

    queryBuilder.orderBy([
      (f) => OrderingTerm(expression: f.isFavorite, mode: OrderingMode.desc),
      (f) => OrderingTerm(expression: f.nameFa, mode: OrderingMode.asc),
    ]);

    final rows = await queryBuilder.get();

    // Filter by Persian search normalization in memory for perfect accuracy
    var filteredRows = rows.where((f) {
      if (query.trim().isEmpty) return true;
      return PersianSearch.matches(f.nameFa, query);
    }).toList();

    if (limit != null && limit > 0 && filteredRows.length > limit) {
      filteredRows = filteredRows.take(limit).toList();
    }

    if (filteredRows.isEmpty) {
      return [];
    }

    // Load units for matching foods
    final foodIds = filteredRows.map((f) => f.id).toList();
    final unitRows = await (db.select(db.foodUnits)
          ..where((u) => u.foodId.isIn(foodIds)))
        .get();

    final Map<int, List<FoodUnitEntity>> unitsMap = {};
    for (final u in unitRows) {
      final unitEntity = FoodUnitEntity(
        id: u.id,
        foodId: u.foodId,
        unitType: FoodUnitType.fromString(u.unitType),
        gramsPerUnit: u.gramsPerUnit,
        kcalPerUnit: u.kcalPerUnit,
        proteinPerUnit: u.proteinPerUnit,
        carbsPerUnit: u.carbsPerUnit,
        fatPerUnit: u.fatPerUnit,
      );
      unitsMap.putIfAbsent(u.foodId, () => []).add(unitEntity);
    }

    return filteredRows.map((f) {
      final foodEntity = FoodEntity(
        id: f.id,
        nameFa: f.nameFa,
        category: FoodCategory.fromString(f.category),
        defaultUnitType: FoodUnitType.fromString(f.defaultUnitType),
        nutritionBasis: NutritionBasis.fromString(f.nutritionBasis),
        kcalPer100g: f.kcalPer100g,
        proteinPer100g: f.proteinPer100g,
        carbsPer100g: f.carbsPer100g,
        fatPer100g: f.fatPer100g,
        emoji: f.emoji,
        isCustom: f.isCustom,
        isFavorite: f.isFavorite,
        isHidden: f.isHidden,
        verified: f.verified,
        createdAt: f.createdAt,
      );

      return FoodWithUnits(
        food: foodEntity,
        units: unitsMap[f.id] ?? [],
      );
    }).toList();
  }

  /// Fetches a single food with its units
  Future<FoodWithUnits?> getFoodWithUnits(int foodId) async {
    final foodRow = await (db.select(db.foods)..where((f) => f.id.equals(foodId))).getSingleOrNull();
    if (foodRow == null) return null;

    final unitRows = await (db.select(db.foodUnits)..where((u) => u.foodId.equals(foodId))).get();
    final units = unitRows.map((u) {
      return FoodUnitEntity(
        id: u.id,
        foodId: u.foodId,
        unitType: FoodUnitType.fromString(u.unitType),
        gramsPerUnit: u.gramsPerUnit,
        kcalPerUnit: u.kcalPerUnit,
        proteinPerUnit: u.proteinPerUnit,
        carbsPerUnit: u.carbsPerUnit,
        fatPerUnit: u.fatPerUnit,
      );
    }).toList();

    return FoodWithUnits(
      food: FoodEntity(
        id: foodRow.id,
        nameFa: foodRow.nameFa,
        category: FoodCategory.fromString(foodRow.category),
        defaultUnitType: FoodUnitType.fromString(foodRow.defaultUnitType),
        nutritionBasis: NutritionBasis.fromString(foodRow.nutritionBasis),
        kcalPer100g: foodRow.kcalPer100g,
        proteinPer100g: foodRow.proteinPer100g,
        carbsPer100g: foodRow.carbsPer100g,
        fatPer100g: foodRow.fatPer100g,
        emoji: foodRow.emoji,
        isCustom: foodRow.isCustom,
        isFavorite: foodRow.isFavorite,
        isHidden: foodRow.isHidden,
        verified: foodRow.verified,
        createdAt: foodRow.createdAt,
      ),
      units: units,
    );
  }

  /// Alias for getFoodWithUnits
  Future<FoodWithUnits?> getFoodById(int foodId) => getFoodWithUnits(foodId);

  /// Toggles favorite status for a food
  Future<void> toggleFavorite(int foodId, bool isFavorite) async {
    await (db.update(db.foods)..where((f) => f.id.equals(foodId))).write(
      FoodsCompanion(isFavorite: Value(isFavorite)),
    );
  }

  /// Toggles hidden status for a food
  Future<void> toggleHidden(int foodId, bool isHidden) async {
    await (db.update(db.foods)..where((f) => f.id.equals(foodId))).write(
      FoodsCompanion(isHidden: Value(isHidden)),
    );
  }

  /// Saves (creates or updates) a custom food and its associated units
  Future<int> saveCustomFood({
    required FoodEntity food,
    required List<FoodUnitEntity> units,
  }) async {
    return await db.transaction(() async {
      int foodId;
      if (food.id > 0) {
        // Update existing food
        foodId = food.id;
        await (db.update(db.foods)..where((f) => f.id.equals(foodId))).write(
          FoodsCompanion(
            nameFa: Value(food.nameFa),
            category: Value(food.category.name),
            defaultUnitType: Value(food.defaultUnitType.name),
            nutritionBasis: Value(food.nutritionBasis.name),
            kcalPer100g: Value(food.kcalPer100g),
            proteinPer100g: Value(food.proteinPer100g),
            carbsPer100g: Value(food.carbsPer100g),
            fatPer100g: Value(food.fatPer100g),
            emoji: Value(food.emoji),
            isCustom: const Value(true),
          ),
        );
        // Delete old units to re-insert fresh list
        await (db.delete(db.foodUnits)..where((u) => u.foodId.equals(foodId))).go();
      } else {
        // Insert new food
        foodId = await db.into(db.foods).insert(
              FoodsCompanion.insert(
                nameFa: food.nameFa,
                category: food.category.name,
                defaultUnitType: food.defaultUnitType.name,
                nutritionBasis: food.nutritionBasis.name,
                kcalPer100g: Value(food.kcalPer100g),
                proteinPer100g: Value(food.proteinPer100g),
                carbsPer100g: Value(food.carbsPer100g),
                fatPer100g: Value(food.fatPer100g),
                emoji: Value(food.emoji),
                isCustom: const Value(true),
                isFavorite: Value(food.isFavorite),
                isHidden: const Value(false),
                verified: const Value(true),
              ),
            );
      }

      // Insert units
      for (final u in units) {
        await db.into(db.foodUnits).insert(
              FoodUnitsCompanion.insert(
                foodId: foodId,
                unitType: u.unitType.name,
                gramsPerUnit: Value(u.gramsPerUnit),
                kcalPerUnit: Value(u.kcalPerUnit),
                proteinPerUnit: Value(u.proteinPerUnit),
                carbsPerUnit: Value(u.carbsPerUnit),
                fatPerUnit: Value(u.fatPerUnit),
              ),
            );
      }

      return foodId;
    });
  }

  /// Deletes a food (and cascading units)
  Future<void> deleteFood(int foodId) async {
    await (db.delete(db.foods)..where((f) => f.id.equals(foodId))).go();
  }

  /// Fetches all custom foods created by user with their units
  Future<List<FoodWithUnits>> getCustomFoods({bool includeHidden = true}) async {
    final queryBuilder = db.select(db.foods)..where((f) => f.isCustom.equals(true));
    if (!includeHidden) {
      queryBuilder.where((f) => f.isHidden.equals(false));
    }
    queryBuilder.orderBy([
      (f) => OrderingTerm.desc(f.createdAt),
      (f) => OrderingTerm.asc(f.nameFa),
    ]);
    final rows = await queryBuilder.get();
    if (rows.isEmpty) return [];

    final foodIds = rows.map((f) => f.id).toList();
    final unitRows = await (db.select(db.foodUnits)..where((u) => u.foodId.isIn(foodIds))).get();

    final Map<int, List<FoodUnitEntity>> unitsMap = {};
    for (final u in unitRows) {
      final unitEntity = FoodUnitEntity(
        id: u.id,
        foodId: u.foodId,
        unitType: FoodUnitType.fromString(u.unitType),
        gramsPerUnit: u.gramsPerUnit,
        kcalPerUnit: u.kcalPerUnit,
        proteinPerUnit: u.proteinPerUnit,
        carbsPerUnit: u.carbsPerUnit,
        fatPerUnit: u.fatPerUnit,
      );
      unitsMap.putIfAbsent(u.foodId, () => []).add(unitEntity);
    }

    return rows.map((f) => FoodWithUnits(
      food: FoodEntity(
        id: f.id,
        nameFa: f.nameFa,
        category: FoodCategory.fromString(f.category),
        defaultUnitType: FoodUnitType.fromString(f.defaultUnitType),
        nutritionBasis: NutritionBasis.fromString(f.nutritionBasis),
        kcalPer100g: f.kcalPer100g,
        proteinPer100g: f.proteinPer100g,
        carbsPer100g: f.carbsPer100g,
        fatPer100g: f.fatPer100g,
        emoji: f.emoji,
        isCustom: f.isCustom,
        isFavorite: f.isFavorite,
        isHidden: f.isHidden,
        verified: f.verified,
        createdAt: f.createdAt,
      ),
      units: unitsMap[f.id] ?? [],
    )).toList();
  }

  /// Alias for saveCustomFood
  Future<int> insertCustomFood({
    required FoodEntity food,
    required List<FoodUnitEntity> units,
  }) =>
      saveCustomFood(food: food, units: units);
}
