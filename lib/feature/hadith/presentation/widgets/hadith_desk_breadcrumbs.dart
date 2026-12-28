import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';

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
        style: const .delta(
          padding: .value(EdgeInsetsDirectional.only(end: 6)),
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
              child: Text(step.label.trim()),
            ),
        ],
      ),
    );
  }
}
