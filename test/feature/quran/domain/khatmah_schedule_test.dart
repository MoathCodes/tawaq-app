import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/quran/domain/models/khatmah.dart';
import 'package:tawaq/feature/quran/domain/services/khatmah_schedule.dart';

final _day1 = khatmahDay(2026, 3, 1);

DateTime _day(int number) => addKhatmahDays(_day1, number - 1);

/// Sizes of the daily portions.
List<int> _sizes(int startPage, List<int> ends) => [
  for (final (index, end) in ends.indexed)
    end - (index == 0 ? startPage - 1 : ends[index - 1]),
];

/// [marks] maps a day number to the last page confirmed on it.
Khatmah _plan({
  int startPage = 1,
  required List<int> ends,
  KhatmahCatchUp catchUp = KhatmahCatchUp.keepFinishDate,
  Map<int, int> marks = const {},
}) => Khatmah(
  id: 'plan',
  startPage: startPage,
  startDay: khatmahDayToWire(_day1),
  dayEnds: ends,
  catchUp: catchUp,
  marks: [
    for (final MapEntry(:key, :value) in marks.entries)
      KhatmahMark(day: khatmahDayToWire(_day(key)), throughPage: value),
  ],
);

void main() {
  group('plan lengths', () {
    test('604 pages in 30 days covers every page with even portions', () {
      final ends = khatmahEndsForDays(startPage: 1, days: 30);
      final sizes = _sizes(1, ends);
      expect(ends, hasLength(30));
      expect(ends.last, 604);
      expect(sizes.toSet(), {20, 21});
      expect(sizes.where((size) => size == 21), hasLength(4));
    });

    test('a start in the middle of the Quran covers the rest', () {
      final ends = khatmahEndsForDays(startPage: 595, days: 4);
      expect(ends, [597, 600, 602, 604]);
    });

    test('more days than pages gives one page a day', () {
      expect(khatmahEndsForDays(startPage: 602, days: 30), [602, 603, 604]);
    });

    test('a fixed number of pages leaves a shorter last day', () {
      final ends = khatmahEndsForPages(startPage: 1, pagesPerDay: 20);
      expect(ends, hasLength(31));
      expect(ends.first, 20);
      expect(ends.sublist(29), [600, 604]);
      expect(khatmahEndsForPages(startPage: 600, pagesPerDay: 5), [604]);
      expect(khatmahEndsForPages(startPage: 604, pagesPerDay: 604), [604]);
    });

    test('a juz a day ends where the next juz begins', () {
      final starts = [1, 22, 42, 582];
      expect(khatmahEndsForJuz(startPage: 1, juzStartPages: starts), [
        21,
        41,
        581,
        604,
      ]);
      expect(khatmahEndsForJuz(startPage: 30, juzStartPages: starts), [
        41,
        581,
        604,
      ]);
      expect(khatmahEndsForJuz(startPage: 600, juzStartPages: starts), [604]);
    });

    test('impossible lengths are refused', () {
      expect(
        () => khatmahEndsForDays(startPage: 1, days: 0),
        throwsArgumentError,
      );
      expect(
        () => khatmahEndsForPages(startPage: 605, pagesPerDay: 1),
        throwsArgumentError,
      );
    });
  });

  group('status', () {
    final ends = khatmahEndsForDays(startPage: 505, days: 10);

    test('day one asks for the first portion', () {
      final status = KhatmahStatus.on(_plan(startPage: 505, ends: ends), _day1);
      expect(status.portion, (from: 505, to: 514));
      expect(status.standing, KhatmahStanding.onTrack);
      expect(status.daysLeft, 10);
      expect(status.finishDay, _day(10));
    });

    test('confirming today does not hand out more for today', () {
      final status = KhatmahStatus.on(
        _plan(startPage: 505, ends: ends, marks: {1: 514}),
        _day1,
      );
      expect(status.portion, isNull);
      expect(status.todayDone, isTrue);
      expect(status.next, (from: 515, to: 524));
      expect(status.standing, KhatmahStanding.onTrack);
    });

    test('part of today leaves the rest of the same portion', () {
      final status = KhatmahStatus.on(
        _plan(startPage: 505, ends: ends, marks: {1: 508}),
        _day1,
      );
      expect(status.portion, (from: 509, to: 514));
    });

    test('late and keeping the date spreads the rest over the days left', () {
      // Days 2 to 5 missed: 90 pages over 5 days.
      final plan = _plan(startPage: 505, ends: ends, marks: {1: 514});
      final status = KhatmahStatus.on(plan, _day(6));
      expect(status.standing, KhatmahStanding.behind);
      expect(status.pagesOff, 40);
      expect(status.portion, (from: 515, to: 532));
      expect(status.finishDay, _day(10));
      expect(status.daysLeft, 5);
    });

    test('late and keeping the date still finishes on that date', () {
      var plan = _plan(startPage: 505, ends: ends, marks: {1: 514});
      for (var day = 6; day <= 10; day++) {
        final portion = KhatmahStatus.on(plan, _day(day)).portion;
        if (portion == null) continue;
        plan = plan.copyWith(
          marks: [
            ...plan.marks,
            KhatmahMark(
              day: khatmahDayToWire(_day(day)),
              throughPage: portion.to,
            ),
          ],
        );
      }
      expect(plan.allRead, isTrue);
    });

    test('late and keeping the portion moves the finish date', () {
      final status = KhatmahStatus.on(
        _plan(
          startPage: 505,
          ends: ends,
          catchUp: KhatmahCatchUp.keepDailyPortion,
          marks: {1: 514},
        ),
        _day(6),
      );
      expect(status.portion, (from: 515, to: 524));
      expect(status.finishDay, _day(14));
      expect(status.daysLeft, 9);
      expect(status.pagesOff, 40);
    });

    test('ahead asks for nothing until the plan catches up', () {
      final plan = _plan(startPage: 505, ends: ends, marks: {1: 534});
      final day2 = KhatmahStatus.on(plan, _day(2));
      expect(day2.standing, KhatmahStanding.ahead);
      expect(day2.pagesOff, 10);
      expect(day2.portion, isNull);
      expect(day2.next, (from: 535, to: 544));
      expect(KhatmahStatus.on(plan, _day(4)).portion, (from: 535, to: 544));
    });

    test('after the finish date it falls back to the daily portion', () {
      final status = KhatmahStatus.on(
        _plan(startPage: 505, ends: ends, marks: {1: 594}),
        _day(20),
      );
      expect(status.finishDatePassed, isTrue);
      expect(status.portion, (from: 595, to: 604));
      expect(status.finishDay, _day(20));
    });

    test('everything read leaves nothing due and nothing next', () {
      final status = KhatmahStatus.on(
        _plan(startPage: 505, ends: ends, marks: {1: 604}),
        _day(2),
      );
      expect(status.portion, isNull);
      expect(status.next, isNull);
    });

    test('a date before the start still counts as day one', () {
      final status = KhatmahStatus.on(
        _plan(startPage: 505, ends: ends),
        _day(0),
      );
      expect(status.portion, (from: 505, to: 514));
      expect(status.standing, KhatmahStanding.onTrack);
    });
  });

  group('calendar days', () {
    test('month and leap day ends move by whole days', () {
      expect(addKhatmahDays(khatmahDay(2028, 2, 28), 1).day, 29);
      expect(addKhatmahDays(khatmahDay(2026, 12, 31), 1).year, 2027);
    });

    test('impossible dates are refused', () {
      for (final wire in ['2026-02-30', '2026-1-1', '', 'today']) {
        expect(() => khatmahDayFromWire(wire), throwsFormatException);
      }
    });
  });

  group('validity', () {
    test('accepts a real plan and refuses impossible ones', () {
      final good = _plan(ends: [300, 604], marks: {1: 10, 2: 300});
      expect(isKhatmahValid(good), isTrue);
      expect(isKhatmahValid(good.copyWith(dayEnds: [])), isFalse);
      expect(isKhatmahValid(good.copyWith(dayEnds: [300, 605])), isFalse);
      expect(isKhatmahValid(good.copyWith(dayEnds: [300, 300])), isFalse);
      expect(isKhatmahValid(good.copyWith(startPage: 0)), isFalse);
      expect(isKhatmahValid(good.copyWith(startDay: '2026-13-01')), isFalse);
      expect(
        isKhatmahValid(good.copyWith(marks: good.marks.reversed.toList())),
        isFalse,
      );
      expect(
        isKhatmahValid(good.copyWith(completedDay: '2026-03-05')),
        isFalse,
        reason: 'a finished khatmah has every page read',
      );
    });
  });
}
