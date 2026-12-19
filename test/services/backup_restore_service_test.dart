import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/domain/services/backup_restore_service.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('spoonful_backup_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('createBackup via VACUUM INTO and restoreBackup round-trip data cleanly', () async {
    final liveFile = File(p.join(tempDir.path, 'live.sqlite'));
    final backupPath = p.join(tempDir.path, 'backup.sqlite');

    final db = AppDatabase(NativeDatabase(liveFile));
    await db.into(db.meals).insert(
          MealsCompanion.insert(date: '2026-10-01', title: 'صبحانه'),
        );

    final service = BackupRestoreService(db);
    final saved = await service.createBackup(
      destinationPath: backupPath,
      tempDirOverride: tempDir,
    );
    expect(saved, backupPath);
    expect(await File(backupPath).exists(), isTrue);

    // Mutate live DB after backup
    await db.into(db.meals).insert(
          MealsCompanion.insert(date: '2026-10-02', title: 'ناهار'),
        );
    final beforeRestore = await db.select(db.meals).get();
    expect(beforeRestore.length, 2);

    // Create stale sidecar to verify cleanup
    final walSidecar = File('${liveFile.path}-wal');
    await walSidecar.writeAsBytes([1, 2, 3]);

    final restoreResult = await service.restoreBackup(
      filePath: backupPath,
      targetDbFile: liveFile,
      tempDirOverride: tempDir,
    );
    expect(restoreResult.success, isTrue);
    expect(await walSidecar.exists(), isFalse);

    final reopened = AppDatabase(NativeDatabase(liveFile));
    final meals = await reopened.select(reopened.meals).get();
    await reopened.close();

    expect(meals.length, 1);
    expect(meals.first.title, 'صبحانه');
  });

  test('restoreBackup rejects corrupt non-SQLite file and leaves live DB intact', () async {
    final liveFile = File(p.join(tempDir.path, 'live.sqlite'));
    final badFile = File(p.join(tempDir.path, 'bad.sqlite'));
    await badFile.writeAsBytes(List<int>.filled(1024, 42));

    final db = AppDatabase(NativeDatabase(liveFile));
    await db.into(db.meals).insert(
          MealsCompanion.insert(date: '2026-10-01', title: 'شام'),
        );

    final service = BackupRestoreService(db);
    final result = await service.restoreBackup(
      filePath: badFile.path,
      targetDbFile: liveFile,
      tempDirOverride: tempDir,
    );

    expect(result.success, isFalse);
    expect(result.errorMessage, isNotNull);
    final meals = await db.select(db.meals).get();
    expect(meals.length, 1);
    await db.close();
  });

  test('restoreBackup rejects unrelated SQLite database missing Spoonful tables', () async {
    final liveFile = File(p.join(tempDir.path, 'live.sqlite'));
    final foreignFile = File(p.join(tempDir.path, 'foreign.sqlite'));

    final foreignDb = AppDatabase(NativeDatabase(foreignFile));
    await foreignDb.customStatement('DROP TABLE meals');
    await foreignDb.close();

    final db = AppDatabase(NativeDatabase(liveFile));
    await db.into(db.meals).insert(
          MealsCompanion.insert(date: '2026-10-01', title: 'عصرانه'),
        );

    final service = BackupRestoreService(db);
    final result = await service.restoreBackup(
      filePath: foreignFile.path,
      targetDbFile: liveFile,
      tempDirOverride: tempDir,
    );

    expect(result.success, isFalse);
    expect(result.errorMessage, contains('قاشق سرپر'));
    final meals = await db.select(db.meals).get();
    expect(meals.length, 1);
    await db.close();
  });

  test('restoreBackup rejects backup with newer schema user_version', () async {
    final liveFile = File(p.join(tempDir.path, 'live.sqlite'));
    final newerFile = File(p.join(tempDir.path, 'newer.sqlite'));

    final newerDb = AppDatabase(NativeDatabase(newerFile));
    await newerDb.customStatement('PRAGMA user_version = 99');
    await newerDb.close();

    final db = AppDatabase(NativeDatabase(liveFile));
    final service = BackupRestoreService(db);
    final result = await service.restoreBackup(
      filePath: newerFile.path,
      targetDbFile: liveFile,
      tempDirOverride: tempDir,
    );

    expect(result.success, isFalse);
    expect(result.errorMessage, contains('جدیدتری'));
    await db.close();
  });
}
