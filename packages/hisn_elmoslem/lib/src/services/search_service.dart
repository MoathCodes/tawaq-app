import '../database/hisn_database.dart';
import '../models/content.dart';
import '../models/enums.dart';
import '../models/models.dart';
import '../parsers/hisn_row_mapper.dart';

/// Full-text search over titles and contents.
final class SearchService {
  /// Creates the service.
  SearchService(this._database);

  final HisnDatabase _database;

  /// Search titles.
  (int total, List<HisnTitle> items) searchTitles(HisnSearchQuery query) {
    if (query.value.trim().isEmpty) return (0, const []);

    final where = _buildWhere('search', query);
    final rows = _database.hisn.select('''
SELECT * FROM titles
${where.clause}
ORDER BY id ASC
LIMIT ? OFFSET ?
''', [...where.args, query.limit, query.offset]);

    final countRows = _database.hisn.select('''
SELECT COUNT(*) AS count FROM titles
${where.clause}
''', where.args);

    final total = countRows.first['count']! as int;
    return (total, rows.map(HisnRowMapper.mapTitle).toList());
  }

  /// Search contents.
  (int total, List<HisnContent> items) searchContents(HisnSearchQuery query) {
    if (query.value.trim().isEmpty) return (0, const []);

    final where = _buildWhere('search', query);
    final rows = _database.hisn.select('''
SELECT * FROM contents
${where.clause}
ORDER BY titleId, "order" ASC
LIMIT ? OFFSET ?
''', [...where.args, query.limit, query.offset]);

    if (query.limit < 0 && query.offset == 0) {
      return (rows.length, rows.map(HisnRowMapper.mapContent).toList());
    }
    final countRows = _database.hisn.select('''
SELECT COUNT(*) AS count FROM contents
${where.clause}
''', where.args);

    final total = countRows.first['count']! as int;
    return (total, rows.map(HisnRowMapper.mapContent).toList());
  }

  /// Dispatches search based on [query.target].
  (int total, List<Object> items) search(HisnSearchQuery query) {
    return switch (query.target) {
      HisnSearchTarget.title => () {
        final (total, titles) = searchTitles(query);
        return (total, titles.cast<Object>());
      }(),
      HisnSearchTarget.content => () {
        final (total, contents) = searchContents(query);
        return (total, contents.cast<Object>());
      }(),
    };
  }

  _WhereClause _buildWhere(String column, HisnSearchQuery query) {
    final value = query.value.trim();
    final (terms, joiner) = switch (query.mode) {
      HisnSearchMode.typical => ([value], ''),
      HisnSearchMode.allWords => (value.split(RegExp(r'\s+')), ' AND '),
      HisnSearchMode.anyWords => (value.split(RegExp(r'\s+')), ' OR '),
    };
    // A typed % or _ is text to find, not a wildcard.
    const match = r"LIKE '%' || replace(replace(replace(search_key(?), "
        r"'\', '\\'), '%', '\%'), '_', '\_') || '%' ESCAPE '\'";
    return _WhereClause(
      clause: 'WHERE (${terms.map((_) => 'search_key($column) $match')
          .join(joiner)})',
      args: terms,
    );
  }
}

final class _WhereClause {
  const _WhereClause({required this.clause, required this.args});

  final String clause;
  final List<Object> args;
}
