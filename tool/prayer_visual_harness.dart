/// Pictures of the prayer calendar and Qibla pages with the bundled fonts.
///
/// Run from the repository root with:
///
///   SHOTS=/tmp/prayer fvm flutter test tool/prayer_visual_harness.dart
///
/// Add `--name <part of a shot name>` to draw only some of them.
library;

import 'dart:io';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart' show FLucideIcons;
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_month.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/presentation/export/prayer_calendar_print_page.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_calendar_labels.dart';
import 'package:tawaq/feature/prayer/presentation/provider/date_formatter.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_calendar_provider.dart';
import 'package:tawaq/feature/prayer/presentation/screens/prayer_screen.dart';
import 'package:tawaq/feature/settings/presentation/widgets/prayer_section/sections/time_section.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:timezone/timezone.dart';

import '../test/feature/prayer/calendar/prayer_page_harness.dart';

const _wide = Size(1600, 1000);
const _narrow = Size(900, 760);
const _calendar = '/prayer/calendar';
const _qibla = '/prayer/qibla';

void main() {
  final folder = Platform.environment['SHOTS'] ?? '/tmp/prayer-shots';

  setUpAll(() async {
    Directory(folder).createSync(recursive: true);
    await preparePrayerPages();
    await loadAppFonts();
  });

  void shot(
    String name, {
    String path = _calendar,
    String language = 'en',
    Size size = _wide,
    bool dark = false,
    double textScale = 1,
    PrayerSettings Function()? settings,
    DateTime? now,
    WidgetBuilder? prayerPage,
    Future<void> Function(WidgetTester tester, PrayerPageHarness page)? then,
  }) {
    testWidgets(name, (tester) async {
      final page = await PrayerPageHarness.pump(
        tester,
        path: path,
        language: language,
        size: size,
        theme: dark ? ThemeMode.dark : ThemeMode.light,
        textScale: textScale,
        settings: settings?.call(),
        now: now,
        prayerPage: prayerPage,
      );
      await then?.call(tester, page);
      if (prayerPage == null) {
        await tester.pumpAndSettle();
      } else {
        await pumpFrames(tester);
      }
      expect(tester.takeException(), isNull);
      await page.capture(tester, '$folder/$name.png');
    });
  }

  Future<void> open(
    WidgetTester tester,
    PrayerPageHarness page,
    PrayerCalendarPaging paging,
    int year,
    int month, {
    int? select,
  }) async {
    page.container.read(prayerCalendarControllerProvider.notifier)
      ..open(PrayerCalendarMonth(paging: paging, year: year, month: month))
      ..select(select);
  }

  PrayerSettings tromso() => riyadhSettings().copyWith(
    locationName: 'Tromsø',
    coordinates: Coordinates(69.6492, 18.9553),
    location: getLocation('Europe/Berlin'),
    method: CalculationMethod.muslimWorldLeague,
  );

  for (final language in ['en', 'ar']) {
    for (final dark in [false, true]) {
      final mode = dark ? 'dark' : 'light';
      shot('calendar-$language-$mode-1600', language: language, dark: dark);
      shot(
        'calendar-$language-$mode-900',
        language: language,
        dark: dark,
        size: _narrow,
        then: (tester, page) => open(
          tester,
          page,
          PrayerCalendarPaging.gregorian,
          2026,
          12,
          select: 20261227,
        ),
      );
      shot(
        'qibla-$language-$mode-1600',
        path: _qibla,
        language: language,
        dark: dark,
      );
      shot(
        'qibla-$language-$mode-900',
        path: _qibla,
        language: language,
        dark: dark,
        size: _narrow,
      );
    }
    shot(
      'calendar-$language-hijri-dhul-hijjah',
      language: language,
      then: (tester, page) => open(
        tester,
        page,
        PrayerCalendarPaging.hijri,
        1447,
        12,
        select: 20260526,
      ),
    );
    shot(
      'calendar-$language-large-text-900',
      language: language,
      size: _narrow,
      textScale: 1.4,
    );
    shot(
      'calendar-$language-large-text-1600',
      language: language,
      textScale: 1.4,
    );
    shot(
      'calendar-$language-high-latitude',
      language: language,
      settings: tromso,
      now: DateTime.utc(2026, 5, 17, 10),
    );
    shot(
      'calendar-$language-month-picker',
      language: language,
      size: _narrow,
      then: (tester, page) =>
          tester.tap(find.byKey(const ValueKey('prayer-calendar-month'))),
    );
    shot(
      'calendar-$language-export-menu',
      language: language,
      size: _narrow,
      then: (tester, page) =>
          tester.tap(find.byKey(const ValueKey('prayer-calendar-export'))),
    );
  }
  for (final language in ['en', 'ar']) {
    for (final size in [_wide, _narrow]) {
      shot(
        'prayer-screen-$language-${size.width.round()}',
        path: '/prayer',
        language: language,
        size: size,
        prayerPage: (context) => PrayerScreen(
          onOpenCalendar: () => const PrayerCalendarRoute().go(context),
          onOpenQibla: () => const QiblaRoute().go(context),
        ),
      );
    }
    shot(
      'settings-hijri-$language-900',
      path: '/prayer',
      language: language,
      size: _narrow,
      prayerPage: (_) => const SingleChildScrollView(
        padding: EdgeInsets.all(24),
        child: PrayerTimeSettings(),
      ),
      then: (tester, page) async {
        await tester.ensureVisible(
          find.byKey(const ValueKey('hijri-adjustment-value')),
        );
        await pumpFrames(tester);
        await tester.tap(find.byIcon(FLucideIcons.plus).first);
      },
    );
    testWidgets('print-page-$language', (tester) async {
      final page = await PrayerPageHarness.pump(tester, language: language);
      final labels = PrayerCalendarLabels(
        lookupAppLocalizations(Locale(language)),
      );
      final days = page.container.read(prayerCalendarDaysProvider).value!;
      await tester.runAsync(() async {
        final png = await PrayerCalendarPrintPage(
          title: labels.monthTitle(
            page.container.read(prayerCalendarControllerProvider)!.month,
          ),
          subtitle: labels.otherCalendarSpan(
            PrayerCalendarPaging.gregorian,
            days,
          ),
          footer: labels.hijriSource(0),
          days: days,
          labels: labels,
          timeFormat: page.container.read(timeFormatterProvider),
        ).png();
        await File('$folder/print-page-$language.png').writeAsBytes(png);
      });
    });
  }
  shot(
    'calendar-en-no-location',
    settings: PrayerSettings.defaultSettings,
    size: _narrow,
  );
  shot('qibla-en-large-text-900', path: _qibla, size: _narrow, textScale: 1.4);
}
