import 'package:drift/drift.dart';
import 'package:spoonful/data/database/tables/foods_table.dart';

@TableIndex(name: 'food_unit_food_id_idx', columns: {#foodId})
class FoodUnits extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get foodId => integer().references(Foods, #id, onDelete: KeyAction.cascade)();
  TextColumn get unitType => text()();
  RealColumn get gramsPerUnit => real().nullable()();
  RealColumn get kcalPerUnit => real().nullable()();
  RealColumn get proteinPerUnit => real().nullable()();
  RealColumn get carbsPerUnit => real().nullable()();
  RealColumn get fatPerUnit => real().nullable()();
}
