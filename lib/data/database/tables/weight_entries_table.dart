import 'package:drift/drift.dart';

@TableIndex(name: 'weight_date_idx', columns: {#date})
class WeightEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get date => text()(); // Gregorian ISO string: YYYY-MM-DD
  RealColumn get weightKg => real()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
