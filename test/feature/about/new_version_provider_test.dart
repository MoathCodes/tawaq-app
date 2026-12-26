import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:tawaq/core/utils/package_metadata_provider.dart';
import 'package:tawaq/feature/about/data/new_version_provider.dart';

const _page = 'https://github.com/MoathCodes/tawaq-app/releases/tag/v1.2.0';

http.Response _release(String tag) =>
    http.Response(jsonEncode({'tag_name': tag, 'html_url': _page}), 200);

Future<NewVersion?> _check(
  String installed,
  Future<http.Response> Function() answer,
) {
  final container = ProviderContainer(
    overrides: [
      packageMetadataProvider.overrideWith(
        (ref) async => PackageInfo(
          appName: 'Tawaq',
          packageName: 'me.moathdev.tawaq',
          version: installed,
          buildNumber: '1',
        ),
      ),
      latestReleaseRequestProvider.overrideWithValue(answer),
    ],
  );
  addTearDown(container.dispose);
  return container.read(newVersionProvider.future);
}

void main() {
  test('only a higher version is offered', () async {
    Future<String?> offered(String installed, String tag) async =>
        (await _check(installed, () async => _release(tag)))?.name;

    expect(await offered('1.1.9', 'v1.2.0'), '1.2.0');
    expect(await offered('1.2.0-beta.9', 'v1.2.0'), '1.2.0');
    expect(await offered('1.10.0', 'v1.2.0'), isNull);
    expect(await offered('1.2.0', 'v1.2.0'), isNull);
    expect(await offered('1.3.0-beta.1', 'v1.2.0'), isNull);

    final update = await _check('1.0.0', () async => _release('v1.2.0'));
    expect(update?.page, Uri.parse(_page));
  });

  test('no release, no connection and an odd answer stay quiet', () async {
    for (final answer in <Future<http.Response> Function()>[
      () async => http.Response('{"message": "Not Found"}', 404),
      () async => throw http.ClientException('offline'),
      () async => http.Response('<html>', 200),
      () async => _release('nightly'),
    ]) {
      expect(await _check('1.0.0', answer), isNull);
    }
  });
}
