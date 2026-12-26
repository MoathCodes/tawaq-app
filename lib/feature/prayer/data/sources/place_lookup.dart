import 'dart:async';
import 'dart:convert';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:http/http.dart' as http;
import 'package:tawaq/feature/prayer/domain/models/location_failure.dart';
import 'package:tawaq/feature/prayer/domain/models/place.dart';

/// Finds places through OpenStreetMap's Nominatim service.
///
/// Nothing else sees what the user searches for. Its usage policy asks for one
/// request a second, a name for the app, and no repeated questions.
/// https://operations.osmfoundation.org/policies/nominatim/
class PlaceLookup {
  /// Creates a [PlaceLookup].
  new({
    required http.Client client,
    this.interval = const Duration(seconds: 1),
    this.timeout = const Duration(seconds: 15),
  }) : _client = client;

  static const _host = 'nominatim.openstreetmap.org';

  final http.Client _client;

  /// Shortest time between two requests.
  final Duration interval;

  /// Longest wait for an answer.
  final Duration timeout;

  final _answers = <Uri, Object?>{};
  Future<void> _turn = Future.value();
  Completer<void>? _search;

  /// Places that match [query], best match first.
  ///
  /// A new search gives up the one before it, which nobody waits for any more.
  Future<List<Place>> search(String query, {required String languages}) async {
    if (_search case final earlier? when !earlier.isCompleted) {
      earlier.complete();
    }
    final givenUp = _search = Completer<void>();
    final answer = await _ask('search', {
      'q': query,
      'limit': '10',
      'accept-language': languages,
    }, givenUp: givenUp.future);
    if (answer is! List) throw _failure;
    return [for (final item in answer) ?_place(item)];
  }

  /// The city at [coordinates], or null where there is none.
  ///
  /// Only a rounded position is sent (about 1 km), which is enough for a city.
  Future<Place?> cityAt(
    Coordinates coordinates, {
    required String languages,
  }) async {
    final answer = await _ask('reverse', {
      'lat': coordinates.latitude.toStringAsFixed(2),
      'lon': coordinates.longitude.toStringAsFixed(2),
      'zoom': '10',
      'accept-language': languages,
    });
    return _place(answer);
  }

  static const _failure = LocationException(
    LocationFailureCode.placeLookupFailed,
  );

  Future<Object?> _ask(
    String path,
    Map<String, String> parameters, {
    Future<void>? givenUp,
  }) async {
    final uri = Uri.https(_host, path, {...parameters, 'format': 'jsonv2'});
    if (_answers.containsKey(uri)) return _answers[uri];

    final previous = _turn;
    final done = Completer<void>();
    _turn = done.future;
    var skipped = false;
    unawaited(givenUp?.then((_) => skipped = true));
    await previous;
    if (skipped) {
      done.complete();
      throw _failure;
    }
    try {
      final stop = Completer<void>();
      unawaited(givenUp?.then((_) => stop.complete()));
      final request = http.AbortableRequest(
        'GET',
        uri,
        abortTrigger: stop.future,
      )..headers['User-Agent'] = 'Tawaq (me.moathdev.tawaq)';
      final response = await Future.any([
        _client.send(request).then(http.Response.fromStream),
        stop.future.then<http.Response>((_) => throw _failure),
      ]).timeout(timeout);
      if (response.statusCode != 200) throw _failure;
      return _answers[uri] = jsonDecode(utf8.decode(response.bodyBytes));
    } on TimeoutException {
      throw _failure;
    } on http.ClientException {
      // Its message holds the address, and with it what the user searched for.
      throw _failure;
    } on FormatException {
      throw _failure;
    } finally {
      Timer(interval, done.complete);
    }
  }

  static Place? _place(Object? json) {
    if (json is! Map) return null;
    final latitude = double.tryParse('${json['lat']}');
    final longitude = double.tryParse('${json['lon']}');
    final address = json['display_name'];
    if (latitude == null || longitude == null || address is! String) {
      return null;
    }
    final name = json['name'];
    return Place(
      name: name is String && name.isNotEmpty
          ? name
          : address.split(RegExp('[,،]')).first.trim(),
      address: address,
      coordinates: Coordinates(latitude, longitude),
    );
  }
}
