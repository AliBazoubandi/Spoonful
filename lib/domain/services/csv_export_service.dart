import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/domain/models/weight_models.dart';

enum ExportPeriod {
  last7Days,
  last30Days,
  allTime;

  String get label {
    switch (this) {
      case ExportPeriod.last7Days:
        return '۷ روز گذشته';
      case ExportPeriod.last30Days:
        return '۳۰ روز گذشته';
      case ExportPeriod.allTime:
        return 'کل داده‌ها';
    }
  }

  int? get days {
    switch (this) {
      case ExportPeriod.last7Days:
        return 7;
      case ExportPeriod.last30Days:
        return 30;
      case ExportPeriod.allTime:
        return null;
    }
  }
}

class CsvExportService {
  /// UTF-8 Byte Order Mark to ensure Excel displays Persian characters cleanly
  static const String utf8Bom = '\uFEFF';

  /// Escapes a CSV field per RFC 4180 and neutralizes spreadsheet formula injection.
  static String escapeCsvField(String field) {
    var safe = field;
    if (safe.isNotEmpty) {
      final first = safe[0];
      if (first == '=' ||
          first == '+' ||
          first == '-' ||
          first == '@' ||
          first == '\t' ||
          first == '\r') {
        safe = "'$safe";
      }
    }
    if (safe.contains(',') ||
        safe.contains('،') ||
        safe.contains('"') ||
        safe.contains('\n') ||
        safe.contains('\r')) {
      final escaped = safe.replaceAll('"', '""');
      return '"$escaped"';
    }
    return safe;
  }

  /// Calculates inclusive start ISO date for a given export period.
  static String? getStartDateIso(ExportPeriod period) {
    if (period.days == null) return null;
    final now = DateTime.now();
    final cutoff = DateTime(now.year, now.month, now.day - (period.days! - 1));
    final y = cutoff.year.toString().padLeft(4, '0');
    final m = cutoff.month.toString().padLeft(2, '0');
    final d = cutoff.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Generates food_log.csv content
  static String generateFoodLogCsv(List<MealEntity> meals) {
    final buffer = StringBuffer(utf8Bom);
    buffer.writeln(
      'date_jalali,date_gregorian,meal_title,meal_order,food_name,quantity,unit,grams,kcal,protein_g,carbs_g,fat_g',
    );

    for (final meal in meals) {
      final jalali = JalaliUtils.fromIsoDate(meal.date);
      final jalaliStr = JalaliUtils.formatShortDate(jalali);

      for (final item in meal.items) {
        final row = [
          escapeCsvField(jalaliStr),
          escapeCsvField(meal.date),
          escapeCsvField(meal.title),
          meal.sortOrder.toString(),
          escapeCsvField(item.foodNameSnapshot),
          item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 2),
          escapeCsvField(item.unitLabel),
          item.grams != null ? item.grams!.toStringAsFixed(1) : '',
          item.kcal.toStringAsFixed(1),
          item.protein.toStringAsFixed(1),
          item.carbs.toStringAsFixed(1),
          item.fat.toStringAsFixed(1),
        ];
        buffer.writeln(row.join(','));
      }
    }

    return buffer.toString();
  }

  /// Generates daily_summary.csv content
  static String generateDailySummaryCsv(
    List<MealEntity> meals, {
    double? dailyKcalGoal,
  }) {
    final buffer = StringBuffer(utf8Bom);
    buffer.writeln(
      'date_jalali,date_gregorian,total_kcal,total_protein_g,total_carbs_g,total_fat_g,kcal_goal,kcal_difference',
    );

    // Group meals by date
    final mealsByDate = <String, List<MealEntity>>{};
    for (final meal in meals) {
      mealsByDate.putIfAbsent(meal.date, () => []).add(meal);
    }

    final sortedDates = mealsByDate.keys.toList()..sort();

    for (final date in sortedDates) {
      final dayMeals = mealsByDate[date]!;
      double totalKcal = 0;
      double totalP = 0;
      double totalC = 0;
      double totalF = 0;

      for (final m in dayMeals) {
        totalKcal += m.totalKcal;
        totalP += m.totalProtein;
        totalC += m.totalCarbs;
        totalF += m.totalFat;
      }

      final hasGoal = dailyKcalGoal != null && dailyKcalGoal > 0;
      final diffStr = hasGoal ? (dailyKcalGoal - totalKcal).toStringAsFixed(1) : '';
      final goalStr = hasGoal ? dailyKcalGoal.toStringAsFixed(1) : '';
      final jalali = JalaliUtils.fromIsoDate(date);
      final jalaliStr = JalaliUtils.formatShortDate(jalali);

      final row = [
        escapeCsvField(jalaliStr),
        escapeCsvField(date),
        totalKcal.toStringAsFixed(1),
        totalP.toStringAsFixed(1),
        totalC.toStringAsFixed(1),
        totalF.toStringAsFixed(1),
        goalStr,
        diffStr,
      ];
      buffer.writeln(row.join(','));
    }

    return buffer.toString();
  }

  /// Generates weight_log.csv content
  static String generateWeightLogCsv(List<WeightEntryEntity> weightEntries) {
    final buffer = StringBuffer(utf8Bom);
    buffer.writeln('date_jalali,date_gregorian,weight_kg,note');

    final sorted = List<WeightEntryEntity>.from(weightEntries)
      ..sort((a, b) => a.date.compareTo(b.date));

    for (final entry in sorted) {
      final row = [
        escapeCsvField(entry.formattedShortDate),
        escapeCsvField(entry.date),
        entry.weightKg.toStringAsFixed(1),
        escapeCsvField(entry.note ?? ''),
      ];
      buffer.writeln(row.join(','));
    }

    return buffer.toString();
  }

  /// Saves or shares the 3 CSV files depending on the platform (Windows / Android)
  static Future<String?> exportAndSaveCsvFiles({
    required List<MealEntity> meals,
    required List<WeightEntryEntity> weightEntries,
    double? dailyKcalGoal,
  }) async {
    final foodLogContent = generateFoodLogCsv(meals);
    final dailySummaryContent = generateDailySummaryCsv(meals, dailyKcalGoal: dailyKcalGoal);
    final weightLogContent = generateWeightLogCsv(weightEntries);

    if (Platform.isWindows) {
      // Pick directory on Windows
      final selectedDir = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'پوشه ذخیره فایل‌های CSV را انتخاب کنید',
      );

      if (selectedDir == null) return null; // Cancelled

      final foodFile = File(p.join(selectedDir, 'food_log.csv'));
      final summaryFile = File(p.join(selectedDir, 'daily_summary.csv'));
      final weightFile = File(p.join(selectedDir, 'weight_log.csv'));

      await foodFile.writeAsString(foodLogContent, flush: true);
      await summaryFile.writeAsString(dailySummaryContent, flush: true);
      await weightFile.writeAsString(weightLogContent, flush: true);

      return selectedDir;
    } else {
      // Mobile (Android) — Write to temporary directory and share via Share Sheet
      final tempDir = await getTemporaryDirectory();
      final foodFile = File(p.join(tempDir.path, 'food_log.csv'));
      final summaryFile = File(p.join(tempDir.path, 'daily_summary.csv'));
      final weightFile = File(p.join(tempDir.path, 'weight_log.csv'));

      await foodFile.writeAsString(foodLogContent, flush: true);
      await summaryFile.writeAsString(dailySummaryContent, flush: true);
      await weightFile.writeAsString(weightLogContent, flush: true);

      await Share.shareXFiles(
        [
          XFile(foodFile.path, name: 'food_log.csv', mimeType: 'text/csv'),
          XFile(summaryFile.path, name: 'daily_summary.csv', mimeType: 'text/csv'),
          XFile(weightFile.path, name: 'weight_log.csv', mimeType: 'text/csv'),
        ],
        subject: 'Spoonful CSV Export (قاشق سرپر)',
      );

      return 'shared';
    }
  }
}
