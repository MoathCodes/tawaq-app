import 'package:flutter/foundation.dart';

/// Role of a stretch of text inside a tafsir paragraph.
enum TafsirRunKind {
  /// The author's own words.
  prose,

  /// Quran text the author quotes.
  ayah,

  /// A surah and ayah reference after a quotation.
  reference,

  /// Text the publisher emphasises, usually a hadith's wording.
  emphasis,

  /// A number pointing to a footnote.
  footnoteMark,
}

/// A stretch of text with one role.
@immutable
class TafsirRun {
  /// Creates a run.
  const new(this.text, [this.kind = TafsirRunKind.prose]);

  final String text;
  final TafsirRunKind kind;

  @override
  bool operator ==(Object other) =>
      other is TafsirRun && other.text == text && other.kind == kind;

  @override
  int get hashCode => Object.hash(text, kind);

  @override
  String toString() => '${kind.name}:"$text"';
}

/// One visual block of a tafsir passage.
@immutable
sealed class TafsirBlock {
  const new();
}

/// A paragraph or heading.
class TafsirParagraph extends TafsirBlock {
  /// Creates a paragraph.
  const new(this.runs, {this.isHeading = false});

  final List<TafsirRun> runs;
  final bool isHeading;
}

/// Lines of verse, each with its hemistichs.
class TafsirPoem extends TafsirBlock {
  /// Creates a poem.
  const new(this.lines);

  final List<List<String>> lines;
}

/// A passage ready to display.
@immutable
class TafsirDocument {
  /// Creates a document.
  const new({
    required this.blocks,
    this.footnotes = const [],
    this.firstAya,
    this.lastAya,
    this.volume,
    this.page,
  });

  final List<TafsirBlock> blocks;
  final List<TafsirParagraph> footnotes;

  /// Ayat the passage explains together.
  final int? firstAya;
  final int? lastAya;

  /// Place in the printed edition.
  final int? volume;
  final int? page;

  /// Whether one commentary covers more than one ayah.
  bool get coversSeveralAyat =>
      firstAya != null && lastAya != null && lastAya! > firstAya!;

  bool get isEmpty => blocks.isEmpty && footnotes.isEmpty;
}
