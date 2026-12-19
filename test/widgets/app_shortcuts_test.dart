import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/presentation/common/app_shortcuts.dart';

void main() {
  group('App Shortcuts Tests', () {
    test('defaultShortcuts contains expected desktop shortcut intents', () {
      final shortcuts = AppShortcuts.defaultShortcuts;

      expect(shortcuts.values, contains(const AddMealIntent()));
      expect(shortcuts.values, contains(const SearchFoodIntent()));
      expect(shortcuts.values, contains(const ResetTodayIntent()));
      expect(shortcuts.values, contains(const PreviousDayIntent()));
      expect(shortcuts.values, contains(const NextDayIntent()));
      expect(shortcuts.values, contains(const ToggleThemeIntent()));
      expect(shortcuts.values, contains(const ShowShortcutsHelpIntent()));
    });

    testWidgets('showHelpDialog displays keyboard shortcuts list', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => AppShortcuts.showHelpDialog(context),
                child: const Text('Open Help'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Help'));
      await tester.pumpAndSettle();

      expect(find.text('کلیدهای میانبر کیبورد (دسکتاپ)'), findsOneWidget);
      expect(find.text('ثبت وعده غذایی جدید'), findsOneWidget);
      expect(find.text('Ctrl + N'), findsOneWidget);
      expect(find.text('Ctrl + F'), findsOneWidget);
      expect(find.text('Ctrl + T'), findsOneWidget);

      // Dismiss dialog
      await tester.tap(find.text('متوجه شدم'));
      await tester.pumpAndSettle();

      expect(find.text('کلیدهای میانبر کیبورد (دسکتاپ)'), findsNothing);
    });
  });
}
