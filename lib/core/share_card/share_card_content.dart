import 'package:flutter/painting.dart';
import 'package:tawaq/gen/fonts.gen.dart';

/// How a text is set on a share card.
enum ShareTextRole {
  /// The shared text itself. Its size follows its length.
  hero,

  /// The name of what follows it.
  title,

  /// Commentary and other prose.
  prose,

  /// The reference under an item of a booklet.
  source,
}

/// A stretch of text in one font.
class ShareRun {
  /// Creates a run.
  const new(this.text, {this.family, this.package, this.scale = 1});

  /// The words, exactly as the source has them.
  final String text;

  /// Font family. The block's own when null.
  final String? family;

  /// Package that holds [family].
  final String? package;

  /// Size against the rest of the block.
  final double scale;
}

/// One text on a share card.
///
/// Its characters are never changed: laying it out only decides where a line or
/// a card ends.
class ShareBlock {
  /// Creates a block.
  const new({
    required this.id,
    required this.runs,
    this.role = ShareTextRole.prose,
    this.heading = '',
    this.item = 0,
    this.count = 0,
    this.family = FontFamily.iBMPlexSansArabic,
    this.direction = TextDirection.rtl,
    this.lineHeight = 1.8,
    this.centered,
    this.stops = const [],
    this.plain,
  });

  /// Stable id.
  final String id;

  /// The text.
  final List<ShareRun> runs;

  /// How it is set.
  final ShareTextRole role;

  /// Short label above it.
  final String heading;

  /// Number of the booklet item it belongs to, from 1. Zero outside a booklet.
  final int item;

  /// How often the item is repeated. Nothing is drawn up to one.
  final int count;

  /// Font of the runs that name none.
  final String family;

  /// Reading direction.
  final TextDirection direction;

  /// Line pitch against the font size.
  final double lineHeight;

  /// Centred, or set flush. When null a short text is centred.
  final bool? centered;

  /// Offsets where a card may end best, such as the end of an ayah. Without
  /// them a card ends after a sentence, or after a line.
  final List<int> stops;

  /// The words of [runs], when those are glyphs of the mushaf's fonts, which
  /// only a card can show.
  final String? plain;

  /// The whole text.
  String get text => runs.map((run) => run.text).join();
}

/// How a line of the source is shown.
enum ShareSourceTone {
  /// The name of the source.
  strong,

  /// A detail with its label.
  plain,

  /// An accepted ruling.
  positive,

  /// A rejected ruling.
  negative,

  /// A ruling Dorar does not mark either way.
  unmarked,
}

/// One line of the source that every card carries.
class ShareSourceLine {
  /// Creates a line.
  const new(this.text, {this.label, this.tone = ShareSourceTone.plain});

  /// The value, exactly as the source has it.
  final String text;

  /// What the value is.
  final String? label;

  /// How it is shown.
  final ShareSourceTone tone;
}

/// The cover of a booklet.
class ShareCover {
  /// Creates a cover.
  const new({required this.title, this.subtitle});

  /// Chapter.
  final String title;

  /// The book it comes from.
  final String? subtitle;
}

/// What a share card, a share set or a booklet says.
class ShareCardContent {
  /// Creates the content.
  const new({
    required this.name,
    required this.blocks,
    this.title,
    this.titleHeight = 1.5,
    this.source = const [],
    this.cover,
    this.appName = true,
    this.parts = 1,
    this.part,
  }) : assert(parts == 1 || part != null, 'Parts need a way to make a card');

  /// Names the content for screen readers and copied text.
  final String name;

  /// Drawn at the top of every card.
  final ShareRun? title;

  /// Line pitch of [title].
  final double titleHeight;

  /// The texts, in order.
  final List<ShareBlock> blocks;

  /// The source, at the foot of every card.
  final List<ShareSourceLine> source;

  /// Makes a booklet: a cover, then many items on each page.
  final ShareCover? cover;

  /// Whether the app signs the cards.
  final bool appName;

  /// How many parts belong together only within themselves, such as the ayat of
  /// a range, each with its translation. A set never splits a part that fits on
  /// one card.
  final int parts;

  /// The card that holds the parts from the first to the last number given,
  /// counted from 0, with a source that names only those.
  final ShareCardContent Function(int first, int last)? part;

  /// Everything the cards say, to paste as text.
  String get plainText {
    final parts = <String>[if (isBooklet) cover!.title];
    var item = 0;
    for (final block in blocks) {
      if (block.role == ShareTextRole.title) continue;
      final opens = block.item > 0 && block.item != item;
      item = block.item;
      parts.add(
        [
          if (opens) '$item.${block.count > 1 ? ' ×${block.count}' : ''}',
          if (block.heading.isNotEmpty) '${block.heading}:',
          block.plain ?? block.text,
          if (!isBooklet && block.count > 1) '×${block.count}',
        ].join('\n'),
      );
    }
    if (source.isNotEmpty) {
      parts.add(
        [
          for (final line in source) [?line.label, line.text].join(' '),
        ].join('\n'),
      );
    }
    return parts.join('\n\n');
  }

  /// Whether it is a booklet.
  bool get isBooklet => cover != null;
}
