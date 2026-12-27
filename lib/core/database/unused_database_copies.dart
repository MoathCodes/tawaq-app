import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:tawaq/core/database/bundled_database.dart';
import 'package:tawaq/core/storage/app_storage_paths.dart';

/// Tafsir and translation copies that versions up to December 2026 made.
const _retiredCopies = [
  'tafseer_mouaser.db',
  'Quraan_AS.db',
  'Quraan_Ba.db',
  'Quraan_IK.db',
  'saheeh_international.db',
  'quran_bn.db',
  'quran_es.db',
  'quran_fr.db',
  'quran_id.db',
  'quran_ru.db',
  'quran_sv.db',
  'quran_tr.db',
  'quran_ur.db',
  'quran_zh.db',
];

/// Quran data that versions up to December 2026 copied to `content/quran`.
const _retiredQuranBoxes = [
  'ayahs',
  'hizbs',
  'juzs',
  'metadata',
  'pagelayouts',
  'search_index',
  'surahs',
];

/// Deletes copies of bundled databases left by versions that made them.
///
/// The databases are now read from the installed app, so a copy only takes
/// space, about 50 MB. Nothing the user wrote is in these files. Copies stay
/// where the platform cannot read assets in place, because they are in use.
Future<void> deleteUnusedDatabaseCopies(
  AppStoragePaths paths, {
  Directory? assetsRoot,
}) async {
  for (final name in [
    for (final box in _retiredQuranBoxes) ...['$box.hive', '$box.lock'],
    'manifest.json',
  ]) {
    final file = File(p.join(paths.quran.path, name));
    if (file.existsSync()) await file.delete();
  }
  if ((assetsRoot ?? bundledAssetsDirectory()) == null) return;
  for (final name in _retiredCopies) {
    for (final suffix in const ['', '.version.json', '.staging']) {
      final file = File(p.join(paths.contentDatabases.path, '$name$suffix'));
      if (file.existsSync()) await file.delete();
    }
  }
  if (paths.fortress.existsSync()) await paths.fortress.delete(recursive: true);
}
