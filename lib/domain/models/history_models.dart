import 'package:shamsi_date/shamsi_date.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/core/utils/persian_digits.dart';

enum DayGoalStatus {
  none, // No meals logged
  achieved, // Total kcal <= goal (within 5% tolerance)
  exceeded, // Total kcal > goal * 1.05
}

class DayNutritionSummary {
  final Jalali jalaliDate;
  final String isoDate;
  final double totalKcal;
  final double totalProtein;
  final double totalCarbs;
  final double totalFat;
  final int mealCount;
  final int itemCount;
  final double? goalKcal;

  const DayNutritionSummary({
    required this.jalaliDate,
    required this.isoDate,
    required this.totalKcal,
    required this.totalProtein,
    required this.totalCarbs,
    required this.totalFat,
    required this.mealCount,
    required this.itemCount,
    this.goalKcal,
  });

  bool get hasMeals => mealCount > 0 && totalKcal > 0;

  DayGoalStatus get status {
    if (!hasMeals) return DayGoalStatus.none;
    if (goalKcal == null || goalKcal! <= 0) return DayGoalStatus.none;
    if (totalKcal <= goalKcal! * 1.05) return DayGoalStatus.achieved;
    return DayGoalStatus.exceeded;
  }

  String get formattedDate => JalaliUtils.formatDate(jalaliDate);

  String get formattedKcal => PersianDigits.format(totalKcal.round());

  String get formattedGoalKcal =>
      goalKcal != null ? PersianDigits.format(goalKcal!.round()) : '—';
}

class MonthNutritionStats {
  final int jalaliYear;
  final int jalaliMonth;
  final int daysInMonth;
  final int activeDaysCount;
  final double totalKcal;
  final double avgDailyKcal;
  final double avgDailyProtein;
  final double avgDailyCarbs;
  final double avgDailyFat;

  const MonthNutritionStats({
    required this.jalaliYear,
    required this.jalaliMonth,
    required this.daysInMonth,
    required this.activeDaysCount,
    required this.totalKcal,
    required this.avgDailyKcal,
    required this.avgDailyProtein,
    required this.avgDailyCarbs,
    required this.avgDailyFat,
  });

  String get monthName => JalaliUtils.getMonthName(jalaliMonth);

  String get formattedYearMonth => '$monthName ${PersianDigits.toPersian(jalaliYear)}';

  String get formattedAvgKcal => PersianDigits.format(avgDailyKcal.round());

  String get formattedAvgProtein => PersianDigits.formatOneDecimal(avgDailyProtein);

  String get formattedAvgCarbs => PersianDigits.formatOneDecimal(avgDailyCarbs);

  String get formattedAvgFat => PersianDigits.formatOneDecimal(avgDailyFat);

  String get trackingDaysRatio =>
      '${PersianDigits.toPersian(activeDaysCount)} از ${PersianDigits.toPersian(daysInMonth)} روز';
}
