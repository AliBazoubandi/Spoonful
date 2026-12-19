import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:spoonful/data/database/app_database.dart';

/// Loads seed foods from assets/seed/foods.json into SQLite on first launch
class SeedLoader {
  SeedLoader._();

  static const String assetPath = 'assets/seed/foods.json';

  /// Seeds database if foods table is empty
  static Future<int> loadAndSeedIfEmpty(
    AppDatabase db, {
    String? jsonContent,
  }) async {
    final existingCount = await (db.select(db.foods)..limit(1)).get();
    if (existingCount.isNotEmpty) {
      return 0; // Already seeded
    }

    final rawJson = jsonContent ?? await rootBundle.loadString(assetPath);
    return seedFromJson(db, rawJson);
  }

  /// Parses JSON string and inserts foods & units in a single transaction
  static Future<int> seedFromJson(AppDatabase db, String rawJson) async {
    final List<dynamic> list = jsonDecode(rawJson) as List<dynamic>;
    int count = 0;

    await db.transaction(() async {
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        if (!item.containsKey('nameFa')) continue;

        final nameFa = item['nameFa'] as String;
        final category = item['category'] as String? ?? 'custom';
        final emoji = item['emoji'] as String? ?? '🥄';
        final defaultUnitType = item['defaultUnitType'] as String? ?? 'gram';
        final nutritionBasis = item['nutritionBasis'] as String? ?? 'per100g';
        final kcalPer100g = (item['kcalPer100g'] as num?)?.toDouble();
        final proteinPer100g = (item['proteinPer100g'] as num?)?.toDouble();
        final carbsPer100g = (item['carbsPer100g'] as num?)?.toDouble();
        final fatPer100g = (item['fatPer100g'] as num?)?.toDouble();
        final verified = item['verified'] as bool? ?? true;

        final foodId = await db.into(db.foods).insert(
              FoodsCompanion.insert(
                nameFa: nameFa,
                category: category,
                defaultUnitType: defaultUnitType,
                nutritionBasis: nutritionBasis,
                kcalPer100g: Value(kcalPer100g),
                proteinPer100g: Value(proteinPer100g),
                carbsPer100g: Value(carbsPer100g),
                fatPer100g: Value(fatPer100g),
                emoji: Value(emoji),
                isCustom: const Value(false),
                isFavorite: const Value(false),
                isHidden: const Value(false),
                verified: Value(verified),
              ),
            );

        // Insert units
        final units = item['units'] as List<dynamic>?;
        if (units != null) {
          for (final u in units) {
            if (u is! Map<String, dynamic>) continue;
            final unitType = u['unitType'] as String? ?? 'gram';
            final gramsPerUnit = (u['gramsPerUnit'] as num?)?.toDouble();
            final kcalPerUnit = (u['kcalPerUnit'] as num?)?.toDouble();
            final proteinPerUnit = (u['proteinPerUnit'] as num?)?.toDouble();
            final carbsPerUnit = (u['carbsPerUnit'] as num?)?.toDouble();
            final fatPerUnit = (u['fatPerUnit'] as num?)?.toDouble();

            await db.into(db.foodUnits).insert(
                  FoodUnitsCompanion.insert(
                    foodId: foodId,
                    unitType: unitType,
                    gramsPerUnit: Value(gramsPerUnit),
                    kcalPerUnit: Value(kcalPerUnit),
                    proteinPerUnit: Value(proteinPerUnit),
                    carbsPerUnit: Value(carbsPerUnit),
                    fatPerUnit: Value(fatPerUnit),
                  ),
                );
          }
        }

        count++;
      }
    });

    return count;
  }
}
