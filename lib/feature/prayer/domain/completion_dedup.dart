import 'package:adhan_dart/adhan_dart.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:timezone/timezone.dart';

export 'package:tawaq/feature/prayer/domain/prayer_calendar.dart'
    show completionCalendarDay, completionDayKey;

/// The calendar day (`yyyymmdd`) [completion] was recorded for.
///
/// A completion belongs to a day, not to an instant, so it must not move when
/// the prayer timezone changes. Rows written before the day was stored hold
/// midnight of that day in the zone they were recorded in, which is enough to
/// recover the day without knowing the zone. [location] settles the rest.
int recordedDayKey(PrayerCompletion completion, Location location) {
  final stored = completion.dayKey;
  if (stored != null) return stored;

  final utc = completion.completionTime.toUtc();
  final inLocation = TZDateTime.from(utc, location);
  final isLocalMidnight = inLocation.hour == 0 && inLocation.minute == 0;
  final minutesIntoDay = utc.hour * 60 + utc.minute;
  // Midnights at UTC+13:45 (Chatham in summer), UTC+13 and UTC+12:45. No zone
  // has one at any other time between 10:00 and 12:00 UTC.
  const eastMidnights = {10 * 60 + 15, 11 * 60, 11 * 60 + 15};
  final isSomeMidnight =
      utc.minute % 15 == 0 &&
      (minutesIntoDay <= 10 * 60 ||
          minutesIntoDay >= 12 * 60 ||
          eastMidnights.contains(minutesIntoDay)) &&
      utc.second == 0 &&
      utc.millisecond == 0 &&
      utc.microsecond == 0;
  if (isLocalMidnight || !isSomeMidnight) {
    return calendarDayKeyFromDate(inLocation);
  }

  // West of UTC, midnight falls later on the same UTC day; east of UTC, on the
  // UTC day before. 10:00 is Hawaii rather than Kiribati, and 11:00 and 12:00
  // are New Zealand rather than American Samoa.
  final isEastOfUtc = minutesIntoDay > 10 * 60;
  return calendarDayKeyFromDate(
    DateTime.utc(utc.year, utc.month, utc.day + (isEastOfUtc ? 1 : 0)),
  );
}

/// Whether [recordedDayKey] is certain for [completion].
///
/// Older rows at 10:00 or 11:00 UTC are midnight in two inhabited zones a day
/// apart, and the current timezone does not say which one recorded them. Such a
/// row is shown on its likely day but never overwritten or deleted.
bool isRecordedDayCertain(PrayerCompletion completion) {
  if (completion.dayKey != null) return true;
  final utc = completion.completionTime.toUtc();
  return !((utc.hour == 10 || utc.hour == 11) &&
      utc.minute == 0 &&
      utc.second == 0 &&
      utc.millisecond == 0 &&
      utc.microsecond == 0);
}

String completionGroupKey(PrayerCompletion completion, Location location) {
  return '${recordedDayKey(completion, location)}_'
      '${completion.prayer.name}';
}

/// Picks the canonical row for [prayer] on [dayKey] from [rows].
///
/// See [preferCanonicalCompletion] for which row wins.
PrayerCompletion? pickCanonical(
  List<PrayerCompletion> rows, {
  required Prayer prayer,
  required Location location,
  required int dayKey,
}) {
  final matches = rows.where(
    (c) => c.prayer == prayer && recordedDayKey(c, location) == dayKey,
  );
  if (matches.isEmpty) return null;
  return matches.reduce(preferCanonicalCompletion);
}

/// Returns one canonical row per `(calendar_day, prayer)` in [location].
///
/// A cleared prayer has no row in the result.
List<PrayerCompletion> dedupeCompletions(
  List<PrayerCompletion> rows,
  Location location,
) {
  final groups = <String, List<PrayerCompletion>>{};
  for (final row in rows) {
    if (row.status == CompletionStatus.missed) continue;
    groups.putIfAbsent(completionGroupKey(row, location), () => []).add(row);
  }
  return groups.values
      .map((group) => group.reduce(preferCanonicalCompletion))
      .where((row) => row.status != CompletionStatus.none)
      .toList();
}

/// Maps obligatory prayers to their canonical status on [dayKey].
Map<Prayer, CompletionStatus> mapPrayerStatuses(
  List<PrayerCompletion> rows,
  Location location,
  int dayKey,
) {
  final statuses = {
    for (final prayer in kObligatoryPrayers) prayer: CompletionStatus.none,
  };
  for (final prayer in kObligatoryPrayers) {
    final canonical = pickCanonical(
      rows.where((row) => row.status != CompletionStatus.missed).toList(),
      prayer: prayer,
      location: location,
      dayKey: dayKey,
    );
    if (canonical != null && canonical.status != CompletionStatus.missed) {
      statuses[prayer] = canonical.status;
    }
  }
  return statuses;
}

/// Counts completion statuses after deduping per `(calendar_day, prayer)`.
Map<CompletionStatus, int> countDedupedStatuses(
  List<PrayerCompletion> rows,
  Location location,
) {
  final counts = {for (final status in CompletionStatus.values) status: 0};
  for (final completion in dedupeCompletions(rows, location)) {
    if (completion.status == CompletionStatus.none) continue;
    counts[completion.status] = (counts[completion.status] ?? 0) + 1;
  }
  return counts;
}

/// A row whose day is certain wins over one whose day is inferred. Then the
/// highest [PrayerCompletion.id] wins; tie-break by latest [completionTime].
PrayerCompletion preferCanonicalCompletion(
  PrayerCompletion a,
  PrayerCompletion b,
) {
  final aCertain = isRecordedDayCertain(a);
  if (aCertain != isRecordedDayCertain(b)) return aCertain ? a : b;
  final aId = a.id ?? -1;
  final bId = b.id ?? -1;
  if (aId != bId) {
    return aId > bId ? a : b;
  }
  return a.completionTime.isAfter(b.completionTime) ? a : b;
}
