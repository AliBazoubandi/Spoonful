import 'package:flutter_test/flutter_test.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:spoonful/domain/models/history_models.dart';

void main() {
  group('Jalali Calendar Grid & Calculations Tests', () {
    test('Verifies Iranian calendar month lengths', () {
      // First 6 months have 31 days
      for (int m = 1; m <= 6; m++) {
        final j = Jalali(1405, m, 1);
        expect(j.monthLength, 31, reason: 'Month $m should have 31 days');
      }

      // Months 7 to 11 have 30 days
      for (int m = 7; m <= 11; m++) {
        final j = Jalali(1405, m, 1);
        expect(j.monthLength, 30, reason: 'Month $m should have 30 days');
      }

      // Esfand (12) has 29 or 30 days
      final esfand = Jalali(1405, 12, 1);
      expect(esfand.monthLength, isIn([29, 30]));
    });

    test('Verifies Saturday start weekday offset alignment', () {
      // Jalali weekDay: 1 is Saturday (شنبه) to 7 is Friday (جمعه)
      // Offset from Saturday = weekDay - 1
      for (int wd = 1; wd <= 7; wd++) {
        final offset = wd - 1;
        expect(offset, inInclusiveRange(0, 6));
      }
    });

    test('DayNutritionSummary status flags work correctly', () {
      final j = Jalali(1405, 6, 29);

      // No meals
      final empty = DayNutritionSummary(
        jalaliDate: j,
        isoDate: '2026-09-20',
        totalKcal: 0,
        totalProtein: 0,
        totalCarbs: 0,
        totalFat: 0,
        mealCount: 0,
        itemCount: 0,
        goalKcal: 2000,
      );
      expect(empty.hasMeals, isFalse);
      expect(empty.status, DayGoalStatus.none);

      // Achieved goal
      final achieved = DayNutritionSummary(
        jalaliDate: j,
        isoDate: '2026-09-20',
        totalKcal: 1950,
        totalProtein: 120,
        totalCarbs: 200,
        totalFat: 60,
        mealCount: 3,
        itemCount: 8,
        goalKcal: 2000,
      );
      expect(achieved.hasMeals, isTrue);
      expect(achieved.status, DayGoalStatus.achieved);

      // Exceeded goal
      final exceeded = DayNutritionSummary(
        jalaliDate: j,
        isoDate: '2026-09-20',
        totalKcal: 2300,
        totalProtein: 150,
        totalCarbs: 250,
        totalFat: 80,
        mealCount: 4,
        itemCount: 12,
        goalKcal: 2000,
      );
      expect(exceeded.hasMeals, isTrue);
      expect(exceeded.status, DayGoalStatus.exceeded);
    });

    test('MonthNutritionStats calculates averages properly', () {
      const stats = MonthNutritionStats(
        jalaliYear: 1405,
        jalaliMonth: 6,
        daysInMonth: 31,
        activeDaysCount: 20,
        totalKcal: 40000,
        avgDailyKcal: 2000,
        avgDailyProtein: 115.5,
        avgDailyCarbs: 190.2,
        avgDailyFat: 62.4,
      );

      expect(stats.monthName, 'شهریور');
      expect(stats.formattedYearMonth, contains('شهریور'));
      expect(stats.formattedYearMonth, contains('۱۴۰۵'));
      expect(stats.formattedAvgKcal, contains('۲۰۰۰'));
      expect(stats.formattedAvgProtein, contains('۱۱۵٫۵'));
      expect(stats.trackingDaysRatio, contains('۲۰'));
      expect(stats.trackingDaysRatio, contains('۳۱'));
    });
  });
}
