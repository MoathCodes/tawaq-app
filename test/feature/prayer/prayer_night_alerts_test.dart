import 'dart:async';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_dispatcher.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_readiness.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_scheduler_provider.dart';
import 'package:tawaq/core/audio/audio_player_provider.dart';
import 'package:tawaq/core/audio/audio_service.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/feature/prayer/domain/models/adhan_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_event.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_alert_kind.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_day_computer.dart';
import 'package:tawaq/feature/prayer/presentation/provider/adhan_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart';

class _MockCoordinator extends Mock implements PrayerAlertCoordinator {}

class _MockAudio extends Mock implements TawaqAudioService {}

class _RecordingDispatcher extends PrayerAlertDispatcher {
  final fired = <PrayerAlertEvent>[];

  @override
  PrayerAlertCoordinator build() => _MockCoordinator();

  @override
  Future<void> dispatch(PrayerAlertEvent event) async => fired.add(event);
}

class _ManualPrayerDay extends PrayerDay {
  final _controller = StreamController<PrayerDaySnapshot>.broadcast(sync: true);

  @override
  Stream<PrayerDaySnapshot> build() {
    ref.onDispose(_controller.close);
    return _controller.stream;
  }

  void push(PrayerDaySnapshot snapshot) => _controller.add(snapshot);
}

class _English extends LocaleNotifier {
  @override
  Future<String> build() async => 'en';
}

class _DefaultAdhan extends AdhanSettingsNotifier {
  @override
  Future<AdhanSettings> build() async => AdhanSettings.defaults();
}

/// Runs the real scheduler minute by minute with the app left open.
Future<List<PrayerAlertEvent>> _runScheduler({
  required PrayerSettings settings,
  required TZDateTime from,
  required TZDateTime to,
}) async {
  final inputs = PrayerTimeInputs(
    method: settings.method,
    coordinates: settings.coordinates,
    location: settings.location,
    adhanAdjustments: settings.adhanAdjustments,
  );
  final dispatcher = _RecordingDispatcher();
  final container = ProviderContainer(
    overrides: [
      prayerAlertsReadyProvider.overrideWithValue(true),
      prayerDayProvider.overrideWith(_ManualPrayerDay.new),
      effectivePrayerSettingsProvider.overrideWithValue(settings),
      adhanSettingsProvider.overrideWith(_DefaultAdhan.new),
      localeProvider.overrideWith(_English.new),
      prayerAlertDispatcherProvider.overrideWith(() => dispatcher),
      tawaqAudioServiceProvider.overrideWithValue(_MockAudio()),
    ],
  );
  addTearDown(container.dispose);
  container.listen(prayerAlertSchedulerProvider, (_, _) {});
  await container.read(adhanSettingsProvider.future);
  await container.read(localeProvider.future);
  final day = container.read(prayerDayProvider.notifier) as _ManualPrayerDay;

  PrayerDayBundle? bundle;
  int? bundleDay;
  for (
    var now = from;
    now.isBefore(to);
    now = now.add(const Duration(minutes: 1))
  ) {
    // Same caching rule as the live provider: computed once per calendar day.
    if (bundleDay != now.day) {
      bundleDay = now.day;
      bundle = computePrayerDayBundle(inputs: inputs, anchorNow: now);
    }
    day.push(
      PrayerDaySnapshot(now: now, location: settings.location, bundle: bundle!),
    );
    await Future<void>.delayed(Duration.zero);
  }
  return dispatcher.fired;
}

void main() {
  setUpAll(tz.initializeTimeZones);

  PrayerSettings settingsFor(
    String zone,
    Coordinates coordinates,
    CalculationMethod method,
  ) => PrayerSettings.defaultSettings().copyWith(
    location: getLocation(zone),
    coordinates: coordinates,
    method: method,
    iqamahSettings: {Prayer.isha: 20},
  );

  final london = Coordinates(51.5074, -0.1278);

  Iterable<PrayerAlertEvent> of(
    List<PrayerAlertEvent> fired,
    PrayerAlertKind kind,
    Prayer prayer,
  ) => fired.where((e) => e.kind == kind && e.prayer == prayer);

  test('isha after midnight fires its adhan and iqamah once', () async {
    final settings = settingsFor(
      'Europe/London',
      london,
      const MuslimWorldLeague(),
    );
    final location = settings.location;
    final fired = await _runScheduler(
      settings: settings,
      from: TZDateTime(location, 2026, 5, 25, 20),
      to: TZDateTime(location, 2026, 5, 26, 2, 15),
    );

    final adhan = of(fired, PrayerAlertKind.adhan, Prayer.isha).single;
    expect(adhan.scheduledTime.day, 26);
    expect(adhan.scheduledTime.hour, 0);
    expect(of(fired, PrayerAlertKind.adhan, Prayer.fajr), hasLength(1));
    expect(
      of(fired, PrayerAlertKind.iqamah, Prayer.isha).single.scheduledTime,
      adhan.scheduledTime.add(const Duration(minutes: 20)),
    );
  });

  test('isha that meets fajr never interrupts it', () async {
    final settings = settingsFor(
      'Europe/London',
      london,
      const MuslimWorldLeague(),
    );
    final location = settings.location;
    final fired = await _runScheduler(
      settings: settings,
      from: TZDateTime(location, 2026, 6, 21, 23),
      to: TZDateTime(location, 2026, 6, 22, 2, 15),
    );

    expect(of(fired, PrayerAlertKind.adhan, Prayer.fajr), hasLength(1));
    expect(fired.where((e) => e.prayer == Prayer.isha), isEmpty);
  });

  test('an isha iqamah that lands after fajr is not announced', () async {
    final settings = settingsFor(
      'Europe/London',
      london,
      const MuslimWorldLeague(),
    );
    final location = settings.location;
    final fired = await _runScheduler(
      settings: settings,
      from: TZDateTime(location, 2026, 5, 27, 23),
      to: TZDateTime(location, 2026, 5, 28, 2, 15),
    );

    expect(of(fired, PrayerAlertKind.adhan, Prayer.isha), hasLength(1));
    expect(of(fired, PrayerAlertKind.adhan, Prayer.fajr), hasLength(1));
    expect(of(fired, PrayerAlertKind.iqamah, Prayer.isha), isEmpty);
  });

  test('fajr that falls before midnight fires once', () async {
    final settings = settingsFor(
      'Europe/Moscow',
      Coordinates(67.4988, 64.0525),
      const UmmAlQura(),
    ).copyWith(iqamahSettings: {Prayer.fajr: 90});
    final location = settings.location;
    final fired = await _runScheduler(
      settings: settings,
      from: TZDateTime(location, 2026, 4, 10, 21),
      to: TZDateTime(location, 2026, 4, 11, 3),
    );

    final adhan = of(fired, PrayerAlertKind.adhan, Prayer.fajr).single;
    expect((adhan.scheduledTime.day, adhan.scheduledTime.hour), (10, 22));
    expect(of(fired, PrayerAlertKind.iqamah, Prayer.fajr), hasLength(1));
  });

  test('middle of the night before 00:00 fires on every night', () async {
    final settings = settingsFor(
      'Asia/Riyadh',
      Coordinates(24.7136, 46.6753),
      const UmmAlQura(),
    );
    final location = settings.location;
    final fired = await _runScheduler(
      settings: settings,
      from: TZDateTime(location, 2026, 12, 20, 21),
      to: TZDateTime(location, 2026, 12, 23, 3),
    );

    expect(
      of(
        fired,
        PrayerAlertKind.sunnah,
        Prayer.fajrAfter,
      ).map((e) => e.scheduledTime.day),
      [20, 21, 22],
    );
    expect(of(fired, PrayerAlertKind.adhan, Prayer.isha), hasLength(2));
    expect(of(fired, PrayerAlertKind.sunnah, Prayer.ishaBefore), hasLength(3));
  });

  group('daylight-saving days', () {
    // Computed just after midnight and cached, as the tray app does.
    PrayerDayBundle bundleAtMidnight(int month, int day, {int fajr = 4}) =>
        computePrayerDayBundle(
          inputs: PrayerTimeInputs(
            method: const MuslimWorldLeague(),
            coordinates: london,
            location: getLocation('Europe/London'),
            adhanAdjustments: {Prayer.fajr: fajr},
          ),
          anchorNow: TZDateTime(
            getLocation('Europe/London'),
            2026,
            month,
            day,
            0,
            0,
            1,
          ),
        );

    for (final (month, day) in [(3, 29), (3, 30), (10, 25), (10, 26)]) {
      test('2026-$month-$day keeps both nights on their own dates', () {
        final timeline = bundleAtMidnight(month, day).timeline;

        expect(timeline.ishaYesterday.day, day - 1);
        for (final (maghribToFajrPoint, fajr) in [
          (timeline.lastThirdYesterday, timeline.fajrToday),
          (timeline.lastThirdToday, timeline.fajrTomorrow),
        ]) {
          expect(maghribToFajrPoint.isBefore(fajr), isTrue);
          expect(
            fajr.difference(maghribToFajrPoint).inHours,
            inInclusiveRange(2, 5),
          );
        }
        expect(timeline.fajrTomorrow.day, day + 1);
      });
    }

    test('the next adhan after midnight is the isha still ahead', () {
      final location = getLocation('Europe/London');
      final glance = resolveNextAdhanGlance(
        PrayerDaySnapshot(
          now: TZDateTime(location, 2026, 5, 26, 0, 5),
          location: location,
          bundle: bundleAtMidnight(5, 26),
        ),
      )!;
      expect(glance.prayer, Prayer.isha);
      expect((glance.adhanTime.day, glance.adhanTime.hour), (26, 0));
    });

    test('the tray skips an isha that starts after fajr', () {
      final location = getLocation('Europe/London');
      for (final (day, hour) in [(21, 23), (22, 0)]) {
        final glance = resolveNextAdhanGlance(
          PrayerDaySnapshot(
            now: TZDateTime(location, 2026, 6, day, hour, 5),
            location: location,
            bundle: bundleAtMidnight(6, day, fajr: 0),
          ),
        )!;
        expect(glance.prayer, Prayer.fajr, reason: '$day June, $hour:05');
        expect(glance.adhanTime.day, 22);
      }
    });

    test('the fajr countdown accounts for the clock change', () {
      final location = getLocation('Europe/London');
      final evening = PrayerDaySnapshot(
        now: TZDateTime(location, 2026, 3, 28, 22),
        location: location,
        bundle: bundleAtMidnight(3, 28),
      );
      final nextDay = bundleAtMidnight(3, 29);

      final glance = resolveNextAdhanGlance(evening)!;
      expect(glance.prayer, Prayer.fajr);
      expect(
        glance.adhanTime.difference(nextDay.timeline.fajrToday).inSeconds.abs(),
        lessThan(2),
      );
    });
  });
}
