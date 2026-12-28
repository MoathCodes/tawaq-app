import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/feature/prayer/domain/models/adhan_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_kind.dart';
import 'package:tawaq/feature/prayer/presentation/models/prayer_images.dart';
import 'package:tawaq/feature/prayer/presentation/provider/adhan_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_semantics.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/schedule_alert_picker.dart';
import 'package:tawaq/theme/theme.dart';

/// Sunrise, midnight and the last third of the night, closing the day's card.
class SunnahTimesRow extends ConsumerWidget {
  /// Creates a [SunnahTimesRow].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the value-equal labels record (not the 1 Hz snapshot) so the row
    // rebuilds only when a displayed time actually changes.
    final labels = ref.watch(sunnahTimeLabelsProvider);
    if (labels == null) return const SizedBox.shrink();
    final theme = context.theme;
    final scale = (theme.typography.body.sm.fontSize ?? 14) / 14;
    final times = [
      (Prayer.sunrise, labels.sunrise),
      (Prayer.fajrAfter, labels.fajrAfter),
      (Prayer.ishaBefore, labels.ishaBefore),
    ];

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: context.l10n.sunnahTimes,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: theme.surfaces.hairline)),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.sm,
            AppSpacing.xs,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final beside = constraints.maxWidth >= 640 * scale;
              final cells = [
                for (final (prayer, time) in times)
                  _SunnahTime(
                    prayer: prayer,
                    time: time,
                    timeBelow: beside && constraints.maxWidth < 840 * scale,
                  ),
              ];
              return beside
                  ? Row(
                      spacing: AppSpacing.lg,
                      children: [
                        for (final cell in cells) Expanded(child: cell),
                      ],
                    )
                  : Column(children: cells);
            },
          ),
        ),
      ),
    );
  }
}

class _SunnahTime extends ConsumerWidget {
  const new({
    required this.prayer,
    required this.time,
    required this.timeBelow,
  });

  final Prayer prayer;
  final String time;

  /// Whether the time goes under the name, for want of width.
  final bool timeBelow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    // Project to the rendered mode + availability so this cell rebuilds only
    // when its own alert setting changes, not on any settings edit.
    final (mode, hasSettings) = ref.watch(
      adhanSettingsProvider.select((s) {
        final settings = s.value;
        return (
          settings == null
              ? ScheduleAlertMode.off
              : adhanSettingsModeFor(settings, PrayerAlertKind.sunnah, prayer),
          settings != null,
        );
      }),
    );
    final name = prayer.getLocaleName(l10n);
    final nameText = Text(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.typography.body.sm.copyWith(color: colors.mutedForeground),
    );
    final timeText = Text(
      time,
      maxLines: 1,
      style: theme.typography.body.sm.copyWith(
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );

    return Row(
      children: [
        Expanded(
          child: Semantics(
            label: PrayerSemantics.sunnahTimeRow(prayerName: name, time: time),
            excludeSemantics: true,
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                Icon(prayer.icon, size: 16, color: colors.mutedForeground),
                Expanded(
                  child: Flex(
                    direction: timeBelow ? Axis.vertical : Axis.horizontal,
                    crossAxisAlignment: timeBelow
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.center,
                    mainAxisSize: timeBelow
                        ? MainAxisSize.min
                        : MainAxisSize.max,
                    children: [
                      if (timeBelow) nameText else Expanded(child: nameText),
                      timeText,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        if (isDesktopPlatform)
          ScheduleAlertPicker.sunnah(
            mode: mode,
            eventLabel: l10n.scheduleAlertEventSunnah(name),
            hasSettings: hasSettings,
            onChanged: !hasSettings
                ? null
                : (next) => ref
                      .read(adhanSettingsProvider.notifier)
                      .setAlertMode(PrayerAlertKind.sunnah, prayer, next),
          ),
      ],
    );
  }
}
