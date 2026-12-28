import 'package:tawaq/feature/prayer/domain/models/prayer_day_models.dart';
import 'package:tawaq/theme/sky_tone.dart';

/// The sky at [day]'s current time, between the two nearest moments.
SkyTone prayerSkyToneOf(PrayerDaySnapshot day) {
  final keys = _moments(day);
  final now = day.now;
  if (!now.isAfter(keys.first.$1)) return keys.first.$2;
  for (var i = 1; i < keys.length; i++) {
    final (time, tone) = keys[i];
    if (now.isAfter(time)) continue;
    final (before, from) = keys[i - 1];
    final span = time.difference(before).inSeconds;
    return span <= 0
        ? tone
        : SkyTone.lerp(
            from,
            tone,
            now.difference(before).inSeconds / span,
          );
  }
  return keys.last.$2;
}

/// The day's turning points, in time order.
List<(DateTime, SkyTone)> _moments(PrayerDaySnapshot day) {
  final t = day.timeline;
  DateTime between(DateTime a, DateTime b, double part) =>
      a.add(Duration(seconds: (b.difference(a).inSeconds * part).round()));

  final all = [
    // In summer far north, yesterday's isha can start after midnight.
    if (day.now.isBefore(t.ishaYesterday)) (day.now, SkyTone.dusk),
    (t.ishaYesterday, SkyTone.night),
    (t.fajrToday.subtract(const Duration(minutes: 40)), SkyTone.night),
    (t.fajrToday, SkyTone.firstLight),
    (between(t.fajrToday, t.sunriseToday, 0.55), SkyTone.dawn),
    (t.sunriseToday, SkyTone.sunrise),
    (between(t.sunriseToday, t.dhuhrToday, 0.25), SkyTone.morning),
    (t.dhuhrToday, SkyTone.noon),
    (t.asrToday, SkyTone.afternoon),
    (between(t.asrToday, t.maghribToday, 0.7), SkyTone.golden),
    (t.maghribToday, SkyTone.sunset),
    (between(t.maghribToday, t.ishaToday, 0.5), SkyTone.dusk),
    (t.ishaToday, SkyTone.night),
  ];
  // Short nights can put two moments in the wrong order; the earlier wins.
  final ordered = <(DateTime, SkyTone)>[];
  for (final moment in all) {
    if (ordered.isEmpty || moment.$1.isAfter(ordered.last.$1)) {
      ordered.add(moment);
    }
  }
  return ordered;
}
