import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/text_menu.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_session_state.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_detail_pane.dart';
import 'package:tawaq/theme/theme.dart';

/// Source-backed topic entry points. The complete catalogue is searchable.
class HadithTopics extends HookConsumerWidget {
  const HadithTopics({this.limit = 40, super.key});

  /// Most topics shown before a search or a choice.
  final int limit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = ref.watch(
      hadithSessionControllerProvider.select((s) => s.topicPath),
    );
    final query = useTextEditingController();
    final submitted = useState('');
    useEffect(() {
      query.clear();
      submitted.value = '';
      return null;
    }, [path]);
    final controller = ref.read(hadithSessionControllerProvider.notifier);
    Widget category(ThematicCategory item) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: FButton(
              variant: .ghost,
              onPress: () => controller.openCategory(item),
              child: Flexible(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(item.name),
                ),
              ),
            ),
          ),
          FButton.icon(
            variant: .ghost,
            semanticsTooltip: context.l10n.hadithTopics,
            onPress: () => controller.navigateTopics([
              ...path,
              HadithTopicStep(CategorySelector(item.id), item.name),
            ]),
            child: const Icon(FLucideIcons.chevronDown, size: 16),
          ),
        ],
      ),
    );
    Widget categories(List<ThematicCategory> items) => LayoutBuilder(
      builder: (_, constraints) {
        final columns = constraints.maxWidth >= 600 ? 2 : 1;
        final width = (constraints.maxWidth - (columns - 1) * 16) / columns;
        return Wrap(
          spacing: 16,
          children: [
            for (final item in items)
              SizedBox(width: width, child: category(item)),
          ],
        );
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final title = Text(
              context.l10n.hadithTopics,
              style: context.theme.typography.body.lg.copyWith(
                fontWeight: FontWeight.w600,
              ),
            );
            final search = FTextField(
              contextMenuBuilder: TextMenu.field,
              control: .managed(controller: query),
              hint: context.l10n.hadithTopicSearch,
              onSubmit: (value) {
                if (value.trim().length <= Validators.maxSearchTextLength)
                  submitted.value = value.trim();
              },
              suffixBuilder: (_, _, _) => FButton.icon(
                variant: .ghost,
                semanticsTooltip: context.l10n.hadithSearchAction,
                onPress: () {
                  if (query.text.trim().length <=
                      Validators.maxSearchTextLength)
                    submitted.value = query.text.trim();
                },
                child: const Icon(FLucideIcons.search, size: 16),
              ),
            );
            return constraints.maxWidth >= 560
                ? Row(
                    children: [
                      Expanded(child: title),
                      SizedBox(width: 260, child: search),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.md,
                    children: [title, search],
                  );
          },
        ),
        if (submitted.value.isNotEmpty)
          HadithAsyncDetailsSection<ApiResponse<List<ThematicCategory>>>(
            value: ref.watch(hadithTopicSearchProvider(submitted.value)),
            onRetry: () {
              controller.retryInitialization();
              ref.invalidate(hadithTopicSearchProvider(submitted.value));
            },
            dataBuilder: (response) => response.data.isEmpty
                ? const HadithSectionPlaceholder()
                : categories(response.data),
          )
        else if (path.isNotEmpty)
          HadithAsyncDetailsSection<ApiResponse<List<ThematicCategory>>>(
            value: ref.watch(hadithTopicChildrenProvider(path.last.selector)),
            onRetry: () {
              controller.retryInitialization();
              ref.invalidate(hadithTopicChildrenProvider(path.last.selector));
            },
            dataBuilder: (response) => response.data.isEmpty
                ? const HadithSectionPlaceholder()
                : categories(response.data),
          )
        else
          HadithAsyncDetailsSection<ApiResponse<List<ThematicRoot>>>(
            value: ref.watch(hadithTopicRootsProvider),
            onRetry: () {
              controller.retryInitialization();
              ref.invalidate(hadithTopicRootsProvider);
            },
            dataBuilder: (response) {
              // Prefer familiar entry points when present; keep labels and selectors
              // exactly as supplied by Dorar. Never manufacture a category.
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
                    response.data
                        .where(
                          (r) => r.name.contains(word) && !roots.contains(r),
                        )
                        .toList()
                      ..sort((a, b) => a.name.length.compareTo(b.name.length));
                if (matches.isNotEmpty) roots.add(matches.first);
              }
              for (final root in response.data) {
                if (roots.length >= limit) break;
                if (!roots.contains(root)) roots.add(root);
              }
              return roots.isEmpty
                  ? const HadithSectionPlaceholder()
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 640
                            ? 4
                            : constraints.maxWidth >= 320
                            ? 2
                            : 1;
                        final width =
                            (constraints.maxWidth - (columns - 1) * 10) /
                            columns;
                        return Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (final root in roots.take(limit))
                              SizedBox(
                                width: width,
                                child: _TopicTile(
                                  name: root.name,
                                  onPress: () => controller.navigateTopics([
                                    HadithTopicStep(root.selector, root.name),
                                  ]),
                                ),
                              ),
                          ],
                        );
                      },
                    );
            },
          ),
      ],
    );
  }
}

/// A topic to browse. Names come from Dorar and are shown as supplied.
class _TopicTile extends StatelessWidget {
  const _TopicTile({required this.name, required this.onPress});
  final String name;
  final VoidCallback onPress;
  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    return FTappable(
      onPress: onPress,
      builder: (context, states, _) {
        final hovered = states.contains(FTappableVariant.hovered);
        return FFocusedOutline(
          focused: states.contains(FTappableVariant.primaryFocused),
          child: AnimatedContainer(
            duration: reduceMotion(context)
                ? Duration.zero
                : theme.durations.fast,
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: theme.radii.lg,
              border: Border.all(
                color: hovered ? colors.primary : theme.surfaces.hairline,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: theme.typography.body.lg.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
                Icon(
                  FLucideIcons.chevronRight,
                  size: 16,
                  color: hovered ? colors.primary : colors.mutedForeground,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
