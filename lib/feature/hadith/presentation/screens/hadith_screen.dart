import 'dart:async';

import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/page_width.dart';
import 'package:tawaq/core/layout/persisted_horizontal_split_pane.dart';
import 'package:tawaq/core/layout/responsive.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/shortcuts/shortcuts.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/flush_end.dart';
import 'package:tawaq/core/widgets/page_arrival.dart';
import 'package:tawaq/core/widgets/page_header.dart';
import 'package:tawaq/core/widgets/page_keys.dart';
import 'package:tawaq/core/widgets/popover_focus.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/core/widgets/sheet_surface.dart';
import 'package:tawaq/feature/hadith/data/database/hadith_local_database.dart';
import 'package:tawaq/feature/hadith/domain/models/hadith_persisted_settings.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_desk_layout.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_session_state.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_screen_settings_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_detail_pane.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/filters/hadith_filter_form.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/filters/hadith_filter_interaction.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_inauthentic.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_results_column.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_search_column.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_topics.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_result_card.dart';
import 'package:tawaq/theme/theme.dart';

class HadithPage extends ConsumerStatefulWidget {
  const HadithPage({super.key});
  @override
  ConsumerState<HadithPage> createState() => _HadithPageState();
}

class _HadithPageState extends ConsumerState<HadithPage> {
  final _resultFocus = <String, FocusNode>{};
  final _mainKey = GlobalKey();
  final _deskFocus = FocusNode(debugLabel: 'Hadith desk', skipTraversal: true);
  FPersistentSheetController? _readerSheet;
  FPersistentSheetController? _filterSheet;
  Size? _readerSheetSize;
  TextDirection? _readerSheetDirection;
  bool _closingReader = false;
  bool _closingFilters = false;
  String? _rootKey;
  HadithReaderSelection? _previousSelection;

  Future<void> _hideReader() async {
    final sheet = _readerSheet;
    if (sheet == null || _closingReader) return;
    _closingReader = true;
    try {
      await sheet.hide().orCancel;
    } on TickerCanceled {
      return;
    } finally {
      if (identical(_readerSheet, sheet)) {
        _readerSheet = null;
        sheet.dispose();
      }
      _closingReader = false;
    }
  }

  Future<void> _hideFilters() async {
    final sheet = _filterSheet;
    if (sheet == null || _closingFilters) return;
    _closingFilters = true;
    try {
      await sheet.hide().orCancel;
    } on TickerCanceled {
      return;
    } finally {
      if (identical(_filterSheet, sheet)) {
        _filterSheet = null;
        sheet.dispose();
      }
      _closingFilters = false;
    }
  }

  void _closeReader() {
    ref.read(hadithSessionControllerProvider.notifier).clearSelection();
    unawaited(_hideReader());
  }

  Widget _reader() => _DeskReader(onClose: _closeReader);

  @override
  void dispose() {
    final reader = _readerSheet;
    _readerSheet = null;
    reader?.dispose();
    final filters = _filterSheet;
    _filterSheet = null;
    filters?.dispose();
    _deskFocus.dispose();
    for (final node in _resultFocus.values) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(
      hadithSessionControllerProvider.select(
        (s) => (
          s.context,
          s.target,
          s.reader?.selection,
          s.origin != null,
          s.query,
          s.searchPage?.isEmpty,
          s.filters.optionalPhrases,
        ),
      ),
    );
    ref.watch(hadithFilterInteractionProvider);
    final session = ref.read(hadithSessionControllerProvider);
    final settings =
        ref.watch(hadithScreenSettingsProvider).value ??
        HadithPersistedSettings.initial();
    final controller = ref.read(hadithSessionControllerProvider.notifier);
    final preferences = ref.read(hadithScreenSettingsProvider.notifier);
    final direction = Directionality.of(context);
    final root = session.readerTrail.firstOrNull?.selection;
    if (root != null) _rootKey = root.key;
    if (session.reader == null && _previousSelection != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final node = _resultFocus[_rootKey];
        if (node?.context != null) {
          node!.requestFocus();
        } else {
          AppSearchFocusRegistry.instance.focus();
        }
      });
    }
    final opensHadith =
        session.reader != null &&
        session.reader!.selection.key != _previousSelection?.key;
    _previousSelection = session.reader?.selection;
    final landing =
        session.isSearchMode &&
        ((session.context as SearchCollection).home ||
            (!session.hasSearch && session.searchPage?.isEmpty == true));
    return FSheets(
      child: Builder(
        builder: (sheetContext) => LayoutBuilder(
          builder: (context, constraints) {
            final policy = HadithDeskLayout.resolve(
              constraints.maxWidth - 32,
              (context.theme.typography.body.md.fontSize ?? 16) / 16,
            );
            // The landing is one decision, what to look for. Filters open over it
            // and only take a column of their own beside results.
            final inlineFilters =
                !landing &&
                session.supportsFilters &&
                policy.areas == 3 &&
                settings.filtersVisible;
            final inlineReader =
                session.reader != null &&
                !settings.readerCollapsed &&
                policy.areas >= 2;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              if ((inlineFilters || !session.supportsFilters || opensHadith) &&
                  _filterSheet != null)
                unawaited(_hideFilters());
              if ((inlineReader || session.reader == null) &&
                  _readerSheet != null)
                unawaited(_hideReader());
              final sheetSize = Size(
                (constraints.maxWidth * .92).clamp(0, 520),
                constraints.maxHeight,
              );
              if (!inlineReader &&
                  _readerSheet != null &&
                  !_closingReader &&
                  (_readerSheetSize != sheetSize ||
                      _readerSheetDirection != direction)) {
                final old = _readerSheet!;
                _readerSheet = null;
                old.dispose();
              }
              if (session.reader != null &&
                  !inlineReader &&
                  _readerSheet == null &&
                  !_closingReader) {
                unawaited(_hideFilters());
                _readerSheetSize = sheetSize;
                _readerSheetDirection = direction;
                _readerSheet = showFPersistentSheet(
                  context: sheetContext,
                  side: direction == TextDirection.rtl
                      ? FLayout.ltr
                      : FLayout.rtl,
                  mainAxisMaxRatio: 1,
                  draggable: false,
                  constraints: BoxConstraints.tightFor(
                    width: sheetSize.width,
                    height: sheetSize.height,
                  ),
                  onClosing: () {
                    if (!_closingReader && mounted) _closeReader();
                  },
                  builder: (_, _) =>
                      SheetSurface(atEnd: true, child: _reader()),
                );
              }
            });
            void filters() {
              if (!session.supportsFilters) return;
              if (policy.areas == 3 && !landing) {
                preferences.setFiltersVisible(!settings.filtersVisible);
                return;
              }
              if (_filterSheet != null) {
                unawaited(_hideFilters());
                return;
              }
              _filterSheet = showFPersistentSheet(
                context: sheetContext,
                side: direction == TextDirection.rtl
                    ? FLayout.rtl
                    : FLayout.ltr,
                mainAxisMaxRatio: 1,
                draggable: false,
                constraints: BoxConstraints.tightFor(
                  width: (constraints.maxWidth * .9).clamp(0, 340),
                  height: constraints.maxHeight,
                ),
                onClosing: () {
                  if (!_closingFilters) unawaited(_hideFilters());
                },
                builder: (_, _) => SheetSurface(
                  key: const ValueKey('hadith-filter-sheet-surface'),
                  atEnd: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: CallbackShortcuts(
                      bindings: {
                        const SingleActivator(LogicalKeyboardKey.escape): () =>
                            unawaited(_hideFilters()),
                      },
                      child: HadithFilterPanel(
                        onClose: () => unawaited(_hideFilters()),
                      ),
                    ),
                  ),
                ),
              );
              // A mouse click on the button leaves the focus nowhere, and then
              // Escape would not reach the page.
              _deskFocus.requestFocus();
            }

            final results = HadithResultsColumn(focusNodes: _resultFocus);
            final main = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isLessThan(context, FBreakpoint.sm)) ...[
                  const _CompactDeskNavigation(),
                  const FDivider(),
                ],
                Expanded(
                  child: Padding(
                    key: _mainKey,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    child: landing
                        ? _Landing(onFilters: filters)
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (session.isSearchMode)
                                PageColumn(
                                  child: HadithSearchColumn(onFilters: filters),
                                ),
                              Expanded(
                                child: switch (session.context) {
                                  TopicsCollection() ||
                                  CategoryCollection() => PageKeys(
                                    bindings: {
                                      const SingleActivator(
                                        LogicalKeyboardKey.escape,
                                      ): session.reader != null
                                          ? controller.readerBack
                                          : controller.leaveTopic,
                                    },
                                    child: results,
                                  ),
                                  _ => results,
                                },
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            );
            Widget workspace = main;
            if (inlineReader)
              workspace = PersistedHorizontalSplitPane(
                key: const ValueKey('hadith-reader-split'),
                sidePanelRatio: settings.readerRatio,
                sideRegionIndex: direction == TextDirection.rtl ? 0 : 1,
                onSidePanelRatioChanged: preferences.setReaderRatio,
                resolve: ({required totalWidth, required sideWidth}) {
                  final extent = sideWidth
                      .clamp(
                        policy.readerMin,
                        totalWidth - policy.resultsMin - 1,
                      )
                      .toDouble();
                  return (
                    sideExtent: extent,
                    mainExtent: totalWidth - extent,
                    sideMin: policy.readerMin,
                    mainMin: policy.resultsMin,
                  );
                },
                mainPane: Directionality(textDirection: direction, child: main),
                sidePane: Directionality(
                  textDirection: direction,
                  child: _reader(),
                ),
              );
            if (inlineFilters)
              workspace = PersistedHorizontalSplitPane(
                key: const ValueKey('hadith-filter-split'),
                sidePanelRatio: settings.filtersWidth / constraints.maxWidth,
                sideRegionIndex: direction == TextDirection.rtl ? 1 : 0,
                onSidePanelRatioChanged: (ratio) =>
                    preferences.setFiltersWidth(ratio * constraints.maxWidth),
                resolve: ({required totalWidth, required sideWidth}) {
                  final minMain =
                      policy.resultsMin +
                      (inlineReader ? policy.readerMin + 1 : 0);
                  final extent = sideWidth
                      .clamp(
                        policy.filtersMin,
                        (totalWidth - minMain - 1).clamp(
                          policy.filtersMin,
                          policy.filtersMin.clamp(340.0, double.infinity),
                        ),
                      )
                      .toDouble();
                  return (
                    sideExtent: extent,
                    mainExtent: totalWidth - extent,
                    sideMin: policy.filtersMin,
                    mainMin: minMain,
                  );
                },
                sidePane: Directionality(
                  textDirection: direction,
                  child: Padding(
                    key: const ValueKey('hadith-filter-column'),
                    padding: const EdgeInsets.all(16),
                    child: HadithFilterPanel(
                      onClose: () => preferences.setFiltersVisible(false),
                    ),
                  ),
                ),
                mainPane: Directionality(
                  textDirection: direction,
                  child: workspace,
                ),
              );
            return AppShortcutScope(
              shortcuts: {
                if (session.supportsFilters) AppShortcut.hadithFilters,
                AppShortcut.hadithFocusSearch,
              },
              handlers: {
                if (session.supportsFilters) AppShortcut.hadithFilters: filters,
                AppShortcut.hadithFocusSearch: () =>
                    AppSearchFocusRegistry.instance.focus(),
              },
              child: Focus(
                focusNode: _deskFocus,
                onKeyEvent: (_, event) {
                  if (event is KeyDownEvent &&
                      event.logicalKey == LogicalKeyboardKey.escape) {
                    if (_filterSheet != null) {
                      unawaited(_hideFilters());
                      return KeyEventResult.handled;
                    }
                    if (session.reader != null) {
                      controller.readerBack();
                      return KeyEventResult.handled;
                    }
                  }
                  return KeyEventResult.ignored;
                },
                child: workspace,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CompactDeskNavigation extends ConsumerWidget {
  const _CompactDeskNavigation();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(
      hadithSessionControllerProvider.select(
        (s) => (s.context, s.origin != null),
      ),
    );
    final session = ref.read(hadithSessionControllerProvider);
    final controller = ref.read(hadithSessionControllerProvider.notifier);
    final l10n = context.l10n;
    final items = <(String, bool, VoidCallback, IconData)>[
      (
        l10n.hadithSearchAction,
        session.context is SearchCollection,
        controller.openSearchHome,
        FLucideIcons.search,
      ),
      (
        l10n.hadithTopics,
        session.context is TopicsCollection ||
            session.context is CategoryCollection,
        controller.openTopics,
        FLucideIcons.library,
      ),
      (
        l10n.hadithInauthentic,
        session.context is InauthenticCollection,
        () => controller.openInauthentic(),
        FLucideIcons.triangleAlert,
      ),
      (
        l10n.hadithReferences,
        session.context is ReferencesCollection,
        controller.openReferences,
        FLucideIcons.bookMarked,
      ),
      (
        l10n.bookmarks,
        session.context is SavedCollection,
        () => controller.openBookmarks(),
        FLucideIcons.bookmark,
      ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: LayoutBuilder(
        builder: (_, constraints) => Row(
          children: [
            Expanded(
              child: PopoverFocus(
                builder: (focus) => FPopoverMenu(
                  focusNode: focus,
                  groupId: focus,
                  menuBuilder: (_, popover, _) => [
                    FItemGroup(
                      children: [
                        for (final item in items)
                          FItem(
                            prefix: Icon(item.$4, size: 16),
                            title: Text(item.$1),
                            onPress: () {
                              popover.hide();
                              item.$3();
                            },
                          ),
                      ],
                    ),
                  ],
                  builder: (_, popover, _) {
                    final current = items.firstWhere((item) => item.$2);
                    return FButton(
                      variant: .ghost,
                      prefix: Icon(current.$4, size: 16),
                      suffix: const Icon(FLucideIcons.chevronDown, size: 14),
                      onPress: () => focus.toggle(popover),
                      child: Text(current.$1),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeskReader extends ConsumerWidget {
  const _DeskReader({required this.onClose});
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selection = ref.watch(
      hadithSessionControllerProvider.select((s) => s.reader?.selection),
    );
    final record = ref.watch(selectedHadithProvider);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            ref.read(hadithSessionControllerProvider.notifier).readerBack(),
      },
      child: DesktopSelectionFocusAnchor(
        child: ColoredBox(
          color: context.theme.colors.card,
          child: switch (selection) {
            ProseSelection(:final id, :final key) => HadithProseDetailsPane(
              key: ValueKey(key),
              id: id,
              onClose: onClose,
            ),
            InauthenticSelection(:final narration, :final key) =>
              HadithInauthenticPane(
                key: ValueKey(key),
                narration: narration,
                onClose: onClose,
              ),
            RecordSelection(:final key) when record != null =>
              HadithSelectedDetailsPane(
                key: ValueKey(key),
                hadith: record,
                onClose: onClose,
              ),
            _ => const SizedBox.shrink(),
          },
        ),
      ),
    );
  }
}

class _Landing extends HookConsumerWidget {
  const _Landing({required this.onFilters});
  final VoidCallback onFilters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;
    final controller = ref.read(hadithSessionControllerProvider.notifier);
    final cacheExtent = usePageCacheExtent();
    final saved = [
      for (final entry
          in ref.watch(hadithFavoritesStoreProvider).value?.values ??
              const <SavedHadithEntry>[])
        if (entry.hadith != null) entry,
    ]..sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return ScrollEdgeFade(
      child: ArrivingList(child: CustomScrollView(
        scrollCacheExtent: cacheExtent,
        slivers: [
          SliverToBoxAdapter(
            child: PageColumn(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(title: l10n.hadith),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    decoration: BoxDecoration(
                      color: theme.colors.card,
                      borderRadius: theme.radii.xl,
                      border: Border.all(color: theme.surfaces.hairline),
                      boxShadow: theme.surfaces.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        HadithSearchColumn(onFilters: onFilters),
                        const HadithRecentQueries(),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (saved.isNotEmpty) ...[
                    PageHeader.section(
                      title: l10n.bookmarks,
                      trailing: saved.length > 3
                          ? FlushEnd(
                              child: FButton(
                                variant: .ghost,
                                size: .sm,
                                mainAxisSize: MainAxisSize.min,
                                onPress: () =>
                                    unawaited(controller.openBookmarks()),
                                child: Text(l10n.showAll),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final entry in saved.take(3))
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: NonSelectable(
                          child: HadithResultCard(
                            key: ValueKey('home-saved:${entry.key}'),
                            hadith: entry.hadith!,
                            isFavorite: true,
                            onSelect: () {
                              ref
                                  .read(hadithScreenSettingsProvider.notifier)
                                  .setReaderCollapsed(false);
                              unawaited(controller.selectHadith(entry.hadith!));
                            },
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ),
            ),
          ),
          const HadithTopics(),
          const SliverPadding(padding: EdgeInsets.only(bottom: AppSpacing.md)),
        ],
      ),),
    );
  }
}
