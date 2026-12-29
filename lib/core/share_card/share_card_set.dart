import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:forui/forui.dart' show FLucideIcons;
import 'package:intl/intl.dart' show Bidi;
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/core/share_card/share_card_look.dart';
import 'package:tawaq/core/share_card/tawaq_mark.dart';
import 'package:tawaq/core/utils/share_card_export.dart';
import 'package:tawaq/core/widgets/sky/sky_brush.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/sky_tone.dart';

/// Part of a [ShareBlock] on one card.
class ShareSlice {
  const new _({
    required this.block,
    required this.start,
    required this.end,
    required this.y,
    required this.height,
    required this.size,
    required this.align,
    required this.heading,
    required this.headingHeight,
    required this.opensItem,
    required this.gap,
    required this.closes,
    this.width = ShareCardSet._bodyWidth,
    this.isRepeat = false,
  });

  /// The text this is part of.
  final ShareBlock block;

  /// First character.
  final int start;

  /// After the last character.
  final int end;

  /// Top, from the top of the body.
  final double y;

  /// Height of the text alone.
  final double height;

  /// Font size.
  final double size;

  /// How the lines are set.
  final TextAlign align;

  /// Label above the text.
  final String heading;

  /// Height of the number and the label above the text.
  final double headingHeight;

  /// Whether the number of the booklet item stands above it.
  final bool opensItem;

  /// Space above everything else.
  final double gap;

  /// Whether the repetition count stands under it.
  final bool closes;

  /// Longest line it may have. A centred text is set narrower than the card
  /// when that leaves no word alone on its last line.
  final double width;

  /// Whether this is a source said again, on a page that has only a part of its
  /// item.
  final bool isRepeat;

  /// The words on this card.
  String get text => block.text.substring(start, end);

  ShareSlice _with({double? y, double? width}) => ShareSlice._(
    block: block,
    start: start,
    end: end,
    y: y ?? this.y,
    height: height,
    size: size,
    align: align,
    heading: heading,
    headingHeight: headingHeight,
    opensItem: opensItem,
    gap: gap,
    closes: closes,
    width: width ?? this.width,
    isRepeat: isRepeat,
  );

  /// Bottom, with the repetition count.
  double get bottom =>
      y + gap + headingHeight + height + (closes ? _countHeight : 0);
}

/// The texts on one card. A cover has none.
class SharePage {
  const new _(this.slices, {this.isCover = false, this.of});

  /// Texts from top to bottom.
  final List<ShareSlice> slices;

  /// Whether this is the cover of a booklet.
  final bool isCover;

  /// What this card says, when it holds only some parts of the content.
  final ShareCardContent? of;

  /// Whether the card holds all of its parts, so it can be read alone.
  bool get _isWhole =>
      of != null &&
      slices.length == of!.blocks.length &&
      slices.every(
        (slice) => slice.start == 0 && slice.end == slice.block.text.length,
      );
}

/// Thrown by [ShareCardSet.compose] when its result is no longer wanted.
class ShareCardCancelled implements Exception {
  /// Creates the exception.
  const new();
}

const _countHeight = 62.0;
const _itemHeight = 36.0;

/// One share card, a share set or a booklet, laid out and ready to draw.
///
/// The preview, the PNG files and the PDF all draw this same plan. Every card
/// has one shape: the text above a horizon, and under it, on the land, where
/// the text is from.
class ShareCardSet {
  const new _({
    required this.content,
    required this.colors,
    required this.l10n,
    required this.pages,
    required _Frame frame,
  }) : _frame = frame;

  /// Size of a card. Four by five fills a phone screen without being cropped
  /// in a chat.
  static const size = Size(540, 675);

  /// Pixels per unit in the exported files: 1620 by 2025.
  static const scale = 3.0;

  static const _margin = 40.0;
  static const _bodyWidth = 460.0;

  /// What the cards say.
  final ShareCardContent content;

  /// Colours of the cards.
  final ShareCardColors colors;

  /// Language of the labels and the numbers.
  final AppLocalizations l10n;

  /// The cards, in order.
  final List<SharePage> pages;

  final _Frame _frame;

  /// Lays [content] out.
  ///
  /// A short text is set large on one card. A long one becomes a set, split
  /// where a sentence or an ayah ends. Nothing is ever cut off.
  static Future<ShareCardSet> compose({
    required ShareCardContent content,
    required ShareCardColors colors,
    required AppLocalizations l10n,
    double textScale = 1,
    bool Function()? cancelled,
  }) async {
    final layout = _Layout(
      content: content,
      l10n: l10n,
      textScale: textScale.clamp(0.8, 1.6),
      cancelled: cancelled,
    );
    final frame = layout.frame;
    final pages = await layout.pages();
    return ShareCardSet._(
      content: content,
      colors: colors,
      l10n: l10n,
      frame: frame,
      pages: List.unmodifiable([
        if (content.isBooklet && pages.isNotEmpty)
          const SharePage._([], isCover: true),
        ...pages,
      ]),
    );
  }

  /// The same cards in other colours.
  ShareCardSet recoloured(ShareCardColors colors) => ShareCardSet._(
    content: content,
    colors: colors,
    l10n: l10n,
    pages: pages,
    frame: _frame,
  );

  bool get _rtl => Bidi.isRtlLanguage(l10n.localeName);

  TextDirection get _direction => _rtl ? TextDirection.rtl : TextDirection.ltr;

  /// Where the texts on the page at [index] are from.
  List<ShareSourceLine> sourceOf(int index) =>
      (pages[index].of ?? content).source;

  /// The top of the texts on the page at [index].
  double bodyTopOf(int index) {
    final page = pages[index];
    if (page.slices.isEmpty) return _frame.bodyTop;
    final spare = math.max(0.0, _frame.capacity - page.slices.last.bottom);
    // A single card is a poster. Pages that go on read from the top, unless
    // there is little on them.
    if (!content.isBooklet &&
        pages.length > 1 &&
        !page._isWhole &&
        spare < _frame.capacity * 0.4) {
      return _frame.bodyTop;
    }
    return _frame.bodyTop + spare * (content.isBooklet ? 0.42 : 0.46);
  }

  /// Draws the card at [index].
  void paint(Canvas canvas, int index) {
    canvas
      ..save()
      // A soft edge would let the sky shine through the land at the border.
      ..clipRect(Offset.zero & size, doAntiAlias: false);
    if (pages[index].isCover) {
      _paintCover(canvas);
    } else {
      _paintLand(canvas, index);
      _paintHeader(canvas);
      _paintBody(canvas, index);
      _paintFoot(canvas, index);
    }
    canvas.restore();
  }

  SkyBrush get _land => SkyBrush(
    tone: colors.land,
    colors: colors.surfaces,
    textDirection: _direction,
  );

  void _paintLand(Canvas canvas, int index) {
    final horizon = _frame.horizon;
    final sky = SkyBrush(
      tone: SkyTone(
        top: colors.tone.top,
        middle: colors.floor,
        horizon: colors.tone.horizon,
        glow: colors.tone.glow,
        stars: colors.tone.stars,
      ),
      colors: colors.surfaces,
      textDirection: _direction,
    );
    final last = pages.length - 1;
    final first = content.isBooklet ? 1 : 0;
    // The light travels along the horizon from the first card to the last.
    final along = last == first
        ? 0.81
        : 0.14 + 0.72 * (index - first) / (last - first);
    // The sky stays dark down to the lowest line of the set. Only below it does
    // the light of the horizon begin.
    var low = 0.0;
    for (final (i, page) in pages.indexed) {
      if (page.slices.isEmpty) continue;
      low = math.max(low, bodyTopOf(i) + page.slices.last.bottom);
    }
    final light = Offset(
      content.isBooklet
          ? size.width * (_rtl ? 1 - along : along)
          : _besideMosque(size.width * (_rtl ? 1 - along : along)),
      // Under a full card it sets behind the hills, to stay clear of the text.
      horizon - (content.isBooklet ? 3 : 7 - (low - horizon + 70).clamp(0, 15)),
    );
    sky
      ..backdrop(
        canvas,
        size,
        horizon: horizon,
        calm: math.max(content.isBooklet ? 0.86 : 0.7, low / horizon),
      )
      ..glow(
        canvas,
        light,
        (2 * (horizon - low)).clamp(80, content.isBooklet ? 130 : 230),
        strength: colors.isSky ? 0.9 : 0.6,
      );
    final title = _frame.title(colors.accent);
    final top = bodyTopOf(index);
    sky.stars(
      canvas,
      size,
      horizon: horizon,
      clear: [
        if (title != null)
          Rect.fromCenter(
            center: Offset(size.width / 2, _frame.titleTop + title.height / 2),
            width: title.width + 28,
            height: title.height,
          ),
        if (pages[index].slices.isNotEmpty)
          Rect.fromLTRB(
            _margin - 14,
            top - 14,
            size.width - _margin + 14,
            top + pages[index].slices.last.bottom + 14,
          ),
      ],
    );
    title?.dispose();
    _paintLight(canvas, sky, light, content.isBooklet ? 1 : 1.75);
    _land.dunes(
      canvas,
      Size(size.width, horizon + _frame.dunes),
      horizon: horizon,
      ground: colors.ground,
      mosque: !content.isBooklet,
    );
    canvas.drawRect(
      Rect.fromLTRB(
        -4,
        horizon + _frame.dunes - 1.5,
        size.width + 4,
        size.height + 4,
      ),
      Paint()..color = colors.ground,
    );
  }

  /// [x], moved off the minarets when the light would stand behind them.
  double _besideMosque(double x) {
    const room = 66.0;
    final mosque = size.width * SkyBrush.mosqueAt(_direction);
    if ((x - mosque).abs() >= room) return x;
    return x < mosque ? mosque - room : mosque + room;
  }

  void _paintLight(Canvas canvas, SkyBrush sky, Offset at, double scale) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(scale);
    if (colors.look == ShareCardLook.night) {
      canvas.translate(0, -8);
      sky.moon(canvas, Offset.zero, disc: false);
    } else if (colors.isSky) {
      sky.sun(canvas, Offset.zero);
    } else {
      canvas.drawCircle(
        Offset.zero,
        10,
        Paint()..color = Color.lerp(colors.tone.glow, colors.accent, 0.18)!,
      );
    }
    canvas.restore();
  }

  void _paintHeader(Canvas canvas) {
    final title = _frame.title(colors.accent);
    if (title == null) return;
    title
      ..paint(canvas, Offset((size.width - title.width) / 2, _frame.titleTop))
      ..dispose();
  }

  void _paintBody(Canvas canvas, int index) {
    final top = bodyTopOf(index);
    for (final slice in pages[index].slices) {
      var y = top + slice.y + slice.gap;
      if (slice.opensItem) {
        _paintItemNumber(canvas, slice.block, y);
        if (slice.y > 0) {
          final line = y - slice.gap * 0.42;
          canvas.drawLine(
            Offset(size.width / 2 - 32, line),
            Offset(size.width / 2 + 32, line),
            Paint()
              ..color = colors.accent.withValues(alpha: 0.45)
              ..strokeWidth = 0.8,
          );
        }
        y += _itemHeight;
      }
      if (slice.heading.isNotEmpty) {
        _draw(
          canvas,
          _Layout.heading(
            slice.heading,
            // On the side its text begins at.
            slice.block.direction,
            colors.accent,
            align: slice.align == TextAlign.center
                ? TextAlign.center
                : TextAlign.start,
          ),
          Offset(_margin, y),
          _bodyWidth,
        );
      }
      y = top + slice.y + slice.gap + slice.headingHeight;
      final color = switch (slice.block.role) {
        ShareTextRole.hero => colors.ink,
        ShareTextRole.title => colors.accent,
        ShareTextRole.prose || ShareTextRole.source => colors.muted,
      };
      _draw(
        canvas,
        _Layout.text(
          slice.block,
          slice.start,
          slice.end,
          slice.size,
          slice.align,
          color,
        ),
        Offset((size.width - slice.width) / 2, y),
        slice.width,
      );
      if (slice.closes) {
        _paintCount(canvas, slice.block.count, y + slice.height + 16);
      }
    }
  }

  void _draw(Canvas canvas, TextPainter painter, Offset at, double width) =>
      painter
        ..layout(minWidth: width, maxWidth: width)
        ..paint(canvas, at)
        ..dispose();

  TextPainter _label(
    String text,
    double size,
    Color color, {
    FontWeight weight = FontWeight.w500,
    TextAlign align = TextAlign.center,
  }) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: FontFamily.iBMPlexSansArabic,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: 1.35,
      ),
    ),
    textDirection: _direction,
    textAlign: align,
  );

  void _paintItemNumber(Canvas canvas, ShareBlock block, double y) {
    const radius = 12.5;
    final rtl = block.direction == TextDirection.rtl;
    final x = rtl ? size.width - _margin - radius : _margin + radius;
    final center = Offset(x, y + radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = colors.accent.withValues(alpha: 0.13),
    );
    final number = _label(
      localizedDigits(l10n, '${block.item}'),
      13,
      colors.accent,
      weight: FontWeight.w700,
    )..layout();
    number
      ..paint(canvas, center - Offset(number.width / 2, number.height / 2))
      ..dispose();
    if (block.count <= 1) return;
    final count = _label(
      localizedDigits(l10n, '×${block.count}'),
      15,
      colors.accent,
      weight: FontWeight.w600,
    )..layout();
    final edge = radius + 10;
    count
      ..paint(
        canvas,
        Offset(
          rtl ? x - edge - count.width : x + edge,
          center.dy - count.height / 2,
        ),
      )
      ..dispose();
  }

  /// The count in a double ring, like the marker of an ayah.
  void _paintCount(Canvas canvas, int count, double y) {
    const radius = 22.0;
    final center = Offset(size.width / 2, y + radius);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..color = colors.accent
      ..strokeWidth = 1.2;
    canvas
      ..drawCircle(center, radius, line)
      ..drawCircle(center, radius - 3.4, line..strokeWidth = 0.6);
    final text = _label(
      localizedDigits(l10n, '×$count'),
      count > 99 ? 13 : 16,
      colors.accent,
      weight: FontWeight.w600,
    )..layout();
    text
      ..paint(canvas, center - Offset(text.width / 2, text.height / 2))
      ..dispose();
  }

  void _paintFoot(Canvas canvas, int index) {
    final number = index + (content.isBooklet ? 0 : 1);
    final total = pages.length - (content.isBooklet ? 1 : 0);
    _paintSignature(
      canvas,
      total > 1 ? l10n.sharePosition(number, total) : null,
    );
    if (content.isBooklet) {
      final title =
          _label(content.name, 15, colors.groundMuted, align: TextAlign.start)
            ..maxLines = 1
            ..layout(maxWidth: _Foot.width);
      title
        ..paint(
          canvas,
          Offset(
            _rtl ? size.width - _margin - title.width : _margin,
            _Foot.markY - title.height / 2,
          ),
        )
        ..dispose();
      return;
    }
    _frame.foot(pages[index].of ?? content).paint(canvas, colors);
  }

  /// The app's mark, always in the same corner, with the number of the card
  /// above it.
  void _paintSignature(Canvas canvas, String? position) {
    final place = position == null
        ? null
        : (_label(position, 14, colors.groundMuted)..layout());
    final edge = _rtl ? _margin : size.width - _margin;
    var center = 0.0;
    var above = 0.0;
    if (content.appName) {
      center = TawaqMark.sign(
        canvas,
        Offset(edge, _Foot.markY),
        name: l10n.appName,
        color: colors.groundAccent,
        direction: _direction,
      ).center.dx;
      above = 24;
    } else if (place != null) {
      center = edge + place.width / 2 * (_rtl ? 1 : -1);
    }
    place
      ?..paint(
        canvas,
        Offset(
          center - place.width / 2,
          _Foot.markY - above - place.height / 2,
        ),
      )
      ..dispose();
  }

  void _paintCover(Canvas canvas) {
    const horizon = 520.0;
    const dunes = 90.0;
    final sky = SkyBrush(
      tone: colors.tone,
      colors: colors.surfaces,
      textDirection: _direction,
    );
    final light = Offset(size.width * (_rtl ? 0.7 : 0.3), horizon - 26);
    sky
      ..backdrop(canvas, size, horizon: horizon, calm: 0.62)
      ..glow(canvas, light, 330)
      ..stars(
        canvas,
        size,
        horizon: horizon,
        clear: [const Rect.fromLTRB(_margin, 80, 540 - _margin, 390)],
      );
    _paintLight(canvas, sky, light, 3);
    _land.dunes(
      canvas,
      Size(size.width, horizon + dunes),
      horizon: horizon,
      ground: colors.ground,
    );
    canvas.drawRect(
      Rect.fromLTRB(-4, horizon + dunes - 1.5, size.width + 4, size.height + 4),
      Paint()..color = colors.ground,
    );
    final cover = content.cover!;
    var titleSize = 62.0;
    TextPainter title() => TextPainter(
      text: TextSpan(
        text: cover.title,
        style: TextStyle(
          fontFamily: FontFamily.uthmanTN,
          fontFamilyFallback: const [FontFamily.iBMPlexSansArabic],
          fontWeight: FontWeight.w700,
          fontSize: titleSize,
          height: 1.5,
          color: colors.ink,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: Bidi.detectRtlDirectionality(cover.title)
          ? TextDirection.rtl
          : TextDirection.ltr,
    )..layout(maxWidth: _bodyWidth);
    var painter = title();
    while (painter.height > 260 && titleSize > 24) {
      painter.dispose();
      titleSize -= 4;
      painter = title();
    }
    painter.layout(maxWidth: _evenWidth(painter));
    final top = 215 - painter.height / 2;
    painter.paint(canvas, Offset((size.width - painter.width) / 2, top));
    final bottom = top + painter.height;
    painter.dispose();
    if (cover.subtitle case final subtitle?) {
      _draw(
        canvas,
        _label(subtitle, 17, colors.muted),
        Offset(_margin, bottom + 12),
        _bodyWidth,
      );
    }
    _paintSignature(canvas, null);
  }

  /// The pixels of the card at [index].
  Future<ui.Image> image(int index) async {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder)..scale(scale), index);
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(
        (size.width * scale).round(),
        (size.height * scale).round(),
      );
    } finally {
      picture.dispose();
    }
  }

  /// Encodes the card at [index].
  Future<Uint8List> png(int index) async => pngOf(await image(index));
}

/// Where the parts of a card stand. The same on every card of a set.
class _Frame {
  new({
    required this.content,
    required this.l10n,
    required this.titleTop,
    required this.titleSize,
    required this.bodyTop,
    required this.horizon,
    required this.dunes,
  });

  final ShareCardContent content;
  final AppLocalizations l10n;
  final double titleTop;
  final double titleSize;
  final double bodyTop;
  final double horizon;
  final double dunes;

  /// Ends above the moon, which stands highest of the lights. The light over a
  /// booklet page is a small one.
  double get capacity => horizon - (content.isBooklet ? 38 : 54) - bodyTop;

  TextPainter? title(Color color) => _title(content, titleSize, color);

  _Foot foot(ShareCardContent of) => _Foot(of, l10n);

  static TextPainter? _title(
    ShareCardContent content,
    double size,
    Color color,
  ) {
    final run = content.title;
    if (run == null || content.isBooklet) return null;
    final title = TextPainter(
      text: TextSpan(
        text: run.text,
        style: TextStyle(
          fontFamily: run.family ?? FontFamily.uthmanTN,
          package: run.package,
          fontFamilyFallback: const [FontFamily.iBMPlexSansArabic],
          fontWeight: run.package == null ? FontWeight.w700 : null,
          fontSize: size * run.scale,
          height: content.titleHeight,
          color: color,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: Bidi.detectRtlDirectionality(run.text)
          ? TextDirection.rtl
          : TextDirection.ltr,
    )..layout(maxWidth: ShareCardSet._bodyWidth);
    return title..layout(maxWidth: _evenWidth(title));
  }
}

/// The narrowest that [painter], laid out at full width, can be in as many
/// lines, but not less than [least].
double _evenWidth(TextPainter painter, [double? least]) {
  const whole = ShareCardSet._bodyWidth;
  final height = painter.height;
  var low = least ?? math.min(painter.minIntrinsicWidth.ceilToDouble(), whole);
  var high = whole;
  while (high - low > 2) {
    final middle = (low + high) / 2;
    painter.layout(maxWidth: middle);
    if (painter.height > height + 0.5) {
      low = middle;
    } else {
      high = middle;
    }
  }
  return high;
}

/// The source, on the land of a card: the ruling in a box of its own, then the
/// other lines. The corner across from them belongs to the app's mark.
class _Foot {
  const new(this.content, this.l10n);

  final ShareCardContent content;
  final AppLocalizations l10n;

  /// Middle of the app's mark and of the last line of the source.
  static const markY = 675 - TawaqMark.signatureFoot;

  /// Room for the lines beside the mark.
  static const width = ShareCardSet._bodyWidth - 96;

  static const _gap = 12.0;
  static const _none = Color(0xFF000000);

  bool get _rtl => Bidi.isRtlLanguage(l10n.localeName);

  TextDirection get _direction => _rtl ? TextDirection.rtl : TextDirection.ltr;

  static bool _isRuling(ShareSourceLine line) => switch (line.tone) {
    .positive || .negative || .unmarked => true,
    .strong || .plain => false,
  };

  List<_RulingBox> _rulings() => [
    for (final line in content.source.where(_isRuling))
      _RulingBox(line, _direction),
  ];

  /// Height of the land it needs.
  double get height {
    final rulings = _rulings();
    final lines = _lines(null);
    var height = 0.0;
    for (final ruling in rulings) {
      height += ruling.height + _gap;
      ruling.dispose();
    }
    height += lines.height;
    final last = lines.computeLineMetrics().lastOrNull?.height ?? 0;
    lines.dispose();
    final below = ShareCardSet.size.height - markY;
    return math.max(80, 16 + height - last / 2 + below);
  }

  void paint(Canvas canvas, ShareCardColors colors) {
    final lines = _lines(colors);
    final last = lines.computeLineMetrics().lastOrNull?.height ?? 0;
    var y = markY + last / 2 - lines.height;
    lines
      ..paint(
        canvas,
        Offset(
          _rtl
              ? ShareCardSet.size.width - ShareCardSet._margin - lines.width
              : ShareCardSet._margin,
          y,
        ),
      )
      ..dispose();
    for (final ruling in _rulings().reversed) {
      y -= _gap + ruling.height;
      ruling
        ..paint(canvas, y, colors)
        ..dispose();
    }
  }

  /// Everything but the rulings. Two short details share a line.
  TextPainter _lines(ShareCardColors? colors) {
    final lines = [...content.source.where((line) => !_isRuling(line))];
    final words = lines.fold(0, (sum, line) => sum + line.text.length);
    // A very long reference is set a little smaller.
    final scale = words > 230 ? 0.86 : 1.0;
    TextStyle style(double size, FontWeight weight, Color? color) => TextStyle(
      fontFamily: FontFamily.iBMPlexSansArabic,
      fontSize: size * scale,
      fontWeight: weight,
      height: 1.5,
      color: color ?? _none,
    );
    TextPainter painter(Iterable<InlineSpan> spans) => TextPainter(
      text: TextSpan(children: [...spans]),
      textDirection: _direction,
    )..layout(maxWidth: width);
    List<TextSpan> spans(ShareSourceLine line) => [
      if (line.label case final label?)
        TextSpan(
          text: '$label ',
          style: style(16, FontWeight.w400, colors?.groundMuted),
        ),
      TextSpan(
        // Isolated, so an Arabic name stays in order in an English line.
        text: '\u2068${_Layout.tied(line.text)}\u2069',
        style: line.tone == ShareSourceTone.strong
            ? style(19, FontWeight.w600, colors?.groundInk)
            : style(16, FontWeight.w500, colors?.groundInk),
      ),
    ];
    final result = <TextSpan>[];
    var row = <TextSpan>[];
    ShareSourceLine? before;
    for (final line in lines) {
      final joined = [
        ...row,
        TextSpan(
          text: '  •  ',
          style: style(16, FontWeight.w400, colors?.groundMuted),
        ),
        ...spans(line),
      ];
      if (before?.label != null && line.label != null) {
        final tried = painter(joined);
        final fits = tried.computeLineMetrics().length == 1;
        tried.dispose();
        if (fits) {
          row = joined;
          before = line;
          continue;
        }
      }
      if (before != null) result.addAll([...row, const TextSpan(text: '\n')]);
      row = spans(line);
      before = line;
    }
    return painter([...result, ...row]);
  }
}

/// A ruling in the words of its source, as large as it can be and never on a
/// line with anything else: someone who sees the card small in a chat must not
/// miss that a hadith is weak.
class _RulingBox {
  new(this.line, this.direction) {
    for (final (size, most) in const [(27.0, 1), (22.0, 2), (18.5, 3)]) {
      _layout(size);
      if (_text.computeLineMetrics().length <= most) return;
    }
    _layout(16);
  }

  final ShareSourceLine line;
  final TextDirection direction;

  TextPainter? _laid;
  TextPainter get _text => _laid!;
  late double _size;

  static const _side = 16.0;
  static const _top = 7.0;

  bool get _hasIcon => line.tone != ShareSourceTone.unmarked;
  double get _iconSize => _size * 0.92;
  double get _indent => _hasIcon ? _iconSize + _size * 0.42 : 0;
  double get height => _text.height + _top * 2;

  void _layout(double size, [Color color = _Foot._none]) {
    _size = size;
    _laid?.dispose();
    _laid = TextPainter(
      text: TextSpan(
        text: _Layout.tied(line.text),
        style: TextStyle(
          fontFamily: FontFamily.iBMPlexSansArabic,
          fontSize: size,
          fontWeight: FontWeight.w700,
          height: 1.45,
          color: color,
        ),
      ),
      textDirection: Bidi.detectRtlDirectionality(line.text)
          ? TextDirection.rtl
          : TextDirection.ltr,
    )..layout(maxWidth: ShareCardSet._bodyWidth - _side * 2 - _indent);
  }

  void paint(Canvas canvas, double y, ShareCardColors colors) {
    final (:fill, :ink) = colors.ruling(line.tone);
    _layout(_size, ink);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(ShareCardSet._margin, y, ShareCardSet._bodyWidth, height),
        const Radius.circular(12),
      ),
      Paint()..color = fill,
    );
    final rtl = direction == TextDirection.rtl;
    double at(double start, double width) => rtl
        ? ShareCardSet.size.width - ShareCardSet._margin - _side - start - width
        : ShareCardSet._margin + _side + start;
    _text.paint(canvas, Offset(at(_indent, _text.width), y + _top));
    if (!_hasIcon) return;
    final data = line.tone == ShareSourceTone.positive
        ? FLucideIcons.circleCheck
        : FLucideIcons.triangleAlert;
    final icon = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(data.codePoint),
        style: TextStyle(
          fontFamily: data.fontFamily,
          package: data.fontPackage,
          fontSize: _iconSize,
          height: 1,
          color: ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final first = _text.computeLineMetrics().first.height;
    icon
      ..paint(
        canvas,
        Offset(at(0, icon.width), y + _top + (first - icon.height) / 2),
      )
      ..dispose();
  }

  void dispose() => _text.dispose();
}

class _Layout {
  new({
    required this.content,
    required this.l10n,
    required this.textScale,
    required this.cancelled,
  });

  final ShareCardContent content;
  final AppLocalizations l10n;
  final double textScale;
  final bool Function()? cancelled;

  /// Smallest size of the shared text on a card, and its usual size in a set.
  static const _smallest = 23.0;
  static const _inSet = 26.0;

  /// For a text that would fill more than eight cards.
  static const _dense = 22.0;

  /// For one part, such as an ayah with its meaning, that would be split
  /// otherwise.
  static const _whole = 20.0;
  static const _largest = 60.0;
  static const _inBooklet = 23.0;

  /// Longest stretch measured at once. More than any card can hold.
  static int _window(double size) =>
      (2600 * math.pow(_smallest / math.max(_smallest, size), 2)).round();

  /// About as many letters as a line of commentary has.
  static const _line = 60;

  static final _sentence = RegExp(r'[.؛؟!:»]\s|،\s|\n');

  late final _Frame frame = _frame();

  /// Heights that were measured before, by text and size.
  final _heights = <(ShareBlock, double), double>{};

  /// How many lines the foot of a card with several parts may have: the source
  /// of one part, and of two more that name something else.
  late final int _footLines = content.parts == 1
      ? 0
      : content.part!(0, 0).source.length + 2;

  void _check() {
    if (cancelled?.call() ?? false) throw const ShareCardCancelled();
  }

  _Frame _frame() {
    if (content.isBooklet) {
      return _Frame(
        content: content,
        l10n: l10n,
        titleTop: 0,
        titleSize: 0,
        bodyTop: 32,
        horizon: 575,
        dunes: 24,
      );
    }
    const top = 34.0;
    var titleSize = 40.0;
    double heightAt(double size) {
      final painter = _Frame._title(content, size, const Color(0xFF000000));
      final height = painter?.height ?? 0;
      painter?.dispose();
      return height;
    }

    while (heightAt(titleSize) > titleSize * 1.9 && titleSize > 26) {
      titleSize -= 2;
    }
    final titleHeight = heightAt(titleSize);
    var ground = 0.0;
    for (final of in [
      if (content.parts == 1 || content.source.length <= _footLines)
        content
      else
        ShareCardContent(
          name: content.name,
          blocks: const [],
          source: content.source.sublist(0, _footLines),
        ),
      // The last cards of a set can have the longest numbers.
      if (content.parts > 1)
        content.part!(content.parts - 2, content.parts - 1),
    ]) {
      ground = math.max(ground, _Foot(of, l10n).height);
    }
    const dunes = 46.0;
    return _Frame(
      content: content,
      l10n: l10n,
      titleTop: top,
      titleSize: titleSize,
      bodyTop: titleHeight == 0 ? 42 : top + titleHeight + 20,
      horizon: ShareCardSet.size.height - ground - dunes,
      dunes: dunes,
    );
  }

  Future<List<SharePage>> pages() async => [
    for (final page in await _pages()) _balanced(page),
  ];

  /// [page] with its centred texts in lines of about one length, so that no
  /// word is left alone at the end.
  SharePage _balanced(SharePage page) => SharePage._([
    for (final slice in page.slices)
      slice.align == TextAlign.center
          ? slice._with(width: _evenWidthOf(slice))
          : slice,
  ], of: page.of);

  double _evenWidthOf(ShareSlice slice) {
    const whole = ShareCardSet._bodyWidth;
    final painter = text(
      slice.block,
      slice.start,
      slice.end,
      slice.size,
      slice.align,
      const Color(0xFF000000),
    )..layout(maxWidth: whole);
    // The mushaf's glyphs have no spaces, so to the engine a line is one word.
    final even = _evenWidth(
      painter,
      slice.block.plain == null ? null : whole / 4,
    );
    painter.dispose();
    // The marker of an ayah never opens a line.
    for (var width = even; width < whole; width += 8) {
      if (!_hasLooseMarker(slice._with(width: width))) return width;
    }
    return whole;
  }

  Future<List<SharePage>> _pages() async {
    if (content.blocks.isEmpty) return const [];
    if (content.isBooklet) {
      final pages = await _flow(_inBooklet * textScale, frame.capacity);
      return [for (final page in pages) _filled(page)];
    }
    // The largest size that still fits one card.
    var low = _smallest;
    var high = _largest;
    List<SharePage>? single;
    while (low <= high) {
      _check();
      final size = ((low + high) / 2).floorToDouble();
      final slices = _onOneCard(size);
      if (slices == null) {
        high = size - 1;
      } else {
        single = [SharePage._(slices)];
        low = size + 1;
      }
    }
    if (single != null) {
      // The marker of an ayah never opens a line.
      final largest = low - 1;
      for (var size = largest; size >= largest * 0.8; size--) {
        final slices = _onOneCard(size);
        if (slices != null && !slices.any(_hasLooseMarker)) {
          return [SharePage._(slices)];
        }
      }
      return single;
    }

    if (content.parts > 1) return _inParts();

    var size = _inSet * textScale;
    var result = await _flow(size, frame.capacity);
    if (result.length > 6 && textScale == 1) {
      size = _smallest;
      result = await _flow(size, frame.capacity);
      if (result.length > 8) {
        size = _dense;
        result = await _flow(size, frame.capacity);
      }
    }
    // A little smaller, when that saves a card.
    for (var smaller = size - 1; smaller >= _smallest; smaller--) {
      final tried = await _flow(smaller, frame.capacity);
      if (tried.length >= result.length) continue;
      result = tried;
      size = smaller;
    }
    // Fill the cards that are needed anyway.
    if (result.length < 9) {
      for (var larger = size + 1; larger <= size * 1.4; larger++) {
        final tried = await _flow(larger, frame.capacity);
        if (tried.length > result.length) break;
        if (tried.any((page) => page.slices.any(_hasLooseMarker))) continue;
        result = tried;
        size = larger;
      }
    }
    if (_hasStrayLines(result)) {
      (:result, :size) = await _withoutStrayLines(result, size);
    }
    // Spread the text evenly, so the last card is not left with one line.
    var least = frame.capacity * 0.45;
    var most = frame.capacity;
    for (var step = 0; step < 5 && result.length < 9; step++) {
      final middle = (least + most) / 2;
      final tried = await _flow(size, middle);
      if (tried.length > result.length ||
          (_hasStrayLines(tried) && !_hasStrayLines(result))) {
        least = middle;
      } else {
        most = middle;
        result = tried;
      }
    }
    return result;
  }

  /// Whether the shared text leaves its last line or two on a card of
  /// something else.
  bool _hasStrayLines(List<SharePage> pages) => pages.any(
    (page) => page.slices.any(
      (slice) =>
          slice.block.role == ShareTextRole.hero &&
          slice.start > 0 &&
          slice.end == slice.block.text.length &&
          slice.height < slice.size * slice.block.lineHeight * 2.5,
    ),
  );

  /// [result] with its text a little smaller, when that takes the stray lines
  /// back onto the card before.
  Future<({List<SharePage> result, double size})> _withoutStrayLines(
    List<SharePage> result,
    double size, [
    ShareCardContent? of,
  ]) async {
    for (var smaller = size - 1; smaller >= size * 0.8; smaller--) {
      final tried = await _flow(smaller, frame.capacity, of);
      if (!_hasStrayLines(tried)) return (result: tried, size: smaller);
    }
    return (result: result, size: size);
  }

  /// Shares the parts out over cards, each part whole on one of them.
  Future<List<SharePage>> _inParts() async {
    final units = [for (var i = 0; i < content.parts; i++) content.part!(i, i)];
    // The text that runs on from one part to the next, as the ayat do.
    final widths = <double>[];
    for (final (index, unit) in units.indexed) {
      _check();
      if (index % 40 == 39) await Future<void>.delayed(Duration.zero);
      var width = 0.0;
      for (final block in unit.blocks.where((b) => b.stops.isNotEmpty)) {
        final painter = text(
          block,
          0,
          block.text.length,
          _inSet,
          TextAlign.start,
          const Color(0xFF000000),
        )..layout();
        width += painter.maxIntrinsicWidth / _inSet;
        painter.dispose();
      }
      widths.add(width);
    }

    // Whether a part adds a line to the source of the one before it.
    final adds = [
      false,
      for (var i = 1; i < units.length; i++)
        content.part!(i - 1, i).source.length > units[i].source.length,
    ];

    // Only a part that no size makes fit is split.
    final tooLong = <bool>[];
    for (final (index, unit) in units.indexed) {
      _check();
      if (index % 40 == 39) await Future<void>.delayed(Duration.zero);
      tooLong.add(_onOneCard(_whole, unit) == null);
    }

    double room(double size) => frame.capacity * (size > 30 ? 0.88 : 1);

    /// The first part of every card: as few cards as possible, all about as
    /// full. [fill] is how much of a line the words take, on average.
    /// `midway` is how many cards begin in the middle of what one title names.
    ({List<int> starts, int cards, int midway}) plan(double size, double fill) {
      final own = [
        for (final unit in units)
          [
            for (final block in unit.blocks.where((b) => b.stops.isEmpty))
              (
                id: block.id,
                isTitle: block.role == ShareTextRole.title,
                height:
                    _measure(block, _sizeOf(block, size)) +
                    _gapBefore(block, opensItem: false),
              ),
          ],
      ];
      final pitch =
          size *
          units.first.blocks
              .firstWhere((block) => block.stops.isNotEmpty)
              .lineHeight;
      final line = ShareCardSet._bodyWidth * fill / size;
      final count = units.length;
      bool isMidway(int part) =>
          part > 0 &&
          own[part].any(
            (block) =>
                block.isTitle &&
                own[part - 1].any((before) => before.id == block.id),
          );
      final cards = List.filled(count + 1, 0);
      final waste = List.filled(count + 1, 0.0);
      final next = List.filled(count, count);
      for (var first = count - 1; first >= 0; first--) {
        var width = 0.0;
        // Nothing is above the first text of a card.
        final top = units[first].blocks.first;
        var height = top.stops.isEmpty
            ? -_gapBefore(top, opensItem: false)
            : 0.0;
        var best = (cards: 1 << 30, waste: 0.0);
        // A card would rather begin with a title than in the middle of what
        // stands under one.
        final midway = isMidway(first);
        // Parts under one title have it once.
        final titles = <String>{};
        var lines = units[first].source.length;
        for (var last = first; last < count; last++) {
          if (last > first && adds[last] && ++lines > _footLines) break;
          for (final block in own[last]) {
            if (block.isTitle && !titles.add(block.id)) continue;
            height += block.height;
            // The text under a new title begins on a line of its own.
            if (block.isTitle) width = (width / line).ceil() * line;
          }
          width += widths[last];
          final filled = (height + (width / line).ceil() * pitch) / room(size);
          if (filled > 1 && last > first) break;
          final tried = (
            cards: (tooLong[first] ? filled.ceil() : 1) + cards[last + 1],
            waste:
                math.pow(1 - math.min(1, filled), 2) +
                (midway ? 0.3 : 0) +
                waste[last + 1],
          );
          if (tried.cards < best.cards ||
              (tried.cards == best.cards && tried.waste < best.waste)) {
            best = tried;
            next[first] = last + 1;
          }
        }
        cards[first] = best.cards;
        waste[first] = best.waste;
      }
      final starts = [for (var i = 0; i < count; i = next[i]) i];
      return (
        starts: starts,
        cards: cards.first,
        midway: starts.where(isMidway).length,
      );
    }

    /// The cards of [starts], or null when some parts do not fit. [least] is
    /// how small a card with one part may be set to keep it whole.
    Future<List<SharePage>?> laid(
      List<int> starts,
      double size, {
      double? least,
      bool anyway = false,
    }) async {
      final pages = <SharePage>[];
      for (final (index, first) in starts.indexed) {
        _check();
        final last =
            (index + 1 < starts.length ? starts[index + 1] : units.length) - 1;
        final of = first == last ? units[first] : content.part!(first, last);
        List<ShareSlice>? card;
        // A little smaller, when the marker of an ayah would open a line.
        final low = first == last ? least ?? size - 2 : size - 2;
        for (var own = size; own >= low; own--) {
          final tried = _onOneCard(own, of);
          if (tried == null) continue;
          card ??= tried;
          if (tried.any(_hasLooseMarker)) continue;
          card = tried;
          break;
        }
        if (card != null) {
          pages.add(SharePage._(card, of: of));
        } else if (tooLong[first] || anyway) {
          var split = await _flow(size, frame.capacity, of);
          if (_hasStrayLines(split)) {
            split = (await _withoutStrayLines(split, size, of)).result;
          }
          for (final page in split) {
            pages.add(SharePage._(page.slices, of: of));
          }
        } else {
          return null;
        }
        await Future<void>.delayed(Duration.zero);
      }
      return pages;
    }

    var size = _inSet;
    const usual = 0.94;
    var cards = plan(size, usual).cards;
    // With a meaning under each part, small type would save few cards, and the
    // text must stay larger than what explains it.
    if (units.last.blocks.every((b) => b.role != ShareTextRole.prose)) {
      if (cards > 6) cards = plan(size = _smallest, usual).cards;
      // A little smaller, when every card can then begin with a title.
      for (final smaller in const [_inSet, 25.0, 24.0, _smallest]) {
        if (smaller > size || plan(size, usual).midway == 0) continue;
        final tried = plan(smaller, usual);
        if (tried.midway == 0 && tried.cards <= cards) size = smaller;
      }
    }
    final midway = plan(size, usual).midway;
    // Fill the cards that are needed anyway.
    for (var larger = (size * 1.4).floorToDouble(); larger >= size; larger--) {
      final tried = plan(larger, usual);
      if (tried.cards > cards || tried.midway > midway) continue;
      if (await laid(tried.starts, larger) case final pages?) return pages;
    }
    for (final fill in const [usual, 0.88, 0.8]) {
      final tried = await laid(plan(size, fill).starts, size, least: _whole);
      if (tried != null) return tried;
    }
    return (await laid(
      plan(size, 0.7).starts,
      size,
      least: _whole,
      anyway: true,
    ))!;
  }

  /// [page] with its text as large as the page has room for.
  ///
  /// Only when its texts all begin and end there. A text that runs on keeps
  /// one size.
  SharePage _filled(SharePage page) {
    if (page.slices.any(
      (slice) => slice.start > 0 || slice.end < slice.block.text.length,
    )) {
      return page;
    }
    final size = page.slices
        .where((slice) => slice.block.role == ShareTextRole.hero)
        .firstOrNull
        ?.size;
    if (size == null) return page;
    var best = page;
    final usual = _inBooklet * textScale * 1.45;
    // One short dhikr on a page of its own is a poster, too.
    final most = math.max(usual, 46);
    for (var tried = size + 1; tried <= most; tried++) {
      final slices = <ShareSlice>[];
      var y = 0.0;
      for (final old in page.slices) {
        final block = old.block;
        final own = _sizeOf(block, tried);
        final height = _measure(block, own);
        slices.add(
          ShareSlice._(
            block: block,
            start: old.start,
            end: old.end,
            y: y,
            height: height,
            size: own,
            align: _alignOf(block, own, short: false),
            heading: old.heading,
            headingHeight: old.headingHeight,
            opensItem: old.opensItem,
            gap: old.gap,
            closes: false,
            isRepeat: old.isRepeat,
          ),
        );
        y = slices.last.bottom;
      }
      if (y > frame.capacity * (tried > usual ? 0.6 : 1)) break;
      best = SharePage._(slices);
    }
    return best;
  }

  double _sizeOf(ShareBlock block, double hero) => switch (block.role) {
    ShareTextRole.hero => hero,
    ShareTextRole.title => 28,
    // In a booklet it gets smaller together with a text that is set smaller to
    // stay on its page.
    ShareTextRole.prose =>
      content.isBooklet
          ? math.min(18 * textScale, math.max(17, hero * 0.76))
          : 18,
    // A reference is looked up, not read: it grows half as much as the text.
    ShareTextRole.source => math.min(
      15 + 7.5 * math.max(-0.1, textScale - 1),
      content.isBooklet ? math.max(14, hero * 0.72) : 15,
    ),
  };

  double _gapBefore(ShareBlock block, {required bool opensItem}) => opensItem
      ? 40
      : switch (block.role) {
          ShareTextRole.hero => 10,
          ShareTextRole.title => 26,
          ShareTextRole.prose => 18,
          ShareTextRole.source => 12,
        };

  TextAlign _alignOf(ShareBlock block, double size, {required bool short}) =>
      block.centered ?? short
      ? TextAlign.center
      : block.direction == TextDirection.rtl &&
            block.role != ShareTextRole.source &&
            // Few large words on a line would be torn apart.
            size <= 28
      ? TextAlign.justify
      : TextAlign.start;

  String _headingOf(ShareBlock block, {required bool continued}) => [
    if (block.heading.isNotEmpty) block.heading,
    if (continued && (content.isBooklet || block.heading.isNotEmpty))
      l10n.fortressContinued,
  ].join(' · ');

  double _headingHeight(String heading, {required bool opensItem}) {
    var height = opensItem ? _itemHeight : 0.0;
    if (heading.isNotEmpty) {
      final painter = _Layout.heading(
        heading,
        TextDirection.rtl,
        const Color(0xFF000000),
      )..layout(maxWidth: ShareCardSet._bodyWidth);
      height += painter.height + 4;
      painter.dispose();
    }
    return height;
  }

  /// Every block of [of] at [hero] on one card, or null when they do not fit.
  List<ShareSlice>? _onOneCard(double hero, [ShareCardContent? of]) {
    if (content.parts > 1 && (of ?? content).source.length > _footLines) {
      return null;
    }
    final slices = <ShareSlice>[];
    var y = 0.0;
    for (final block in (of ?? content).blocks) {
      final length = block.text.length;
      final size = _sizeOf(block, hero);
      if (length > _window(size)) return null;
      final painter = text(
        block,
        0,
        length,
        size,
        TextAlign.center,
        const Color(0xFF000000),
      )..layout(maxWidth: ShareCardSet._bodyWidth);
      final height = painter.height;
      final lines = painter.computeLineMetrics().length;
      // A very large word is allowed to fill a line, but not to break.
      final broken = _breaksWord(painter, block);
      painter.dispose();
      if (broken) return null;
      final heading = _headingOf(block, continued: false);
      final slice = ShareSlice._(
        block: block,
        start: 0,
        end: length,
        y: y,
        height: height,
        size: size,
        align: _alignOf(block, size, short: lines <= 7),
        heading: heading,
        headingHeight: _headingHeight(heading, opensItem: false),
        opensItem: false,
        gap: slices.isEmpty ? 0 : _gapBefore(block, opensItem: false),
        closes: block.count > 1,
      );
      slices.add(slice);
      y = slice.bottom;
    }
    // Large type needs air around it.
    final room = hero > 30 ? 0.88 : 1.0;
    return y <= frame.capacity * room ? slices : null;
  }

  /// Whether a line begins with the marker that ends an ayah.
  bool _hasLooseMarker(ShareSlice slice) {
    if (slice.block.stops.isEmpty) return false;
    final painter = text(
      slice.block,
      slice.start,
      slice.end,
      slice.size,
      slice.align,
      const Color(0xFF000000),
    )..layout(maxWidth: slice.width);
    var loose = false;
    for (var at = 0; at < slice.end - slice.start;) {
      final line = painter.getLineBoundary(TextPosition(offset: at));
      if (line.end <= at) break;
      at = line.end;
      if (slice.block.stops.contains(slice.start + at + 1)) loose = true;
    }
    painter.dispose();
    return loose;
  }

  bool _breaksWord(TextPainter painter, ShareBlock block) {
    // In the mushaf's fonts every glyph of an ayah is a word. The basmalah has
    // no ayah end: its glyphs are one drawing and stay on one line.
    if (block.plain != null && block.stops.isNotEmpty) return false;
    final text = block.text;
    var offset = 0;
    while (offset < text.length) {
      final line = painter.getLineBoundary(TextPosition(offset: offset));
      if (line.end <= offset) break;
      if (line.end < text.length &&
          !RegExp(r'\s').hasMatch(text[line.end - 1]) &&
          !RegExp(r'\s').hasMatch(text[line.end])) {
        return true;
      }
      offset = line.end;
      if (offset < text.length && text[offset] == '\n') offset++;
    }
    return false;
  }

  Future<List<SharePage>> _flow(
    double hero,
    double capacity, [
    ShareCardContent? of,
    bool sized = false,
  ]) async {
    final pages = <SharePage>[];
    var slices = <ShareSlice>[];
    var y = 0.0;
    var lastItem = -1;
    final seen = <int>{};
    final blocks = (of ?? content).blocks;

    // Every page of a booklet says where each of its texts is from, also when
    // the rest of the item is on another page.
    final sources = <int, ({ShareSlice slice, double room})>{};
    final sourced = <int>{};
    void closeItem() {
      final source = sources[lastItem];
      if (source == null || !sourced.add(lastItem)) return;
      slices.add(source.slice._with(y: y));
      y = slices.last.bottom;
    }

    void turn() {
      closeItem();
      if (slices.isNotEmpty) pages.add(SharePage._(List.unmodifiable(slices)));
      slices = [];
      sourced.clear();
      y = 0;
      lastItem = -1;
    }

    var own = hero;
    for (final (index, block) in blocks.indexed) {
      _check();
      if (block.item != lastItem) closeItem();
      // Keep an item with its virtue and its source while a page can hold it.
      if (!sized && block.item > 0 && !seen.contains(block.item)) {
        double group(double size) {
          var height = 0.0;
          for (final other in blocks.skip(index)) {
            if (other.item != block.item) break;
            final opens = identical(other, block);
            height +=
                _gapBefore(other, opensItem: opens) +
                _headingHeight(
                  _headingOf(other, continued: false),
                  opensItem: opens,
                ) +
                _measure(other, _sizeOf(other, size));
          }
          return height;
        }

        // The first item on a page has no gap above it.
        final page = capacity + _gapBefore(block, opensItem: true);
        own = hero;
        var height = group(own);
        // An item too long for a page is set smaller, so that nobody has to
        // turn the page in the middle of it.
        final least = 18 * math.pow(textScale, 0.3).toDouble();
        if (height > page) {
          final whole = await _largestSize(
            hero - 1,
            least,
            (size) => group(size) <= page,
          );
          // One that is longer still is as large as its pages have room for.
          own = whole ?? await _sizeOver(blocks, block.item, hero, least);
          height = group(own);
          if (whole == null && y > capacity * 0.4) turn();
        }
        if (slices.isNotEmpty && height > capacity - y && height <= page) {
          turn();
        }
      }
      if (content.isBooklet && !seen.contains(block.item)) {
        final source = blocks
            .where((b) => b.item == block.item && b.role == .source)
            .firstOrNull;
        if (source != null) {
          final kept = _repeated(source, capacity, own);
          if (kept != null) sources[block.item] = kept;
        }
      }
      final size = _sizeOf(block, own);
      final length = block.text.length;
      var from = 0;
      while (from < length) {
        _check();
        final opensItem = block.item > 0 && lastItem != block.item;
        final heading = _headingOf(
          block,
          // A part that starts here has its own name, on whatever page the
          // rest of the item is.
          continued:
              from > 0 ||
              (block.heading.isEmpty && opensItem && seen.contains(block.item)),
        );
        final gap = slices.isEmpty
            ? 0.0
            : _gapBefore(block, opensItem: opensItem);
        final headingHeight = _headingHeight(heading, opensItem: opensItem);
        final counted = !content.isBooklet && block.count > 1
            ? _countHeight
            : 0.0;
        final isSource = block.role == ShareTextRole.source;
        final reserved = isSource || sourced.contains(block.item)
            ? 0.0
            : sources[block.item]?.room ?? 0.0;
        final available = capacity - y - gap - headingHeight - reserved;
        final align = _alignOf(block, size, short: false);
        // The source is as large as the room that was kept for it, and whole.
        final source = isSource ? sources[block.item]?.slice : null;
        final cut = source == null
            ? _cut(block, from, size, align, available, counted)
            : source.height <= available + 0.02
            ? (end: length, lines: length, height: source.height)
            : null;
        if (cut == null ||
            // A few lines at the foot of a card read worse than a new card.
            (slices.isNotEmpty && cut.end < length && cut.lines < 3)) {
          if (slices.isEmpty) {
            throw StateError('A line cannot fit on a share card');
          }
          turn();
          continue;
        }
        slices.add(
          ShareSlice._(
            block: block,
            start: from,
            end: cut.end,
            y: y,
            height: cut.height,
            size: source?.size ?? size,
            align: align,
            heading: heading,
            headingHeight: headingHeight,
            opensItem: opensItem,
            gap: gap,
            closes: counted > 0 && cut.end == length,
          ),
        );
        y = slices.last.bottom;
        lastItem = block.item;
        if (isSource) sourced.add(block.item);
        seen.add(block.item);
        from = cut.end;
        if (from < length) {
          turn();
          await Future<void>.delayed(Duration.zero);
        }
      }
    }
    turn();
    await Future<void>.delayed(Duration.zero);
    return pages;
  }

  /// The largest size at which the item numbered [item] still takes only two
  /// pages. When it needs more than that even at [least], it keeps to [most],
  /// or a little less when that saves a page.
  Future<double> _sizeOver(
    List<ShareBlock> blocks,
    int item,
    double most,
    double least,
  ) async {
    final own = ShareCardContent(
      name: content.name,
      blocks: [...blocks.where((block) => block.item == item)],
    );
    Future<int> pagesAt(double size) async =>
        (await _flow(size, frame.capacity, own, true)).length;
    final long = await pagesAt(least) > 2;
    final pages = long ? await pagesAt(most) - 1 : 2;
    return await _largestSize(
          most,
          long ? math.max(least, most * 0.88) : least,
          (size) async => await pagesAt(size) <= pages,
        ) ??
        (long ? most : least);
  }

  /// The largest of [most], one less, and so on down to [least] that [fits].
  /// Null when none does.
  static Future<double?> _largestSize(
    double most,
    double least,
    FutureOr<bool> Function(double size) fits,
  ) async {
    double? best;
    var low = 0;
    var high = (most - least).floor();
    while (low <= high) {
      final middle = (low + high) ~/ 2;
      if (await fits(most - middle)) {
        best = most - middle;
        high = middle - 1;
      } else {
        low = middle + 1;
      }
    }
    return best;
  }

  /// [block] as it is said again on a page, and the room it takes there. A very
  /// long one is set smaller. Null when it would leave too little for the text.
  ({ShareSlice slice, double room})? _repeated(
    ShareBlock block,
    double capacity,
    double hero,
  ) {
    const smallest = 10;
    for (var size = _sizeOf(block, hero); size >= smallest; size--) {
      final height = _measure(block, size);
      final most = size - 1 < smallest ? 0.7 : 0.45;
      if (height > capacity * most) continue;
      final gap = _gapBefore(block, opensItem: false);
      return (
        slice: ShareSlice._(
          block: block,
          start: 0,
          end: block.text.length,
          y: 0,
          height: height,
          size: size,
          align: _alignOf(block, size.toDouble(), short: false),
          heading: '',
          headingHeight: 0,
          opensItem: false,
          gap: gap,
          closes: false,
          isRepeat: true,
        ),
        room: gap + height - 0.01,
      );
    }
    return null;
  }

  double _measure(ShareBlock block, double size) =>
      _heights[(block, size)] ??= _heightOf(block, size);

  double _heightOf(ShareBlock block, double size) {
    final painter = text(
      block,
      0,
      math.min(block.text.length, _window(size)),
      size,
      TextAlign.start,
      const Color(0xFF000000),
    )..layout(maxWidth: ShareCardSet._bodyWidth);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  /// How much of [block] after [from] fits in [available].
  ({int end, int lines, double height})? _cut(
    ShareBlock block,
    int from,
    double size,
    TextAlign align,
    double available,
    double tail,
  ) {
    final whole = block.text;
    final to = math.min(whole.length, from + _window(size));
    TextPainter measured(int end) =>
        text(block, from, end, size, align, const Color(0xFF000000))
          ..layout(maxWidth: ShareCardSet._bodyWidth);

    var painter = measured(to);
    final metrics = painter.computeLineMetrics();
    if (to == whole.length && painter.height + tail <= available) {
      final height = painter.height;
      painter.dispose();
      return (end: to, lines: metrics.length, height: height);
    }
    var lines = 0;
    var height = 0.0;
    for (final line in metrics) {
      if (height + line.height > available) break;
      height += line.height;
      lines++;
    }
    // The end of a text needs its count beside it.
    if (lines == metrics.length) lines--;
    if (lines <= 0) {
      painter.dispose();
      return null;
    }
    var end = from;
    var beforeLast = from;
    for (var i = 0; i < lines; i++) {
      beforeLast = end;
      end =
          from + painter.getLineBoundary(TextPosition(offset: end - from)).end;
      if (end < to && whole[end] == '\n') end++;
    }
    painter.dispose();
    end =
        _passageEnd(block, from, end, size) ??
        _betterEnd(block, from, beforeLast, end);
    // No card begins with only the last line of a commentary, or its reference.
    if (block.role == ShareTextRole.prose && whole.length - end < _line) {
      final least = from + (end - from) * 0.55;
      final sentence = _sentence
          .allMatches(whole.substring(from, math.max(from, end - _line)))
          .lastOrNull;
      final earlier = from + (sentence?.end ?? 0);
      if (earlier > least) {
        end = earlier;
      } else if (beforeLast > least && beforeLast < end) {
        end = beforeLast;
      }
    }
    // The empty lines between two passages stay behind where a card ends.
    var shown = end;
    while (shown > from + 1 && whole[shown - 1].trim().isEmpty) {
      shown--;
    }
    painter = measured(shown);
    final result = (
      end: end,
      // An empty line is not something to read.
      lines: [...painter.computeLineMetrics().where((line) => line.width > 0)]
          .length,
      height: painter.height,
    );
    painter.dispose();
    return result;
  }

  /// The end of the last whole passage before [end], such as a short surah
  /// inside a dhikr, when the one that [end] would cut fits on a card.
  int? _passageEnd(ShareBlock block, int from, int end, double size) {
    final whole = block.text;
    if (block.stops.isEmpty || end >= whole.length) return null;
    final cut = whole.lastIndexOf('\n', end - 1) + 1;
    // Without this a card could hold little more than an opening line.
    if (cut <= from + (end - from) * 0.3) return null;
    final next = whole.indexOf('\n', end);
    final painter = text(
      block,
      cut,
      next < 0 ? whole.length : next,
      size,
      TextAlign.start,
      const Color(0xFF000000),
    )..layout(maxWidth: ShareCardSet._bodyWidth);
    final fits = painter.height <= frame.capacity * 0.8;
    painter.dispose();
    return fits ? cut : null;
  }

  int _betterEnd(ShareBlock block, int from, int beforeLast, int end) {
    final near = from + (end - from) * 0.55;
    final best = block.stops
        .where((stop) => stop > near && stop <= end)
        .lastOrNull;
    if (best != null) return best;
    final least = math.max(from + (end - from) ~/ 2, beforeLast);
    final part = block.text.substring(least, end);
    final stop = _sentence.allMatches(part).lastOrNull;
    return stop == null ? end : least + stop.end;
  }

  static final _paragraphEnd = RegExp(
    r'^.*\S[^\S\n]+\S.*[^\S\n]+\S.*\S$',
    multiLine: true,
  );
  static final _lastSpaces = RegExp(
    r' (?=[^\p{L}\p{N}\n]*[^ \n]*[^\p{L}\p{N}\n]*$)',
    unicode: true,
  );
  static final _beforeNumber = RegExp(r'(?<=[\p{L}/]) (?=\d)', unicode: true);
  static final _tied = Expando<String>();

  /// [text] with the last two words of each paragraph kept on one line, and
  /// each number with the word before it. Only for drawing: the letters and
  /// their places stay the same.
  static String tied(String text) => text
      .replaceAll(_beforeNumber, '\u00A0')
      .replaceAllMapped(
        _paragraphEnd,
        (paragraph) => paragraph[0]!.replaceAll(_lastSpaces, '\u00A0'),
      );

  static String _tiedTextOf(ShareBlock block) =>
      _tied[block] ??= block.plain == null ? tied(block.text) : block.text;

  static TextPainter heading(
    String text,
    TextDirection direction,
    Color color, {
    TextAlign align = TextAlign.start,
  }) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: FontFamily.iBMPlexSansArabic,
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w600,
        color: color,
      ),
    ),
    textDirection: direction,
    textAlign: align,
  );

  static TextPainter text(
    ShareBlock block,
    int start,
    int end,
    double size,
    TextAlign align,
    Color color,
  ) {
    final spans = <TextSpan>[];
    final words = _tiedTextOf(block);
    var offset = 0;
    for (final run in block.runs) {
      final from = math.max(start, offset);
      final to = math.min(end, offset + run.text.length);
      if (from < to) {
        spans.add(
          TextSpan(
            text: words.substring(from, to),
            style: TextStyle(
              fontFamily: run.family ?? block.family,
              package: run.package,
              fontFamilyFallback: const [FontFamily.iBMPlexSansArabic],
              fontSize: size * run.scale,
              height: block.lineHeight / run.scale,
              color: color,
              locale: block.direction == TextDirection.rtl
                  ? const Locale('ar')
                  : null,
            ),
          ),
        );
      }
      offset += run.text.length;
    }
    return TextPainter(
      text: TextSpan(children: spans),
      textDirection: block.direction,
      textAlign: align,
      textScaler: TextScaler.noScaling,
    );
  }
}
