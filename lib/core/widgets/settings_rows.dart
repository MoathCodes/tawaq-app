import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/theme/theme.dart';

/// Paper surface that holds related settings, one per row.
class SettingsRows extends StatelessWidget {
  /// Creates a [SettingsRows].
  const new({required this.children, super.key});

  /// Rows, separated by hairlines.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colors.card,
        borderRadius: theme.radii.lg,
        border: Border.all(color: theme.surfaces.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, row) in children.indexed) ...[
            if (index > 0)
              Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                color: theme.surfaces.hairline,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: row,
            ),
          ],
        ],
      ),
    );
  }
}

/// A named setting with its control beside it, or below it when narrow.
class SettingsRow extends StatelessWidget {
  /// Creates a [SettingsRow].
  const new({
    required this.title,
    required this.control,
    this.subtitle,
    this.stacked = false,
    this.shrinkControl = false,
    super.key,
  });

  /// Setting name.
  final String title;

  /// Optional supporting line.
  final String? subtitle;

  /// Control that changes the setting.
  final Widget control;

  /// Always gives [control] the full width below the name.
  final bool stacked;

  /// Keeps a small [control], such as one button, at its own width.
  final bool shrinkControl;

  static const _stackBelow = 560.0;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          title,
          style: theme.typography.body.md.copyWith(fontWeight: FontWeight.w500),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: theme.typography.body.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
      ],
    );

    if (shrinkControl) {
      return Row(
        spacing: AppSpacing.lg,
        children: [
          Expanded(child: name),
          control,
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (stacked || constraints.maxWidth < _stackBelow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [name, control],
          );
        }
        return Row(
          spacing: AppSpacing.lg,
          children: [
            Expanded(flex: 4, child: name),
            Expanded(flex: 5, child: control),
          ],
        );
      },
    );
  }
}
