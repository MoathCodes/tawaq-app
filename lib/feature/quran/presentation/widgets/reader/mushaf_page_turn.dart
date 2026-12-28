import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_reading_shortcuts.dart';

/// Turns a leaf over whenever the open pages of [child] change.
///
/// The pages change at once below. A picture of the old ones lies on top, and
/// its leaf bends over to the new ones. Someone who turns pages quickly sees
/// each page and no leaf, so nothing holds them up.
class MushafPageTurn extends StatefulWidget {
  /// Turns the pages drawn by [child].
  const new({
    required this.controller,
    required this.pages,
    required this.child,
    super.key,
  });

  /// Says which pages are open.
  final MushafReaderController controller;

  /// Facing pages: 1 or 2.
  final int pages;

  /// The open pages and their paper.
  final Widget child;

  @override
  State<MushafPageTurn> createState() => _MushafPageTurnState();
}

class _MushafPageTurnState extends State<MushafPageTurn>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 560);

  /// Turns closer together than this show no leaf.
  static const _quick = Duration(milliseconds: 260);

  /// How far fingers travel over a trackpad or a screen to turn a leaf.
  static const _swipe = 56.0;

  /// One step of a wheel turns one leaf.
  static const _notch = 50.0;

  /// A wheel that rests this long begins a new turn.
  static const _wheelPause = Duration(milliseconds: 300);

  final _paper = GlobalKey();
  final _sinceTurn = Stopwatch();
  late final _turn = AnimationController(vsync: this, duration: _duration)
    ..addStatusListener((status) {
      if (status.isCompleted) _finish();
    });

  late int _page;
  ui.Image? _old;
  ui.Image? _new;
  bool _forward = true;

  /// Travel of the running swipe, or null once it has turned a leaf.
  double? _travel;

  /// Sideways travel of the wheel, and when it last moved.
  double _wheel = 0;
  final _sinceWheel = Stopwatch();

  @override
  void initState() {
    super.initState();
    _page = widget.controller.currentPage;
    widget.controller.page.addListener(_onPage);
  }

  @override
  void didUpdateWidget(MushafPageTurn old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.page.removeListener(_onPage);
      widget.controller.page.addListener(_onPage);
    }
    if (old.controller != widget.controller || old.pages != widget.pages) {
      _page = widget.controller.currentPage;
      _drop();
    }
  }

  @override
  void dispose() {
    widget.controller.page.removeListener(_onPage);
    _turn.dispose();
    _old?.dispose();
    _new?.dispose();
    super.dispose();
  }

  void _onPage() {
    final page = widget.controller.currentPage;
    if (page == _page) return;
    final forward = page > _page;
    _page = page;
    final quick = _sinceTurn.isRunning && _sinceTurn.elapsed < _quick;
    _sinceTurn
      ..reset()
      ..start();
    // Another number of facing pages is another layout, not a turn.
    if (quick ||
        !mounted ||
        widget.controller.pagesPerViewport != widget.pages ||
        reduceMotion(context) ||
        !TickerMode.valuesOf(context).enabled) {
      if (_old != null) setState(_drop);
      return;
    }
    // The old pages are still on screen. They go with the next frame.
    final old = _picture();
    if (old == null) return;
    setState(() {
      _drop();
      _old = old;
      _forward = forward;
      _turn.value = 0;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _old != old) return;
      _new = _picture();
      unawaited(_turn.forward(from: 0));
    });
  }

  ui.Image? _picture() {
    final paper = _paper.currentContext?.findRenderObject();
    if (paper is! RenderRepaintBoundary || !paper.hasSize) return null;
    // Pages about to be painted again have no picture to take.
    if (kDebugMode && paper.debugNeedsPaint) return null;
    return paper.toImageSync(
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
  }

  void _drop() {
    _turn.stop();
    _old?.dispose();
    _new?.dispose();
    _old = null;
    _new = null;
  }

  void _finish() {
    if (mounted) setState(_drop);
  }

  void _swipeBy(DragUpdateDetails details) {
    final travel = _travel;
    if (travel == null) return;
    _travel = travel + details.delta.dx;
    if (_travel!.abs() < _swipe) return;
    // The next page lies on the left, and is pulled in to the right.
    turnMushafPage(widget.controller, _travel! > 0 ? 1 : -1);
    _travel = null;
  }

  /// A sideways wheel turns a leaf. Up and down belongs to a zoomed page.
  void _wheelBy(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final delta = event.scrollDelta;
    if (delta.dx.abs() <= delta.dy.abs()) return;
    if (_sinceWheel.elapsed > _wheelPause) _wheel = 0;
    _sinceWheel
      ..reset()
      ..start();
    _wheel += delta.dx;
    if (_wheel.abs() < _notch) return;
    // The next page lies on the left.
    turnMushafPage(widget.controller, _wheel < 0 ? 1 : -1);
    _wheel = 0;
  }

  @override
  Widget build(BuildContext context) {
    final old = _old;
    return Listener(
      onPointerSignal: _wheelBy,
      child: GestureDetector(
        excludeFromSemantics: true,
        supportedDevices: const {
          PointerDeviceKind.touch,
          PointerDeviceKind.stylus,
          PointerDeviceKind.trackpad,
        },
        onHorizontalDragStart: (_) => _travel = 0,
        onHorizontalDragUpdate: _swipeBy,
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            RepaintBoundary(key: _paper, child: widget.child),
            if (old != null)
              // The old pages are what is seen, so a press must not reach the ayah
              // that lies under them.
              AbsorbPointer(
                child: ExcludeSemantics(
                  child: CustomPaint(
                    painter: _LeafPainter(
                      turn: _turn,
                      old: old,
                      fresh: () => _new,
                      pages: widget.pages,
                      forward: _forward,
                      paper: context.theme.colors.card,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One leaf on its way over, and the old page that still lies under it.
class _LeafPainter extends CustomPainter {
  const new({
    required this.turn,
    required this.old,
    required this.fresh,
    required this.pages,
    required this.forward,
    required this.paper,
  }) : super(repaint: turn);

  final Animation<double> turn;
  final ui.Image old;

  /// The new pages, once they were drawn.
  final ui.Image? Function() fresh;
  final int pages;

  /// Whether the leaf goes from left to right, as it does when reading on.
  final bool forward;
  final Color paper;

  static const _strips = 28;

  /// How much the leaf bows while it stands.
  static const _bow = 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeInOutCubic.transform(turn.value);
    final spread = pages == 2;
    final spine = spread ? size.width / 2 : size.width;
    final width = spread ? size.width / 2 : size.width;
    // The leaf lies on the left at 0 and on the right at 1. A single page only
    // has its left, so it goes out of sight as it stands up.
    final lift = spread ? (forward ? t : 1 - t) : (forward ? t : 1 - t) * 0.5;

    final left = Rect.fromLTWH(0, 0, width, size.height);
    final right = Rect.fromLTWH(spine, 0, width, size.height);
    if (turn.value == 0) {
      _lay(canvas, size, old, Offset.zero & size);
      return;
    }
    // The new page has to wait for the leaf that brings it.
    if (spread) {
      _lay(canvas, size, old, forward ? right : left);
    } else if (!forward) {
      _lay(canvas, size, old, left);
    }

    // The text on each side of the leaf. The side facing up while it lies on
    // the left is a left page, and its back is a right page.
    final onLeft = forward ? old : fresh();
    final onRight = forward ? fresh() : old;
    final angle = lift * math.pi;
    _shade(canvas, left, right, angle, spread: spread);

    // Follows the paper from the spine to its edge.
    const step = 1 / _strips;
    final eye = size.width * 3.2;
    final xs = List<double>.filled(_strips + 1, 0);
    final zs = List<double>.filled(_strips + 1, 0);
    for (var i = 0; i < _strips; i++) {
      final along = (i + 0.5) * step - 0.5;
      final slope = (angle + _bow * math.sin(angle) * along).clamp(
        0.0,
        math.pi,
      );
      xs[i + 1] = xs[i] - math.cos(slope) * step * width;
      zs[i + 1] = zs[i] + math.sin(slope) * step * width;
    }
    final order = List.generate(_strips, (i) => i)
      ..sort((a, b) => zs[a].compareTo(zs[b]));
    for (final i in order) {
      final (near, nearScale) = _seen(xs[i], zs[i], spine, size, eye);
      final (far, farScale) = _seen(xs[i + 1], zs[i + 1], spine, size, eye);
      if ((near - far).abs() < 0.01) continue;
      final faceUp = far < near;
      final image = faceUp ? onLeft : onRight;
      // Where the strip is on its page: away from the spine on both sides.
      final u0 = faceUp ? spine - i * step * width : spine + i * step * width;
      final u1 = faceUp
          ? spine - (i + 1) * step * width
          : spine + (i + 1) * step * width;
      final tilt = (zs[i + 1] - zs[i]) / (step * width);
      final light = 1 - 0.2 * tilt;
      _strip(
        canvas,
        size,
        image,
        near: near,
        far: far,
        nearScale: nearScale,
        farScale: farScale,
        from: u0,
        to: u1,
        light: light,
      );
    }
  }

  /// Where a point of the leaf is seen, and how much larger for being nearer.
  (double, double) _seen(
    double x,
    double z,
    double spine,
    Size size,
    double eye,
  ) {
    final scale = eye / (eye - z);
    final centre = size.width / 2;
    return (centre + (spine + x - centre) * scale, scale);
  }

  void _strip(
    Canvas canvas,
    Size size,
    ui.Image? image, {
    required double near,
    required double far,
    required double nearScale,
    required double farScale,
    required double from,
    required double to,
    required double light,
  }) {
    final middle = size.height / 2;
    final points = Float32List.fromList([
      near, middle - middle * nearScale, //
      far, middle - middle * farScale,
      far, middle + middle * farScale,
      near, middle + middle * nearScale,
    ]);
    // Paper in shadow stays warm.
    final shade = Color.from(
      alpha: 1,
      red: light,
      green: 1 - (1 - light) * 1.1,
      blue: 1 - (1 - light) * 1.3,
    ).toARGB32();
    final scale = image == null ? 0.0 : image.width / size.width;
    final height = image == null ? 0.0 : image.height.toDouble();
    final vertices = ui.Vertices.raw(
      VertexMode.triangleFan,
      points,
      colors: Int32List.fromList(List.filled(4, shade)),
      textureCoordinates: Float32List.fromList([
        from * scale, 0, //
        to * scale, 0,
        to * scale, height,
        from * scale, height,
      ]),
    );
    canvas.drawVertices(
      vertices,
      BlendMode.modulate,
      Paint()
        // Bare paper until the new pages are drawn.
        ..shader = image == null
            ? ui.Gradient.linear(Offset.zero, const Offset(1, 0), [
                paper,
                paper,
              ])
            : ui.ImageShader(
                image,
                TileMode.clamp,
                TileMode.clamp,
                Matrix4.identity().storage,
                filterQuality: FilterQuality.medium,
              ),
    );
    vertices.dispose();
  }

  void _lay(Canvas canvas, Size size, ui.Image image, Rect page) {
    final scale = image.width / size.width;
    canvas.drawImageRect(
      image,
      Rect.fromLTRB(
        page.left * scale,
        0,
        page.right * scale,
        image.height.toDouble(),
      ),
      page,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// The leaf keeps the light from the page it hangs over.
  void _shade(
    Canvas canvas,
    Rect left,
    Rect right,
    double angle, {
    required bool spread,
  }) {
    void over(Rect page, double reach, {required bool toRight}) {
      if (reach <= 0) return;
      final strength = 0.3 * math.sin(angle);
      canvas.drawRect(
        page,
        Paint()
          ..shader = LinearGradient(
            begin: toRight ? Alignment.centerLeft : Alignment.centerRight,
            end: toRight ? Alignment.centerRight : Alignment.centerLeft,
            colors: [
              Colors.black.withValues(alpha: strength),
              Colors.black.withValues(alpha: strength * 0.6),
              Colors.black.withValues(alpha: 0),
            ],
            stops: [0, reach * 0.9, math.min(1, reach + 0.3)],
          ).createShader(page),
      );
    }

    over(left, math.max(0, math.cos(angle)), toRight: false);
    if (spread) over(right, math.max(0, -math.cos(angle)), toRight: true);
  }

  @override
  bool shouldRepaint(_LeafPainter old) =>
      old.old != this.old ||
      old.pages != pages ||
      old.forward != forward ||
      old.paper != paper;
}
