import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/data/database/seed_loader.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('SeedLoader Tests', () {
    test('Loads and inserts foods from seed JSON', () async {
      final file = File('assets/seed/foods.json');
      final jsonContent = await file.readAsString();

      final count = await SeedLoader.loadAndSeedIfEmpty(
        db,
        jsonContent: jsonContent,
      );

      expect(count, greaterThan(20));

      final allFoods = await db.select(db.foods).get();
      expect(allFoods.length, count);

      final allUnits = await db.select(db.foodUnits).get();
      expect(allUnits.length, greaterThan(allFoods.length));

      // Check Sangak Bread
      final sangak = allFoods.firstWhere((f) => f.nameFa == 'نان سنگک');
      expect(sangak.category, 'breads');
      expect(sangak.kcalPer100g, 250);

      // Verify idempotency (calling again returns 0)
      final secondRunCount = await SeedLoader.loadAndSeedIfEmpty(
        db,
        jsonContent: jsonContent,
      );
      expect(secondRunCount, 0);
    });
  });
}
