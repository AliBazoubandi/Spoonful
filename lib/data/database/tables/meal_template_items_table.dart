import 'package:drift/drift.dart';
import 'package:spoonful/data/database/tables/foods_table.dart';
import 'package:spoonful/data/database/tables/meal_templates_table.dart';

@TableIndex(name: 'template_item_template_id_idx', columns: {#templateId})
class MealTemplateItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get templateId =>
      integer().references(MealTemplates, #id, onDelete: KeyAction.cascade)();
  IntColumn get foodId =>
      integer().nullable().references(Foods, #id, onDelete: KeyAction.setNull)();
  TextColumn get foodNameSnapshot => text()();
  RealColumn get quantity => real()();
  TextColumn get unitType => text()();
  RealColumn get grams => real().nullable()();
  RealColumn get kcal => real()();
  RealColumn get protein => real()();
  RealColumn get carbs => real()();
  RealColumn get fat => real()();
}
