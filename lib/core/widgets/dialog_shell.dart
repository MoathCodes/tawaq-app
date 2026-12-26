import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/viewport_dialog_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/theme/theme.dart';

/// Shared title row for player-style modal dialogs.
class PlayerDialogHeader extends StatelessWidget {
  /// Creates a [PlayerDialogHeader].
  const new({required this.title, this.subtitle, this.headerBottom, super.key});

  /// Dialog title.
  final String title;

  /// Optional muted line under the title.
  final String? subtitle;

  /// Optional widget pinned under the title row (e.g. a search field).
  final Widget? headerBottom;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final typography = theme.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            // The close button's empty margin hangs past the gutter so that
            // its icon, not its box, lines up with the content below.
            padding: const EdgeInsetsDirectional.only(
              start: TawaqDialogShell.gutter,
              end: TawaqDialogShell.gutter - 9,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: typography.body.lg.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.foreground,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.sm.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                FButton.icon(
                  variant: .ghost,
                  semanticsLabel: context.l10n.close,
                  semanticsTooltip: context.l10n.close,
                  onPress: () => Navigator.of(context).maybePop(),
                  child: Icon(
                    FLucideIcons.x,
                    size: 18,
                    color: colors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
          if (headerBottom != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TawaqDialogShell.gutter,
                AppSpacing.md,
                TawaqDialogShell.gutter,
                0,
              ),
              child: headerBottom,
            ),
        ],
      ),
    );
  }
}

/// Shared chrome for modal dialogs: a themed card with a title row, a close
/// button, and a body whose edges line up with the title.
///
/// Pulls every color from the active [FThemeData] so it adapts to light and
/// dark themes. [width] is a *preferred* width — the shell clamps to the
/// viewport via [dialogConstraints].
class TawaqDialogShell extends StatelessWidget {
  /// Creates a [TawaqDialogShell].
  const new({
    required this.title,
    required this.child,
    this.subtitle,
    this.headerBottom,
    this.action,
    this.padding = const EdgeInsets.fromLTRB(gutter, 0, gutter, gutter),
    this.width = 520,
    this.maxHeight,
    this.scrollableBody = false,
    super.key,
  });

  /// Space between the dialog's edge and its content on both sides.
  static const double gutter = AppSpacing.xl;

  /// Dialog title.
  final String title;

  /// Optional muted line under the title.
  final String? subtitle;

  /// Body content.
  final Widget child;

  /// Optional widget pinned under the title row (e.g. a search field).
  final Widget? headerBottom;

  /// Optional main action, pinned below the body at the reading end.
  final Widget? action;

  /// Space around [child].
  final EdgeInsetsGeometry padding;

  /// Preferred dialog width; clamped to the viewport.
  final double width;

  /// Optional max height; the [child] scrolls within it when [scrollableBody].
  final double? maxHeight;

  /// Whether the body should scroll inside [maxHeight].
  final bool scrollableBody;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;

    final constraints = dialogConstraints(
      context,
      preferredWidth: width,
      preferredHeight: maxHeight,
      minWidth: 320,
    );

    final header = PlayerDialogHeader(
      title: title,
      subtitle: subtitle,
      headerBottom: headerBottom,
    );

    final padded = Padding(padding: padding, child: child);
    final body = scrollableBody
        ? Flexible(child: SingleChildScrollView(child: padded))
        : padded;

    return Center(
      child: ConstrainedBox(
        constraints: constraints,
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: colors.card,
            border: Border.all(color: theme.surfaces.hairline),
            borderRadius: theme.radii.xl,
          ),
          clipBehavior: Clip.antiAlias,
          child: DesktopSelectionArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                header,
                body,
                if (action != null) ...[
                  Container(height: 1, color: theme.surfaces.hairline),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: gutter,
                      vertical: AppSpacing.lg,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      heightFactor: 1,
                      child: NonSelectable(child: action!),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One pickable line in a dialog, with its text on the dialog's gutter.
///
/// The hover surface reaches [inset] past the text, so the list around it uses
/// that much less padding than [TawaqDialogShell.gutter].
class DialogOption extends StatelessWidget {
  /// Creates a [DialogOption].
  const new({
    required this.label,
    required this.selected,
    required this.onPress,
    super.key,
  });

  /// Space between the hover surface's edge and the text.
  static const double inset = AppSpacing.md;

  /// Visible and announced name.
  final String label;

  /// Whether this is the current choice.
  final bool selected;

  /// Called when the option is picked.
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    return FTappable(
      selected: selected,
      semanticsLabel: label,
      excludeSemantics: true,
      onPress: onPress,
      builder: (context, states, _) => FFocusedOutline(
        focused: states.contains(FTappableVariant.primaryFocused),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: inset, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: theme.radii.md,
            color: selected
                ? theme.surfaces.selected
                : states.contains(FTappableVariant.hovered)
                ? colors.secondary
                : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.typography.body.md.copyWith(
                    fontWeight: selected ? FontWeight.w600 : null,
                  ),
                ),
              ),
              if (selected)
                Icon(FLucideIcons.check, size: 16, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Standard Forui 0.24+ dialog body: title, body, trailing action row.
///
/// Use inside [FDialog.builder] after the built-in content layout was removed.
class ForuiDialogLayout extends StatelessWidget {
  /// Creates a [ForuiDialogLayout].
  const new({
    required this.style,
    required this.title,
    required this.body,
    required this.actions,
    this.expandActions = false,
    super.key,
  });

  /// Resolved dialog style from [FDialog.builder].
  final FDialogStyle style;

  /// Dialog title (styled with [FDialogStyle.titleTextStyle]).
  final Widget title;

  /// Dialog body (styled with [FDialogStyle.bodyTextStyle]).
  final Widget body;

  /// Action buttons shown in a trailing row.
  final List<Widget> actions;

  /// When true, each action is [Expanded] (touch-friendly full-width row).
  final bool expandActions;

  @override
  Widget build(BuildContext context) {
    final touch = context.platformVariant.touch;
    final titleBottom = touch ? 10.0 : 8.0;
    // A small window needs the room for its content.
    final narrow = MediaQuery.sizeOf(context).width < 480;
    final bodyBottom = narrow ? 16.0 : 20.0;
    final actionSpacing = touch ? 10.0 : 8.0;

    return Padding(
      padding: narrow
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 14)
          : const EdgeInsets.symmetric(
              horizontal: TawaqDialogShell.gutter,
              vertical: 20,
            ),
      child: DesktopSelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.only(bottom: titleBottom),
              child: DefaultTextStyle.merge(
                style: style.titleTextStyle,
                child: title,
              ),
            ),
            Flexible(
              child: Padding(
                padding: EdgeInsets.only(bottom: bodyBottom),
                child: DefaultTextStyle.merge(
                  style: style.bodyTextStyle,
                  child: body,
                ),
              ),
            ),
            NonSelectable(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: actionSpacing,
                children: expandActions || touch
                    ? [for (final action in actions) Expanded(child: action)]
                    : actions,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
