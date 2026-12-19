import 'dart:io';
import 'package:drift/drift.dart' show InsertMode, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/data/database/seed_loader.dart';
import 'package:spoonful/data/repositories/food_repository.dart';
import 'package:spoonful/data/repositories/meal_repository.dart';
import 'package:spoonful/data/repositories/template_repository.dart';
import 'package:spoonful/data/repositories/wellness_repository.dart';
import 'package:spoonful/domain/models/insights_models.dart';
import 'package:spoonful/domain/models/weight_models.dart';

void main() {
  test('Seed v2 asset loads 120 valid foods and preserves favorites on re-run', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async => db.close());

    final jsonStr = await File('assets/seed/foods.json').readAsString();
    final inserted = await SeedLoader.loadAndSeedIfEmpty(db, jsonContent: jsonStr);
    expect(inserted, 120);

    final foodRepo = FoodRepository(db);
    // Multi-token search
    final kebab = await foodRepo.searchFoods(query: 'چلو کباب');
    expect(kebab.isNotEmpty, isTrue);

    // Favorite & override survive additive reload
    final target = kebab.first;
    await foodRepo.toggleFavorite(target.food.id, true);
    await foodRepo.saveFoodOverride(
      foodId: target.food.id,
      kcalPer100g: 999,
      proteinPer100g: 50,
    );

    final reloaded = await foodRepo.getFoodById(target.food.id);
    expect(reloaded?.food.hasOverride, isTrue);
    expect(reloaded?.food.kcalPer100g, 999);

    await SeedLoader.seedFromJson(db, jsonStr);
    final afterReseed = await foodRepo.getFoodById(target.food.id);
    expect(afterReseed?.food.isFavorite, isTrue);
    expect(afterReseed?.food.hasOverride, isTrue);
    expect(afterReseed?.food.kcalPer100g, 999);

    await foodRepo.clearFoodOverride(target.food.id);
    final afterClear = await foodRepo.getFoodById(target.food.id);
    expect(afterClear?.food.hasOverride, isFalse);
  });

  test('Templates, repeat yesterday, batch items, food usage, water, measurements, barcodes', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async => db.close());

    final foodId = await db.into(db.foods).insert(
          FoodsCompanion.insert(
            nameFa: 'تخم مرغ آب‌پز',
            category: 'proteinDairy',
            defaultUnitType: 'piece',
            nutritionBasis: 'perUnit',
          ),
        );

    final mealRepo = MealRepository(db);
    final mealId = await mealRepo.createMeal(date: '2026-10-01', title: 'صبحانه');
    await mealRepo.addMealItemsBatch(
      mealId: mealId,
      items: [
        (
          foodId: foodId,
          foodNameSnapshot: 'تخم مرغ آب‌پز',
          quantity: 2,
          unitType: 'piece',
          grams: 100.0,
          kcal: 156,
          protein: 12.6,
          carbs: 1.2,
          fat: 10.6,
        ),
      ],
    );

    // Recent foods & usage recorded
    final recents = await FoodRepository(db).getRecentAndFrequentFoods();
    expect(recents.length, 1);
    final usage = await FoodRepository(db).getFoodUsage(foodId);
    expect(usage?.lastQuantity, 2);

    // Repeat yesterday
    final copied = await mealRepo.copyMealsFromDate(
      sourceIso: '2026-10-01',
      targetIso: '2026-10-02',
    );
    expect(copied, 1);
    final day2 = await mealRepo.getMealsForDate('2026-10-02');
    expect(day2.first.items.length, 1);

    // Save & apply template
    final tplRepo = TemplateRepository(db);
    final tplId = await tplRepo.saveMealAsTemplate(
      name: 'صبحانه پروتئینی',
      items: day2.first.items,
    );
    final templates = await tplRepo.getTemplates();
    expect(templates.first.id, tplId);
    await tplRepo.applyTemplateToDate(
      template: templates.first,
      dateIso: '2026-10-03',
    );
    final day3 = await mealRepo.getMealsForDate('2026-10-03');
    expect(day3.first.totalKcal, 156);

    // Water & Body Measurements & Barcode Cache
    final wellness = WellnessRepository(db);
    expect(await wellness.adjustWaterGlasses('2026-10-01', 3), 3);
    expect(await wellness.adjustWaterGlasses('2026-10-01', -1), 2);
    await wellness.upsertMeasurement(date: '2026-10-01', waistCm: 84.5);
    expect((await wellness.watchMeasurements().first).first.waistCm, 84.5);
    await wellness.saveBarcodeMapping('6260123456789', foodId);
    expect(await wellness.lookupFoodIdByBarcode('6260123456789'), foodId);

    // EMA trend helper
    final ema = WeightTrendHelper.computeEma([
      WeightEntryEntity(id: 1, date: '2026-10-01', weightKg: 80.0, createdAt: DateTime(2026)),
      WeightEntryEntity(id: 2, date: '2026-10-02', weightKg: 79.0, createdAt: DateTime(2026)),
      WeightEntryEntity(id: 3, date: '2026-10-03', weightKg: 79.5, createdAt: DateTime(2026)),
    ]);
    expect(ema.length, 3);
    expect(ema[0], 80.0);
    expect(ema[1], closeTo(79.75, 0.001));
  });

  test('FigFit gzipped seed loads 17k+ pure Persian foods, units, and barcodes cleanly', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async => db.close());

    final curated = await File('assets/seed/foods.json').readAsString();
    await SeedLoader.seedFromJson(db, curated);

    // Insert legacy junk FigFit rows and mark seedVersion = 3 to verify upgrade cleanup
    await db.into(db.foods).insert(
          FoodsCompanion.insert(
            nameFa: '-',
            seedKey: const Value('ff_bad_dash'),
            category: 'custom',
            defaultUnitType: 'gram',
            nutritionBasis: 'per100g',
          ),
        );
    await db.into(db.foods).insert(
          FoodsCompanion.insert(
            nameFa: 'Lexus choco coated cream biscuits',
            seedKey: const Value('ff_bad_en'),
            category: 'custom',
            defaultUnitType: 'gram',
            nutritionBasis: 'per100g',
          ),
        );
    await db.into(db.settings).insert(
          SettingsCompanion.insert(
            id: const Value(1),
            seedVersion: const Value(3),
          ),
          mode: InsertMode.insertOrReplace,
        );

    final gzBytes = await File('assets/seed/figfit_foods.json.gz').readAsBytes();
    final inserted = await SeedLoader.loadAndSeedIfEmpty(
      db,
      figFitGzBytes: gzBytes,
    );
    expect(inserted, greaterThan(17000));

    // Legacy non-Persian rows must be gone
    final remainingBad = await db.customSelect(
      "SELECT name_fa FROM foods WHERE seed_key IN ('ff_bad_dash', 'ff_bad_en')",
    ).get();
    expect(remainingBad, isEmpty);

    // Every single FigFit food must be pure Persian with zero Latin letters
    final allFf = await db.customSelect(
      "SELECT name_fa FROM foods WHERE seed_key LIKE 'ff_%'",
    ).get();
    final latinRe = RegExp(r'[A-Za-z]');
    final persianRe = RegExp(r'[\u0600-\u06FF]');
    for (final row in allFf) {
      final name = row.data['name_fa'] as String;
      expect(latinRe.hasMatch(name), isFalse, reason: 'Unexpected Latin in: $name');
      expect(persianRe.hasMatch(name[0]), isTrue, reason: 'Must start Persian: $name');
    }

    final repo = FoodRepository(db);
    final results = await repo.searchFoods(query: 'تن ماهی', limit: 20);
    expect(results.isNotEmpty, isTrue);

    final barcodeRows = await db.select(db.barcodeProducts).get();
    expect(barcodeRows.length, greaterThan(1400));
  });
}
