import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/page_width.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/app_card.dart';
import 'package:tawaq/core/widgets/app_search_field.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/flush_end.dart';
import 'package:tawaq/core/widgets/loading_bones.dart';
import 'package:tawaq/core/widgets/page_arrival.dart';
import 'package:tawaq/core/widgets/page_header.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_session_state.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_detail_pane.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_desk_breadcrumbs.dart';
import 'package:tawaq/theme/theme.dart';

/// Dorar's topics, as a part of the search page. A sliver.
class HadithTopics extends HookWidget {
  /// Creates [HadithTopics].
  const HadithTopics({super.key});

  @override
  Widget build(BuildContext context) {
    final submitted = useState('');
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: PageColumn(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: PageHeader.section(
                title: context.l10n.hadithTopics,
                search: _TopicSearch(submitted: submitted),
              ),
            ),
          ),
        ),
        _TopicCatalogue(query: submitted.value),
      ],
    );
  }
}

/// Dorar's topics, or the ones inside the open topic, as a page.
class HadithTopicsPage extends HookConsumerWidget {
  /// Creates a [HadithTopicsPage].
  const HadithTopicsPage({required this.controller, super.key});

  /// Scroll position the session remembers.
  final ScrollController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = ref.watch(
      hadithSessionControllerProvider.select((s) => s.topicPath),
    );
    final submitted = useState('');
    final cacheExtent = usePageCacheExtent();
    useEffect(() {
      submitted.value = '';
      return null;
    }, [path]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageColumn(
          child: PageHeader(
            title: path.isEmpty
                ? context.l10n.hadithTopics
                : topicLabel(path.last.label),
            path: path.isEmpty ? null : const HadithDeskBreadcrumbs(),
            onBack: path.isEmpty
                ? null
                : ref.read(hadithSessionControllerProvider.notifier).leaveTopic,
            search: _TopicSearch(key: ObjectKey(path), submitted: submitted),
          ),
        ),
        Expanded(
          child: ScrollEdgeFade(
            child: ArrivingList(child: CustomScrollView(
              controller: controller,
              scrollCacheExtent: cacheExtent,
              slivers: [
                const SliverPadding(
                  padding: EdgeInsets.only(top: AppSpacing.md),
                ),
                _TopicCatalogue(query: submitted.value),
              ],
            ),),
          ),
        ),
      ],
    );
  }
}

class _TopicSearch extends HookWidget {
  const _TopicSearch({required this.submitted, super.key});
  final ValueNotifier<String> submitted;

  @override
  Widget build(BuildContext context) {
    final text = useTextEditingController();
    return AppSearchField(
      controller: text,
      hint: context.l10n.hadithTopicSearch,
      submitLabel: context.l10n.hadithSearchAction,
      onChange: (value) {
        // An emptied box brings the topics back.
        if (value.isEmpty) submitted.value = '';
      },
      onSubmit: (value) {
        if (value.trim().length <= Validators.maxSearchTextLength)
          submitted.value = value.trim();
      },
    );
  }
}

/// The topics as a sliver, so a window builds only the rows it shows.
class _TopicCatalogue extends ConsumerWidget {
  const _TopicCatalogue({required this.query});
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = ref.watch(
      hadithSessionControllerProvider.select((s) => s.topicPath),
    );
    final controller = ref.read(hadithSessionControllerProvider.notifier);
    if (query.isNotEmpty || path.isNotEmpty) {
      final provider = query.isNotEmpty
          ? hadithTopicSearchProvider(query)
          : hadithTopicChildrenProvider(path.last.selector);
      return _topics<ThematicCategory>(
        value: ref.watch(provider),
        minWidth: 280,
        loading: 8,
        onRetry: () {
          controller.retryInitialization();
          ref.invalidate(provider);
        },
        tile: (item) => _TopicTile(
          name: item.name,
          onPress: () => controller.openCategory(item),
          onOpenInside: () => controller.navigateTopics([
            ...path,
            HadithTopicStep(CategorySelector(item.id), item.name),
          ]),
        ),
      );
    }
    return _topics<ThematicRoot>(
      value: ref.watch(hadithTopicRootsProvider),
      minWidth: 160,
      // Enough empty tiles to fill a window.
      loading: 32,
      arrange: _familiarFirst,
      onRetry: () {
        controller.retryInitialization();
        ref.invalidate(hadithTopicRootsProvider);
      },
      tile: (root) => _TopicTile(
        name: root.name,
        onPress: () => controller.navigateTopics([
          HadithTopicStep(root.selector, root.name),
        ]),
      ),
    );
  }

  static Widget _topics<T>({
    required AsyncValue<ApiResponse<List<T>>> value,
    required double minWidth,
    required int loading,
    required VoidCallback onRetry,
    required Widget Function(T topic) tile,
    List<T> Function(List<T> topics)? arrange,
  }) {
    if (value case AsyncData(value: ApiResponse(:final data))
        when data.isNotEmpty) {
      final topics = arrange?.call(data) ?? data;
      return _TopicGrid(
        count: topics.length,
        minWidth: minWidth,
        tile: (index) => tile(topics[index]),
      );
    }
    return SliverToBoxAdapter(
      child: PageColumn(
        child: HadithAsyncDetailsSection<ApiResponse<List<T>>>(
          page: true,
          loading: _LoadingTopics(count: loading, minWidth: minWidth),
          value: value,
          onRetry: onRetry,
          dataBuilder: (_) => const HadithSectionPlaceholder(),
        ),
      ),
    );
  }

  /// Puts familiar entry points first when Dorar has them. Labels and
  /// selectors stay exactly as supplied, and no topic is made up.
  static List<ThematicRoot> _familiarFirst(List<ThematicRoot> all) {
    const preferred = [
      'صلاة',
      'إيمان',
      'علم',
      'ذكر',
      'صيام',
      'زكاة',
      'أخلاق',
      'دعاء',
    ];
    final roots = <ThematicRoot>[];
    for (final word in preferred) {
      final matches =
          all.where((r) => r.name.contains(word) && !roots.contains(r)).toList()
            ..sort((a, b) => a.name.length.compareTo(b.name.length));
      if (matches.isNotEmpty) roots.add(matches.first);
    }
    return [
      ...roots,
      for (final root in all)
        if (!roots.contains(root)) root,
    ];
  }
}

int _columns(double width, double minWidth) =>
    ((width + AppSpacing.md) / (minWidth + AppSpacing.md)).floor().clamp(1, 4);

/// Tiles of one width in up to four columns.
class _TopicGrid extends StatelessWidget {
  const _TopicGrid({
    required this.count,
    required this.minWidth,
    required this.tile,
  });
  final int count;
  final double minWidth;
  final Widget Function(int index) tile;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.crossAxisExtent;
      final columns = _columns(width - pageGutter(width) * 2, minWidth);
      return SliverList.builder(
        itemCount: (count / columns).ceil(),
        itemBuilder: (context, row) => PageColumn(
          child: _TopicRow(
            first: row * columns,
            columns: columns,
            count: count,
            tile: tile,
          ),
        ),
      );
    },
  );
}

/// One row, as high as its tallest tile.
class _TopicRow extends StatelessWidget {
  const _TopicRow({
    required this.first,
    required this.columns,
    required this.count,
    required this.tile,
  });
  final int first;
  final int columns;
  final int count;
  final Widget Function(int index) tile;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          for (var i = first; i < first + columns; i++)
            Expanded(child: i < count ? tile(i) : const SizedBox.shrink()),
        ],
      ),
    ),
  );
}

/// Tiles without their names yet.
class _LoadingTopics extends StatelessWidget {
  const _LoadingTopics({required this.count, required this.minWidth});
  final int count;
  final double minWidth;

  @override
  Widget build(BuildContext context) => LoadingBones(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final columns = _columns(constraints.maxWidth, minWidth);
        return Column(
          children: [
            for (var i = 0; i < count; i += columns)
              _TopicRow(
                first: i,
                columns: columns,
                count: count,
                tile: (_) => const AppCard(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: SizedBox(
                    height: 62,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: LoadingBone(width: 96),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

/// A topic to open. Names come from Dorar and are shown as supplied.
class _TopicTile extends StatelessWidget {
  const _TopicTile({
    required this.name,
    required this.onPress,
    this.onOpenInside,
  });
  final String name;
  final VoidCallback onPress;

  /// Lists the topics inside this one, where the tile opens its hadiths.
  final VoidCallback? onOpenInside;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final muted = theme.colors.mutedForeground;
    return AppCard(
      onPress: onPress,
      semanticsLabel: name,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 62),
        child: Row(
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: ExcludeSemantics(
                  child: Text(
                    topicLabel(name),
                    style: theme.typography.body.md.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            if (onOpenInside case final onOpenInside?)
              FlushEnd(
                child: AppTooltip(
                  tipBuilder: (_, _) => Text(context.l10n.hadithSubtopics),
                  child: FButton.icon(
                    variant: .ghost,
                    semanticsLabel: '${context.l10n.hadithSubtopics}: $name',
                    onPress: onOpenInside,
                    child: Icon(FLucideIcons.listTree, size: 18, color: muted),
                  ),
                ),
              )
            else
              Icon(FLucideIcons.chevronRight, size: 16, color: muted),
          ],
        ),
      ),
    );
  }
}
