import 'dart:async';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/experimental/persist.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/onboarding/onboarding_screen.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/storage/settings_storage.dart';
import 'package:tawaq/core/utils/app_clock_provider.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/presentation/provider/hijri_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_schedule/prayer_schedule_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/screens/prayer_log_screen.dart';
import 'package:tawaq/feature/prayer/presentation/screens/prayer_screen.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/schedule_row/schedule_prayer_row.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/today/week_glance_card.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/hero_header/prayer_hero_header.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart';

void main() {
  setUpAll(() async {
    tz.initializeTimeZones();
    await initializeDateFormatting();
  });

  Location location() => getLocation('Europe/Oslo');
  DateTime noon(int month, int day) =>
      TZDateTime(location(), 2026, month, day, 12);

  ProviderContainer tromso(Stream<DateTime> clock, List<LogEvent> errors) {
    final settings = PrayerSettings.defaultSettings().copyWith(
      coordinates: Coordinates(69.65, 18.96),
      location: location(),
    );
    return ProviderContainer(
      overrides: [
        appClockProvider.overrideWith((ref) => clock),
        loggerProvider.overrideWithValue(
          Logger(
            filter: _Collect(errors),
            printer: SimplePrinter(),
          ),
        ),
        prayerSetupNeededProvider.overrideWithValue(null),
        deviceTimezoneLookupProvider.overrideWithValue(
          () async => location(),
        ),
        settingsStorageProvider.overrideWith((ref) async => Storage.inMemory()),
        prayerCompletionStoreProvider.overrideWith(_NoCompletions.new),
        effectivePrayerSettingsProvider.overrideWithValue(settings),
      ],
    );
  }

  test('days without times are quiet, and times return after them', () async {
    final clock = StreamController<DateTime>();
    final errors = <LogEvent>[];
    final container = tromso(clock.stream, errors);
    addTearDown(container.dispose);
    addTearDown(clock.close);
    final days = <int>[];
    container
      ..listen(prayerDayProvider, (_, next) {
        if (next.value case final day?) days.add(day.calendarDayKey);
      })
      ..listen(prayerDayIsLoadingProvider, (_, _) {});

    Future<PrayerTimesGap?> at(int month, int day) async {
      // Two ticks, as the real clock gives one every second.
      for (var tick = 0; tick < 2; tick++) {
        clock.add(noon(month, day).add(Duration(seconds: tick)));
        await pumpEventQueue();
      }
      return container.read(prayerTimesGapProvider);
    }

    expect(await at(1, 13), isNull);
    expect(days.last, 20260113);
    final hijriBefore = container.read(hijriClockProvider);
    expect(await at(1, 14), PrayerTimesGap.today);
    // Nothing keeps showing yesterday, and the date goes on.
    expect(container.read(prayerDayProvider).value, isNull);
    expect(container.read(prayerMinuteSnapshotProvider), isNull);
    expect(container.read(hijriClockProvider), isNot(hijriBefore));
    expect(container.read(hijriClockProvider), isNotEmpty);
    expect(await at(1, 15), PrayerTimesGap.today);
    // The day itself has times, but the night before it has none.
    expect(await at(1, 16), PrayerTimesGap.lastNight);
    expect(container.read(prayerDayIsLoadingProvider), isFalse);
    expect(await at(1, 17), isNull);
    expect(days.last, 20260117);
    // The week strip can still open a past day without times.
    expect(container.read(prayerScheduleProvider(20260115)), isEmpty);
    expect(errors.map((e) => '${e.message} ${e.error}'), isEmpty);
  });

  Future<void> show(
    WidgetTester tester,
    ProviderContainer container,
    Widget body,
  ) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: FTheme(
            data: buildAppTheme(
              palette: AppPalette.manuscript,
              themeMode: ThemeMode.light,
              touch: false,
              textScale: 1,
            ),
            child: Scaffold(body: body),
          ),
        ),
      ),
    );
    // Let the entrance timers of the first frame end.
    await tester.pump(const Duration(seconds: 2));
  }

  for (final (day, title) in [
    (14, 'No times for this day'),
    (16, 'Live times are paused today'),
  ]) {
    testWidgets('on $day January Prayer says "$title"', (tester) async {
      final container = tromso(Stream.value(noon(1, day)), []);
      addTearDown(container.dispose);
      var opened = 0;
      await show(
        tester,
        container,
        PrayerScreen(onOpenCalendar: () => opened++),
      );
      expect(find.text(title), findsOneWidget);
      expect(find.byType(PrayerHeroHeader), findsNothing);
      // Saved prayers do not need today's times.
      expect(find.byType(WeekGlanceCard), findsOneWidget);
      await tester.tap(find.text('Calendar').first);
      expect(opened, 1);
      await tester.pumpAndSettle();
    });
  }

  testWidgets('the log still opens days that had times', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1300, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final container = tromso(Stream.value(noon(1, 14)), []);
    addTearDown(container.dispose);
    Widget log(int? day) => PrayerLogScreen(
      onBack: () {},
      onSetLocation: () {},
      onSetMethod: () {},
      day: day,
    );
    await show(tester, container, log(20260113));
    expect(find.byType(SchedulePrayerRow), findsNWidgets(5));
    await show(tester, container, log(null));
    expect(find.byType(SchedulePrayerRow), findsNothing);
    expect(find.textContaining('At this latitude'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('setup can finish on a day without times', (tester) async {
    final container = tromso(Stream.value(noon(1, 14)), []);
    addTearDown(container.dispose);
    await show(tester, container, const OnboardingFinishStep());
    expect(tester.takeException(), isNull);
    expect(find.byType(FAlert), findsOneWidget);
  });
}

class _NoCompletions extends PrayerCompletionStore {
  @override
  Future<Map<int, List<PrayerCompletion>>> build() async => const {};
}

class _Collect extends LogFilter {
  new(this.events);
  final List<LogEvent> events;

  @override
  bool shouldLog(LogEvent event) {
    if (event.level.value >= Level.warning.value) events.add(event);
    return false;
  }
}
