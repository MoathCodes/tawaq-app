// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'dart:async';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/app/desktop/alerts/prayer_alert_readiness.dart';
import 'package:tawaq/app/desktop/alerts/reminder_scheduler_provider.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/feature/prayer/domain/models/adhan_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/domain/reminders/reminder_planner.dart';
import 'package:tawaq/feature/prayer/domain/reminders/reminder_settings.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_day_computer.dart';
import 'package:tawaq/feature/prayer/presentation/provider/adhan_settings_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/provider/reminder_settings_provider.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart';

const _everything = ReminderSettings(
  beforeAdhanMinutes: 10,
  morningAdhkar: true,
  eveningAdhkar: true,
  fridayKahf: true,
  fastMondayThursday: true,
  fastWhiteDays: true,
  fastAshura: true,
  fastArafah: true,
);

class _Day extends PrayerDay {
  final _controller = StreamController<PrayerDaySnapshot>.broadcast(sync: true);

  @override
  Stream<PrayerDaySnapshot> build() {
    ref.onDispose(_controller.close);
    return _controller.stream;
  }

  void push(PrayerDaySnapshot snapshot) => _controller.add(snapshot);
}

class _Locale extends LocaleNotifier {
  _Locale(this.code);
  final String code;

  @override
  Future<String> build() async => code;
}

class _Adhan extends AdhanSettingsNotifier {
  _Adhan({required this.muted});
  final bool muted;

  @override
  Future<AdhanSettings> build() async =>
      AdhanSettings.defaults().copyWith(muteAll: muted);
}

class _Reminders extends ReminderSettingsNotifier {
  _Reminders(this.initial);
  final ReminderSettings initial;

  @override
  Future<ReminderSettings> build() async => initial;
}

void main() {
  setUpAll(() async {
    tz.initializeTimeZones();
    // Flutter's own date data decides which digits the app shows.
    await GlobalMaterialLocalizations.delegate.load(const Locale('ar'));
  });

  late PrayerSettings place;
  late Location zone;
  setUp(() {
    zone = getLocation('Asia/Riyadh');
    place = PrayerSettings.defaultSettings().copyWith(
      location: zone,
      coordinates: Coordinates(24.7136, 46.6753),
      timezoneResolved: true,
    );
  });

  PrayerDaySnapshot at(TZDateTime now) => PrayerDaySnapshot(
    now: now,
    location: now.location,
    bundle: computePrayerDayBundle(
      inputs: PrayerTimeInputs(
        method: place.method,
        coordinates: place.coordinates,
        location: now.location,
        adhanAdjustments: place.adhanAdjustments,
      ),
      anchorNow: now,
    ),
  );

  Future<List<String>> run({
    required TZDateTime from,
    required TZDateTime to,
    ReminderSettings settings = _everything,
    Duration step = const Duration(minutes: 1),
    String language = 'en',
    bool muted = false,
  }) async {
    final shown = <String>[];
    final container = ProviderContainer(
      overrides: [
        prayerAlertsReadyProvider.overrideWithValue(true),
        prayerDayProvider.overrideWith(_Day.new),
        effectivePrayerSettingsProvider.overrideWithValue(place),
        adhanSettingsProvider.overrideWith(() => _Adhan(muted: muted)),
        reminderSettingsProvider.overrideWith(() => _Reminders(settings)),
        localeProvider.overrideWith(() => _Locale(language)),
        showReminderProvider.overrideWithValue(
          ({
            required title,
            required body,
            required openLabel,
            required location,
          }) async => shown.add('$title | $body | $location'),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(reminderSchedulerProvider, (_, _) {});
    await container.read(adhanSettingsProvider.future);
    await container.read(reminderSettingsProvider.future);
    await container.read(localeProvider.future);
    final day = container.read(prayerDayProvider.notifier) as _Day;
    for (var now = from; !now.isAfter(to); now = now.add(step)) {
      day.push(at(now));
      await Future<void>.delayed(Duration.zero);
    }
    return shown;
  }

  group('planReminders', () {
    List<PlannedReminder> plan(
      int year,
      int month,
      int day, {
      ReminderSettings settings = _everything,
      int hijriAdjustmentDays = 0,
    }) => planReminders(
      day: at(TZDateTime(zone, year, month, day, 12)),
      settings: settings,
      hijriAdjustmentDays: hijriAdjustmentDays,
    );
    List<FastingReason> fasting(List<PlannedReminder> plan) => [
      for (final reminder in plan.whereType<FastingReminder>())
        ...reminder.reasons,
    ];

    test('plans nothing until something is turned on', () {
      expect(plan(2026, 12, 25, settings: const ReminderSettings()), isEmpty);
    });

    test('comes before every adhan, and stops being useful at the adhan', () {
      final day = at(TZDateTime(zone, 2026, 12, 26, 12));
      final before = plan(2026, 12, 26).whereType<BeforeAdhanReminder>();
      expect(before.map((r) => r.prayer), [
        Prayer.isha,
        Prayer.fajr,
        Prayer.dhuhr,
        Prayer.asr,
        Prayer.maghrib,
        Prayer.isha,
        Prayer.fajr,
      ]);
      expect(before.first.expires, day.timeline.ishaYesterday);
      for (final reminder in before) {
        expect(
          reminder.expires.difference(reminder.due),
          const Duration(minutes: 10),
        );
      }
    });

    test('al-Kahf comes on Friday only', () {
      // 25 December 2026 is a Friday.
      expect(plan(2026, 12, 25).whereType<KahfReminder>(), hasLength(1));
      expect(plan(2026, 12, 24).whereType<KahfReminder>(), isEmpty);
      expect(plan(2026, 12, 26).whereType<KahfReminder>(), isEmpty);
    });

    test('fasting is announced the evening before', () {
      // Sunday 27 December, before Monday 28.
      final sunday = plan(2026, 12, 27);
      expect(fasting(sunday), [FastingReason.monday]);
      final reminder = sunday.whereType<FastingReminder>().single;
      final day = at(TZDateTime(zone, 2026, 12, 27, 12));
      expect(reminder.due, day.timeline.maghribToday.add(kReminderDelay));
      expect(reminder.expires, day.timeline.fajrTomorrow);

      expect(fasting(plan(2026, 12, 26)), isEmpty);
      // 13 Rajab 1448 is Tuesday 22 December.
      expect(fasting(plan(2026, 12, 21)), [FastingReason.whiteDay]);
      // 15 Rajab is also a Thursday.
      expect(fasting(plan(2026, 12, 23)), [
        FastingReason.whiteDay,
        FastingReason.thursday,
      ]);
    });

    test('follows the Hijri correction', () {
      expect(fasting(plan(2026, 12, 20, hijriAdjustmentDays: 1)), [
        FastingReason.whiteDay,
        FastingReason.monday,
      ]);
    });

    test('never suggests a day of Ramadan, Eid or Tashriq', () {
      var checked = 0;
      for (
        var day = DateTime.utc(2027, 2);
        day.isBefore(DateTime.utc(2027, 6, 15));
        day = DateTime.utc(day.year, day.month, day.day + 1)
      ) {
        // Eid al-Fitr 1448 is 9 March 2027, and Eid al-Adha 16 May 2027.
        final tomorrow = DateTime.utc(day.year, day.month, day.day + 1);
        final ramadan =
            !tomorrow.isBefore(DateTime.utc(2027, 2, 8)) &&
            !tomorrow.isAfter(DateTime.utc(2027, 3, 9));
        final adha =
            !tomorrow.isBefore(DateTime.utc(2027, 5, 16)) &&
            !tomorrow.isAfter(DateTime.utc(2027, 5, 19));
        if (!ramadan && !adha) continue;
        checked++;
        expect(
          fasting(plan(day.year, day.month, day.day)),
          isEmpty,
          reason: '$tomorrow',
        );
      }
      expect(checked, 34);
      expect(fasting(plan(2027, 5, 14)), contains(FastingReason.arafah));
    });
  });

  group('scheduler', () {
    test('shows each reminder of a Friday once', () async {
      final shown = await run(
        from: TZDateTime(zone, 2026, 12, 25),
        to: TZDateTime(zone, 2026, 12, 25, 23, 59),
      );
      expect(shown, [
        'Fajr in 10 minutes |  | /prayer',
        'Morning adhkar |  | /muslim_fortress',
        'Surat al-Kahf on Friday |  | /quran?page=293',
        'Dhuhr in 10 minutes |  | /prayer',
        'Asr in 10 minutes |  | /prayer',
        'Evening adhkar |  | /muslim_fortress',
        'Maghrib in 10 minutes |  | /prayer',
        'Isha in 10 minutes |  | /prayer',
      ]);
    });

    test('says it in Arabic with Arabic digits', () async {
      final shown = await run(
        from: TZDateTime(zone, 2026, 12, 27, 17),
        to: TZDateTime(zone, 2026, 12, 27, 18),
        language: 'ar',
      );
      expect(shown, [
        startsWith('بقي على المغرب ١٠ دقائق'),
        startsWith('غدًا يوم صيام تطوع | الاثنين'),
      ]);
    });

    test('is quiet when opened late, muted or all off', () async {
      final from = TZDateTime(zone, 2026, 12, 25, 9);
      final to = TZDateTime(zone, 2026, 12, 25, 11);
      expect(await run(from: from, to: to), isEmpty);
      final day = TZDateTime(zone, 2026, 12, 25);
      final end = TZDateTime(zone, 2026, 12, 25, 20);
      expect(await run(from: day, to: end, muted: true), isEmpty);
      expect(
        await run(from: day, to: end, settings: const ReminderSettings()),
        isEmpty,
      );
    });

    test('after a sleep, says how many minutes are left', () async {
      final maghrib = at(TZDateTime(zone, 2026, 12, 26, 12))
          .timeline
          .maghribToday;
      Future<List<String>> wake(Duration before, String language) => run(
        from: maghrib.subtract(const Duration(hours: 1)),
        to: maghrib.subtract(before),
        step: const Duration(hours: 1) - before,
        settings: const ReminderSettings(beforeAdhanMinutes: 30),
        language: language,
      );
      const three = Duration(minutes: 2, seconds: 30);
      expect(await wake(three, 'en'), [startsWith('Maghrib in 3 minutes')]);
      expect(await wake(three, 'ar'), [startsWith('بقي على المغرب ٣ دقائق')]);
      const one = Duration(seconds: 20);
      expect(await wake(one, 'en'), [startsWith('Maghrib in 1 minute ')]);
      expect(await wake(one, 'ar'), [startsWith('بقيت على المغرب دقيقة ')]);
    });

    test('after a sleep, shows only what is still useful', () async {
      // Asleep from 05:00 to 16:00 on a Friday.
      final shown = await run(
        from: TZDateTime(zone, 2026, 12, 25, 5),
        to: TZDateTime(zone, 2026, 12, 25, 16),
        step: const Duration(hours: 11),
      );
      expect(
        shown,
        unorderedEquals([
          startsWith('Surat al-Kahf'),
          startsWith('Evening adhkar'),
        ]),
      );
    });
  });

  group('where the night is short', () {
    setUp(() {
      zone = getLocation('Europe/London');
      place = PrayerSettings.defaultSettings().copyWith(
        location: zone,
        coordinates: Coordinates(51.5074, -0.1278),
        method: CalculationMethod.muslimWorldLeague,
        timezoneResolved: true,
      );
    });

    test('announces an Isha after midnight once', () async {
      final evening = TZDateTime(zone, 2026, 6, 21, 22);
      final isha = at(evening).timeline.ishaToday;
      expect(isha.day, 22, reason: 'Isha falls after midnight');
      final shown = await run(
        from: evening,
        to: isha,
        settings: const ReminderSettings(beforeAdhanMinutes: 10),
      );
      expect(shown.where((line) => line.startsWith('Isha')), [
        startsWith('Isha in 10 minutes'),
      ]);
    });

    test('announces a fast by 23:00 on the evening before it', () {
      // Far north, Maghrib comes after midnight.
      zone = getLocation('Atlantic/Reykjavik');
      place = place.copyWith(
        location: zone,
        coordinates: Coordinates(64.1466, -21.9426),
      );
      // Sunday 21 June 2026, before Monday.
      final day = at(TZDateTime(zone, 2026, 6, 21, 12));
      final fast = planReminders(
        day: day,
        settings: const ReminderSettings(fastMondayThursday: true),
        hijriAdjustmentDays: 0,
      ).whereType<FastingReminder>().single;
      expect(day.timeline.maghribToday.day, 22);
      expect(fast.due, TZDateTime(zone, 2026, 6, 21, 23));
    });
  });

  test('unknown saved values fall back without losing the rest', () {
    final settings = ReminderSettings.fromJson({
      'beforeAdhanMinutes': 7,
      'fridayKahf': true,
      'somethingNewer': 1,
    });
    expect(settings, const ReminderSettings(fridayKahf: true));
    expect(ReminderSettings.fromJson(_everything.toJson()), _everything);
  });
}
