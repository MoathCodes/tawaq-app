import 'dart:async';

import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/shortcuts/shortcuts.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/flush_end.dart';
import 'package:tawaq/core/widgets/page_numbers.dart';
import 'package:tawaq/core/widgets/popover_focus.dart';
import 'package:tawaq/feature/hadith/data/database/hadith_local_database.dart';
import 'package:tawaq/feature/hadith/domain/models/hadith_filters.dart';
import 'package:tawaq/feature/hadith/domain/models/hadith_locale_extensions.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_failure_message.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_session_state.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_screen_settings_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_accessibility.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_help.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_inauthentic.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_loading_cards.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_references.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_topics.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_card_layout.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_result_card.dart';
import 'package:tawaq/theme/theme.dart';

/// Typed collections with one scroll/pager path and no modal detail destination.
class HadithResultsColumn extends HookConsumerWidget {
  const HadithResultsColumn({this.focusNodes, super.key});
  final Map<String, FocusNode>? focusNodes;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(
      hadithSessionControllerProvider.select(
        (s) => (
          s.context,
          s.target,
          s.query,
          s.filters,
          s.searchOutcome,
          s.selectedHadithKey,
          s.selectedSharhId,
          s.isPaginating,
          s.paginationError,
          s.emptyNextPage,
        ),
      ),
    );
    final session = ref.read(hadithSessionControllerProvider);
    final controller = ref.read(hadithSessionControllerProvider.notifier);
    final scroll = useScrollController(
      initialScrollOffset: session.resultsOffset,
    );
    final focus = useFocusNode();
    final localNodes = useMemoized(() => <String, FocusNode>{});
    final nodes = focusNodes ?? localNodes;
    useEffect(
      () => () {
        for (final node in localNodes.values) {
          node.dispose();
        }
      },
      [localNodes],
    );
    FocusNode nodeFor(String key) => nodes.putIfAbsent(key, FocusNode.new);
    useEffect(() {
      void changed() => controller.setResultsOffset(scroll.offset);
      scroll.addListener(changed);
      return () => scroll.removeListener(changed);
    }, [scroll]);
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients)
          scroll.jumpTo(
            session.resultsOffset.clamp(0, scroll.position.maxScrollExtent),
          );
      });
      return null;
    }, [session.context, session.searchPage]);
    final l10n = context.l10n;
    void select(DetailedHadith record) {
      ref.read(hadithScreenSettingsProvider.notifier).setReaderCollapsed(false);
      unawaited(controller.selectHadith(record));
    }

    void browse() {
      controller.openSearchHome();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) AppSearchFocusRegistry.instance.focus();
      });
    }

    // A topic can be empty only because of its own filters.
    final narrowed =
        session.context is CategoryCollection &&
        session.activeFilters.activeCount > 0;
    Widget empty({bool saved = false}) => Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: EmptyStatePanel(
          icon: saved ? FLucideIcons.bookmark : FLucideIcons.search,
          title: saved ? l10n.hadithSavedEmptyTitle : l10n.noResults,
          hint: saved ? l10n.hadithSavedEmptyHint : l10n.hadithSearchEmptyHint,
          action: FButton(
            variant: .outline,
            mainAxisSize: MainAxisSize.min,
            onPress: narrowed
                ? () => controller.setCategoryFilters(const HadithFilters())
                : browse,
            child: Text(
              narrowed
                  ? l10n.hadithClearAllFilters
                  : saved
                  ? l10n.hadithBrowseAction
                  : l10n.hadithEditSearchAction,
            ),
          ),
        ),
      ),
    );

    Widget records(List<DetailedHadith> items) => items.isEmpty
        ? empty()
        : ListView.separated(
            controller: scroll,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            // A card opens the hadith, whose text can be selected there.
            itemBuilder: (_, index) => NonSelectable(
              child: HadithResultCard(
                key: ValueKey('record:${items[index].recordKey}'),
                focusNode: nodeFor(items[index].recordKey),
                hadith: items[index],
                query: session.isSearchMode
                    ? (session.committedQuery ?? session.query)
                    : '',
                resultOrdinal: index + 1,
                onSelect: () => select(items[index]),
              ),
            ),
          );
    Widget saved(Map<String, SavedHadithEntry> entries) => entries.isEmpty
        ? empty(saved: true)
        : ListView.separated(
            controller: scroll,
            itemCount: entries.length,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (_, index) {
              final entry = entries.values.elementAt(index);
              if (entry.hadith case final record?)
                return Column(
                  key: ValueKey('saved:${entry.key}'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HadithResultCard(
                      hadith: record,
                      resultOrdinal: index + 1,
                      isFavorite: true,
                      isSelected: session.selectedHadithKey == entry.key,
                      focusNode: nodeFor(entry.key),
                      onSelect: () {
                        ref
                            .read(hadithScreenSettingsProvider.notifier)
                            .setReaderCollapsed(false);
                        controller.selectSavedEntry(entry.key);
                      },
                      onToggleFavorite: () async {
                        try {
                          await controller.removeSavedEntry(entry.key);
                        } catch (_) {
                          if (context.mounted)
                            showFToast(
                              context: context,
                              title: Text(l10n.hadithBookmarkFailed),
                            );
                        }
                      },
                    ),
                    if (entry.richContentUnavailable)
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Text(l10n.hadithRichContentUnavailable),
                      ),
                  ],
                );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.hadithUnreadableSaved),
                  FButton(
                    variant: .outline,
                    onPress: () async {
                      try {
                        await ref
                            .read(hadithFavoritesStoreProvider.notifier)
                            .remove(entry.key);
                      } catch (_) {
                        if (context.mounted)
                          showFToast(
                            context: context,
                            title: Text(l10n.hadithBookmarkFailed),
                          );
                      }
                    },
                    child: Text(l10n.menuRemoveBookmark),
                  ),
                ],
              );
            },
          );
    Widget renderPage(HadithSearchPage page) => switch (page) {
      HadithProsePage(:final snippets) =>
        snippets.isEmpty
            ? empty()
            : ListView.separated(
                controller: scroll,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                itemCount: snippets.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (_, index) {
                  final snippet = snippets[index];
                  // The excerpt ends with the blank lines of its page.
                  final text = snippet.text.trim();
                  return HadithSelectableCard(
                    key: ValueKey('prose:${snippet.id}'),
                    selected: session.selectedSharhId == snippet.id,
                    semanticsLabel: text,
                    onSelect: () {
                      ref
                          .read(hadithScreenSettingsProvider.notifier)
                          .setReaderCollapsed(false);
                      controller.selectSharh(snippet);
                    },
                    child: Text(
                      text,
                      style: context.theme.typography.body.lg.copyWith(
                        height: 1.8,
                      ),
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                    ),
                  );
                },
              ),
      HadithInauthenticPage(:final narrations) =>
        narrations.isEmpty
            ? empty()
            : ListView.separated(
                controller: scroll,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                itemCount: narrations.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (_, index) {
                  final narration = narrations[index];
                  final key = InauthenticSelection.keyFor(narration);
                  return HadithInauthenticCard(
                    key: ValueKey(key),
                    narration: narration,
                    focusNode: nodeFor(key),
                    selected: session.selectedHadithKey == key,
                    onSelect: () {
                      ref
                          .read(hadithScreenSettingsProvider.notifier)
                          .setReaderCollapsed(false);
                      controller.selectInauthentic(narration);
                    },
                  );
                },
              ),
      _ => records(page.results),
    };
    Widget body;
    if (session.context is SavedCollection) {
      body = ref
          .watch(hadithFavoritesStoreProvider)
          .when(
            data: saved,
            loading: () => const Center(child: FCircularProgress.loader()),
            error: (_, _) => _Retry(
              onRetry: () => ref.invalidate(hadithFavoritesStoreProvider),
            ),
          );
    } else if (session.context is TopicsCollection) {
      body = SingleChildScrollView(
        controller: scroll,
        child: const HadithTopics(),
      );
    } else if (session.context is ReferencesCollection) {
      return const HadithReferences();
    } else {
      body = session.searchPage != null
          ? renderPage(session.searchPage!)
          : session.searchOutcome.when(
              skipLoadingOnRefresh: true,
              skipError: session.searchPage != null,
              loading: () => session.target == HadithSearchTarget.prose
                  ? const HadithProseLoading()
                  : const HadithLoadingCards(),
              error: (error, _) => _Retry(
                message: hadithFailureMessage(error, l10n),
                onRetry: controller.search,
              ),
              data: renderPage,
            );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (session.context case CategoryCollection(:final category))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(category.name, style: context.theme.typography.body.lg),
          ),
        if (session.context is InauthenticCollection) ...[
          Semantics(
            header: true,
            child: Text(
              l10n.hadithInauthentic,
              style: context.theme.typography.body.lg.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.hadithInauthenticHint,
            style: context.theme.typography.body.sm.copyWith(
              color: context.theme.colors.mutedForeground,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (session.isPaged) const NonSelectable(child: _ResultTools()),
        if (session.context is SavedCollection &&
            (ref.watch(hadithFavoritesStoreProvider).value?.isNotEmpty ??
                false))
          NonSelectable(
            child: Text(
              localizedDigits(
                l10n,
                l10n.hadithResultsCount(
                  ref.watch(hadithFavoritesStoreProvider).value?.length ?? 0,
                ),
              ),
            ),
          ),
        if (session.searchOutcome.hasError && session.searchPage != null)
          _Retry(
            message: hadithFailureMessage(session.searchOutcome.error, l10n),
            onRetry: controller.search,
          ),
        Expanded(
          key: const ValueKey('hadith-collection-body'),
          child: AppShortcutScope(
            shortcuts: {
              AppShortcut.hadithResultNext,
              AppShortcut.hadithResultPrev,
            },
            handlers: {
              AppShortcut.hadithResultNext: () =>
                  unawaited(controller.selectAdjacentResult(1)),
              AppShortcut.hadithResultPrev: () =>
                  unawaited(controller.selectAdjacentResult(-1)),
            },
            child: Focus(
              focusNode: focus,
              child: Listener(
                onPointerDown: (_) => focus.requestFocus(),
                child: body,
              ),
            ),
          ),
        ),
        if (session.paginationError != null)
          _Retry(
            message: hadithFailureMessage(session.paginationError, l10n),
            onRetry: () => controller.goToPage(
              session.paginationRequestedPage ?? session.page + 1,
            ),
          ),
        if (session.isPaged) _Pager(),
      ],
    );
  }
}

class _ResultTools extends ConsumerWidget {
  const _ResultTools();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(
      hadithSessionControllerProvider.select(
        (s) => (s.context, s.target, s.filters, s.searchPage, s.searchBusy),
      ),
    );
    final session = ref.read(hadithSessionControllerProvider);
    final controller = ref.read(hadithSessionControllerProvider.notifier);
    final l10n = context.l10n;
    final inTopic = session.context is CategoryCollection;
    final filters = session.activeFilters;
    void update(HadithFilters next) => unawaited(
      inTopic
          ? controller.setCategoryFilters(next)
          : controller.setFilters(next),
    );
    final refreshing = session.searchBusy && session.searchPage != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(
                child: session.searchPage == null
                    ? const SizedBox.shrink()
                    : Semantics(
                        liveRegion: refreshing,
                        child: Text(
                          refreshing
                              ? l10n.hadithUpdating
                              : localizedDigits(
                                  l10n,
                                  session.searchPage!.isPartial
                                      ? l10n.hadithResultsOnPage(
                                          session.searchPage!.length,
                                        )
                                      : l10n.hadithResultsCount(
                                          session.searchPage!.length,
                                        ),
                                ),
                          style: context.theme.typography.body.sm.copyWith(
                            fontWeight: refreshing ? FontWeight.w600 : null,
                          ),
                        ),
                      ),
              ),
              if (inTopic) _TopicFilters(filters: filters, onChange: update),
              if (inTopic || session.supportsFilters)
                PopoverFocus(
                  builder: (focus) => FPopoverMenu(
                    focusNode: focus,
                    menuBuilder: (_, popover, _) => [
                      FItemGroup(
                        children: [
                          for (final degreeOrder in [false, true])
                            FItem(
                              prefix: Icon(
                                filters.sort ==
                                        (degreeOrder ? HadithSort.degree : null)
                                    ? FLucideIcons.check
                                    : FLucideIcons.arrowDownWideNarrow,
                                size: 16,
                              ),
                              title: HadithHelpLabel(
                                label: degreeOrder
                                    ? l10n.hadithDegreeOrder
                                    : l10n.hadithDorarOrder,
                                help: l10n.hadithDegreeOrderHelp,
                              ),
                              onPress: () {
                                popover.hide();
                                update(
                                  filters.copyWith(
                                    sort: degreeOrder
                                        ? HadithSort.degree
                                        : null,
                                  ),
                                );
                              },
                            ),
                          FItem(
                            prefix: Icon(
                              filters.specialist
                                  ? FLucideIcons.check
                                  : FLucideIcons.link,
                              size: 16,
                            ),
                            title: HadithHelpLabel(
                              label: l10n.hadithSpecialist,
                              help: l10n.hadithSpecialistHelp,
                            ),
                            onPress: () {
                              popover.hide();
                              update(
                                filters.copyWith(
                                  specialist: !filters.specialist,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                    builder: (_, popover, _) => FlushEnd(
                      child: FButton(
                        variant: .ghost,
                        size: .sm,
                        mainAxisSize: MainAxisSize.min,
                        prefix: const Icon(
                          FLucideIcons.arrowDownWideNarrow,
                          size: 16,
                        ),
                        onPress: () => focus.toggle(popover),
                        child: Text(
                          filters.sort == HadithSort.degree
                              ? l10n.hadithDegreeOrder
                              : filters.specialist
                              ? l10n.hadithSpecialist
                              : l10n.hadithDorarOrder,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 4,
          child: refreshing
              ? ExcludeSemantics(
                  child: FProgress(
                    key: const ValueKey('hadith-refresh-progress'),
                    style: .delta(
                      constraints: const BoxConstraints.tightFor(height: 2),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// Narrows a topic by the types and degrees Dorar offers for it.
class _TopicFilters extends StatelessWidget {
  const _TopicFilters({required this.filters, required this.onChange});
  final HadithFilters filters;
  final ValueChanged<HadithFilters> onChange;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final count = filters.types.length + filters.degrees.length;
    FItem option(String label, bool selected, VoidCallback toggle) => FItem(
      prefix: Icon(
        selected ? FLucideIcons.squareCheck : FLucideIcons.square,
        size: 16,
      ),
      selected: selected,
      title: Text(label),
      onPress: toggle,
    );
    return PopoverFocus(
      builder: (focus) => FPopoverMenu(
        focusNode: focus,
        style: const .delta(maxWidth: 360),
        menuBuilder: (_, popover, _) => [
          FItemGroup(
            children: [
              for (final type in HadithTypeFilter.values)
                option(
                  type.getLocaleName(l10n),
                  filters.types.contains(type),
                  () => onChange(
                    filters.copyWith(
                      types: filters.types.contains(type)
                          ? ({...filters.types}..remove(type))
                          : {...filters.types, type},
                    ),
                  ),
                ),
            ],
          ),
          FItemGroup(
            children: [
              for (final degree in HadithDegree.values.where(
                (degree) => degree != HadithDegree.all,
              ))
                option(
                  degree.getLocaleName(l10n),
                  filters.degrees.contains(degree),
                  () => onChange(
                    filters.copyWith(
                      degrees: filters.degrees.contains(degree)
                          ? ([...filters.degrees]..remove(degree))
                          : [...filters.degrees, degree],
                    ),
                  ),
                ),
            ],
          ),
          if (count > 0)
            FItemGroup(
              children: [
                FItem(
                  prefix: const Icon(FLucideIcons.x, size: 16),
                  title: Text(l10n.hadithClearAllFilters),
                  onPress: () {
                    unawaited(popover.hide());
                    onChange(filters.copyWith(types: {}, degrees: []));
                  },
                ),
              ],
            ),
        ],
        builder: (_, popover, _) => FButton(
          variant: count > 0 ? .secondary : .ghost,
          size: .sm,
          mainAxisSize: MainAxisSize.min,
          prefix: const Icon(FLucideIcons.slidersHorizontal, size: 16),
          onPress: () => focus.toggle(popover),
          child: Text(
            count == 0
                ? l10n.hadithFilterTab
                : localizedDigits(l10n, '${l10n.hadithFilterTab} ($count)'),
          ),
        ),
      ),
    );
  }
}

class _Pager extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(
      hadithSessionControllerProvider.select(
        (s) => (
          s.context,
          s.target,
          s.query,
          s.filters,
          s.searchOutcome,
          s.selectedHadithKey,
          s.selectedSharhId,
          s.isPaginating,
          s.paginationError,
          s.emptyNextPage,
        ),
      ),
    );
    final session = ref.read(hadithSessionControllerProvider);
    final pages = session.searchPage?.reachablePages;
    if (session.page == 1 &&
        !session.canGoNext &&
        (pages == null || pages <= 1))
      return const SizedBox.shrink();
    final controller = ref.read(hadithSessionControllerProvider.notifier);
    if (pages != null)
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: ExcludeFocus(
          excluding: session.searchBusy,
          child: IgnorePointer(
            ignoring: session.searchBusy,
            child: Opacity(
              opacity: session.searchBusy ? .5 : 1,
              child: NonSelectable(
                child: PageNumbers(
                  pages: pages,
                  page: session.page,
                  onChange: (page) {
                    if (!session.searchBusy) {
                      unawaited(controller.goToPage(page));
                    }
                  },
                ),
              ),
            ),
          ),
        ),
      );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        FButton.icon(
          variant: .outline,
          semanticsTooltip: context.l10n.fortressPrevious,
          onPress: !session.searchBusy && session.page > 1
              ? () => controller.goToPage(session.page - 1)
              : null,
          child: const Icon(FLucideIcons.chevronLeft),
        ),
        NonSelectable(
          child: Text(localizedDigits(context.l10n, '${session.page}')),
        ),
        FButton.icon(
          variant: .outline,
          semanticsTooltip: context.l10n.next,
          onPress: !session.searchBusy && session.canGoNext
              ? () => controller.goToPage(session.page + 1)
              : null,
          child: const Icon(FLucideIcons.chevronRight),
        ),
      ],
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.onRetry, this.message});
  final String? message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.sm,
      children: [
        Text(message ?? context.l10n.hadithRequestFailed),
        FButton(
          variant: .secondary,
          onPress: onRetry,
          child: Text(context.l10n.retryAction),
        ),
      ],
    ),
  );
}

class HadithRecentQueries extends ConsumerWidget {
  const HadithRecentQueries({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(hadithRecentSearchesStoreProvider)
      .when(
        loading: () => const SizedBox.shrink(),
        error: (_, _) => _Retry(
          message: context.l10n.hadithRecentsLoadFailed,
          onRetry: () => ref.invalidate(hadithRecentSearchesStoreProvider),
        ),
        data: (items) => items.isEmpty
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      context.l10n.hadithRecentSearches,
                      style: context.theme.typography.body.sm.copyWith(
                        color: context.theme.colors.mutedForeground,
                      ),
                    ),
                    for (final query in items.take(5)) _RecentQuery(query),
                    FButton(
                      variant: .ghost,
                      size: .sm,
                      mainAxisSize: MainAxisSize.min,
                      onPress: () => _clearRecents(context, ref),
                      child: Text(context.l10n.hadithClearAllRecents),
                    ),
                  ],
                ),
              ),
      );
}

/// One recent search: press it to run it again, or its cross to forget it.
class _RecentQuery extends ConsumerWidget {
  const _RecentQuery(this.query);
  final String query;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final removeLabel = hadithRemoveRecentSearchSemanticsLabel(
      query,
      context.l10n,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colors.card,
        borderRadius: theme.radii.full,
        border: Border.all(color: theme.surfaces.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FTappable(
            onPress: () => ref
                .read(hadithSessionControllerProvider.notifier)
                .setQuery(query),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 4, 6),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Text(
                  query,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.sm,
                ),
              ),
            ),
          ),
          FTappable(
            semanticsLabel: removeLabel,
            onPress: () async {
              try {
                await ref
                    .read(hadithRecentSearchesStoreProvider.notifier)
                    .removeQuery(query);
              } catch (_) {
                if (context.mounted)
                  showFToast(
                    context: context,
                    title: Text(context.l10n.hadithRecentsUpdateFailed),
                  );
              }
            },
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 10, 8),
              child: Icon(
                FLucideIcons.x,
                size: 14,
                color: theme.colors.mutedForeground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _clearRecents(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final confirmed = await showFDialog<bool>(
    context: context,
    builder: (dialogContext, style, animation) => FDialog(
      style: style,
      animation: animation,
      builder: (context, dialogStyle) => ForuiDialogLayout(
        style: dialogStyle,
        expandActions: true,
        title: Text(l10n.hadithClearRecentsConfirm),
        body: const SizedBox.shrink(),
        actions: [
          FButton(
            variant: .secondary,
            onPress: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FButton(
            variant: .destructive,
            onPress: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.hadithClearAllRecents),
          ),
        ],
      ),
    ),
  );
  if (confirmed != true || !context.mounted) return;
  try {
    await ref.read(hadithRecentSearchesStoreProvider.notifier).clearAll();
  } catch (_) {
    if (context.mounted)
      showFToast(context: context, title: Text(l10n.hadithRecentsUpdateFailed));
  }
}
