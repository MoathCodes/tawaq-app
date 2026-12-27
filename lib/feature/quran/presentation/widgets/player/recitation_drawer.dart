import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/audio/playback_state.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/utils/format_byte_size.dart';
import 'package:tawaq/core/utils/playback_duration.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/f_skeletonizer.dart';
import 'package:tawaq/core/widgets/flush_switch.dart';
import 'package:tawaq/core/widgets/mouse_click.dart';
import 'package:tawaq/core/widgets/volume_slider.dart';
import 'package:tawaq/feature/quran/data/sources/recitation_cache.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_models.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_state.dart';
import 'package:tawaq/feature/quran/domain/services/ayah_reference_logic.dart';
import 'package:tawaq/feature/quran/domain/services/recitation_range.dart';
import 'package:tawaq/feature/quran/domain/services/recitation_timeline.dart';
import 'package:tawaq/feature/quran/domain/services/reciter_tags.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/dialogs/offline_files_dialog.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/dialogs/range_repeat_dialog.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/dialogs/reciter_dialog.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/dialogs/sleep_timer_dialog.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/recitation_initialization_alert.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/recitation_transport_controls.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/segmented_seek_bar.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/ayah_range_formatters.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/ayah_search_result_item.dart';
import 'package:tawaq/feature/quran/presentation/widgets/surah_name_text.dart';
import 'package:tawaq/theme/theme.dart';

part 'recitation_drawer_controls.dart';

/// Builds [_DrawerPlaybackStatus] for widget tests.
@visibleForTesting
Widget drawerPlaybackStatusForTest({
  required String rangeLabel,
  required int rangeRepeatCount,
  required int repeatsRemaining,
  required int ayahRepeatCount,
  int? currentAyah,
}) => _DrawerPlaybackStatus(
  rangeLabel: rangeLabel,
  rangeRepeatCount: rangeRepeatCount,
  repeatsRemaining: repeatsRemaining,
  ayahRepeatCount: ayahRepeatCount,
  currentAyah: currentAyah,
);

/// The full recitation transport that drops down under the title bar when the
/// user expands the compact transport. Rendered as an overlay (scrim + panel)
/// so it floats above the routed content on any screen.
class RecitationDrawerOverlay extends ConsumerWidget {
  /// Creates a [RecitationDrawerOverlay].
  const new({this.onGoToQuran, super.key});

  /// App-composition callback that opens the Quran route.
  final VoidCallback? onGoToQuran;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(recitationDrawerProvider);
    return RecitationDrawerSurface(
      open: open,
      onClose: ref.read(recitationDrawerProvider.notifier).close,
      child: _DrawerPanel(onGoToQuran: onGoToQuran),
    );
  }
}

/// The animated surface wrapper around the drawer panel, exposed for testing.
@visibleForTesting
class RecitationDrawerSurface extends StatefulWidget {
  /// Creates a [RecitationDrawerSurface].
  const new({
    required this.open,
    required this.onClose,
    required this.child,
    this.duration = const Duration(milliseconds: 220),
    super.key,
  });

  final bool open;
  final VoidCallback onClose;
  final Widget child;
  final Duration duration;

  @override
  State<RecitationDrawerSurface> createState() =>
      RecitationDrawerSurfaceState();
}

/// Public state for [RecitationDrawerSurface], exposing the animation
/// [controller] so widget tests can assert the open/close animation runs in
/// both directions.
class RecitationDrawerSurfaceState extends State<RecitationDrawerSurface>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  bool _reducedMotion = false;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.open ? 1 : 0,
    );
    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
  }

  /// Escape closes the player wherever focus is, unless one of its dialogs is
  /// on top and should take the key first.
  bool _onKey(KeyEvent event) {
    if (!widget.open ||
        event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        ModalRoute.of(context)?.isCurrent == false) {
      return false;
    }
    widget.onClose();
    return true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = reduceMotion(context);
    if (_reducedMotion) _controller.value = widget.open ? 1 : 0;
  }

  @override
  void didUpdateWidget(covariant RecitationDrawerSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open != widget.open) {
      if (_reducedMotion) {
        _controller.value = widget.open ? 1 : 0;
      } else if (widget.open) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _controller.dispose();
    super.dispose();
  }

  AnimationController get controller => _controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !_controller.isCompleted,
                child: MouseClick(
                  onClick: widget.onClose,
                  child: ColoredBox(
                    color: colors.barrier.withValues(alpha: 0.45 * _fade.value),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: FadeTransition(
                opacity: _fade,
                child: _reducedMotion
                    ? (widget.open ? widget.child : const SizedBox.shrink())
                    : AnimatedSize(
                        duration: widget.duration,
                        curve: Curves.easeOut,
                        alignment: Alignment.topCenter,
                        child: _controller.value > 0
                            ? widget.child
                            : const SizedBox.shrink(),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DrawerPanel extends HookConsumerWidget {
  const new({this.onGoToQuran});

  final VoidCallback? onGoToQuran;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    // Drawer chrome — exclude position so seek ticks do not rebuild the panel.
    final meta = ref.watch(
      recitationControllerProvider.select(
        (p) => (
          surah: p.surah,
          rangeFrom: p.rangeFrom,
          rangeTo: p.rangeTo,
          reciter: p.reciter,
          moshaf: p.moshaf,
          isInitializing: p.isInitializing,
          failed: p.hasInitializationError,
        ),
      ),
    );
    final controller = ref.read(recitationControllerProvider.notifier);
    final hasAyahTiming = ref.watch(recitationHasAyahTimingProvider);

    final surahLeftSlot = leftSkipControl(
      isRtl: isRtl,
      skipPrevious: controller.skipSurahPrevious,
      skipNext: controller.skipSurahNext,
      previousLabel: l10n.quranRecitationPreviousSurah,
      nextLabel: l10n.quranRecitationNextSurah,
    );
    final surahRightSlot = rightSkipControl(
      isRtl: isRtl,
      skipPrevious: controller.skipSurahPrevious,
      skipNext: controller.skipSurahNext,
      previousLabel: l10n.quranRecitationPreviousSurah,
      nextLabel: l10n.quranRecitationNextSurah,
    );
    final ayahLeftSlot = hasAyahTiming
        ? leftSkipControl(
            isRtl: isRtl,
            skipPrevious: controller.skipAyahPrevious,
            skipNext: controller.skipAyahNext,
            previousLabel: l10n.quranRecitationPreviousAyah,
            nextLabel: l10n.quranRecitationNextAyah,
            icon: FLucideIcons.arrowLeft,
          )
        : null;
    final ayahRightSlot = hasAyahTiming
        ? rightSkipControl(
            isRtl: isRtl,
            skipPrevious: controller.skipAyahPrevious,
            skipNext: controller.skipAyahNext,
            previousLabel: l10n.quranRecitationPreviousAyah,
            nextLabel: l10n.quranRecitationNextAyah,
            icon: FLucideIcons.arrowRight,
          )
        : null;
    final settings = ref.watch(recitationSettingsProvider).value;
    final mushaf = ref.read(quranMushafControllerProvider);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final surah = meta.surah;
    final surahName = AyahReferenceLogic.surahName(
      meta.isInitializing || surah == null ? null : mushaf.getSurahSync(surah),
      surah ?? 0,
      preferArabic: isArabic,
      fallbackName: '',
    );
    final reciterName = meta.reciter?.name ?? '';
    final riwayah = meta.moshaf?.name ?? '';

    final rangeLabel = meta.rangeFrom != null
        ? formatAyahRangeLabel(
            mushaf: mushaf,
            l10n: l10n,
            from: meta.rangeFrom!,
            to: meta.rangeTo,
          )
        : surahName;

    final ayahRepeat = settings?.ayahRepeatCount ?? 1;
    final rangeRepeat = settings?.rangeRepeatCount ?? 1;
    final persistedVolume = settings?.volume ?? 100;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth.clamp(320.0, 680.0)
            : 620.0;
        final isNarrow = width < 480;
        // Without a reciter nothing can play, so the panel offers that one
        // step instead of a row of disabled controls.
        final needsReciter = meta.reciter == null && !meta.isInitializing;
        final actions = _DrawerActionsSection(
          configuredRangeLabel: rangeLabel.isNotEmpty ? rangeLabel : surahName,
          ayahRepeatCount: ayahRepeat,
          rangeRepeatCount: rangeRepeat,
          wide: !isNarrow,
        );

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: constraints.maxHeight),
          child: Container(
            width: width,
            margin: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.xl,
            ),
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: colors.card,
              border: Border.all(color: theme.surfaces.hairline),
              borderRadius: theme.radii.xl,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 40,
                  offset: const Offset(0, 20),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!needsReciter) ...[
                  _DrawerHeader(
                    reciterName: reciterName,
                    riwayah: riwayah,
                    isInitializing: meta.isInitializing,
                    onGoToQuran: onGoToQuran,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: needsReciter
                          ? [
                              // The reciter list is empty until this is
                              // solved, so the retry takes its place.
                              if (meta.failed)
                                const RecitationInitializationAlert()
                              else
                                const _DrawerIdle(),
                              const SizedBox(height: AppSpacing.xl),
                              actions,
                            ]
                          : [
                              if (meta.failed) ...[
                                const RecitationInitializationAlert(),
                                const SizedBox(height: AppSpacing.lg),
                              ],
                              _DrawerTransportSection(
                                surahLeftSlot: surahLeftSlot,
                                surahRightSlot: surahRightSlot,
                                ayahLeftSlot: ayahLeftSlot,
                                ayahRightSlot: ayahRightSlot,
                              ),
                              const SizedBox(height: AppSpacing.xl),
                              actions,
                              const SizedBox(height: AppSpacing.xl),
                              _DrawerSettingsSection(
                                isNarrow: isNarrow,
                                persistedVolume: persistedVolume,
                              ),
                            ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
