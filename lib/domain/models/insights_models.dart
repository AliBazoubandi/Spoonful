import 'package:spoonful/domain/models/weight_models.dart';

/// One day's aggregated nutrition for weekly insights bar charts.
class DailyInsightPoint {
  final String isoDate;
  final String labelFa;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final bool hasMeals;

  const DailyInsightPoint({
    required this.isoDate,
    required this.labelFa,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.hasMeals,
  });
}

/// Summary of the last 7 calendar days for History insights.
class WeeklyInsights {
  final List<DailyInsightPoint> days;
  final double avgKcal;
  final double avgProtein;
  final double avgCarbs;
  final double avgFat;
  final int trackedDaysCount;
  final int daysWithinGoal;
  final int proteinHitDays;
  final int gentleStreakDays;
  final double proteinPercent;
  final double carbsPercent;
  final double fatPercent;

  const WeeklyInsights({
    required this.days,
    required this.avgKcal,
    required this.avgProtein,
    required this.avgCarbs,
    required this.avgFat,
    required this.trackedDaysCount,
    required this.daysWithinGoal,
    required this.proteinHitDays,
    required this.gentleStreakDays,
    required this.proteinPercent,
    required this.carbsPercent,
    required this.fatPercent,
  });

  static const empty = WeeklyInsights(
    days: [],
    avgKcal: 0,
    avgProtein: 0,
    avgCarbs: 0,
    avgFat: 0,
    trackedDaysCount: 0,
    daysWithinGoal: 0,
    proteinHitDays: 0,
    gentleStreakDays: 0,
    proteinPercent: 0,
    carbsPercent: 0,
    fatPercent: 0,
  );
}

/// Computes exponential moving average (EMA) trend points for weight entries.
class WeightTrendHelper {
  WeightTrendHelper._();

  /// Returns an EMA value aligned 1:1 with chronologically sorted [entries].
  static List<double> computeEma(
    List<WeightEntryEntity> entries, {
    double alpha = 0.25,
  }) {
    if (entries.isEmpty) return const [];
    final ema = <double>[entries.first.weightKg];
    for (int i = 1; i < entries.length; i++) {
      final prev = ema[i - 1];
      final current = entries[i].weightKg;
      ema.add((alpha * current) + ((1.0 - alpha) * prev));
    }
    return ema;
  }
}
