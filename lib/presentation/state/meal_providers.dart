import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/data/repositories/meal_repository.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/presentation/state/food_providers.dart';

/// Provider for the MealRepository instance
final mealRepositoryProvider = Provider<MealRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return MealRepository(db);
});

/// Currently selected Jalali date on the Today/Dashboard screen
final selectedDateProvider = StateProvider<Jalali>((ref) {
  return JalaliUtils.now();
});

/// Selected ISO date string (YYYY-MM-DD) derived from selectedDateProvider
final selectedIsoDateProvider = Provider<String>((ref) {
  final jalali = ref.watch(selectedDateProvider);
  return JalaliUtils.toIsoDateFromJalali(jalali);
});

/// Reactive stream of meals (with items) for the selected date
final mealsForSelectedDateProvider =
    StreamProvider.autoDispose<List<MealEntity>>((ref) {
  final repository = ref.watch(mealRepositoryProvider);
  final isoDate = ref.watch(selectedIsoDateProvider);
  return repository.watchMealsForDate(isoDate);
});

/// Daily aggregated totals computed from current day's meals
final dailyTotalsProvider = Provider.autoDispose<DailyTotals>((ref) {
  final asyncMeals = ref.watch(mealsForSelectedDateProvider);
  return asyncMeals.maybeWhen(
    data: (meals) => DailyTotals.fromMeals(meals),
    orElse: () => DailyTotals.zero,
  );
});

/// Meal title suggestions provider (frequent titles + defaults)
final mealTitleSuggestionsProvider =
    FutureProvider.autoDispose<List<String>>((ref) async {
  final repository = ref.watch(mealRepositoryProvider);
  return repository.getMealTitleSuggestions();
});
