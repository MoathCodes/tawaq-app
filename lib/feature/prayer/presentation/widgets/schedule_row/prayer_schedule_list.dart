import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/utils/hijri_format.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/f_skeletonizer.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/presentation/provider/hijri_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_schedule/prayer_schedule_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_schedule/schedule_selected_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/schedule_prayer_row.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/sunnah_times_card.dart';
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
    final todayKey = ref.watch(prayerCalendarDayKeyProvider);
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
    final days = _WeekStrip(
      today: todayDate,
      selectedKey: selectedKey,
      hijriAdjustment: hijriAdjustment,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) =>
              constraints.maxWidth <
                  520 * ((theme.typography.body.sm.fontSize ?? 14) / 14)
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.sm,
                  children: [title, days],
                )
              : Row(
                  spacing: AppSpacing.lg,
                  children: [
                    Expanded(child: title),
                    days,
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.md),
        Material(
          key: ValueKey(selectedDate),
          color: theme.colors.card,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: theme.radii.lg,
            side: BorderSide(color: theme.surfaces.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // A polar day of the past week without times.
              if (scheduleRows.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Text(
                    l10n.prayerCalendarNoTimesHint,
                    style: theme.typography.body.sm.copyWith(
                      color: theme.colors.mutedForeground,
                    ),
                  ),
                ),
              for (final (i, row) in scheduleRows.indexed) ...[
                if (i > 0) Container(height: 1, color: theme.surfaces.hairline),
                SchedulePrayerRow(
                  row: row,
                  compact: compact,
                  isToday: isToday,
                  currentPrayer: currentPrayer,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SunnahTimesCard(),
      ],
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
            if (kObligatoryPrayers.contains(completion.prayer))
              completion.prayer,
        }.length,
      ),
    );
    final total = kObligatoryPrayers.length;
    final ink = selected ? colors.primaryForeground : colors.foreground;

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
        child: AnimatedContainer(
          duration: reduceMotion(context)
              ? Duration.zero
              : theme.durations.fast,
          width: 44,
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            borderRadius: theme.radii.md,
            color: selected
                ? colors.primary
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
                  color: selected
                      ? colors.primaryForeground
                      : colors.mutedForeground,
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
                  color: ink,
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
                    color: ink.withValues(alpha: 0.16),
                    child: FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: (logged / total).clamp(0, 1),
                      child: ColoredBox(
                        color: selected
                            ? colors.primaryForeground
                            : colors.primary,
                      ),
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
