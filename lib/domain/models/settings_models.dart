import 'package:spoonful/core/utils/persian_digits.dart';

/// Domain entity representing user settings, goals, and profile information.
class UserSettingsEntity {
  final int id;
  final double? dailyKcalGoal;
  final double? proteinGoalG;
  final double? carbsGoalG;
  final double? fatGoalG;
  final String? userName;
  final int? userAge;
  final String? userSex; // 'male', 'female', 'other'
  final double? userHeightCm;
  final double? goalWeightKg;
  final String? activityLevel;
  final double? goalRateKgPerWeek;
  final String defaultSpoonKind;
  final String themeMode; // 'system', 'light', 'dark'
  final int seedVersion;
  final DateTime? lastAutoBackupAt;
  final bool remindersEnabled;
  final String reminderTime1;
  final String reminderTime2;
  final bool onboardingCompleted;

  const UserSettingsEntity({
    this.id = 1,
    this.dailyKcalGoal,
    this.proteinGoalG,
    this.carbsGoalG,
    this.fatGoalG,
    this.userName,
    this.userAge,
    this.userSex,
    this.userHeightCm,
    this.goalWeightKg,
    this.activityLevel,
    this.goalRateKgPerWeek,
    this.defaultSpoonKind = 'tablespoon',
    this.themeMode = 'system',
    this.seedVersion = 0,
    this.lastAutoBackupAt,
    this.remindersEnabled = false,
    this.reminderTime1 = '12:30',
    this.reminderTime2 = '19:30',
    this.onboardingCompleted = false,
  });

  /// True if user has configured at least a daily calorie goal
  bool get hasGoals => dailyKcalGoal != null && dailyKcalGoal! > 0;

  /// Formatted daily calorie goal in Persian digits (e.g. «۲۰۰۰ کیلوکالری»)
  String? get formattedKcalGoal => dailyKcalGoal != null
      ? PersianDigits.formatCalories(dailyKcalGoal!, showUnit: true)
      : null;

  /// Formatted protein goal in Persian digits (e.g. «۱۲۰ گرم»)
  String? get formattedProteinGoal => proteinGoalG != null
      ? PersianDigits.formatMacro(proteinGoalG!, showUnit: true)
      : null;

  /// Formatted carbs goal in Persian digits (e.g. «۲۰۰ گرم»)
  String? get formattedCarbsGoal => carbsGoalG != null
      ? PersianDigits.formatMacro(carbsGoalG!, showUnit: true)
      : null;

  /// Formatted fat goal in Persian digits (e.g. «۶۵ گرم»)
  String? get formattedFatGoal => fatGoalG != null
      ? PersianDigits.formatMacro(fatGoalG!, showUnit: true)
      : null;

  static const Object _sentinel = Object();

  UserSettingsEntity copyWith({
    int? id,
    Object? dailyKcalGoal = _sentinel,
    Object? proteinGoalG = _sentinel,
    Object? carbsGoalG = _sentinel,
    Object? fatGoalG = _sentinel,
    Object? userName = _sentinel,
    Object? userAge = _sentinel,
    Object? userSex = _sentinel,
    Object? userHeightCm = _sentinel,
    Object? goalWeightKg = _sentinel,
    Object? activityLevel = _sentinel,
    Object? goalRateKgPerWeek = _sentinel,
    String? defaultSpoonKind,
    String? themeMode,
    int? seedVersion,
    Object? lastAutoBackupAt = _sentinel,
    bool? remindersEnabled,
    String? reminderTime1,
    String? reminderTime2,
    bool? onboardingCompleted,
  }) {
    return UserSettingsEntity(
      id: id ?? this.id,
      dailyKcalGoal: identical(dailyKcalGoal, _sentinel)
          ? this.dailyKcalGoal
          : dailyKcalGoal as double?,
      proteinGoalG: identical(proteinGoalG, _sentinel)
          ? this.proteinGoalG
          : proteinGoalG as double?,
      carbsGoalG: identical(carbsGoalG, _sentinel)
          ? this.carbsGoalG
          : carbsGoalG as double?,
      fatGoalG: identical(fatGoalG, _sentinel)
          ? this.fatGoalG
          : fatGoalG as double?,
      userName: identical(userName, _sentinel)
          ? this.userName
          : userName as String?,
      userAge: identical(userAge, _sentinel)
          ? this.userAge
          : userAge as int?,
      userSex: identical(userSex, _sentinel)
          ? this.userSex
          : userSex as String?,
      userHeightCm: identical(userHeightCm, _sentinel)
          ? this.userHeightCm
          : userHeightCm as double?,
      goalWeightKg: identical(goalWeightKg, _sentinel)
          ? this.goalWeightKg
          : goalWeightKg as double?,
      activityLevel: identical(activityLevel, _sentinel)
          ? this.activityLevel
          : activityLevel as String?,
      goalRateKgPerWeek: identical(goalRateKgPerWeek, _sentinel)
          ? this.goalRateKgPerWeek
          : goalRateKgPerWeek as double?,
      defaultSpoonKind: defaultSpoonKind ?? this.defaultSpoonKind,
      themeMode: themeMode ?? this.themeMode,
      seedVersion: seedVersion ?? this.seedVersion,
      lastAutoBackupAt: identical(lastAutoBackupAt, _sentinel)
          ? this.lastAutoBackupAt
          : lastAutoBackupAt as DateTime?,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      reminderTime1: reminderTime1 ?? this.reminderTime1,
      reminderTime2: reminderTime2 ?? this.reminderTime2,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }
}
