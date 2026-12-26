import 'dart:convert';
import 'dart:io';

import 'package:tawaq/feature/quran/data/editions/edition_pack.dart';

/// Converts a CSV file published by QuranEnc into an edition pack.
///
/// QuranEnc permits republishing on condition that the text is not changed, so
/// every translation and footnote is stored exactly as the file has it.
void convertQuranEncCsv({
  required String csvPath,
  required String packPath,
  required String id,
  required String version,
}) {
  final rows = parseCsv(utf8.decode(File(csvPath).readAsBytesSync()));
  final columns = rows.indexWhere(
    (row) => row.contains('sura') && row.contains('translation'),
  );
  if (columns < 0) throw const FormatException('No translation table');
  int column(String name) => rows[columns].indexOf(name);
  final (sura, aya, text, notes) = (
    column('sura'),
    column('aya'),
    column('translation'),
    column('footnotes'),
  );

  final writer = EditionPackWriter.create(packPath, id: id, version: version);
  var finished = false;
  try {
    for (final row in rows.skip(columns + 1)) {
      if (row.length <= text) continue;
      final suraNumber = int.parse(row[sura]);
      final ayaNumber = int.parse(row[aya]);
      final footnotes = notes >= 0 && notes < row.length
          ? row[notes].trim()
          : '';
      writer.link(
        suraNumber,
        ayaNumber,
        0,
        writer.add(
          EditionPassage(
            sura: suraNumber,
            firstAya: ayaNumber,
            lastAya: ayaNumber,
            text: row[text].trim(),
            notes: footnotes.isEmpty ? null : footnotes,
          ),
        ),
      );
    }
    writer.finish();
    finished = true;
  } finally {
    if (!finished) writer.close();
  }
}

/// Splits RFC 4180 CSV, where quoted fields hold commas, quotes and newlines.
List<List<String>> parseCsv(String source) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var quoted = false;

  void endField() {
    row.add(field.toString());
    field.clear();
  }

  void endRow() {
    endField();
    if (row.length > 1 || row.single.isNotEmpty) rows.add(row);
    row = [];
  }

  // Runs of ordinary text are copied whole; only the delimiters are examined.
  final delimiter = RegExp('[",\r\n]');
  var cursor = source.startsWith('\uFEFF') ? 1 : 0;
  while (cursor < source.length) {
    if (quoted) {
      final quote = source.indexOf('"', cursor);
      if (quote < 0) throw const FormatException('Unclosed quote in CSV');
      field.write(source.substring(cursor, quote));
      if (quote + 1 < source.length && source[quote + 1] == '"') {
        field.write('"');
        cursor = quote + 2;
      } else {
        quoted = false;
        cursor = quote + 1;
      }
      continue;
    }
    final next = source.indexOf(delimiter, cursor);
    if (next < 0) {
      field.write(source.substring(cursor));
      break;
    }
    field.write(source.substring(cursor, next));
    cursor = next + 1;
    switch (source[next]) {
      case '"':
        quoted = true;
      case ',':
        endField();
      case '\n':
        endRow();
    }
  }
  if (field.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}
