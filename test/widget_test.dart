import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/main.dart';

void main() {
  testWidgets('Spoonful app launches with RTL and Persian navigation', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: SpoonfulApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Verify App Title
    expect(find.text(AppStrings.appName), findsOneWidget);

    // Verify Navigation Bar items (امروز appears in both nav bar and today badge)
    expect(find.text(AppStrings.navToday), findsAtLeastNWidgets(1));
    expect(find.text(AppStrings.navHistory), findsOneWidget);
    expect(find.text(AppStrings.navWeight), findsOneWidget);
    expect(find.text(AppStrings.navSettings), findsOneWidget);

    // Verify RTL Directionality is active
    final directionality = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(directionality.textDirection, TextDirection.rtl);
  });
}
