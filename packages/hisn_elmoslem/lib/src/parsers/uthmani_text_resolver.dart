import '../database/hisn_database.dart';
import '../models/content.dart';

/// Resolves Quranic text from the bundled Uthmani database.
final class UthmaniTextResolver {
  /// Creates a resolver backed by [database].
  UthmaniTextResolver(this._database);

  final HisnDatabase _database;

  /// Fetches concatenated Uthmani Arabic for a verse range.
  String getArabicText({
    required int surah,
    required int startAyah,
    required int endAyah,
  }) {
    final result = _database.uthmani.select('''
SELECT text, ayah FROM arabic_text
WHERE sura = ? AND ayah BETWEEN ? AND ?
ORDER BY ayah
''', [surah, startAyah, endAyah]);

    if (result.isEmpty) return '';

    final buffer = StringBuffer();
    for (final row in result) {
      if (buffer.isNotEmpty) buffer.write(' ');
      buffer
        ..write(row['text'])
        ..write(' ')
        ..write(_toArabicNumeral(row['ayah']! as int));
    }
    return buffer.toString().trim();
  }

  /// Fetches the words of [excerpt], with the number after each whole ending.
  String getExcerpt(HisnQuranExcerptLine excerpt) {
    final parts = <String>[];
    for (var ayah = excerpt.startAyah; ayah <= excerpt.endAyah; ayah++) {
      final words = (_database.uthmani.select(
        'SELECT text FROM arabic_text WHERE sura = ? AND ayah = ?',
        [excerpt.surah, ayah],
      ).single['text']! as String).split(' ');
      final first = ayah == excerpt.startAyah ? excerpt.startWord - 1 : 0;
      final last = ayah == excerpt.endAyah ? excerpt.endWord : words.length;
      parts.addAll(words.sublist(first, last));
      if (last == words.length) parts.add(_toArabicNumeral(ayah));
    }
    return parts.join(' ');
  }

  /// Resolves all Quranic lines in [content] to plain Arabic text.
  HisnContent resolvePlainText(HisnContent content) {
    if (content.lines.every((line) => line is HisnPlainLine)) return content;

    final resolvedLines = content.lines.map((line) {
      if (line is HisnQuranExcerptLine) {
        return HisnPlainLine('﴿ ${getExcerpt(line)} ﴾');
      }
      if (line is! HisnQuranLine) return line;

      final texts = <String>[];
      for (final range in line.ranges) {
        final text = getArabicText(
          surah: range.surah,
          startAyah: range.startAyah,
          endAyah: range.endAyah,
        );
        if (text.isNotEmpty) texts.add(' ﴿ $text ﴾');
      }

      return HisnPlainLine(texts.join('\n\n'));
    }).toList();

    return HisnContent(
      id: content.id,
      titleId: content.titleId,
      order: content.order,
      repeatCount: content.repeatCount,
      lines: resolvedLines,
      rawContent: content.rawContent,
      virtue: content.virtue,
      source: content.source,
      hokm: content.hokm,
      searchText: content.searchText,
      audio: content.audio,
      commentary: content.commentary,
    );
  }

  static String _toArabicNumeral(int number) {
    const easternArabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return number
        .toString()
        .split('')
        .map((digit) => easternArabic[int.parse(digit)])
        .join();
  }
}

/// Extension to resolve plain text on content.
extension HisnContentPlainTextX on HisnContent {
  /// Returns content with [HisnQuranLine] replaced by resolved Arabic prose.
  HisnContent resolvePlainText(UthmaniTextResolver resolver) =>
      resolver.resolvePlainText(this);

  /// Joins all lines into a single plain-text string after Quranic resolution.
  String toPlainText(UthmaniTextResolver resolver) {
    final resolved = resolvePlainText(resolver);
    return resolved.lines
        .map((line) => switch (line) {
              HisnPlainLine(:final text) => text,
              _ => '',
            })
        .where((text) => text.isNotEmpty)
        .join('\n\n');
  }
}
