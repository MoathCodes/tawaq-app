import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:tawaq/feature/quran/data/editions/edition_downloader.dart';
import 'package:tawaq/feature/quran/data/editions/edition_store.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_editions.dart';
import 'package:tawaq/feature/quran/presentation/providers/edition_library_provider.dart';

final QuranEdition _mujahid = QuranEditions.byId('mujahid')!;
final QuranEdition _muqatil = QuranEditions.byId('muqatil')!;

List<int> _dump(String text) => gzip.encode(
  utf8.encode(
    jsonEncode({
      'ayahs': [
        {
          'surah': 1,
          'ayah': 1,
          'content': [
            {'text': text, 'part': '1', 'page': 1, 'ayahs': '1'},
          ],
        },
      ],
    }),
  ),
);

/// Quranpedia with one book, whose file and manifest a test can change.
class _Publisher {
  List<int> file = _dump('قال مجاهد');
  String builtAt = '2026-01-01T00:00:00+00:00';
  String key = 'tafsir-book-269';
  String? digest;
  List<Object?> removed = const [];
  int status = 200;
  bool offline = false;
  StreamController<List<int>>? body;

  http.Client get client => MockClient.streaming((request, _) async {
    if (offline) throw const SocketException('No route');
    if (request.url.host == 'quranenc.com') {
      return http.StreamedResponse(
        Stream.value(utf8.encode('{"translations": []}')),
        200,
      );
    }
    if (request.url.path.endsWith('manifest.json')) {
      final json = utf8.encode(
        jsonEncode({
          'removed_books': [
            {'books': removed},
          ],
          'files': [
            {
              'name': '$key.json.gz',
              'dataset': key,
              'bytes': file.length,
              'built_at': builtAt,
              'sha256': digest ?? '${sha256.convert(file)}',
            },
          ],
        }),
      );
      return http.StreamedResponse(Stream.value(json), 200);
    }
    return http.StreamedResponse(
      body?.stream ?? Stream.value(file),
      status,
      contentLength: file.length,
    );
  });
}

void main() {
  late Directory temp;
  late _Publisher publisher;
  late ProviderContainer container;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('editions');
    publisher = _Publisher();
    final store = EditionStore(
      downloads: () async => Directory(p.join(temp.path, 'editions')),
      bundledFallback: () async => Directory(p.join(temp.path, 'bundled')),
      assetsRoot: Directory.current,
    );
    container = ProviderContainer.test(
      retry: (_, _) => null,
      overrides: [
        editionStoreProvider.overrideWithValue(store),
        editionDownloaderProvider.overrideWithValue(
          EditionDownloader(
            client: publisher.client,
            store: store,
            idleTimeout: const Duration(seconds: 5),
          ),
        ),
      ],
    );
    addTearDown(() async {
      await store.dispose();
      temp.deleteSync(recursive: true);
    });
  });

  EditionLibraryState state() => container.read(editionLibraryProvider).value!;

  Future<void> settled(QuranEdition edition) async {
    for (var i = 0; i < 500; i++) {
      final transfer = state().transfers[edition.id];
      if (transfer is! EditionTransferRunning) return;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('The download never settled');
  }

  Future<EditionDownloadFailure?> attempt([QuranEdition? edition]) async {
    final target = edition ?? _mujahid;
    await container.read(editionLibraryProvider.future);
    container.read(editionLibraryProvider.notifier).download(target);
    await settled(target);
    final transfer = state().transfers[target.id];
    return transfer is EditionTransferFailed ? transfer.failure : null;
  }

  List<String> files() => [
    for (final file in Directory(p.join(temp.path, 'editions')).listSync())
      p.basename(file.path),
  ];

  test('downloads, reads, and deletes a book', () async {
    final passages = editionPassagesProvider(_mujahid, 1, 1);
    container.listen(passages, (_, _) {});
    expect(await container.read(passages.future), isNull);

    expect(await attempt(), isNull);
    expect(files(), ['mujahid.db']);
    expect(state().installed['mujahid']!.version, '2026-01-01');
    expect(
      (await container.read(passages.future))!.single.text,
      'قال مجاهد',
    );

    await container.read(editionLibraryProvider.notifier).remove(_mujahid);
    expect(files(), isEmpty);
    await pumpEventQueue();
    expect(await container.read(passages.future), isNull);
  });

  test('each failure is named and leaves nothing behind', () async {
    publisher.offline = true;
    expect(await attempt(), EditionDownloadFailure.offline);

    publisher
      ..offline = false
      ..status = 404;
    expect(await attempt(), EditionDownloadFailure.unavailable);

    publisher
      ..status = 200
      ..digest = '0' * 64;
    expect(await attempt(), EditionDownloadFailure.damaged);

    publisher
      ..digest = null
      ..file = [1, 2, 3];
    expect(await attempt(), EditionDownloadFailure.damaged);

    publisher.removed = [269];
    expect(await attempt(), EditionDownloadFailure.withdrawn);
    expect(files(), isEmpty);

    // The same book succeeds once the publisher is well again.
    publisher
      ..removed = const []
      ..file = _dump('نص');
    expect(await attempt(), isNull);
    expect(files(), ['mujahid.db']);
  });

  test('a failed update keeps the copy that was already there', () async {
    expect(await attempt(), isNull);
    publisher
      ..builtAt = '2026-02-02T00:00:00+00:00'
      ..digest = '0' * 64;
    await container.read(editionLibraryProvider.notifier).checkForUpdates();
    expect(state().updates['mujahid'], '2026-02-02');

    expect(await attempt(), EditionDownloadFailure.damaged);
    expect(state().installed['mujahid']!.version, '2026-01-01');
    final store = container.read(editionStoreProvider);
    expect((await store.read(_mujahid, 1, 1)).single.text, 'قال مجاهد');

    publisher
      ..digest = null
      ..file = _dump('مصحح');
    expect(await attempt(), isNull);
    expect(state().updates, isNot(contains('mujahid')));
    expect((await store.read(_mujahid, 1, 1)).single.text, 'مصحح');
  });

  test('stopping a download removes it and allows another try', () async {
    final body = StreamController<List<int>>();
    publisher.body = body;
    await container.read(editionLibraryProvider.future);
    final library = container.read(editionLibraryProvider.notifier)
      ..download(_mujahid);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(state().transfers['mujahid'], isA<EditionTransferRunning>());
    library.cancel(_mujahid);
    expect(state().transfers, isEmpty);
    body.add(publisher.file);
    await body.close();

    publisher.body = null;
    expect(await attempt(), isNull);
    expect(state().installed, contains('mujahid'));
  });

  test('a downloaded update replaces a bundled book, and deleting it '
      'brings the bundled text back', () async {
    publisher
      ..key = 'tafsir-book-27755'
      ..file = _dump('نسخة أحدث');
    final store = container.read(editionStoreProvider);
    final bundled = (await store.read(_muqatil, 1, 1)).first.text;
    expect(await attempt(_muqatil), isNull);
    expect((await store.read(_muqatil, 1, 1)).single.text, 'نسخة أحدث');
    await container.read(editionLibraryProvider.notifier).remove(_muqatil);
    expect((await store.read(_muqatil, 1, 1)).first.text, bundled);
  });

  test('a book its publisher took down is reported', () async {
    expect(await attempt(), isNull);
    publisher.removed = [269];
    await container.read(editionLibraryProvider.notifier).checkForUpdates();
    expect(state().withdrawn, {'mujahid'});
  });

  test('leftovers of an interrupted run are cleared at start', () async {
    final folder = Directory(p.join(temp.path, 'editions'))
      ..createSync(recursive: true);
    File(p.join(folder.path, 'qurtubi.0.staging')).writeAsStringSync('x');
    File(p.join(folder.path, 'broken.db')).writeAsStringSync('not a database');
    await container.read(editionLibraryProvider.future);
    expect(files(), ['broken.db']);
    expect(state().installed, isEmpty);
  });
}
