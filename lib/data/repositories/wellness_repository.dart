import 'package:drift/drift.dart';
import 'package:spoonful/core/constants/app_constants.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/domain/models/wellness_models.dart';

class WellnessRepository {
  final AppDatabase db;

  WellnessRepository(this.db);

  // ---- Water Logs ----

  Stream<WaterLogEntity> watchWaterForDate(String isoDate) {
    return (db.select(db.waterLogs)..where((w) => w.date.equals(isoDate)))
        .watchSingleOrNull()
        .map((row) {
      if (row == null) return WaterLogEntity(date: isoDate);
      return WaterLogEntity(
        date: row.date,
        glasses: row.glasses,
        mlPerGlass: row.mlPerGlass,
        goalGlasses: row.goalGlasses,
      );
    });
  }

  Future<WaterLogEntity> getWaterForDate(String isoDate) async {
    final row = await (db.select(db.waterLogs)
          ..where((w) => w.date.equals(isoDate)))
        .getSingleOrNull();
    if (row == null) return WaterLogEntity(date: isoDate);
    return WaterLogEntity(
      date: row.date,
      glasses: row.glasses,
      mlPerGlass: row.mlPerGlass,
      goalGlasses: row.goalGlasses,
    );
  }

  Future<void> setWaterGlasses(
    String isoDate,
    int glasses, {
    int mlPerGlass = AppConstants.defaultMlPerGlass,
    int goalGlasses = AppConstants.defaultWaterGoalGlasses,
  }) async {
    final safeGlasses = glasses.clamp(0, 40);
    await db.into(db.waterLogs).insertOnConflictUpdate(
          WaterLogsCompanion.insert(
            date: isoDate,
            glasses: Value(safeGlasses),
            mlPerGlass: Value(mlPerGlass),
            goalGlasses: Value(goalGlasses),
          ),
        );
  }

  Future<int> adjustWaterGlasses(String isoDate, int delta) async {
    final current = await getWaterForDate(isoDate);
    final next = (current.glasses + delta).clamp(0, 40);
    await setWaterGlasses(
      isoDate,
      next,
      mlPerGlass: current.mlPerGlass,
      goalGlasses: current.goalGlasses,
    );
    return next;
  }

  // ---- Body Measurements ----

  Stream<List<BodyMeasurementEntity>> watchMeasurements() {
    return (db.select(db.bodyMeasurements)
          ..orderBy([(m) => OrderingTerm.desc(m.date)]))
        .watch()
        .map(
          (rows) => rows
              .map(
                (r) => BodyMeasurementEntity(
                  id: r.id,
                  date: r.date,
                  waistCm: r.waistCm,
                  hipCm: r.hipCm,
                  chestCm: r.chestCm,
                  armCm: r.armCm,
                  note: r.note,
                  createdAt: r.createdAt,
                ),
              )
              .toList(),
        );
  }

  Future<int> upsertMeasurement({
    required String date,
    double? waistCm,
    double? hipCm,
    double? chestCm,
    double? armCm,
    String? note,
  }) async {
    final existing = await (db.select(db.bodyMeasurements)
          ..where((m) => m.date.equals(date)))
        .getSingleOrNull();

    if (existing != null) {
      await (db.update(db.bodyMeasurements)
            ..where((m) => m.id.equals(existing.id)))
          .write(
        BodyMeasurementsCompanion(
          waistCm: Value(waistCm),
          hipCm: Value(hipCm),
          chestCm: Value(chestCm),
          armCm: Value(armCm),
          note: Value(note),
        ),
      );
      return existing.id;
    }

    return db.into(db.bodyMeasurements).insert(
          BodyMeasurementsCompanion.insert(
            date: date,
            waistCm: Value(waistCm),
            hipCm: Value(hipCm),
            chestCm: Value(chestCm),
            armCm: Value(armCm),
            note: Value(note),
          ),
        );
  }

  Future<void> deleteMeasurement(int id) async {
    await (db.delete(db.bodyMeasurements)..where((m) => m.id.equals(id))).go();
  }

  // ---- Local Barcode Cache ----

  Future<int?> lookupFoodIdByBarcode(String barcode) async {
    final clean = barcode.trim();
    if (clean.isEmpty) return null;
    final row = await (db.select(db.barcodeProducts)
          ..where((b) => b.barcode.equals(clean)))
        .getSingleOrNull();
    return row?.foodId;
  }

  Future<void> saveBarcodeMapping(String barcode, int foodId) async {
    final clean = barcode.trim();
    if (clean.isEmpty) return;
    await db.into(db.barcodeProducts).insertOnConflictUpdate(
          BarcodeProductsCompanion.insert(
            barcode: clean,
            foodId: foodId,
          ),
        );
  }
}
