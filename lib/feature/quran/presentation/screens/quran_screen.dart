import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/custom_cards.dart';
import 'package:tawaq/core/widgets/page_shell/focus_mode_provider.dart';
import 'package:tawaq/feature/quran/domain/services/recitation_range.dart';
import 'package:tawaq/feature/quran/presentation/hooks/quran_ayah_selection.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_contents_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/quran_contents_panel.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_header_widget.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_mushaf_pane.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_reader_layout.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_reading_shortcuts.dart';
import 'package:tawaq/feature/quran/presentation/widgets/study/study_panel.dart';
import 'package:tawaq/theme/theme.dart';

/// Screen that displays the Quran with various view modes.
class QuranScreen extends HookConsumerWidget {
  /// Creates a [QuranScreen] instance.
  const new({this.page, this.onPageChanged, super.key});

  /// Optional mushaf page to open; null opens the default/persisted page.
  final int? page;

  /// Replaces the Quran route with the settled page.
  final ValueChanged<int>? onPageChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(quranScreenSettingsProvider);
    final checkpoint = settings.value?.lastPageNumber;
    final resolvedPage = (page ?? checkpoint)?.clamp(
      1,
      MushafConstants.pageCount,
    );

    useEffect(() {
      if (resolvedPage == null || page == resolvedPage) return null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        onPageChanged?.call(resolvedPage);
      });
      return null;
    }, [page, resolvedPage, onPageChanged]);

    useQuranAyahSelectionSync(ref, page: resolvedPage);
    _usePlaybackFollower(ref, openedOnPage: page != null);

    final narrowStudyOpen = useState(false);
    final selectedAyahId = ref.watch(quranSelectedAyahIdProvider);
    useEffect(() {
      if (selectedAyahId == null) narrowStudyOpen.value = false;
      return null;
    }, [selectedAyahId]);
    final readerKey = useMemoized(GlobalKey.new);
    // Page 1 would show for a moment before the saved page is known.
    final findingPage =
        page == null && settings.isLoading && !settings.hasValue;

    final focusMode = ref.watch(focusModeProvider);
    final focusModeNotifier = ref.read(focusModeProvider.notifier);
    // Another page of the app never opens without its sidebar.
    useEffect(
      () =>
          () => WidgetsBinding.instance.addPostFrameCallback(
            (_) => focusModeNotifier.set(on: false),
          ),
      [focusModeNotifier],
    );

    final contentsWanted = ref.watch(
      quranContentsProvider.select((s) => s.open),
    );
    final contents = ref.read(quranContentsProvider.notifier);
    final screenSettings = ref.read(quranScreenSettingsProvider.notifier);

    return LayoutBuilder(
      builder: (context, constraints) {
        final split = quranReaderUsesSplit(
          BoxConstraints(
            maxWidth: constraints.maxWidth,
            maxHeight: constraints.maxHeight - 64,
          ),
        );
        // One panel at a time beside the book. The contents come first, as
        // they are the more recent wish whenever both are on.
        final contentsOpen = split && contentsWanted && !focusMode;
        final studyOpen =
            selectedAyahId != null &&
            !focusMode &&
            (split
                ? !contentsOpen && !(settings.value?.sidePanelCollapsed ?? true)
                : narrowStudyOpen.value);

        void closeStudy() {
          if (split) {
            screenSettings.setSidePanelCollapsed(collapsed: true);
          } else {
            narrowStudyOpen.value = false;
          }
        }

        Future<void> openStudy() async {
          if (!await revealQuranStudy(ref) || !context.mounted) return;
          focusModeNotifier.set(on: false);
          contents.setOpen(open: false);
          if (!split) narrowStudyOpen.value = true;
        }

        Future<void> toggleContents() async {
          if (split) {
            focusModeNotifier.set(on: false);
            contents.setOpen(open: !contentsOpen);
            return;
          }
          final reflection = await showQuranContents(context);
          if (reflection == true && context.mounted) await openStudy();
        }

        final VoidCallback? escape = focusMode
            ? () => focusModeNotifier.set(on: false)
            : !split && studyOpen
            ? closeStudy
            : selectedAyahId != null && !studyOpen
            ? () => setQuranSelectedAyah(ref, null)
            : null;

        final mushafPane = findingPage
            ? const Center(child: FCircularProgress.loader())
            : QuranMushafPane(
                key: readerKey,
                studyOpen: studyOpen,
                onStudy: () => unawaited(openStudy()),
                onPageChanged: (nextPage) {
                  screenSettings.setLastPageNumber(nextPage);
                  if (page != nextPage) onPageChanged?.call(nextPage);
                },
              );

        return QuranReadingShortcuts(
          onEscape: escape,
          onContents: () => unawaited(toggleContents()),
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedSize(
                    duration: reduceMotion(context)
                        ? Duration.zero
                        : context.theme.durations.normal,
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.bottomCenter,
                    child: focusMode
                        ? const SizedBox(
                            height: AppSpacing.lg,
                            width: double.infinity,
                          )
                        : QuranHeaderWidget(
                            onContents: () => unawaited(toggleContents()),
                            contentsOpen: contentsOpen,
                            onStudy: () => studyOpen
                                ? closeStudy()
                                : unawaited(openStudy()),
                            studyOpen: studyOpen,
                            studyInPopover: !split,
                            onStudyDismiss: closeStudy,
                          ),
                  ),
                  Expanded(
                    child: QuranReaderLayout(
                      mushaf: mushafPane,
                      onClose: closeStudy,
                      closeButton: !contentsOpen,
                      side: contentsOpen
                          ? StaticCard(
                              padding: EdgeInsets.zero,
                              child: QuranContentsPanel(
                                onOpened: () {},
                                onReflection: () => unawaited(openStudy()),
                              ),
                            )
                          : studyOpen && split
                          ? const StudyPanel()
                          : null,
                    ),
                  ),
                ],
              ),
              if (focusMode)
                PositionedDirectional(
                  top: AppSpacing.sm,
                  end: AppSpacing.sm,
                  child: AppTooltip(
                    tipBuilder: (context, _) =>
                        Text(context.l10n.quranFocusModeLeave),
                    child: FButton.icon(
                      key: const ValueKey('quran-focus-mode-leave'),
                      variant: .ghost,
                      semanticsLabel: context.l10n.quranFocusModeLeave,
                      onPress: () => focusModeNotifier.set(on: false),
                      child: const Icon(FLucideIcons.minimize, size: 18),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Projects playback highlighting into the mounted Quran reader only.
///
/// A reader [openedOnPage] stays there until the recitation moves on.
void _usePlaybackFollower(WidgetRef ref, {required bool openedOnPage}) {
  final controller = ref.watch(quranMushafControllerProvider);
  final target = ref.watch(
    recitationControllerProvider.select((s) => (s.surah, s.currentAyah)),
  );
  final preferences = ref.watch(recitationSettingsProvider).value;
  final highlight = preferences?.highlightAyah ?? true;
  final autoScroll = preferences?.autoScroll ?? true;
  final leftAlone = useRef(openedOnPage ? target : null);

  useEffect(() {
    final surah = target.$1;
    final ayahNumber = target.$2;
    if (surah == null || ayahNumber == null || (!highlight && !autoScroll)) {
      return null;
    }
    if (target == leftAlone.value) return null;
    leftAlone.value = null;
    var cancelled = false;
    unawaited(
      Future<void>(() async {
        final ayah = await mushafAyahOrNull(controller, surah, ayahNumber);
        if (cancelled || ayah == null) return;
        if (highlight) {
          ref.read(quranSelectedAyahIdProvider.notifier).select(ayah.ayahId);
        }
        if (autoScroll) {
          await controller.jumpToAyah(ayah.ayahId, select: highlight);
        }
      }),
    );
    return () => cancelled = true;
  }, [controller, target, highlight, autoScroll]);
}
