import 'package:adhan_dart/adhan_dart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'muted_prayers_provider.g.dart';

/// One prayer on one calendar day (`yyyymmdd`).
typedef PrayerOnDay = ({Prayer prayer, int dayKey});

/// Prayers whose adhan and iqamah stay silent this once.
///
/// They still show their alert. Nothing is stored: after a restart the adhan
/// sounds again, so a forgotten choice never silences it for good.
@Riverpod(keepAlive: true)
class MutedPrayers extends _$MutedPrayers {
  @override
  Set<PrayerOnDay> build() => const {};

  /// Silences [prayer], or lets it sound again.
  void toggle(PrayerOnDay prayer) => state = state.contains(prayer)
      ? state.difference({prayer})
      : {...state, prayer};
}
