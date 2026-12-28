import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/utils/hijri_format.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/today_card.dart';
import 'package:tawaq/feature/prayer/domain/completion_dedup.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/presentation/extensions/completion_status_ui.dart';
import 'package:tawaq/feature/prayer/presentation/provider/hijri_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_analytics/prayer_analytics_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/theme/theme.dart';

/// The last seven days, one column a day and one mark a prayer.
///
/// A day opens in the prayer log, where a forgotten prayer can be added.
class WeekGlanceCard extends ConsumerWidget {
  /// Creates the card.
  const new({required this.onOpenDay, super.key});

  /// Opens the log on a day. Null opens it on today.
  final ValueChanged<DateTime?> onOpenDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final todayKey = ref.watch(prayerCalendarDayKeyProvider);
    final streak = ref.watch(
      prayerAnalysisSectionProvider.select(
        (state) => state.value?.periodAnalytics.currentStreak ?? 0,
      ),
    );
    final today = todayKey == 0 ? null : dateFromCalendarDayKey(todayKey);

    return TodayCard(
      icon: FLucideIcons.listChecks,
      title: l10n.prayerLog,
      onPress: () => onOpenDay(null),
      trailing: streak == 0
          ? null
          : _Streak(label: localizedDigits(l10n, l10n.streakInDays(streak))),
      child: today == null
          ? const SizedBox.shrink()
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var ago = 6; ago >= 0; ago--)
                  Expanded(
                    child: _Day(
                      date: DateTime(today.year, today.month, today.day - ago),
                      isToday: ago == 0,
                      onPress: onOpenDay,
                    ),
                  ),
              ],
            ),
    );
  }
}

class _Streak extends StatelessWidget {
  const new({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Semantics(
      label: '${context.l10n.currentStreak}, $label',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.xs,
        children: [
          Icon(FLucideIcons.flame, size: 16, color: theme.colors.primary),
          Text(
            label,
            style: theme.typography.body.sm.copyWith(
              color: theme.colors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Day extends ConsumerWidget {
  const new({required this.date, required this.isToday, required this.onPress});

  final DateTime date;
  final bool isToday;
  final ValueChanged<DateTime?> onPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final adjustment = ref.watch(hijriAdjustmentDaysProvider);
    final key = calendarDayKeyFromDate(date);
    final location = ref.watch(prayerTimeInputsProvider)?.location;
    final completions = ref.watch(prayerCompletionsForDateProvider(key)).value;
    final statuses = location == null || completions == null
        ? const <Prayer, CompletionStatus>{}
        : mapPrayerStatuses(completions, location, key);
    final logged = Prayer.obligatoryPrayers
        .where((p) => (statuses[p] ?? .none) != CompletionStatus.none)
        .length;
    final total = Prayer.obligatoryPrayers.length;

    return FTappable(
      semanticsLabel:
          '${HijriFormat.accessibilityLabel(date, l10n.localeName, adjustmentDays: adjustment)}, '
          '${localizedDigits(l10n, l10n.prayersLogged('$logged', '$total'))}',
      excludeSemantics: true,
      onPress: () => onPress(date),
      builder: (context, states, _) => FFocusedOutline(
        focused: states.contains(FTappableVariant.primaryFocused),
        child: AnimatedContainer(
          duration: reduceMotion(context)
              ? Duration.zero
              : theme.durations.fast,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: theme.radii.md,
            color: states.contains(FTappableVariant.hovered)
                ? colors.foreground.withValues(alpha: 0.05)
                : colors.foreground.withValues(alpha: 0),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: 5,
            children: [
              for (final prayer in Prayer.obligatoryPrayers)
                _Mark(status: statuses[prayer] ?? CompletionStatus.none),
              const SizedBox(height: 1),
              Text(
                HijriFormat.shortWeekday(
                  date,
                  l10n.localeName,
                  adjustmentDays: adjustment,
                ),
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.fade,
                style: theme.typography.body.xs.copyWith(
                  height: 1.2,
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                  color: isToday ? colors.primary : colors.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Mark extends StatelessWidget {
  const new({required this.status});

  final CompletionStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final empty = status == CompletionStatus.none;
    return AnimatedContainer(
      duration: reduceMotion(context) ? Duration.zero : theme.durations.normal,
      curve: Curves.easeOutCubic,
      width: 22,
      height: 10,
      decoration: BoxDecoration(
        borderRadius: theme.radii.full,
        color: empty
            ? theme.colors.foreground.withValues(alpha: 0.08)
            : status.getBadgeColor(theme.colors),
      ),
    );
  }
}
