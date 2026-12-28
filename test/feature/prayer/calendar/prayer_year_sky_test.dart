import 'dart:ui';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_month.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_calendar_provider.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/calendar/prayer_year_sky.dart';
import 'package:timezone/timezone.dart';

import 'prayer_page_harness.dart';

void main() {
  setUpAll(() async {
    await preparePrayerPages();
    await loadAppFonts();
  });

  final sky = find.byKey(const ValueKey('prayer-year-sky'));

  /// The middle of day [index] of a year of [days].
  Offset dayAt(WidgetTester tester, int index, {int days = 365, bool rtl = false}) {
    final rect = tester.getRect(sky);
    final along = rect.width * (index + 0.5) / days;
    return Offset(rtl ? rect.right - along : rect.left + along, rect.center.dy);
  }

  for (final language in ['en', 'ar']) {
    final rtl = language == 'ar';
    testWidgets('a press, a drag and a month name open days ($language)', (
      tester,
    ) async {
      final page = await PrayerPageHarness.pump(
        tester,
        language: language,
        size: const Size(1440, 900),
      );
      final state = page.container.listen(
        prayerCalendarControllerProvider,
        (_, _) {},
      );
      PrayerCalendarMonth month() => state.read()!.month;
      int? selected() => state.read()!.selectedKey;

      // 1 March is the 60th day.
      await tester.tapAt(dayAt(tester, 59, rtl: rtl));
      await tester.pumpAndSettle();
      expect((month().year, month().month), (2026, 3));
      expect(selected(), 20260301);

      final drag = await tester.startGesture(dayAt(tester, 59, rtl: rtl));
      await drag.moveTo(dayAt(tester, 150, rtl: rtl));
      await drag.moveTo(dayAt(tester, 181, rtl: rtl));
      await drag.up();
      await tester.pumpAndSettle();
      expect(selected(), 20260701);

      await tester.tap(
        find.descendant(
          of: find.byType(PrayerYearSky),
          matching: find.byType(Text),
        ).first,
      );
      await tester.pumpAndSettle();
      expect((month().year, month().month), (2026, 1));
    });

    testWidgets('the pointer reads a day without opening it ($language)', (
      tester,
    ) async {
      final page = await PrayerPageHarness.pump(
        tester,
        language: language,
        size: const Size(1440, 900),
      );
      final state = page.container.listen(
        prayerCalendarControllerProvider,
        (_, _) {},
      );
      final before = state.read()!.month;
      final names = find.descendant(
        of: find.byType(PrayerYearSky),
        matching: find.byType(Text),
      );
      final quiet = names.evaluate().length;
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      for (final index in [0, 180, 364]) {
        await mouse.moveTo(dayAt(tester, index, rtl: rtl));
        await tester.pumpAndSettle();
        expect(names.evaluate().length, quiet + 4, reason: '$index');
        final readout = tester.getRect(
          find
              .descendant(
                of: find.byType(CustomSingleChildLayout),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final around = tester.getRect(sky);
        expect(readout.bottom, lessThan(around.top));
        expect(readout.left, greaterThanOrEqualTo(around.left));
        expect(readout.right, lessThanOrEqualTo(around.right));
      }
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(names.evaluate().length, quiet);
      expect(state.read()!.month, before);
    });
  }

  testWidgets('a short window keeps its room for the table', (tester) async {
    tester.view.physicalSize = const Size(1200, 700);
    addTearDown(tester.view.resetPhysicalSize);
    await PrayerPageHarness.pump(tester, size: const Size(1200, 700));
    expect(sky, findsNothing);
  });

  group('the light of a day', () {
    PrayerSettings at(String zone, double latitude, double longitude) =>
        riyadhSettings().copyWith(
          coordinates: Coordinates(latitude, longitude),
          location: getLocation(zone),
        );
    for (final (name, settings) in [
      ('Riyadh', riyadhSettings),
      ('London', () => at('Europe/London', 51.5074, -0.1278)),
      ('Tromso', () => at('Europe/Berlin', 69.6492, 18.9553)),
    ]) {
      testWidgets('goes forward through the whole year in $name', (
        tester,
      ) async {
        final page = await PrayerPageHarness.pump(
          tester,
          settings: settings(),
          size: const Size(1440, 900),
        );
        final days = await page.container.read(
          prayerCalendarYearProvider(PrayerCalendarPaging.gregorian, 2026)
              .future,
        );
        expect(days, hasLength(365));
        var drawn = 0;
        for (final (i, day) in days.indexed) {
          final column = yearSkyColumn(
            day,
            before: i == 0 ? null : days[i - 1],
          );
          if (column == null) continue;
          drawn++;
          expect(column, hasLength(12));
          expect(column.first.$1, 0);
          expect(column.last.$1, 1440);
          for (var stop = 1; stop < column.length; stop++) {
            expect(
              column[stop].$1,
              greaterThanOrEqualTo(column[stop - 1].$1),
              reason: '${day.key}',
            );
          }
        }
        expect(drawn, greaterThan(200));
        expect(tester.takeException(), isNull);
      });
    }
  });
}
