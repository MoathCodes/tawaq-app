import 'dart:async';
import 'dart:ui' show Locale;

import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart'
    show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/database/bundled_database.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/storage/app_storage_paths.dart';
import 'package:tawaq/core/text/arabic_search_normalize.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/own_adhkar.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_dua_item.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_search_results.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/own_dhikr.dart';
import 'package:tawaq/l10n/app_localizations.dart';

part 'fortress_repository.g.dart';

const _assetDirectory = 'packages/hisn_elmoslem/assets/database';

const List<String> _databaseFiles = [
  HisnDatabaseNames.hisn,
  HisnDatabaseNames.collections,
  HisnDatabaseNames.commentary,
  HisnDatabaseNames.fakeHadith,
  HisnDatabaseNames.uthmani,
];

/// Minimum trimmed query length before global search runs.
const fortressSearchMinQueryLength = 2;

/// Opens the bundled adhkar databases.
@Riverpod(keepAlive: true)
Future<HisnClient> hisnClient(Ref ref) async {
  final directory = await resolveBundledDatabases(
    assetDirectory: _assetDirectory,
    fileNames: _databaseFiles,
    fallbackRoot: () async => (await AppStoragePaths.resolve()).fortress,
  );
  final client = await HisnClient.openFromDirectory(
    directory,
    searchKey: normalizeArabicForSearch,
  );
  ref.onDispose(client.close);
  return client;
}

/// Every collection with the user's own adhkar, as one [FortressRepository].
///
/// Once loaded, an edit gives the next repository at once, so pages do not go
/// back to their loading state. If the user's own adhkar cannot be read, the
/// bundled ones still show.
@Riverpod(keepAlive: true)
FutureOr<FortressRepository> fortressRepository(Ref ref) {
  final client = ref.watch(hisnClientProvider);
  final own = ref.watch(ownAdhkarStoreProvider);
  final language = ref.watch(localeProvider.select((locale) => locale.value));
  FortressRepository build(HisnClient client, List<OwnDhikr> ownAdhkar) =>
      FortressRepository(
        client,
        ownAdhkar: ownAdhkar,
        ownTitle: lookupAppLocalizations(Locale(language ?? 'ar'))
            .fortressOwnAdhkar,
      );

  if (client.value case final client? when own.hasValue || own.hasError) {
    return build(client, own.value ?? const []);
  }
  final loadedClient = ref.watch(hisnClientProvider.future);
  // The page of the user's own adhkar shows its error.
  final loadedOwn = ref
      .watch(ownAdhkarStoreProvider.future)
      .onError<Object>((_, _) => const []);
  return Future(() async => build(await loadedClient, await loadedOwn));
}

/// Maps bundled and user-written adhkar to Muslim Fortress domain models.
class FortressRepository {
  /// Creates the repository. Without [ownTitle] there is no chapter for
  /// [ownAdhkar].
  new(this._client, {this.ownAdhkar = const [], this.ownTitle});

  final HisnClient _client;

  /// The user's own adhkar, in their order.
  final List<OwnDhikr> ownAdhkar;

  /// Name of the chapter that holds [ownAdhkar].
  final String? ownTitle;

  Map<int, int>? _countsByTitleId;
  Map<int, String>? _titleNamesById;
  Map<int, FortressCollection>? _collectionsById;
  Set<int>? _featuredTitleIds;

  List<FortressCategory>? _chaptersCache;
  final Map<int, List<FortressDuaItem>> _duasByChapterId = {};
  final Map<int, HisnCommentary?> _commentaryByContentId = {};

  void _ensureChapterCaches() {
    if (_countsByTitleId != null &&
        _titleNamesById != null &&
        _featuredTitleIds != null) {
      return;
    }

    final titles = _client.titles.all();
    _countsByTitleId = _client.contents.countByTitleId();
    _titleNamesById = {for (final title in titles) title.id: title.name.trim()};
    _collectionsById = {
      for (final title in titles)
        title.id: FortressCollection.values.byName(title.collection),
    };
    _featuredTitleIds = _resolveFeaturedTitleIds();
  }

  /// All titles as sidebar/browse categories.
  ///
  /// Cached for the lifetime of this repository (client reopen invalidates).
  List<FortressCategory> loadChapters() {
    final cached = _chaptersCache;
    if (cached != null) return cached;

    _ensureChapterCaches();
    final counts = _countsByTitleId!;
    final featuredIds = _featuredTitleIds!;

    return _chaptersCache = [
      for (final title in _client.titles.all())
        FortressCategory(
          chapterId: title.id,
          title: title.name.trim(),
          recurrence: title.recurrence,
          supplicationCount: counts[title.id] ?? 0,
          collection: _collectionsById![title.id]!,
          featured: featuredIds.contains(title.id),
        ),
      if (ownTitle case final title?)
        FortressCategory(
          chapterId: kOwnAdhkarChapterId,
          title: title,
          recurrence: null,
          supplicationCount: ownAdhkar.length,
          collection: FortressCollection.own,
        ),
    ];
  }

  /// Dhikr items of a chapter.
  ///
  /// Cached per [chapterId] until the repository/client is reopened.
  List<FortressDuaItem> loadDuas(int chapterId) {
    final cached = _duasByChapterId[chapterId];
    if (cached != null) return cached;
    if (chapterId == kOwnAdhkarChapterId) {
      return _duasByChapterId[chapterId] = ownAdhkar.map(_mapOwn).toList();
    }

    _ensureChapterCaches();
    final categoryTitle = _titleNamesById![chapterId] ?? '';
    final items = _client.contents.byTitleId(chapterId);
    final flagsById = _client.commentary.flagsForContentIds({
      for (final item in items) item.id,
    });

    return _duasByChapterId[chapterId] = [
      for (final item in items)
        _mapContent(
          item,
          categoryTitle: categoryTitle,
          flags: flagsById[item.id],
        ),
    ];
  }

  /// One item by content id, or null when it no longer exists.
  FortressDuaItem? loadDua(int contentId) {
    if (contentId >= kFirstOwnDhikrId) {
      final own = ownAdhkar.where((dhikr) => dhikr.id == contentId).firstOrNull;
      return own == null ? null : _mapOwn(own);
    }
    final item = _client.contents.byId(contentId);
    if (item == null) return null;
    _ensureChapterCaches();
    return _mapContent(item, categoryTitle: _titleNamesById![item.titleId]!);
  }

  /// Global search across titles and dhikr contents, the user's own first.
  ///
  /// Without [limit], every match comes back.
  /// Returns [FortressSearchResults.empty] when [query] is shorter than
  /// [fortressSearchMinQueryLength] characters (after trim).
  FortressSearchResults search(String query, {int? limit}) {
    final trimmed = query.trim();
    if (trimmed.length < fortressSearchMinQueryLength) {
      return FortressSearchResults.empty;
    }

    // Keep the catalog's symmetric title matching when the single field
    // switches from browsing to content search. The upstream title index only
    // strips tashkeel, so passing a sourced vowelled title to it loses matches.
    final titles = loadChapters()
        .where((chapter) => arabicSearchContains(chapter.title, trimmed))
        .toList();
    final contentQuery = HisnSearchQuery(value: trimmed, limit: limit ?? -1);

    final (totalContents, contents) = _client.search.searchContents(
      contentQuery,
    );
    _ensureChapterCaches();
    final titleNames = _titleNamesById!;
    final flagsById = _client.commentary.flagsForContentIds({
      for (final item in contents) item.id,
    });

    final own = [
      if (ownTitle != null)
        for (final dhikr in ownAdhkar)
          if ([
            dhikr.text,
            dhikr.note,
            dhikr.source,
          ].nonNulls.any((text) => arabicSearchContains(text, trimmed)))
            _mapOwn(dhikr),
    ];

    final shown = own.take(limit ?? own.length).toList();

    return FortressSearchResults(
      totalTitles: titles.length,
      totalContents: own.length + totalContents,
      titles: titles.take(limit ?? titles.length).toList(),
      contents: FortressSearchHits(shown.length + contents.length, (index) {
        if (index < shown.length) {
          return FortressSearchContentHit(
            chapterId: kOwnAdhkarChapterId,
            categoryTitle: shown[index].category,
            item: shown[index],
          );
        }
        final item = contents[index - shown.length];
        final categoryTitle = titleNames[item.titleId] ?? '';
        return FortressSearchContentHit(
          chapterId: item.titleId,
          categoryTitle: categoryTitle,
          item: _mapContent(
            item,
            categoryTitle: categoryTitle,
            flags: flagsById[item.id],
          ),
        );
      }),
    );
  }

  /// Full commentary for a content id (load on demand for study sheets).
  ///
  /// Cached by [contentId] via existing Hisn commentary `byContentId`.
  HisnCommentary? loadCommentaryForContent(int contentId) {
    if (_commentaryByContentId.containsKey(contentId)) {
      return _commentaryByContentId[contentId];
    }
    final commentary = _client.commentary.byContentId(contentId);
    _commentaryByContentId[contentId] = commentary;
    return commentary;
  }

  /// Resolves default bookmark chapter ids in Hisn al-Muslim from
  /// [fortressDefaultBookmarkFragments].
  ///
  /// Each fragment maps to the first matching title; duplicate ids are skipped
  /// while preserving fragment order.
  List<int> defaultBookmarkChapterIds() {
    final seen = <int>{};
    final ids = <int>[];

    for (final fragment in fortressDefaultBookmarkFragments) {
      final matches = _client.titles.byNameFragments([fragment]);
      if (matches.isEmpty) continue;

      final id = matches.first.id;
      if (seen.add(id)) {
        ids.add(id);
      }
    }

    return ids;
  }

  FortressDuaItem _mapOwn(OwnDhikr dhikr) => FortressDuaItem(
    contentId: dhikr.id,
    category: ownTitle ?? '',
    collection: FortressCollection.own,
    text: dhikr.text,
    targetCount: dhikr.repeatCount,
    lines: [HisnPlainLine(dhikr.text)],
    source: dhikr.source,
    note: dhikr.note,
  );

  FortressDuaItem _mapContent(
    HisnContent item, {
    required String categoryTitle,
    HisnCommentaryFlags? flags,
  }) {
    return FortressDuaItem(
      contentId: item.id,
      category: categoryTitle,
      collection: _collectionsById![item.titleId]!,
      text: item.toPlainText(_client.uthmani),
      targetCount: item.repeatCount <= 0 ? 1 : item.repeatCount,
      source: item.source.isEmpty ? null : item.source,
      grading: item.hokm.isEmpty ? null : item.hokm,
      virtue: item.virtue.isEmpty ? null : item.virtue,
      commentaryFlags: flags,
      audioUrl: item.audio?.remoteUrl.toString(),
      lines: [
        for (final line in item.lines)
          if (line is HisnQuranExcerptLine)
            HisnPlainLine('﴿ ${_client.uthmani.getExcerpt(line)} ﴾')
          else
            line,
      ],
    );
  }

  Set<int> _resolveFeaturedTitleIds() {
    return {
      for (final title in _client.titles.byNameFragments(
        HisnFeaturedTitles.fragments,
      ))
        title.id,
    };
  }
}
