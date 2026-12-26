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

/// Hadith collections the occasions are sourced from.
enum HadithCollection {
  /// Sahih al-Bukhari.
  bukhari,

  /// Sahih Muslim.
  muslim,

  /// Sunan Abi Dawud.
  abuDawud,
}

/// Where a hadith is found, by the numbering in common use.
typedef HadithReference = ({HadithCollection collection, int number});

/// An occasion fixed to days of the Hijri calendar.
@immutable
class DatedOccasion {
  /// Creates a [DatedOccasion].
  const new({
    required this.id,
    required this.kind,
    required this.firstDay,
    required this.lastDay,
    required this.hadith,
    this.month,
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

  /// The hadith behind the occasion. Never fill this in from memory.
  final HadithReference hadith;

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
    hadith: (collection: .bukhari, number: 1900),
  ),
  DatedOccasion(
    id: DatedOccasionId.eidAlFitr,
    kind: DatedOccasionKind.eid,
    month: 10,
    firstDay: 1,
    lastDay: 1,
    hadith: (collection: .bukhari, number: 1990),
  ),
  DatedOccasion(
    id: DatedOccasionId.tasua,
    kind: DatedOccasionKind.voluntaryFast,
    month: 1,
    firstDay: 9,
    lastDay: 9,
    hadith: (collection: .muslim, number: 1134),
  ),
  DatedOccasion(
    id: DatedOccasionId.ashura,
    kind: DatedOccasionKind.voluntaryFast,
    month: 1,
    firstDay: 10,
    lastDay: 10,
    hadith: (collection: .muslim, number: 1162),
  ),
  DatedOccasion(
    id: DatedOccasionId.arafah,
    kind: DatedOccasionKind.voluntaryFast,
    month: 12,
    firstDay: 9,
    lastDay: 9,
    hadith: (collection: .muslim, number: 1162),
  ),
  DatedOccasion(
    id: DatedOccasionId.eidAlAdha,
    kind: DatedOccasionKind.eid,
    month: 12,
    firstDay: 10,
    lastDay: 10,
    hadith: (collection: .bukhari, number: 1990),
  ),
  DatedOccasion(
    id: DatedOccasionId.tashriq,
    kind: DatedOccasionKind.tashriq,
    month: 12,
    firstDay: 11,
    lastDay: 13,
    hadith: (collection: .muslim, number: 1141),
  ),
  DatedOccasion(
    id: DatedOccasionId.whiteDays,
    kind: DatedOccasionKind.voluntaryFast,
    firstDay: 13,
    lastDay: 15,
    hadith: (collection: .abuDawud, number: 2449),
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
