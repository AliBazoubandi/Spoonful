import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/data/repositories/meal_repository.dart';
import 'package:spoonful/data/repositories/wellness_repository.dart';
import 'package:spoonful/domain/services/json_backup_service.dart';

void main() {
  test('JSON backup round-trips all tables accurately', () async {
    final sourceDb = AppDatabase(NativeDatabase.memory());
    final targetDb = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      await sourceDb.close();
      await targetDb.close();
    });

    final mealRepo = MealRepository(sourceDb);
    final mealId = await mealRepo.createMeal(date: '2026-10-01', title: 'صبحانه');
    await mealRepo.addMealItem(
      mealId: mealId,
      foodNameSnapshot: 'نان سنگک',
      quantity: 2,
      unitType: 'piece',
      kcal: 180,
      protein: 6,
      carbs: 36,
      fat: 1,
    );
    await WellnessRepository(sourceDb).setWaterGlasses('2026-10-01', 5);

    final jsonStr = await JsonBackupService(sourceDb).exportToJson();
    final importResult = await JsonBackupService(targetDb).importFromJson(jsonStr);
    expect(importResult.success, isTrue);

    final restoredMeals = await MealRepository(targetDb).getMealsForDate('2026-10-01');
    expect(restoredMeals.length, 1);
    expect(restoredMeals.first.items.length, 1);
    final restoredWater = await WellnessRepository(targetDb).getWaterForDate('2026-10-01');
    expect(restoredWater.glasses, 5);
  });

  test('JSON import rejects foreign app payload and future schemaVersion', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async => db.close());
    final svc = JsonBackupService(db);

    final badApp = await svc.importFromJson('{"app":"other","tables":{}}');
    expect(badApp.success, isFalse);

    final newer = await svc.importFromJson(
      '{"app":"spoonful","schemaVersion":99,"tables":{}}',
    );
    expect(newer.success, isFalse);
  });

  test('Auto-backup writes snapshot and rotates old files cleanly', () async {
    final tempDir = await Directory.systemTemp.createTemp('spoonful_autobak_');
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      await db.close();
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    // Create 4 pre-existing fake old backups
    for (int i = 1; i <= 4; i++) {
      await File('${tempDir.path}/spoonful_auto_2025010${i}_1000.json')
          .writeAsString('{}');
    }

    final created = await JsonBackupService(db).runAutoBackupIfDue(
      lastBackupAt: DateTime.now().subtract(const Duration(days: 10)),
      backupDirOverride: tempDir,
    );
    expect(created, isNotNull);

    final remaining = tempDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();
    expect(remaining.length, 4);
  });
}
