import 'package:adhan_dart/adhan_dart.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/animated_box.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/utils/hijri_format.dart';
import 'package:tawaq/core/widgets/app_card.dart';
import 'package:tawaq/core/widgets/f_skeletonizer.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/presentation/provider/hijri_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_schedule/prayer_schedule_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_schedule/schedule_selected_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/schedule_prayer_row.dart';
import 'package:tawaq/theme/theme.dart';

/// Today's prayer schedule with inline status selectors.
/// Users can navigate back up to a week to view and edit prayer statuses.
class PrayerScheduleList extends ConsumerWidget {
  /// Creates a [PrayerScheduleList] instance.
  const new({this.compact = false, super.key});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = FTheme.of(context);
    final l10n = context.l10n;
    final selectedDate = ref.watch(scheduleSelectedDateProvider);
    final todayKey = ref.watch(prayerClockDayKeyProvider);
    final hijriAdjustment = ref.watch(hijriAdjustmentDaysProvider);
    // Wait for a stable calendar day — do not subscribe to the 1 Hz clock.
    if (todayKey == 0) {
      return Semantics(
        label: l10n.loadingSchedule,
        child: const FSkeletonizer(
          child: SizedBox(height: 240, width: double.infinity),
        ),
      );
    }

    final todayDate = dateFromCalendarDayKey(todayKey);
    final selectedKey = calendarDayKeyFromDate(selectedDate);

    final scheduleRows = ref.watch(prayerScheduleProvider(selectedKey));

    final isToday = selectedKey == todayKey;
    final currentPrayer = isToday
        ? ref.watch(scheduleCurrentPrayerProvider)
        : null;

    final title = Semantics(
      header: true,
      child: Text(
        isToday
            ? l10n.todaysSchedule
            : HijriFormat.formatDate(
                selectedDate,
                l10n.localeName,
                adjustmentDays: hijriAdjustment,
              ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.typography.body.lg.copyWith(fontWeight: FontWeight.w600),
      ),
    );
    // Level with the heading of the card beside it.
    final heading = Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: title,
    );
    final days = _WeekStrip(
      today: todayDate,
      selectedKey: selectedKey,
      hijriAdjustment: hijriAdjustment,
    );

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) =>
                  constraints.maxWidth <
                      520 * ((theme.typography.body.sm.fontSize ?? 14) / 14)
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.sm,
                      children: [heading, days],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.lg,
                      children: [
                        Expanded(child: heading),
                        days,
                      ],
                    ),
            ),
          ),
          // A polar day of the past week without times.
          if (scheduleRows.isEmpty) ...[
            Container(height: 1, color: theme.surfaces.hairline),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                l10n.prayerCalendarNoTimesHint,
                style: theme.typography.body.sm.copyWith(
                  color: theme.colors.mutedForeground,
                ),
              ),
            ),
          ],
          for (final row in scheduleRows) ...[
            Container(height: 1, color: theme.surfaces.hairline),
            SchedulePrayerRow(
              // Another day has other choices, not the same ones changing.
              key: ValueKey((selectedKey, row.prayer)),
              row: row,
              rows: scheduleRows,
              compact: compact,
              isToday: isToday,
              currentPrayer: currentPrayer,
            ),
          ],
        ],
      ),
    );
  }
}

/// Today and the six days before it, so a forgotten prayer can still be logged.
class _WeekStrip extends StatelessWidget {
  const new({
    required this.today,
    required this.selectedKey,
    required this.hijriAdjustment,
  });

  final DateTime today;
  final int selectedKey;
  final int hijriAdjustment;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.xs,
    children: [
      for (var ago = 6; ago >= 0; ago--)
        Flexible(
          child: _WeekDay(
            date: DateTime(today.year, today.month, today.day - ago),
            isToday: ago == 0,
            selectedKey: selectedKey,
            hijriAdjustment: hijriAdjustment,
          ),
        ),
    ],
  );
}

class _WeekDay extends ConsumerWidget {
  const new({
    required this.date,
    required this.isToday,
    required this.selectedKey,
    required this.hijriAdjustment,
  });

  final DateTime date;
  final bool isToday;
  final int selectedKey;
  final int hijriAdjustment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final languageCode = context.l10n.localeName;
    final key = calendarDayKeyFromDate(date);
    final selected = key == selectedKey;
    final logged = ref.watch(
      prayerCompletionsForDateProvider(key).select(
        // Older versions could also log sunrise, which is no prayer.
        (completions) => {
          for (final completion in completions.value ?? const [])
            if (Prayer.obligatoryPrayers.contains(completion.prayer))
              completion.prayer,
        }.length,
      ),
    );
    final total = Prayer.obligatoryPrayers.length;

    return FTappable(
      selected: selected,
      semanticsLabel:
          '${HijriFormat.accessibilityLabel(date, languageCode, adjustmentDays: hijriAdjustment)}, '
          '${localizedDigits(context.l10n, context.l10n.prayersLogged('$logged', '$total'))}',
      excludeSemantics: true,
      onPress: () =>
          ref.read(scheduleSelectedDateProvider.notifier).select(date),
      builder: (context, states, _) => FFocusedOutline(
        focused: states.contains(FTappableVariant.primaryFocused),
        child: AnimatedBox(
          duration: theme.durations.fast,
          width: 44,
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            borderRadius: theme.radii.md,
            color: selected
                ? theme.surfaces.selected
                : states.contains(FTappableVariant.hovered)
                ? colors.foreground.withValues(alpha: 0.06)
                : Colors.transparent,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                HijriFormat.shortWeekday(
                  date,
                  languageCode,
                  adjustmentDays: hijriAdjustment,
                ),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.fade,
                style: theme.typography.body.xs2.copyWith(
                  height: 1.3,
                  color: colors.mutedForeground,
                ),
              ),
              Text(
                HijriFormat.dayOfMonth(
                  date,
                  languageCode,
                  adjustmentDays: hijriAdjustment,
                ),
                maxLines: 1,
                style: theme.typography.body.md.copyWith(
                  height: 1.3,
                  fontWeight: isToday || selected
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: colors.foreground,
                ),
              ),
              const SizedBox(height: 3),
              // How much of the day is logged.
              SizedBox(
                width: 22,
                height: 3,
                child: ClipRRect(
                  borderRadius: theme.radii.full,
                  child: ColoredBox(
                    color: colors.foreground.withValues(alpha: 0.16),
                    child: FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: (logged / total).clamp(0, 1),
                      child: ColoredBox(color: colors.primary),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
