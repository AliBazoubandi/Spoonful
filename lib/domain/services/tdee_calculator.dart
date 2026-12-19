/// Activity level multipliers for TDEE calculation (Mifflin-St Jeor).
enum ActivityLevel {
  sedentary(1.2, 'کم‌تحرک', 'کار پشت میز، ورزش خیلی کم'),
  lightlyActive(1.375, 'کمی فعال', '۱ تا ۳ روز ورزش سبک در هفته'),
  moderatelyActive(1.55, 'متوسط', '۳ تا ۵ روز ورزش متوسط در هفته'),
  veryActive(1.725, 'بسیار فعال', '۶ تا ۷ روز ورزش سنگین در هفته'),
  athlete(1.9, 'فوق‌العاده فعال', 'ورزش حرفه‌ای یا کار بدنی سنگین');

  final double multiplier;
  final String labelFa;
  final String descriptionFa;

  const ActivityLevel(this.multiplier, this.labelFa, this.descriptionFa);

  static ActivityLevel fromString(String? value) {
    return ActivityLevel.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ActivityLevel.sedentary,
    );
  }
}

/// Weight goal direction.
enum GoalDirection {
  lose('کاهش وزن', -1),
  maintain('تثبیت وزن', 0),
  gain('افزایش وزن / عضله‌سازی', 1);

  final String labelFa;
  final int sign;

  const GoalDirection(this.labelFa, this.sign);
}

class TdeeResult {
  final double bmr;
  final double tdee;
  final double targetKcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final bool wasClamped;
  final String explanationFa;

  const TdeeResult({
    required this.bmr,
    required this.tdee,
    required this.targetKcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.wasClamped,
    required this.explanationFa,
  });
}

/// Pure Mifflin-St Jeor BMR / TDEE and macro target calculator.
class TdeeCalculator {
  TdeeCalculator._();

  static const double minKcalFemale = 1200.0;
  static const double minKcalMale = 1500.0;
  static const double maxDeficitFraction = 0.20;
  static const double kcalPerKgWeightChange = 7700.0;

  static double calculateBmr({
    required double weightKg,
    required double heightCm,
    required int ageYears,
    required String sex,
  }) {
    final base = (10.0 * weightKg) + (6.25 * heightCm) - (5.0 * ageYears);
    if (sex == 'male') return base + 5.0;
    if (sex == 'female') return base - 161.0;
    // Neutral midpoint for 'other'
    return base - 78.0;
  }

  static TdeeResult calculate({
    required double weightKg,
    required double heightCm,
    required int ageYears,
    required String sex,
    required ActivityLevel activityLevel,
    required GoalDirection direction,
    double rateKgPerWeek = 0.5,
  }) {
    final bmr = calculateBmr(
      weightKg: weightKg,
      heightCm: heightCm,
      ageYears: ageYears,
      sex: sex,
    );
    final tdee = bmr * activityLevel.multiplier;

    final safeRate = rateKgPerWeek.clamp(0.0, 1.0);
    double rawDelta = (safeRate * kcalPerKgWeightChange) / 7.0;
    if (direction == GoalDirection.lose) {
      rawDelta = -rawDelta;
    } else if (direction == GoalDirection.maintain) {
      rawDelta = 0.0;
    }

    var target = tdee + rawDelta;
    var wasClamped = false;

    if (direction == GoalDirection.lose) {
      final minByDeficit = tdee * (1.0 - maxDeficitFraction);
      final minByFloor = sex == 'female' ? minKcalFemale : minKcalMale;
      final lowerBound = minByDeficit > minByFloor ? minByDeficit : minByFloor;
      if (target < lowerBound) {
        target = lowerBound;
        wasClamped = true;
      }
    }

    // Round target to nearest 10 kcal for clean display
    target = (target / 10.0).round() * 10.0;

    // Protein g/kg by goal
    final proteinPerKg = switch (direction) {
      GoalDirection.lose => 1.8,
      GoalDirection.maintain => 1.5,
      GoalDirection.gain => 1.7,
    };
    final proteinG = (weightKg * proteinPerKg).roundToDouble();

    // Fat ~27% of calories
    final fatG = ((target * 0.27) / 9.0).roundToDouble();

    // Carbs fill remainder (floor at 50g for safety)
    final remainingKcal = target - (proteinG * 4.0) - (fatG * 9.0);
    final carbsG = (remainingKcal / 4.0).clamp(50.0, double.infinity).roundToDouble();

    final explanation = switch (direction) {
      GoalDirection.lose => wasClamped
          ? 'برای حفظ سلامت و انرژی، کسری کالری به حداکثر ۲۰٪ و حداقل ایمن محدود شد.'
          : 'بر اساس فرمول علمی Mifflin-St Jeor با کسری ملایم برای کاهش پایدار وزن محاسبه شد.',
      GoalDirection.maintain =>
        'کالری نگهدارنده روزانه شما برای حفظ وزن فعلی با سطح فعالیت انتخاب‌شده.',
      GoalDirection.gain =>
        'مازاد کالری کنترل‌شده برای افزایش وزن تدریجی و عضله‌سازی با پروتئین کافی.',
    };

    return TdeeResult(
      bmr: bmr.roundToDouble(),
      tdee: tdee.roundToDouble(),
      targetKcal: target,
      proteinG: proteinG,
      carbsG: carbsG,
      fatG: fatG,
      wasClamped: wasClamped,
      explanationFa: explanation,
    );
  }
}
