import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/viewport_dialog_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/feature/prayer/domain/reminders/reminder_settings.dart';
import 'package:tawaq/feature/prayer/presentation/localized_digits.dart';
import 'package:tawaq/feature/prayer/presentation/provider/reminder_settings_provider.dart';
import 'package:tawaq/feature/settings/presentation/widgets/settings_section.dart';
import 'package:tawaq/theme/theme.dart';

/// Quiet reminders: before the adhan, adhkar, al-Kahf and fasting days.
class ReminderSettingsSection extends ConsumerWidget {
  /// Creates the section.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isDesktopPlatform) return const SizedBox.shrink();
    final l10n = context.l10n;
    final saved = ref.watch(reminderSettingsProvider).value;
    final settings = saved ?? ReminderSettings.defaults();
    final change = ref.read(reminderSettingsProvider.notifier).change;
    String number(int value) => localizeDigits('$value', l10n.localeName);

    Widget toggle({
      required String label,
      required String description,
      required bool value,
      required ReminderSettings Function(ReminderSettings, bool) set,
    }) => NonSelectable(
      child: FSwitch(
        enabled: saved != null,
        value: value,
        onChange: (on) => change((s) => set(s, on)),
        label: Text(label),
        description: Text(description),
      ),
    );

    return SettingsSection(
      title: l10n.reminderSectionTitle,
      subtitle: l10n.reminderSectionSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          SettingsGroup(
            title: l10n.reminderBeforeAdhan,
            child: FSelect<int>(
              enabled: saved != null,
              contentConstraints: selectPopoverPortalConstraints(context),
              control: .lifted(
                value: settings.beforeAdhanMinutes,
                onChange: (value) {
                  if (value == null) return;
                  change((s) => s.copyWith(beforeAdhanMinutes: value));
                },
              ),
              items: {
                for (final minutes in kBeforeAdhanChoices)
                  minutes == 0
                          ? l10n.reminderOff
                          : l10n.reminderMinutesBefore(
                              minutes,
                              number(minutes),
                            ):
                      minutes,
              },
            ),
          ),
          const FDivider(),
          toggle(
            label: l10n.reminderMorningAdhkar,
            description: l10n.reminderMorningAdhkarHint(number(30)),
            value: settings.morningAdhkar,
            set: (s, on) => s.copyWith(morningAdhkar: on),
          ),
          toggle(
            label: l10n.reminderEveningAdhkar,
            description: l10n.reminderEveningAdhkarHint(number(30)),
            value: settings.eveningAdhkar,
            set: (s, on) => s.copyWith(eveningAdhkar: on),
          ),
          toggle(
            label: l10n.reminderKahf,
            description: l10n.reminderKahfHint(number(30), number(6470)),
            value: settings.fridayKahf,
            set: (s, on) => s.copyWith(fridayKahf: on),
          ),
          const FDivider(),
          SettingsGroup(
            title: l10n.reminderFastingGroup,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                toggle(
                  label: l10n.reminderFastMondayThursday,
                  description: l10n.hadithAbuDawud(number(2436)),
                  value: settings.fastMondayThursday,
                  set: (s, on) => s.copyWith(fastMondayThursday: on),
                ),
                toggle(
                  label: l10n.reminderFastWhiteDays,
                  description: l10n.hadithAbuDawud(number(2449)),
                  value: settings.fastWhiteDays,
                  set: (s, on) => s.copyWith(fastWhiteDays: on),
                ),
                toggle(
                  label: l10n.reminderFastAshuraDays,
                  description:
                      '${l10n.hadithMuslim(number(1162))} · '
                      '${l10n.hadithMuslim(number(1134))}',
                  value: settings.fastAshura,
                  set: (s, on) => s.copyWith(fastAshura: on),
                ),
                toggle(
                  label: l10n.reminderFastArafah,
                  description: l10n.hadithMuslim(number(1162)),
                  value: settings.fastArafah,
                  set: (s, on) => s.copyWith(fastArafah: on),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
