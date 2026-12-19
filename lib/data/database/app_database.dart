import 'package:drift/drift.dart';
import 'package:spoonful/core/utils/persian_search.dart';
import 'package:spoonful/data/database/connection/open_connection.dart';
import 'package:spoonful/data/database/tables/barcode_products_table.dart';
import 'package:spoonful/data/database/tables/body_measurements_table.dart';
import 'package:spoonful/data/database/tables/food_overrides_table.dart';
import 'package:spoonful/data/database/tables/food_units_table.dart';
import 'package:spoonful/data/database/tables/food_usage_table.dart';
import 'package:spoonful/data/database/tables/foods_table.dart';
import 'package:spoonful/data/database/tables/meal_items_table.dart';
import 'package:spoonful/data/database/tables/meal_template_items_table.dart';
import 'package:spoonful/data/database/tables/meal_templates_table.dart';
import 'package:spoonful/data/database/tables/meal_title_history_table.dart';
import 'package:spoonful/data/database/tables/meals_table.dart';
import 'package:spoonful/data/database/tables/settings_table.dart';
import 'package:spoonful/data/database/tables/water_logs_table.dart';
import 'package:spoonful/data/database/tables/weight_entries_table.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  Foods,
  FoodUnits,
  FoodOverrides,
  FoodUsage,
  Meals,
  MealItems,
  MealTemplates,
  MealTemplateItems,
  WeightEntries,
  WaterLogs,
  BodyMeasurements,
  BarcodeProducts,
  Settings,
  MealTitleHistory,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) async {
        await m.createAll();
        await customStatement(
          'CREATE UNIQUE INDEX IF NOT EXISTS foods_seed_key_uidx '
          'ON foods (seed_key) WHERE seed_key IS NOT NULL',
        );
      },
      onUpgrade: (m, from, to) async {
        if (from < 2) {
          // 1. Add new columns to foods
          await m.addColumn(foods, foods.nameFaNorm);
          await m.addColumn(foods, foods.seedKey);
          await m.addColumn(foods, foods.source);

          // Backfill normalized names for existing rows
          final existingFoods = await select(foods).get();
          for (final row in existingFoods) {
            await (update(foods)..where((f) => f.id.equals(row.id))).write(
              FoodsCompanion(
                nameFaNorm: Value(PersianSearch.normalize(row.nameFa)),
              ),
            );
          }

          await customStatement(
            'CREATE INDEX IF NOT EXISTS food_name_fa_norm_idx '
            'ON foods (name_fa_norm)',
          );
          await customStatement(
            'CREATE UNIQUE INDEX IF NOT EXISTS foods_seed_key_uidx '
            'ON foods (seed_key) WHERE seed_key IS NOT NULL',
          );

          // 2. Add new columns to settings
          await m.addColumn(settings, settings.activityLevel);
          await m.addColumn(settings, settings.goalRateKgPerWeek);
          await m.addColumn(settings, settings.seedVersion);
          await m.addColumn(settings, settings.lastAutoBackupAt);
          await m.addColumn(settings, settings.remindersEnabled);
          await m.addColumn(settings, settings.reminderTime1);
          await m.addColumn(settings, settings.reminderTime2);
          await m.addColumn(settings, settings.onboardingCompleted);

          // 3. Create new v2 tables
          await m.createTable(foodOverrides);
          await m.createTable(foodUsage);
          await m.createTable(mealTemplates);
          await m.createTable(mealTemplateItems);
          await m.createTable(waterLogs);
          await m.createTable(bodyMeasurements);
          await m.createTable(barcodeProducts);

          // 4. Dedupe weight_entries before adding unique index on date
          await customStatement(
            'DELETE FROM weight_entries WHERE id NOT IN ('
            'SELECT MAX(id) FROM weight_entries GROUP BY date)',
          );
          await customStatement('DROP INDEX IF EXISTS weight_date_idx');
          await customStatement(
            'CREATE UNIQUE INDEX IF NOT EXISTS weight_date_uidx '
            'ON weight_entries (date)',
          );
        }
      },
      beforeOpen: (details) async {
        // Enable SQLite foreign key constraints and cascade deletes
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
  }
}
