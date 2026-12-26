import 'package:adhan_dart/adhan_dart.dart';

/// A named place on the map.
class Place {
  /// Creates a [Place].
  const new({
    required this.name,
    required this.address,
    required this.coordinates,
  });

  /// Short name, such as the city.
  final String name;

  /// Full address, which tells places with the same name apart.
  final String address;

  /// Where the place is.
  final Coordinates coordinates;
}
