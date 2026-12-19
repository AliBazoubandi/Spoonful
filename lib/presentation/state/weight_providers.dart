import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/data/repositories/weight_repository.dart';
import 'package:spoonful/domain/models/weight_models.dart';
import 'package:spoonful/presentation/state/food_providers.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';

/// Provider for the WeightRepository
final weightRepositoryProvider = Provider<WeightRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return WeightRepository(db);
});

/// Active period filter for weight chart & statistics
final weightPeriodFilterProvider = StateProvider<WeightPeriodFilter>((ref) {
  return WeightPeriodFilter.thirtyDays;
});

/// Reactive stream of weight entries ordered chronologically for the selected filter
final weightEntriesStreamProvider =
    StreamProvider<List<WeightEntryEntity>>((ref) {
  final repo = ref.watch(weightRepositoryProvider);
  final filter = ref.watch(weightPeriodFilterProvider);
  return repo.watchWeightEntries(filter: filter);
});

/// Reactive stream of all weight entries ordered descending for the history log list
final weightHistoryStreamProvider =
    StreamProvider<List<WeightEntryEntity>>((ref) {
  final repo = ref.watch(weightRepositoryProvider);
  return repo.watchWeightEntriesDescending();
});

/// Computed statistics for the active period filter including current weight,
/// goal weight, 7-day delta, and total change.
final weightStatsProvider = Provider<WeightStats>((ref) {
  final repo = ref.watch(weightRepositoryProvider);
  final entriesAsync = ref.watch(weightEntriesStreamProvider);
  final settings = ref.watch(userSettingsProvider);
  final entries = entriesAsync.valueOrNull ?? const [];

  return repo.computeStats(entries, goalWeight: settings.goalWeightKg);
});
