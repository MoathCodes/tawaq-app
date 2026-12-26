import 'dart:async';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/utils/app_clock_provider.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_settings.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_time_inputs.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/domain/services/prayer_day_computer.dart';
import 'package:tawaq/feature/prayer/presentation/provider/date_formatter.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';
import 'package:timezone/timezone.dart';

part 'prayer_day.g.dart';

/// Synchronous prayer settings safe for time math and completions.
///
/// Returns hydrated settings when the location and calculation method are ready.
/// Null until then.
@Riverpod(keepAlive: true)
PrayerSettings? effectivePrayerSettings(Ref ref) {
  final current = ref.watch(prayerSettingsProvider).value;
  if (current == null || !current.isLocationReady || !current.isMethodReady) {
    return null;
  }
  return current;
}

/// What the user must still choose before prayer times can be calculated.
enum PrayerSetupStep {
  /// Coordinates or timezone are unset.
  location,

  /// The saved calculation method has no usable angles.
  method,
}

/// The missing setup step once settings have loaded, or null when none is.
@Riverpod(keepAlive: true)
PrayerSetupStep? prayerSetupNeeded(Ref ref) {
  final settings = ref.watch(prayerSettingsProvider);
  if (settings.isLoading) return null;
  final value = settings.value;
  if (value == null || !value.isLocationReady) return PrayerSetupStep.location;
  return value.isMethodReady ? null : PrayerSetupStep.method;
}

/// Narrow projection of persisted prayer settings used for time math.
@Riverpod(keepAlive: true)
PrayerTimeInputs? prayerTimeInputs(Ref ref) {
  final settings = ref.watch(effectivePrayerSettingsProvider);
  if (settings == null) return null;
  return PrayerTimeInputs(
    method: settings.method,
    coordinates: settings.coordinates,
    location: settings.location,
    adhanAdjustments: settings.adhanAdjustments,
    hijriAdjustmentDays: settings.hijriAdjustmentDays,
  );
}

/// Why the live day cannot run although the settings are complete.
///
/// Beyond the polar circles the sun gives no usable times for a few days when
/// the polar day or night starts and ends.
enum PrayerTimesGap {
  /// Today has no times.
  today,

  /// Today has times, but the hours before Fajr belong to a night without any.
  lastNight,
}

/// Today's day key (`yyyymmdd`) in the prayer timezone, from the clock alone.
/// Zero until the clock and the settings are ready.
@Riverpod(keepAlive: true)
int prayerClockDayKey(Ref ref) {
  final location = ref.watch(
    prayerTimeInputsProvider.select((inputs) => inputs?.location),
  );
  if (location == null) return 0;
  return ref.watch(
    appClockProvider.select(
      (clock) => switch (clock.value) {
        null => 0,
        final now => completionDayKey(now, location),
      },
    ),
  );
}

/// The gap that stops the live day today, or null when there is none.
@Riverpod(keepAlive: true)
PrayerTimesGap? prayerTimesGap(Ref ref) {
  final inputs = ref.watch(prayerTimeInputsProvider);
  final today = ref.watch(prayerClockDayKeyProvider);
  if (inputs == null || today == 0) return null;
  final day = TZDateTime.from(
    calendarDayFromKey(today, inputs.location),
    inputs.location,
  );
  if (_orNull(() => computePrayerDaySchedule(inputs: inputs, day: day)) ==
      null) {
    return PrayerTimesGap.today;
  }
  return _orNull(
            () => computePrayerDayBundle(inputs: inputs, anchorNow: day),
          ) ==
          null
      ? PrayerTimesGap.lastNight
      : null;
}

/// Null when the sun gives no usable times. Every other failure is a fault.
T? _orNull<T>(T Function() compute) {
  try {
    return compute();
    // adhan_dart rounds a NaN hour, which Dart reports as UnsupportedError.
    // ignore: avoid_catching_errors
  } on UnsupportedError {
    return null;
  }
}

/// Single live source for “now”, timezone, and today/yesterday prayer times.
///
/// Ticks once per second app-wide. Features that need live updates (hero card,
/// schedule, fortress recommendations) should watch this instead of running
/// their own timers.
///
/// Null while [prayerTimesGapProvider] reports a gap, so nothing keeps showing
/// the day before.
@Riverpod(keepAlive: true)
class PrayerDay extends _$PrayerDay {
  PrayerDayBundle? _cache;
  PrayerTimeInputs? _cachedInputs;
  TZDateTime? _cachedAnchorDate;

  @override
  Stream<PrayerDaySnapshot?> build() {
    ref.watch(prayerTimeInputsProvider);
    final log = ref.read(loggerProvider);

    final inputs = ref.read(prayerTimeInputsProvider);
    if (inputs == null) {
      return const Stream<PrayerDaySnapshot?>.empty();
    }

    PrayerDaySnapshot? snapshot(DateTime instant) {
      final inputs = ref.read(prayerTimeInputsProvider);
      if (inputs == null || ref.read(prayerTimesGapProvider) != null) {
        return null;
      }

      final now = TZDateTime.from(instant, inputs.location);
      final bundle = _ensureCache(inputs, now, log);

      return PrayerDaySnapshot(
        now: now,
        location: inputs.location,
        bundle: bundle,
      );
    }

    final output = StreamController<PrayerDaySnapshot?>();
    ref.onDispose(output.close);
    ref.listen(appClockProvider, (_, next) {
      final instant = next.value;
      if (instant == null || output.isClosed) return;
      try {
        output.add(snapshot(instant));
        // The first tick of a gap, before [prayerTimesGapProvider] knows it.
        // ignore: avoid_catching_errors
      } on UnsupportedError {
        output.add(null);
      } on Object catch (error, stack) {
        log.e('PrayerDay tick failed', error: error, stackTrace: stack);
      }
    }, fireImmediately: true);
    return output.stream;
  }

  PrayerDayBundle _ensureCache(
    PrayerTimeInputs inputs,
    TZDateTime now,
    Logger log,
  ) {
    final anchorDate = TZDateTime(
      inputs.location,
      now.year,
      now.month,
      now.day,
    );

    final needsRefresh =
        _cache == null ||
        _cachedInputs != inputs ||
        _cachedAnchorDate != anchorDate;

    if (!needsRefresh) return _cache!;

    final bundle = computePrayerDayBundle(
      inputs: inputs,
      anchorNow: now,
      log: log,
    );

    _cache = bundle;
    _cachedInputs = inputs;
    _cachedAnchorDate = anchorDate;
    return bundle;
  }
}

/// Prayer bundle for a calendar date via the shared computation engine.
@riverpod
PrayerDayBundle? prayerDayBundleForDate(Ref ref, DateTime date) {
  final inputs = ref.watch(prayerTimeInputsProvider);
  if (inputs == null) return null;

  final normalized = DateTime(date.year, date.month, date.day);
  final todayKey = ref.watch(prayerCalendarDayKeyProvider);
  if (todayKey != 0 && calendarDayKeyFromDate(normalized) == todayKey) {
    // Day-key watch above already throttles; read cached bundle non-reactively.
    return ref.watch(prayerDayProvider.select((day) => day.value?.bundle));
  }

  final anchor = TZDateTime(
    inputs.location,
    date.year,
    date.month,
    date.day,
    12,
  );
  return _orNull(
    () => computePrayerDayBundle(inputs: inputs, anchorNow: anchor),
  );
}

/// Day-boundary signal from the live prayer-day stream.
///
/// Kept as a named provider so listeners/tests can subscribe to calendar-day
/// changes without rebuilding on every 1 Hz tick.
@riverpod
int prayerCalendarDayKey(Ref ref) {
  return ref.watch(
    prayerDayProvider.select((asyncDay) => asyncDay.value?.calendarDayKey ?? 0),
  );
}

/// Live day at minute resolution.
///
/// Perf gate: schedule/card/fortress UIs watch this instead of the 1 Hz stream
/// so they recompute about once per minute. Two changes do not wait for the
/// next minute: a new timeline (settings, location), and the start of a prayer,
/// which falls on any second.
@Riverpod(keepAlive: true)
PrayerDaySnapshot? prayerMinuteSnapshot(Ref ref) {
  ref.watch(
    prayerDayProvider.select((value) {
      final day = value.value;
      return day == null
          ? null
          : (
              day.bundle,
              day.now.millisecondsSinceEpoch ~/ 60000,
              getCurrentPrayer(
                currentTime: day.now,
                location: day.location,
                timeline: day.timeline,
              ),
              // After midnight the slot can stay isha while isha starts.
              resolveNextAdhanGlance(day),
            );
    }),
  );
  return ref.read(prayerDayProvider).value;
}

/// Whether the live prayer-day stream has yet to produce its first snapshot.
@riverpod
bool prayerDayIsLoading(Ref ref) {
  final inputs = ref.watch(prayerTimeInputsProvider);
  if (inputs != null) {
    return ref.watch(
      prayerDayProvider.select((day) => day.isLoading || !day.hasValue),
    );
  }
  return ref.watch(prayerSettingsProvider).isLoading;
}

/// Formatted sunnah time labels (sunrise / fajrAfter / ishaBefore).
@riverpod
({String sunrise, String fajrAfter, String ishaBefore})? sunnahTimeLabels(
  Ref ref,
) {
  final day = ref.watch(prayerMinuteSnapshotProvider);
  if (day == null) return null;
  final formatter = ref.watch(timeFormatterProvider);
  String label(Prayer prayer) =>
      formatter.format(resolveSunnahTime(prayer: prayer, snapshot: day));
  return (
    sunrise: label(Prayer.sunrise),
    fajrAfter: label(Prayer.fajrAfter),
    ishaBefore: label(Prayer.ishaBefore),
  );
}
