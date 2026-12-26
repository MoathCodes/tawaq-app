import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:tawaq/core/storage/app_storage_paths.dart';

/// Boxes that hold the user's own settings and records.
const _userBoxes = [
  'riverpod_persist',
  'prayer_completions',
  'prayer_completions_meta',
  'quran_ayah_notes',
  'hadith_favorites',
  'hadith_recent_searches',
];

/// Brings user data from the folders used up to 1.0.0-beta.8 into [paths].
///
/// Beta.8 kept its Hive boxes in the user's Documents folder and recitations in
/// a nested `tawaq` folder, and Windows builds stored support files under
/// `com.example`. Boxes are copied and the originals stay where they are.
///
/// Runs once: the Hive folder exists afterwards, whether or not there was
/// anything to import. It must run before anything creates that folder or the
/// log file. Throws when existing data cannot be copied, because starting
/// without it would hide the user's records behind an empty profile.
Future<void> importLegacyStorage(
  AppStoragePaths paths, {
  Future<Directory> Function() documentsDirectory =
      getApplicationDocumentsDirectory,
  bool? isMacOS,
  bool? isWindows,
}) async {
  if (paths.hive.existsSync()) return;

  final oldSupport = (isWindows ?? Platform.isWindows)
      ? Directory(p.join(paths.root.parent.parent.path, 'com.example', 'Tawaq'))
      : null;

  await _moveRecitations(paths, oldSupport);

  final oldHive = oldSupport == null
      ? null
      : Directory(p.join(oldSupport.path, 'hive'));
  if (oldHive != null && _holdsProfile(oldHive)) {
    await _copyBoxes(oldHive, paths.hive);
    return;
  }

  // macOS asks for permission when an app reads Documents, so look there only
  // when an earlier version has run. Every version writes this log at startup.
  final hasRunBefore = File(p.join(paths.logs.path, 'tawaq.log')).existsSync();
  if ((isMacOS ?? Platform.isMacOS) && !hasRunBefore) return;

  final Directory documents;
  try {
    documents = await documentsDirectory();
  } on MissingPlatformDirectoryException {
    // Linux without `xdg-user-dir`. Beta.8 could not start there either.
    return;
  }
  if (_holdsProfile(documents)) await _copyBoxes(documents, paths.hive);
}

/// Throws when the system denies access, which `existsSync` reports as missing.
bool _holdsProfile(Directory directory) {
  try {
    File(p.join(directory.path, '${_userBoxes.first}.hive')).lengthSync();
    return true;
  } on PathNotFoundException {
    return false;
  }
}

/// Copies into a staging folder and renames it, so an interrupted import is
/// repeated in full on the next launch.
Future<void> _copyBoxes(Directory source, Directory target) async {
  final staging = Directory('${target.path}.importing');
  if (staging.existsSync()) await staging.delete(recursive: true);
  await staging.create(recursive: true);
  for (final box in _userBoxes) {
    // `.hivec` is Hive's compaction file; it is the only copy if the app died
    // between deleting the old box and renaming the compacted one.
    for (final name in ['$box.hive', '$box.hivec']) {
      final file = File(p.join(source.path, name));
      if (!file.existsSync()) continue;
      final copy = await file.copy(p.join(staging.path, name));
      final handle = await copy.open(mode: FileMode.append);
      try {
        await handle.flush();
      } finally {
        await handle.close();
      }
    }
  }
  await staging.rename(target.path);
}

/// Saved audio can be downloaded again, so a failed move never blocks startup.
Future<void> _moveRecitations(
  AppStoragePaths paths,
  Directory? oldSupport,
) async {
  if (paths.recitations.existsSync()) return;
  for (final support in [paths.root, ?oldSupport]) {
    for (final segments in [
      ['tawaq', 'recitations'],
      if (support != paths.root) ['recitations'],
    ]) {
      final old = Directory(p.joinAll([support.path, ...segments]));
      if (!old.existsSync()) continue;
      try {
        await old.rename(paths.recitations.path);
        return;
      } on FileSystemException {
        continue;
      }
    }
  }
}
