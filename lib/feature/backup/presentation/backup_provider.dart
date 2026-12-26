import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:tawaq/feature/backup/data/backup_service.dart';
import 'package:tawaq/feature/backup/domain/backup_document.dart';

/// The backup service. The app layer supplies it with every data section.
final backupServiceProvider = FutureProvider<BackupService>(
  (ref) => throw UnimplementedError('Provided by the app layer'),
);

/// The system's save and open windows.
final backupFilePickerProvider = Provider<BackupFilePicker>(
  (ref) => const BackupFilePicker(),
);

/// Asks the user for a backup file.
class BackupFilePicker {
  /// Creates a [BackupFilePicker].
  const new();

  List<XTypeGroup> _types(String label) => [
    XTypeGroup(label: label, extensions: const [kBackupFileExtension]),
  ];

  /// Where to save a new backup. Null when the user cancels.
  Future<String?> chooseSavePath({
    required String suggestedName,
    required String typeLabel,
  }) async {
    final chosen = await getSaveLocation(
      acceptedTypeGroups: _types(typeLabel),
      suggestedName: suggestedName,
    );
    return chosen == null ? null : withBackupExtension(chosen.path);
  }

  /// The backup to restore. Null when the user cancels.
  Future<String?> chooseFile({required String typeLabel}) async =>
      (await openFile(acceptedTypeGroups: _types(typeLabel)))?.path;
}

/// Adds the backup extension when the user typed a name without it.
///
/// The save window asked about replacing the name it was given, not this one,
/// so an existing file here gets a number instead of being replaced.
String withBackupExtension(String path) {
  if (p.extension(path) == '.$kBackupFileExtension') return path;
  var candidate = '$path.$kBackupFileExtension';
  for (var copy = 2; File(candidate).existsSync(); copy++) {
    candidate = '$path ($copy).$kBackupFileExtension';
  }
  return candidate;
}
