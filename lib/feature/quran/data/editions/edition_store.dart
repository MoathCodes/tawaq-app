import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:tawaq/core/database/bundled_database.dart';
import 'package:tawaq/feature/quran/data/editions/edition_pack.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';

const _bundledDirectory = 'assets/database/quran';

/// Raised when a selected edition has not been downloaded.
class EditionNotInstalledException implements Exception {
  /// Creates the exception.
  const new(this.edition);

  /// The edition the reader asked for.
  final QuranEdition edition;

  @override
  String toString() => 'EditionNotInstalledException: ${edition.id}';
}

/// A downloaded edition on disk.
class InstalledEdition {
  /// Creates an installed edition record.
  const new({required this.id, required this.version, required this.bytes});

  final String id;
  final String version;
  final int bytes;
}

/// Owns edition files: which exist, opening them, and replacing them.
class EditionStore {
  /// Creates the store. [downloads] is where downloaded packs live and
  /// [bundledFallback] is used only where assets cannot be opened in place.
  new({
    required this._downloads,
    required this._bundledFallback,
    this._assetsRoot,
  });

  final Future<Directory> Function() _downloads;
  final Future<Directory> Function() _bundledFallback;
  final Directory? _assetsRoot;

  final _open = <String, Future<EditionPack>>{};
  var _attempt = 0;

  /// Reads the passages of [edition] explaining [sura]:[aya].
  ///
  /// Throws [EditionNotInstalledException] when it must be downloaded first.
  Future<List<EditionPassage>> read(
    QuranEdition edition,
    int sura,
    int aya,
  ) async => (await _pack(edition)).read(sura, aya);

  Future<EditionPack> _pack(QuranEdition edition) {
    final existing = _open[edition.id];
    if (existing != null) return existing;
    final opening = _openPack(edition);
    _open[edition.id] = opening;
    // A failed open must not be remembered: the file may arrive later.
    opening.then<void>(
      (_) {},
      onError: (_, _) {
        if (identical(_open[edition.id], opening)) {
          unawaited(_open.remove(edition.id));
        }
      },
    );
    return opening;
  }

  /// A downloaded copy wins over the bundled one: it is a newer version.
  Future<EditionPack> _openPack(QuranEdition edition) async {
    final file = await _file(edition.id);
    if (file.existsSync()) {
      try {
        return EditionPack.open(file.path);
      } on Object {
        if (!edition.isBundled) rethrow;
      }
    }
    if (edition.isBundled) {
      final name = '${edition.id}.db';
      final directory = await resolveBundledDatabases(
        assetDirectory: _bundledDirectory,
        fileNames: [name],
        fallbackRoot: () async =>
            Directory(p.join((await _bundledFallback()).path, edition.id)),
        assetsRoot: _assetsRoot,
      );
      return EditionPack.open(p.join(directory, name));
    }
    throw EditionNotInstalledException(edition);
  }

  Future<File> _file(String id) async =>
      File(p.join((await _downloads()).path, '$id.db'));

  /// Version of [edition] the reader sees now.
  Future<String> version(QuranEdition edition) async =>
      (await _pack(edition)).version;

  /// A new path on the same volume for building a pack before [install].
  ///
  /// Each attempt gets its own, so a cancelled download that is still winding
  /// down cannot touch the one that replaced it.
  Future<File> stagingFile(String id) async {
    final directory = await _downloads();
    await directory.create(recursive: true);
    return File(p.join(directory.path, '$id.${_attempt++}.staging'));
  }

  /// Deletes what an interrupted download left behind. Run before the first
  /// download of a session.
  Future<void> clearStaging() async {
    final directory = await _downloads();
    if (!directory.existsSync()) return;
    await for (final entity in directory.list()) {
      if (entity is File && entity.path.contains('.staging')) {
        await entity.delete();
      }
    }
  }

  /// Every readable downloaded edition, keyed by id.
  Future<Map<String, InstalledEdition>> installed() async {
    final directory = await _downloads();
    final result = <String, InstalledEdition>{};
    if (!directory.existsSync()) return result;
    await for (final entity in directory.list()) {
      if (entity is! File) continue;
      if (p.extension(entity.path) != '.db') continue;
      final id = p.basenameWithoutExtension(entity.path);
      try {
        final database = openImmutableDatabase(entity.path);
        try {
          final info = readEditionPackInfo(database);
          if (info.id != id) continue;
          result[id] = InstalledEdition(
            id: id,
            version: info.version,
            bytes: await entity.length(),
          );
        } finally {
          database.close();
        }
      } on Object {
        // An unreadable file counts as not installed, so it can be fetched
        // again.
        continue;
      }
    }
    return result;
  }

  /// Puts a validated [staged] file in place of any earlier copy of [id].
  Future<void> install(String id, File staged) async {
    await _release(id);
    await staged.rename((await _file(id)).path);
  }

  /// Deletes a downloaded edition.
  Future<void> remove(String id) async {
    await _release(id);
    final file = await _file(id);
    if (file.existsSync()) await file.delete();
  }

  /// Closes [id] first: Windows cannot replace a file that is open.
  Future<void> _release(String id) async {
    final opening = _open.remove(id);
    if (opening == null) return;
    try {
      (await opening).close();
    } on Object {
      // It never opened.
    }
  }

  /// Closes every open edition.
  Future<void> dispose() => _open.keys.toList().map(_release).wait;
}
