import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/data/repositories/template_repository.dart';
import 'package:spoonful/data/repositories/wellness_repository.dart';
import 'package:spoonful/domain/models/template_models.dart';
import 'package:spoonful/domain/models/wellness_models.dart';
import 'package:spoonful/domain/services/json_backup_service.dart';
import 'package:spoonful/presentation/state/food_providers.dart';
import 'package:spoonful/presentation/state/meal_providers.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';

final templateRepositoryProvider = Provider<TemplateRepository>((ref) {
  return TemplateRepository(ref.watch(databaseProvider));
});

final mealTemplatesStreamProvider =
    StreamProvider.autoDispose<List<MealTemplateEntity>>((ref) {
  return ref.watch(templateRepositoryProvider).watchTemplates();
});

final wellnessRepositoryProvider = Provider<WellnessRepository>((ref) {
  return WellnessRepository(ref.watch(databaseProvider));
});

final waterForSelectedDateProvider =
    StreamProvider.autoDispose<WaterLogEntity>((ref) {
  final repo = ref.watch(wellnessRepositoryProvider);
  final iso = ref.watch(selectedIsoDateProvider);
  return repo.watchWaterForDate(iso);
});

final bodyMeasurementsStreamProvider =
    StreamProvider.autoDispose<List<BodyMeasurementEntity>>((ref) {
  return ref.watch(wellnessRepositoryProvider).watchMeasurements();
});

final jsonBackupServiceProvider = Provider<JsonBackupService>((ref) {
  return JsonBackupService(ref.watch(databaseProvider));
});

/// Silently runs a weekly rotating JSON backup once per week after DB initialization.
final autoBackupCheckProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseInitProvider.future);
  final settingsRepo = ref.watch(settingsRepositoryProvider);
  final settings = await settingsRepo.getSettings();
  final service = ref.watch(jsonBackupServiceProvider);
  try {
    await service.runAutoBackupIfDue(lastBackupAt: settings.lastAutoBackupAt);
  } catch (_) {
    // Non-fatal: never block startup if auto-backup fails
  }
});
