import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pub_semver/pub_semver.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/utils/package_metadata_provider.dart';

part 'new_version_provider.g.dart';

/// A stable release that is newer than the installed app.
typedef NewVersion = ({String name, Uri page});

/// Fetches the latest stable release. Betas are never offered.
@Riverpod(keepAlive: true)
Future<http.Response> Function() latestReleaseRequest(Ref ref) =>
    () => http
        .get(
          Uri.https(
            'api.github.com',
            '/repos/MoathCodes/tawaq-app/releases/latest',
          ),
          headers: {'User-Agent': 'Tawaq (me.moathdev.tawaq)'},
        )
        .timeout(const Duration(seconds: 15));

/// The newer version to install, or null when there is none or no connection.
///
/// Asks again every day, because Tawaq can stay in the tray for weeks.
@Riverpod(keepAlive: true)
Future<NewVersion?> newVersion(Ref ref) async {
  final again = Timer(const Duration(days: 1), ref.invalidateSelf);
  ref.onDispose(again.cancel);
  final log = ref.read(loggerProvider);
  final request = ref.read(latestReleaseRequestProvider);
  try {
    final installed = await ref.read(packageMetadataProvider.future);
    final response = await request();
    // 404 means that there is no stable release yet.
    if (response.statusCode != 200) return null;
    final release = jsonDecode(response.body) as Map<String, dynamic>;
    final name = (release['tag_name'] as String).replaceFirst('v', '');
    if (Version.parse(name) <= Version.parse(installed.version)) return null;
    return (name: name, page: Uri.parse(release['html_url'] as String));
  } on Object catch (error) {
    log.i('Could not check for a new version: $error');
    return null;
  }
}
