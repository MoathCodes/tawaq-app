import 'dart:async';
import 'dart:convert';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tawaq/feature/prayer/data/sources/place_lookup.dart';
import 'package:tawaq/feature/prayer/domain/models/location_failure.dart';

const _makkah = {
  'lat': '21.4208',
  'lon': '39.8269',
  'name': 'مكة المكرمة',
  'display_name': 'مكة المكرمة, السعودية',
};

http.Response _json(Object? body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), 200);

void main() {
  final isLookupFailure = throwsA(
    isA<LocationException>()
        .having((e) => e.code, 'code', LocationFailureCode.placeLookupFailed)
        .having((e) => '$e', 'text', 'placeLookupFailed'),
  );

  test('a search sends the whole query and only to OpenStreetMap', () async {
    final requests = <http.Request>[];
    final places = PlaceLookup(
      interval: Duration.zero,
      client: MockClient((request) async {
        requests.add(request);
        return _json([
          _makkah,
          {'lat': 'x', 'display_name': 'no position'},
          {'lat': '1', 'lon': '2', 'name': '', 'display_name': 'Road, Town'},
        ]);
      }),
    );

    final results = await places.search('A & B #1', languages: 'ar,en');
    expect(results.map((p) => p.name), ['مكة المكرمة', 'Road']);
    expect(results.first.coordinates.latitude, 21.4208);
    final sent = requests.single;
    expect(sent.url.host, 'nominatim.openstreetmap.org');
    expect(sent.url.queryParameters['q'], 'A & B #1');
    expect(sent.url.queryParameters['accept-language'], 'ar,en');
    expect(sent.headers['User-Agent'], isNot(contains('@')));

    // The same question is answered from memory.
    await places.search('A & B #1', languages: 'ar,en');
    expect(requests, hasLength(1));
  });

  test('the city lookup sends a rounded position', () async {
    late Uri sent;
    final places = PlaceLookup(
      interval: Duration.zero,
      client: MockClient((request) async {
        sent = request.url;
        return _json(_makkah);
      }),
    );
    final city = await places.cityAt(
      Coordinates(21.4225289, 39.8261818),
      languages: 'en',
    );
    expect(city?.name, 'مكة المكرمة');
    expect(sent.queryParameters['lat'], '21.42');
    expect(sent.queryParameters['lon'], '39.83');
  });

  test('a position without a city has no name', () async {
    final places = PlaceLookup(
      interval: Duration.zero,
      client: MockClient((_) async => _json({'error': 'Unable to geocode'})),
    );
    expect(await places.cityAt(Coordinates(0, 0), languages: 'en'), isNull);
  });

  test('a failure is reported without the search text, and can be retried', () async {
    final answers = <Future<http.Response> Function()>[
      () async => throw http.ClientException('q=Makkah'),
      () async => http.Response('busy', 429),
      () async => http.Response('<html>', 200),
      () => Completer<http.Response>().future,
      () async => _json([_makkah]),
    ];
    final places = PlaceLookup(
      interval: Duration.zero,
      timeout: const Duration(milliseconds: 50),
      client: MockClient((_) => answers.removeAt(0)()),
    );
    for (var i = 0; i < 4; i++) {
      await expectLater(
        places.search('Makkah', languages: 'en'),
        isLookupFailure,
      );
    }
    expect(await places.search('Makkah', languages: 'en'), hasLength(1));
  });

  test('a new search does not wait for the one it replaces', () async {
    final asked = <String?>[];
    final places = PlaceLookup(
      interval: Duration.zero,
      client: MockClient((request) {
        asked.add(request.url.queryParameters['q']);
        return asked.length == 1
            ? Completer<http.Response>().future
            : Future.value(_json([_makkah]));
      }),
    );
    final first = expectLater(
      places.search('Mak', languages: 'en'),
      isLookupFailure,
    );
    await Future<void>.delayed(Duration.zero);
    final second = expectLater(
      places.search('Makk', languages: 'en'),
      isLookupFailure,
    );
    expect(await places.search('Makkah', languages: 'en'), hasLength(1));
    await first;
    await second;
    // The one in the middle was given up before its turn.
    expect(asked, ['Mak', 'Makkah']);
  });

  test('requests wait for each other', () async {
    final times = <Duration>[];
    final clock = Stopwatch()..start();
    final places = PlaceLookup(
      interval: const Duration(milliseconds: 100),
      client: MockClient((_) async {
        times.add(clock.elapsed);
        return _json(<Object>[]);
      }),
    );
    await Future.wait([
      places.cityAt(Coordinates(1, 1), languages: 'en'),
      places.search('b', languages: 'en'),
    ]);
    expect(
      times[1] - times[0],
      greaterThanOrEqualTo(const Duration(milliseconds: 95)),
    );
  });
}
