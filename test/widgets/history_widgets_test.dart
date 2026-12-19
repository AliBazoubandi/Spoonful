import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/domain/models/history_models.dart';
import 'package:spoonful/domain/models/meal_models.dart';
import 'package:spoonful/presentation/screens/history/widgets/day_detail_card.dart';
import 'package:spoonful/presentation/screens/history/widgets/jalali_calendar_grid.dart';
import 'package:spoonful/presentation/state/history_providers.dart';

void main() {
  group('History Widgets Tests', () {
    testWidgets('JalaliCalendarGrid renders weekday headers and legend', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            historyMonthDaysStreamProvider.overrideWith(
              (ref) => Stream.value(<String, DayNutritionSummary>{}),
            ),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: JalaliCalendarGrid(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check weekdays
      expect(find.text('ش'), findsWidgets);
      expect(find.text('ی'), findsWidgets);
      expect(find.text('د'), findsWidgets);
      expect(find.text('س'), findsWidgets);
      expect(find.text('چ'), findsWidgets);
      expect(find.text('پ'), findsWidgets);
      expect(find.text('ج'), findsWidgets);

      // Check legend
      expect(find.text('در محدوده هدف'), findsOneWidget);
      expect(find.text('بیشتر از هدف'), findsOneWidget);
      expect(find.text('بدون ثبت'), findsOneWidget);
    });

    testWidgets('DayDetailCard renders empty state for days with no meals', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            historySelectedDateMealsProvider.overrideWith(
              (ref) => Stream.value(<MealEntity>[]),
            ),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: DayDetailCard(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('در این روز وعده‌ای ثبت نشده است.'), findsOneWidget);
      expect(find.text('ثبت وعده برای این روز'), findsOneWidget);
    });
  });
}
