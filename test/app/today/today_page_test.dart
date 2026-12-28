// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/app/today/today_quran_card.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_schedule/schedule_selected_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/screens/prayer_log_screen.dart';
import 'package:tawaq/feature/prayer/presentation/screens/prayer_screen.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/hero_header/prayer_hero_header.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_setup_alert.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/schedule_prayer_row.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/today/week_glance_card.dart';

import '../../feature/prayer/calendar/prayer_page_harness.dart';

Widget _page(BuildContext context) => PrayerScreen(
  onOpenCalendar: () => const PrayerCalendarRoute().go(context),
  onOpenLog: (day) =>
      PrayerLogRoute(day: day == null ? null : calendarDayKeyFromDate(day))
          .go(context),
  companions: const [Placeholder(key: ValueKey('companion'))],
);

/// Shows Today in a window of [size].
Future<PrayerPageHarness> _pump(
  WidgetTester tester, {
  required Size size,
  String language = 'en',
  double textScale = 1,
}) {
  // Breakpoints read the window, which the harness leaves at its default.
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  return PrayerPageHarness.pump(
    tester,
    language: language,
    size: size,
    textScale: textScale,
    path: '/prayer',
    prayerPage: _page,
  );
}

void main() {
  setUpAll(() async {
    await preparePrayerPages();
    await loadAppFonts();
  });

  test(
    'reading goes on from the last page unless the portion is elsewhere',
    () {
      expect(todayQuranPage(lastPage: 77), 77);
      expect(todayQuranPage(lastPage: 77, portion: (from: 70, to: 80)), 77);
      expect(todayQuranPage(lastPage: 300, portion: (from: 70, to: 80)), 70);
      expect(todayQuranPage(lastPage: 69, portion: (from: 70, to: 80)), 70);
    },
  );

  for (final language in ['en', 'ar']) {
    for (final (size, beside) in [
      (const Size(1440, 900), true),
      (const Size(1000, 760), true),
      (const Size(700, 800), false),
      (const Size(420, 800), false),
    ]) {
      testWidgets(
        '$language at $size shows the five prayers ${beside ? 'side by side' : 'in rows'}',
        (tester) async {
          await _pump(tester, size: size, language: language);
          expect(tester.takeException(), isNull);
          expect(find.byType(PrayerHeroHeader), findsOneWidget);
          expect(
            find.byType(SchedulePrayerRow),
            beside ? findsNothing : findsNWidgets(5),
          );
          if (beside) {
            final fajr = tester.getRect(
              find.byKey(const ValueKey('today-fajr')),
            );
            final isha = tester.getRect(
              find.byKey(const ValueKey('today-isha')),
            );
            expect(fajr.top, isha.top);
            expect(
              fajr.left < isha.left,
              language == 'en',
              reason: 'the day runs with the reading direction',
            );
          }
          expect(find.byKey(const ValueKey('companion')), findsOneWidget);
          expect(find.byType(WeekGlanceCard), findsOneWidget);
        },
      );
    }
  }

  testWidgets('large text does not overflow', (tester) async {
    for (final size in [const Size(1440, 900), const Size(420, 800)]) {
      await _pump(tester, size: size, textScale: 1.4);
      expect(tester.takeException(), isNull, reason: '$size');
    }
  });

  testWidgets('a day of the week card opens the log on that day', (
    tester,
  ) async {
    final page = await PrayerPageHarness.pump(
      tester,
      path: '/prayer',
      prayerPage: _page,
    );
    // The clock is on Saturday 26 December 2026.
    await tester.tap(find.text('Thu'));
    await pumpFrames(tester);
    expect(page.path, '/prayer/log');
    expect(find.byType(PrayerLogScreen), findsOneWidget);
    final day = page.container.read(scheduleSelectedDateProvider);
    expect((day.year, day.month, day.day), (2026, 12, 24));
    expect(tester.takeException(), isNull);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await pumpFrames(tester);
    expect(page.path, '/prayer');

    await tester.tap(find.byKey(const ValueKey('prayer-sidebar-log')));
    await pumpFrames(tester);
    expect(page.path, '/prayer/log');
  });

  testWidgets('the sidebar opens the log on today, from another day too', (
    tester,
  ) async {
    final page = await PrayerPageHarness.pump(
      tester,
      path: '/prayer/log?day=20261224',
      prayerPage: _page,
    );
    await pumpFrames(tester);
    int day() => calendarDayKeyFromDate(
      page.container.read(scheduleSelectedDateProvider),
    );
    expect(day(), 20261224);
    await tester.tap(find.byKey(const ValueKey('prayer-sidebar-log')));
    await pumpFrames(tester);
    expect(day(), 20261226);
  });

  testWidgets('without a location the other cards stay', (tester) async {
    await PrayerPageHarness.pump(
      tester,
      path: '/prayer',
      settings: PrayerSettings.defaultSettings(),
      prayerPage: _page,
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(PrayerSetupAlert), findsOneWidget);
    expect(find.byKey(const ValueKey('companion')), findsOneWidget);
    expect(find.byType(PrayerHeroHeader), findsNothing);
    expect(find.byType(WeekGlanceCard), findsNothing);
  });

  testWidgets('a narrow window reaches the calendar and the log', (
    tester,
  ) async {
    final page = await _pump(tester, size: const Size(560, 1000));
    await tester.ensureVisible(find.byKey(const ValueKey('prayer-open-log')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('prayer-open-log')));
    await pumpFrames(tester);
    expect(page.path, '/prayer/log');
    expect(tester.takeException(), isNull);
  });
}
