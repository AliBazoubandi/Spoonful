import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/data/repositories/settings_repository.dart';
import 'package:spoonful/domain/models/settings_models.dart';
import 'package:spoonful/presentation/state/food_providers.dart';

/// Provider for the SettingsRepository
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return SettingsRepository(db);
});

/// Reactive stream provider for user settings, goals, and profile
final userSettingsStreamProvider = StreamProvider<UserSettingsEntity>((ref) {
  final repo = ref.watch(settingsRepositoryProvider);
  return repo.watchSettings();
});

/// Convenience provider returning the latest settings or default
final userSettingsProvider = Provider<UserSettingsEntity>((ref) {
  final asyncVal = ref.watch(userSettingsStreamProvider);
  return asyncVal.maybeWhen(
    data: (settings) => settings,
    orElse: () => const UserSettingsEntity(
      dailyKcalGoal: SettingsRepository.defaultKcalGoal,
      proteinGoalG: SettingsRepository.defaultProteinGoal,
      carbsGoalG: SettingsRepository.defaultCarbsGoal,
      fatGoalG: SettingsRepository.defaultFatGoal,
    ),
  );
});
