import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/responsive.dart';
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

/// Compact grouped strip for Sunnah-related times above the daily schedule.
class SunnahTimesCard extends ConsumerWidget {
  /// Creates a [SunnahTimesCard].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the value-equal labels record (not the 1 Hz snapshot) so the card
    // rebuilds only when a displayed time actually changes.
    final labels = ref.watch(sunnahTimeLabelsProvider);
    if (labels == null) return const SizedBox.shrink();

    final theme = FTheme.of(context);
    final colors = theme.colors;
    final l10n = context.l10n;

    final entries = <({Prayer prayer, String timeLabel})>[
      (prayer: Prayer.sunrise, timeLabel: labels.sunrise),
      (prayer: Prayer.fajrAfter, timeLabel: labels.fajrAfter),
      (prayer: Prayer.ishaBefore, timeLabel: labels.ishaBefore),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.sunnahTimes,
            style: theme.typography.body.lg.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: theme.radii.lg,
            border: Border.all(color: theme.surfaces.hairline),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final columns = isContainerAtLeast(
                context,
                constraints,
                FBreakpoint.sm,
              );
              final cells = [
                for (final entry in entries)
                  _SunnahStripCell(
                    prayer: entry.prayer,
                    timeLabel: entry.timeLabel,
                    colors: colors,
                    theme: theme,
                    layout: columns
                        ? _SunnahCellLayout.compact
                        : _SunnahCellLayout.row,
                  ),
              ];
              return columns
                  ? Row(
                      spacing: AppSpacing.lg,
                      children: [
                        for (final cell in cells) Expanded(child: cell),
                      ],
                    )
                  : Column(spacing: AppSpacing.md, children: cells);
            },
          ),
        ),
      ],
    );
  }
}

enum _SunnahCellLayout { row, compact }

class _SunnahStripCell extends ConsumerWidget {
  const new({
    required this.prayer,
    required this.timeLabel,
    required this.colors,
    required this.theme,
    required this.layout,
  });

  final Prayer prayer;
  final String timeLabel;
  final FColors colors;
  final FThemeData theme;
  final _SunnahCellLayout layout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // Project to the rendered mode + availability so this cell rebuilds only
    // when its own sunnah alert setting changes, not on any settings edit.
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
    final prayerName = prayer.getLocaleName(l10n);

    final icon = ExcludeSemantics(
      child: Icon(prayer.icon, size: 18, color: colors.mutedForeground),
    );

    final name = Text(
      prayerName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.typography.body.xs.copyWith(
        color: colors.mutedForeground,
        height: 1.3,
      ),
    );

    final time = Text(
      timeLabel,
      maxLines: 1,
      style: theme.typography.body.sm.copyWith(
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
        height: 1.3,
      ),
    );

    final alert = isDesktopPlatform
        ? ScheduleAlertPicker.sunnah(
            mode: mode,
            eventLabel: l10n.scheduleAlertEventSunnah(prayerName),
            hasSettings: hasSettings,
            onChanged: !hasSettings
                ? null
                : (next) => ref
                      .read(adhanSettingsProvider.notifier)
                      .setAlertMode(PrayerAlertKind.sunnah, prayer, next),
          )
        : null;

    final content = switch (layout) {
      _SunnahCellLayout.row => Row(
        children: [
          icon,
          const SizedBox(width: AppSpacing.md),
          Expanded(child: name),
          const SizedBox(width: AppSpacing.md),
          time,
          ?alert,
        ],
      ),
      _SunnahCellLayout.compact => Row(
        children: [
          icon,
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [name, time],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          ?alert,
        ],
      ),
    };

    return Semantics(
      label: PrayerSemantics.sunnahTimeRow(
        prayerName: prayerName,
        time: timeLabel,
      ),
      excludeSemantics: true,
      child: content,
    );
  }
}
