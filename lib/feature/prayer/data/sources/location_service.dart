import 'dart:async';
import 'dart:io';

import 'package:geoclue/geoclue.dart';
import 'package:adhan_dart/adhan_dart.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lat_lng_to_timezone/lat_lng_to_timezone.dart' as tz_mapper;
import 'package:latlong2/latlong.dart';
import 'package:logger/logger.dart';
import 'package:tawaq/feature/prayer/data/sources/place_lookup.dart';
import 'package:tawaq/feature/prayer/domain/models/location_failure.dart';
import 'package:tawaq/feature/prayer/domain/models/place.dart';
import 'package:timezone/timezone.dart';

/// Service for location-related operations.
class LocationService {
  /// Creates a [LocationService] instance.
  new(this._log, this._places, this.languageCode);

  /// The logger instance.
  final Logger _log;

  /// The language code for localized results.
  final String languageCode;
  final PlaceLookup _places;

  /// Checks the actual Linux service, rather than the plugin's stubbed flag.
  /// This does not request position or permission.
  Future<bool> isDeviceLocationAvailable() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled().timeout(
        const Duration(seconds: 3),
      ))
        return false;
      if (!Platform.isLinux) return true;
      final manager = GeoClueManager();
      try {
        await manager.connect().timeout(const Duration(seconds: 3));
        return true;
      } finally {
        await manager.close();
      }
    } catch (_) {
      return false;
    }
  }

  /// Returns the current device position.
  Future<LatLng> getCurrentPosition() async {
    try {
      _log.i('[LocationService] Getting current position...');

      final serviceEnabled = await isDeviceLocationAvailable();
      if (!serviceEnabled) {
        throw const LocationException(LocationFailureCode.servicesDisabled);
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw const LocationException(LocationFailureCode.permissionDenied);
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw const LocationException(
          LocationFailureCode.permissionDeniedForever,
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: .high,
          timeLimit: Duration(seconds: 20),
        ),
        // The Linux version of the plugin ignores its own time limit.
      ).timeout(const Duration(seconds: 25));

      final result = LatLng(position.latitude, position.longitude);
      _log.i('[LocationService] Position obtained');
      return result;
    } on TimeoutException {
      throw const LocationException(LocationFailureCode.timedOut);
    } catch (e, stackTrace) {
      _log.e(
        '[LocationService] Error getting position',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Returns the timezone location from coordinates using an offline mapper.
  Location? getLocationFromCoordinatesOffline(Coordinates coordinates) {
    try {
      final timezoneName = tz_mapper.latLngToTimezoneString(
        coordinates.latitude,
        coordinates.longitude,
      );

      return getLocation(timezoneName);
    } catch (e, stack) {
      _log.e(
        '[LocationService] Error getting location from coordinates',
        error: e,
        stackTrace: stack,
      );
      throw const LocationException(
        LocationFailureCode.coordinatesLookupFailed,
      );
    }
  }

  /// The city at [coordinates], or null when it has no name.
  Future<Place?> cityAt(Coordinates coordinates) =>
      _places.cityAt(coordinates, languages: _languages);

  /// Searches for places matching the given query.
  ///
  /// Propagates failures so the UI can show an error toast instead of an
  /// empty-results state.
  Future<List<Place>> searchPlaces(String query) =>
      _places.search(query.trim(), languages: _languages);

  String get _languages => languageCode == 'en' ? 'en' : '$languageCode,en';
}
