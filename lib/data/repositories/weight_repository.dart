import 'package:drift/drift.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/domain/models/weight_models.dart';

class WeightRepository {
  final AppDatabase db;

  WeightRepository(this.db);

  /// Converts a Drift [WeightEntry] row to our [WeightEntryEntity] domain entity.
  WeightEntryEntity _mapRowToEntity(WeightEntry row) {
    return WeightEntryEntity(
      id: row.id,
      date: row.date,
      weightKg: row.weightKg,
      note: row.note,
      createdAt: row.createdAt,
    );
  }

  /// Calculates the ISO start date string for an inclusive N-day filter.
  String? _getStartDateIso(WeightPeriodFilter filter) {
    if (filter.days == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final cutoff = DateTime(today.year, today.month, today.day - (filter.days! - 1));
    final y = cutoff.year.toString().padLeft(4, '0');
    final m = cutoff.month.toString().padLeft(2, '0');
    final d = cutoff.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Watches all weight entries sorted chronologically (ascending date) for charts.
  Stream<List<WeightEntryEntity>> watchWeightEntries({
    WeightPeriodFilter filter = WeightPeriodFilter.allTime,
  }) {
    final query = db.select(db.weightEntries)
      ..orderBy([
        (w) => OrderingTerm(expression: w.date, mode: OrderingMode.asc),
        (w) => OrderingTerm(expression: w.id, mode: OrderingMode.asc),
      ]);

    final startIso = _getStartDateIso(filter);
    if (startIso != null) {
      query.where((w) => w.date.isBiggerOrEqualValue(startIso));
    }

    return query.watch().map((rows) => rows.map(_mapRowToEntity).toList());
  }

  /// Watches all weight entries sorted descending (newest first) for history lists.
  Stream<List<WeightEntryEntity>> watchWeightEntriesDescending({
    WeightPeriodFilter filter = WeightPeriodFilter.allTime,
  }) {
    final query = db.select(db.weightEntries)
      ..orderBy([
        (w) => OrderingTerm(expression: w.date, mode: OrderingMode.desc),
        (w) => OrderingTerm(expression: w.id, mode: OrderingMode.desc),
      ]);

    final startIso = _getStartDateIso(filter);
    if (startIso != null) {
      query.where((w) => w.date.isBiggerOrEqualValue(startIso));
    }

    return query.watch().map((rows) => rows.map(_mapRowToEntity).toList());
  }

  /// Fetches weight entries list sorted chronologically.
  Future<List<WeightEntryEntity>> getWeightEntries({
    WeightPeriodFilter filter = WeightPeriodFilter.allTime,
  }) async {
    final query = db.select(db.weightEntries)
      ..orderBy([
        (w) => OrderingTerm(expression: w.date, mode: OrderingMode.asc),
        (w) => OrderingTerm(expression: w.id, mode: OrderingMode.asc),
      ]);

    final startIso = _getStartDateIso(filter);
    if (startIso != null) {
      query.where((w) => w.date.isBiggerOrEqualValue(startIso));
    }

    final rows = await query.get();
    return rows.map(_mapRowToEntity).toList();
  }

  /// Upserts a weight entry for a given ISO date atomically.
  /// If duplicate entries ever exist for the same date, updates the newest
  /// and removes stale duplicates.
  Future<int> upsertWeightEntry({
    required String date,
    required double weightKg,
    String? note,
  }) async {
    return db.transaction(() async {
      final existingRows = await (db.select(db.weightEntries)
            ..where((w) => w.date.equals(date))
            ..orderBy([(w) => OrderingTerm.desc(w.id)]))
          .get();

      if (existingRows.isNotEmpty) {
        final primary = existingRows.first;
        await (db.update(db.weightEntries)
              ..where((w) => w.id.equals(primary.id)))
            .write(
          WeightEntriesCompanion(
            weightKg: Value(weightKg),
            note: Value(note),
          ),
        );
        if (existingRows.length > 1) {
          final dupIds = existingRows.skip(1).map((r) => r.id).toList();
          await (db.delete(db.weightEntries)..where((w) => w.id.isIn(dupIds)))
              .go();
        }
        return primary.id;
      } else {
        return await db.into(db.weightEntries).insert(
              WeightEntriesCompanion.insert(
                date: date,
                weightKg: weightKg,
                note: Value(note),
              ),
            );
      }
    });
  }

  /// Deletes a weight entry by its ID.
  Future<int> deleteWeightEntry(int id) async {
    return await (db.delete(db.weightEntries)..where((w) => w.id.equals(id)))
        .go();
  }

  /// Restores a deleted weight entry (for Undo SnackBar).
  Future<int> restoreWeightEntry(WeightEntryEntity entry) async {
    return await db.into(db.weightEntries).insert(
          WeightEntriesCompanion.insert(
            id: Value(entry.id),
            date: entry.date,
            weightKg: entry.weightKg,
            note: Value(entry.note),
            createdAt: Value(entry.createdAt),
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  /// Gets the most recent weight entry.
  Future<WeightEntryEntity?> getLatestWeight() async {
    final row = await (db.select(db.weightEntries)
          ..orderBy([
            (w) => OrderingTerm(expression: w.date, mode: OrderingMode.desc),
            (w) => OrderingTerm(expression: w.id, mode: OrderingMode.desc),
          ])
          ..limit(1))
        .getSingleOrNull();

    return row != null ? _mapRowToEntity(row) : null;
  }

  /// Computes weight trend statistics from a list of chronologically sorted entries.
  WeightStats computeStats(
    List<WeightEntryEntity> entries, {
    double? goalWeight,
  }) {
    if (entries.isEmpty) {
      return WeightStats(goalWeight: goalWeight);
    }

    final current = entries.last.weightKg;
    final start = entries.first.weightKg;
    final totalChange = current - start;

    double minW = entries.first.weightKg;
    double maxW = entries.first.weightKg;
    for (final e in entries) {
      if (e.weightKg < minW) minW = e.weightKg;
      if (e.weightKg > maxW) maxW = e.weightKg;
    }

    // Calculate 7-day change: find an entry approximately 7 days prior to latest
    double? change7Days;
    if (entries.length > 1) {
      final latestDate = DateTime.parse(entries.last.date);
      final sevenDaysAgo = latestDate.subtract(const Duration(days: 7));
      // Look for the closest entry on or before 7 days ago
      WeightEntryEntity? entryNear7Days;
      for (final e in entries.reversed) {
        final d = DateTime.parse(e.date);
        if (d.isBefore(sevenDaysAgo) || d.isAtSameMomentAs(sevenDaysAgo)) {
          entryNear7Days = e;
          break;
        }
      }
      if (entryNear7Days != null) {
        change7Days = current - entryNear7Days.weightKg;
      }
    }

    return WeightStats(
      currentWeight: current,
      startWeight: start,
      goalWeight: goalWeight,
      totalChange: totalChange,
      change7Days: change7Days,
      minWeight: minW,
      maxWeight: maxW,
      count: entries.length,
    );
  }
}
