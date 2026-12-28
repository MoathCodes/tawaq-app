import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/animated_box.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/f_skeletonizer.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_kind.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_schedule_row.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/presentation/models/prayer_images.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_schedule/prayer_schedule_provider.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/hero_header/prayer_hero_header.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/prayer_alert_button.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/schedule_prayer_row.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/sunnah_times_row.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_status_chips.dart';
import 'package:tawaq/theme/theme.dart';

/// Width one prayer needs to sit beside the other four.
const _kColumnMinWidth = 148.0;

/// The whole prayer day in one object: the sky now, the five prayers under it,
/// and the other times of the night.
class TodayPrayersCard extends ConsumerWidget {
  /// Creates the card.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final dayKey = ref.watch(prayerCalendarDayKeyProvider);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.colors.card,
        borderRadius: theme.radii.xl,
        boxShadow: theme.surfaces.cardShadow,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: theme.radii.xl,
        border: Border.all(color: theme.surfaces.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PrayerHeroHeader(key: ValueKey('prayer_hero_header')),
          if (dayKey == 0)
            Semantics(
              label: context.l10n.loadingSchedule,
              child: const FSkeletonizer(
                child: SizedBox(height: 132, width: double.infinity),
              ),
            )
          else ...[
            _Prayers(dayKey: dayKey),
            const SunnahTimesRow(),
          ],
        ],
      ),
    );
  }
}

class _Prayers extends ConsumerWidget {
  const new({required this.dayKey});

  final int dayKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final rows = ref.watch(prayerScheduleProvider(dayKey));
    final current = ref.watch(scheduleCurrentPrayerProvider);
    final scale = (theme.typography.body.sm.fontSize ?? 14) / 14;
    final short = MediaQuery.sizeOf(context).height <= 700;
    // Before fajr there is nothing to log, and no space is kept for it.
    final begun = ref.watch(
      prayerMinuteSnapshotProvider.select(
        (day) =>
            day != null && rows.any((row) => !row.prayerTime.isAfter(day.now)),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _kColumnMinWidth * scale * rows.length) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final row in rows) ...[
                if (row != rows.first)
                  Container(height: 1, color: theme.surfaces.hairline),
                SchedulePrayerRow(
                  row: row,
                  rows: rows,
                  compact: short,
                  isToday: true,
                  currentPrayer: current,
                ),
              ],
            ],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final row in rows) ...[
                if (row != rows.first)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.lg,
                    ),
                    child: SizedBox(
                      width: 1,
                      child: ColoredBox(color: theme.surfaces.hairline),
                    ),
                  ),
                Expanded(
                  child: _PrayerColumn(
                    key: ValueKey('today-${row.prayer.name}'),
                    row: row,
                    begun: begun,
                    active:
                        current != null &&
                        isScheduleRowCurrent(
                          rowPrayer: row.prayer,
                          currentPrayer: current,
                        ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// One prayer: its name, its time, its alert, and how it was prayed.
class _PrayerColumn extends StatelessWidget {
  const new({
    required this.row,
    required this.active,
    required this.begun,
    super.key,
  });

  final PrayerScheduleRow row;

  /// Whether this is the prayer to pray now, or the one coming up.
  final bool active;

  /// Whether any prayer of the day has begun, and can be logged.
  final bool begun;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final iqamah = row.formattedIqamahTime;
    final day = row.completionDate ?? row.prayerTime;

    return AnimatedBox(
      duration: theme.durations.normal,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: active
            ? theme.surfaces.current
            : theme.surfaces.current.withValues(alpha: 0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: AppSpacing.sm,
            children: [
              Icon(
                row.prayer.icon,
                size: 18,
                color: active ? colors.primary : colors.mutedForeground,
              ),
              Expanded(
                child: Text(
                  schedulePrayerName(row, l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.sm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: active ? colors.primary : colors.foreground,
                  ),
                ),
              ),
              PrayerAlertButton(row: row, kind: PrayerAlertKind.adhan),
            ],
          ),
          Text(
            row.formattedAdhanTime,
            maxLines: 1,
            style: theme.typography.body.xl2.copyWith(
              height: 1.3,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (iqamah != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${l10n.iqamah} $iqamah',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.body.xs.copyWith(
                      color: colors.mutedForeground,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                PrayerAlertButton(row: row, kind: PrayerAlertKind.iqamah),
              ],
            ),
          if (begun)
            Container(
              margin: const EdgeInsets.only(top: AppSpacing.sm),
              // Holds its height, so logging a prayer moves nothing.
              constraints: const BoxConstraints(minHeight: 34),
              child: ScheduleStatusChips(
                prayer: row.prayer,
                completionDay: DateTime(day.year, day.month, day.day),
                prayerTime: row.prayerTime,
              ),
            ),
        ],
      ),
    );
  }
}
