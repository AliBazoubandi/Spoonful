import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonful/core/l10n/app_strings.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/presentation/screens/settings/widgets/ai_export_dialog.dart';
import 'package:spoonful/presentation/screens/settings/widgets/backup_restore_dialog.dart';
import 'package:spoonful/presentation/state/food_providers.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('AI Export & Backup Dialogs Widget Tests', () {
    testWidgets('AiExportDialog renders export title, copy button, and CSV button', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: SingleChildScrollView(
                  child: AiExportDialog(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.exportForAI), findsOneWidget);
      expect(find.text(AppStrings.copyForAI), findsOneWidget);
      expect(find.text(AppStrings.exportCsv), findsOneWidget);
      expect(find.text('۷ روز گذشته'), findsOneWidget);
      expect(find.text('۳۰ روز گذشته'), findsOneWidget);
    });

    testWidgets('BackupRestoreDialog renders backup and restore buttons', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: BackupRestoreDialog(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.backupAndRestore), findsOneWidget);
      expect(find.text(AppStrings.createBackup), findsOneWidget);
      expect(find.text(AppStrings.restoreBackup), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });
  });
}
