import 'dart:io';
import 'package:drift/drift.dart' show QueryExecutorUser;
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/data/database/app_database.dart';
import 'package:spoonful/data/database/connection/open_connection.dart';

class BackupValidationResult {
  final bool isValid;
  final String? errorMessage;

  const BackupValidationResult.valid()
      : isValid = true,
        errorMessage = null;

  const BackupValidationResult.invalid(this.errorMessage) : isValid = false;
}

class BackupRestoreService {
  final AppDatabase db;

  BackupRestoreService(this.db);

  /// Required Spoonful tables to accept a file as a valid backup.
  static const List<String> requiredTables = [
    'foods',
    'food_units',
    'meals',
    'meal_items',
    'weight_entries',
    'settings',
    'meal_title_history',
  ];

  /// Returns the File reference to the active SQLite database.
  static Future<File> getDatabaseFile() => resolveDatabaseFile();

  /// Creates a transactionally consistent snapshot using SQLite VACUUM INTO.
  Future<File> createSnapshotFile(Directory tempDir, String fileName) async {
    if (!await tempDir.exists()) {
      await tempDir.create(recursive: true);
    }
    final snapshotFile = File(p.join(tempDir.path, fileName));
    if (await snapshotFile.exists()) {
      await snapshotFile.delete();
    }
    await db.customStatement('VACUUM INTO ?', [snapshotFile.path]);
    return snapshotFile;
  }

  /// Creates a backup copy of the database and saves (Windows) or shares (Android).
  /// When [destinationPath] is provided, writes directly there (useful for tests).
  Future<String?> createBackup({
    String? destinationPath,
    Directory? tempDirOverride,
  }) async {
    final today = JalaliUtils.now();
    final dateSuffix =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final backupFileName = 'spoonful_backup_$dateSuffix.sqlite';

    if (destinationPath != null) {
      final target = File(destinationPath);
      final snapshot = await createSnapshotFile(
        tempDirOverride ?? target.parent,
        '${p.basename(destinationPath)}.tmp',
      );
      if (await target.exists()) {
        await target.delete();
      }
      await snapshot.rename(target.path);
      return target.path;
    }

    final tempDir = tempDirOverride ?? await getTemporaryDirectory();
    final tempBackup = await createSnapshotFile(tempDir, backupFileName);

    if (Platform.isWindows) {
      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'محل ذخیره فایل پشتیبان را انتخاب کنید',
        fileName: backupFileName,
        type: FileType.custom,
        allowedExtensions: ['sqlite', 'db'],
      );

      if (savePath == null) {
        if (await tempBackup.exists()) await tempBackup.delete();
        return null; // Cancelled
      }

      await tempBackup.copy(savePath);
      if (await tempBackup.exists()) await tempBackup.delete();
      return savePath;
    } else {
      await Share.shareXFiles(
        [XFile(tempBackup.path, name: backupFileName)],
        subject: 'پشتیبان پایگاه داده قاشق سرپر (Spoonful Database Backup)',
      );
      return 'shared';
    }
  }

  /// Magic bytes for SQLite 3 database file ("SQLite format 3\0")
  static const List<int> sqliteHeaderBytes = [
    0x53, 0x51, 0x4C, 0x69, 0x74, 0x65, 0x20, 0x66,
    0x6F, 0x72, 0x6D, 0x61, 0x74, 0x20, 0x33, 0x00,
  ];

  static const int minValidSqliteBytes = 512;

  /// Checks if a file has a valid SQLite 3 header and sufficient size.
  static Future<bool> isValidSqliteFile(File file) async {
    if (!await file.exists()) return false;
    final length = await file.length();
    if (length < minValidSqliteBytes) return false;

    RandomAccessFile? raf;
    try {
      raf = await file.open(mode: FileMode.read);
      final header = await raf.read(sqliteHeaderBytes.length);
      if (header.length < sqliteHeaderBytes.length) return false;
      for (int i = 0; i < sqliteHeaderBytes.length; i++) {
        if (header[i] != sqliteHeaderBytes[i]) return false;
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      await raf?.close();
    }
  }

  /// Deep-validates a backup file: header, integrity_check, schema version,
  /// and presence of required Spoonful tables.
  static Future<BackupValidationResult> validateBackupFile(
    File file, {
    required int maxSchemaVersion,
  }) async {
    if (!await isValidSqliteFile(file)) {
      return const BackupValidationResult.invalid(
        'فایل انتخاب‌شده نامعتبر است یا ساختار پایگاه‌داده SQLite ندارد.',
      );
    }

    NativeDatabase? probeDb;
    try {
      String? integrity;
      int userVersion = 0;
      Set<String> existingTables = {};
      probeDb = NativeDatabase(
        file,
        setup: (rawDb) {
          final intRows = rawDb.select('PRAGMA integrity_check');
          integrity = intRows.isNotEmpty
              ? intRows.first.values.first?.toString()
              : null;
          final verRows = rawDb.select('PRAGMA user_version');
          userVersion = verRows.isNotEmpty
              ? (verRows.first.values.first as num?)?.toInt() ?? 0
              : 0;
          final tblRows = rawDb.select(
            "SELECT name FROM sqlite_master WHERE type = 'table'",
          );
          existingTables = tblRows
              .map((r) => r['name']?.toString())
              .whereType<String>()
              .toSet();
          // Abort before Drift runs any migration or modifies PRAGMA user_version.
          throw const _ProbeComplete();
        },
      );
      try {
        await probeDb.ensureOpen(_ReadOnlyProbeUser());
      } on _ProbeComplete {
        // Expected: we collected all read-only metadata in setup().
      }

      if (integrity != 'ok') {
        return const BackupValidationResult.invalid(
          'ساختار داخلی فایل پشتیبان آسیب دیده است.',
        );
      }

      if (userVersion > maxSchemaVersion) {
        return const BackupValidationResult.invalid(
          'این فایل پشتیبان متعلق به نسخه جدیدتری از برنامه است و امکان بازیابی آن در این نسخه وجود ندارد.',
        );
      }

      final missingTables = requiredTables
          .where((table) => !existingTables.contains(table))
          .toList();
      if (missingTables.isNotEmpty) {
        return const BackupValidationResult.invalid(
          'این فایل پشتیبان متعلق به برنامه قاشق سرپر نیست یا جدول‌های ضروری را ندارد.',
        );
      }

      return const BackupValidationResult.valid();
    } catch (_) {
      return const BackupValidationResult.invalid(
        'امکان خواندن یا بررسی صحت فایل پشتیبان وجود نداشت.',
      );
    } finally {
      await probeDb?.close();
    }
  }

  static Future<void> _deleteSidecars(File dbFile) async {
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final sidecar = File('${dbFile.path}$suffix');
      if (await sidecar.exists()) {
        try {
          await sidecar.delete();
        } catch (_) {}
      }
    }
  }

  /// Restores database from a user-selected backup file.
  /// Validates in a staging copy before touching the active DB,
  /// cleans WAL/SHM/journal sidecars, and rolls back on failure.
  Future<RestoreResult> restoreBackup({
    String? filePath,
    File? targetDbFile,
    Directory? tempDirOverride,
  }) async {
    String? path = filePath;
    if (path == null) {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: 'فایل پشتیبان (.sqlite یا .db) را انتخاب کنید',
        type: FileType.custom,
        allowedExtensions: ['sqlite', 'db'],
      );

      if (result == null ||
          result.files.isEmpty ||
          result.files.first.path == null) {
        return const RestoreResult.cancelled();
      }
      path = result.files.first.path!;
    }

    final backupFile = File(path);
    if (!await backupFile.exists()) {
      return const RestoreResult.failure('فایل پشتیبان یافت نشد.');
    }

    // Stage into a temp copy so we never mutate the user's selected file
    final tempDir = tempDirOverride ?? await getTemporaryDirectory();
    if (!await tempDir.exists()) {
      await tempDir.create(recursive: true);
    }
    final stagingFile = File(
      p.join(
        tempDir.path,
        'spoonful_restore_staging_${DateTime.now().microsecondsSinceEpoch}.sqlite',
      ),
    );

    try {
      await backupFile.copy(stagingFile.path);
    } catch (e) {
      return RestoreResult.failure('خطا در خواندن فایل پشتیبان: $e');
    }

    final validation = await validateBackupFile(
      stagingFile,
      maxSchemaVersion: db.schemaVersion,
    );
    if (!validation.isValid) {
      if (await stagingFile.exists()) await stagingFile.delete();
      return RestoreResult.failure(
        validation.errorMessage ?? 'فایل پشتیبان نامعتبر است.',
      );
    }

    final dbFile = targetDbFile ?? await getDatabaseFile();
    final safetyBackup = File('${dbFile.path}.safety_bak');

    // Create a consistent safety backup if active DB exists
    if (await dbFile.exists()) {
      try {
        if (await safetyBackup.exists()) await safetyBackup.delete();
        await db.customStatement('VACUUM INTO ?', [safetyBackup.path]);
      } catch (_) {
        try {
          await dbFile.copy(safetyBackup.path);
        } catch (e) {
          if (await stagingFile.exists()) await stagingFile.delete();
          return RestoreResult.failure(
            'امکان پشتیبان‌گیری موقت از اطلاعات فعلی وجود نداشت: $e',
          );
        }
      }
    }

    // Close active connection before overwriting file
    try {
      await db.close();
    } catch (_) {}

    try {
      await _deleteSidecars(dbFile);
      await stagingFile.copy(dbFile.path);
      if (await stagingFile.exists()) await stagingFile.delete();

      final verify = await validateBackupFile(
        dbFile,
        maxSchemaVersion: db.schemaVersion,
      );
      if (!verify.isValid) {
        throw StateError(verify.errorMessage ?? 'Post-restore validation failed');
      }

      if (await safetyBackup.exists()) {
        await safetyBackup.delete();
      }
      return const RestoreResult.success();
    } catch (e) {
      // Rollback from safety backup
      if (await safetyBackup.exists()) {
        try {
          await _deleteSidecars(dbFile);
          await safetyBackup.copy(dbFile.path);
          await safetyBackup.delete();
        } catch (_) {}
      }
      if (await stagingFile.exists()) {
        try {
          await stagingFile.delete();
        } catch (_) {}
      }
      return RestoreResult.failure('خطا در جایگزینی فایل پایگاه داده: $e');
    }
  }
}

class RestoreResult {
  final bool success;
  final bool cancelled;
  final String? errorMessage;

  const RestoreResult.success()
      : success = true,
        cancelled = false,
        errorMessage = null;

  const RestoreResult.cancelled()
      : success = false,
        cancelled = true,
        errorMessage = null;

  const RestoreResult.failure(this.errorMessage)
      : success = false,
        cancelled = false;
}

class _ProbeComplete implements Exception {
  const _ProbeComplete();
}

class _ReadOnlyProbeUser extends QueryExecutorUser {
  _ReadOnlyProbeUser();

  @override
  Future<void> beforeOpen(executor, details) async {}

  @override
  int get schemaVersion => 1;
}
