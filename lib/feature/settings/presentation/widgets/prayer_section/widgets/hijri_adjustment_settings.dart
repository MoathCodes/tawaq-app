import 'package:adhan_dart/adhan_dart.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/hijri_format.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/numeric_step_button.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_calendar_labels.dart';
import 'package:tawaq/feature/prayer/presentation/provider/hijri_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/widgets/settings_section.dart';
import 'package:tawaq/theme/theme.dart';

/// Moves the Hijri date to match local moon sighting.
class HijriAdjustmentSettings extends ConsumerWidget {
  /// Creates [HijriAdjustmentSettings].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;
    final enabled = ref.watch(prayerSettingsProvider.select((s) => s.hasValue));
    final usesUmmAlQura = ref.watch(
      prayerSettingsProvider.select((s) => s.value?.method is UmmAlQura),
    );
    final days = ref.watch(hijriAdjustmentDaysProvider);
    final today = ref.watch(hijriClockProvider);
    final muted = theme.typography.body.sm.copyWith(
      color: theme.colors.mutedForeground,
    );

    Widget step(IconData icon, String label, int by) {
      final next = days + by;
      return NumericStepButton(
        icon: icon,
        label: label,
        enabled: enabled && next.abs() <= kMaxHijriAdjustmentDays,
        onPress: () =>
            ref.read(prayerSettingsProvider.notifier).setHijriAdjustment(next),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        SettingsRow(
          title: l10n.hijriAdjustmentTitle,
          subtitle: l10n.hijriAdjustmentSubtitle,
          shrinkControl: true,
          control: NonSelectable(
            child: StepperFrame(
              children: [
                step(FLucideIcons.minus, l10n.hijriAdjustmentDecrease, -1),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 112),
                  child: Text(
                    hijriAdjustmentLabel(l10n, days),
                    key: const ValueKey('hijri-adjustment-value'),
                    textAlign: TextAlign.center,
                    style: theme.typography.body.sm.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                step(FLucideIcons.plus, l10n.hijriAdjustmentIncrease, 1),
              ],
            ),
          ),
        ),
        // Shows the effect right away. Empty until a location is set.
        if (today.isNotEmpty)
          Text(l10n.hijriAdjustmentToday(today), style: muted),
        if (usesUmmAlQura) Text(l10n.hijriAdjustmentIshaNote, style: muted),
      ],
    );
  }
}
