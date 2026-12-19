import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/domain/models/history_models.dart';
import 'package:spoonful/domain/models/insights_models.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/presentation/state/meal_providers.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';

/// Currently viewed month in the history calendar
final historySelectedMonthProvider = StateProvider<Jalali>((ref) {
  final now = JalaliUtils.now();
  return Jalali(now.year, now.month, 1);
});

/// Currently selected specific date in the calendar for day inspection
final historySelectedDateProvider = StateProvider<Jalali>((ref) {
  return JalaliUtils.now();
});

/// Reactive stream of daily summaries for all days in the currently viewed month
final historyMonthDaysStreamProvider =
    StreamProvider<Map<String, DayNutritionSummary>>((ref) {
  final selectedMonth = ref.watch(historySelectedMonthProvider);
  final settings = ref.watch(userSettingsProvider);
  final mealRepo = ref.watch(mealRepositoryProvider);

  final startJalali = Jalali(selectedMonth.year, selectedMonth.month, 1);
  final daysInMonth = startJalali.monthLength;
  final endJalali = Jalali(selectedMonth.year, selectedMonth.month, daysInMonth);

  final startIso = JalaliUtils.toIsoDateFromJalali(startJalali);
  final endIso = JalaliUtils.toIsoDateFromJalali(endJalali);

  return mealRepo.watchMealsForDateRange(startIso, endIso).map((meals) {
    // Group meals by their ISO date
    final mealsByDate = <String, List<MealEntity>>{};
    for (final m in meals) {
      mealsByDate.putIfAbsent(m.date, () => []).add(m);
    }

    final resultMap = <String, DayNutritionSummary>{};

    for (int day = 1; day <= daysInMonth; day++) {
      final currentJalali = Jalali(selectedMonth.year, selectedMonth.month, day);
      final iso = JalaliUtils.toIsoDateFromJalali(currentJalali);
      final dayMeals = mealsByDate[iso] ?? [];

      double totalKcal = 0;
      double totalProtein = 0;
      double totalCarbs = 0;
      double totalFat = 0;
      int itemCount = 0;

      for (final meal in dayMeals) {
        totalKcal += meal.totalKcal;
        totalProtein += meal.totalProtein;
        totalCarbs += meal.totalCarbs;
        totalFat += meal.totalFat;
        itemCount += meal.items.length;
      }

      resultMap[iso] = DayNutritionSummary(
        jalaliDate: currentJalali,
        isoDate: iso,
        totalKcal: totalKcal,
        totalProtein: totalProtein,
        totalCarbs: totalCarbs,
        totalFat: totalFat,
        mealCount: dayMeals.length,
        itemCount: itemCount,
        goalKcal: settings.dailyKcalGoal,
      );
    }

    return resultMap;
  });
});

/// Summary statistics for the currently selected month
final historyMonthStatsProvider = Provider<MonthNutritionStats>((ref) {
  final selectedMonth = ref.watch(historySelectedMonthProvider);
  final daysMapAsync = ref.watch(historyMonthDaysStreamProvider);
  final daysMap = daysMapAsync.valueOrNull ?? const {};

  final daysInMonth = Jalali(selectedMonth.year, selectedMonth.month, 1).monthLength;
  int activeDays = 0;
  double sumKcal = 0;
  double sumProtein = 0;
  double sumCarbs = 0;
  double sumFat = 0;

  for (final summary in daysMap.values) {
    if (summary.hasMeals) {
      activeDays++;
      sumKcal += summary.totalKcal;
      sumProtein += summary.totalProtein;
      sumCarbs += summary.totalCarbs;
      sumFat += summary.totalFat;
    }
  }

  return MonthNutritionStats(
    jalaliYear: selectedMonth.year,
    jalaliMonth: selectedMonth.month,
    daysInMonth: daysInMonth,
    activeDaysCount: activeDays,
    totalKcal: sumKcal,
    avgDailyKcal: activeDays > 0 ? sumKcal / activeDays : 0,
    avgDailyProtein: activeDays > 0 ? sumProtein / activeDays : 0,
    avgDailyCarbs: activeDays > 0 ? sumCarbs / activeDays : 0,
    avgDailyFat: activeDays > 0 ? sumFat / activeDays : 0,
  );
});

/// Streams meals for the currently selected date in history
final historySelectedDateMealsProvider =
    StreamProvider<List<MealEntity>>((ref) {
  final selectedDate = ref.watch(historySelectedDateProvider);
  final mealRepo = ref.watch(mealRepositoryProvider);
  final iso = JalaliUtils.toIsoDateFromJalali(selectedDate);
  return mealRepo.watchMealsForDate(iso);
});

/// Streams the last 7 calendar days of meals and computes weekly insights (F-09).
final weeklyInsightsProvider = StreamProvider.autoDispose<WeeklyInsights>((ref) {
  final mealRepo = ref.watch(mealRepositoryProvider);
  final settings = ref.watch(userSettingsProvider);

  final today = JalaliUtils.now();
  final start = today.addDays(-6);
  final startIso = JalaliUtils.toIsoDateFromJalali(start);
  final endIso = JalaliUtils.toIsoDateFromJalali(today);

  return mealRepo.watchMealsForDateRange(startIso, endIso).map((meals) {
    final byDate = <String, List<MealEntity>>{};
    for (final m in meals) {
      byDate.putIfAbsent(m.date, () => []).add(m);
    }

    final points = <DailyInsightPoint>[];
    double sumKcal = 0, sumP = 0, sumC = 0, sumF = 0;
    int activeDays = 0, withinGoal = 0, proteinHits = 0;

    final kcalGoal = settings.dailyKcalGoal;
    final proteinGoal = settings.proteinGoalG;

    for (int i = 0; i < 7; i++) {
      final j = start.addDays(i);
      final iso = JalaliUtils.toIsoDateFromJalali(j);
      final dayMeals = byDate[iso] ?? const [];
      double k = 0, p = 0, c = 0, f = 0;
      for (final m in dayMeals) {
        k += m.totalKcal;
        p += m.totalProtein;
        c += m.totalCarbs;
        f += m.totalFat;
      }
      final has = dayMeals.isNotEmpty && k > 0;
      if (has) {
        activeDays++;
        sumKcal += k;
        sumP += p;
        sumC += c;
        sumF += f;
        if (kcalGoal != null && kcalGoal > 0 && k <= kcalGoal * 1.05) {
          withinGoal++;
        }
        if (proteinGoal != null && proteinGoal > 0 && p >= proteinGoal * 0.8) {
          proteinHits++;
        }
      }
      points.add(
        DailyInsightPoint(
          isoDate: iso,
          labelFa: JalaliUtils.weekDayShortNames[j.weekDay - 1],
          kcal: k,
          protein: p,
          carbs: c,
          fat: f,
          hasMeals: has,
        ),
      );
    }

    // Gentle streak counting backwards from today (if today is empty, start from yesterday)
    int streak = 0;
    for (int i = points.length - 1; i >= 0; i--) {
      if (points[i].hasMeals) {
        streak++;
      } else if (i == points.length - 1) {
        continue;
      } else {
        break;
      }
    }

    final macroKcal = (sumP * 4.0) + (sumC * 4.0) + (sumF * 9.0);
    final pPct = macroKcal > 0 ? ((sumP * 4.0) / macroKcal) * 100.0 : 0.0;
    final cPct = macroKcal > 0 ? ((sumC * 4.0) / macroKcal) * 100.0 : 0.0;
    final fPct = macroKcal > 0 ? ((sumF * 9.0) / macroKcal) * 100.0 : 0.0;

    return WeeklyInsights(
      days: points,
      avgKcal: activeDays > 0 ? sumKcal / activeDays : 0,
      avgProtein: activeDays > 0 ? sumP / activeDays : 0,
      avgCarbs: activeDays > 0 ? sumC / activeDays : 0,
      avgFat: activeDays > 0 ? sumF / activeDays : 0,
      trackedDaysCount: activeDays,
      daysWithinGoal: withinGoal,
      proteinHitDays: proteinHits,
      gentleStreakDays: streak,
      proteinPercent: pPct,
      carbsPercent: cPct,
      fatPercent: fPct,
    );
  });
});
