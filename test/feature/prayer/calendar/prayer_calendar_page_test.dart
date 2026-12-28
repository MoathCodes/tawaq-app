// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'dart:io';

import 'package:adhan_dart/adhan_dart.dart';
// Only the platform interface can answer the folder window in a test.
// ignore: depend_on_referenced_packages
import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
// Only the platform interface can redirect the Downloads folder in a test.
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_month.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_calendar_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/calendar/prayer_calendar_day_detail.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/calendar/prayer_calendar_table.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_setup_alert.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:timezone/timezone.dart';

import 'prayer_page_harness.dart';

const _wide = Size(1600, 1000);
const _narrow = Size(900, 760);
final _monthButton = find.byKey(const ValueKey('prayer-calendar-month'));

/// A month in the picker. The year below names the months too.
Finder _inPicker(String month) => find.text(month).first;

final _yearField = find.byKey(const ValueKey('prayer-calendar-year'));

/// Present only when the table is wider than the page.
final _sideways = find.descendant(
  of: find.byType(PrayerCalendarTable),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is SingleChildScrollView &&
        widget.scrollDirection == Axis.horizontal,
  ),
);
final _exportButton = find.byKey(const ValueKey('prayer-calendar-export'));

class _Downloads extends PathProviderPlatform {
  _Downloads(this.path);
  final String path;

  @override
  Future<String?> getDownloadsPath() async => path;
}

class _Picker extends FileSelectorPlatform {
  _Picker(this.path);
  final String path;

  @override
  Future<String?> getDirectoryPathWithOptions(
    FileDialogOptions options,
  ) async => path;
}

void main() {
  setUpAll(() async {
    await preparePrayerPages();
    await loadAppFonts();
  });

  PrayerCalendarView view(PrayerPageHarness page) =>
      page.container.read(prayerCalendarControllerProvider)!;

  /// The row of [date] ("26 Dec"), and that it is inside the visible table.
  void expectRowVisible(WidgetTester tester, String date) {
    final row = tester.getRect(find.text(date).first);
    final table = tester.getRect(find.byType(PrayerCalendarTable));
    expect(row.top, greaterThan(table.top), reason: date);
    expect(row.bottom, lessThan(table.bottom), reason: date);
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }

  group('routes', () {
    test('are typed sub-routes of the Prayer screen', () {
      expect(const PrayerCalendarRoute().location, '/prayer/calendar');
      final router = GoRouter(routes: $appRoutes);
      addTearDown(router.dispose);
      final match = router.configuration.findMatch(
        Uri.parse('/prayer/calendar'),
      );
      expect(match.isError, isFalse);
      expect(match.uri.path, '/prayer/calendar');
    });

    test('keep Prayer selected in the sidebar, and only Prayer', () {
      const prayer = PrayerRoute();
      expect(prayer.containsLocation('/prayer'), isTrue);
      expect(prayer.containsLocation('/prayer/calendar'), isTrue);
      expect(prayer.containsLocation('/prayers'), isFalse);
      expect(const QuranRoute().containsLocation('/prayer/calendar'), isFalse);
      expect(prayer.containsLocation(null), isFalse);
    });

    for (final (button, path) in [
      ('prayer-open-calendar', '/prayer/calendar'),
      ('prayer-sidebar-calendar', '/prayer/calendar'),
    ]) {
      testWidgets('$button opens $path, and leaves by the button or Escape', (
        tester,
      ) async {
        final page = await PrayerPageHarness.pump(tester, path: '/prayer');
        for (final leave in [
          () => tester.tap(find.byIcon(FLucideIcons.arrowLeft)),
          () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        ]) {
          await tester.tap(find.byKey(ValueKey(button)));
          await tester.pumpAndSettle();
          expect(page.path, path);
          await leave();
          await tester.pumpAndSettle();
          expect(page.path, '/prayer');
        }
      });
    }
  });

  for (final language in ['en', 'ar']) {
    for (final size in [_wide, _narrow]) {
      testWidgets('$language at ${size.width.round()} shows the month', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(Locale(language));
        final page = await PrayerPageHarness.pump(
          tester,
          language: language,
          size: size,
        );
        expect(tester.takeException(), isNull);
        final (today, tomorrow) = language == 'en'
            ? ('26 Dec', '27 Dec')
            : ('٢٦ ديسمبر', '٢٧ ديسمبر');
        expectRowVisible(tester, today);
        expect(
          find.descendant(
            of: find.byType(PrayerCalendarTable),
            matching: find.text(l10n.prayerCalendarToday),
          ),
          // The Arabic heading of the weekday column is the same word.
          findsNWidgets(language == 'ar' ? 2 : 1),
        );
        // Every time column fits without scrolling _sideways.
        expect(_sideways, findsNothing);

        final wide = size == _wide;
        expect(
          find.byType(PrayerCalendarDayDetail),
          wide ? findsOneWidget : findsNothing,
        );
        await tester.tap(find.text(tomorrow));
        await tester.pumpAndSettle();
        expect(view(page).selectedKey, 20261227);
        final detail = tester.widget<PrayerCalendarDayDetail>(
          find.byType(PrayerCalendarDayDetail),
        );
        expect(detail.day.key, 20261227);
        expect(detail.inline, !wide);
        for (final text in [
          l10n.prayerCalendarFastLength,
          l10n.prayerCalendarMiddleOfNight,
          l10n.prayerCalendarLastThird,
        ]) {
          expect(find.text(text), findsOneWidget);
        }
        // Both times belong to the night after the chosen day.
        expect(find.text(l10n.prayerCalendarNightSection), findsNWidgets(2));

        // Pressing it again closes it only where it opened under the row.
        await tester.tap(find.text(tomorrow).first);
        await tester.pumpAndSettle();
        expect(
          find.byType(PrayerCalendarDayDetail),
          wide ? findsOneWidget : findsNothing,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('$language fits large text in a narrow window', (tester) async {
      await PrayerPageHarness.pump(
        tester,
        language: language,
        size: _narrow,
        textScale: 1.4,
      );
      expect(tester.takeException(), isNull);
      expect(_sideways, findsNothing);
    });
  }

  testWidgets('keys turn pages and move between days', (tester) async {
    final page = await PrayerPageHarness.pump(tester, size: _narrow);
    await press(tester, LogicalKeyboardKey.pageDown);
    expect(view(page).month.month, 1);
    expect(view(page).month.year, 2027);
    await press(tester, LogicalKeyboardKey.pageUp);
    await press(tester, LogicalKeyboardKey.pageUp);
    expect(view(page).month.month, 11);
    await press(tester, LogicalKeyboardKey.home);
    expect(view(page).month.month, 12);
    expect(view(page).selectedKey, 20261226);
    for (var i = 0; i < 6; i++) {
      await press(tester, LogicalKeyboardKey.arrowDown);
    }
    expect(view(page).selectedKey, 20270101);
    expect(view(page).month.year, 2027);
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(view(page).selectedKey, 20261231);
    expectRowVisible(tester, '31 Dec');
    // The keys still work after a click moved the focus to a button.
    await tester.tap(find.byIcon(FLucideIcons.chevronRight));
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.pageDown);
    expect(view(page).month.month, 2);
  });

  testWidgets('the next month never shows at the last one\'s scroll place', (
    tester,
  ) async {
    await PrayerPageHarness.pump(tester, size: _narrow);
    double offset() => tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(PrayerCalendarTable),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .pixels;
    // Today is late in the month, so its page opens scrolled.
    expect(offset(), greaterThan(0));
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (find.text('15 Jan').evaluate().isNotEmpty) break;
    }
    expect(find.text('15 Jan'), findsOneWidget);
    expect(offset(), 0);
    await tester.pumpAndSettle();
  });

  testWidgets('paging by Hijri months stays around the same day', (
    tester,
  ) async {
    final page = await PrayerPageHarness.pump(tester);
    await tester.tap(find.text('Hijri months'));
    await tester.pumpAndSettle();
    expect(find.text('Rajab 1448 AH'), findsOneWidget);
    expectRowVisible(tester, '26 Dec');
    await tester.tap(find.byIcon(FLucideIcons.chevronRight));
    await tester.pumpAndSettle();
    expect(find.text("Sha'ban 1448 AH").evaluate().length, lessThan(2));
    expect(view(page).month.month, 8);
    await tester.tap(find.text('Gregorian months'));
    await tester.pumpAndSettle();
    expect(view(page).month.paging, PrayerCalendarPaging.gregorian);
  });

  group('month picker', () {
    testWidgets('closes on Escape, outside and its button, and reopens', (
      tester,
    ) async {
      final page = await PrayerPageHarness.pump(tester, size: _narrow);
      for (final close in [
        () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        () => tester.tapAt(const Offset(600, 700)),
        () => tester.tap(_monthButton, warnIfMissed: false),
      ]) {
        await tester.tap(_monthButton);
        await tester.pumpAndSettle();
        expect(_yearField, findsOneWidget);
        await close();
        await tester.pumpAndSettle();
        expect(_yearField, findsNothing);
        // The first Escape belongs to the picker, not the page.
        expect(page.path, '/prayer/calendar');
      }
      await press(tester, LogicalKeyboardKey.escape);
      expect(page.path, '/prayer');
    });

    testWidgets('opens any month of a typed year, and refuses a bad one', (
      tester,
    ) async {
      final page = await PrayerPageHarness.pump(tester, size: _narrow);
      await tester.tap(_monthButton);
      await tester.pumpAndSettle();
      await tester.enterText(_yearField, '1700');
      await tester.pumpAndSettle();
      expect(find.text('Enter a year from 1938 to 2076.'), findsOneWidget);
      await tester.tap(_inPicker('March'));
      await tester.pumpAndSettle();
      expect(view(page).month.year, 2026);

      await tester.enterText(_yearField, '2030');
      await tester.pumpAndSettle();
      await tester.tap(_inPicker('March'));
      await tester.pumpAndSettle();
      expect((view(page).month.year, view(page).month.month), (2030, 3));
      expect(_yearField, findsNothing);
      expect(find.text('31 Mar'), findsOneWidget);
    });

    testWidgets('stays inside the page and reads Arabic digits', (
      tester,
    ) async {
      final page = await PrayerPageHarness.pump(
        tester,
        size: _narrow,
        language: 'ar',
      );
      await tester.tap(_monthButton);
      await tester.pumpAndSettle();
      // The sidebar covers the last 105 pixels.
      expect(tester.getRect(_inPicker('يناير')).right, lessThan(795));
      await tester.enterText(_yearField, '٢٠٣٠');
      await tester.pumpAndSettle();
      await tester.tap(_inPicker('مارس'));
      await tester.pumpAndSettle();
      expect((view(page).month.year, view(page).month.month), (2030, 3));
    });
  });

  testWidgets('a new Hijri adjustment moves the open calendar', (tester) async {
    final page = await PrayerPageHarness.pump(
      tester,
      settings: riyadhSettings().copyWith(hijriAdjustmentDays: 1),
    );
    expect(find.textContaining('18 Rajab'), findsWidgets);
    expect(find.textContaining('set 1 day ahead'), findsOneWidget);
    page.container.read(prayerSettingsProvider.notifier).setHijriAdjustment(-1);
    await tester.pumpAndSettle();
    final detail = tester.widget<PrayerCalendarDayDetail>(
      find.byType(PrayerCalendarDayDetail),
    );
    expect(detail.day.key, 20261226);
    expect(detail.day.hijriDay, 16);
  });

  testWidgets('the export menu closes on Escape and outside, then reopens', (
    tester,
  ) async {
    final page = await PrayerPageHarness.pump(tester, size: _narrow);
    final item = find.text('Copy as text');
    for (final close in [
      () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
      () => tester.tapAt(const Offset(300, 700)),
      () => tester.tap(_exportButton, warnIfMissed: false),
    ]) {
      await tester.tap(_exportButton);
      await tester.pumpAndSettle();
      expect(item, findsOneWidget);
      await close();
      await tester.pumpAndSettle();
      expect(item, findsNothing);
      expect(page.path, '/prayer/calendar');
    }
    await press(tester, LogicalKeyboardKey.escape);
    expect(page.path, '/prayer');
  });

  group('states', () {
    testWidgets('no location asks for one and opens its settings', (
      tester,
    ) async {
      final page = await PrayerPageHarness.pump(
        tester,
        path: '/prayer/calendar',
        settings: PrayerSettings.defaultSettings(),
        size: _narrow,
      );
      expect(find.byType(PrayerSetupAlert), findsOneWidget);
      expect(_exportButton, findsNothing);
      await tester.tap(find.text('Open setup'));
      await tester.pumpAndSettle();
      expect(find.textContaining('/settings'), findsOneWidget);
      page.router.pop();
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.escape);
      expect(page.path, '/prayer');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('polar days open without times', (tester) async {
      await PrayerPageHarness.pump(
        tester,
        now: DateTime.utc(2026, 5, 17, 10),
        settings: riyadhSettings().copyWith(
          coordinates: Coordinates(69.6492, 18.9553),
          location: getLocation('Europe/Berlin'),
          method: CalculationMethod.muslimWorldLeague,
        ),
      );
      expect(find.text('No times for this day'), findsNWidgets(3));
      expect(find.textContaining('≈ marks an estimated time'), findsOneWidget);
      expect(find.textContaining('Follow your local mosque'), findsOneWidget);
    });
  });

  group('export', () {
    late Directory folder;
    final original = PathProviderPlatform.instance;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('calendar-export-test-');
      PathProviderPlatform.instance = _Downloads(folder.path);
    });
    tearDown(() {
      PathProviderPlatform.instance = original;
      folder.deleteSync(recursive: true);
    });

    /// Chooses [item] and waits, in real time, for [file] to be complete.
    Future<File> export(WidgetTester tester, String item, String file) async {
      await tester.tap(_exportButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      final result = File('${folder.path}/$file');
      for (var i = 0; i < 100; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
        if (find.text('Calendar saved').evaluate().isNotEmpty) break;
      }
      expect(find.text('Calendar saved'), findsWidgets);
      expect(result.existsSync(), isTrue, reason: '${folder.listSync()}');
      return result;
    }

    testWidgets('saves each format and never overwrites a file', (
      tester,
    ) async {
      await PrayerPageHarness.pump(tester);
      const name = 'tawaq-prayer-times-gregorian-2026-12';
      final csv = await export(tester, 'Spreadsheet (CSV)', '$name.csv');
      expect(csv.readAsStringSync(), contains('2026-12-26,Sat,17 Rajab'));
      csv.writeAsStringSync('mine');
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      await export(tester, 'Spreadsheet (CSV)', '$name (2).csv');
      expect(csv.readAsStringSync(), 'mine');
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      final ics = await export(tester, 'Calendar file (ICS)', '$name.ics');
      expect(ics.readAsStringSync(), contains('DTSTART:20261226T0211'));
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      final pdf = await export(tester, 'Printable page (PDF)', '$name.pdf');
      expect(String.fromCharCodes(pdf.readAsBytesSync().take(5)), '%PDF-');
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      final image = await export(tester, 'Save image', '$name.png');
      expect(image.readAsBytesSync().skip(1).take(3), 'PNG'.codeUnits);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    testWidgets('a PDF goes to a chosen folder when Downloads refuses', (
      tester,
    ) async {
      final picker = FileSelectorPlatform.instance;
      addTearDown(() => FileSelectorPlatform.instance = picker);
      FileSelectorPlatform.instance = _Picker(folder.path);
      PathProviderPlatform.instance = _Downloads('${folder.path}/missing');
      await PrayerPageHarness.pump(tester);
      final pdf = await export(
        tester,
        'Printable page (PDF)',
        'tawaq-prayer-times-gregorian-2026-12.pdf',
      );
      expect(String.fromCharCodes(pdf.readAsBytesSync().take(5)), '%PDF-');
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    testWidgets('says when the file could not be saved', (tester) async {
      PathProviderPlatform.instance = _Downloads('${folder.path}/missing');
      await PrayerPageHarness.pump(tester);
      await tester.tap(_exportButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Spreadsheet (CSV)'));
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('Could not save the file. Try again.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });

    testWidgets('copies the month as text', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await PrayerPageHarness.pump(tester);
      await tester.tap(_exportButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy as text'));
      await tester.pumpAndSettle();
      expect(copied, contains('Sat 26 Dec (17 Rajab): '));
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });
  });
}
