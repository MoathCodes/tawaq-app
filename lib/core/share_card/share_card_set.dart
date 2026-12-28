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

  /// Whether this is a source said again, on a page that has only a part of its
  /// item.
  final bool isRepeat;

  /// The words on this card.
  String get text => block.text.substring(start, end);

  ShareSlice _at(double y) => ShareSlice._(
    block: block,
    start: start,
    end: end,
    y: y,
    height: height,
    size: size,
    align: align,
    heading: heading,
    headingHeight: headingHeight,
    opensItem: opensItem,
    gap: gap,
    closes: closes,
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
    // A single card is a poster. Pages that go on read from the top.
    if (!content.isBooklet && pages.length > 1 && !page._isWhole) {
      return _frame.bodyTop;
    }
    final spare = math.max(0.0, _frame.capacity - page.slices.last.bottom);
    return _frame.bodyTop + spare * (content.isBooklet ? 0.36 : 0.46);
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
    final light = Offset(
      size.width * (_rtl ? 1 - along : along),
      horizon - (content.isBooklet ? 3 : 7),
    );
    // The sky stays dark down to the lowest line of the set. Only below it does
    // the light of the horizon begin.
    var low = 0.0;
    for (final (i, page) in pages.indexed) {
      if (page.slices.isEmpty) continue;
      low = math.max(low, bodyTopOf(i) + page.slices.last.bottom);
    }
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
    _paintLight(canvas, sky, light, content.isBooklet ? 1 : 1.9);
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
            _direction,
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
        Offset(_margin, y),
        _bodyWidth,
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
    final x = _rtl ? size.width - _margin - radius : _margin + radius;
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
          _rtl ? x - edge - count.width : x + edge,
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
    final center = (_frame.groundTop + size.height - 8) / 2;
    final number = index + (content.isBooklet ? 0 : 1);
    final total = pages.length - (content.isBooklet ? 1 : 0);
    if (content.isBooklet) {
      _paintSignature(canvas, center, null);
      final page = _label(
        localizedDigits(l10n, '$number'),
        12.5,
        colors.groundMuted,
      )..layout();
      page
        ..paint(
          canvas,
          Offset((size.width - page.width) / 2, center - page.height / 2),
        )
        ..dispose();
      final title = _label(content.name, 12.5, colors.groundMuted)
        ..maxLines = 1
        ..layout(maxWidth: 190);
      title
        ..paint(
          canvas,
          Offset(
            _rtl ? size.width - _margin - title.width : _margin,
            center - title.height / 2,
          ),
        )
        ..dispose();
      return;
    }
    _paintSignature(
      canvas,
      center,
      total > 1 ? l10n.sharePosition(number, total) : null,
    );
    final source = _frame.source(colors, pages[index].of ?? content);
    if (source == null) return;
    source
      ..paint(
        canvas,
        Offset(
          _rtl ? size.width - _margin - source.width : _margin,
          center - source.height / 2,
        ),
      )
      ..dispose();
  }

  void _paintSignature(Canvas canvas, double center, String? position) {
    final place = position == null
        ? null
        : (_label(position, 13, colors.groundMuted)..layout());
    if (content.appName) {
      final name = _label(
        l10n.appName,
        content.isBooklet ? 12.5 : 15,
        colors.groundAccent,
        weight: FontWeight.w600,
      )..layout();
      final mark = content.isBooklet ? 15.0 : 20.0;
      final markWidth = TawaqMark.widthAt(mark);
      const gap = 7.0;
      final width = markWidth + gap + name.width;
      final left = _rtl ? _margin : size.width - _margin - width;
      final y = place == null ? center : center - 11;
      TawaqMark.paint(
        canvas,
        Offset(_rtl ? left + name.width + gap : left, y - mark / 2),
        mark,
        colors.groundAccent,
      );
      name
        ..paint(
          canvas,
          Offset(_rtl ? left : left + markWidth + gap, y - name.height / 2),
        )
        ..dispose();
      place?.paint(
        canvas,
        Offset(left + (width - place.width) / 2, center + 3),
      );
    } else {
      place?.paint(
        canvas,
        Offset(
          _rtl ? _margin : size.width - _margin - place.width,
          center - place.height / 2,
        ),
      );
    }
    place?.dispose();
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
    )..layout(minWidth: _bodyWidth, maxWidth: _bodyWidth);
    var painter = title();
    while (painter.height > 260 && titleSize > 24) {
      painter.dispose();
      titleSize -= 4;
      painter = title();
    }
    final top = 215 - painter.height / 2;
    painter.paint(canvas, Offset(_margin, top));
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
    _paintSignature(canvas, 638, null);
  }

  /// Encodes the card at [index].
  Future<Uint8List> png(int index, {double scale = scale}) async {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder)..scale(scale), index);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (size.width * scale).round(),
      (size.height * scale).round(),
    );
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('PNG encoding failed');
      return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
    } finally {
      image.dispose();
      picture.dispose();
    }
  }
}

/// Where the parts of a card stand. The same on every card of a set.
class _Frame {
  new({
    required this.content,
    required this.l10n,
    required this.titleTop,
    required this.titleSize,
    required this.sourceScale,
    required this.bodyTop,
    required this.horizon,
    required this.dunes,
    required this.groundTop,
  });

  final ShareCardContent content;
  final AppLocalizations l10n;
  final double titleTop;
  final double titleSize;
  final double sourceScale;
  final double bodyTop;
  final double horizon;
  final double dunes;
  final double groundTop;

  /// Ends above the moon, which stands highest of the lights.
  double get capacity => horizon - 48 - bodyTop;

  TextPainter? title(Color color) => _title(content, titleSize, color);

  TextPainter? source(ShareCardColors colors, ShareCardContent of) =>
      _source(of, l10n, sourceScale, colors);

  static TextPainter? _title(
    ShareCardContent content,
    double size,
    Color color,
  ) {
    final run = content.title;
    if (run == null || content.isBooklet) return null;
    return TextPainter(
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
  }

  static TextPainter? _source(
    ShareCardContent content,
    AppLocalizations l10n,
    double scale,
    ShareCardColors? colors,
  ) {
    if (content.source.isEmpty || content.isBooklet) return null;
    const none = Color(0xFF000000);
    TextStyle style(double size, FontWeight weight, Color? color) => TextStyle(
      fontFamily: FontFamily.iBMPlexSansArabic,
      fontSize: size * scale,
      fontWeight: weight,
      height: 1.62,
      color: color ?? none,
    );
    TextSpan icon(IconData data, Color? color) => TextSpan(
      text: '${String.fromCharCode(data.codePoint)}\u00A0',
      style: TextStyle(
        fontFamily: data.fontFamily,
        package: data.fontPackage,
        fontSize: 17.5 * scale,
        color: color ?? none,
      ),
    );
    final rtl = Bidi.isRtlLanguage(l10n.localeName);
    return TextPainter(
      text: TextSpan(
        children: [
          for (final (index, line) in content.source.indexed) ...[
            if (index > 0) const TextSpan(text: '\n'),
            if (line.tone == ShareSourceTone.positive)
              icon(FLucideIcons.circleCheck, colors?.positive)
            else if (line.tone == ShareSourceTone.negative)
              icon(FLucideIcons.triangleAlert, colors?.negative),
            if (line.label case final label?)
              TextSpan(
                text: '$label ',
                style: style(13.5, FontWeight.w400, colors?.groundMuted),
              ),
            TextSpan(
              // Isolated, so an Arabic name stays in order in an English line.
              text: '\u2068${line.text}\u2069',
              style: switch (line.tone) {
                ShareSourceTone.strong => style(
                  16,
                  FontWeight.w600,
                  colors?.groundInk,
                ),
                ShareSourceTone.plain => style(
                  13.5,
                  FontWeight.w500,
                  colors?.groundInk,
                ),
                ShareSourceTone.unmarked => style(
                  18,
                  FontWeight.w700,
                  colors?.groundInk,
                ),
                ShareSourceTone.positive => style(
                  18,
                  FontWeight.w700,
                  colors?.positive,
                ),
                ShareSourceTone.negative => style(
                  18,
                  FontWeight.w700,
                  colors?.negative,
                ),
              },
            ),
          ],
        ],
      ),
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    )..layout(maxWidth: ShareCardSet._bodyWidth - 112);
  }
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

  /// Smallest size of the shared text on a card, and its size in a set.
  static const _smallest = 23.0;
  static const _inSet = 25.0;

  /// For a text that would fill more than eight cards.
  static const _dense = 21.0;
  static const _largest = 60.0;
  static const _inBooklet = 23.0;

  /// Longest stretch measured at once. More than any card can hold.
  static const _window = 2600;

  static final _sentence = RegExp(r'[.؛؟!:»]\s|،\s|\n');

  late final _Frame frame = _frame();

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
        sourceScale: 1,
        bodyTop: 36,
        horizon: 611,
        dunes: 24,
        groundTop: 635,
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
    double sourceAt(double scale) {
      var height = 0.0;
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
        final painter = _Frame._source(of, l10n, scale, null);
        height = math.max(height, painter?.height ?? 0);
        painter?.dispose();
      }
      return height;
    }

    final sourceScale = sourceAt(1) > 130 ? 0.86 : 1.0;
    final ground = math.max(68.0, sourceAt(sourceScale) + 34);
    const dunes = 52.0;
    return _Frame(
      content: content,
      l10n: l10n,
      titleTop: top,
      titleSize: titleSize,
      sourceScale: sourceScale,
      bodyTop: titleHeight == 0 ? 52 : top + titleHeight + 20,
      horizon: ShareCardSet.size.height - ground - dunes,
      dunes: dunes,
      groundTop: ShareCardSet.size.height - ground,
    );
  }

  Future<List<SharePage>> pages() async {
    if (content.blocks.isEmpty) return const [];
    if (content.isBooklet) {
      final size = _inBooklet * textScale;
      final pages = await _flow(size, frame.capacity);
      return [for (final page in pages) _filled(page, size)];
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
      tooLong.add(_onOneCard(_dense, unit) == null);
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
      if (cards > 8) cards = plan(size = _dense, usual).cards;
      // A little smaller, when every card can then begin with a title.
      for (final smaller in const [_inSet, 24.0, _smallest, 22.0, _dense]) {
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
      final tried = await laid(plan(size, fill).starts, size, least: _dense);
      if (tried != null) return tried;
    }
    return (await laid(
      plan(size, 0.7).starts,
      size,
      least: _dense,
      anyway: true,
    ))!;
  }

  /// [page] with its text as large as the page has room for.
  ///
  /// Only when its texts all begin and end there. A text that runs on keeps
  /// one size.
  SharePage _filled(SharePage page, double size) {
    if (page.slices.any(
      (slice) => slice.start > 0 || slice.end < slice.block.text.length,
    )) {
      return page;
    }
    var best = page;
    for (var tried = size + 1; tried <= size * 1.45; tried++) {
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
            align: old.align,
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
      if (y > frame.capacity) break;
      best = SharePage._(slices);
    }
    return best;
  }

  double _sizeOf(ShareBlock block, double hero) => switch (block.role) {
    ShareTextRole.hero => hero,
    ShareTextRole.title => 28,
    ShareTextRole.prose => 17 * textScale,
    ShareTextRole.source => 13 * textScale,
  };

  double _gapBefore(ShareBlock block, {required bool opensItem}) => opensItem
      ? 40
      : switch (block.role) {
          ShareTextRole.hero => 10,
          ShareTextRole.title => 26,
          ShareTextRole.prose => 18,
          ShareTextRole.source => 10,
        };

  TextAlign _alignOf(ShareBlock block, {required bool short}) =>
      block.centered ?? short
      ? TextAlign.center
      : block.direction == TextDirection.rtl &&
            block.role != ShareTextRole.source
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
      if (length > _window) return null;
      final size = _sizeOf(block, hero);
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
        align: _alignOf(block, short: lines <= 7),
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
    )..layout(maxWidth: ShareCardSet._bodyWidth);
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
  ]) async {
    final pages = <SharePage>[];
    var slices = <ShareSlice>[];
    var y = 0.0;
    var lastItem = -1;
    final seen = <int>{};
    final blocks = (of ?? content).blocks;

    // Every page of a booklet says where each of its texts is from, also when
    // the rest of the item is on another page.
    final sources = <int, ({ShareSlice slice, double room})>{
      if (content.isBooklet)
        for (final block in blocks)
          if (block.role == ShareTextRole.source)
            block.item: ?_repeated(block, capacity),
    };
    final sourced = <int>{};
    void closeItem() {
      final source = sources[lastItem];
      if (source == null || !sourced.add(lastItem)) return;
      slices.add(source.slice._at(y));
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
      if (block.item > 0 && !seen.contains(block.item)) {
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
        // An item just too long for a page is set a little smaller.
        for (var tried = hero - 1; height > page; tried--) {
          if (tried < hero * 0.78) {
            own = hero;
            break;
          }
          own = tried;
          height = group(own);
        }
        if (slices.isNotEmpty && height > capacity - y && height <= page) {
          turn();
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
        final align = _alignOf(block, short: false);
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

  /// [block] as it is said again on a page, and the room it takes there. A very
  /// long one is set smaller. Null when it would leave too little for the text.
  ({ShareSlice slice, double room})? _repeated(
    ShareBlock block,
    double capacity,
  ) {
    const smallest = 10;
    for (var size = _sizeOf(block, 0); size >= smallest; size--) {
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
          align: _alignOf(block, short: false),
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

  double _measure(ShareBlock block, double size) {
    final painter = text(
      block,
      0,
      math.min(block.text.length, _window),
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
    final to = math.min(whole.length, from + _window);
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
    end = _betterEnd(block, from, beforeLast, end);
    painter = measured(end);
    final result = (
      end: end,
      lines: painter.computeLineMetrics().length,
      height: painter.height,
    );
    painter.dispose();
    return result;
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
        fontSize: 14,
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
    var offset = 0;
    for (final run in block.runs) {
      final from = math.max(start, offset);
      final to = math.min(end, offset + run.text.length);
      if (from < to) {
        spans.add(
          TextSpan(
            text: run.text.substring(from - offset, to - offset),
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
