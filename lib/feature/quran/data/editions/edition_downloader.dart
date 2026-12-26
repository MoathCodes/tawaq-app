import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:tawaq/feature/quran/data/editions/edition_pack.dart';
import 'package:tawaq/feature/quran/data/editions/edition_store.dart';
import 'package:tawaq/feature/quran/data/editions/quran_enc_csv.dart';
import 'package:tawaq/feature/quran/data/editions/quranpedia_dump.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';

/// Why a download did not finish.
enum EditionDownloadFailure {
  /// The publisher could not be reached, or stopped answering.
  offline,

  /// The publisher answered, but not with the file.
  unavailable,

  /// The publisher no longer offers this edition.
  withdrawn,

  /// The file arrived damaged or in an unexpected form.
  damaged,

  /// The file could not be written, usually because the disk is full.
  storage,
}

/// Raised when an edition cannot be downloaded.
class EditionDownloadException implements Exception {
  /// Creates the exception.
  const new(this.failure, [this.cause]);

  final EditionDownloadFailure failure;
  final Object? cause;

  @override
  String toString() => 'EditionDownloadException: ${failure.name} ($cause)';
}

/// The file a publisher currently offers for an edition.
class EditionRelease {
  /// Creates a release.
  const new({
    required this.url,
    required this.version,
    this.bytes,
    this.sha256,
  });

  final Uri url;
  final String version;
  final int? bytes;
  final String? sha256;
}

/// Fetches editions from their publishers and turns them into packs.
class EditionDownloader {
  /// Creates a downloader that installs into [store].
  new({
    required this._client,
    required this._store,
    this._idleTimeout = const Duration(seconds: 30),
  });

  final http.Client _client;
  final EditionStore _store;

  /// How long the publisher may stay silent before the download fails.
  final Duration _idleTimeout;

  static final _quranEncList = Uri.parse(
    'https://quranenc.com/api/v1/translations/list',
  );
  static final _quranpediaDumps = Uri.parse('https://quranpedia.net/dumps/');
  static final _hostedPacks = Uri.parse(
    'https://raw.githubusercontent.com/MoathCodes/tawaq-app/main/'
    'content/editions/',
  );

  /// Finds the current release of [edition].
  Future<EditionRelease> release(QuranEdition edition) async {
    final releases = await this.releases([edition]);
    return releases[edition.id] ??
        (throw const EditionDownloadException(.withdrawn));
  }

  /// Finds the current releases of [editions], asking each publisher once.
  ///
  /// An edition its publisher no longer offers is absent from the result.
  Future<Map<String, EditionRelease>> releases(
    Iterable<QuranEdition> editions,
  ) async {
    final wanted = editions.where((edition) => edition.canDownload).toList();
    Iterable<QuranEdition> from(EditionPublisher publisher) => wanted.where(
      (edition) => edition.publisher == publisher && edition.sourceKey != null,
    );
    final result = {
      for (final edition in wanted)
        if (edition.hostedVersion case final version?)
          edition.id: EditionRelease(
            url: _hostedPacks.resolve('${edition.id}-$version.db'),
            version: version,
            bytes: edition.bytes,
            sha256: edition.sha256,
          ),
    };
    // Unlike `.wait` on a list, this rethrows the publisher's own failure.
    await Future.wait([
      _quranEncReleases(from(.quranEnc), result),
      _quranpediaReleases(from(.quranpedia), result),
    ]);
    return result;
  }

  Future<void> _quranEncReleases(
    Iterable<QuranEdition> editions,
    Map<String, EditionRelease> result,
  ) async {
    if (editions.isEmpty) return;
    final json = await _json(_quranEncList);
    _reading(() {
      final byKey = {
        for (final raw in json['translations']! as List<Object?>)
          (raw! as Map<String, Object?>)['key']: raw as Map<String, Object?>,
      };
      for (final edition in editions) {
        final entry = byKey[edition.sourceKey];
        if (entry == null) continue;
        result[edition.id] = EditionRelease(
          url: _trusted(entry['csv_url']! as String, 'quranenc.com'),
          version: entry['version']! as String,
          bytes: entry['csv_size'] as int?,
        );
      }
    });
  }

  Future<void> _quranpediaReleases(
    Iterable<QuranEdition> editions,
    Map<String, EditionRelease> result,
  ) async {
    if (editions.isEmpty) return;
    final json = await _json(_quranpediaDumps.resolve('manifest.json'));
    _reading(() {
      final removed = {
        for (final raw in json['removed_books'] as List<Object?>? ?? const [])
          ...((raw! as Map<String, Object?>)['books']! as List<Object?>),
      };
      final byKey = {
        for (final raw in json['files']! as List<Object?>)
          (raw! as Map<String, Object?>)['dataset']:
              raw as Map<String, Object?>,
      };
      for (final edition in editions) {
        final key = edition.sourceKey!;
        final file = byKey[key];
        if (file == null || removed.contains(int.parse(key.split('-').last))) {
          continue;
        }
        result[edition.id] = EditionRelease(
          url: _quranpediaDumps.resolve(file['name']! as String),
          version: (file['built_at']! as String).substring(0, 10),
          bytes: file['bytes'] as int?,
          sha256: file['sha256'] as String?,
        );
      }
    });
  }

  /// A publisher's list may name only its own files.
  static Uri _trusted(String url, String host) {
    final uri = Uri.parse(url);
    if (uri.scheme != 'https' || uri.host != host) {
      throw FormatException('Unexpected address $url');
    }
    return uri;
  }

  static void _reading(void Function() read) {
    try {
      read();
      // A changed list surfaces as a cast or range error, whatever its shape.
    } on Object catch (error) {
      throw EditionDownloadException(.unavailable, error);
    }
  }

  Future<Map<String, Object?>> _json(Uri url) => _online(() async {
    final response = await _client.get(url).timeout(_idleTimeout);
    if (response.statusCode != 200) {
      throw EditionDownloadException(.unavailable, response.statusCode);
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, Object?>;
    } on Object catch (error) {
      throw EditionDownloadException(.unavailable, error);
    }
  });

  static Future<T> _online<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on EditionDownloadException {
      rethrow;
    } on TimeoutException catch (error) {
      throw EditionDownloadException(.offline, error);
    } on http.ClientException catch (error) {
      throw EditionDownloadException(.offline, error);
    } on SocketException catch (error) {
      throw EditionDownloadException(.offline, error);
    } on TlsException catch (error) {
      throw EditionDownloadException(.offline, error);
    }
  }

  /// Downloads, checks and installs [edition].
  ///
  /// Emits the downloaded share from 0 to 1, then null while the file is being
  /// converted, and closes once the edition can be read. Whatever was installed
  /// before stays in place until the new file has passed its checks.
  Stream<double?> download(QuranEdition edition) async* {
    yield 0;
    final release = await this.release(edition);
    final source = await _store.stagingFile(edition.id);
    final pack = File('${source.path}.pack');
    try {
      yield* _fetch(release, source);
      yield null;
      await _convert(edition, release, source, pack);
      // A download cancelled meanwhile ends here instead of being installed.
      yield null;
      await _store.install(edition.id, pack);
    } on FileSystemException catch (error) {
      throw EditionDownloadException(.storage, error);
    } finally {
      for (final file in [source, pack]) {
        if (file.existsSync()) await file.delete();
      }
    }
  }

  Stream<double?> _fetch(EditionRelease release, File target) async* {
    final request = http.Request('GET', release.url)
      // Keeps Content-Length equal to the bytes that arrive.
      ..headers['Accept-Encoding'] = 'identity';
    final response = await _online(
      () => _client.send(request).timeout(_idleTimeout),
    );
    if (response.statusCode != 200) {
      throw EditionDownloadException(.unavailable, response.statusCode);
    }
    final total = response.contentLength ?? release.bytes;
    final sink = target.openWrite();
    var received = 0;
    var shown = 0;
    try {
      await for (final chunk in response.stream.timeout(_idleTimeout)) {
        sink.add(chunk);
        received += chunk.length;
        if (total == null || total <= 0) continue;
        final percent = (received * 100 ~/ total).clamp(0, 100);
        if (percent > shown) {
          shown = percent;
          // Lets the disk keep up, so a large book never piles up in memory.
          await sink.flush();
          yield percent / 100;
        }
      }
    } on TimeoutException catch (error) {
      throw EditionDownloadException(.offline, error);
    } on http.ClientException catch (error) {
      throw EditionDownloadException(.offline, error);
    } finally {
      await sink.close();
    }
    if (response.contentLength case final length? when received != length) {
      throw EditionDownloadException(.offline, '$received of $length bytes');
    }
  }

  static Future<void> _convert(
    QuranEdition edition,
    EditionRelease release,
    File source,
    File pack,
  ) async {
    final (id, publisher) = (edition.id, edition.publisher);
    final (version, digest) = (release.version, release.sha256);
    final (sourcePath, packPath) = (source.path, pack.path);
    // Books do not comment on every ayah; a translation must be whole.
    final minimumAyat = edition.kind == .tafsir ? 1 : quranAyahCount;
    try {
      await Isolate.run(() async {
        if (digest != null) {
          final actual = await sha256.bind(File(sourcePath).openRead()).first;
          if ('$actual' != digest) throw const FormatException('Wrong digest');
        }
        switch (publisher) {
          case .quranEnc:
            convertQuranEncCsv(
              csvPath: sourcePath,
              packPath: packPath,
              id: id,
              version: version,
            );
          case .quranpedia:
            await convertQuranpediaDump(
              dumpPath: sourcePath,
              packPath: packPath,
              id: id,
              version: version,
            );
          case .tafsirCenter || .kingFahdComplex || .tanzil:
            File(sourcePath).copySync(packPath);
        }
        validateEditionPack(packPath, expectedId: id, minimumAyat: minimumAyat);
      });
    } on FileSystemException {
      rethrow;
      // Anything else means the file is not what the publisher promised.
    } on Object catch (error) {
      throw EditionDownloadException(.damaged, error);
    }
  }
}
