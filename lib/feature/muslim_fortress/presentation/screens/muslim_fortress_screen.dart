import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/shortcuts/shortcuts.dart';
import 'package:tawaq/core/widgets/animation_entry.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/page_arrival.dart';
import 'package:tawaq/core/widgets/page_keys.dart';
import 'package:tawaq/core/widgets/page_shell/use_whole_page.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/fortress_screen_settings_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/browse/fortress_category_detail.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/home/fortress_home.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_focus_reading.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/study/fortress_dua_insights.dart';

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

    // The home has every chapter in it and takes long to build, so it stays
    // while a chapter or the reading is open. Its header does not wait for the
    // chapters.
    final homeSeen = useRef(false);
    // The bookmarks come with the chapters, not after them.
    final settled = ref.watch(
      fortressScreenSettingsProvider.select((v) => v.hasValue || v.hasError),
    );
    final loaded = settled ? repository.value : null;

    final Widget? view;
    if (reading && chapterId != null) {
      view = FortressFocusReadingView(
        key: const ValueKey('reading'),
        chapterId: chapterId,
        startIndex: startIndex,
        onClosed: onReadingClosed,
      );
    } else if (repository.hasError) {
      view = Center(
        key: const ValueKey('error'),
        child: ErrorStatePanel(
          message: context.l10n.fortressLoadError,
          retryLabel: context.l10n.fortressRetry,
          onRetry: () => reloadFortress(ref),
        ),
      );
    } else if (loaded != null && chapterId != null) {
      view = PageKeys(
        key: ValueKey(chapterId),
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape):
              controller.closeChapter,
        },
        child: ArrivingView(
          child: FortressCategoryDetailView(chapterId: chapterId),
        ),
      );
    } else {
      view = null;
      homeSeen.value = homeSeen.value || chapterId == null;
    }

    return FortressStudyHost(
      chapterId: chapterId,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (homeSeen.value)
            AnimationEntry(
              key: const ValueKey('home'),
              shown: view == null,
              child: FortressHome(repository: loaded, searchFocus: searchFocus),
            ),
          if (view != null) AnimationEntry(key: view.key, child: view),
        ],
      ),
    );
  }
}
