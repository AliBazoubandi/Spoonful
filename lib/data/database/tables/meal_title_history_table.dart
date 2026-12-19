import 'package:drift/drift.dart';

class MealTitleHistory extends Table {
  TextColumn get title => text()();
  IntColumn get useCount => integer().withDefault(const Constant(1))();
  DateTimeColumn get lastUsedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {title};
}
