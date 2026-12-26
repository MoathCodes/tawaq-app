import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/custom_cards.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/theme/theme.dart';

const _kMaxAlertWidth = 420.0;

/// Soft prompt for the setting that prayer times are still missing.
///
/// Opens that setting without changing first-run completion.
class PrayerSetupAlert extends StatelessWidget {
  /// Creates [PrayerSetupAlert].
  const new({required this.step, required this.onOpenSettings, super.key});

  /// The missing setting.
  final PrayerSetupStep step;

  /// Opens the settings destination supplied by app composition.
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final (icon, title, subtitle) = switch (step) {
      PrayerSetupStep.location => (
        FLucideIcons.mapPin,
        l10n.prayerLocationRequiredTitle,
        l10n.prayerLocationRequiredSubtitle,
      ),
      PrayerSetupStep.method => (
        FLucideIcons.clock,
        l10n.prayerMethodRequiredTitle,
        l10n.prayerMethodRequiredSubtitle,
      ),
    };

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _kMaxAlertWidth),
      child: StaticCard(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.lg,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.md,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 20, color: colors.primary),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xs,
                    children: [
                      Text(
                        title,
                        style: theme.typography.body.md.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.foreground,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: theme.typography.body.sm.copyWith(
                          color: colors.mutedForeground,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            FButton(
              mainAxisSize: MainAxisSize.min,
              onPress: onOpenSettings,
              prefix: Icon(icon, size: 16),
              child: Text(l10n.onboardingOpenSetupAction),
            ),
          ],
        ),
      ),
    );
  }
}
