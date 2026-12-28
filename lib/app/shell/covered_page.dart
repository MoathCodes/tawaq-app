import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/page_shell/page_cover.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';

/// Keeps the keyboard and the screen reader off the page that the listening view
/// hides.
class CoveredPage extends ConsumerWidget {
  /// Creates a [CoveredPage].
  const new({required this.child, super.key});

  /// The sidebar and the page.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(listeningViewProvider);
    return ExcludeFocus(
      excluding: hidden,
      child: ExcludeSemantics(
        excluding: hidden,
        child: PageCover(covered: hidden, child: child),
      ),
    );
  }
}
