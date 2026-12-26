import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:tawaq/feature/backup/domain/backup_section.dart';

/// Extension of a Tawaq backup file, without the dot.
const kBackupFileExtension = 'tawaq-backup';

/// Largest file worth reading. Real backups are far smaller.
const int kBackupMaxBytes = 64 * 1024 * 1024;

const _format = 'tawaq-backup';
const _formatVersion = 1;

/// Why a file cannot be restored.
enum BackupProblem {
  /// Not a Tawaq backup at all.
  foreign,

  /// Written in a format this version does not know.
  newerVersion,

  /// A Tawaq backup whose contents are incomplete or changed.
  damaged,

  /// The file could not be opened.
  unreadable,
}

/// A file that must not be restored.
class BackupFileException implements Exception {
  /// Creates a [BackupFileException].
  const new(this.problem);

  /// What is wrong with the file.
  final BackupProblem problem;

  @override
  String toString() => 'BackupFileException(${problem.name})';
}

/// The decoded contents of a backup file.
class BackupDocument {
  /// Creates a [BackupDocument].
  const new({
    required this.createdAt,
    required this.appVersion,
    required this.sections,
  });

  /// Decodes [bytes], checking the format, version and checksum in that order.
  ///
  /// Section contents still need [BackupSection.validate].
  factory decode(List<int> bytes) {
    final String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      throw const BackupFileException(BackupProblem.foreign);
    }
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      // A cut-off backup still opens with the marker [encode] writes first.
      throw BackupFileException(
        text.startsWith('{"format":"$_format"')
            ? BackupProblem.damaged
            : BackupProblem.foreign,
      );
    }
    if (json is! Map<String, dynamic> || json['format'] != _format) {
      throw const BackupFileException(BackupProblem.foreign);
    }
    final version = json['version'];
    if (version is int && version > _formatVersion) {
      throw const BackupFileException(BackupProblem.newerVersion);
    }
    final createdAt = DateTime.tryParse('${json['createdAt']}');
    final appVersion = json['appVersion'];
    final sections = json['sections'];
    if (version != _formatVersion ||
        createdAt == null ||
        appVersion is! String ||
        sections is! Map<String, dynamic> ||
        json['checksum'] != _checksum(sections)) {
      throw const BackupFileException(BackupProblem.damaged);
    }
    final decoded = <BackupSectionId, BackupItems>{};
    for (final id in BackupSectionId.values) {
      final items = sections[id.name];
      if (items == null && _addedLater.contains(id)) continue;
      if (items is! Map<String, dynamic>) {
        throw const BackupFileException(BackupProblem.damaged);
      }
      decoded[id] = items;
    }
    return BackupDocument(
      createdAt: createdAt,
      appVersion: appVersion,
      sections: decoded,
    );
  }

  /// When the backup was made.
  final DateTime createdAt;

  /// App version that made the backup.
  final String appVersion;

  /// Items of every section the file has.
  final Map<BackupSectionId, BackupItems> sections;

  /// Bytes of the backup file.
  List<int> encode() {
    final wire = {
      for (final id in BackupSectionId.values) id.name: ?sections[id],
    };
    return utf8.encode(
      jsonEncode({
        'format': _format,
        'version': _formatVersion,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'appVersion': appVersion,
        'checksum': _checksum(wire),
        'sections': wire,
      }),
    );
  }

  /// Sections the first backups did not have. A file without one says nothing
  /// about it, so restoring that file leaves the section as it is.
  static const _addedLater = {
    BackupSectionId.ownAdhkar,
    BackupSectionId.tasbihCounts,
  };

  static String _checksum(Object? sections) =>
      sha256.convert(utf8.encode(jsonEncode(sections))).toString();
}
