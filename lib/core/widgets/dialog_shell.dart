import 'dart:ui' show SemanticsRole;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/viewport_dialog_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: typography.body.lg.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.foreground,
                        ),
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
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.sm.copyWith(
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
    final body = Flexible(
      child: scrollableBody
          ? ScrollEdgeFade(
              color: context.theme.colors.card,
              child: SingleChildScrollView(child: padded),
            )
          : padded,
    );

    return Center(
      child: Semantics(
        role: SemanticsRole.dialog,
        scopesRoute: true,
        explicitChildNodes: true,
        namesRoute: true,
        label: title,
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

/// Opens [builder]'s [TawaqDialogShell] over the whole window.
///
/// Every dialog comes this way, so they share one backdrop, one entrance and
/// the app's own colours, also over a page that has the sky's.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final still = reduceMotion(context);
  final app = Navigator.of(context, rootNavigator: true).context;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: context.l10n.close,
    barrierColor: kDialogBackdrop,
    transitionDuration: still
        ? Duration.zero
        : const Duration(milliseconds: 160),
    pageBuilder: (context, _, _) => FTheme(
      data: FTheme.of(app),
      motion: const FThemeMotion(duration: Duration.zero),
      child: _AboveKeyboard(child: Builder(builder: builder)),
    ),
    transitionBuilder: dialogTransition,
  );
}

/// What lies between a dialog and the page.
const kDialogBackdrop = Color(0x73000000);

/// How a dialog comes and goes.
Widget dialogTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> _,
  Widget child,
) {
  final eased = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  return FadeTransition(
    opacity: eased,
    child: ScaleTransition(
      scale: Tween<double>(begin: 0.97, end: 1).animate(eased),
      child: child,
    ),
  );
}

/// Asks before something that cannot be taken back. True when it may go on.
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String action,
  String? body,
  String? cancel,
}) async =>
    await showAppDialog<bool>(
      context: context,
      builder: (context) => TawaqDialogShell(
        title: title,
        width: 440,
        scrollableBody: true,
        padding: EdgeInsets.fromLTRB(
          TawaqDialogShell.gutter,
          0,
          TawaqDialogShell.gutter,
          body == null ? 0 : TawaqDialogShell.gutter,
        ),
        action: DialogActions([
          FButton(
            variant: .outline,
            mainAxisSize: MainAxisSize.min,
            autofocus: true,
            onPress: () => Navigator.of(context).pop(false),
            child: Text(cancel ?? context.l10n.cancel),
          ),
          FButton(
            variant: .destructive,
            mainAxisSize: MainAxisSize.min,
            onPress: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ]),
        child: body == null
            ? const SizedBox.shrink()
            : Text(
                body,
                style: context.theme.typography.body.md.copyWith(
                  color: context.theme.colors.mutedForeground,
                  height: 1.5,
                ),
              ),
      ),
    ) ??
    false;

/// A dialog's buttons at the reading end, the main one last.
class DialogActions extends StatelessWidget {
  /// Creates [DialogActions].
  const new(this.children, {super.key});

  /// The buttons.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.end,
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.sm,
    children: children,
  );
}

/// Gives [child] the part of the screen that a phone's keyboard leaves free,
/// both as its room and as the screen size it measures itself against.
class _AboveKeyboard extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets;
    return Padding(
      padding: keyboard,
      child: MediaQuery(
        data: media
            .removeViewInsets(
              removeLeft: true,
              removeTop: true,
              removeRight: true,
              removeBottom: true,
            )
            .copyWith(size: keyboard.deflateSize(media.size)),
        child: SafeArea(child: child),
      ),
    );
  }
}
