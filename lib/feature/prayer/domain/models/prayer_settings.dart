// Freezed annotations often target specific fields/getters.

import 'package:adhan_dart/adhan_dart.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:tawaq/core/utils/hijri_format.dart' show kMaxHijriAdjustmentDays;
import 'package:tawaq/feature/prayer/domain/models/location_constants.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/timezone.dart';

part 'prayer_settings.freezed.dart';
part 'prayer_settings.g.dart';

/// Converts a JSON map to a map of [Prayer] to [int] adjustments.
///
/// Unknown prayer keys and non-int values are skipped (partial recover).
Map<Prayer, int> adhanAdjustmentsFromJson(Map<String, dynamic> json) {
  return _prayerIntMapFromJson(json);
}

/// Converts a map of [Prayer] to [int] adjustments to a JSON map.
Map<String, int> adhanAdjustmentsToJson(Map<Prayer, int> settings) {
  return settings.map((key, value) => MapEntry(key.name, value));
}

/// Converts a JSON map to a map of [Prayer] to [int] iqamah settings.
///
/// Unknown prayer keys and non-int values are skipped (partial recover).
Map<Prayer, int> iqamahSettingsFromJson(Map<String, dynamic> json) {
  return _prayerIntMapFromJson(json);
}

Map<Prayer, int> _prayerIntMapFromJson(Map<String, dynamic> json) {
  final out = <Prayer, int>{};
  for (final entry in json.entries) {
    final prayer = Prayer.values.where((e) => e.name == entry.key).firstOrNull;
    if (prayer == null) continue;
    final value = entry.value;
    if (value is int) {
      out[prayer] = value;
    } else if (value is num) {
      out[prayer] = value.toInt();
    }
  }
  return out;
}

/// Converts a map of [Prayer] to [int] iqamah settings to a JSON map.
Map<String, int> iqamahSettingsToJson(Map<Prayer, int> settings) {
  return settings.map((key, value) => MapEntry(key.name, value));
}

/// Converts a string to a [Location].
///
/// Invalid IANA names fall back to Asia/Riyadh so one bad field does not wipe
/// the entire [PrayerSettings] hydrate.
Location locationFromJson(String location) {
  try {
    return getLocation(location);
  } on Object {
    return tz.getLocation('Asia/Riyadh');
  }
}

/// Converts a [Location] to a string.
String locationToJson(Location location) {
  return location.name;
}

/// Reads the Hijri adjustment, keeping it inside the supported range.
///
/// A value that is not a number means no adjustment, so one bad field does not
/// wipe the entire [PrayerSettings] hydrate.
int hijriAdjustmentFromJson(Object? json) => json is num
    ? json.toInt().clamp(-kMaxHijriAdjustmentDays, kMaxHijriAdjustmentDays)
    : 0;

/// Converts a [CalculationMethod] to a JSON map.
Map<String, dynamic>? methodToJson(CalculationMethod method) {
  return method.toJson();
}

/// Persisted prayer-time configuration (method, location, iqamah, format).
///
/// Serialized to Hive via the prayer settings notifier and used by adhan
/// calculations across the prayer feature.
@freezed
abstract class PrayerSettings with _$PrayerSettings {
  /// Creates a [PrayerSettings] instance.
  const factory({
    /// Calculation method (angles, madhab, high-latitude rules, adjustments).
    @JsonKey(
      name: 'calculation_method',
      fromJson: CalculationMethod.fromJson,
      toJson: methodToJson,
    )
    required CalculationMethod method,

    /// Human-readable label for the selected place (city or address).
    required String locationName,

    /// Latitude and longitude used for prayer-time math.
    @JsonKey(
      name: 'coordinates',
      fromJson: Coordinates.fromJson,
      toJson: Coordinates.toJson,
    )
    required Coordinates coordinates,

    /// When true, prayer times are shown in 24-hour format.
    required bool is24Hours,

    /// Minutes after adhan until iqamah, keyed by [Prayer].
    @JsonKey(
      name: 'iqamah_settings',
      fromJson: iqamahSettingsFromJson,
      toJson: iqamahSettingsToJson,
    )
    required Map<Prayer, int> iqamahSettings,

    /// Per-prayer adhan time adjustments in minutes (can be negative).
    @JsonKey(
      name: 'adhan_adjustments',
      fromJson: adhanAdjustmentsFromJson,
      toJson: adhanAdjustmentsToJson,
    )
    required Map<Prayer, int> adhanAdjustments,

    /// IANA timezone used with [coordinates] for local prayer times.
    @JsonKey(
      name: 'location',
      fromJson: locationFromJson,
      toJson: locationToJson,
    )
    required Location location,

    /// Whether the prayer clock follows the device, independently of the city.
    /// Older profiles follow the device unless they explicitly saved an override.
    @JsonKey(name: 'use_system_timezone') @Default(true) bool useSystemTimezone,

    /// A timezone was detected or explicitly chosen. New profiles wait for it.
    @JsonKey(name: 'timezone_resolved') @Default(true) bool timezoneResolved,

    /// When true, GPS auto-updates coordinates and related fields.
    @JsonKey(name: 'auto_location') @Default(false) bool autoLocation,

    /// Days added to the Umm al-Qura calendar to match local moon sighting.
    /// Profiles saved before this setting existed decode to 0.
    @JsonKey(name: 'hijri_adjustment', fromJson: hijriAdjustmentFromJson)
    @Default(0)
    int hijriAdjustmentDays,
  }) = _PrayerSettings;

  const new _();

  /// Returns the default prayer settings.
  factory defaultSettings() {
    return PrayerSettings(
      method: CalculationMethod.ummAlQura,
      is24Hours: false,
      iqamahSettings: {},
      adhanAdjustments: {},
      coordinates: Coordinates(0, 0),
      locationName: LocationConstants.defaultLocationName,
      location: tz.getLocation('Asia/Riyadh'),
      useSystemTimezone: true,
      timezoneResolved: false,
    );
  }

  /// Creates a [PrayerSettings] instance from a JSON map.
  factory fromJson(Map<String, dynamic> json) => _$PrayerSettingsFromJson(json);

  /// Whether [coordinates] are set to a real location (not the 0,0 sentinel).
  bool get isLocationReady =>
      timezoneResolved &&
      !(coordinates.latitude == 0 && coordinates.longitude == 0);

  /// Whether [method] can produce prayer times. A profile saved with the empty
  /// "Other" preset cannot, and no other method is assumed in its place.
  bool get isMethodReady {
    try {
      method.validate();
      return true;
    } on ArgumentError {
      return false;
    }
  }
}
