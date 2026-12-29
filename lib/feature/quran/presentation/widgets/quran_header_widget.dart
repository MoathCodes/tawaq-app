import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/viewport_dialog_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/page_shell/focus_mode_provider.dart';
import 'package:tawaq/core/widgets/popover_focus.dart';
import 'package:tawaq/core/widgets/segmented_choice.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/page_bookmark_button.dart';
import 'package:tawaq/feature/quran/presentation/widgets/scale/quran_zoom_control.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/quran_search_field.dart';
import 'package:tawaq/feature/quran/presentation/widgets/study/study_panel.dart';
import 'package:tawaq/theme/theme.dart';

/// The bar above the Mushaf: contents on one side, the open place in the
/// middle, and what can be done with the page on the other side.
class QuranHeaderWidget extends ConsumerWidget {
  const new({
    this.onStudy,
    this.onContents,
    this.studyOpen = false,
    this.contentsOpen = false,
    this.studyInPopover = false,
    this.onStudyDismiss,
    super.key,
  });

  /// Whether the study panel is open.
  final bool studyOpen;

  /// Whether the contents panel is open.
  final bool contentsOpen;

  /// Whether the study panel hangs from its button, for want of room.
  final bool studyInPopover;

  /// Closes the study panel when it hangs from its button.
  final VoidCallback? onStudyDismiss;

  /// Opens or closes the study panel.
  final VoidCallback? onStudy;

  /// Opens or closes the contents.
  final VoidCallback? onContents;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: NonSelectable(
        child: LayoutBuilder(
          builder: (context, constraints) => _bar(
            context,
            ref,
            showLabels:
                constraints.maxWidth >=
                900 * ((context.theme.typography.body.sm.fontSize ?? 14) / 14),
          ),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context, WidgetRef ref, {required bool showLabels}) {
    final l10n = context.l10n;
    final contents = _HeaderAction(
      label: l10n.quranContents,
      text: showLabels ? l10n.quranContents : null,
      icon: FLucideIcons.tableOfContents,
      selected: contentsOpen,
      onPress: onContents,
    );
    final tools = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        _study(context, showLabels: showLabels),
        const PageBookmarkButton(),
        PopoverFocus(
          builder: (focus) => FPopover(
            focusNode: focus,
            groupId: focus,
            popoverAnchor: AlignmentDirectional.topEnd,
            childAnchor: AlignmentDirectional.bottomEnd,
            semanticsLabel: l10n.quranNavigation,
            popoverBuilder: (context, _) => ConstrainedBox(
              constraints: dialogConstraints(context, preferredWidth: 380),
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: _DisplayControls(),
              ),
            ),
            builder: (context, controller, _) => _HeaderAction(
              label: l10n.quranNavigation,
              icon: FLucideIcons.aLargeSmall,
              onPress: () => focus.toggle(controller),
            ),
          ),
        ),
        _HeaderAction(
          key: const ValueKey('quran-focus-mode'),
          label: l10n.quranFocusMode,
          icon: FLucideIcons.maximize,
          onPress: () => ref.read(focusModeProvider.notifier).set(on: true),
        ),
      ],
    );

    if (!showLabels) {
      return Row(
        spacing: AppSpacing.sm,
        children: [
          contents,
          const Expanded(child: QuranSearchField()),
          tools,
        ],
      );
    }
    // Both sides take the same width, so the place stays over the book.
    return Row(
      spacing: AppSpacing.md,
      children: [
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: contents,
          ),
        ),
        const SizedBox(width: 400, child: QuranSearchField()),
        Expanded(
          child: Align(alignment: AlignmentDirectional.centerEnd, child: tools),
        ),
      ],
    );
  }

  Widget _study(BuildContext context, {required bool showLabels}) {
    final l10n = context.l10n;
    final button = _HeaderAction(
      label: studyOpen ? l10n.collapsePanel : l10n.studyMode,
      selected: studyOpen,
      text: showLabels ? l10n.studyMode : null,
      icon: FLucideIcons.bookOpenText,
      onPress: onStudy,
    );
    if (!studyInPopover) return button;
    return FPopover(
      // The reader stays interactive while choosing an ayah.
      // Close through the trigger, Back to reading, or Escape.
      hideRegion: .none,
      control: FPopoverControl.lifted(
        shown: studyOpen,
        onChange: (shown) {
          if (!shown) onStudyDismiss?.call();
        },
      ),
      semanticsLabel: l10n.studyMode,
      popoverBuilder: (context, controller) => Consumer(
        builder: (context, ref, _) {
          final hasSelection = ref.watch(quranSelectedAyahIdProvider) != null;
          final bounds = dialogConstraints(
            context,
            preferredWidth: hasSelection ? 620 : 320,
          );
          return SizedBox(
            width: bounds.maxWidth,
            height: hasSelection ? bounds.maxHeight : null,
            child: StudyPanel(onBackToReading: controller.hide),
          );
        },
      ),
      child: button,
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const new({
    required this.label,
    required this.icon,
    required this.onPress,
    this.text,
    this.selected = false,
    super.key,
  });

  final bool selected;

  /// Accessible name, and the tooltip when there is no visible [text].
  final String label;

  /// Visible name, when the bar has room for it.
  final String? text;
  final IconData icon;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) {
    final text = this.text;
    // The same fill as every other open tab and chosen row.
    final FButtonStyleDelta style = selected
        ? .delta(
            decoration: .delta([
              .all(.shapeDelta(color: context.theme.surfaces.selected)),
            ]),
          )
        : const .context();
    if (text != null) {
      return FButton(
        variant: .ghost,
        style: style,
        mainAxisSize: MainAxisSize.min,
        semanticsLabel: label,
        selected: selected,
        onPress: onPress,
        prefix: Icon(icon, size: 18),
        child: Text(text),
      );
    }
    return AppTooltip(
      tipBuilder: (_, _) => Text(label),
      child: Semantics(
        label: label,
        selected: selected,
        child: FButton.icon(
          variant: .ghost,
          style: style,
          onPress: onPress,
          child: Icon(icon, size: 18),
        ),
      ),
    );
  }
}

class _DisplayControls extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spread = ref.watch(
      quranScreenSettingsProvider.select(
        (s) => s.value?.spread ?? QuranPageSpread.two,
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        SegmentedChoice<QuranPageSpread>(
          value: spread,
          onChange: ref.read(quranScreenSettingsProvider.notifier).setSpread,
          options: [
            for (final option in QuranPageSpread.values)
              SegmentedOption(
                value: option,
                label: option.getLocaleName(context.l10n),
                icon: option.icon,
              ),
          ],
        ),
        const QuranZoomControl(showHeader: true),
      ],
    );
  }
}
