import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/core/constants/app_colors.dart';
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
}
