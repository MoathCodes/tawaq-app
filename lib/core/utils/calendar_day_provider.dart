import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tawaq/core/utils/app_clock_provider.dart';

/// Turns an instant into the wall-clock time whose date counts as "today".
///
/// The app overrides this with the prayer location's timezone. Null while that
/// setting loads.
final calendarWallClockProvider = Provider<DateTime Function(DateTime)?>(
  (ref) =>
      (instant) => instant.toLocal(),
);

/// Today's calendar date as a UTC midnight. Changes only when the date does.
///
/// Compare and subtract these values freely. They carry no clock changes.
final calendarTodayProvider = Provider<DateTime?>((ref) {
  final wallClock = ref.watch(calendarWallClockProvider);
  if (wallClock == null) return null;
  return ref.watch(
    appClockProvider.select((clock) {
      final instant = clock.value;
      if (instant == null) return null;
      final wall = wallClock(instant);
      return DateTime.utc(wall.year, wall.month, wall.day);
    }),
  );
});
