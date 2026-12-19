import 'package:drift/drift.dart';
import 'package:spoonful/data/database/tables/foods_table.dart';

/// Tracks recency, frequency, and last logged quantity/unit per food.
class FoodUsage extends Table {
  IntColumn get foodId =>
      integer().references(Foods, #id, onDelete: KeyAction.cascade)();
  RealColumn get lastQuantity => real()();
  TextColumn get lastUnitType => text()();
  IntColumn get useCount => integer().withDefault(const Constant(1))();
  DateTimeColumn get lastUsedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {foodId};
}
