import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/domain/models/settings_models.dart';
import 'package:spoonful/domain/models/weight_models.dart';
import 'package:spoonful/domain/services/ai_prompt_service.dart';
import 'package:spoonful/domain/services/csv_export_service.dart';

void main() {
  group('AiPromptService Tests', () {
    test('generatePromptMarkdown formats complete prompt with profile, goals, tables, and questions', () {
      final now = DateTime.now();

      const settings = UserSettingsEntity(
        userName: 'آرش',
        userAge: 28,
        userSex: 'male',
        userHeightCm: 180.0,
        goalWeightKg: 75.0,
        dailyKcalGoal: 2100.0,
        proteinGoalG: 140.0,
        carbsGoalG: 220.0,
        fatGoalG: 60.0,
      );

      final meals = [
        MealEntity(
          id: 1,
          date: '2026-09-21',
          title: 'ناهار',
          sortOrder: 1,
          createdAt: now,
          items: [
            MealItemEntity(
              id: 10,
              mealId: 1,
              foodNameSnapshot: 'زرشک‌پلو با مرغ',
              quantity: 1.0,
              unitType: 'piece',
              grams: 400.0,
              kcal: 680.0,
              protein: 42.0,
              carbs: 70.0,
              fat: 22.0,
              createdAt: now,
            ),
          ],
        ),
      ];

      final weights = [
        WeightEntryEntity(
          id: 1,
          date: '2026-09-21',
          weightKg: 78.5,
          note: 'ناشتا',
          createdAt: now,
        ),
      ];

      final prompt = AiPromptService.generatePromptMarkdown(
        settings: settings,
        meals: meals,
        weightEntries: weights,
        period: ExportPeriod.last7Days,
        customQuestion: 'برای افزایش فیبر غذایی چه پیشنهادی داری؟',
      );

      // Verify app title and branding
      expect(prompt, contains('قاشق سرپر (Spoonful)'));

      // Verify profile
      expect(prompt, contains('آرش'));
      expect(prompt, contains('28'));
      expect(prompt, contains('180'));
      expect(prompt, contains('78.5'));
      expect(prompt, contains('75.0'));

      // Verify goals
      expect(prompt, contains('2100'));
      expect(prompt, contains('140'));

      // Verify meals table
      expect(prompt, contains('| تاریخ شمسی | وعده | خوراکی‌ها و مقادیر | کالری | پروتئین | کربوهیدرات | چربی |'));
      expect(prompt, contains('زرشک‌پلو با مرغ'));
      expect(prompt, contains('680'));

      // Verify weight table
      expect(prompt, contains('| تاریخ شمسی | وزن (کیلوگرم) | یادداشت |'));
      expect(prompt, contains('78.5'));
      expect(prompt, contains('ناشتا'));

      // Verify custom question
      expect(prompt, contains('برای افزایش فیبر غذایی چه پیشنهادی داری؟'));
    });
  });
}
