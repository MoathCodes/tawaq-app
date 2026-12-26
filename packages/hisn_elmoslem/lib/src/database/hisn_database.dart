import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../utils/database_path.dart';

/// Bundled SQLite database names.
abstract final class HisnDatabaseNames {
  /// Main Hisn al-Muslim content database.
  static const hisn = 'hisn_elmoslem.db';

  /// Further collections of adhkar, in the same tables as [hisn].
  static const collections = 'collections.db';

  /// Commentary / sharh database.
  static const commentary = 'commentary.db';

  /// Known weak or fabricated hadith warnings.
  static const fakeHadith = 'fake_hadith.db';

  /// Uthmani Quranic text for resolving [QuranText] placeholders.
  static const uthmani = 'quran.ar.uthmani.v2.db';
}

/// Opens read-only SQLite databases bundled with the package.
final class HisnDatabase {
  HisnDatabase._({
    required Database hisn,
    required Database commentary,
    required Database fakeHadith,
    required Database uthmani,
  })  : hisn = hisn,
        commentary = commentary,
        fakeHadith = fakeHadith,
        uthmani = uthmani;

  /// Titles and contents of Hisn al-Muslim and of the further collections.
  ///
  /// The two files are read as one: `titles`, `contents` and `chapter_items`
  /// are views over both.
  final Database hisn;

  /// Commentary database.
  final Database commentary;

  /// Fake hadith database.
  final Database fakeHadith;

  /// Uthmani Quran text database.
  final Database uthmani;

  /// Opens all bundled databases from the package asset layout.
  static Future<HisnDatabase> open() async {
    final directory = await resolveDatabaseDirectory();
    return openFromDirectory(directory);
  }

  /// Opens databases from [directory] containing the bundled `.db` files.
  ///
  /// [searchKey] folds spellings that a search should treat as equal. It is
  /// applied to the stored text and to the query.
  static Future<HisnDatabase> openFromDirectory(
    String directory, {
    String Function(String)? searchKey,
  }) => openFromPaths(
    hisnPath: p.join(directory, HisnDatabaseNames.hisn),
    collectionsPath: p.join(directory, HisnDatabaseNames.collections),
    commentaryPath: p.join(directory, HisnDatabaseNames.commentary),
    fakeHadithPath: p.join(directory, HisnDatabaseNames.fakeHadith),
    uthmaniPath: p.join(directory, HisnDatabaseNames.uthmani),
    searchKey: searchKey,
  );

  /// Opens the databases from one path each.
  static Future<HisnDatabase> openFromPaths({
    required String hisnPath,
    required String collectionsPath,
    required String commentaryPath,
    required String fakeHadithPath,
    required String uthmaniPath,
    String Function(String)? searchKey,
  }) async {
    return HisnDatabase._(
      hisn: _openTogether(hisnPath, collectionsPath, searchKey ?? (t) => t),
      commentary: sqlite3.open(commentaryPath, mode: OpenMode.readOnly),
      fakeHadith: sqlite3.open(fakeHadithPath, mode: OpenMode.readOnly),
      uthmani: sqlite3.open(uthmaniPath, mode: OpenMode.readOnly),
    );
  }

  static Database _openTogether(
    String hisnPath,
    String collectionsPath,
    String Function(String) searchKey,
  ) {
    final database = sqlite3.open(hisnPath, mode: OpenMode.readOnly);
    try {
      database
        ..createFunction(
          functionName: 'search_key',
          argumentCount: const AllowedArgumentCount(1),
          deterministic: true,
          function: (arguments) => searchKey(arguments.first as String? ?? ''),
        )
        ..execute('PRAGMA temp_store = MEMORY')
        ..execute('ATTACH DATABASE ? AS added', [collectionsPath])
        ..execute(_viewsOverBoth);
      return database;
    } on Object {
      database.close();
      rethrow;
    }
  }

  // Temporary views hide the tables of the same name, so every query below
  // reads both files. They live in memory and leave the files untouched.
  static const _viewsOverBoth = '''
CREATE TEMP VIEW titles AS
  SELECT id, "order", name, freq, search, audio, 'hisn' AS collection
    FROM main.titles
  UNION ALL
  SELECT id, "order", name, freq, search, NULL, collection FROM added.titles;

CREATE TEMP VIEW contents AS
  SELECT c.id, c."order", c.titleId, c.content, c.count, c.fadl, c.source,
      c.hokm, c.audio_url,
      coalesce(c.search, '') || ' ' || coalesce(q.search, '') AS search
    FROM main.contents c
    LEFT JOIN added.hisn_search q ON q.contentId = c.id
  UNION ALL
  SELECT id, "order", titleId, content, count, NULL, source, hokm, NULL, search
    FROM added.contents;

CREATE TEMP VIEW chapter_items AS
  SELECT titleId, id AS contentId, "order" FROM main.contents
  UNION ALL
  SELECT titleId, id, "order" FROM added.contents
  UNION ALL
  SELECT e.titleId, e.contentId, c."order"
    FROM added.excerpts e JOIN added.contents c ON c.id = e.contentId;
''';

  /// Closes all open database handles.
  void close() {
    hisn.close();
    commentary.close();
    fakeHadith.close();
    uthmani.close();
  }
}
