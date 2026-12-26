import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/feature/prayer/domain/models/place.dart';
import 'package:tawaq/feature/prayer/presentation/provider/location_service_provider.dart';
import 'package:tawaq/feature/settings/domain/services/timezone_catalog.dart';
import 'package:timezone/timezone.dart' as tz;

part 'location_provider.g.dart';

/// Sorted IANA timezone catalog, computed once and filtered in memory.
@Riverpod(keepAlive: true)
List<tz.Location> timezoneCatalog(Ref ref) {
  return sortTimezones(locations: tz.timeZoneDatabase.locations.values);
}

/// Provider that searches for places based on a query string.
@riverpod
Future<List<Place>> searchPlaces(Ref ref, String query) async {
  if (query.trim().isEmpty) return [];

  final locationService = ref.read(locationServiceProvider);
  return locationService.searchPlaces(query);
}
