import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/data/repositories/weight_repository.dart';
import 'package:spoonful/domain/models/weight_models.dart';

void main() {
  late AppDatabase db;
  late WeightRepository weightRepo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    weightRepo = WeightRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('WeightRepository Database Tests', () {
    test('Inserts a new weight entry', () async {
      final id = await weightRepo.upsertWeightEntry(
        date: '2026-09-20',
        weightKg: 75.5,
        note: 'ناشتا',
      );

      expect(id, isPositive);

      final entries = await weightRepo.getWeightEntries();
      expect(entries.length, 1);
      expect(entries.first.date, '2026-09-20');
      expect(entries.first.weightKg, 75.5);
      expect(entries.first.note, 'ناشتا');
      expect(entries.first.formattedWeight, contains('۷۵٫۵'));
    });

    test('Upserting same date updates existing record without duplicating', () async {
      await weightRepo.upsertWeightEntry(
        date: '2026-09-20',
        weightKg: 75.5,
        note: 'صبح',
      );

      await weightRepo.upsertWeightEntry(
        date: '2026-09-20',
        weightKg: 75.2,
        note: 'عصر',
      );

      final entries = await weightRepo.getWeightEntries();
      expect(entries.length, 1);
      expect(entries.first.weightKg, 75.2);
      expect(entries.first.note, 'عصر');
    });

    test('Deletes and restores a weight entry', () async {
      await weightRepo.upsertWeightEntry(
        date: '2026-09-18',
        weightKg: 76.0,
      );

      final entries = await weightRepo.getWeightEntries();
      final entry = entries.first;

      await weightRepo.deleteWeightEntry(entry.id);
      final afterDelete = await weightRepo.getWeightEntries();
      expect(afterDelete, isEmpty);

      await weightRepo.restoreWeightEntry(entry);
      final afterRestore = await weightRepo.getWeightEntries();
      expect(afterRestore.length, 1);
      expect(afterRestore.first.weightKg, 76.0);
    });

    test('Watches entries in chronological order', () async {
      await weightRepo.upsertWeightEntry(date: '2026-09-21', weightKg: 74.8);
      await weightRepo.upsertWeightEntry(date: '2026-09-19', weightKg: 75.6);
      await weightRepo.upsertWeightEntry(date: '2026-09-20', weightKg: 75.2);

      final streamList = await weightRepo.watchWeightEntries().first;
      expect(streamList.length, 3);
      expect(streamList[0].date, '2026-09-19');
      expect(streamList[1].date, '2026-09-20');
      expect(streamList[2].date, '2026-09-21');
    });

    test('Watches history entries in descending order', () async {
      await weightRepo.upsertWeightEntry(date: '2026-09-19', weightKg: 75.6);
      await weightRepo.upsertWeightEntry(date: '2026-09-21', weightKg: 74.8);

      final descList = await weightRepo.watchWeightEntriesDescending().first;
      expect(descList.length, 2);
      expect(descList[0].date, '2026-09-21');
      expect(descList[1].date, '2026-09-19');
    });

    test('Computes statistical deltas correctly', () {
      final now = DateTime.now();
      final d1 = now.subtract(const Duration(days: 10));
      final d2 = now.subtract(const Duration(days: 7));
      final d3 = now;

      final entries = [
        WeightEntryEntity(
          id: 1,
          date: d1.toIso8601String().substring(0, 10),
          weightKg: 78.0,
          createdAt: d1,
        ),
        WeightEntryEntity(
          id: 2,
          date: d2.toIso8601String().substring(0, 10),
          weightKg: 77.2,
          createdAt: d2,
        ),
        WeightEntryEntity(
          id: 3,
          date: d3.toIso8601String().substring(0, 10),
          weightKg: 76.5,
          createdAt: d3,
        ),
      ];

      final stats = weightRepo.computeStats(entries, goalWeight: 75.0);
      expect(stats.currentWeight, 76.5);
      expect(stats.startWeight, 78.0);
      expect(stats.totalChange, closeTo(-1.5, 0.001));
      expect(stats.change7Days, closeTo(-0.7, 0.001));
      expect(stats.minWeight, 76.5);
      expect(stats.maxWeight, 78.0);
      expect(stats.remainingToGoal, closeTo(1.5, 0.001));
      expect(stats.hasReachedGoal, isFalse);
    });

    test('Computes change7Days as null when all entries are within less than 7 days', () {
      final now = DateTime.now();
      final d1 = now.subtract(const Duration(days: 3));
      final d2 = now;

      final entries = [
        WeightEntryEntity(
          id: 1,
          date: d1.toIso8601String().substring(0, 10),
          weightKg: 80.0,
          createdAt: d1,
        ),
        WeightEntryEntity(
          id: 2,
          date: d2.toIso8601String().substring(0, 10),
          weightKg: 79.0,
          createdAt: d2,
        ),
      ];

      final stats = weightRepo.computeStats(entries);
      expect(stats.totalChange, -1.0);
      expect(stats.change7Days, isNull); // Must not fallback to totalChange
    });
    test('Upserting same date collapses legacy duplicates instead of throwing', () async {
      await db.into(db.weightEntries).insert(
            WeightEntriesCompanion.insert(date: '2026-09-15', weightKg: 80.0),
          );
      await db.into(db.weightEntries).insert(
            WeightEntriesCompanion.insert(date: '2026-09-15', weightKg: 79.5),
          );

      await weightRepo.upsertWeightEntry(
        date: '2026-09-15',
        weightKg: 79.2,
        note: 'تصحیح شده',
      );

      final entries = await weightRepo.getWeightEntries();
      final onDate = entries.where((e) => e.date == '2026-09-15').toList();
      expect(onDate.length, 1);
      expect(onDate.first.weightKg, 79.2);
      expect(onDate.first.note, 'تصحیح شده');
    });
  });
}
