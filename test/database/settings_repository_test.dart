import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/data/repositories/settings_repository.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository settingsRepo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settingsRepo = SettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('SettingsRepository Tests', () {
    test('Initializes with null goals and default preferences', () async {
      final settings = await settingsRepo.getSettings();
      expect(settings.id, 1);
      expect(settings.dailyKcalGoal, isNull);
      expect(settings.proteinGoalG, isNull);
      expect(settings.carbsGoalG, isNull);
      expect(settings.fatGoalG, isNull);
      expect(settings.hasGoals, isFalse);
      expect(settings.themeMode, 'system');
      expect(settings.defaultSpoonKind, 'tablespoon');
    });

    test('Concurrent getSettings calls do not collide', () async {
      final results = await Future.wait([
        settingsRepo.getSettings(),
        settingsRepo.getSettings(),
        settingsRepo.getSettings(),
      ]);
      expect(results.length, 3);
      for (final s in results) {
        expect(s.id, 1);
        expect(s.hasGoals, isFalse);
      }
    });

    test('Updates nutritional goals successfully', () async {
      await settingsRepo.updateGoals(
        dailyKcalGoal: 1800.0,
        proteinGoalG: 140.0,
        carbsGoalG: 180.0,
        fatGoalG: 50.0,
      );

      final updated = await settingsRepo.getSettings();
      expect(updated.dailyKcalGoal, 1800.0);
      expect(updated.proteinGoalG, 140.0);
      expect(updated.carbsGoalG, 180.0);
      expect(updated.fatGoalG, 50.0);
      expect(updated.formattedKcalGoal, contains('۱۸۰۰'));
    });

    test('Updates user profile details', () async {
      await settingsRepo.updateProfile(
        userName: 'علی',
        userAge: 30,
        userSex: 'male',
        userHeightCm: 182.0,
        goalWeightKg: 78.0,
      );

      final updated = await settingsRepo.getSettings();
      expect(updated.userName, 'علی');
      expect(updated.userAge, 30);
      expect(updated.userSex, 'male');
      expect(updated.userHeightCm, 182.0);
      expect(updated.goalWeightKg, 78.0);
    });

    test('Updates theme mode and default spoon kind', () async {
      await settingsRepo.updateThemeMode('dark');
      await settingsRepo.updateDefaultSpoon('servingSpoon');

      final updated = await settingsRepo.getSettings();
      expect(updated.themeMode, 'dark');
      expect(updated.defaultSpoonKind, 'servingSpoon');
    });

    test('Streams settings updates reactively', () async {
      final stream = settingsRepo.watchSettings();

      expect(
        stream,
        emitsInOrder([
          // Initial emission (fallback or defaults)
          predicate((s) => s != null),
        ]),
      );
    });
  });
}
