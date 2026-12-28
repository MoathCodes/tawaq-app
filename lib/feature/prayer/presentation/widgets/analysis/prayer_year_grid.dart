import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/custom_cards.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/theme/theme.dart';

/// One square a day, a column a week: the fuller the day, the stronger the
/// square. Shows as many weeks as fit, up to a year.
class PrayerYearGrid extends ConsumerWidget {
  /// Creates the grid.
  const new({super.key});

  static const _gap = 4.0;
  static const _minCell = 13.0;
  static const _maxCell = 20.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todayKey = ref.watch(prayerClockDayKeyProvider);
    final index = ref.watch(prayerCompletionStoreProvider).value;
    if (todayKey == 0 || index == null) return const SizedBox.shrink();
    final theme = context.theme;
    final l10n = context.l10n;
    final today = dateFromCalendarDayKey(todayKey);
    final firstWeekday = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final intoWeek = (today.weekday - firstWeekday) % 7;

    return StaticCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.prayerLogHistory,
              style: theme.typography.body.lg.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final weeks = ((constraints.maxWidth + _gap) / (_minCell + _gap))
                  .floor()
                  .clamp(1, 53);
              final cell = ((constraints.maxWidth + _gap) / weeks - _gap).clamp(
                _minCell,
                _maxCell,
              );
              DateTime dayAt(int week, int weekday) => DateTime(
                today.year,
                today.month,
                today.day - intoWeek - (weeks - 1 - week) * 7 + weekday,
              );
              final month = DateFormat.MMM(l10n.localeName);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: _gap,
                children: [
                  for (var week = 0; week < weeks; week++)
                    SizedBox(
                      width: cell,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: _gap,
                        children: [
                          for (var weekday = 0; weekday < 7; weekday++)
                            _DaySquare(
                              date: dayAt(week, weekday),
                              today: today,
                              size: cell,
                              logged: _logged(
                                index[calendarDayKeyFromDate(
                                  dayAt(week, weekday),
                                )],
                              ),
                            ),
                          SizedBox(
                            height: 16,
                            // Names the month where its first week begins.
                            child: week + 2 < weeks && dayAt(week, 0).day <= 7
                                ? OverflowBox(
                                    alignment: AlignmentDirectional.topStart,
                                    maxWidth: 64,
                                    child: Text(
                                      month.format(dayAt(week, 0)),
                                      maxLines: 1,
                                      softWrap: false,
                                      style: theme.typography.body.xs2.copyWith(
                                        color: theme.colors.mutedForeground,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  static int _logged(List<PrayerCompletion>? completions) => {
    for (final completion in completions ?? const <PrayerCompletion>[])
      if (Prayer.obligatoryPrayers.contains(completion.prayer) &&
          completion.status != CompletionStatus.none &&
          completion.status != CompletionStatus.missed)
        completion.prayer,
  }.length;
}

class _DaySquare extends StatelessWidget {
  const new({
    required this.date,
    required this.today,
    required this.size,
    required this.logged,
  });

  final DateTime date;
  final DateTime today;
  final double size;
  final int logged;

  @override
  Widget build(BuildContext context) {
    if (date.isAfter(today)) return SizedBox.square(dimension: size);
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final square = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        color: logged == 0
            ? colors.foreground.withValues(alpha: 0.07)
            : Color.lerp(colors.card, colors.primary, 0.16 + logged * 0.168),
        border: date == today ? Border.all(color: colors.primary) : null,
      ),
    );
    if (logged == 0) return ExcludeSemantics(child: square);
    final label =
        '${DateFormat.yMMMMd(l10n.localeName).format(date)}, '
        '${localizedDigits(l10n, l10n.prayersLogged('$logged', '${Prayer.obligatoryPrayers.length}'))}';
    return AppTooltip(
      tipBuilder: (_, _) => Text(label),
      child: Semantics(label: label, child: square),
    );
  }
}
