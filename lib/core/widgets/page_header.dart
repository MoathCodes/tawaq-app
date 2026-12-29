import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/merged_action_semantics.dart';
import 'package:tawaq/theme/theme.dart';

/// The title row every page starts with: a way back, a name, its actions.
class PageHeader extends HookWidget {
  /// Creates a [PageHeader].
  const new({
    required this.title,
    this.subtitle,
    this.path,
    this.onBack,
    this.trailing,
    this.search,
    super.key,
  }) : _section = false;

  /// Creates the heading of a part of a page.
  const new section({
    required this.title,
    this.trailing,
    this.search,
    super.key,
  }) : subtitle = null,
       path = null,
       onBack = null,
       _section = true;

  /// Below this a search box takes a row of its own.
  static const _searchBeside = 560.0;

  /// Name of the page.
  final String title;

  /// Optional few words after the title.
  final Widget? subtitle;

  /// The pages above this one, before its title.
  final Widget? path;

  /// Returns to the page this one was opened from.
  final VoidCallback? onBack;

  /// Actions at the end of the row.
  final Widget? trailing;

  /// A search box over the page's list.
  final Widget? search;

  final bool _section;

  @override
  Widget build(BuildContext context) {
    // The box keeps its text and the keyboard when it moves between rows.
    final box = useMemoized(GlobalKey.new);
    if (this.search == null) return _row(context);
    final search = KeyedSubtree(key: box, child: this.search!);
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= _searchBeside
          ? _row(context, search: SizedBox(width: 280, child: search))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [_row(context), search],
            ),
    );
  }

  Widget _row(BuildContext context, {Widget? search}) {
    final theme = context.theme;
    return ConstrainedBox(
      // The same height with or without buttons, so titles never jump.
      constraints: BoxConstraints(minHeight: _section ? 32 : 40),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          if (onBack case final onBack?) PageBackButton(onPress: onBack),
          Expanded(
            // On one line, so the title stands at the same height on every
            // page. Only a narrow window puts the second part below it.
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.md,
              children: [
                if (path case final path?)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.md,
                    children: [
                      Flexible(
                        child: DefaultTextStyle.merge(
                          style: theme.typography.body.sm.copyWith(
                            color: theme.colors.mutedForeground,
                          ),
                          child: path,
                        ),
                      ),
                      Icon(
                        FLucideIcons.chevronRight,
                        size: 14,
                        color: theme.colors.mutedForeground,
                      ),
                    ],
                  ),
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style:
                        (_section
                                ? theme.typography.body.lg
                                : theme.typography.body.xl)
                            .copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                if (subtitle case final subtitle?)
                  DefaultTextStyle.merge(
                    style: theme.typography.body.sm.copyWith(
                      color: theme.colors.mutedForeground,
                    ),
                    child: subtitle,
                  ),
              ],
            ),
          ),
          ?trailing,
          ?search,
        ],
      ),
    );
  }
}

/// The way back to the page this one was opened from. Escape does the same.
class PageBackButton extends StatelessWidget {
  /// Creates a [PageBackButton].
  const new({required this.onPress, super.key});

  /// Goes back.
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => MergedActionSemantics(
    label: context.l10n.back,
    child: AppTooltip(
      tipBuilder: (_, _) => Text('${context.l10n.back} (Esc)'),
      child: FButton.icon(
        variant: .ghost,
        onPress: onPress,
        // The icon mirrors itself in right-to-left layouts.
        child: const Icon(FLucideIcons.arrowLeft),
      ),
    ),
  );
}
