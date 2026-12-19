import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:spoonful/core/constants/app_constants.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/domain/services/backup_restore_service.dart';

class JsonBackupService {
  final AppDatabase db;

  JsonBackupService(this.db);

  /// Exports all user data to a versioned, human-readable JSON string.
  Future<String> exportToJson() async {
    final foods = await db.select(db.foods).get();
    final units = await db.select(db.foodUnits).get();
    final overrides = await db.select(db.foodOverrides).get();
    final usage = await db.select(db.foodUsage).get();
    final meals = await db.select(db.meals).get();
    final mealItems = await db.select(db.mealItems).get();
    final templates = await db.select(db.mealTemplates).get();
    final templateItems = await db.select(db.mealTemplateItems).get();
    final weights = await db.select(db.weightEntries).get();
    final water = await db.select(db.waterLogs).get();
    final measurements = await db.select(db.bodyMeasurements).get();
    final barcodes = await db.select(db.barcodeProducts).get();
    final settings = await db.select(db.settings).get();
    final titles = await db.select(db.mealTitleHistory).get();

    final payload = {
      'app': 'spoonful',
      'appVersion': AppConstants.appVersion,
      'schemaVersion': db.schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'tables': {
        'foods': foods.map((r) => r.toJson()).toList(),
        'food_units': units.map((r) => r.toJson()).toList(),
        'food_overrides': overrides.map((r) => r.toJson()).toList(),
        'food_usage': usage.map((r) => r.toJson()).toList(),
        'meals': meals.map((r) => r.toJson()).toList(),
        'meal_items': mealItems.map((r) => r.toJson()).toList(),
        'meal_templates': templates.map((r) => r.toJson()).toList(),
        'meal_template_items': templateItems.map((r) => r.toJson()).toList(),
        'weight_entries': weights.map((r) => r.toJson()).toList(),
        'water_logs': water.map((r) => r.toJson()).toList(),
        'body_measurements': measurements.map((r) => r.toJson()).toList(),
        'barcode_products': barcodes.map((r) => r.toJson()).toList(),
        'settings': settings.map((r) => r.toJson()).toList(),
        'meal_title_history': titles.map((r) => r.toJson()).toList(),
      },
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Imports a previously exported JSON backup inside a single transaction.
  Future<RestoreResult> importFromJson(String rawJson) async {
    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    } catch (_) {
      return const RestoreResult.failure('فایل JSON نامعتبر است.');
    }

    if (decoded['app'] != 'spoonful' || decoded['tables'] is! Map) {
      return const RestoreResult.failure(
        'این فایل متعلق به برنامه قاشق سرپر نیست.',
      );
    }

    final schemaVer = (decoded['schemaVersion'] as num?)?.toInt() ?? 0;
    if (schemaVer > db.schemaVersion) {
      return const RestoreResult.failure(
        'این فایل پشتیبان متعلق به نسخه جدیدتری از برنامه است.',
      );
    }

    final tables = decoded['tables'] as Map<String, dynamic>;

    List<Map<String, dynamic>> rowsOf(String key) {
      final list = tables[key];
      if (list is! List) return const [];
      return list.whereType<Map<String, dynamic>>().toList();
    }

    try {
      await db.transaction(() async {
        // Delete child tables before parent tables
        await db.delete(db.mealTemplateItems).go();
        await db.delete(db.mealTemplates).go();
        await db.delete(db.mealItems).go();
        await db.delete(db.meals).go();
        await db.delete(db.barcodeProducts).go();
        await db.delete(db.foodOverrides).go();
        await db.delete(db.foodUsage).go();
        await db.delete(db.foodUnits).go();
        await db.delete(db.foods).go();
        await db.delete(db.weightEntries).go();
        await db.delete(db.waterLogs).go();
        await db.delete(db.bodyMeasurements).go();
        await db.delete(db.settings).go();
        await db.delete(db.mealTitleHistory).go();

        for (final r in rowsOf('foods')) {
          await db.into(db.foods).insert(Food.fromJson(r), mode: InsertMode.insertOrReplace);
        }
        for (final r in rowsOf('food_units')) {
          await db.into(db.foodUnits).insert(FoodUnit.fromJson(r), mode: InsertMode.insertOrReplace);
        }
        for (final r in rowsOf('food_overrides')) {
          await db.into(db.foodOverrides).insert(FoodOverride.fromJson(r), mode: InsertMode.insertOrReplace);
        }
        for (final r in rowsOf('food_usage')) {
          await db.into(db.foodUsage).insert(FoodUsageData.fromJson(r), mode: InsertMode.insertOrReplace);
        }
        for (final r in rowsOf('meals')) {
          await db.into(db.meals).insert(Meal.fromJson(r), mode: InsertMode.insertOrReplace);
        }
        for (final r in rowsOf('meal_items')) {
          await db.into(db.mealItems).insert(MealItem.fromJson(r), mode: InsertMode.insertOrReplace);
        }
        for (final r in rowsOf('meal_templates')) {
          await db.into(db.mealTemplates).insert(MealTemplate.fromJson(r), mode: InsertMode.insertOrReplace);
        }
        for (final r in rowsOf('meal_template_items')) {
          await db.into(db.mealTemplateItems).insert(MealTemplateItem.fromJson(r), mode: InsertMode.insertOrReplace);
        }
        for (final r in rowsOf('weight_entries')) {
          await db.into(db.weightEntries).insert(WeightEntry.fromJson(r), mode: InsertMode.insertOrReplace);
        }
        for (final r in rowsOf('water_logs')) {
          await db.into(db.waterLogs).insert(WaterLog.fromJson(r), mode: InsertMode.insertOrReplace);
        }
        for (final r in rowsOf('body_measurements')) {
          await db.into(db.bodyMeasurements).insert(BodyMeasurement.fromJson(r), mode: InsertMode.insertOrReplace);
        }
        for (final r in rowsOf('barcode_products')) {
          await db.into(db.barcodeProducts).insert(BarcodeProduct.fromJson(r), mode: InsertMode.insertOrReplace);
        }
        for (final r in rowsOf('settings')) {
          await db.into(db.settings).insert(Setting.fromJson(r), mode: InsertMode.insertOrReplace);
        }
        for (final r in rowsOf('meal_title_history')) {
          await db.into(db.mealTitleHistory).insert(MealTitleHistoryData.fromJson(r), mode: InsertMode.insertOrReplace);
        }
      });
      return const RestoreResult.success();
    } catch (e) {
      return RestoreResult.failure('خطا در بازیابی فایل JSON: $e');
    }
  }

  /// Exports JSON file to disk (Windows) or share sheet (Android).
  Future<String?> exportAndSaveJson() async {
    final jsonContent = await exportToJson();
    final today = JalaliUtils.now();
    final dateSuffix =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final fileName = 'spoonful_backup_$dateSuffix.json';

    if (Platform.isWindows) {
      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'محل ذخیره فایل پشتیبان JSON را انتخاب کنید',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (savePath == null) return null;
      await File(savePath).writeAsString(jsonContent, flush: true);
      return savePath;
    } else {
      final tempDir = await getTemporaryDirectory();
      final tempFile = File(p.join(tempDir.path, fileName));
      await tempFile.writeAsString(jsonContent, flush: true);
      await Share.shareXFiles(
        [XFile(tempFile.path, name: fileName, mimeType: 'application/json')],
        subject: 'پشتیبان JSON قاشق سرپر',
      );
      return 'shared';
    }
  }

  /// Picks and imports a JSON backup file.
  Future<RestoreResult> pickAndImportJson() async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: 'فایل پشتیبان JSON را انتخاب کنید',
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result == null ||
        result.files.isEmpty ||
        result.files.first.path == null) {
      return const RestoreResult.cancelled();
    }
    final content = await File(result.files.first.path!).readAsString();
    return importFromJson(content);
  }

  /// Performs a rotating weekly auto-backup in app-support/auto_backups (keeps last 4).
  Future<File?> runAutoBackupIfDue({
    DateTime? lastBackupAt,
    Directory? backupDirOverride,
  }) async {
    final now = DateTime.now();
    if (lastBackupAt != null &&
        now.difference(lastBackupAt).inDays <
            AppConstants.autoBackupIntervalDays) {
      return null;
    }

    final dir = backupDirOverride ??
        Directory(p.join((await getApplicationSupportDirectory()).path, 'auto_backups'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
    final outFile = File(p.join(dir.path, 'spoonful_auto_$stamp.json'));
    final content = await exportToJson();
    await outFile.writeAsString(content, flush: true);

    // Rotate old backups (keep last N)
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList()
      ..sort((a, b) => b.path.compareTo(a.path));

    if (files.length > AppConstants.autoBackupKeepCount) {
      for (final old in files.skip(AppConstants.autoBackupKeepCount)) {
        try {
          await old.delete();
        } catch (_) {}
      }
    }

    // Persist lastAutoBackupAt on settings row
    await (db.update(db.settings)..where((s) => s.id.equals(1))).write(
      SettingsCompanion(lastAutoBackupAt: Value(now)),
    );

    return outFile;
  }
}
