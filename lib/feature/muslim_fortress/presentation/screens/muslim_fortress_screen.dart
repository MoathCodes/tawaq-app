import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/shortcuts/shortcuts.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/page_keys.dart';
import 'package:tawaq/core/widgets/page_shell/use_whole_page.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/browse/fortress_category_detail.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/home/fortress_home.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_focus_reading.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/study/fortress_dua_insights.dart';
import 'package:tawaq/theme/theme.dart';

/// Muslim Fortress: every chapter, one chapter, and reading it.
class MuslimFortressScreen extends HookConsumerWidget {
  /// Creates a Muslim Fortress screen.
  const new({this.onReadingClosed, super.key});

  /// Called when reading closes, or null to go back to where it was started.
  final VoidCallback? onReadingClosed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchFocus = useFocusNode();
    final controller = ref.read(fortressScreenControllerProvider.notifier);
    final (chapterId, reading, startIndex) = ref.watch(
      fortressScreenControllerProvider.select(
        (s) => (s.selectedChapterId, s.isFocusMode, s.focusStartIndex),
      ),
    );
    final repository = ref.watch(fortressRepositoryProvider);
    useWholePage(ref, active: reading);

    useRegisterAppSearchFocus(
      useCallback(() {
        controller.closeChapter();
        // The field takes the focus once it is on the page, and the view it
        // replaces has let go of it.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) searchFocus.requestFocus();
        });
      }, [searchFocus]),
      enabled: !reading,
    );

    // The first view is part of the page, which has its own way in.
    final arrived = useRef(false);
    final still = !arrived.value || reduceMotion(context);
    arrived.value = arrived.value || repository.hasValue;

    final Widget view;
    if (reading && chapterId != null) {
      view = FortressFocusReadingView(
        key: const ValueKey('reading'),
        chapterId: chapterId,
        startIndex: startIndex,
        onClosed: onReadingClosed,
      );
    } else if (repository.hasError) {
      view = Center(
        child: ErrorStatePanel(
          message: context.l10n.fortressLoadError,
          retryLabel: context.l10n.fortressRetry,
          onRetry: () => reloadFortress(ref),
        ),
      );
    } else if (repository.value case final loaded?) {
      view = chapterId == null
          ? FortressHome(
              key: const ValueKey('home'),
              repository: loaded,
              searchFocus: searchFocus,
            )
          : PageKeys(
              key: ValueKey(chapterId),
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape):
                    controller.closeChapter,
              },
              child: FortressCategoryDetailView(chapterId: chapterId),
            );
    } else {
      // Opens in a moment, so nothing flashes by before it.
      view = const SizedBox.expand(key: ValueKey('loading'));
    }

    final durations = context.theme.durations;
    final fade = reading ? durations.slow : durations.normal;
    return FortressStudyHost(
      chapterId: chapterId,
      child: AnimatedSwitcher(
        duration: still ? Duration.zero : fade,
        // The way out is fixed when a view arrives, also for the first one.
        reverseDuration: reduceMotion(context) ? Duration.zero : fade,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: _fade,
        child: view,
      ),
    );
  }
}

/// Fades a view in and out. One on its way out takes no more presses or keys.
Widget _fade(Widget child, Animation<double> animation) => FadeTransition(
  opacity: animation,
  child: AnimatedBuilder(
    animation: animation,
    builder: (_, child) {
      final leaving = animation.status == AnimationStatus.reverse;
      return IgnorePointer(
        ignoring: leaving,
        child: ExcludeFocus(excluding: leaving, child: child!),
      );
    },
    child: child,
  ),
);
