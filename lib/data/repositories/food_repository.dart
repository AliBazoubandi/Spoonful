import 'package:drift/drift.dart';
import 'package:spoonful/core/utils/persian_search.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/domain/models/food_models.dart';

class FoodUsageInfo {
  final int foodId;
  final double lastQuantity;
  final FoodUnitType lastUnitType;
  final int useCount;
  final DateTime lastUsedAt;

  const FoodUsageInfo({
    required this.foodId,
    required this.lastQuantity,
    required this.lastUnitType,
    required this.useCount,
    required this.lastUsedAt,
  });
}

class FoodRepository {
  final AppDatabase db;

  FoodRepository(this.db);

  /// Searches foods with indexed normalized Persian multi-token matching,
  /// relevance ranking, category/favorites/hidden filters, and user overrides.
  Future<List<FoodWithUnits>> searchFoods({
    String query = '',
    FoodCategory? category,
    bool onlyFavorites = false,
    bool includeHidden = false,
    int? limit,
  }) async {
    final normQuery = PersianSearch.normalize(query);
    final tokens = normQuery.split(' ').where((t) => t.isNotEmpty).toList();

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

    // Use indexed nameFaNorm column via SQL LIKE for each token (AND match)
    if (tokens.isNotEmpty) {
      queryBuilder.where((f) {
        Expression<bool> expr = const Constant(true);
        for (final token in tokens) {
          final likePattern = '%$token%';
          expr = expr &
              (f.nameFaNorm.like(likePattern) | f.nameFa.like(likePattern));
        }
        return expr;
      });
    }

    queryBuilder.orderBy([
      (f) => OrderingTerm(expression: f.isFavorite, mode: OrderingMode.desc),
      (f) => OrderingTerm(expression: f.nameFa, mode: OrderingMode.asc),
    ]);

    var rows = await queryBuilder.get();

    // Rank results by relevance when searching
    if (normQuery.isNotEmpty && rows.length > 1) {
      final scored = rows.map((f) {
        final norm = f.nameFaNorm.isNotEmpty
            ? f.nameFaNorm
            : PersianSearch.normalize(f.nameFa);
        int score = 0;
        if (norm == normQuery) {
          score = 100;
        } else if (norm.startsWith(normQuery)) {
          score = 80;
        } else if (norm.contains(normQuery)) {
          score = 60;
        } else {
          score = 40;
        }
        if (f.isFavorite) score += 10;
        return (f, score);
      }).toList()
        ..sort((a, b) {
          final cmp = b.$2.compareTo(a.$2);
          if (cmp != 0) return cmp;
          return a.$1.nameFa.compareTo(b.$1.nameFa);
        });
      rows = scored.map((e) => e.$1).toList();
    }

    if (limit != null && limit > 0 && rows.length > limit) {
      rows = rows.take(limit).toList();
    }

    if (rows.isEmpty) return [];
    return _hydrateFoods(rows);
  }

  /// Returns recent and frequently used foods from food_usage + meal_items.
  Future<List<FoodWithUnits>> getRecentAndFrequentFoods({
    int limit = 8,
  }) async {
    final usageRows = await (db.select(db.foodUsage)
          ..orderBy([
            (u) => OrderingTerm.desc(u.useCount),
            (u) => OrderingTerm.desc(u.lastUsedAt),
          ])
          ..limit(limit))
        .get();

    if (usageRows.isEmpty) return [];

    final ids = usageRows.map((u) => u.foodId).toList();
    final foodRows = await (db.select(db.foods)
          ..where((f) => f.id.isIn(ids) & f.isHidden.equals(false)))
        .get();

    final byId = {for (final f in foodRows) f.id: f};
    final orderedRows = <Food>[];
    for (final u in usageRows) {
      final f = byId[u.foodId];
      if (f != null) orderedRows.add(f);
    }
    if (orderedRows.isEmpty) return [];
    return _hydrateFoods(orderedRows);
  }

  /// Fetches last-used quantity/unit info for a food.
  Future<FoodUsageInfo?> getFoodUsage(int foodId) async {
    final row = await (db.select(db.foodUsage)
          ..where((u) => u.foodId.equals(foodId)))
        .getSingleOrNull();
    if (row == null) return null;
    return FoodUsageInfo(
      foodId: row.foodId,
      lastQuantity: row.lastQuantity,
      lastUnitType: FoodUnitType.fromString(row.lastUnitType),
      useCount: row.useCount,
      lastUsedAt: row.lastUsedAt,
    );
  }

  /// Fetches a single food with its units and any user override applied.
  Future<FoodWithUnits?> getFoodWithUnits(int foodId) async {
    final foodRow = await (db.select(db.foods)
          ..where((f) => f.id.equals(foodId)))
        .getSingleOrNull();
    if (foodRow == null) return null;
    final list = await _hydrateFoods([foodRow]);
    return list.isNotEmpty ? list.first : null;
  }

  /// Alias for getFoodWithUnits
  Future<FoodWithUnits?> getFoodById(int foodId) => getFoodWithUnits(foodId);

  /// Saves a per-user nutrition override without mutating the original seed row.
  Future<void> saveFoodOverride({
    required int foodId,
    double? kcalPer100g,
    double? proteinPer100g,
    double? carbsPer100g,
    double? fatPer100g,
  }) async {
    await db.into(db.foodOverrides).insertOnConflictUpdate(
          FoodOverridesCompanion.insert(
            foodId: Value(foodId),
            kcalPer100g: Value(kcalPer100g),
            proteinPer100g: Value(proteinPer100g),
            carbsPer100g: Value(carbsPer100g),
            fatPer100g: Value(fatPer100g),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  /// Removes a user override so the seed food reverts to its original values.
  Future<void> clearFoodOverride(int foodId) async {
    await (db.delete(db.foodOverrides)..where((o) => o.foodId.equals(foodId)))
        .go();
  }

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
    final norm = PersianSearch.normalize(food.nameFa);
    return db.transaction(() async {
      int foodId;
      if (food.id > 0) {
        foodId = food.id;
        await (db.update(db.foods)..where((f) => f.id.equals(foodId))).write(
          FoodsCompanion(
            nameFa: Value(food.nameFa),
            nameFaNorm: Value(norm),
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
        await (db.delete(db.foodUnits)..where((u) => u.foodId.equals(foodId)))
            .go();
      } else {
        foodId = await db.into(db.foods).insert(
              FoodsCompanion.insert(
                nameFa: food.nameFa,
                nameFaNorm: Value(norm),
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
    final queryBuilder = db.select(db.foods)
      ..where((f) => f.isCustom.equals(true));
    if (!includeHidden) {
      queryBuilder.where((f) => f.isHidden.equals(false));
    }
    queryBuilder.orderBy([
      (f) => OrderingTerm.desc(f.createdAt),
      (f) => OrderingTerm.asc(f.nameFa),
    ]);
    final rows = await queryBuilder.get();
    if (rows.isEmpty) return [];
    return _hydrateFoods(rows);
  }

  /// Alias for saveCustomFood
  Future<int> insertCustomFood({
    required FoodEntity food,
    required List<FoodUnitEntity> units,
  }) =>
      saveCustomFood(food: food, units: units);

  Future<List<FoodWithUnits>> _hydrateFoods(List<Food> rows) async {
    final foodIds = rows.map((f) => f.id).toList();
    final unitRows = await (db.select(db.foodUnits)
          ..where((u) => u.foodId.isIn(foodIds)))
        .get();
    final overrideRows = await (db.select(db.foodOverrides)
          ..where((o) => o.foodId.isIn(foodIds)))
        .get();

    final unitsMap = <int, List<FoodUnitEntity>>{};
    for (final u in unitRows) {
      unitsMap.putIfAbsent(u.foodId, () => []).add(
            FoodUnitEntity(
              id: u.id,
              foodId: u.foodId,
              unitType: FoodUnitType.fromString(u.unitType),
              gramsPerUnit: u.gramsPerUnit,
              kcalPerUnit: u.kcalPerUnit,
              proteinPerUnit: u.proteinPerUnit,
              carbsPerUnit: u.carbsPerUnit,
              fatPerUnit: u.fatPerUnit,
            ),
          );
    }

    final overridesMap = {for (final o in overrideRows) o.foodId: o};

    return rows.map((f) {
      final ov = overridesMap[f.id];
      final foodEntity = FoodEntity(
        id: f.id,
        nameFa: f.nameFa,
        nameFaNorm: f.nameFaNorm,
        seedKey: f.seedKey,
        source: f.source,
        category: FoodCategory.fromString(f.category),
        defaultUnitType: FoodUnitType.fromString(f.defaultUnitType),
        nutritionBasis: NutritionBasis.fromString(f.nutritionBasis),
        kcalPer100g: ov?.kcalPer100g ?? f.kcalPer100g,
        proteinPer100g: ov?.proteinPer100g ?? f.proteinPer100g,
        carbsPer100g: ov?.carbsPer100g ?? f.carbsPer100g,
        fatPer100g: ov?.fatPer100g ?? f.fatPer100g,
        emoji: f.emoji,
        isCustom: f.isCustom,
        isFavorite: f.isFavorite,
        isHidden: f.isHidden,
        verified: f.verified,
        hasOverride: ov != null,
        createdAt: f.createdAt,
      );
      return FoodWithUnits(food: foodEntity, units: unitsMap[f.id] ?? []);
    }).toList();
  }
}
