import 'package:spoonful/core/constants/app_constants.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';

class WaterLogEntity {
  final String date;
  final int glasses;
  final int mlPerGlass;
  final int goalGlasses;

  const WaterLogEntity({
    required this.date,
    this.glasses = 0,
    this.mlPerGlass = AppConstants.defaultMlPerGlass,
    this.goalGlasses = AppConstants.defaultWaterGoalGlasses,
  });

  int get totalMl => glasses * mlPerGlass;
  int get goalMl => goalGlasses * mlPerGlass;
  double get progress =>
      goalGlasses > 0 ? (glasses / goalGlasses).clamp(0.0, 1.0) : 0.0;
}

class BodyMeasurementEntity {
  final int id;
  final String date; // ISO YYYY-MM-DD
  final double? waistCm;
  final double? hipCm;
  final double? chestCm;
  final double? armCm;
  final String? note;
  final DateTime createdAt;

  const BodyMeasurementEntity({
    required this.id,
    required this.date,
    this.waistCm,
    this.hipCm,
    this.chestCm,
    this.armCm,
    this.note,
    required this.createdAt,
  });

  String get formattedDate {
    final j = JalaliUtils.tryFromIsoDate(date);
    return j != null ? JalaliUtils.formatDate(j) : date;
  }
}
