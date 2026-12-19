import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/main.dart';
import 'package:spoonful/presentation/routes/app_router.dart';
import 'package:spoonful/presentation/state/feature_providers.dart';
import 'package:spoonful/presentation/state/food_providers.dart';
import 'package:spoonful/presentation/widgets/hamster/hamster_mascot.dart';

void main() {
  testWidgets('Full app lifecycle: launches, renders mascot, and navigates tabs smoothly', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          databaseInitProvider.overrideWith((ref) async {}),
          autoBackupCheckProvider.overrideWith((ref) async {}),
        ],
        child: const SpoonfulApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 1. App name & RTL Verification
    expect(find.text(AppStrings.appName), findsWidgets);
    expect(find.byType(HamsterMascot), findsWidgets);

    // 2. Verify Bottom Navigation Destinations exist
    expect(find.byType(NavigationDestination), findsNWidgets(4));

    // 3. Navigate to History tab via router
    appRouter.go('/history');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(AppStrings.navHistory), findsWidgets);

    // 4. Navigate to Weight tab via router
    appRouter.go('/weight');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(AppStrings.weightTracking), findsOneWidget);

    // 5. Navigate to Settings tab via router
    appRouter.go('/settings');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(AppStrings.settings), findsWidgets);
    expect(find.text(AppStrings.nutritionGoals), findsOneWidget);

    // 6. Navigate back to Today tab
    appRouter.go('/today');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(AppStrings.appName), findsWidgets);

    // Unmount and flush Drift stream-close zero-duration timers
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await db.close();
  });
}
