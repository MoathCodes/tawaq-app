import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/accordion_chevron.dart';
import 'package:tawaq/core/widgets/built_once_open.dart';
import 'package:tawaq/core/widgets/flush_switch.dart';
import 'package:tawaq/core/widgets/settings_rows.dart';
import 'package:tawaq/feature/settings/presentation/widgets/settings_semantics.dart';
import 'package:tawaq/theme/theme.dart';

export 'package:tawaq/core/widgets/settings_rows.dart';

/// Whether a settings block includes its [SettingsSection] heading.
enum SettingsChrome {
  /// Title and subtitle above the content ([SettingsSection]).
  section,

  /// Content only, for onboarding.
  none,
}

/// Heading above one settings surface.
///
/// The [child] draws its own surface, normally [SettingsRows].
class SettingsSection extends StatelessWidget {
  /// Creates a new [SettingsSection] instance.
  const new({
    required this.child,
    required this.title,
    this.subtitle,
    super.key,
    this.suffix,
  });

  /// The title of the section.
  final String title;

  /// What a reader needs to know before changing the section, if anything.
  final String? subtitle;

  /// Optional action aligned with the heading.
  final Widget? suffix;

  /// The settings surface.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Row(
          spacing: AppSpacing.md,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  SettingsSemantics.sectionHeader(
                    label: title,
                    child: Text(
                      title,
                      style: theme.typography.body.lg.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (subtitle case final subtitle?)
                    Text(
                      subtitle,
                      style: theme.typography.body.sm.copyWith(
                        color: theme.colors.mutedForeground,
                      ),
                    ),
                ],
              ),
            ),
            ?suffix,
          ],
        ),
        child,
      ],
    );
  }
}

/// On/off setting: the name leads, the switch sits at the far edge, and a
/// click anywhere on the row toggles it.
class SettingsSwitch extends StatelessWidget {
  /// Creates a [SettingsSwitch].
  const new({
    required this.label,
    required this.value,
    required this.onChange,
    this.description,
    this.enabled = true,
    super.key,
  });

  /// Setting name.
  final String label;

  /// Optional supporting line.
  final String? description;

  /// Whether the setting is on.
  final bool value;

  /// Whether the setting can be changed.
  final bool enabled;

  /// Called with the new state.
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return FlushSwitch(
      enabled: enabled,
      value: value,
      onChange: onChange,
      label: Text(
        label,
        style: theme.typography.body.md.copyWith(fontWeight: FontWeight.w500),
      ),
      description: description == null
          ? null
          : Text(
              description!,
              style: theme.typography.body.sm.copyWith(
                color: theme.colors.mutedForeground,
              ),
            ),
    );
  }
}

/// A collapsible row inside [SettingsRows], sized like its sibling rows.
class SettingsExpandableRow extends StatelessWidget {
  /// Creates a [SettingsExpandableRow].
  const new({
    required this.title,
    required this.expanded,
    required this.onExpandedChange,
    required this.child,
    super.key,
  });

  /// Row name.
  final String title;

  /// Whether [child] is visible.
  final bool expanded;

  /// Called when the row is opened or closed.
  final ValueChanged<bool> onExpandedChange;

  /// Settings revealed below the name.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return FAccordion(
      control: .lifted(
        expanded: (_) => expanded,
        onChange: (_, value) => onExpandedChange(value),
      ),
      style: .delta(
        titlePadding: const .value(EdgeInsets.symmetric(vertical: 6)),
        childPadding: const .value(EdgeInsets.only(top: AppSpacing.md)),
        titleTextStyle: FVariants.all(
          theme.typography.body.md.copyWith(
            color: theme.colors.foreground,
            fontWeight: FontWeight.w500,
          ),
        ),
        dividerStyle: const .delta(
          color: Colors.transparent,
          padding: .value(EdgeInsets.zero),
        ),
      ),
      children: [
        FAccordionItem(
          title: Text(title),
          icon: AccordionChevron(titleStyle: theme.typography.body.md),
          child: BuiltOnceOpen(open: expanded, child: child),
        ),
      ],
    );
  }
}

/// Labeled sub-block inside a settings surface. Heading only, no card.
class SettingsGroup extends StatelessWidget {
  /// Creates a [SettingsGroup].
  const new({
    required this.child,
    this.title,
    this.subtitle,
    this.trailing,
    super.key,
  });

  /// Optional group heading.
  final String? title;

  /// Optional helper text below the heading.
  final String? subtitle;

  /// Optional widget aligned with the heading (e.g. save action).
  final Widget? trailing;

  /// Group content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);
    final colors = theme.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        if (title != null)
          Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: SettingsSemantics.sectionHeader(
                  label: title!,
                  child: Text(
                    title!,
                    style: theme.typography.body.md.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: theme.typography.body.sm.copyWith(
              color: colors.mutedForeground,
            ),
          ),
        child,
      ],
    );
  }
}
