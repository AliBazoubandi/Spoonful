import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:spoonful/core/utils/persian_search.dart';
import 'package:spoonful/data/database/app_database.dart';

/// Loads and additively updates seed foods from assets/seed/foods.json
/// and the bundled FigFit Persian food database (assets/seed/figfit_foods.json.gz).
class SeedLoader {
  SeedLoader._();

  static const String assetPath = 'assets/seed/foods.json';
  static const String figFitAssetPath = 'assets/seed/figfit_foods.json.gz';
  static const int currentSeedVersion = 4;

  /// Seeds database if empty OR applies additive updates when asset version > stored seedVersion.
  /// When [jsonContent] is provided (e.g., tests), only that JSON payload is loaded.
  static Future<int> loadAndSeedIfEmpty(
    AppDatabase db, {
    String? jsonContent,
    List<int>? figFitGzBytes,
  }) async {
    if (jsonContent != null) {
      final parsed = _parseSeedPayload(jsonContent);
      final settingsRow = await (db.select(db.settings)
            ..where((s) => s.id.equals(1)))
          .getSingleOrNull();
      final storedVersion = settingsRow?.seedVersion ?? 0;
      final existingFoods = await (db.select(db.foods)..limit(1)).get();
      if (existingFoods.isNotEmpty && storedVersion >= parsed.version) {
        return 0;
      }
      final count = await _upsertFoods(db, parsed.items);
      await _saveSeedVersion(db, parsed.version);
      return count;
    }

    final settingsRow = await (db.select(db.settings)
          ..where((s) => s.id.equals(1)))
        .getSingleOrNull();
    final storedVersion = settingsRow?.seedVersion ?? 0;

    final existingFoods = await (db.select(db.foods)..limit(1)).get();
    if (existingFoods.isNotEmpty && storedVersion >= currentSeedVersion) {
      return 0; // Already up to date
    }

    int totalCount = 0;

    // 1. Load curated Spoonful Iranian foods (v2)
    if (existingFoods.isEmpty || storedVersion < 2) {
      final rawJson = await rootBundle.loadString(assetPath);
      final parsed = _parseSeedPayload(rawJson);
      totalCount += await _upsertFoods(db, parsed.items);
    }

    // 2. Load FigFit pure-Persian food database + units + barcodes (v3/v4)
    if (storedVersion < 4) {
      // Remove any previously seeded non-Persian / symbol-only FigFit rows
      if (storedVersion > 0 && storedVersion < 4) {
        await _removeNonPersianFigFitRows(db);
      }
      try {
        final bytes = figFitGzBytes ??
            (await rootBundle.load(figFitAssetPath)).buffer.asUint8List();
        totalCount += await seedFigFitFromGzipBytes(db, bytes);
      } catch (e, stack) {
        debugPrint('Failed to load FigFit seed asset: $e\n$stack');
      }
    }

    await _saveSeedVersion(db, currentSeedVersion);
    return totalCount;
  }

  static final RegExp _persianCharRe = RegExp(r'[\u0600-\u06FF]');
  static final RegExp _latinCharRe = RegExp(r'[A-Za-z]');
  static final RegExp _bidiRe = RegExp(r'[\u200E\u200F\u202A-\u202E\u2066-\u2069\uFEFF]');

  static Future<void> _removeNonPersianFigFitRows(AppDatabase db) async {
    final rows = await db.customSelect(
      "SELECT id, name_fa FROM foods WHERE is_custom = 0 AND seed_key LIKE 'ff_%'",
    ).get();

    final idsToDelete = <int>[];
    final updates = <(int, String, String)>[];

    for (final r in rows) {
      final id = (r.data['id'] as num).toInt();
      final name = (r.data['name_fa'] as String? ?? '').trim();
      final cleaned = name
          .replaceAll(_bidiRe, '')
          .replaceAll(RegExp(r'^\s*[\u200C\u200D\-_.,،/:؛]+\s*|\s*[\u200C\u200D\-_.,،/:؛]+\s*$'), '')
          .trim();

      final hasLatin = _latinCharRe.hasMatch(cleaned);
      final persianCount = _persianCharRe.allMatches(cleaned).length;
      final startsWithPersian =
          cleaned.isNotEmpty && _persianCharRe.hasMatch(cleaned[0]);

      if (cleaned.length < 2 || hasLatin || persianCount < 2 || !startsWithPersian) {
        idsToDelete.add(id);
      } else if (cleaned != name) {
        updates.add((id, cleaned, PersianSearch.normalize(cleaned)));
      }
    }

    await db.transaction(() async {
      if (idsToDelete.isNotEmpty) {
        for (int i = 0; i < idsToDelete.length; i += 400) {
          final chunk = idsToDelete.skip(i).take(400).toList();
          await (db.delete(db.foods)..where((f) => f.id.isIn(chunk))).go();
        }
      }
      for (final u in updates) {
        await (db.update(db.foods)..where((f) => f.id.equals(u.$1))).write(
          FoodsCompanion(
            nameFa: Value(u.$2),
            nameFaNorm: Value(u.$3),
          ),
        );
      }
    });
  }

  static Future<void> _saveSeedVersion(AppDatabase db, int version) async {
    await db.into(db.settings).insert(
          SettingsCompanion.insert(
            id: const Value(1),
            seedVersion: Value(version),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await (db.update(db.settings)..where((s) => s.id.equals(1))).write(
      SettingsCompanion(seedVersion: Value(version)),
    );
  }

  /// Parses compact gzipped FigFit JSON payload and batch-inserts foods, units, and barcodes.
  static Future<int> seedFigFitFromGzipBytes(
    AppDatabase db,
    List<int> gzBytes,
  ) async {
    final jsonString = utf8.decode(gzip.decode(gzBytes));
    final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
    final foodsList = decoded['foods'] as List<dynamic>? ?? const [];
    if (foodsList.isEmpty) return 0;

    // Build set of already-existing normalized non-custom names and seedKeys
    // so we skip duplicates without overwriting curated dishes, favorites, or overrides.
    final existingRows = await db.customSelect(
      'SELECT seed_key, name_fa_norm FROM foods WHERE is_custom = 0',
    ).get();
    final existingKeys = <String>{};
    final existingNorms = <String>{};
    for (final r in existingRows) {
      final sk = r.data['seed_key'] as String?;
      final nm = r.data['name_fa_norm'] as String?;
      if (sk != null && sk.isNotEmpty) existingKeys.add(sk);
      if (nm != null && nm.isNotEmpty) existingNorms.add(nm);
    }

    final foodCompanions = <FoodsCompanion>[];
    final pendingMeta = <({
      String seedKey,
      List<dynamic> units,
      List<dynamic> barcodes,
    })>[];

    for (final raw in foodsList) {
      if (raw is! List<dynamic> || raw.length < 13) continue;
      final seedKey = raw[0] as String;
      final nameFa = raw[1] as String;
      final nameFaNorm = raw[2] as String;
      if (existingKeys.contains(seedKey) || existingNorms.contains(nameFaNorm)) {
        continue;
      }

      final category = raw[3] as String;
      final emoji = raw[4] as String;
      final defaultUnitType = raw[5] as String;
      final kcal = (raw[6] as num).toDouble();
      final protein = (raw[7] as num).toDouble();
      final carbs = (raw[8] as num).toDouble();
      final fat = (raw[9] as num).toDouble();
      final source = raw[10] as String;
      final units = raw[11] as List<dynamic>;
      final barcodes = raw[12] as List<dynamic>;

      foodCompanions.add(
        FoodsCompanion.insert(
          nameFa: nameFa,
          nameFaNorm: Value(nameFaNorm),
          seedKey: Value(seedKey),
          source: Value(source),
          category: category,
          defaultUnitType: defaultUnitType,
          nutritionBasis: 'per100g',
          kcalPer100g: Value(kcal),
          proteinPer100g: Value(protein),
          carbsPer100g: Value(carbs),
          fatPer100g: Value(fat),
          emoji: Value(emoji),
          isCustom: const Value(false),
          isFavorite: const Value(false),
          isHidden: const Value(false),
          verified: const Value(true),
        ),
      );
      pendingMeta.add((seedKey: seedKey, units: units, barcodes: barcodes));
      existingKeys.add(seedKey);
      existingNorms.add(nameFaNorm);
    }

    if (foodCompanions.isEmpty) return 0;

    // 1. Batch insert foods
    await db.transaction(() async {
      await db.batch((batch) {
        batch.insertAll(
          db.foods,
          foodCompanions,
          mode: InsertMode.insertOrIgnore,
        );
      });
    });

    // 2. Map seedKey -> inserted food ID
    final idRows = await db.customSelect(
      "SELECT id, seed_key FROM foods WHERE seed_key LIKE 'ff_%'",
    ).get();
    final keyToId = <String, int>{};
    for (final r in idRows) {
      final sk = r.data['seed_key'] as String?;
      final id = (r.data['id'] as num?)?.toInt();
      if (sk != null && id != null) keyToId[sk] = id;
    }

    // 3. Batch insert units and barcodes
    final unitCompanions = <FoodUnitsCompanion>[];
    final barcodeCompanions = <BarcodeProductsCompanion>[];

    for (final meta in pendingMeta) {
      final foodId = keyToId[meta.seedKey];
      if (foodId == null) continue;

      for (final u in meta.units) {
        if (u is! List<dynamic> || u.length < 2) continue;
        unitCompanions.add(
          FoodUnitsCompanion.insert(
            foodId: foodId,
            unitType: u[0] as String,
            gramsPerUnit: Value((u[1] as num).toDouble()),
          ),
        );
      }

      for (final b in meta.barcodes) {
        final code = b.toString().trim();
        if (code.isEmpty) continue;
        barcodeCompanions.add(
          BarcodeProductsCompanion.insert(
            barcode: code,
            foodId: foodId,
          ),
        );
      }
    }

    await db.transaction(() async {
      if (unitCompanions.isNotEmpty) {
        await db.batch((batch) {
          batch.insertAll(db.foodUnits, unitCompanions);
        });
      }
      if (barcodeCompanions.isNotEmpty) {
        await db.batch((batch) {
          batch.insertAll(
            db.barcodeProducts,
            barcodeCompanions,
            mode: InsertMode.insertOrIgnore,
          );
        });
      }
    });

    return foodCompanions.length;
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
