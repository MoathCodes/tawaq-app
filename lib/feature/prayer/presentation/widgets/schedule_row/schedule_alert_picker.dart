import 'dart:async';

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/mouse_click.dart';
import 'package:tawaq/core/widgets/popover_focus.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_kind.dart';
import 'package:tawaq/feature/prayer/domain/models/schedule_alert_mode.dart';
import 'package:tawaq/l10n/app_localizations.dart';

export 'package:tawaq/feature/prayer/domain/models/schedule_alert_mode.dart';

/// Visual + label metadata for [ScheduleAlertMode].
extension ScheduleAlertModeUi on ScheduleAlertMode {
  /// Lucide icon for this mode.
  IconData get icon => switch (this) {
    ScheduleAlertMode.off => FLucideIcons.bellOff,
    ScheduleAlertMode.sound => FLucideIcons.volume2,
    ScheduleAlertMode.notifyOnly => FLucideIcons.bell,
  };

  /// Short label for compact UI.
  String label(AppLocalizations l10n, {PrayerAlertKind? alertKind}) =>
      switch (this) {
        ScheduleAlertMode.off => l10n.scheduleAlertOff,
        ScheduleAlertMode.sound => switch (alertKind) {
          PrayerAlertKind.iqamah => l10n.scheduleAlertIqamahSound,
          _ => l10n.scheduleAlertSound,
        },
        ScheduleAlertMode.notifyOnly => l10n.scheduleAlertNotify,
      };

  /// Longer hint for the picker popover.
  String hint(AppLocalizations l10n, {PrayerAlertKind? alertKind}) =>
      switch (this) {
        ScheduleAlertMode.off => l10n.scheduleAlertOffHint,
        ScheduleAlertMode.sound => switch (alertKind) {
          PrayerAlertKind.iqamah => l10n.scheduleAlertIqamahSoundHint,
          _ => l10n.scheduleAlertSoundHint,
        },
        ScheduleAlertMode.notifyOnly => l10n.scheduleAlertNotifyHint,
      };
}

/// Compact alert trigger that opens the choices in a menu.
class ScheduleAlertPicker extends StatelessWidget {
  /// Creates a [ScheduleAlertPicker].
  const new({
    required this.mode,
    required this.modes,
    required this.interactiveModes,
    required this.eventLabel,
    this.alertKind,
    this.onChanged,
    super.key,
  });

  /// Obligatory prayer alert picker (adhan / iqamah).
  factory obligatory({
    required ScheduleAlertMode mode,
    required String eventLabel,
    required PrayerAlertKind alertKind,
    required bool hasSettings,
    ValueChanged<ScheduleAlertMode>? onChanged,
    Key? key,
  }) {
    const modes = [
      ScheduleAlertMode.off,
      ScheduleAlertMode.sound,
      ScheduleAlertMode.notifyOnly,
    ];
    const interactiveModes = {
      ScheduleAlertMode.off,
      ScheduleAlertMode.sound,
      ScheduleAlertMode.notifyOnly,
    };
    return ScheduleAlertPicker(
      key: key,
      mode: mode,
      modes: modes,
      interactiveModes: hasSettings ? interactiveModes : const {},
      eventLabel: eventLabel,
      alertKind: alertKind,
      onChanged: onChanged,
    );
  }

  /// Sunnah time alert picker (notify-only).
  factory sunnah({
    required ScheduleAlertMode mode,
    required String eventLabel,
    required bool hasSettings,
    ValueChanged<ScheduleAlertMode>? onChanged,
    Key? key,
  }) {
    const modes = [ScheduleAlertMode.off, ScheduleAlertMode.notifyOnly];
    const interactiveModes = {
      ScheduleAlertMode.off,
      ScheduleAlertMode.notifyOnly,
    };
    return ScheduleAlertPicker(
      key: key,
      mode: mode,
      modes: modes,
      interactiveModes: hasSettings ? interactiveModes : const {},
      eventLabel: eventLabel,
      alertKind: PrayerAlertKind.sunnah,
      onChanged: onChanged,
    );
  }

  /// Current alert mode.
  final ScheduleAlertMode mode;

  /// Modes shown in the picker (order preserved).
  final List<ScheduleAlertMode> modes;

  /// Modes the user can actually select.
  final Set<ScheduleAlertMode> interactiveModes;

  /// What this picker controls (e.g. "Fajr adhan") for the popover title.
  final String eventLabel;

  /// Alert category — adjusts sound-mode labels for iqamah vs adhan.
  final PrayerAlertKind? alertKind;

  /// Called when an interactive mode is chosen.
  final ValueChanged<ScheduleAlertMode>? onChanged;

  static const _triggerSize = 32.0;

  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);
    final colors = theme.colors;
    final l10n = context.l10n;
    final canPick = onChanged != null && interactiveModes.isNotEmpty;
    final active = mode != ScheduleAlertMode.off;
    final pickerSemanticsLabel =
        '${l10n.scheduleAlertPickerTitle(eventLabel)}, '
        '${mode.label(l10n, alertKind: alertKind)}';
    // Quiet by default: five of these sit in a column beside the times.
    final trigger = SizedBox.square(
      dimension: _triggerSize,
      child: Icon(
        mode.icon,
        size: 16,
        color: active
            ? colors.primary
            : colors.mutedForeground.withValues(alpha: 0.75),
      ),
    );

    if (!canPick) {
      return Semantics(
        label: pickerSemanticsLabel,
        readOnly: true,
        child: trigger,
      );
    }

    return PopoverFocus(
      builder: (focus) => FPopoverMenu(
        focusNode: focus,
        menuAnchor: AlignmentDirectional.topEnd,
        childAnchor: AlignmentDirectional.bottomEnd,
        menuBuilder: (_, popover, _) => [
          FItemGroup(
            children: [
              FItem(
                title: Text(
                  l10n.scheduleAlertPickerTitle(eventLabel),
                  style: theme.typography.body.xs.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
              ),
              for (final option in modes)
                FItem(
                  prefix: Icon(option.icon),
                  title: Text(option.label(l10n, alertKind: alertKind)),
                  subtitle: Text(
                    option.hint(l10n, alertKind: alertKind),
                    maxLines: 2,
                  ),
                  semanticsChecked: option == mode,
                  semanticsInMutuallyExclusiveGroup: true,
                  suffix: option == mode
                      ? const Icon(FLucideIcons.check)
                      : null,
                  enabled: interactiveModes.contains(option),
                  onPress: () {
                    unawaited(popover.hide());
                    if (option != mode) onChanged?.call(option);
                  },
                ),
            ],
          ),
        ],
        builder: (_, popover, child) => MouseClick(
          onClick: () => focus.toggle(popover),
          semanticsLabel: pickerSemanticsLabel,
          child: child!,
        ),
        child: trigger,
      ),
    );
  }
}
