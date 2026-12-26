import 'package:adhan_dart/adhan_dart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/theme/tawaq_icons.dart';

/// Extension on [Prayer] to provide UI-related assets and properties.
extension PrayerImageExtension on Prayer {
  /// Returns the preferred [Alignment] for the background image of this prayer.
  Alignment get alignment {
    return switch (this) {
      Prayer.fajr => Alignment.bottomCenter,
      Prayer.sunrise => Alignment.center,
      Prayer.dhuhr => Alignment.bottomCenter,
      Prayer.asr => Alignment.topCenter,
      Prayer.maghrib => Alignment.bottomCenter,
      Prayer.isha => Alignment.bottomCenter,
      Prayer.ishaBefore => Alignment.bottomCenter,
      Prayer.fajrAfter => Alignment.bottomCenter,
    };
  }

  /// Returns the [IconData] associated with this prayer.
  IconData get icon {
    return switch (this) {
      Prayer.fajr => TawaqIcons.fajr,
      Prayer.sunrise => TawaqIcons.sunrise,
      Prayer.dhuhr => TawaqIcons.dhuhr,
      Prayer.asr => TawaqIcons.asr,
      Prayer.maghrib => TawaqIcons.maghrib,
      Prayer.isha => TawaqIcons.isha,
      Prayer.ishaBefore => TawaqIcons.isha,
      Prayer.fajrAfter => TawaqIcons.fajr,
    };
  }
}
