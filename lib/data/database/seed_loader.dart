import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:spoonful/core/utils/persian_search.dart';
import 'package:spoonful/data/database/app_database.dart';

/// Loads and additively updates seed foods from assets/seed/foods.json.
class SeedLoader {
  SeedLoader._();

  static const String assetPath = 'assets/seed/foods.json';

  /// Seeds database if empty OR applies additive updates when asset version > stored seedVersion.
  static Future<int> loadAndSeedIfEmpty(
    AppDatabase db, {
    String? jsonContent,
  }) async {
    final rawJson = jsonContent ?? await rootBundle.loadString(assetPath);
    final parsed = _parseSeedPayload(rawJson);

    final settingsRow = await (db.select(db.settings)
          ..where((s) => s.id.equals(1)))
        .getSingleOrNull();
    final storedVersion = settingsRow?.seedVersion ?? 0;

    final existingFoods = await (db.select(db.foods)..limit(1)).get();
    if (existingFoods.isNotEmpty && storedVersion >= parsed.version) {
      return 0; // Already up to date
    }

    final count = await _upsertFoods(db, parsed.items);

    // Ensure settings row exists and record seedVersion
    await db.into(db.settings).insert(
          SettingsCompanion.insert(
            id: const Value(1),
            seedVersion: Value(parsed.version),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await (db.update(db.settings)..where((s) => s.id.equals(1))).write(
      SettingsCompanion(seedVersion: Value(parsed.version)),
    );

    return count;
  }

  /// Parses JSON string (supports both v2 `{version, foods}` and legacy `[...]`)
  /// and inserts/updates foods & units in a single transaction.
  static Future<int> seedFromJson(AppDatabase db, String rawJson) async {
    final parsed = _parseSeedPayload(rawJson);
    return _upsertFoods(db, parsed.items);
  }

  static _SeedPayload _parseSeedPayload(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is List<dynamic>) {
      return _SeedPayload(version: 1, items: decoded);
    }
    if (decoded is Map<String, dynamic>) {
      final version = (decoded['version'] as num?)?.toInt() ?? 1;
      final foods = decoded['foods'] as List<dynamic>? ?? const [];
      return _SeedPayload(version: version, items: foods);
    }
    return const _SeedPayload(version: 1, items: []);
  }

  static Future<int> _upsertFoods(
    AppDatabase db,
    List<dynamic> list,
  ) async {
    int count = 0;

    await db.transaction(() async {
      for (final item in list) {
        if (item is! Map<String, dynamic>) continue;
        final nameFa = item['nameFa'] as String?;
        if (nameFa == null || nameFa.trim().isEmpty) continue;

        final nameFaNorm = PersianSearch.normalize(nameFa);
        final seedKey = item['seedKey'] as String?;
        final source = item['source'] as String?;
        final category = item['category'] as String? ?? 'custom';
        final emoji = item['emoji'] as String? ?? '🥄';
        final defaultUnitType = item['defaultUnitType'] as String? ?? 'gram';
        final nutritionBasis = item['nutritionBasis'] as String? ?? 'per100g';
        final kcalPer100g = (item['kcalPer100g'] as num?)?.toDouble();
        final proteinPer100g = (item['proteinPer100g'] as num?)?.toDouble();
        final carbsPer100g = (item['carbsPer100g'] as num?)?.toDouble();
        final fatPer100g = (item['fatPer100g'] as num?)?.toDouble();
        final verified =
            (item['verified'] as bool?) ?? (source != null && source.isNotEmpty);

        // Skip negative/invalid nutrition entries defensively
        if ((kcalPer100g ?? 0) < 0 ||
            (proteinPer100g ?? 0) < 0 ||
            (carbsPer100g ?? 0) < 0 ||
            (fatPer100g ?? 0) < 0) {
          continue;
        }

        // Check existing by seedKey first, then by exact non-custom nameFa
        Food? existing;
        if (seedKey != null && seedKey.isNotEmpty) {
          existing = await (db.select(db.foods)
                ..where((f) => f.seedKey.equals(seedKey)))
              .getSingleOrNull();
        }
        existing ??= await (db.select(db.foods)
              ..where((f) =>
                  f.nameFaNorm.equals(nameFaNorm) & f.isCustom.equals(false))
              ..limit(1))
            .getSingleOrNull();

        int foodId;
        if (existing != null) {
          // Preserve user's isFavorite, isHidden, and any food_overrides rows
          foodId = existing.id;
          await (db.update(db.foods)..where((f) => f.id.equals(foodId))).write(
            FoodsCompanion(
              nameFa: Value(nameFa),
              nameFaNorm: Value(nameFaNorm),
              seedKey: Value(seedKey ?? existing.seedKey),
              source: Value(source ?? existing.source),
              category: Value(category),
              defaultUnitType: Value(defaultUnitType),
              nutritionBasis: Value(nutritionBasis),
              kcalPer100g: Value(kcalPer100g),
              proteinPer100g: Value(proteinPer100g),
              carbsPer100g: Value(carbsPer100g),
              fatPer100g: Value(fatPer100g),
              emoji: Value(emoji),
              verified: Value(verified),
            ),
          );
          await (db.delete(db.foodUnits)..where((u) => u.foodId.equals(foodId)))
              .go();
        } else {
          foodId = await db.into(db.foods).insert(
                FoodsCompanion.insert(
                  nameFa: nameFa,
                  nameFaNorm: Value(nameFaNorm),
                  seedKey: Value(seedKey),
                  source: Value(source),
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
        }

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

class _SeedPayload {
  final int version;
  final List<dynamic> items;
  const _SeedPayload({required this.version, required this.items});
}
