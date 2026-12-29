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
import 'package:tawaq/core/widgets/page_header.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_session_state.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_detail_pane.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_desk_breadcrumbs.dart';
import 'package:tawaq/theme/theme.dart';

/// Dorar's topics, as a part of the search page.
class HadithTopics extends HookWidget {
  /// Creates [HadithTopics].
  const HadithTopics({this.limit = 40, super.key});

  /// Most topics shown before a search.
  final int limit;

  @override
  Widget build(BuildContext context) {
    final submitted = useState('');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        PageHeader.section(
          title: context.l10n.hadithTopics,
          search: _TopicSearch(submitted: submitted),
        ),
        _TopicCatalogue(query: submitted.value, limit: limit),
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
                : path.last.label.trim(),
            path: path.isEmpty ? null : const HadithDeskBreadcrumbs(),
            onBack: path.isEmpty
                ? null
                : ref.read(hadithSessionControllerProvider.notifier).leaveTopic,
            search: _TopicSearch(key: ObjectKey(path), submitted: submitted),
          ),
        ),
        Expanded(
          child: ScrollEdgeFade(
            child: SingleChildScrollView(
              controller: controller,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: PageColumn(
                child: _TopicCatalogue(query: submitted.value, limit: 40),
              ),
            ),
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

class _TopicCatalogue extends ConsumerWidget {
  const _TopicCatalogue({required this.query, required this.limit});
  final String query;
  final int limit;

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
      return HadithAsyncDetailsSection<ApiResponse<List<ThematicCategory>>>(
        page: true,
        loading: const _LoadingTopics(count: 8, minWidth: 280),
        value: ref.watch(provider),
        onRetry: () {
          controller.retryInitialization();
          ref.invalidate(provider);
        },
        dataBuilder: (response) => response.data.isEmpty
            ? const HadithSectionPlaceholder()
            : _TopicGrid(
                minWidth: 280,
                children: [
                  for (final item in response.data)
                    _TopicTile(
                      name: item.name,
                      onPress: () => controller.openCategory(item),
                      onOpenInside: () => controller.navigateTopics([
                        ...path,
                        HadithTopicStep(CategorySelector(item.id), item.name),
                      ]),
                    ),
                ],
              ),
      );
    }
    return HadithAsyncDetailsSection<ApiResponse<List<ThematicRoot>>>(
      page: true,
      loading: _LoadingTopics(count: limit, minWidth: 160),
      value: ref.watch(hadithTopicRootsProvider),
      onRetry: () {
        controller.retryInitialization();
        ref.invalidate(hadithTopicRootsProvider);
      },
      dataBuilder: (response) {
        final roots = _familiarFirst(response.data, limit);
        return roots.isEmpty
            ? const HadithSectionPlaceholder()
            : _TopicGrid(
                minWidth: 160,
                children: [
                  for (final root in roots)
                    _TopicTile(
                      name: root.name,
                      onPress: () => controller.navigateTopics([
                        HadithTopicStep(root.selector, root.name),
                      ]),
                    ),
                ],
              );
      },
    );
  }

  /// Puts familiar entry points first when Dorar has them. Labels and
  /// selectors stay exactly as supplied, and no topic is made up.
  static List<ThematicRoot> _familiarFirst(List<ThematicRoot> all, int limit) {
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
    for (final root in all) {
      if (roots.length >= limit) break;
      if (!roots.contains(root)) roots.add(root);
    }
    return roots.take(limit).toList();
  }
}

/// Tiles of one width in up to four columns, as high as the tallest in a row.
class _TopicGrid extends StatelessWidget {
  const _TopicGrid({required this.children, required this.minWidth});
  final List<Widget> children;
  final double minWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = AppSpacing.md;
      final columns = ((constraints.maxWidth + gap) / (minWidth + gap))
          .floor()
          .clamp(1, 4);
      return Column(
        spacing: gap,
        children: [
          for (var i = 0; i < children.length; i += columns)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: [
                  for (var j = i; j < i + columns; j++)
                    Expanded(
                      child: j < children.length
                          ? children[j]
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

/// Tiles without their names yet.
class _LoadingTopics extends StatelessWidget {
  const _LoadingTopics({required this.count, required this.minWidth});
  final int count;
  final double minWidth;

  @override
  Widget build(BuildContext context) => LoadingBones(
    child: _TopicGrid(
      minWidth: minWidth,
      children: [
        for (var i = 0; i < count; i++)
          const AppCard(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: SizedBox(
              height: 62,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: LoadingBone(width: 96),
              ),
            ),
          ),
      ],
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
                    // Some names come with a space in front.
                    name.trim(),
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
