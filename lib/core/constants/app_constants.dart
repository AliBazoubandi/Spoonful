/// App-wide constants (version, fallback calculator defaults, database limits).
class AppConstants {
  AppConstants._();

  static const String appVersion = '1.3.0';
  static const int buildNumber = 3;

  /// Starter presets used ONLY inside editors/calculators, never persisted silently.
  static const double presetKcalGoal = 2000.0;
  static const double presetProteinGoalG = 120.0;
  static const double presetCarbsGoalG = 200.0;
  static const double presetFatGoalG = 65.0;

  static const int defaultWaterGoalGlasses = 8;
  static const int defaultMlPerGlass = 250;
  static const int autoBackupIntervalDays = 7;
  static const int autoBackupKeepCount = 4;
}
