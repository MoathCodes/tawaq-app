import 'dart:math' as math;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_kind.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_schedule_row.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/presentation/next_prayer_copy.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/prayer_alert_button.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/prayer_icon.dart'
    show PrayerIcon;
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/schedule_alert_picker.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_status_chips.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/theme.dart';

/// Returns the localized name for a prayer on the schedule row's calendar day.
///
/// The row date is the selected prayer-calendar date. It must be used instead
/// of the live clock so Dhuhr is named Jumuah only for Friday rows.
String schedulePrayerName(PrayerScheduleRow row, AppLocalizations l10n) {
  return row.prayer.getLocaleName(
    l10n,
    date: row.completionDate ?? row.prayerTime,
  );
}

/// Relative subtitle for a schedule row, e.g. "in 2h 10m" or "1 hour ago".
String _relativeTime({
  required DateTime prayerTime,
  required DateTime now,
  required bool isCurrentPrayer,
  required AppLocalizations l10n,
}) {
  if (isCurrentPrayer) return l10n.currentPrayer;
  if (prayerTime.isAfter(now)) {
    return l10n.durationIn(compactDuration(l10n, prayerTime.difference(now)));
  }
  final elapsed = now.difference(prayerTime);
  return elapsed.inHours > 0
      ? l10n.adhanHoursAgo(elapsed.inHours)
      : l10n.adhanMinsAgo(elapsed.inMinutes);
}

/// A single prayer row in the schedule list with inline status logging.
class SchedulePrayerRow extends ConsumerWidget {
  /// Creates a [SchedulePrayerRow] instance.
  const new({
    required this.row,
    required this.isToday,
    required this.currentPrayer,
    this.compact = false,
    this.rows = const [],
    super.key,
  });

  /// Every row of the list this one is in. The times of all of them take the
  /// same width, so what stands before them starts at one place in every row.
  final List<PrayerScheduleRow> rows;

  /// Whether the window is too short for full-height rows.
  final bool compact;

  /// The prayer schedule row data.
  final PrayerScheduleRow row;

  /// Whether the schedule list is showing today's calendar day.
  final bool isToday;

  /// Current obligatory prayer when [isToday]; otherwise null.
  final Prayer? currentPrayer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final completionDay =
        row.completionDate ??
        DateTime(row.prayerTime.year, row.prayerTime.month, row.prayerTime.day);
    final isActive =
        currentPrayer != null &&
        isScheduleRowCurrent(
          rowPrayer: row.prayer,
          currentPrayer: currentPrayer!,
        );
    // Between two prayers, the highlighted row is the prayer to come.
    final isCurrentPrayer = row.prayer == currentPrayer;

    Widget status({required bool showLabels}) => ScheduleStatusChips(
      prayer: row.prayer,
      completionDay: completionDay,
      prayerTime: row.prayerTime,
      showLabels: showLabels,
      menu: compact,
    );
    final identity = Row(
      children: [
        PrayerIcon(prayer: row.prayer, isActive: isActive, colors: colors),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                schedulePrayerName(row, context.l10n),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.md.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
              if (isToday && !compact)
                _RelativeTimeSubtitle(
                  prayerTime: row.prayerTime,
                  isCurrentPrayer: isCurrentPrayer,
                ),
            ],
          ),
        ),
      ],
    );

    return ColoredBox(
      color: isActive ? theme.surfaces.current : Colors.transparent,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: compact ? AppSpacing.xs : 10,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = (theme.typography.body.sm.fontSize ?? 14) / 14;
            final hasIqamah =
                row.formattedIqamahTime != null ||
                rows.any((row) => row.formattedIqamahTime != null);
            // Two times stand over each other before the row breaks in two.
            final times = _TimeRail(
              row: row,
              rows: rows.isEmpty ? [row] : rows,
              stacked: constraints.maxWidth < 520 * scale,
            );
            if (constraints.maxWidth < 380 * scale) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [
                  identity,
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [status(showLabels: false), times],
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: identity),
                status(
                  showLabels:
                      constraints.maxWidth >= (hasIqamah ? 720 : 600) * scale,
                ),
                const SizedBox(width: AppSpacing.lg),
                times,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RelativeTimeSubtitle extends ConsumerWidget {
  const new({required this.prayerTime, required this.isCurrentPrayer});

  final DateTime prayerTime;
  final bool isCurrentPrayer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(prayerMinuteSnapshotProvider)?.now;
    if (now == null) return const SizedBox.shrink();
    final theme = context.theme;
    return Text(
      localizedDigits(
        context.l10n,
        _relativeTime(
          prayerTime: prayerTime,
          now: now,
          isCurrentPrayer: isCurrentPrayer,
          l10n: context.l10n,
        ),
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.typography.body.xs.copyWith(
        height: 1.4,
        fontWeight: isCurrentPrayer ? FontWeight.w600 : null,
        color: isCurrentPrayer
            ? theme.colors.primary
            : theme.colors.mutedForeground,
      ),
    );
  }
}

class _TimeRail extends StatelessWidget {
  const new({required this.row, required this.rows, required this.stacked});

  final PrayerScheduleRow row;
  final List<PrayerScheduleRow> rows;

  /// Whether the iqamah stands under the adhan, not beside it.
  final bool stacked;

  /// Space the widest of [texts] takes in [style].
  static double _widest(
    BuildContext context,
    Iterable<String> texts,
    TextStyle style,
  ) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var widest = 0.0;
    for (final text in texts) {
      painter
        ..text = TextSpan(
          text: text,
          style: DefaultTextStyle.of(context).style.merge(style),
        )
        ..layout();
      widest = math.max(widest, painter.width);
    }
    painter.dispose();
    return widest.ceilToDouble();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final iqamah = row.formattedIqamahTime;
    final iqamahs = [for (final row in rows) ?row.formattedIqamahTime];
    final named = iqamahs.isNotEmpty;
    double width(Iterable<String> times, String name) => math.max(
      _widest(context, times, _AlertTime.timeStyle(context)),
      named ? _widest(context, [name], _AlertTime.nameStyle(context)) : 0,
    );
    final adhanWidth = width([
      for (final row in rows) row.formattedAdhanTime,
    ], l10n.adhan);
    final iqamahWidth = width(iqamahs, l10n.iqamah);
    final times = [
      _AlertTime(
        row: row,
        time: row.formattedAdhanTime,
        kind: PrayerAlertKind.adhan,
        showKind: named,
        width: stacked ? math.max(adhanWidth, iqamahWidth) : adhanWidth,
      ),
      if (iqamah != null)
        _AlertTime(
          row: row,
          time: iqamah,
          kind: PrayerAlertKind.iqamah,
          showKind: true,
          width: stacked ? math.max(adhanWidth, iqamahWidth) : iqamahWidth,
        )
      else if (named && !stacked)
        SizedBox(
          width:
              iqamahWidth +
              (isDesktopPlatform
                  ? AppSpacing.sm + ScheduleAlertPicker.triggerSize
                  : 0),
        ),
    ];
    return stacked
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: AppSpacing.xs,
            children: times,
          )
        : Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: times,
          );
  }
}

class _AlertTime extends StatelessWidget {
  const new({
    required this.row,
    required this.time,
    required this.kind,
    required this.showKind,
    required this.width,
  });

  /// How a time is set.
  static TextStyle timeStyle(BuildContext context) =>
      context.theme.typography.body.md.copyWith(
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
        height: 1.25,
      );

  /// How the name over a time is set.
  static TextStyle nameStyle(BuildContext context) => context
      .theme
      .typography
      .body
      .xs
      .copyWith(color: context.theme.colors.mutedForeground, height: 1.2);

  final PrayerScheduleRow row;
  final String time;
  final PrayerAlertKind kind;

  /// Whether to name the time. Only needed beside an iqamah time.
  final bool showKind;

  /// Space for the widest time of the list.
  final double width;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.sm,
      children: [
        SizedBox(
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showKind)
                Text(
                  kind == PrayerAlertKind.iqamah ? l10n.iqamah : l10n.adhan,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: nameStyle(context),
                ),
              Text(
                time,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: timeStyle(context),
              ),
            ],
          ),
        ),
        PrayerAlertButton(row: row, kind: kind),
      ],
    );
  }
}
