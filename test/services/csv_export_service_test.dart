import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/domain/models/weight_models.dart';
import 'package:spoonful/domain/services/csv_export_service.dart';

void main() {
  group('CsvExportService Tests', () {
    test('Field escaping handles commas, quotes, newlines, and formula injection', () {
      expect(CsvExportService.escapeCsvField('قورمه‌سبزی'), 'قورمه‌سبزی');
      expect(CsvExportService.escapeCsvField('برنج، کته'), '"برنج، کته"');
      expect(CsvExportService.escapeCsvField('سیب "گلاب"'), '"سیب ""گلاب"""');
      expect(CsvExportService.escapeCsvField("خط اول\nخط دوم"), '"خط اول\nخط دوم"');
      expect(CsvExportService.escapeCsvField('=SUM(A1:A2)'), "'=SUM(A1:A2)");
      expect(CsvExportService.escapeCsvField('+10'), "'+10");
      expect(CsvExportService.escapeCsvField('-5'), "'-5");
      expect(CsvExportService.escapeCsvField('@cmd'), "'@cmd");
    });

    test('Period ISO calculation returns inclusive N-day cutoff', () {
      expect(CsvExportService.getStartDateIso(ExportPeriod.allTime), isNull);
      final sevenDays = CsvExportService.getStartDateIso(ExportPeriod.last7Days);
      expect(sevenDays, isNotNull);
      final parsed = DateTime.parse(sevenDays!);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      expect(today.difference(parsed).inDays, 6);
    });

    test('generateFoodLogCsv prepends UTF-8 BOM and formats headers and items', () {
      final now = DateTime.now();
      final meals = [
        MealEntity(
          id: 1,
          date: '2026-09-21',
          title: 'صبحانه',
          sortOrder: 0,
          createdAt: now,
          items: [
            MealItemEntity(
              id: 10,
              mealId: 1,
              foodNameSnapshot: 'نان سنگک',
              quantity: 2.0,
              unitType: 'piece',
              grams: 150.0,
              kcal: 380.0,
              protein: 12.0,
              carbs: 75.0,
              fat: 2.5,
              createdAt: now,
            ),
          ],
        ),
      ];

      final csv = CsvExportService.generateFoodLogCsv(meals);

      // Verify UTF-8 BOM
      expect(csv.startsWith('\uFEFF'), isTrue);

      // Verify header
      expect(
        csv,
        contains('date_jalali,date_gregorian,meal_title,meal_order,food_name,quantity,unit,grams,kcal,protein_g,carbs_g,fat_g'),
      );

      // Verify row data with English digits
      expect(csv, contains('2026-09-21'));
      expect(csv, contains('صبحانه'));
      expect(csv, contains('نان سنگک'));
      expect(csv, contains('380.0'));
      expect(csv, contains('12.0'));
      expect(csv, contains('75.0'));
    });

    test('generateDailySummaryCsv groups meals on same date and calculates difference', () {
      final now = DateTime.now();
      final meals = [
        MealEntity(
          id: 1,
          date: '2026-09-21',
          title: 'صبحانه',
          sortOrder: 0,
          createdAt: now,
          items: [
            MealItemEntity(
              id: 10,
              mealId: 1,
              foodNameSnapshot: 'تخم‌مرغ',
              quantity: 2.0,
              unitType: 'piece',
              grams: 100.0,
              kcal: 140.0,
              protein: 12.0,
              carbs: 1.0,
              fat: 10.0,
              createdAt: now,
            ),
          ],
        ),
        MealEntity(
          id: 2,
          date: '2026-09-21',
          title: 'ناهار',
          sortOrder: 1,
          createdAt: now,
          items: [
            MealItemEntity(
              id: 11,
              mealId: 2,
              foodNameSnapshot: 'چلوکباب',
              quantity: 1.0,
              unitType: 'piece',
              grams: 350.0,
              kcal: 750.0,
              protein: 45.0,
              carbs: 80.0,
              fat: 30.0,
              createdAt: now,
            ),
          ],
        ),
      ];

      final csv = CsvExportService.generateDailySummaryCsv(meals, dailyKcalGoal: 2000.0);

      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(
        csv,
        contains('date_jalali,date_gregorian,total_kcal,total_protein_g,total_carbs_g,total_fat_g,kcal_goal,kcal_difference'),
      );

      // Total kcal should be 140 + 750 = 890.0
      expect(csv, contains('890.0'));
      // Difference = 2000 - 890 = 1110.0
      expect(csv, contains('1110.0'));
    });

    test('generateWeightLogCsv formats weight entries with UTF-8 BOM', () {
      final now = DateTime.now();
      final weights = [
        WeightEntryEntity(
          id: 1,
          date: '2026-09-20',
          weightKg: 75.4,
          note: 'ناشتا',
          createdAt: now,
        ),
      ];

      final csv = CsvExportService.generateWeightLogCsv(weights);

      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(csv, contains('date_jalali,date_gregorian,weight_kg,note'));
      expect(csv, contains('2026-09-20'));
      expect(csv, contains('75.4'));
      expect(csv, contains('ناشتا'));
    });

    test('generateDailySummaryCsv leaves goal and difference blank when goal is unset', () {
      final now = DateTime.now();
      final meals = [
        MealEntity(
          id: 1,
          date: '2026-09-21',
          title: 'صبحانه',
          createdAt: now,
          items: [
            MealItemEntity(
              id: 1,
              mealId: 1,
              foodNameSnapshot: 'نان سنگک',
              quantity: 1,
              unitType: 'piece',
              kcal: 200,
              protein: 7,
              carbs: 40,
              fat: 1,
              createdAt: now,
            ),
          ],
        ),
      ];

      final csv = CsvExportService.generateDailySummaryCsv(meals);
      final lines = csv.trim().split('\n');
      expect(lines.last.endsWith(',,'), isTrue);
    });
  });
}
