import 'package:adhan_dart/adhan_dart.dart';
import 'package:latlong2/latlong.dart';

/// Adds conversions from Adhan [Coordinates] to `LatLng`.
extension CoordinatesExtensions on Coordinates {
  /// Returns a Flutter `LatLng` with the same latitude/longitude.
  LatLng get latLng => LatLng(latitude, longitude);
}

/// Adds conversions from Flutter `LatLng` to Adhan [Coordinates].
extension LatLngExtensions on LatLng {
  /// Returns Adhan [Coordinates] representing this point.
  Coordinates get coordinates => Coordinates(latitude, longitude);
}
