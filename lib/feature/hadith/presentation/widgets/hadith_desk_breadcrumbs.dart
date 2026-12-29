import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/theme/theme.dart';

/// A topic's name on one line. Dorar sends some with a space in front, or with
/// empty lines inside. The words stay as they are.
String topicLabel(String name) => name.trim().replaceAll(RegExp(r'\s+'), ' ');

/// The topics above the open one, each a way back to it.
class HadithDeskBreadcrumbs extends ConsumerWidget {
  const HadithDeskBreadcrumbs({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(
      hadithSessionControllerProvider.select((s) => (s.context, s.topicPath)),
    );
    final path = ref.read(hadithSessionControllerProvider).topicAncestors;
    if (path == null) return const SizedBox.shrink();
    final controller = ref.read(hadithSessionControllerProvider.notifier);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: FBreadcrumb(
        style: const .delta(padding: .value(EdgeInsets.zero)),
        // The same arrow and gaps as the one before the page's title.
        divider: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Icon(
            FLucideIcons.chevronRight,
            size: 14,
            color: context.theme.colors.mutedForeground,
          ),
        ),
        children: [
          FBreadcrumbItem(
            onPress: () => controller.navigateTopics(const []),
            child: Text(context.l10n.hadithTopics),
          ),
          for (final (index, step) in path.indexed)
            FBreadcrumbItem(
              onPress: () =>
                  controller.navigateTopics(path.take(index + 1).toList()),
              child: Text(topicLabel(step.label)),
            ),
        ],
      ),
    );
  }
}
