/// Known location failures surfaced to the user.
enum LocationFailureCode {
  /// Device location services are turned off.
  servicesDisabled,

  /// Position acquisition did not complete within the bounded request.
  timedOut,

  /// The user denied location permission.
  permissionDenied,

  /// Location permission was permanently denied.
  permissionDeniedForever,

  /// Offline timezone lookup from coordinates failed.
  coordinatesLookupFailed,

  /// The place service could not be reached or gave no usable answer.
  placeLookupFailed,
}

/// Exception thrown when a location-related error occurs.
class LocationException implements Exception {
  /// Creates a [LocationException] for [code].
  const new(this.code);

  /// The failure category.
  final LocationFailureCode code;

  @override
  String toString() => code.name;
}
