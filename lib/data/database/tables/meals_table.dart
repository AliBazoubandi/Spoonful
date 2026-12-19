import 'package:drift/drift.dart';

@TableIndex(name: 'meal_date_idx', columns: {#date})
class Meals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get date => text()(); // Gregorian ISO string: YYYY-MM-DD
  TextColumn get title => text()(); // e.g. صبحانه, ناهار, شام, یه سیب عصرونه
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get time => text().nullable()(); // e.g. "13:30"
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
