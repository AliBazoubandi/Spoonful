import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/domain/models/settings_models.dart';
import 'package:spoonful/presentation/widgets/hamster/hamster_mascot.dart';
import 'package:spoonful/presentation/widgets/hamster/mascot_companion_card.dart';

void main() {
  group('Hamster Mascot Widget Tests', () {
    testWidgets('HamsterMascot renders all mood states without throwing', (tester) async {
      for (final mood in HamsterMood.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: HamsterMascot(
                  mood: mood,
                  size: 120,
                  showSpeechBubble: true,
                ),
              ),
            ),
          ),
        );

        expect(find.byType(HamsterMascot), findsOneWidget);
        expect(find.byType(CustomPaint), findsWidgets);
        expect(find.text(mood.defaultPersianMessage), findsOneWidget);
      }
    });

    testWidgets('Tapping HamsterMascot toggles speech bubble and tip', (tester) async {
      var tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: HamsterMascot(
                mood: HamsterMood.hungry,
                size: 100,
                showSpeechBubble: false,
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      // Initially speech bubble is hidden
      expect(tapped, isFalse);

      // Tap hamster
      await tester.tap(find.byType(HamsterMascot));
      await tester.pump(const Duration(milliseconds: 300));

      expect(tapped, isTrue);
    });

    testWidgets('MascotCompanionCard calculates correct mood from calorie progress', (tester) async {
      const settings = UserSettingsEntity(
        dailyKcalGoal: 2000.0,
        proteinGoalG: 120.0,
        carbsGoalG: 220.0,
        fatGoalG: 60.0,
      );

      // 1. Zero calories -> Hungry
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MascotCompanionCard(
              totals: DailyTotals(
                totalKcal: 0,
                totalProtein: 0,
                totalCarbs: 0,
                totalFat: 0,
                mealCount: 0,
                itemCount: 0,
              ),
              settings: settings,
            ),
          ),
        ),
      );
      expect(find.textContaining('هنوز چیزی ثبت نکردی'), findsOneWidget);

      // 2. 1000 kcal (50% of 2000) -> Eating / On track
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MascotCompanionCard(
              totals: DailyTotals(
                totalKcal: 1000,
                totalProtein: 60,
                totalCarbs: 110,
                totalFat: 30,
                mealCount: 2,
                itemCount: 3,
              ),
              settings: settings,
            ),
          ),
        ),
      );
      expect(find.textContaining('عالی داری پیش میری'), findsOneWidget);

      // 3. 1950 kcal (97.5% of 2000) -> Satisfied / Ideal balance
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MascotCompanionCard(
              totals: DailyTotals(
                totalKcal: 1950,
                totalProtein: 120,
                totalCarbs: 215,
                totalFat: 58,
                mealCount: 3,
                itemCount: 6,
              ),
              settings: settings,
            ),
          ),
        ),
      );
      expect(find.textContaining('تعادل ایده‌آل'), findsOneWidget);

      // 4. 2400 kcal (120% of 2000) -> OverBudget (Gentle reassurance)
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MascotCompanionCard(
              totals: DailyTotals(
                totalKcal: 2400,
                totalProtein: 130,
                totalCarbs: 280,
                totalFat: 75,
                mealCount: 4,
                itemCount: 8,
              ),
              settings: settings,
            ),
          ),
        ),
      );
      expect(find.textContaining('هیچ اشکالی نداره'), findsOneWidget);
    });

    testWidgets('Tapping MascotCompanionCard shows contained tip and cycles tips', (tester) async {
      const settings = UserSettingsEntity(
        dailyKcalGoal: 2000.0,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MascotCompanionCard(
              totals: DailyTotals(
                totalKcal: 1000,
                totalProtein: 50,
                totalCarbs: 100,
                totalFat: 30,
                mealCount: 1,
                itemCount: 2,
              ),
              settings: settings,
            ),
          ),
        ),
      );

      // Initially shows status view
      expect(find.text('همستر قاشق سرپر'), findsOneWidget);
      expect(find.text('نکته روز'), findsOneWidget);

      // Tap card to reveal quote/tip view
      await tester.tap(find.byType(MascotCompanionCard));
      await tester.pumpAndSettle();

      // Now shows tip view
      expect(find.text('نکته همستر'), findsOneWidget);
      expect(find.text('بعدی ↻'), findsOneWidget);
      expect(find.textContaining('قاشق سرپر یا معمولی'), findsOneWidget);

      // Tap "بعدی ↻" to cycle to next tip
      await tester.tap(find.text('بعدی ↻'));
      await tester.pumpAndSettle();

      expect(find.textContaining('نوشیدن یک لیوان آب'), findsOneWidget);

      // Tap close button to return to status view
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(find.text('همستر قاشق سرپر'), findsOneWidget);
      expect(find.text('نکته روز'), findsOneWidget);
    });
  });
}
