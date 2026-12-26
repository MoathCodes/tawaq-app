import 'package:http/http.dart' as http;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/feature/prayer/data/sources/place_lookup.dart';
import 'package:tawaq/feature/prayer/data/sources/location_service.dart';

part 'location_service_provider.g.dart';

/// Finds places by name or position. Lives for the whole session so its answers
/// and its one-request-a-second pace survive a language change.
@Riverpod(keepAlive: true)
PlaceLookup placeLookup(Ref ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return PlaceLookup(client: client);
}

/// Provider for the [LocationService].
// Used by app-lived state owners outside this feature route.
@Riverpod(keepAlive: true)
LocationService locationService(Ref ref) {
  final log = ref.read(loggerProvider);
  final lang = ref.watch(localeProvider).value ?? 'en';
  return LocationService(log, ref.watch(placeLookupProvider), lang);
}

/// Availability of the current device source; manual setup stays independent.
@riverpod
Future<bool> deviceLocationAvailable(Ref ref) =>
    ref.watch(locationServiceProvider).isDeviceLocationAvailable();
