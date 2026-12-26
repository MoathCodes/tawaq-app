import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/utils/hijri_format.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';

part 'hijri_provider.g.dart';

/// The user's Hijri correction in days, passed to every `HijriFormat` call.
@riverpod
int hijriAdjustmentDays(Ref ref) => ref.watch(
  prayerSettingsProvider.select((s) => s.value?.hijriAdjustmentDays ?? 0),
);

/// Formatted Hijri date for the current prayer-calendar day.
///
/// Invalidates on locale, adjustment, or day change only (not every clock
/// tick).
@riverpod
String hijriClock(Ref ref) {
  // Day key, locale and adjustment are the reactive inputs; the instant is
  // read non-reactively so this does not recompute on every 1 Hz clock tick.
  ref.watch(prayerCalendarDayKeyProvider);
  final langCode = ref.watch(localeProvider).value ?? 'en';
  final now = ref.read(prayerDayProvider).value?.now;
  if (now == null) return '';
  return HijriFormat.formatDate(
    now,
    langCode,
    adjustmentDays: ref.watch(hijriAdjustmentDaysProvider),
    pattern: 'DDDD, dd MMMM yyyy',
  );
}
