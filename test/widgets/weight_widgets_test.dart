import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/domain/models/weight_models.dart';
import 'package:spoonful/presentation/screens/weight/widgets/weight_chart_card.dart';

void main() {
  group('WeightChartCard Widget Tests', () {
    testWidgets('Renders empty state when no entries', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: WeightChartCard(
                entries: [],
                goalWeight: 75.0,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('هنوز وزنی در این بازه ثبت نشده است'), findsOneWidget);
      expect(find.text('ثبت وزن امروز'), findsOneWidget);
    });

    testWidgets('Renders chart title and goal tag when entries exist', (WidgetTester tester) async {
      final now = DateTime.now();
      final entries = [
        WeightEntryEntity(
          id: 1,
          date: '2026-09-18',
          weightKg: 78.0,
          createdAt: now.subtract(const Duration(days: 3)),
        ),
        WeightEntryEntity(
          id: 2,
          date: '2026-09-19',
          weightKg: 77.5,
          createdAt: now.subtract(const Duration(days: 2)),
        ),
        WeightEntryEntity(
          id: 3,
          date: '2026-09-20',
          weightKg: 77.0,
          createdAt: now.subtract(const Duration(days: 1)),
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: WeightChartCard(
                entries: entries,
                goalWeight: 75.0,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('روند وزن'), findsOneWidget);
      expect(find.textContaining('هدف:'), findsOneWidget);
    });
  });
}
