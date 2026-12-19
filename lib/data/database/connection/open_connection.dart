import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const String kDatabaseFileName = 'spoonful.sqlite';

/// Resolves the active SQLite database file in the app-support directory
/// (avoiding user-visible/OneDrive-synced Documents on Windows).
/// Migrates once from legacy Documents location if present.
Future<File> resolveDatabaseFile() async {
  final supportDir = await getApplicationSupportDirectory();
  if (!await supportDir.exists()) {
    await supportDir.create(recursive: true);
  }
  final targetFile = File(p.join(supportDir.path, kDatabaseFileName));

  if (!await targetFile.exists()) {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final legacyFile = File(p.join(docsDir.path, kDatabaseFileName));
      if (await legacyFile.exists() && legacyFile.path != targetFile.path) {
        await legacyFile.copy(targetFile.path);
        for (final suffix in const ['-wal', '-shm']) {
          final sidecar = File('${legacyFile.path}$suffix');
          if (await sidecar.exists()) {
            await sidecar.copy('${targetFile.path}$suffix');
          }
        }
      }
    } catch (_) {
      // If Documents is unavailable, proceed with a fresh DB in app-support.
    }
  }

  return targetFile;
}

/// Opens native SQLite database connection for Android & Windows Desktop
LazyDatabase openConnection() {
  return LazyDatabase(() async {
    final file = await resolveDatabaseFile();
    return NativeDatabase.createInBackground(file);
  });
}
