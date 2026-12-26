import 'dart:collection';

import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_dua_item.dart';

/// A content-level global search hit with its parent chapter.
class FortressSearchContentHit {
  /// Creates a search content hit.
  const new({
    required this.chapterId,
    required this.categoryTitle,
    required this.item,
  });

  /// Parent Hisn title id.
  final int chapterId;

  /// Parent chapter title.
  final String categoryTitle;

  /// Matching dhikr item.
  final FortressDuaItem item;
}

/// Hits that are built when they are first shown.
///
/// A common word matches hundreds of items, and only a few fit the screen.
class FortressSearchHits extends ListBase<FortressSearchContentHit> {
  /// Creates a list of [length] hits.
  new(this.length, this._build);

  @override
  final int length;

  final FortressSearchContentHit Function(int index) _build;
  final _built = <int, FortressSearchContentHit>{};

  @override
  FortressSearchContentHit operator [](int index) {
    RangeError.checkValidIndex(index, this);
    return _built[index] ??= _build(index);
  }

  @override
  set length(int _) => throw UnsupportedError('Search hits are read-only');

  @override
  void operator []=(int _, FortressSearchContentHit _) =>
      throw UnsupportedError('Search hits are read-only');
}

/// Aggregated Hisn search results for titles and contents.
class FortressSearchResults {
  /// Creates search results.
  const new({
    required this.titles,
    required this.contents,
    required this.totalTitles,
    required this.totalContents,
  });

  /// Empty result set used before a query or when nothing matches.
  static const empty = FortressSearchResults(
    titles: [],
    contents: [],
    totalTitles: 0,
    totalContents: 0,
  );

  /// Matching title rows (may be truncated by query limit).
  final List<FortressCategory> titles;

  /// Matching content hits (may be truncated by query limit).
  final List<FortressSearchContentHit> contents;

  /// Total title matches reported by Hisn search.
  final int totalTitles;

  /// Total content matches reported by Hisn search.
  final int totalContents;

  /// Whether both title and content lists are empty.
  bool get isEmpty => titles.isEmpty && contents.isEmpty;
}
