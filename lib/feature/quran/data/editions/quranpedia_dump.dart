import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/feature/quran/data/editions/edition_pack.dart';

final _ayahsStart = RegExp(r'"ayahs"\s*:\s*\[');

/// Converts a Quranpedia book dump into an edition pack.
///
/// Dumps repeat a passage on every ayah it explains, so a 9 MB download can
/// unpack to more than 100 MB of JSON. The file is therefore read as a stream
/// and decoded one ayah at a time, keeping only the current surah's passages.
Future<void> convertQuranpediaDump({
  required String dumpPath,
  required String packPath,
  required String id,
  required String version,
}) async {
  final writer = EditionPackWriter.create(packPath, id: id, version: version);
  var finished = false;
  try {
    var sura = 0;
    final passageIds = <String, int>{};
    await for (final ayah in readQuranpediaAyat(File(dumpPath).openRead())) {
      final ayahSura = ayah['surah'] as int;
      final aya = ayah['ayah'] as int;
      if (ayahSura != sura) {
        sura = ayahSura;
        passageIds.clear();
      }
      var order = 0;
      final linked = <int>{};
      for (final raw in ayah['content'] as List<Object?>) {
        final content = raw! as Map<String, Object?>;
        final text = (content['text'] as String?)?.trim() ?? '';
        if (text.isEmpty) continue;
        final range = content['ayahs']?.toString() ?? '';
        final passageId = passageIds['$range|$text'] ??= () {
          final (first, last) = quranpediaAyahRange(range, sura, aya);
          return writer.add(
            EditionPassage(
              sura: sura,
              firstAya: first,
              lastAya: last,
              text: text,
              volume: _positiveInt(content['part']),
              page: _positiveInt(content['page']),
            ),
          );
        }();
        if (linked.add(passageId)) writer.link(sura, aya, order++, passageId);
      }
    }
    writer.finish();
    finished = true;
  } finally {
    if (!finished) writer.close();
  }
}

/// Reads the ayat a passage says it covers, falling back to the [aya] that
/// carries it.
///
/// Most books count from the start of the Quran, so 262 on 2:255 means 2:255;
/// a few count from the start of the surah.
(int, int) quranpediaAyahRange(String value, int sura, int aya) {
  final numbers = [
    for (final match in RegExp(r'\d+').allMatches(value))
      int.parse(match.group(0)!),
  ];
  final before = Ayah.globalIdFor(surah: sura, ayahInSurah: 1)! - 1;
  final count = AyahIdResolver.ayahsPerSurah[sura - 1];
  final List<int> local;
  if (numbers.contains(before + aya) &&
      numbers.every((n) => n > before && n <= before + count)) {
    local = [for (final n in numbers) n - before];
  } else if (numbers.contains(aya) && numbers.every((n) => n <= count)) {
    local = numbers;
  } else {
    return (aya, aya);
  }
  return (local.reduce(min), local.reduce(max));
}

int? _positiveInt(Object? value) {
  final number = value is int ? value : int.tryParse('$value');
  return number == null || number <= 0 ? null : number;
}

/// Yields each element of the dump's `ayahs` array from gzipped [bytes].
Stream<Map<String, Object?>> readQuranpediaAyat(
  Stream<List<int>> bytes,
) async* {
  var buffer = '';
  var inArray = false;
  // Scanner state for the element being read, relative to `buffer`.
  var position = 0;
  var start = -1;
  var depth = 0;
  var inString = false;
  var escaped = false;

  await for (final chunk
      in bytes.transform(gzip.decoder).transform(utf8.decoder)) {
    buffer += chunk;
    if (!inArray) {
      final match = _ayahsStart.firstMatch(buffer);
      if (match == null) continue;
      buffer = buffer.substring(match.end);
      inArray = true;
    }
    while (position < buffer.length) {
      final unit = buffer.codeUnitAt(position++);
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (unit == 0x5C) {
          escaped = true;
        } else if (unit == 0x22) {
          inString = false;
        }
      } else if (unit == 0x22) {
        inString = true;
      } else if (unit == 0x7B || unit == 0x5B) {
        if (depth++ == 0) start = position - 1;
      } else if (unit == 0x7D || unit == 0x5D) {
        // Closes the array itself.
        if (depth == 0) return;
        if (--depth == 0) {
          yield jsonDecode(buffer.substring(start, position))
              as Map<String, Object?>;
          start = -1;
        }
      }
    }
    buffer = start < 0 ? '' : buffer.substring(start);
    position = buffer.length;
    if (start >= 0) start = 0;
  }
  throw const FormatException('The dump ended before its last ayah');
}
