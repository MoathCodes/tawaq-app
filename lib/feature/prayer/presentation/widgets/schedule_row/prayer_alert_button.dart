import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:tawaq/feature/prayer/domain/models/adhan_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_kind.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_schedule_row.dart';
import 'package:tawaq/feature/prayer/presentation/provider/adhan_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/schedule_alert_picker.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/schedule_prayer_row.dart';

/// Shows and changes how the adhan or iqamah of [row] is announced.
///
/// Renders nothing where the app cannot raise alerts.
class PrayerAlertButton extends ConsumerWidget {
  /// Creates the button.
  const new({required this.row, required this.kind, super.key});

  /// The prayer the alert belongs to.
  final PrayerScheduleRow row;

  /// Adhan or iqamah.
  final PrayerAlertKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isDesktopPlatform) return const SizedBox.shrink();
    final l10n = context.l10n;
    final settings = ref.watch(adhanSettingsProvider).value;
    final name = schedulePrayerName(row, l10n);
    return ScheduleAlertPicker.obligatory(
      mode: settings == null
          ? ScheduleAlertMode.off
          : adhanSettingsModeFor(settings, kind, row.prayer),
      eventLabel: switch (kind) {
        PrayerAlertKind.iqamah => l10n.scheduleAlertEventIqamah(name),
        _ => l10n.scheduleAlertEventAdhan(name),
      },
      alertKind: kind,
      hasSettings: settings != null,
      onChanged: settings == null
          ? null
          : (next) => ref
                .read(adhanSettingsProvider.notifier)
                .setAlertMode(kind, row.prayer, next),
    );
  }
}
