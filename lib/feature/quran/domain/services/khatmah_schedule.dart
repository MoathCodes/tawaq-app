import 'package:tawaq/feature/quran/domain/models/khatmah.dart';
import 'package:tawaq/feature/quran/domain/models/quran_bookmark.dart';

/// Calendar days are UTC midnights here, so a difference in days is exact even
/// where the local clock skips or repeats an hour.
DateTime khatmahDay(int year, int month, int day) =>
    DateTime.utc(year, month, day);

/// Stored form of a calendar [day].
String khatmahDayToWire(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

final _dayPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Reads a stored calendar day. Throws [FormatException] for impossible dates.
DateTime khatmahDayFromWire(String wire) {
  final match = _dayPattern.firstMatch(wire);
  if (match == null) throw FormatException('Not a calendar day', wire);
  final day = khatmahDay(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
  if (khatmahDayToWire(day) != wire) {
    throw FormatException('Not a calendar day', wire);
  }
  return day;
}

/// Moves [day] by whole calendar days.
DateTime addKhatmahDays(DateTime day, int days) =>
    khatmahDay(day.year, day.month, day.day + days);

int _daysBetween(DateTime from, DateTime to) => to.difference(from).inDays;

/// Day ends for reading [startPage]..[endPage] in [days] days.
///
/// Uneven totals put the longer portions first. A plan never has more days
/// than pages.
List<int> khatmahEndsForDays({
  required int startPage,
  required int days,
  int endPage = kLastQuranPage,
}) {
  final total = endPage - startPage + 1;
  if (total < 1 || days < 1) throw ArgumentError('Empty khatmah plan');
  final count = days > total ? total : days;
  final base = total ~/ count;
  final longer = total % count;
  final ends = <int>[];
  var page = startPage - 1;
  for (var day = 0; day < count; day++) {
    page += base + (day < longer ? 1 : 0);
    ends.add(page);
  }
  return ends;
}

/// Day ends for reading [pagesPerDay] pages a day. The last day may be shorter.
List<int> khatmahEndsForPages({
  required int startPage,
  required int pagesPerDay,
  int endPage = kLastQuranPage,
}) {
  if (startPage > endPage || pagesPerDay < 1) {
    throw ArgumentError('Empty khatmah plan');
  }
  return [
    for (
      var page = startPage + pagesPerDay - 1;
      page < endPage;
      page += pagesPerDay
    )
      page,
    endPage,
  ];
}

/// Day ends that follow the juz. [juzStartPages] holds the 30 opening pages.
///
/// A start in the middle of a juz makes the first day the rest of that juz.
List<int> khatmahEndsForJuz({
  required int startPage,
  required List<int> juzStartPages,
  int endPage = kLastQuranPage,
}) => [
  for (final start in juzStartPages)
    if (start > startPage && start <= endPage) start - 1,
  endPage,
];

/// Whether stored or imported plan values describe a usable khatmah.
bool isKhatmahValid(Khatmah plan) {
  if (plan.id.isEmpty || plan.dayEnds.isEmpty) return false;
  if (plan.startPage < 1 || plan.endPage > kLastQuranPage) return false;
  var page = plan.startPage - 1;
  for (final end in plan.dayEnds) {
    if (end <= page) return false;
    page = end;
  }
  page = plan.startPage - 1;
  for (final mark in plan.marks) {
    if (mark.throughPage <= page || mark.throughPage > plan.endPage) {
      return false;
    }
    page = mark.throughPage;
  }
  try {
    khatmahDayFromWire(plan.startDay);
    for (final mark in plan.marks) {
      khatmahDayFromWire(mark.day);
    }
    if (plan.completedDay case final day?) khatmahDayFromWire(day);
  } on FormatException {
    return false;
  }
  return !plan.isCompleted || plan.allRead;
}

/// An inclusive run of pages.
typedef KhatmahPages = ({int from, int to});

/// Where the user stands against the dates the plan started with.
enum KhatmahStanding {
  /// Everything planned up to yesterday is read, and nothing beyond today.
  onTrack,

  /// Pages planned for a past day are still unread.
  behind,

  /// Pages planned for a future day are already read.
  ahead,
}

/// What a khatmah asks for on one calendar day.
class KhatmahStatus {
  const new _({
    required this.portion,
    required this.next,
    required this.todayDone,
    required this.standing,
    required this.pagesOff,
    required this.finishDay,
    required this.daysLeft,
    required this.finishDatePassed,
  });

  /// Computes the status of [plan] on [today].
  ///
  /// Reading confirmed today does not shrink or move today's portion.
  factory on(Khatmah plan, DateTime today) {
    final start = khatmahDayFromWire(plan.startDay);
    final ends = plan.dayEnds;
    final elapsed = _daysBetween(start, today);
    // Moving west can put "today" before the first day. It is still day one.
    final index = elapsed < 0 ? 0 : elapsed;
    int plannedThrough(int days) => days <= 0
        ? plan.startPage - 1
        : ends[(days > ends.length ? ends.length : days) - 1];

    final dueBefore = plannedThrough(index);
    final dueToday = plannedThrough(index + 1);
    final plannedFinish = addKhatmahDays(start, ends.length - 1);
    final finishDatePassed = today.isAfter(plannedFinish);

    var base = plan.startPage - 1;
    for (final mark in plan.marks) {
      if (khatmahDayFromWire(mark.day).isBefore(today)) base = mark.throughPage;
    }
    final read = plan.readThrough;
    int nextStop(int page) => ends.firstWhere(
      (end) => end > page,
      orElse: () => plan.endPage,
    );

    final wasBehind = base < dueBefore;
    final keepsDate =
        plan.catchUp == KhatmahCatchUp.keepFinishDate && !finishDatePassed;
    final int through;
    if (base >= dueToday) {
      through = base;
    } else if (!wasBehind) {
      through = dueToday;
    } else if (keepsDate) {
      final days = _daysBetween(today, plannedFinish) + 1;
      final remaining = plan.endPage - base;
      through = base + (remaining + days - 1) ~/ days;
    } else {
      through = nextStop(base);
    }

    // Catching up by keeping the portion adds one day per unread stop.
    final finishDay = wasBehind && !keepsDate
        ? addKhatmahDays(today, ends.where((end) => end > base).length - 1)
        : plannedFinish;
    final todayDone = read >= through;
    final standing = read < dueBefore
        ? KhatmahStanding.behind
        : read > dueToday
        ? KhatmahStanding.ahead
        : KhatmahStanding.onTrack;

    return KhatmahStatus._(
      portion: todayDone ? null : (from: read + 1, to: through),
      next: plan.allRead || !todayDone
          ? null
          : (from: read + 1, to: nextStop(read)),
      todayDone: todayDone,
      standing: standing,
      pagesOff: switch (standing) {
        KhatmahStanding.behind => dueBefore - read,
        KhatmahStanding.ahead => read - dueToday,
        KhatmahStanding.onTrack => 0,
      },
      finishDay: finishDay,
      daysLeft: _daysBetween(today, finishDay) + 1,
      finishDatePassed: finishDatePassed,
    );
  }

  /// Unread pages due today, or null when nothing more is due.
  final KhatmahPages? portion;

  /// The portion after today's, offered once today's is done.
  final KhatmahPages? next;

  /// Whether nothing more is due today.
  final bool todayDone;

  /// Standing against the plan's first dates.
  final KhatmahStanding standing;

  /// Pages behind or ahead, never negative.
  final int pagesOff;

  /// The day the plan finishes if every portion is read from here on.
  final DateTime finishDay;

  /// Days up to and including [finishDay], counting today.
  final int daysLeft;

  /// Whether the date the plan started with is over.
  final bool finishDatePassed;
}
