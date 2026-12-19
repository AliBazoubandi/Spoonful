import 'package:drift/drift.dart';
import 'package:spoonful/data/database/connection/open_connection.dart';
import 'package:spoonful/data/database/tables/food_units_table.dart';
import 'package:spoonful/data/database/tables/foods_table.dart';
import 'package:spoonful/data/database/tables/meal_items_table.dart';
import 'package:spoonful/data/database/tables/meal_title_history_table.dart';
import 'package:spoonful/data/database/tables/meals_table.dart';
import 'package:spoonful/data/database/tables/settings_table.dart';
import 'package:spoonful/data/database/tables/weight_entries_table.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Foods,
  FoodUnits,
  Meals,
  MealItems,
  WeightEntries,
  Settings,
  MealTitleHistory,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? openConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      beforeOpen: (details) async {
        // Enable SQLite foreign key constraints and cascade deletes
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
  }
}
