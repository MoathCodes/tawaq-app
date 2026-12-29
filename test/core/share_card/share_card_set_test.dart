import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/core/share_card/share_card_look.dart';
import 'package:tawaq/core/share_card/share_card_set.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

ShareCardColors _colors(
  ShareCardLook look, {
  AppPalette palette = AppPalette.manuscript,
  bool dark = false,
}) => ShareCardColors.of(
  buildAppTheme(
    palette: palette,
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    touch: false,
    textScale: 1,
  ),
  look,
);

/// Invented words, so no religious text is needed to test the layout.
String _words(int count) => List.filled(count, 'نصٌّ تجريبيٌّ.').join(' ');

ShareBlock _hero(String text, {String id = 'text', int item = 0}) => ShareBlock(
  id: id,
  item: item,
  runs: [ShareRun(text)],
  role: ShareTextRole.hero,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Loads the digits of each language, as the app does.
  setUpAll(() => GlobalMaterialLocalizations.delegate.load(const Locale('ar')));
  final l10n = lookupAppLocalizations(const Locale('ar'));
  const source = [
    ShareSourceLine('Fixture book', tone: ShareSourceTone.strong),
  ];

  Future<ShareCardSet> compose(
    ShareCardContent content, {
    double textScale = 1,
    ShareCardColors? colors,
    bool Function()? cancelled,
  }) => ShareCardSet.compose(
    content: content,
    colors: colors ?? _colors(.paper),
    l10n: l10n,
    textScale: textScale,
    cancelled: cancelled,
  );

  ShareCardContent card(String text) =>
      ShareCardContent(name: 'Fixture', blocks: [_hero(text)], source: source);

  ShareCardContent booklet(List<ShareBlock> blocks) => ShareCardContent(
    name: 'Fixture',
    cover: const ShareCover(title: 'Fixture'),
    blocks: blocks,
  );

  /// Every block comes back whole, cut only between letters, inside the card.
  void expectWhole(ShareCardSet set) {
    final slices = [
      for (final page in set.pages)
        ...page.slices.where((slice) => !slice.isRepeat),
    ];
    for (final block in set.content.blocks) {
      final parts = slices.where((slice) => slice.block == block).toList();
      expect(parts.map((slice) => slice.text).join(), block.text);
      final letters = {0};
      var end = 0;
      for (final letter in block.text.characters) {
        letters.add(end += letter.length);
      }
      expect(letters, containsAll([for (final part in parts) part.end]));
    }
    for (final (index, page) in set.pages.indexed) {
      if (page.slices.isEmpty) continue;
      final bottom = set.bodyTopOf(index) + page.slices.last.bottom;
      expect(set.bodyTopOf(index), greaterThan(0));
      expect(bottom, lessThan(ShareCardSet.size.height));
      for (final (before, after) in [
        for (var i = 1; i < page.slices.length; i++)
          (page.slices[i - 1], page.slices[i]),
      ]) {
        expect(after.y, greaterThanOrEqualTo(before.bottom));
      }
    }
  }

  for (final words in [1, 12, 60, 400, 2500]) {
    test('a card of $words words is whole', () async {
      final set = await compose(card(_words(words)));
      expectWhole(set);
      expect(set.pages.length, words <= 12 ? 1 : greaterThan(0));
    });
  }

  for (final scale in [0.8, 1.0, 1.3, 1.6]) {
    test('a booklet is whole at text size $scale', () async {
      final set = await compose(
        booklet([
          _hero('${_words(500)} 👨‍👩‍👧‍👦', id: '1', item: 1),
          _hero(_words(2), id: '2', item: 2),
        ]),
        textScale: scale,
      );
      expect(set.pages.first.isCover, isTrue);
      expectWhole(set);
      final on = [for (final page in set.pages.skip(1)) ...page.slices]
          .where((slice) => slice.start > 0);
      expect(on, isNotEmpty);
      for (final slice in on) {
        expect(slice.heading, contains(l10n.fortressContinued));
      }
    });
  }

  /// Parts as a range of ayat has them: a text that runs on from one to the
  /// next, then the meaning of each.
  ShareCardContent range(List<int> lengths, {bool meanings = true}) {
    ShareCardContent part(int first, int last) {
      final stops = <int>[];
      final runs = <ShareRun>[];
      var end = 0;
      for (var i = first; i <= last; i++) {
        final text = '${_words(lengths[i])} ';
        runs.add(ShareRun(text));
        stops.add(end += text.length);
      }
      return ShareCardContent(
        name: 'Fixture',
        source: [ShareSourceLine('${first + 1} to ${last + 1}')],
        parts: last - first + 1,
        part: (from, to) => part(first + from, first + to),
        blocks: [
          ShareBlock(
            id: 'text-$first',
            runs: runs,
            stops: stops,
            role: ShareTextRole.hero,
            centered: true,
          ),
          if (meanings)
            for (var i = first; i <= last; i++)
              ShareBlock(
                id: 'meaning-$i',
                runs: [ShareRun('${i + 1}. ${'meaning ' * lengths[i] * 2}')],
                direction: TextDirection.ltr,
                centered: false,
              ),
        ],
      );
    }

    return part(0, lengths.length - 1);
  }

  /// How full the card at [index] is.
  double bottomOf(ShareCardSet set, int index) =>
      set.pages[index].slices.last.bottom;

  for (final meanings in [true, false]) {
    for (final (name, lengths) in [
      ('eight middling parts', [6, 5, 7, 6, 6, 7, 5, 4]),
      ('a short last part', [4, 4, 4, 4, 4, 4, 1]),
      ('many short parts', List.filled(60, 3)),
      ('uneven parts', [1, 8, 2, 7, 3, 3, 8, 1, 1, 6, 2]),
    ]) {
      test(
        '$name stay whole, ${meanings ? 'with' : 'without'} meanings',
        () async {
          final set = await compose(range(lengths, meanings: meanings));
          expect(set.pages.length, greaterThan(1));
          var next = 1;
          for (final (index, page) in set.pages.indexed) {
            final [from, to] = [
              for (final word in set.sourceOf(index).single.text.split(' to '))
                int.parse(word),
            ];
            expect(from, next, reason: 'the cards name the parts in order');
            next = to + 1;
            expect(
              page.slices.map((slice) => slice.text),
              range(
                lengths,
                meanings: meanings,
              ).part!(from - 1, to - 1).blocks.map((block) => block.text),
              reason: 'a card holds its parts whole, each with its meaning',
            );
          }
          expect(next, lengths.length + 1);
        },
      );
    }
  }

  test('no card is left with one short part', () async {
    final set = await compose(range([4, 4, 4, 4, 4, 4, 1]));
    final last = set.pages.length - 1;
    expect(set.sourceOf(last).single.text, isNot('7 to 7'));
    expect(bottomOf(set, last), greaterThan(bottomOf(set, 0) * 0.5));
  });

  test(
    'a long text leaves no stray line on the card of its commentary',
    () async {
      for (var words = 60; words < 160; words += 9) {
        final set = await compose(
          ShareCardContent(
            name: 'Fixture',
            source: source,
            blocks: [
              _hero(_words(words)),
              ShareBlock(id: 'prose', runs: [ShareRun(_words(60))]),
            ],
          ),
        );
        expectWhole(set);
        for (final page in set.pages) {
          final slice = page.slices.first;
          if (slice.block.id != 'text' || slice.start == 0) continue;
          expect(
            slice.height,
            greaterThan(slice.size * slice.block.lineHeight * 2.5),
            reason: '$words words',
          );
        }
      }
    },
  );

  test('only a part too long for a card is split', () async {
    final lengths = [3, 90, 3, 3];
    final set = await compose(range(lengths));
    final long = [
      for (final (index, page) in set.pages.indexed)
        if (set.sourceOf(index).single.text == '2 to 2') page,
    ];
    expect(long.length, greaterThan(1));
    final texts = [for (final page in long) ...page.slices];
    final whole = range(lengths).part!(1, 1);
    for (final block in whole.blocks) {
      expect(
        texts
            .where((slice) => slice.block.id == block.id)
            .map((slice) => slice.text)
            .join(),
        block.text,
      );
    }
    expect(set.sourceOf(0).single.text, '1 to 1');
    expect(set.sourceOf(set.pages.length - 1).single.text, '3 to 4');
  });

  test('a short text is set larger than a long one', () async {
    final short = await compose(card(_words(2)));
    final long = await compose(card(_words(40)));
    expect(
      short.pages.single.slices.single.size,
      greaterThan(long.pages.first.slices.first.size),
    );
  });

  test('the basmalah is never broken over lines', () async {
    // Its glyphs are one drawing, which would come apart in the wrong order.
    final basmalah = ShareBlock(
      id: 'basmalah',
      runs: [ShareRun('x' * 14)],
      role: ShareTextRole.hero,
      plain: 'words',
    );
    for (final ayah in [1, 6, 20]) {
      final set = await compose(
        ShareCardContent(
          name: 'Fixture',
          source: source,
          blocks: [
            basmalah,
            ShareBlock(
              id: 'ayah',
              runs: [ShareRun('x' * ayah)],
              role: ShareTextRole.hero,
              plain: 'words',
              stops: [ayah],
            ),
          ],
        ),
      );
      final slice = set.pages.first.slices.first;
      expect(
        slice.height,
        lessThan(slice.size * basmalah.lineHeight * 1.5),
        reason: '$ayah glyphs under it',
      );
    }
  });

  test('an item of a booklet stays with its source', () async {
    for (var before = 1; before < 40; before += 3) {
      final set = await compose(
        booklet([
          _hero(_words(before), id: '1', item: 1),
          _hero(_words(12), id: '2', item: 2),
          ShareBlock(
            id: '2-source',
            item: 2,
            runs: [ShareRun(_words(20))],
            role: ShareTextRole.source,
          ),
        ]),
      );
      final pages = [
        for (final (index, page) in set.pages.indexed)
          if (page.slices.any((slice) => slice.block.item == 2)) index,
      ];
      expect(pages, hasLength(1), reason: '$before words before it');
    }
  });

  for (final scale in [0.8, 1.0, 1.3, 1.6]) {
    test('every page of a booklet names its sources at $scale', () async {
      ShareBlock source(int item, int words) => ShareBlock(
        id: '$item-source',
        item: item,
        runs: [ShareRun(_words(words))],
        role: ShareTextRole.source,
      );
      for (final words in [30, 90, 200, 420]) {
        final set = await compose(
          booklet([
            _hero(_words(20), id: '1', item: 1),
            source(1, 8),
            _hero(_words(words), id: '2', item: 2),
            source(2, 45),
            // Commentary comes after the source.
            ShareBlock(id: '2-note', item: 2, runs: [ShareRun(_words(300))]),
            _hero(_words(words), id: '3', item: 3),
            source(3, 8),
          ]),
          textScale: scale,
        );
        expectWhole(set);
        for (final page in set.pages) {
          final items = {for (final slice in page.slices) slice.block.item};
          final named = [
            for (final slice in page.slices)
              if (slice.block.role == ShareTextRole.source &&
                  slice.text == slice.block.text)
                slice.block.item,
          ];
          expect(named, items.toList(), reason: '$words words');
        }
      }
    });
  }

  test('the ruling is on every card of a set', () async {
    const ruling = ShareSourceLine(
      'Fixture ruling',
      tone: ShareSourceTone.negative,
    );
    final set = await compose(
      ShareCardContent(
        name: 'Fixture',
        blocks: [_hero(_words(400))],
        source: const [...source, ruling],
      ),
    );
    expect(set.pages.length, greaterThan(2));
    final fill = set.colors.negativeFill.toARGB32();
    for (var index = 0; index < set.pages.length; index++) {
      final (pixels, width) = await _pixels(set, index);
      final box = pixels.where((color) => color == fill).length;
      // At least as wide as the text and as high as a line of it.
      expect(box, greaterThan((width - 100) * 20), reason: 'card $index');
    }
  });

  test('no text ends with a word alone on its line', () async {
    const word = 'تجريبيّ';
    for (var words = 4; words < 34; words++) {
      final set = await compose(card(List.filled(words, word).join(' ')));
      final slice = set.pages.single.slices.single;
      final (pixels, width) = await _pixels(set, 0);
      final line = slice.size * slice.block.lineHeight;
      if (slice.height < line * 1.5) continue;
      final bottom = set.bodyTopOf(0) + slice.bottom;
      final ink = set.colors.ink.toARGB32();
      final columns = [
        for (var x = 40; x < width - 40; x++)
          if ([
            for (var y = bottom - line * 0.9; y < bottom - 2; y++)
              pixels[y.round() * width + x],
          ].contains(ink))
            x,
      ];
      final painter = TextPainter(
        text: TextSpan(
          text: word,
          style: TextStyle(
            fontSize: slice.size,
            fontFamily: slice.block.runs.single.family,
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      expect(
        columns.last - columns.first,
        greaterThan(painter.width * 1.4),
        reason: '$words words',
      );
      painter.dispose();
    }
  });

  test('a card ends between two passages when the next one fits', () async {
    // Short surahs inside one dhikr, with a stop after each ayah.
    final text = List.filled(7, _words(6)).join('\n');
    final block = ShareBlock(
      id: 'text',
      role: ShareTextRole.hero,
      runs: [ShareRun(text)],
      stops: [for (final match in RegExp(r'\. ').allMatches(text)) match.end],
    );
    final set = await compose(
      ShareCardContent(name: 'Fixture', blocks: [block], source: source),
    );
    expectWhole(set);
    expect(set.pages.length, greaterThan(1));
    for (final page in set.pages.skip(1)) {
      final start = page.slices.first.start;
      expect(text[start - 1], '\n', reason: 'a card opens at $start');
    }
  });

  test('a newer layout stops an older one', () {
    expect(
      compose(card(_words(2000)), cancelled: () => true),
      throwsA(isA<ShareCardCancelled>()),
    );
  });

  test('a card is exported in full size', () async {
    final set = await compose(card(_words(3)));
    final codec = await ui.instantiateImageCodec(await set.png(0));
    final image = (await codec.getNextFrame()).image;
    expect((image.width, image.height), (1620, 2025));
  });

  test('copied text holds every text and the source', () {
    final text = const ShareCardContent(
      name: 'Fixture',
      source: [ShareSourceLine('Someone', label: 'Narrator:')],
      blocks: [
        ShareBlock(id: '1', runs: [ShareRun('glyphs')], plain: 'words'),
        ShareBlock(id: '2', runs: [ShareRun('note')], heading: 'Heading'),
      ],
    ).plainText;
    expect(text, 'words\n\nHeading:\nnote\n\nNarrator: Someone');
  });

  group('every text is readable where it lies', () {
    // Omarchy follows the desktop, so a test has no palette of its own for it.
    for (final palette in AppPalette.values.where((p) => p != .omarchy)) {
      for (final look in ShareCardLook.values) {
        test('${palette.name} ${look.name}', () async {
          for (final dark in [false, true]) {
            final colors = _colors(look, palette: palette, dark: dark);
            for (final color in [
              colors.groundInk,
              colors.groundMuted,
              colors.groundAccent,
              colors.positive,
            ]) {
              expect(
                contrastBetween(color, colors.ground),
                greaterThanOrEqualTo(4.5),
              );
            }
            for (final tone in ShareSourceTone.values) {
              final (:fill, :ink) = colors.ruling(tone);
              expect(contrastBetween(ink, fill), greaterThanOrEqualTo(4.5));
            }
            // Full cards, whose last line lies closest to the horizon.
            for (final content in [
              card(_words(700)),
              booklet([_hero(_words(700), item: 1)]),
            ]) {
              final set = await compose(content, colors: colors);
              for (final index in [1, set.pages.length - 2]) {
                final behind = await _behindText(set, index);
                for (final color in [colors.ink, colors.muted, colors.accent]) {
                  final least = behind
                      .map((back) => contrastBetween(color, back))
                      .reduce(math.min);
                  expect(least, greaterThanOrEqualTo(4.5));
                }
              }
            }
          }
        });
      }
    }
  });
}

/// The colours of the sky beside the lines of the card at [index], in the
/// margins that no text reaches.
Future<Set<Color>> _behindText(ShareCardSet set, int index) async {
  final (pixels, width) = await _pixels(set, index);
  final top = set.bodyTopOf(index).round();
  final bottom = (set.bodyTopOf(index) + set.pages[index].slices.last.bottom)
      .round();
  return {
    for (var y = top; y <= bottom; y += 6)
      for (final x in [4, 14, 26, width - 26, width - 14, width - 4])
        Color(pixels[y * width + x]),
  };
}

/// The colour of every point of the card at [index], and the card's width.
Future<(Uint32List, int)> _pixels(ShareCardSet set, int index) async {
  final recorder = ui.PictureRecorder();
  set.paint(Canvas(recorder), index);
  final width = ShareCardSet.size.width.round();
  final image = await recorder.endRecording().toImage(
    width,
    ShareCardSet.size.height.round(),
  );
  final bytes = (await image.toByteData())!;
  image.dispose();
  return (
    Uint32List.fromList([
      for (var at = 0; at < bytes.lengthInBytes; at += 4)
        // The bytes are red, green, blue, alpha.
        0xFF000000 | bytes.getUint32(at) >>> 8,
    ]),
    width,
  );
}
