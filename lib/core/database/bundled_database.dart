import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';
import 'package:tawaq/core/database/bundled_database_set_installer.dart';

/// Directory in which Flutter keeps the app's assets as ordinary files.
///
/// Desktop builds ship assets unpacked next to the executable, so a bundled
/// database can be read in place. Null where assets live inside an archive
/// (Android) or where the layout is unknown (`flutter test`).
Directory? bundledAssetsDirectory({String? executable, String? os}) {
  final platform = os ?? Platform.operatingSystem;
  final binDirectory = p.dirname(executable ?? Platform.resolvedExecutable);
  final path = switch (platform) {
    'linux' || 'windows' => p.join(binDirectory, 'data', 'flutter_assets'),
    'macos' => p.normalize(
      p.join(
        binDirectory,
        '..',
        'Frameworks',
        'App.framework',
        'Resources',
        'flutter_assets',
      ),
    ),
    _ => null,
  };
  if (path == null) return null;
  final directory = Directory(path);
  return directory.existsSync() ? directory : null;
}

/// Opens a content database that nothing writes to while the app runs.
///
/// `immutable` tells SQLite to skip locks and journal files, which is what
/// makes a read-only install location (`/usr`, a Flatpak, an app bundle) work.
/// The small page cache suits single-row lookups by key.
Database openImmutableDatabase(String path) {
  final uri = Uri.file(p.absolute(path))
      .replace(queryParameters: {'immutable': '1'});
  final database = sqlite3.open(
    uri.toString(),
    uri: true,
    mode: OpenMode.readOnly,
  );
  try {
    database.execute('PRAGMA cache_size = -256');
    return database;
  } on Object {
    database.close();
    rethrow;
  }
}

/// Finds the directory from which [fileNames] can be opened.
///
/// Normally that is the app's own asset folder, so nothing is copied. Only a
/// platform without unpacked assets gets a verified copy under [fallbackRoot].
Future<String> resolveBundledDatabases({
  required String assetDirectory,
  required List<String> fileNames,
  required Future<Directory> Function() fallbackRoot,
  Directory? assetsRoot,
  Future<ByteData> Function(String key)? loadAsset,
}) async {
  final root = assetsRoot ?? bundledAssetsDirectory();
  if (root != null) {
    final directory = p.joinAll([root.path, ...p.posix.split(assetDirectory)]);
    if (fileNames.every((name) => File(p.join(directory, name)).existsSync())) {
      return directory;
    }
  }

  final load = loadAsset ?? rootBundle.load;
  final contents = <String, Uint8List>{};
  for (final name in fileNames) {
    final data = await load(p.posix.join(assetDirectory, name));
    contents[name] = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
  }
  final versionKey = [
    for (final entry in contents.entries)
      '${entry.key}:${sha256.convert(entry.value)}',
  ].join('|');
  return installBundledDatabaseSet(
    root: await fallbackRoot(),
    versionKey: versionKey,
    fileNames: fileNames,
    load: (name) async => contents[name]!,
  );
}
