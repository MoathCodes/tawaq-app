import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/theme.dart';

/// Shared category row content: title, meta, optional trailing widget.
class FortressCategoryRow extends StatelessWidget {
  /// Creates a category row.
  const new({
    required this.category,
    required this.l10n,
    this.compact = false,
    this.selected = false,
    this.trailing,
    super.key,
  });

  final FortressCategory category;
  final AppLocalizations l10n;
  final bool compact;
  final bool selected;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                category.title,
                style: theme.typography.body.md.copyWith(
                  fontWeight: FontWeight.w600,
                  color: selected ? colors.primary : colors.foreground,
                ),
                maxLines: compact ? 2 : null,
                overflow: compact ? TextOverflow.ellipsis : null,
              ),
              const SizedBox(height: 2),
              Text(
                '${fortressRecurrenceLabel(category.recurrence, l10n)} · '
                '${localizedDigits(l10n, l10n.fortressSupplicationCount(category.supplicationCount))}',
                style: theme.typography.body.xs.copyWith(
                  color: colors.mutedForeground,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.sm),
          trailing!,
        ],
      ],
    );
  }
}
