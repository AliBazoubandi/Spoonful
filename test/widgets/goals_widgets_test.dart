import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/core/constants/app_colors.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/domain/models/settings_models.dart';
import 'package:spoonful/presentation/screens/today/widgets/goals_summary_card.dart';
import 'package:spoonful/presentation/widgets/calorie_ring.dart';
import 'package:spoonful/presentation/widgets/macro_progress_bar.dart';

void main() {
  group('CalorieRing Widget Tests', () {
    testWidgets('Renders eaten calories and remaining tag under goal', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Center(
                child: CalorieRing(
                  eatenKcal: 1450,
                  goalKcal: 2000,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));

      expect(find.text('۱۴۵۰'), findsOneWidget);
      expect(find.text('کیلوکالری'), findsOneWidget);
      expect(find.text('۵۵۰ مانده'), findsOneWidget);
    });

    testWidgets('Renders overage tag when eaten exceeds goal', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Center(
                child: CalorieRing(
                  eatenKcal: 2250,
                  goalKcal: 2000,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));

      expect(find.text('۲۲۵۰'), findsOneWidget);
      expect(find.text('+۲۵۰ مازاد'), findsOneWidget);
    });
  });

  group('MacroProgressBar Widget Tests', () {
    testWidgets('Renders macro label, current and goal grams', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: Center(
                child: MacroProgressBar(
                  label: 'پروتئین',
                  currentGrams: 85.5,
                  goalGrams: 120.0,
                  color: AppColors.protein,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));

      expect(find.text('پروتئین'), findsOneWidget);
      expect(find.text('۸۵٫۵ / ۱۲۰ گ'), findsOneWidget);
      expect(find.text('۳۴٫۵ گرم مانده'), findsOneWidget);
    });
  });

  group('GoalsSummaryCard Widget Tests', () {
    testWidgets('Shows set-goal prompt when goals are unset', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: GoalsSummaryCard(
                totals: DailyTotals.zero,
                settings: const UserSettingsEntity(),
                onOpenGoalsEditor: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.setGoalPrompt), findsOneWidget);
      expect(find.text(AppStrings.setGoalButton), findsOneWidget);
      expect(find.byType(CalorieRing), findsNothing);
    });

    testWidgets('Shows CalorieRing once a goal is configured', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: GoalsSummaryCard(
                totals: const DailyTotals(totalKcal: 600),
                settings: const UserSettingsEntity(dailyKcalGoal: 1800),
                onOpenGoalsEditor: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));

      expect(find.byType(CalorieRing), findsOneWidget);
      expect(find.text(AppStrings.setGoalPrompt), findsNothing);
    });
  });
}
