import 'dart:async';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:logger/logger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/utils/app_clock_provider.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/screens/prayer_screen.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart';

void main() {
  setUpAll(tz.initializeTimeZones);

  Location location() => getLocation('Europe/Oslo');
  DateTime noon(int month, int day) =>
      TZDateTime(location(), 2026, month, day, 12);

  ProviderContainer tromso(Stream<DateTime> clock, List<LogEvent> errors) {
    final settings = PrayerSettings.defaultSettings();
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
        prayerTimeInputsProvider.overrideWithValue(
          PrayerTimeInputs(
            method: settings.method,
            coordinates: Coordinates(69.65, 18.96),
            location: location(),
          ),
        ),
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

    Future<bool> at(int month, int day) async {
      // Two ticks, as the real clock gives one every second.
      for (var tick = 0; tick < 2; tick++) {
        clock.add(noon(month, day).add(Duration(seconds: tick)));
        await pumpEventQueue();
      }
      return container.read(prayerTimesUnavailableProvider);
    }

    expect(await at(1, 13), isFalse);
    expect(days.last, 20260113);
    expect(await at(1, 14), isTrue);
    expect(await at(1, 15), isTrue);
    // The day itself has times, but the night before it has none.
    expect(await at(1, 16), isTrue);
    expect(container.read(prayerDayIsLoadingProvider), isFalse);
    expect(await at(1, 17), isFalse);
    expect(days.last, 20260117);
    expect(errors.map((e) => '${e.message} ${e.error}'), isEmpty);
  });

  testWidgets('the Prayer screen says there are no times', (tester) async {
    final container = tromso(Stream.value(noon(1, 14)), []);
    addTearDown(container.dispose);
    var opened = 0;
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
            child: Scaffold(
              body: PrayerScreen(onOpenCalendar: () => opened++),
            ),
          ),
        ),
      ),
    );
    // Let the entrance timers of the first frame end.
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('No times for this day'), findsOneWidget);
    await tester.tap(find.byType(FButton));
    expect(opened, 1);
    await tester.pumpAndSettle();
  });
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
