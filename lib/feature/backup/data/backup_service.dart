import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:tawaq/feature/backup/domain/backup_document.dart';
import 'package:tawaq/feature/backup/domain/backup_section.dart';

/// How a backup is applied.
enum RestoreMode {
  /// Adds what is missing. Nothing on this computer is removed.
  merge,

  /// Makes this computer's data match the file.
  replace,
}

/// What restoring a file would do, worked out before anything changes.
class RestorePlan {
  const new _({
    required this.document,
    required this._current,
    required this._merged,
  });

  /// The checked file.
  final BackupDocument document;
  final Map<BackupSectionId, BackupItems> _current;
  final Map<BackupSectionId, BackupItems> _merged;

  /// Items the file holds in [id], or null if it was made before [id] existed.
  int? countIn(BackupSectionId id) => document.sections[id]?.length;

  /// Items stored on this computer in [id].
  int countHere(BackupSectionId id) => _current[id]!.length;

  /// Items stored in [id] once this file is restored with [mode].
  int countAfter(BackupSectionId id, RestoreMode mode) => switch (mode) {
    RestoreMode.merge => _merged[id]!.length,
    RestoreMode.replace => countIn(id) ?? countHere(id),
  };
}

/// The restore failed, and this computer's data is as it was before.
class RestoreRolledBackException implements Exception {
  /// Creates a [RestoreRolledBackException].
  const new(this.cause);

  /// The failure that stopped the restore.
  final Object cause;

  @override
  String toString() => 'RestoreRolledBackException($cause)';
}

/// The restore failed and undoing it failed too. The next start retries.
class RestoreInterruptedException implements Exception {
  /// Creates a [RestoreInterruptedException].
  const new(this.cause);

  /// The failure that stopped the rollback.
  final Object cause;

  @override
  String toString() => 'RestoreInterruptedException($cause)';
}

/// The safety copy of an unfinished restore cannot be read.
class UnusableSafetyCopyException implements Exception {
  /// Creates an [UnusableSafetyCopyException].
  const new(this.cause);

  /// Why it cannot be read.
  final Object cause;

  @override
  String toString() => 'UnusableSafetyCopyException($cause)';
}

/// Creates, checks and restores backup files.
///
/// Hive cannot change several boxes in one transaction. A safety copy and a
/// marker file stand in for one: while the marker exists, the stored data may
/// be half restored, and [recover] puts the safety copy back.
class BackupService {
  /// Creates a [BackupService] that keeps safety copies in [directory].
  new({
    required this.sections,
    required this.directory,
    Future<void> Function()? settle,
    DateTime Function()? now,
  }) : _settle = settle ?? (() async {}),
       _now = now ?? DateTime.now;

  /// Safety copies kept before the oldest is removed.
  static const keptSafetyCopies = 5;

  static const _safetyPrefix = 'before-restore-';

  /// Every section of user data.
  final List<BackupSection> sections;

  /// Where safety copies and the restore marker live.
  final Directory directory;

  /// Waits for edits that are not on disk yet.
  final Future<void> Function() _settle;
  final DateTime Function() _now;

  File get _marker => File(p.join(directory.path, 'restore-in-progress.json'));

  /// Collects everything stored now.
  Future<BackupDocument> snapshot({required String appVersion}) async {
    await _settle();
    return BackupDocument(
      createdAt: _now(),
      appVersion: appVersion,
      sections: {
        for (final section in sections) section.id: await section.read(),
      },
    );
  }

  /// Writes a backup of everything stored now to [path].
  Future<void> export(String path, {required String appVersion}) async {
    final bytes = (await snapshot(appVersion: appVersion)).encode();
    try {
      await _writeAtomically(File(path), bytes);
    } on FileSystemException {
      // The macOS sandbox opens only the chosen file, not a sibling to stage
      // in. A real failure throws again here.
      await File(path).writeAsBytes(bytes, flush: true);
    }
  }

  /// Reads and fully checks the file at [path]. Changes nothing.
  ///
  /// Throws a [BackupFileException] when the file must not be restored.
  Future<RestorePlan> inspect(String path) async {
    final List<int> bytes;
    try {
      final file = File(path);
      if (await file.length() > kBackupMaxBytes) {
        throw const BackupFileException(BackupProblem.foreign);
      }
      bytes = await file.readAsBytes();
    } on FileSystemException {
      throw const BackupFileException(BackupProblem.unreadable);
    }
    final document = BackupDocument.decode(bytes);
    final current = <BackupSectionId, BackupItems>{};
    final merged = <BackupSectionId, BackupItems>{};
    for (final section in sections) {
      final here = await section.read();
      final incoming = document.sections[section.id];
      current[section.id] = here;
      if (incoming == null) {
        merged[section.id] = here;
        continue;
      }
      try {
        section.validate(incoming);
      } on Object {
        // Model decoders throw many error types for wrong shapes.
        throw const BackupFileException(BackupProblem.damaged);
      }
      merged[section.id] = section.merge(here, incoming);
    }
    return RestorePlan._(document: document, current: current, merged: merged);
  }

  /// Applies [plan]. Returns the safety copy made just before.
  ///
  /// Throws [RestoreRolledBackException] when nothing changed in the end.
  Future<File> restore(
    RestorePlan plan,
    RestoreMode mode, {
    required String appVersion,
  }) async {
    // Read again: the user may have kept working since the file was checked.
    final before = await snapshot(appVersion: appVersion);
    final target = {
      for (final section in sections)
        if (plan.document.sections[section.id] case final incoming?)
          section.id: switch (mode) {
            RestoreMode.replace => incoming,
            RestoreMode.merge => section.merge(
              before.sections[section.id]!,
              incoming,
            ),
          },
    };
    await directory.create(recursive: true);
    final safetyCopy = File(
      p.join(
        directory.path,
        '$_safetyPrefix${before.createdAt.microsecondsSinceEpoch}'
        '.$kBackupFileExtension',
      ),
    );
    await _writeAtomically(safetyCopy, before.encode());
    await _writeAtomically(
      _marker,
      utf8.encode(jsonEncode({'safetyCopy': p.basename(safetyCopy.path)})),
    );
    try {
      await _apply(target, before.sections);
    } on Object catch (error) {
      try {
        await _apply(before.sections, null);
        await _marker.delete();
      } on Object catch (rollbackError) {
        throw RestoreInterruptedException(rollbackError);
      } finally {
        await _refresh();
      }
      throw RestoreRolledBackException(error);
    }
    await _marker.delete();
    await _refresh();
    await _removeOldSafetyCopies();
    return safetyCopy;
  }

  /// Undoes a restore the app did not live to finish.
  ///
  /// Must run before anything reads user data. Returns whether it changed
  /// anything. A storage failure throws and keeps the marker for a retry.
  Future<bool> recover() async {
    if (!await _marker.exists()) return false;
    final BackupDocument document;
    try {
      final marker = jsonDecode(await _marker.readAsString());
      final name = (marker as Map<String, dynamic>)['safetyCopy'] as String;
      document = BackupDocument.decode(
        await File(p.join(directory.path, p.basename(name))).readAsBytes(),
      );
    } on Object catch (error) {
      // Without a readable safety copy a retry can never succeed, and it
      // would keep the app from opening. Keep the marker aside as evidence.
      await _marker.rename('${_marker.path}.failed');
      throw UnusableSafetyCopyException(error);
    }
    await _apply(document.sections, null);
    await _marker.delete();
    return true;
  }

  Future<void> _apply(
    Map<BackupSectionId, BackupItems> target,
    Map<BackupSectionId, BackupItems>? unchangedFrom,
  ) async {
    for (final section in sections) {
      final items = target[section.id];
      if (items == null) continue;
      final stored = unchangedFrom?[section.id];
      if (stored != null && jsonEncode(stored) == jsonEncode(items)) continue;
      await section.write(items);
    }
  }

  Future<void> _refresh() async {
    for (final section in sections) {
      await section.refresh();
    }
  }

  Future<void> _removeOldSafetyCopies() async {
    final copies = await directory
        .list()
        .where((entry) => entry is File)
        .where((entry) => p.basename(entry.path).startsWith(_safetyPrefix))
        .toList();
    copies.sort((a, b) => b.path.compareTo(a.path));
    for (final old in copies.skip(keptSafetyCopies)) {
      await old.delete();
    }
  }

  Future<void> _writeAtomically(File target, List<int> bytes) async {
    final staging = File('${target.path}.part');
    try {
      await staging.writeAsBytes(bytes, flush: true);
      await staging.rename(target.path);
    } on Object {
      if (await staging.exists()) await staging.delete();
      rethrow;
    }
  }
}
