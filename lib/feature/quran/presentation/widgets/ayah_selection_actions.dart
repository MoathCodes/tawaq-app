import 'dart:async';

import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/popover_focus.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_models.dart';
import 'package:tawaq/feature/quran/domain/services/recitation_range.dart';
import 'package:tawaq/feature/quran/presentation/extensions/ayah_reference_formatter.dart';
import 'package:tawaq/feature/quran/presentation/hooks/quran_ayah_selection.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/bookmark_actions.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/dialogs/range_repeat_dialog.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/dialogs/reciter_dialog.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_semantics.dart';
import 'package:tawaq/feature/quran/presentation/widgets/share/ayah_share_window.dart';
import 'package:tawaq/feature/quran/presentation/widgets/surah_name_text.dart';
import 'package:tawaq/theme/tawaq_icons.dart';
import 'package:tawaq/theme/theme.dart';

const _actionButtonShortcuts = <ShortcutActivator, Intent>{
  SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
  SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
};

/// What can be done with [ayah], in one floating row.
class AyahActionsCard extends ConsumerWidget {
  /// Creates the row of actions.
  const new({required this.ayah, this.onStudy, super.key});

  /// The selected ayah.
  final Ayah ayah;

  /// Opens the tafsir and translation of [ayah].
  final VoidCallback? onStudy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final reference = localizedAyahReference(
      ayah: ayah,
      controller: ref.watch(quranMushafControllerProvider),
      l10n: l10n,
      isArabic: Localizations.localeOf(context).languageCode == 'ar',
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.ayahActions,
      child: NonSelectable(
        child: Container(
          key: const ValueKey('ayah-actions'),
          padding: const EdgeInsets.all(AppSpacing.xs),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: theme.radii.lg,
            border: Border.all(color: colors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  child: AyahReferenceText(
                    reference,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.body.sm.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              AyahActionButtons(ayah: ayah, onStudy: onStudy),
              _AyahAction(
                label: l10n.quranStudyDismissSelection,
                icon: FLucideIcons.x,
                onPress: () => setQuranSelectedAyah(ref, null),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The buttons for [ayah]: on its floating row, and in the study panel.
class AyahActionButtons extends ConsumerWidget {
  /// Creates the buttons.
  const new({required this.ayah, this.onStudy, super.key});

  /// What they act on.
  final Ayah ayah;

  /// Opens the tafsir and translation of [ayah]. Null while they are open.
  final VoidCallback? onStudy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _playMenu(context, ref),
        if (onStudy case final onStudy?)
          _AyahAction(
            label: l10n.studyMode,
            icon: FLucideIcons.bookOpenText,
            onPress: onStudy,
          ),
        AyahBookmarkButton(ayah: ayah, variant: .ghost),
        _AyahAction(
          label: l10n.ayahCopy,
          icon: FLucideIcons.copy,
          onPress: () => copySelectedAyah(context, ref, ayah),
        ),
        _AyahAction(
          label: l10n.ayahShare,
          icon: FLucideIcons.share2,
          onPress: () => showAyahShareDialog(context, ayah: ayah),
        ),
      ],
    );
  }

  Widget _playMenu(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return PopoverFocus(
      // The panel's ayah changes while a recitation plays, and an open menu
      // would play one it was not opened for.
      key: ValueKey(ayah.ayahId),
      builder: (focus) => FPopoverMenu(
        focusNode: focus,
        groupId: focus,
        // The study panel stands at the page's edge, which would cut a menu
        // that opens past its button.
        menuAnchor: AlignmentDirectional.topStart,
        childAnchor: AlignmentDirectional.bottomStart,
        menuBuilder: (_, popover, _) => [
          FItemGroup(
            children: [
              for (final (icon, title, action) in [
                (
                  FLucideIcons.listStart,
                  l10n.quranPlayFromHere,
                  _playFromHereAction,
                ),
                (TawaqIcons.play, l10n.quranPlayAyah, _playAyahAction),
                (FLucideIcons.bookOpen, l10n.quranPlaySurah, _playSurahAction),
                (FLucideIcons.repeat, l10n.quranPlayRange, _playRangeAction),
              ])
                FItem(
                  prefix: Icon(icon),
                  title: Text(title),
                  onPress: () {
                    unawaited(popover.hide());
                    unawaited(action(context, ref, ayah));
                  },
                ),
            ],
          ),
        ],
        builder: (context, controller, _) => _AyahAction(
          label: l10n.quranRecitationPlay,
          icon: TawaqIcons.play,
          onPress: () => focus.toggle(controller),
        ),
      ),
    );
  }

  void _showRecitationUnavailableToast(BuildContext context) {
    showFToast(
      context: context,
      variant: .destructive,
      icon: const Icon(FLucideIcons.triangleAlert),
      title: Text(context.l10n.quranRecitationUnavailable),
    );
  }

  void _showNoTimingToast(BuildContext context) {
    showFToast(
      context: context,
      variant: .destructive,
      icon: const Icon(FLucideIcons.triangleAlert),
      title: Text(context.l10n.quranRecitationNoTiming),
    );
  }

  Future<ReciterPick?> _ensureCurrentPick(
    BuildContext context,
    WidgetRef ref, {
    RecitationPickIntent intent = RecitationPickIntent.ayahLevel,
  }) async {
    var selected = ref.read(selectedRecitationProvider).value;
    if (selected == null) {
      await showReciterDialog(context, intent: intent);
      if (!context.mounted) return null;
      selected = await ref.read(selectedRecitationProvider.future);
    }
    if (selected == null) return null;
    return (reciter: selected.reciter, moshaf: selected.moshaf);
  }

  Future<void> _playAyahAction(
    BuildContext context,
    WidgetRef ref,
    Ayah ayah,
  ) async {
    final pick = await _ensureCurrentPick(context, ref);
    if (pick == null || !context.mounted) return;
    if (!pick.moshaf.hasTiming) {
      _showNoTimingToast(context);
      return;
    }
    final started = await ref
        .read(recitationControllerProvider.notifier)
        .playRange(
          reciter: pick.reciter,
          moshaf: pick.moshaf,
          surah: ayah.surahNumber,
          startAyah: ayah.numberInSurah,
          endAyah: ayah.numberInSurah,
        );
    if (!started && context.mounted) {
      _showNoTimingToast(context);
    }
  }

  Future<void> _playFromHereAction(
    BuildContext context,
    WidgetRef ref,
    Ayah ayah,
  ) async {
    // The top of a surah is the start of its file, which needs no timings.
    final needsTiming = rangeNeedsAyahTiming(
      preset: RangeScopePreset.continueFromHere,
      from: ayah.position,
      to: null,
      mushaf: ref.read(quranMushafControllerProvider),
    );
    final pick = await _ensureCurrentPick(
      context,
      ref,
      intent: needsTiming
          ? RecitationPickIntent.ayahLevel
          : RecitationPickIntent.general,
    );
    if (pick == null || !context.mounted) return;
    if (needsTiming && !pick.moshaf.hasTiming) {
      _showNoTimingToast(context);
      return;
    }
    if (!pick.moshaf.hasSurah(ayah.surahNumber)) {
      _showRecitationUnavailableToast(context);
      return;
    }
    await ref
        .read(recitationControllerProvider.notifier)
        .playFromRangePreset(
          preset: RangeScopePreset.continueFromHere,
          reciter: pick.reciter,
          moshaf: pick.moshaf,
          from: ayah.position,
        );
  }

  Future<void> _playSurahAction(
    BuildContext context,
    WidgetRef ref,
    Ayah ayah,
  ) async {
    final pick = await _ensureCurrentPick(
      context,
      ref,
      intent: RecitationPickIntent.general,
    );
    if (pick == null || !context.mounted) return;
    if (!pick.moshaf.hasSurah(ayah.surahNumber)) {
      if (context.mounted) _showRecitationUnavailableToast(context);
      return;
    }
    await ref
        .read(recitationControllerProvider.notifier)
        .playSurah(
          reciter: pick.reciter,
          moshaf: pick.moshaf,
          surah: ayah.surahNumber,
        );
  }

  Future<void> _playRangeAction(
    BuildContext context,
    WidgetRef ref,
    Ayah ayah,
  ) async {
    final pick = await _ensureCurrentPick(context, ref);
    if (pick == null || !context.mounted) return;
    await showRangeRepeatDialog(
      context,
      initial: RangeRepeatInit(
        reciter: pick.reciter,
        moshaf: pick.moshaf,
        surah: ayah.surahNumber,
        startAyah: ayah.numberInSurah,
      ),
    );
  }
}

/// One icon of the row, named by its tooltip.
class _AyahAction extends StatelessWidget {
  const new({required this.label, required this.icon, required this.onPress});

  final String label;
  final IconData icon;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => AppTooltip(
    tipBuilder: (_, _) => Text(label, semanticsLabel: label),
    child: QuranSemantics.labeledControl(
      name: label,
      onTap: onPress,
      button: true,
      excludeChild: true,
      child: FButton.icon(
        variant: .ghost,
        onPress: onPress,
        shortcuts: _actionButtonShortcuts,
        child: Icon(icon, size: 18),
      ),
    ),
  );
}

/// Copies the selected ayah text and reference to the clipboard.
void copySelectedAyah(BuildContext context, WidgetRef ref, Ayah ayah) {
  final controller = ref.read(quranMushafControllerProvider);
  final l10n = context.l10n;
  final isArabic = Localizations.localeOf(context).languageCode == 'ar';
  final reference = localizedAyahReference(
    ayah: ayah,
    controller: controller,
    l10n: l10n,
    isArabic: isArabic,
  );
  final text = ayah.textPlain?.trim();
  unawaited(
    Clipboard.setData(
      ClipboardData(
        text: text != null && text.isNotEmpty
            ? '$text\n— $reference'
            : reference,
      ),
    ),
  );
  showFToast(context: context, title: Text(l10n.ayahCopied(reference)));
}
