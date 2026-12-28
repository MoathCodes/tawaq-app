import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/utils/app_clock_provider.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_day.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_month.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/presentation/provider/hijri_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';

part 'prayer_calendar_provider.g.dart';

/// Today's `yyyymmdd` key in the prayer timezone, or null before the clock and
/// location are known.
///
/// Reads the shared clock directly. The live prayer day has no value on days
/// without usable times (polar regions), and the calendar must still open.
@riverpod
int? prayerCalendarTodayKey(Ref ref) {
  final location = ref.watch(
    prayerTimeInputsProvider.select((inputs) => inputs?.location),
  );
  if (location == null) return null;
  return ref.watch(
    appClockProvider.select((clock) {
      final now = clock.value;
      return now == null ? null : completionDayKey(now, location);
    }),
  );
}

/// The open page of the prayer calendar and the day chosen on it.
@immutable
class PrayerCalendarView {
  /// Creates a [PrayerCalendarView].
  const new({required this.month, this.selectedKey});

  /// The open page.
  final PrayerCalendarMonth month;

  /// Day the user chose (`yyyymmdd`), or null when they have not.
  final int? selectedKey;
}

/// Owns the open page and the chosen day while the calendar is on screen.
@riverpod
class PrayerCalendarController extends _$PrayerCalendarController {
  @override
  PrayerCalendarView? build() {
    // Wait for the first real "today", then keep the page the user is on even
    // when the day changes at midnight.
    ref.listen(prayerCalendarTodayKeyProvider, (_, next) {
      if (state == null && next != null) state = _viewOf(next);
    });
    final today = ref.read(prayerCalendarTodayKeyProvider);
    return today == null ? null : _viewOf(today);
  }

  int get _adjustment => ref.read(hijriAdjustmentDaysProvider);

  PrayerCalendarView _viewOf(
    int dayKey, {
    PrayerCalendarPaging paging = PrayerCalendarPaging.gregorian,
  }) => PrayerCalendarView(month: _monthOf(_dayOf(dayKey), paging));

  PrayerCalendarMonth _monthOf(DateTime day, PrayerCalendarPaging paging) =>
      PrayerCalendarMonth.containing(
        day,
        paging: paging,
        hijriAdjustmentDays: _adjustment,
      );

  // UTC so that stepping by a day never meets a clock change.
  static DateTime _dayOf(int key) =>
      DateTime.utc(key ~/ 10000, (key % 10000) ~/ 100, key % 100);

  /// Opens the page [months] away.
  void shift(int months) {
    final month = state?.month;
    if (month != null) open(month.shift(months));
  }

  /// Opens [month].
  void open(PrayerCalendarMonth month) {
    if (state?.month == month) return;
    state = PrayerCalendarView(month: month.clamped());
  }

  /// Opens the page that contains today and chooses today.
  void openToday() {
    final today = ref.read(prayerCalendarTodayKeyProvider);
    final paging = state?.month.paging;
    if (today == null || paging == null) return;
    state = PrayerCalendarView(
      month: _monthOf(_dayOf(today), paging),
      selectedKey: today,
    );
  }

  /// Opens the page that contains the day [key] and chooses it.
  void openDay(int key) {
    final view = state;
    if (view == null || view.selectedKey == key) return;
    final month = _monthOf(_dayOf(key), view.month.paging);
    state = PrayerCalendarView(month: month, selectedKey: key);
  }

  /// Switches between Gregorian and Hijri pages, staying around the same day.
  void setPaging(PrayerCalendarPaging paging) {
    final view = state;
    if (view == null || view.month.paging == paging) return;
    final day = _dayOf(_focusKey(view));
    state = PrayerCalendarView(
      month: _monthOf(day, paging),
      selectedKey: view.selectedKey,
    );
  }

  /// Chooses the day [key], or clears the choice when null.
  void select(int? key) {
    final view = state;
    if (view != null) {
      state = PrayerCalendarView(month: view.month, selectedKey: key);
    }
  }

  /// Moves the chosen day by [days], turning the page when it leaves it.
  void moveSelection(int days) {
    final view = state;
    if (view == null) return;
    final from = view.selectedKey;
    final keys = _keysOf(view.month);
    final int target;
    if (from == null) {
      // The first press picks where the eye already is.
      final today = ref.read(prayerCalendarTodayKeyProvider);
      target = keys.contains(today) ? today! : keys.first;
    } else {
      final day = _dayOf(from);
      target = calendarDayKeyFromDate(
        DateTime.utc(day.year, day.month, day.day + days),
      );
    }
    final month = keys.contains(target)
        ? view.month
        : _monthOf(_dayOf(target), view.month.paging);
    if (month != view.month && !_keysOf(month).contains(target)) return;
    state = PrayerCalendarView(month: month, selectedKey: target);
  }

  List<int> _keysOf(PrayerCalendarMonth month) => [
    for (final day in month.days(hijriAdjustmentDays: _adjustment))
      calendarDayKeyFromDate(day),
  ];

  int _focusKey(PrayerCalendarView view) {
    if (view.selectedKey case final key?) return key;
    final keys = _keysOf(view.month);
    final today = ref.read(prayerCalendarTodayKeyProvider);
    return keys.contains(today) ? today! : keys[keys.length ~/ 2];
  }
}

/// Every day on the open page, computed after the page's first frame.
///
/// A month takes a few milliseconds, more on the first run. Yielding once lets
/// the page paint before the work starts.
@riverpod
Future<List<PrayerCalendarDay>> prayerCalendarDays(Ref ref) async {
  final month = ref.watch(
    prayerCalendarControllerProvider.select((view) => view?.month),
  );
  final inputs = ref.watch(prayerTimeInputsProvider);
  if (month == null || inputs == null) return const [];
  await Future<void>.delayed(Duration.zero);
  return computePrayerCalendarMonth(inputs: inputs, month: month);
}

/// Every day of [year] in the [paging] calendar.
///
/// A month at a time, so a year never holds up a frame for long.
@riverpod
Future<List<PrayerCalendarDay>> prayerCalendarYear(
  Ref ref,
  PrayerCalendarPaging paging,
  int year,
) async {
  final inputs = ref.watch(prayerTimeInputsProvider);
  if (inputs == null) return const [];
  final days = <PrayerCalendarDay>[];
  for (var month = 1; month <= 12; month++) {
    await Future<void>.delayed(Duration.zero);
    if (!ref.mounted) return const [];
    days.addAll(
      computePrayerCalendarMonth(
        inputs: inputs,
        month: PrayerCalendarMonth(paging: paging, year: year, month: month),
      ),
    );
  }
  // The strip shows at once when the calendar opens again.
  ref.keepAlive();
  return days;
}
