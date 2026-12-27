import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/hooks/hooks.dart';
import 'package:tawaq/core/layout/split_pane_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/shortcuts/shortcuts.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/feature/quran/presentation/hooks/quran_ayah_selection.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_mushaf_style.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_page_turn_controls.dart';
import 'package:tawaq/theme/theme.dart';

/// Stable mushaf subtree shared across reading layouts.
///
/// Assign a stable [key] so Flutter reparents this widget when layout chrome
/// changes instead of tearing down shortcuts, semantics, and ayah actions.
class QuranMushafPane extends HookConsumerWidget {
  /// Creates a [QuranMushafPane] instance.
  const new({this.onPageChanged, super.key});

  /// Reports the settled page/spread anchor to the route owner.
  final ValueChanged<int>? onPageChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(quranMushafControllerProvider);
    final layout = ref.watch(
      quranScreenSettingsProvider.select(
        (v) => v.value?.layout ?? QuranReadingLayout.studyMode,
      ),
    );
    final wantsDoubleSpread = layout == QuranReadingLayout.doublePage;
    // Bridge package session zoom (pinch / Ctrl+scroll / Ctrl+±) into the
    // persisted mushafZoom. Null means "cleared to style boost" — ignore so
    // didUpdateWidget resets after persist do not loop.
    final pendingZoom = useRef<double?>(null);
    final debouncedZoomCommit = useDebouncedCallback(() {
      final zoom = pendingZoom.value;
      if (zoom == null) return;
      pendingZoom.value = null;
      ref.read(quranScreenSettingsProvider.notifier).setMushafZoom(zoom);
    });
    useEffect(() {
      void onSessionZoomChanged() {
        final boost = controller.sessionReadingBoost.value;
        if (boost == null) return;
        pendingZoom.value = boost;
        debouncedZoomCommit();
      }

      controller.sessionReadingBoost.addListener(onSessionZoomChanged);
      return () {
        controller.sessionReadingBoost.removeListener(onSessionZoomChanged);
        debouncedZoomCommit.cancel();
      };
    }, [controller]);

    void onAyahTapped(Ayah info) {
      toggleQuranAyahSelection(ref, info);
    }

    final style = ref.watch(mushafStyleProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final canFitDoubleSpread =
            constraints.maxWidth >= 2 * kMushafPaneMinExtent;
        final pagesPerViewport = wantsDoubleSpread && canFitDoubleSpread
            ? 2
            : 1;

        final reader = MushafReader(
          key: ValueKey(pagesPerViewport),
          controller: controller,
          pagesPerViewport: pagesPerViewport,
          loadingWidget: const FCircularProgress.loader(),
          pageLoadingWidget: const FCircularProgress.loader(),
          style: style,
          onAyahTap: onAyahTapped,
          onPageSettled: onPageChanged,
          errorBuilder: (_, _, retry) => mushafLoadError(context, retry),
        );

        final mushaf = AppShortcutScope(
          shortcuts: {
            AppShortcut.quranZoomIn,
            AppShortcut.quranZoomOut,
            AppShortcut.quranZoomReset,
          },
          handlers: {
            // Package CallbackShortcuts usually win when the reader is focused;
            // these handlers keep the cheatsheet live and cover edge cases.
            AppShortcut.quranZoomIn: () =>
                controller.nudgeReadingBoost(
                  MushafScale.readingBoostStep,
                  scale: style.scale,
                ),
            AppShortcut.quranZoomOut: () =>
                controller.nudgeReadingBoost(
                  -MushafScale.readingBoostStep,
                  scale: style.scale,
                ),
            AppShortcut.quranZoomReset: () {
              debouncedZoomCommit.cancel();
              pendingZoom.value = null;
              ref
                  .read(quranScreenSettingsProvider.notifier)
                  .setMushafZoom(kMushafZoomFitPage);
              controller.resetSessionReadingBoost();
            },
          },
          child: QuranPageTurnControls(
            controller: controller,
            child: NonSelectable(child: reader),
          ),
        );

        if (wantsDoubleSpread && !canFitDoubleSpread) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  0,
                ),
                child: FAlert(
                  icon: const Icon(FLucideIcons.info, size: 16),
                  title: Text(
                    context.l10n.quranDoublePageWidthFallback,
                    style: context.theme.typography.body.sm,
                  ),
                ),
              ),
              Expanded(child: mushaf),
            ],
          );
        }

        return mushaf;
      },
    );
  }
}

/// Tawaq's look for Quran pages that could not be loaded.
Widget mushafLoadError(BuildContext context, VoidCallback retry) => Center(
  child: SingleChildScrollView(
    child: ErrorStatePanel(
      message: context.l10n.sharePageLoadFailed,
      retryLabel: context.l10n.retryAction,
      onRetry: retry,
    ),
  ),
);
