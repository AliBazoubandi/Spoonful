import 'package:drift/drift.dart';
import 'package:spoonful/data/database/tables/foods_table.dart';
import 'package:spoonful/data/database/tables/meals_table.dart';

@TableIndex(name: 'meal_item_meal_id_idx', columns: {#mealId})
class MealItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get mealId => integer().references(Meals, #id, onDelete: KeyAction.cascade)();
  IntColumn get foodId => integer().nullable().references(Foods, #id, onDelete: KeyAction.setNull)();
  TextColumn get foodNameSnapshot => text()();
  RealColumn get quantity => real()();
  TextColumn get unitType => text()();
  RealColumn get grams => real().nullable()();
  RealColumn get kcal => real()();
  RealColumn get protein => real()();
  RealColumn get carbs => real()();
  RealColumn get fat => real()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
