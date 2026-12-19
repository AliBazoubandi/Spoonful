import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:spoonful/core/utils/jalali_utils.dart';
import 'package:spoonful/data/database/app_database.dart';

class BackupRestoreService {
  final AppDatabase db;

  BackupRestoreService(this.db);

  /// Returns the File reference to the active SQLite database
  static Future<File> getDatabaseFile() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    return File(p.join(dbFolder.path, 'spoonful.sqlite'));
  }

  /// Creates a backup copy of the database and saves (Windows) or shares (Android)
  Future<String?> createBackup() async {
    final dbFile = await getDatabaseFile();
    if (!await dbFile.exists()) {
      return null;
    }

    final today = JalaliUtils.now();
    final dateSuffix = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final backupFileName = 'spoonful_backup_$dateSuffix.sqlite';

    if (Platform.isWindows) {
      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'محل ذخیره فایل پشتیبان را انتخاب کنید',
        fileName: backupFileName,
        type: FileType.custom,
        allowedExtensions: ['sqlite', 'db'],
      );

      if (savePath == null) return null; // Cancelled

      await dbFile.copy(savePath);
      return savePath;
    } else {
      // Mobile (Android)
      final tempDir = await getTemporaryDirectory();
      final tempBackup = File(p.join(tempDir.path, backupFileName));
      await dbFile.copy(tempBackup.path);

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

  /// Restores database from a user-selected backup file.
  /// Validates file header and size, creates safety backup before overwrite,
  /// and handles db closing safely.
  Future<RestoreResult> restoreBackup({String? filePath}) async {
    String? path = filePath;
    if (path == null) {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: 'فایل پشتیبان (.sqlite یا .db) را انتخاب کنید',
        type: FileType.custom,
        allowedExtensions: ['sqlite', 'db'],
      );

      if (result == null || result.files.isEmpty || result.files.first.path == null) {
        return const RestoreResult.cancelled();
      }
      path = result.files.first.path!;
    }

    final backupFile = File(path);
    if (!await backupFile.exists()) {
      return const RestoreResult.failure('فایل پشتیبان یافت نشد.');
    }

    // Validate SQLite 3 format
    final isValid = await isValidSqliteFile(backupFile);
    if (!isValid) {
      return const RestoreResult.failure(
        'فایل انتخاب‌شده نامعتبر است یا ساختار پایگاه‌داده SQLite ندارد.',
      );
    }

    final dbFile = await getDatabaseFile();
    final safetyBackup = File('${dbFile.path}.safety_bak');

    // Backup current DB before overwrite
    if (await dbFile.exists()) {
      try {
        await dbFile.copy(safetyBackup.path);
      } catch (e) {
        return RestoreResult.failure('امکان پشتیبان‌گیری موقت از اطلاعات فعلی وجود نداشت: $e');
      }
    }

    // Safely close connection before overwriting file
    try {
      await db.close();
    } catch (_) {}

    // Overwrite the existing database file with backup
    try {
      await backupFile.copy(dbFile.path);
      if (await safetyBackup.exists()) {
        await safetyBackup.delete();
      }
      return const RestoreResult.success();
    } catch (e) {
      // Rollback
      if (await safetyBackup.exists()) {
        try {
          await safetyBackup.copy(dbFile.path);
          await safetyBackup.delete();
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
