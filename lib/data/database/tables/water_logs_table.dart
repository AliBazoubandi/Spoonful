import 'package:drift/drift.dart';

/// Daily hydration log (one row per ISO YYYY-MM-DD date).
class WaterLogs extends Table {
  TextColumn get date => text()();
  IntColumn get glasses => integer().withDefault(const Constant(0))();
  IntColumn get mlPerGlass => integer().withDefault(const Constant(250))();
  IntColumn get goalGlasses => integer().withDefault(const Constant(8))();

  @override
  Set<Column> get primaryKey => {date};
}
