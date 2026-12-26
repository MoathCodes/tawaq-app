import 'package:flutter/foundation.dart';
import 'package:tawaq/core/utils/hijri_format.dart';

/// Which calendar the pages of the prayer calendar follow.
enum PrayerCalendarPaging {
  /// January to December.
  gregorian,

  /// Muharram to Dhul-Hijjah.
  hijri;

  /// First and last year the calendar can open.
  ///
  /// The Umm al-Qura table covers 1356-1500 AH. These are the whole years that
  /// stay inside it with the largest Hijri adjustment.
  ({int first, int last}) get years => switch (this) {
    gregorian => (first: 1938, last: 2076),
    hijri => (first: 1357, last: 1499),
  };
}

/// One page of the prayer calendar.
@immutable
class PrayerCalendarMonth {
  /// Creates a page for [month] (1-12) of [year] in the [paging] calendar.
  const new({
    required this.paging,
    required this.year,
    required this.month,
  });

  /// The page that contains the calendar day [day].
  factory containing(
    DateTime day, {
    required PrayerCalendarPaging paging,
    required int hijriAdjustmentDays,
  }) {
    switch (paging) {
      case PrayerCalendarPaging.gregorian:
        return PrayerCalendarMonth(
          paging: paging,
          year: day.year,
          month: day.month,
        ).clamped();
      case PrayerCalendarPaging.hijri:
        final hijri = HijriFormat.resolve(
          day,
          adjustmentDays: hijriAdjustmentDays,
        );
        return PrayerCalendarMonth(
          paging: paging,
          year: hijri.hYear,
          month: hijri.hMonth,
        ).clamped();
    }
  }

  /// Calendar the page follows.
  final PrayerCalendarPaging paging;

  /// Year in the [paging] calendar.
  final int year;

  /// Month (1-12) in the [paging] calendar.
  final int month;

  /// The page [months] away, kept inside [PrayerCalendarPaging.years].
  PrayerCalendarMonth shift(int months) {
    final index = year * 12 + (month - 1) + months;
    return PrayerCalendarMonth(
      paging: paging,
      year: index ~/ 12,
      month: index % 12 + 1,
    ).clamped();
  }

  /// This page, or the nearest supported one.
  PrayerCalendarMonth clamped() {
    final (:first, :last) = paging.years;
    if (year < first) {
      return PrayerCalendarMonth(paging: paging, year: first, month: 1);
    }
    if (year > last) {
      return PrayerCalendarMonth(paging: paging, year: last, month: 12);
    }
    return this;
  }

  /// Whether an earlier page exists.
  bool get hasPrevious => shift(-1) != this;

  /// Whether a later page exists.
  bool get hasNext => shift(1) != this;

  /// Every day on the page, in order.
  ///
  /// The days are UTC midnights used only for their year, month and day. UTC
  /// has no clock changes, so no day is skipped or repeated.
  List<DateTime> days({required int hijriAdjustmentDays}) {
    final DateTime first;
    final DateTime next;
    switch (paging) {
      case PrayerCalendarPaging.gregorian:
        first = DateTime.utc(year, month);
        next = DateTime.utc(year, month + 1);
      case PrayerCalendarPaging.hijri:
        final following = month == 12
            ? (year: year + 1, month: 1)
            : (year: year, month: month + 1);
        first = HijriFormat.toGregorian(
          year: year,
          month: month,
          day: 1,
          adjustmentDays: hijriAdjustmentDays,
        );
        next = HijriFormat.toGregorian(
          year: following.year,
          month: following.month,
          day: 1,
          adjustmentDays: hijriAdjustmentDays,
        );
    }
    return [
      for (var i = 0; i < next.difference(first).inDays; i++)
        DateTime.utc(first.year, first.month, first.day + i),
    ];
  }

  @override
  bool operator ==(Object other) =>
      other is PrayerCalendarMonth &&
      other.paging == paging &&
      other.year == year &&
      other.month == month;

  @override
  int get hashCode => Object.hash(paging, year, month);
}
