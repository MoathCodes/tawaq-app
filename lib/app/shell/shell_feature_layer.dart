import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_local_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/recitation_drawer.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/recitation_transport.dart';

/// Injected title-bar center content (Quran recitation transport).
class ShellTitleBarCenter extends ConsumerWidget {
  /// Creates the shell title-bar center slot.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const RecitationTransport();
  }
}

/// Wraps shell route content with feature toast listeners.
class ShellContentWrapper extends ConsumerWidget {
  /// Creates a shell content wrapper.
  const new({required this.child, super.key});

  /// Route content to wrap.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Read before the Hadith page opens, where a row that comes late would
    // push the topics down.
    ref.listen(hadithRecentSearchesStoreProvider, (_, _) {});
    return RecitationErrorToastListener(child: child);
  }
}

/// Overlays stacked above shell content: the listening view and the player.
class ShellContentOverlay extends HookConsumerWidget {
  /// Creates the shell content overlay.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The reader keeps its page in the query, and turns it while it follows.
    final location = GoRouterState.of(context).uri.path;
    // The listening view hides the page, so opening another page ends it.
    useEffect(() {
      final view = ref.read(listeningViewProvider.notifier);
      WidgetsBinding.instance.addPostFrameCallback((_) => view.close());
      return null;
    }, [location]);
    return Stack(
      fit: StackFit.expand,
      children: [
        const ListeningViewOverlay(),
        RecitationDrawerOverlay(
          onGoToQuran: () => const QuranRoute().go(context),
        ),
      ],
    );
  }
}
