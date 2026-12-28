import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/viewport_dialog_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_contents_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/bookmarks_view.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/khatmah_view.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/surah_index.dart';
import 'package:tawaq/feature/quran/presentation/widgets/study/notes_browser.dart';
import 'package:tawaq/theme/theme.dart';

/// Opens the contents above the reader, for windows with no room beside it.
///
/// Returns true when a reflection was chosen, which opens the study panel.
Future<bool?> showQuranContents(BuildContext context) => showAppDialog<bool>(
  context: context,
  builder: (context) => TawaqDialogShell(
    title: context.l10n.quranContents,
    width: 560,
    // The lists scroll to the dialog's edge and bring their own gutter.
    padding: EdgeInsets.zero,
    child: SizedBox(
      height: dialogConstraints(context, preferredHeight: 620).maxHeight,
      child: QuranContentsPanel(
        onOpened: () => Navigator.of(context).pop(false),
        onReflection: () => Navigator.of(context).pop(true),
      ),
    ),
  ),
);

/// Where to go in the Mushaf: surahs, bookmarks, reflections and the khatmah.
class QuranContentsPanel extends ConsumerWidget {
  /// Creates a [QuranContentsPanel].
  const new({required this.onOpened, required this.onReflection, super.key});

  /// Called after a place opens in the reader.
  final VoidCallback onOpened;

  /// Called after a reflection opens its ayah.
  final VoidCallback onReflection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tab = ref.watch(quranContentsProvider.select((s) => s.tab));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.md,
          ),
          child: NonSelectable(
            child: Row(
              children: [
                for (final (value, icon, label) in [
                  (
                    QuranContentsTab.surahs,
                    FLucideIcons.list,
                    l10n.quranSearchSurahs,
                  ),
                  (
                    QuranContentsTab.bookmarks,
                    FLucideIcons.bookmark,
                    l10n.quranBookmarkTab,
                  ),
                  (
                    QuranContentsTab.reflections,
                    FLucideIcons.penLine,
                    l10n.quranReflectionsTab,
                  ),
                  (
                    QuranContentsTab.khatmah,
                    FLucideIcons.circleCheckBig,
                    l10n.khatmahTab,
                  ),
                ])
                  Expanded(
                    child: _TabButton(
                      key: ValueKey('quran-contents-${value.name}'),
                      icon: icon,
                      label: label,
                      selected: tab == value,
                      onPress: () =>
                          ref.read(quranContentsProvider.notifier).show(value),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: reduceMotion(context)
                ? Duration.zero
                : context.theme.durations.fast,
            child: KeyedSubtree(
              key: ValueKey(tab),
              child: switch (tab) {
                QuranContentsTab.surahs => SurahIndex(onOpened: onOpened),
                QuranContentsTab.bookmarks => BookmarksView(onOpened: onOpened),
                QuranContentsTab.reflections => Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  child: NotesBrowser(onSelected: onReflection),
                ),
                QuranContentsTab.khatmah => KhatmahView(onOpened: onOpened),
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPress,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final color = selected ? colors.primary : colors.mutedForeground;
    return FTappable(
      onPress: onPress,
      selected: selected,
      semanticsLabel: label,
      excludeSemantics: true,
      builder: (context, states, _) => FFocusedOutline(
        focused: states.contains(FTappableVariant.primaryFocused),
        child: AnimatedContainer(
          duration: reduceMotion(context)
              ? Duration.zero
              : theme.durations.fast,
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.sm,
            horizontal: 2,
          ),
          decoration: BoxDecoration(
            borderRadius: theme.radii.md,
            color: selected
                ? colors.primary.withValues(alpha: 0.12)
                : colors.foreground.withValues(
                    alpha: states.contains(FTappableVariant.hovered) ? 0.05 : 0,
                  ),
          ),
          child: Column(
            spacing: AppSpacing.xs,
            children: [
              Icon(icon, size: 18, color: color),
              // Shrinks a little at large text sizes, so no name is cut off.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: theme.typography.body.xs.copyWith(
                    color: selected
                        ? colors.foreground
                        : colors.mutedForeground,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
