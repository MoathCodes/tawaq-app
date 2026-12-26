import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/core/utils/app_clock_provider.dart';
import 'package:tawaq/core/utils/calendar_day_provider.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart';

void main() {
  setUpAll(tz.initializeTimeZones);

  Future<List<DateTime?>> daysIn(String zone, List<DateTime> instants) async {
    final location = getLocation(zone);
    final clock = StreamController<DateTime>();
    final container = ProviderContainer(
      overrides: [
        appClockProvider.overrideWith((ref) => clock.stream),
        calendarWallClockProvider.overrideWithValue(
          (instant) => TZDateTime.from(instant, location),
        ),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(clock.close);
    final days = <DateTime?>[];
    container.listen(calendarTodayProvider, (_, next) => days.add(next));
    for (final instant in instants) {
      clock.add(instant);
      await pumpEventQueue();
    }
    return days;
  }

  test("the day turns at the prayer location's midnight", () async {
    // Riyadh is UTC+3, so its midnight is 21:00 UTC.
    final days = await daysIn('Asia/Riyadh', [
      DateTime.utc(2026, 3, 1, 20, 59),
      DateTime.utc(2026, 3, 1, 21),
      DateTime.utc(2026, 3, 2, 10),
    ]);
    expect(days, [DateTime.utc(2026, 3, 1), DateTime.utc(2026, 3, 2)]);
  });

  test('a clock change neither skips nor repeats a day', () async {
    // New York: 23 hours on 8 March 2026, 25 hours on 1 November 2026.
    for (final (month, day) in [(3, 7), (10, 31)]) {
      final start = DateTime.utc(2026, month, day, 12);
      final days = await daysIn('America/New_York', [
        for (var hour = 0; hour < 72; hour++) start.add(Duration(hours: hour)),
      ]);
      expect(days, [
        for (var offset = 0; offset < 4; offset++)
          DateTime.utc(2026, month, day + offset),
      ]);
      expect(days.last!.difference(days.first!).inDays, 3);
    }
  });
}
