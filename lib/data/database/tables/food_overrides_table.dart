import 'package:drift/drift.dart';
import 'package:spoonful/data/database/tables/foods_table.dart';

/// Per-user overrides for seed foods so original seed rows remain untouched.
class FoodOverrides extends Table {
  IntColumn get foodId =>
      integer().references(Foods, #id, onDelete: KeyAction.cascade)();
  RealColumn get kcalPer100g => real().nullable()();
  RealColumn get proteinPer100g => real().nullable()();
  RealColumn get carbsPer100g => real().nullable()();
  RealColumn get fatPer100g => real().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {foodId};
}
