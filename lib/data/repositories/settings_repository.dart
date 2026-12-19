import 'package:drift/drift.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/domain/models/settings_models.dart';

class SettingsRepository {
  final AppDatabase db;

  SettingsRepository(this.db);

  static const int _settingsId = 1;

  /// Default goals when freshly initialized
  static const double defaultKcalGoal = 2000.0;
  static const double defaultProteinGoal = 120.0;
  static const double defaultCarbsGoal = 200.0;
  static const double defaultFatGoal = 65.0;

  /// Fetches settings, creating a shell row (with null goals) if not yet existing.
  Future<UserSettingsEntity> getSettings() async {
    final row = await (db.select(db.settings)
          ..where((s) => s.id.equals(_settingsId)))
        .getSingleOrNull();

    if (row != null) {
      return _mapRowToEntity(row);
    }

    // Insert initial empty-goals settings row atomically to avoid races
    await db.into(db.settings).insert(
          SettingsCompanion.insert(
            id: const Value(_settingsId),
            themeMode: const Value('system'),
            defaultSpoonKind: const Value('tablespoon'),
          ),
          mode: InsertMode.insertOrIgnore,
        );

    final newRow = await (db.select(db.settings)
          ..where((s) => s.id.equals(_settingsId)))
        .getSingle();
    return _mapRowToEntity(newRow);
  }

  /// Watches settings row reactively. Returns an entity with null goals when unset.
  Stream<UserSettingsEntity> watchSettings() {
    return (db.select(db.settings)..where((s) => s.id.equals(_settingsId)))
        .watchSingleOrNull()
        .map((row) {
      if (row != null) {
        return _mapRowToEntity(row);
      }
      return const UserSettingsEntity();
    });
  }

  static const Object _sentinel = Object();

  /// Updates nutritional goals (supports partial updates and clearing nullable fields).
  Future<void> updateGoals({
    Object? dailyKcalGoal = _sentinel,
    Object? proteinGoalG = _sentinel,
    Object? carbsGoalG = _sentinel,
    Object? fatGoalG = _sentinel,
  }) async {
    // Ensure row exists
    await getSettings();

    await (db.update(db.settings)..where((s) => s.id.equals(_settingsId))).write(
      SettingsCompanion(
        dailyKcalGoal: identical(dailyKcalGoal, _sentinel)
            ? const Value.absent()
            : Value(dailyKcalGoal as double?),
        proteinGoalG: identical(proteinGoalG, _sentinel)
            ? const Value.absent()
            : Value(proteinGoalG as double?),
        carbsGoalG: identical(carbsGoalG, _sentinel)
            ? const Value.absent()
            : Value(carbsGoalG as double?),
        fatGoalG: identical(fatGoalG, _sentinel)
            ? const Value.absent()
            : Value(fatGoalG as double?),
      ),
    );
  }

  /// Updates user profile details (supports partial updates and clearing nullable fields).
  Future<void> updateProfile({
    Object? userName = _sentinel,
    Object? userAge = _sentinel,
    Object? userSex = _sentinel,
    Object? userHeightCm = _sentinel,
    Object? goalWeightKg = _sentinel,
  }) async {
    await getSettings();

    await (db.update(db.settings)..where((s) => s.id.equals(_settingsId))).write(
      SettingsCompanion(
        userName: identical(userName, _sentinel)
            ? const Value.absent()
            : Value(userName as String?),
        userAge: identical(userAge, _sentinel)
            ? const Value.absent()
            : Value(userAge as int?),
        userSex: identical(userSex, _sentinel)
            ? const Value.absent()
            : Value(userSex as String?),
        userHeightCm: identical(userHeightCm, _sentinel)
            ? const Value.absent()
            : Value(userHeightCm as double?),
        goalWeightKg: identical(goalWeightKg, _sentinel)
            ? const Value.absent()
            : Value(goalWeightKg as double?),
      ),
    );
  }

  /// Updates theme mode ('system', 'light', 'dark').
  Future<void> updateThemeMode(String themeMode) async {
    await getSettings();

    await (db.update(db.settings)..where((s) => s.id.equals(_settingsId))).write(
      SettingsCompanion(
        themeMode: Value(themeMode),
      ),
    );
  }

  /// Updates default spoon unit.
  Future<void> updateDefaultSpoon(String spoonKind) async {
    await getSettings();

    await (db.update(db.settings)..where((s) => s.id.equals(_settingsId))).write(
      SettingsCompanion(
        defaultSpoonKind: Value(spoonKind),
      ),
    );
  }

  /// Updates onboarding / TDEE preferences and marks onboarding completed.
  Future<void> updateOnboardingResult({
    required double dailyKcalGoal,
    required double proteinGoalG,
    required double carbsGoalG,
    required double fatGoalG,
    String? userName,
    int? userAge,
    String? userSex,
    double? userHeightCm,
    double? goalWeightKg,
    String? activityLevel,
    double? goalRateKgPerWeek,
  }) async {
    await getSettings();

    await (db.update(db.settings)..where((s) => s.id.equals(_settingsId))).write(
      SettingsCompanion(
        dailyKcalGoal: Value(dailyKcalGoal),
        proteinGoalG: Value(proteinGoalG),
        carbsGoalG: Value(carbsGoalG),
        fatGoalG: Value(fatGoalG),
        userName: userName != null ? Value(userName) : const Value.absent(),
        userAge: userAge != null ? Value(userAge) : const Value.absent(),
        userSex: userSex != null ? Value(userSex) : const Value.absent(),
        userHeightCm:
            userHeightCm != null ? Value(userHeightCm) : const Value.absent(),
        goalWeightKg:
            goalWeightKg != null ? Value(goalWeightKg) : const Value.absent(),
        activityLevel:
            activityLevel != null ? Value(activityLevel) : const Value.absent(),
        goalRateKgPerWeek: goalRateKgPerWeek != null
            ? Value(goalRateKgPerWeek)
            : const Value.absent(),
        onboardingCompleted: const Value(true),
      ),
    );
  }

  /// Updates local reminder preferences.
  Future<void> updateReminders({
    required bool enabled,
    String? time1,
    String? time2,
  }) async {
    await getSettings();

    await (db.update(db.settings)..where((s) => s.id.equals(_settingsId))).write(
      SettingsCompanion(
        remindersEnabled: Value(enabled),
        reminderTime1: time1 != null ? Value(time1) : const Value.absent(),
        reminderTime2: time2 != null ? Value(time2) : const Value.absent(),
      ),
    );
  }

  UserSettingsEntity _mapRowToEntity(Setting row) {
    return UserSettingsEntity(
      id: row.id,
      dailyKcalGoal: row.dailyKcalGoal,
      proteinGoalG: row.proteinGoalG,
      carbsGoalG: row.carbsGoalG,
      fatGoalG: row.fatGoalG,
      userName: row.userName,
      userAge: row.userAge,
      userSex: row.userSex,
      userHeightCm: row.userHeightCm,
      goalWeightKg: row.goalWeightKg,
      activityLevel: row.activityLevel,
      goalRateKgPerWeek: row.goalRateKgPerWeek,
      defaultSpoonKind: row.defaultSpoonKind,
      themeMode: row.themeMode,
      seedVersion: row.seedVersion,
      lastAutoBackupAt: row.lastAutoBackupAt,
      remindersEnabled: row.remindersEnabled,
      reminderTime1: row.reminderTime1,
      reminderTime2: row.reminderTime2,
      onboardingCompleted: row.onboardingCompleted,
    );
  }
}
