import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawaq/feature/hadith/domain/models/hadith_filters.dart';

/// The independent search endpoints supported by the desk.
enum HadithSearchTarget { records, prose }

enum HadithRequestInterruption { collectionChanged }

enum HadithViewMode {
  search,
  bookmarks,
  topics,
  category,
  inauthentic,
  references,
}

sealed class HadithCollectionContext {
  const HadithCollectionContext();
}

class SearchCollection extends HadithCollectionContext {
  const SearchCollection({this.home = false});

  /// Explicit study desk navigation, independent of unfinished filter drafts.
  final bool home;
}

class SavedCollection extends HadithCollectionContext {
  const SavedCollection();
}

class TopicsCollection extends HadithCollectionContext {
  const TopicsCollection();
}

/// Exact source selectors and labels for the current thematic branch.
class HadithTopicStep {
  const HadithTopicStep(this.selector, this.label);
  final CategorySelector selector;
  final String label;
}

class CategoryCollection extends HadithCollectionContext {
  const CategoryCollection(
    this.category, {
    this.filters = const HadithFilters(),
  });
  final ThematicCategory category;

  /// Dorar narrows a topic by type, degree, order and takhrij only.
  final HadithFilters filters;
}

/// Dorar's list of widespread sayings that are not authentic.
class InauthenticCollection extends HadithCollectionContext {
  const InauthenticCollection();
}

/// The books and scholars Dorar relies on.
class ReferencesCollection extends HadithCollectionContext {
  const ReferencesCollection();
}

/// One committed response, with endpoint-specific paging semantics.
sealed class HadithSearchPage {
  const HadithSearchPage._({this.page = 1, this.metadata});
  const factory HadithSearchPage({
    int page,
    List<DetailedHadith> results,
    SearchMetadata? metadata,
  }) = HadithRecordPage;
  const factory HadithSearchPage.prose({
    int page,
    required List<SharhSnippet> snippets,
    SearchMetadata? metadata,
  }) = HadithProsePage;
  static const empty = HadithRecordPage();
  final int page;
  final SearchMetadata? metadata;
  List<DetailedHadith> get results => const [];
  List<SharhSnippet> get snippets => const [];
  List<InauthenticNarration> get narrations => const [];
  int get length => results.length + snippets.length + narrations.length;
  HadithSearchTarget get target => this is HadithProsePage
      ? HadithSearchTarget.prose
      : HadithSearchTarget.records;

  /// The package already stops this at the last page Dorar serves.
  int? get reachablePages {
    final pages = metadata?.totalPages;
    return pages == null || pages <= 0 ? null : pages;
  }

  bool get hasNextPage =>
      metadata?.pagination?.hasNextPage ??
      metadata?.hasNextPage ??
      (reachablePages != null && page < reachablePages!);
  bool get isEmpty => length == 0;
}

class HadithRecordPage extends HadithSearchPage {
  const HadithRecordPage({
    super.page = 1,
    this.results = const [],
    super.metadata,
  }) : super._();
  @override
  final List<DetailedHadith> results;
}

class HadithCategoryPage extends HadithSearchPage {
  const HadithCategoryPage({
    super.page = 1,
    this.results = const [],
    super.metadata,
  }) : super._();
  @override
  final List<DetailedHadith> results;
}

class HadithProsePage extends HadithSearchPage {
  const HadithProsePage({
    super.page = 1,
    required this.snippets,
    super.metadata,
  }) : super._();
  @override
  final List<SharhSnippet> snippets;
}

class HadithInauthenticPage extends HadithSearchPage {
  const HadithInauthenticPage({
    super.page = 1,
    required this.narrations,
    super.metadata,
  }) : super._();
  @override
  final List<InauthenticNarration> narrations;
}

sealed class HadithReaderSelection {
  const HadithReaderSelection();
  String get key;
}

/// Root selections refer to the loaded collection. Only drill-downs carry data.
class RecordSelection extends HadithReaderSelection {
  const RecordSelection(this.key, {this.related});
  @override
  final String key;
  final DetailedHadith? related;
}

class ProseSelection extends HadithReaderSelection {
  const ProseSelection(this.id);
  final SharhId id;
  @override
  String get key => 'prose:${id.value}';
}

class InauthenticSelection extends HadithReaderSelection {
  const InauthenticSelection(this.narration);
  final InauthenticNarration narration;
  @override
  String get key => keyFor(narration);
  static String keyFor(InauthenticNarration narration) =>
      'inauthentic:${narration.id}';
}

class HadithReaderEntry {
  const HadithReaderEntry(this.selection, {this.section, this.offset = 0});
  final HadithReaderSelection selection;
  final String? section;
  final double offset;
}

/// Route session only; durable data has independent owners.
class HadithSessionState {
  const HadithSessionState({
    this.context = const SearchCollection(),
    this.target = HadithSearchTarget.records,
    this.query = '',
    this.topicPath = const [],
    this.filters = const HadithFilters(),
    this.committedPage,
    this.committedQuery,
    this.committedFilters,
    this.searchOutcome = const AsyncData(HadithSearchPage.empty),
    this.readerTrail = const [],
    this.origin,
    this.resultsOffset = 0,
    this.isPaginating = false,
    this.paginationError,
    this.paginationRequestedPage,
    this.emptyNextPage,
  });
  final HadithCollectionContext context;
  final HadithSearchTarget target;
  final String query;
  final List<HadithTopicStep> topicPath;

  /// The topics above the open one, from the top. Null outside a topic.
  List<HadithTopicStep>? get topicAncestors => switch (context) {
    CategoryCollection() => topicPath,
    TopicsCollection() when topicPath.isNotEmpty => topicPath.sublist(
      0,
      topicPath.length - 1,
    ),
    _ => null,
  };
  final HadithFilters filters;
  final HadithSearchPage? committedPage;
  final String? committedQuery;
  final HadithFilters? committedFilters;
  bool get supportsFilters =>
      context is SearchCollection && target == HadithSearchTarget.records;
  final AsyncValue<HadithSearchPage> searchOutcome;
  final List<HadithReaderEntry> readerTrail;
  final HadithSessionState? origin;
  final double resultsOffset;
  final bool isPaginating;
  final Object? paginationError;
  final int? paginationRequestedPage;
  final int? emptyNextPage;
  HadithReaderEntry? get reader => readerTrail.lastOrNull;
  String? get selectedHadithKey => switch (readerTrail.firstOrNull?.selection) {
    RecordSelection(:final key) || InauthenticSelection(:final key) => key,
    _ => null,
  };
  String? get selectedSharhId => switch (reader?.selection) {
    ProseSelection(:final id) => id.value,
    _ => null,
  };
  HadithViewMode get mode => switch (context) {
    SearchCollection() => HadithViewMode.search,
    SavedCollection() => HadithViewMode.bookmarks,
    TopicsCollection() => HadithViewMode.topics,
    CategoryCollection() => HadithViewMode.category,
    InauthenticCollection() => HadithViewMode.inauthentic,
    ReferencesCollection() => HadithViewMode.references,
  };
  bool get isSearchMode => context is SearchCollection;

  /// Whether this collection is a paged list that Dorar serves.
  bool get isPaged => switch (context) {
    SearchCollection() ||
    CategoryCollection() ||
    InauthenticCollection() => true,
    SavedCollection() || TopicsCollection() || ReferencesCollection() => false,
  };

  /// The filters that shape the current list. A topic has its own.
  HadithFilters get activeFilters => switch (context) {
    CategoryCollection(:final filters) => filters,
    _ => filters,
  };

  /// Whether there is anything to look for in the chosen target.
  bool get hasSearch => canSearchFor(query);
  bool canSearchFor(String text) => target == HadithSearchTarget.records
      ? filters.toSearchParams(text).hasQuery
      : text.trim().isNotEmpty;
  bool get searchBusy => searchOutcome.isLoading || isPaginating;
  HadithSearchPage? get searchPage =>
      searchOutcome.asData?.value ?? committedPage;
  List<DetailedHadith> get results => searchPage?.results ?? const [];
  int get page => searchPage?.page ?? 1;
  SearchMetadata? get metadata => searchPage?.metadata;
  bool get canGoNext =>
      searchPage?.hasNextPage == true &&
      emptyNextPage != page + 1 &&
      (searchPage?.reachablePages == null ||
          page < searchPage!.reachablePages!);
  String? get hardSearchError => searchOutcome.hasError && searchPage == null
      ? '${searchOutcome.error}'
      : null;

  HadithSessionState copyWith({
    HadithCollectionContext? context,
    HadithSearchTarget? target,
    String? query,
    List<HadithTopicStep>? topicPath,
    HadithFilters? filters,
    HadithSearchPage? committedPage,
    bool clearCommittedPage = false,
    String? committedQuery,
    HadithFilters? committedFilters,
    AsyncValue<HadithSearchPage>? searchOutcome,
    List<HadithReaderEntry>? readerTrail,
    HadithSessionState? origin,
    bool clearOrigin = false,
    double? resultsOffset,
    bool? isPaginating,
    Object? paginationError,
    int? paginationRequestedPage,
    bool clearPaginationError = false,
    int? emptyNextPage,
    bool clearEmptyNextPage = false,
  }) => HadithSessionState(
    context: context ?? this.context,
    target: target ?? this.target,
    query: query ?? this.query,
    topicPath: topicPath ?? this.topicPath,
    filters: filters ?? this.filters,
    committedPage: clearCommittedPage
        ? null
        : committedPage ?? this.committedPage,
    committedQuery: committedQuery ?? this.committedQuery,
    committedFilters: committedFilters ?? this.committedFilters,
    searchOutcome: searchOutcome ?? this.searchOutcome,
    readerTrail: readerTrail ?? this.readerTrail,
    origin: clearOrigin ? null : origin ?? this.origin,
    resultsOffset: resultsOffset ?? this.resultsOffset,
    isPaginating: isPaginating ?? this.isPaginating,
    paginationRequestedPage:
        paginationRequestedPage ?? this.paginationRequestedPage,
    paginationError: clearPaginationError
        ? null
        : paginationError ?? this.paginationError,
    emptyNextPage: clearEmptyNextPage
        ? null
        : emptyNextPage ?? this.emptyNextPage,
  );
}
