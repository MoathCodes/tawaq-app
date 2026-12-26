import 'package:flutter/foundation.dart';

/// Names of the occasions the prayer calendar can mark.
enum DatedOccasionId {
  /// Every day of Ramadan.
  ramadan,

  /// 1 Shawwal.
  eidAlFitr,

  /// 9 Muharram.
  tasua,

  /// 10 Muharram.
  ashura,

  /// 9 Dhul-Hijjah.
  arafah,

  /// 10 Dhul-Hijjah.
  eidAlAdha,

  /// 11 to 13 Dhul-Hijjah.
  tashriq,

  /// 13 to 15 of a Hijri month.
  whiteDays,
}

/// What sort of occasion it is. Drives grouping and colour, not any ruling.
enum DatedOccasionKind {
  /// The month of Ramadan.
  ramadan,

  /// A day known for voluntary fasting.
  voluntaryFast,

  /// One of the two Eids.
  eid,

  /// The days that follow Eid al-Adha.
  tashriq,
}

/// An occasion fixed to days of the Hijri calendar.
@immutable
class DatedOccasion {
  /// Creates a [DatedOccasion].
  const new({
    required this.id,
    required this.kind,
    required this.firstDay,
    required this.lastDay,
    this.month,
    this.hadithReference,
  });

  /// Which occasion this is.
  final DatedOccasionId id;

  /// The sort of occasion.
  final DatedOccasionKind kind;

  /// Hijri month (1-12), or null when it recurs every month.
  final int? month;

  /// First Hijri day of the month it covers.
  final int firstDay;

  /// Last Hijri day of the month it covers.
  final int lastDay;

  /// Verified source, shown as written. Null until a researcher supplies one.
  /// Never fill this in from memory.
  final String? hadithReference;

  bool _covers(int hijriMonth, int hijriDay) =>
      (month == null || month == hijriMonth) &&
      hijriDay >= firstDay &&
      hijriDay <= lastDay;
}

/// Every occasion the calendar marks.
const kDatedOccasions = <DatedOccasion>[
  DatedOccasion(
    id: DatedOccasionId.ramadan,
    kind: DatedOccasionKind.ramadan,
    month: 9,
    firstDay: 1,
    lastDay: 30,
  ),
  DatedOccasion(
    id: DatedOccasionId.eidAlFitr,
    kind: DatedOccasionKind.eid,
    month: 10,
    firstDay: 1,
    lastDay: 1,
  ),
  DatedOccasion(
    id: DatedOccasionId.tasua,
    kind: DatedOccasionKind.voluntaryFast,
    month: 1,
    firstDay: 9,
    lastDay: 9,
  ),
  DatedOccasion(
    id: DatedOccasionId.ashura,
    kind: DatedOccasionKind.voluntaryFast,
    month: 1,
    firstDay: 10,
    lastDay: 10,
  ),
  DatedOccasion(
    id: DatedOccasionId.arafah,
    kind: DatedOccasionKind.voluntaryFast,
    month: 12,
    firstDay: 9,
    lastDay: 9,
  ),
  DatedOccasion(
    id: DatedOccasionId.eidAlAdha,
    kind: DatedOccasionKind.eid,
    month: 12,
    firstDay: 10,
    lastDay: 10,
  ),
  DatedOccasion(
    id: DatedOccasionId.tashriq,
    kind: DatedOccasionKind.tashriq,
    month: 12,
    firstDay: 11,
    lastDay: 13,
  ),
  DatedOccasion(
    id: DatedOccasionId.whiteDays,
    kind: DatedOccasionKind.voluntaryFast,
    firstDay: 13,
    lastDay: 15,
  ),
];

/// Occasions that fall on [hijriDay] of [hijriMonth].
///
/// The white days recur every month, so they overlap Ramadan and the last day
/// of Tashriq. The occasion that belongs to that month is shown alone there:
/// the calendar must not suggest a voluntary fast on either.
List<DatedOccasion> occasionsOn({
  required int hijriMonth,
  required int hijriDay,
}) {
  final matches = [
    for (final occasion in kDatedOccasions)
      if (occasion._covers(hijriMonth, hijriDay)) occasion,
  ];
  final dated = [
    for (final occasion in matches)
      if (occasion.month != null) occasion,
  ];
  return dated.isEmpty ? matches : dated;
}
