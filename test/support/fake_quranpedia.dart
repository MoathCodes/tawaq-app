import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A Quranpedia book holding [text] for the first ayah.
List<int> quranpediaDump(String text) => gzip.encode(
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
class FakeQuranpedia {
  List<int> file = quranpediaDump('قال مجاهد');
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
