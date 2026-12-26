import 'package:tawaq/feature/quran/domain/models/tafsir_document.dart';
import 'package:tawaq/feature/quran/domain/services/tafsir_text_normalizer.dart';

/// Turns a publisher's tafsir markup into blocks.
///
/// Every character of text survives: a tag the parser does not know is
/// skipped and what it wraps stays prose.
abstract final class TafsirMarkupParser {
  // Digits in tag names appear as Arabic numerals in part of the source data.
  static final _tag = RegExp(r'<(/?)([a-zA-Z][a-zA-Z0-9٠-٩]*)([^<>]*)>');
  static final _class = RegExp('class\\s*=\\s*["\']([^"\']*)["\']');
  static final _heading = RegExp(r'^h[1-6١-٦]$');
  static final _entity = RegExp('&(#x?[0-9a-fA-F]+|[a-zA-Z]+);');
  static final _whitespace = RegExp(r'[ \t\r\u00A0]+');

  static const _entities = {
    'nbsp': ' ',
    'amp': '&',
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'laquo': '«',
    'raquo': '»',
  };

  /// Parses one passage.
  static TafsirDocument parse(
    String markup, {
    int? firstAya,
    int? lastAya,
    int? volume,
    int? page,
  }) {
    final builder = _DocumentBuilder();
    var cursor = 0;
    for (final match in _tag.allMatches(markup)) {
      builder.text(_decode(markup.substring(cursor, match.start)));
      cursor = match.end;
      final name = match.group(2)!.toLowerCase();
      if (match.group(1) == '/') {
        builder.close(name);
      } else {
        final attributes = match.group(3)!;
        builder.open(
          name,
          _class.firstMatch(attributes)?.group(1)?.split(' ') ?? const [],
        );
      }
    }
    builder
      ..text(_decode(markup.substring(cursor)))
      ..endParagraph();
    return TafsirDocument(
      blocks: List.unmodifiable(builder.blocks),
      footnotes: List.unmodifiable(builder.footnotes),
      firstAya: firstAya,
      lastAya: lastAya,
      volume: volume,
      page: page,
    );
  }

  static String _decode(String text) => text
      .replaceAllMapped(_entity, (match) {
        final body = match.group(1)!;
        if (!body.startsWith('#')) return _entities[body] ?? match.group(0)!;
        final code = body.startsWith('#x')
            ? int.tryParse(body.substring(2), radix: 16)
            : int.tryParse(body.substring(1));
        return code == null || code > 0x10FFFF
            ? match.group(0)!
            : String.fromCharCode(code);
      })
      .replaceAll(_whitespace, ' ');
}

typedef _OpenTag = ({String name, TafsirRunKind? kind, bool footnotes});

class _DocumentBuilder {
  final blocks = <TafsirBlock>[];
  final footnotes = <TafsirParagraph>[];

  final _stack = <_OpenTag>[];
  var _runs = <TafsirRun>[];
  var _isHeading = false;

  List<List<String>>? _poem;
  StringBuffer? _hemistich;

  bool get _inFootnotes => _stack.any((tag) => tag.footnotes);

  TafsirRunKind get _kind {
    for (final tag in _stack.reversed) {
      if (tag.kind != null) return tag.kind!;
    }
    return TafsirRunKind.prose;
  }

  void open(String name, List<String> classes) {
    switch (name) {
      case 'br' || 'hr':
        endParagraph();
        return;
      case 'table':
        endParagraph();
        _poem = [];
      case 'tr':
        _poem?.add([]);
      case 'td' || 'th':
        if (_poem != null) _hemistich = StringBuffer();
      case 'p' || 'div' || 'ul' || 'ol' || 'li':
        endParagraph();
      default:
        if (TafsirMarkupParser._heading.hasMatch(name)) {
          endParagraph();
          _isHeading = true;
        }
    }
    _stack.add((
      name: name,
      kind: _kindOf(name, classes),
      footnotes: classes.contains('foot-notes'),
    ));
  }

  static TafsirRunKind? _kindOf(String name, List<String> classes) {
    for (final value in classes) {
      switch (value) {
        case 'book-ayah' || 'aya':
          return TafsirRunKind.ayah;
        case 'surah-ref':
          return TafsirRunKind.reference;
      }
    }
    return switch (name) {
      'strong' || 'b' => TafsirRunKind.emphasis,
      'a' when classes.contains('foot-note') => TafsirRunKind.footnoteMark,
      _ => null,
    };
  }

  void close(String name) {
    switch (name) {
      case 'td' || 'th':
        final hemistich = _hemistich?.toString().trim() ?? '';
        _hemistich = null;
        final poem = _poem;
        if (poem != null && hemistich.isNotEmpty) {
          if (poem.isEmpty) poem.add([]);
          poem.last.add(hemistich);
        }
      case 'table':
        final lines = [
          for (final line in _poem ?? const <List<String>>[])
            if (line.isNotEmpty) line,
        ];
        _poem = null;
        _hemistich = null;
        if (lines.isNotEmpty) blocks.add(TafsirPoem(lines));
      case 'p' || 'div' || 'ul' || 'ol' || 'li':
        endParagraph();
      default:
        if (TafsirMarkupParser._heading.hasMatch(name)) endParagraph();
    }
    // A stray closing tag must not close an unrelated open one.
    final index = _stack.lastIndexWhere((tag) => tag.name == name);
    if (index >= 0) _stack.removeRange(index, _stack.length);
  }

  void text(String value) {
    if (value.isEmpty) return;
    final hemistich = _hemistich;
    if (hemistich != null) {
      hemistich.write(value);
      return;
    }
    final lines = value.split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (i > 0) endParagraph();
      if (lines[i].isNotEmpty) _append(lines[i], _kind);
    }
  }

  void _append(String text, TafsirRunKind kind) {
    if (_runs.isNotEmpty && _runs.last.kind == kind) {
      _runs.last = TafsirRun(_runs.last.text + text, kind);
    } else {
      _runs.add(TafsirRun(text, kind));
    }
  }

  void endParagraph() {
    final runs = _displayRuns(_runs);
    final isHeading = _isHeading;
    _runs = [];
    _isHeading = false;
    if (runs.isEmpty) return;
    final paragraph = TafsirParagraph(runs, isHeading: isHeading);
    if (_inFootnotes) {
      footnotes.add(paragraph);
    } else {
      blocks.add(paragraph);
    }
  }

  /// Applies display typography and keeps one space where runs meet.
  static List<TafsirRun> _displayRuns(List<TafsirRun> source) {
    final result = <TafsirRun>[];
    for (final run in source) {
      if (run.text.trim().isEmpty) {
        if (result.isNotEmpty) _ensureTrailingSpace(result);
        continue;
      }
      final leading = run.text.startsWith(' ');
      final trailing = run.text.endsWith(' ');
      final text = run.kind == TafsirRunKind.ayah
          ? TafsirTextNormalizer.formatAyahDisplay(run.text.trim())
          : _typography(run.text.trim());
      if (text.isEmpty) continue;
      // A quotation set flush against prose still needs a gap to be readable.
      final quotationMeetsProse =
          result.isNotEmpty &&
          (run.kind == TafsirRunKind.ayah ||
              run.kind == TafsirRunKind.reference);
      if (result.isNotEmpty && (leading || quotationMeetsProse)) {
        _ensureTrailingSpace(result);
      }
      result.add(TafsirRun(trailing ? '$text ' : text, run.kind));
    }
    if (result.isNotEmpty) {
      final last = result.removeLast();
      result.add(TafsirRun(last.text.trimRight(), last.kind));
    }
    return result;
  }

  static final _spaceBeforeMark = RegExp(r'\s+(?=[،؛.؟!:)\]»])');
  static final _spaceAfterOpening = RegExp(r'(?<=[(\[«])\s+');

  /// Closes gaps around punctuation. The words are the publisher's and stay.
  static String _typography(String text) => text
      .replaceAll(_spaceBeforeMark, '')
      .replaceAll(_spaceAfterOpening, '');

  static void _ensureTrailingSpace(List<TafsirRun> runs) {
    final last = runs.last;
    if (last.text.endsWith(' ')) return;
    runs.last = TafsirRun('${last.text} ', last.kind);
  }
}
