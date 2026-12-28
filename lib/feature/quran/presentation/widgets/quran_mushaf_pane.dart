import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/hooks/hooks.dart';
import 'package:tawaq/core/layout/split_pane_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/shortcuts/shortcuts.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/feature/quran/presentation/hooks/quran_ayah_selection.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_mushaf_style.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/ayah_selection_actions.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_page_turn_controls.dart';
import 'package:tawaq/feature/quran/presentation/widgets/reader/beside_ayah.dart';
import 'package:tawaq/feature/quran/presentation/widgets/reader/mushaf_book.dart';
import 'package:tawaq/feature/quran/presentation/widgets/reader/quran_page_slider.dart';
import 'package:tawaq/theme/theme.dart';

/// Room on both sides of the book for the page arrows.
const _kArrowRoom = 56.0;

/// The strip under the book: the page slider, or the ayah actions while the
/// study panel is open.
const _kFootHeight = 56.0;

/// Stable mushaf subtree shared across reading layouts.
///
/// Assign a stable [key] so Flutter reparents this widget when layout chrome
/// changes instead of tearing down shortcuts, semantics, and ayah actions.
class QuranMushafPane extends HookConsumerWidget {
  /// Creates a [QuranMushafPane] instance.
  const new({
    this.onPageChanged,
    this.onStudy,
    this.studyOpen = false,
    this.onBackToRecitation,
    super.key,
  });

  /// Reports the settled page/spread anchor to the route owner.
  final ValueChanged<int>? onPageChanged;

  /// Opens the tafsir and translation of the selected ayah.
  final VoidCallback? onStudy;

  /// Whether they are open, so the actions stay clear of the text.
  final bool studyOpen;

  /// Opens the page being recited, or null while it is open.
  final VoidCallback? onBackToRecitation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(quranMushafControllerProvider);
    final spread = ref.watch(
      quranScreenSettingsProvider.select(
        (v) => v.value?.spread ?? QuranPageSpread.two,
      ),
    );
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

    // The reciter moves the highlight as well. Only an ayah the person chose
    // is something to act on.
    final chosen = useState<int?>(null);
    void onAyahTapped(Ayah info) {
      chosen.value = info.ayahId;
      toggleQuranAyahSelection(ref, info);
    }

    final openPage = useListenableSelector(
      controller.page,
      () => controller.currentPage,
    );
    final readerKey = useMemoized(GlobalKey.new);
    final scrolled = useValueNotifier(0);
    final style = ref.watch(mushafStyleProvider);
    useListenable(controller.sessionReadingBoost);

    final selected = ref.watch(quranSelectedAyahProvider).value;
    final recited = ref.watch(
      recitationControllerProvider.select((s) => (s.surah, s.currentAyah)),
    );
    final actionable =
        selected != null &&
        (chosen.value == selected.ayahId ||
            recited != (selected.surahNumber, selected.numberInSurah));
    // Beside the open study panel a person reads on, so they stay below.
    final besideText = actionable && !studyOpen;

    // Someone away from the reciter still has the last ayah they followed. It
    // is on another page, and they did not choose it.
    final footActions =
        actionable &&
        studyOpen &&
        (onBackToRecitation == null || chosen.value == selected.ayahId);

    Widget actions(Ayah ayah) =>
        AyahActionsCard(ayah: ayah, onStudy: studyOpen ? null : onStudy);

    return AppShortcutScope(
      shortcuts: {
        AppShortcut.quranZoomIn,
        AppShortcut.quranZoomOut,
        AppShortcut.quranZoomReset,
      },
      handlers: {
        // Package CallbackShortcuts usually win when the reader is focused;
        // these handlers keep the cheatsheet live and cover edge cases.
        AppShortcut.quranZoomIn: () => controller.nudgeReadingBoost(
          MushafScale.readingBoostStep,
          scale: style.scale,
        ),
        AppShortcut.quranZoomOut: () => controller.nudgeReadingBoost(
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
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, space) => Stack(
                fit: StackFit.expand,
                children: [
                  LayoutBuilder(
                    key: readerKey,
                    builder: (context, constraints) {
                      final pages =
                          spread == QuranPageSpread.two &&
                              constraints.maxWidth >= 2 * kMushafPaneMinExtent
                          ? 2
                          : 1;
                      final book = mushafBookSize(
                        constraints,
                        pages: pages,
                        zoom: controller.effectiveReadingBoost(
                          scale: style.scale,
                        ),
                      );
                      return Center(
                        child: SizedBox(
                          width: math.min(
                            constraints.maxWidth,
                            book.width + 2 * _kArrowRoom,
                          ),
                          child: QuranPageTurnControls(
                            controller: controller,
                            child: Center(
                              child: AnimatedContainer(
                                duration: reduceMotion(context)
                                    ? Duration.zero
                                    : context.theme.durations.normal,
                                curve: Curves.easeOutCubic,
                                width: book.width,
                                height: book.height,
                                child: MushafBook(
                                  pages: pages,
                                  controller: controller,
                                  child:
                                      NotificationListener<
                                        ScrollUpdateNotification
                                      >(
                                        onNotification: (_) {
                                          scrolled.value++;
                                          return false;
                                        },
                                        child: NonSelectable(
                                          child: MushafReader(
                                            key: ValueKey(pages),
                                            controller: controller,
                                            pagesPerViewport: pages,
                                            loadingWidget:
                                                const FCircularProgress.loader(),
                                            pageLoadingWidget:
                                                const FCircularProgress.loader(),
                                            style: style,
                                            // A leaf turns over. It does not slide
                                            // across the fold.
                                            physics:
                                                const NeverScrollableScrollPhysics(),
                                            onAyahTap: onAyahTapped,
                                            onPageSettled: onPageChanged,
                                            errorBuilder: (_, _, retry) =>
                                                mushafLoadError(context, retry),
                                          ),
                                        ),
                                      ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  if (besideText)
                    BesideAyah(
                      // Another page has the ayah elsewhere, or not at all.
                      key: ValueKey((selected.ayahId, openPage)),
                      reader: readerKey,
                      scrolled: scrolled,
                      highlight: quranHighlightColor(
                        context.theme,
                        paper: context.theme.colors.card,
                      ),
                      layoutKey: (
                        openPage,
                        space.biggest,
                        controller.effectiveReadingBoost(scale: style.scale),
                      ),
                      child: actions(selected),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: _kFootHeight,
            child: AnimatedSwitcher(
              duration: reduceMotion(context)
                  ? Duration.zero
                  : context.theme.durations.fast,
              child: _Foot(
                key: ValueKey(footActions),
                actions: footActions ? actions(selected) : null,
                onBackToRecitation: onBackToRecitation,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Where the reader is in the Mushaf or what can be done with the chosen ayah,
/// and the way back to the reciter.
class _Foot extends StatelessWidget {
  const new({
    required this.actions,
    required this.onBackToRecitation,
    super.key,
  });

  /// Takes the place of the slider.
  final Widget? actions;

  final VoidCallback? onBackToRecitation;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.quranBackToPlayingAyah;
    const icon = Icon(FLucideIcons.locateFixed);
    return LayoutBuilder(
      builder: (context, constraints) {
        final button = switch (onBackToRecitation) {
          null => null,
          final onPress when constraints.maxWidth >= 1120 => FButton(
            key: const ValueKey('quran-back-to-recitation'),
            variant: .secondary,
            size: .sm,
            mainAxisSize: MainAxisSize.min,
            onPress: onPress,
            prefix: icon,
            child: Text(label),
          ),
          final onPress => AppTooltip(
            tipBuilder: (_, _) => Text(label),
            child: FButton.icon(
              key: const ValueKey('quran-back-to-recitation'),
              variant: .secondary,
              size: .sm,
              semanticsLabel: label,
              onPress: onPress,
              child: icon,
            ),
          ),
        };
        return Padding(
          // Keeps the ayah's actions off the edge of the page.
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              // As wide as the other side, so the slider never moves.
              const Expanded(child: SizedBox(width: 40)),
              actions ??
                  SizedBox(
                    width: math.min(
                      592,
                      constraints.maxWidth - 2 * (40 + AppSpacing.lg + 12),
                    ),
                    child: const QuranPageSlider(),
                  ),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: button,
                ),
              ),
            ],
          ),
        );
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
