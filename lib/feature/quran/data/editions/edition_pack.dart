import 'dart:convert';
import 'dart:io';

import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:tawaq/core/database/bundled_database.dart';

/// Layout version of a pack file; readers reject other versions.
const editionPackSchema = 1;

/// Ayat in the Hafs count, which every edition here follows.
const quranAyahCount = MushafConstants.ayahCount;

/// One passage of an edition, covering one ayah or a run of them.
class EditionPassage {
  /// Creates a passage.
  const new({
    required this.sura,
    required this.firstAya,
    required this.lastAya,
    required this.text,
    this.notes,
    this.volume,
    this.page,
  });

  final int sura;
  final int firstAya;
  final int lastAya;

  /// The publisher's text, markup included, unchanged.
  final String text;

  /// Footnotes, as the publisher wrote them.
  final String? notes;

  /// Volume and page in the printed edition, when the publisher records them.
  final int? volume;
  final int? page;
}

/// A tafsir or translation stored as one small SQLite file.
///
/// A passage that explains several ayat is stored once and linked from each of
/// them; an ayah explained by several passages links to them in order. Long
/// passages are zlib-compressed one by one, so the file stays small on disk
/// and only the passage being read is ever expanded in memory.
class EditionPack {
  /// Opens the pack at [path].
  factory open(String path) {
    final database = openImmutableDatabase(path);
    try {
      return EditionPack._(
        readEditionPackInfo(database).version,
        database,
        database.prepare(
          'SELECT p.first, p.last, p.body, p.notes, p.volume, p.page '
          'FROM ayah a JOIN passage p ON p.id = a.passage '
          'WHERE a.key = ? ORDER BY a.ord',
        ),
      );
    } on Object {
      database.close();
      rethrow;
    }
  }

  new _(this.version, this._database, this._find);

  /// Version of the text as its publisher numbers it.
  final String version;

  final Database _database;
  final PreparedStatement _find;

  /// The passages explaining [sura]:[aya], empty when the edition has none.
  List<EditionPassage> read(int sura, int aya) => [
    for (final row in _find.select([ayahKey(sura, aya)]))
      EditionPassage(
        sura: sura,
        firstAya: (row['first'] as int) % 1000,
        lastAya: (row['last'] as int) % 1000,
        text: _decode(row['body'])!,
        notes: _decode(row['notes']),
        volume: row['volume'] as int?,
        page: row['page'] as int?,
      ),
  ];

  /// Closes the file.
  void close() {
    _find.close();
    _database.close();
  }
}

/// Sortable integer for an ayah: 2:255 is 2255.
int ayahKey(int sura, int aya) => sura * 1000 + aya;

/// Facts a pack states about itself.
typedef EditionPackInfo = ({String id, String version});

/// Checks that [path] is a complete, readable pack for [expectedId].
///
/// Throws a [FormatException] otherwise. Runs before a download replaces
/// anything the reader is using.
EditionPackInfo validateEditionPack(
  String path, {
  required String expectedId,
  int minimumAyat = 1,
}) {
  final Database database;
  try {
    database = openImmutableDatabase(path);
  } on SqliteException catch (error) {
    throw FormatException('Not an edition file: ${error.message}');
  }
  try {
    final check = database.select('PRAGMA quick_check');
    if (check.length != 1 || check.single.values.single != 'ok') {
      throw const FormatException('Damaged edition file');
    }
    final info = readEditionPackInfo(database);
    if (info.id != expectedId) {
      throw FormatException('Expected $expectedId, found ${info.id}');
    }
    final covered =
        database
                .select(
                  'SELECT COUNT(DISTINCT a.key) AS n '
                  'FROM ayah a JOIN passage p ON p.id = a.passage',
                )
                .single['n']
            as int;
    if (covered < minimumAyat || covered > quranAyahCount) {
      throw FormatException('Edition covers $covered ayat');
    }
    return info;
  } on SqliteException catch (error) {
    throw FormatException('Not an edition file: ${error.message}');
  } finally {
    database.close();
  }
}

/// Reads the identity stored in an open pack.
EditionPackInfo readEditionPackInfo(Database database) {
  final meta = {
    for (final row in database.select('SELECT key, value FROM meta'))
      row['key'] as String: row['value'] as String,
  };
  if (meta['schema'] != '$editionPackSchema') {
    throw FormatException('Unsupported edition layout ${meta['schema']}');
  }
  final id = meta['id'];
  final version = meta['version'];
  if (id == null || version == null) {
    throw const FormatException('Edition file does not name itself');
  }
  return (id: id, version: version);
}

/// Builds a pack from passages that arrive in mushaf order.
class EditionPackWriter {
  /// Creates the file at [path], replacing any earlier attempt.
  factory create(String path, {required String id, required String version}) {
    final file = File(path);
    if (file.existsSync()) file.deleteSync();
    final database = sqlite3.open(path);
    try {
      // The file is validated before use, so a crash here costs a retry.
      database.execute('''
        PRAGMA journal_mode = OFF;
        PRAGMA synchronous = OFF;
        CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)
          WITHOUT ROWID;
        CREATE TABLE passage (
          id INTEGER PRIMARY KEY,
          first INTEGER NOT NULL,
          last INTEGER NOT NULL,
          body NOT NULL,
          notes,
          volume INTEGER,
          page INTEGER
        );
        CREATE TABLE ayah (
          key INTEGER NOT NULL,
          ord INTEGER NOT NULL,
          passage INTEGER NOT NULL,
          PRIMARY KEY (key, ord)
        ) WITHOUT ROWID;
        BEGIN;
      ''');
      for (final entry in {
        'schema': '$editionPackSchema',
        'id': id,
        'version': version,
      }.entries) {
        database.execute('INSERT INTO meta VALUES (?, ?)', [
          entry.key,
          entry.value,
        ]);
      }
      return EditionPackWriter._(
        database,
        database.prepare('INSERT INTO passage VALUES (?, ?, ?, ?, ?, ?, ?)'),
        database.prepare('INSERT INTO ayah VALUES (?, ?, ?)'),
      );
    } on Object {
      database.close();
      rethrow;
    }
  }

  new _(this._database, this._passage, this._link);

  final Database _database;
  final PreparedStatement _passage;
  final PreparedStatement _link;
  var _nextId = 1;

  /// Stores [passage] once and returns its id for [link].
  int add(EditionPassage passage) {
    final id = _nextId++;
    _passage.execute([
      id,
      ayahKey(passage.sura, passage.firstAya),
      ayahKey(passage.sura, passage.lastAya),
      _encode(passage.text),
      passage.notes == null ? null : _encode(passage.notes!),
      passage.volume,
      passage.page,
    ]);
    return id;
  }

  /// Shows passage [id] as the [order]th one of [sura]:[aya].
  void link(int sura, int aya, int order, int id) =>
      _link.execute([ayahKey(sura, aya), order, id]);

  /// Commits and closes the file.
  void finish() {
    _database.execute('COMMIT');
    close();
  }

  /// Closes without committing; the caller deletes the file.
  void close() {
    _passage.close();
    _link.close();
    _database.close();
  }
}

/// Text stays text when compressing would not make it smaller.
Object _encode(String text) {
  final raw = utf8.encode(text);
  final packed = zlib.encode(raw);
  return packed.length < raw.length ? packed : text;
}

String? _decode(Object? value) => switch (value) {
  null => null,
  final String text => text,
  final List<int> packed => utf8.decode(zlib.decode(packed)),
  _ => throw FormatException('Unexpected passage type ${value.runtimeType}'),
};
