import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/domain/services/tdee_calculator.dart';

void main() {
  group('TdeeCalculator Tests', () {
    test('Calculates male maintenance correctly (Mifflin-St Jeor)', () {
      final res = TdeeCalculator.calculate(
        weightKg: 80,
        heightCm: 180,
        ageYears: 30,
        sex: 'male',
        activityLevel: ActivityLevel.moderatelyActive,
        direction: GoalDirection.maintain,
      );
      // BMR = 800 + 1125 - 150 + 5 = 1780; TDEE = 1780 * 1.55 = 2759
      expect(res.bmr, 1780);
      expect(res.tdee, 2759);
      expect(res.targetKcal, 2760);
      expect(res.proteinG, 120);
      expect(res.wasClamped, isFalse);
    });

    test('Calculates female moderate weight loss accurately', () {
      final res = TdeeCalculator.calculate(
        weightKg: 70,
        heightCm: 165,
        ageYears: 28,
        sex: 'female',
        activityLevel: ActivityLevel.lightlyActive,
        direction: GoalDirection.lose,
        rateKgPerWeek: 0.5,
      );
      // BMR = 700 + 1031.25 - 140 - 161 = 1430.25; TDEE ≈ 1966.6
      expect(res.targetKcal, lessThan(res.tdee));
      expect(res.targetKcal, greaterThanOrEqualTo(TdeeCalculator.minKcalFemale));
      expect(res.proteinG, greaterThan(100));
    });

    test('Clamps aggressive deficit safely to 20% / female floor', () {
      final res = TdeeCalculator.calculate(
        weightKg: 52,
        heightCm: 158,
        ageYears: 35,
        sex: 'female',
        activityLevel: ActivityLevel.sedentary,
        direction: GoalDirection.lose,
        rateKgPerWeek: 1.0,
      );
      expect(res.wasClamped, isTrue);
      expect(res.targetKcal, greaterThanOrEqualTo(TdeeCalculator.minKcalFemale));
    });

    test('Adds controlled surplus for weight gain', () {
      final res = TdeeCalculator.calculate(
        weightKg: 65,
        heightCm: 175,
        ageYears: 22,
        sex: 'male',
        activityLevel: ActivityLevel.veryActive,
        direction: GoalDirection.gain,
        rateKgPerWeek: 0.5,
      );
      expect(res.targetKcal, greaterThan(res.tdee));
      expect(res.carbsG, greaterThan(200));
    });
  });
}
