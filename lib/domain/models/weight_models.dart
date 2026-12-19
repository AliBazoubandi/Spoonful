import 'package:shamsi_date/shamsi_date.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/core/utils/persian_digits.dart';

enum WeightPeriodFilter {
  sevenDays,
  thirtyDays,
  ninetyDays,
  allTime;

  String get label {
    switch (this) {
      case WeightPeriodFilter.sevenDays:
        return AppStrings.filter7Days;
      case WeightPeriodFilter.thirtyDays:
        return AppStrings.filter30Days;
      case WeightPeriodFilter.ninetyDays:
        return AppStrings.filter90Days;
      case WeightPeriodFilter.allTime:
        return AppStrings.filterAll;
    }
  }

  int? get days {
    switch (this) {
      case WeightPeriodFilter.sevenDays:
        return 7;
      case WeightPeriodFilter.thirtyDays:
        return 30;
      case WeightPeriodFilter.ninetyDays:
        return 90;
      case WeightPeriodFilter.allTime:
        return null;
    }
  }
}

class WeightEntryEntity {
  final int id;
  final String date; // ISO Gregorian: YYYY-MM-DD
  final double weightKg;
  final String? note;
  final DateTime createdAt;

  const WeightEntryEntity({
    required this.id,
    required this.date,
    required this.weightKg,
    this.note,
    required this.createdAt,
  });

  Jalali get jalaliDate => JalaliUtils.fromIsoDate(date);

  String get formattedDate => JalaliUtils.formatDate(jalaliDate);

  String get formattedShortDate => JalaliUtils.formatShortDate(jalaliDate);

  String get formattedWeight => PersianDigits.formatWeight(weightKg);

  WeightEntryEntity copyWith({
    int? id,
    String? date,
    double? weightKg,
    String? note,
    DateTime? createdAt,
  }) {
    return WeightEntryEntity(
      id: id ?? this.id,
      date: date ?? this.date,
      weightKg: weightKg ?? this.weightKg,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WeightEntryEntity &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          date == other.date &&
          weightKg == other.weightKg &&
          note == other.note;

  @override
  int get hashCode => Object.hash(id, date, weightKg, note);
}

class WeightStats {
  final double? currentWeight;
  final double? startWeight;
  final double? goalWeight;
  final double? totalChange;
  final double? change7Days;
  final double? minWeight;
  final double? maxWeight;
  final int count;

  const WeightStats({
    this.currentWeight,
    this.startWeight,
    this.goalWeight,
    this.totalChange,
    this.change7Days,
    this.minWeight,
    this.maxWeight,
    this.count = 0,
  });

  static const double goalReachedToleranceKg = 0.2;

  double? get remainingToGoal {
    if (currentWeight == null || goalWeight == null) return null;
    return currentWeight! - goalWeight!;
  }

  bool get hasReachedGoal {
    if (currentWeight == null || goalWeight == null) return false;
    return (currentWeight! - goalWeight!).abs() <= goalReachedToleranceKg;
  }

  bool get isGoalReached => hasReachedGoal;
}
