import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';

/// Tells a page how many frames it has had since the user went to it.
///
/// A whole page in one frame makes that frame late. So the first frame builds
/// the page around its lists, and in the next ones each list fills its place
/// from the top, while the page is still fading in. Where no page is arriving,
/// everything is built at once.
class PageArrival extends InheritedNotifier<ArrivalFrames> {
  /// Hands the frames counted by [notifier] to the page in [child].
  const new({
    required ArrivalFrames super.notifier,
    required super.child,
    super.key,
  });

  /// The frame that has the whole page, and the rows just out of sight.
  static const complete = _listFrames + 1;

  /// How many frames a list takes to fill its place.
  static const _listFrames = 3;
}

/// Counts the frames of one arriving page after another.
class ArrivalFrames extends ValueNotifier<int> {
  /// Starts with a page that is complete.
  new() : super(PageArrival.complete);

  var _page = 0;
  var _disposed = false;

  /// A page arrives. Its next frame counts as number [frame].
  void start({int frame = 0}) {
    value = frame;
    _count(++_page);
  }

  void _count(int page) => WidgetsBinding.instance.addPostFrameCallback((_) {
    // A page left at once must not hurry the next one.
    if (_disposed || page != _page) return;
    value++;
    if (value < PageArrival.complete) _count(page);
  });

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// A view that takes the place of another one inside the same page, such as a
/// chapter over the list of chapters.
///
/// It arrives like a page, but it is not faded in, so its lists are there from
/// the first frame.
class ArrivingView extends StatefulWidget {
  /// Creates an [ArrivingView].
  const new({required this.child, super.key});

  /// The view.
  final Widget child;

  @override
  State<ArrivingView> createState() => _ArrivingViewState();
}

class _ArrivingViewState extends State<ArrivingView> {
  /// With reduced motion the view is whole from its first frame.
  late final _frames = reduceMotion(context)
      ? ArrivalFrames()
      : (ArrivalFrames()..start(frame: 1));

  @override
  void dispose() {
    _frames.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      PageArrival(notifier: _frames, child: widget.child);
}

/// How many frames this part of an arriving page has had.
///
/// It stays at [PageArrival.complete] once it got there, so a page that is still
/// open is left alone when another one arrives over it.
int usePageArrival() {
  final context = useContext();
  final arrived = useRef(false);
  if (arrived.value) return PageArrival.complete;
  final had =
      context
          .dependOnInheritedWidgetOfExactType<PageArrival>()
          ?.notifier
          ?.value ??
      PageArrival.complete;
  arrived.value = had >= PageArrival.complete;
  return had;
}

/// How far a page's list builds past the edges of the window: not at all until
/// the window is full, then Flutter's usual stretch.
ScrollCacheExtent? usePageCacheExtent() =>
    usePageArrival() < PageArrival.complete
    ? const ScrollCacheExtent.pixels(0)
    : null;

/// Leaves [child] out of the first [frame] frames of an arriving page.
class ArrivesLater extends HookWidget {
  /// Creates an [ArrivesLater].
  const new({required this.frame, required this.child, super.key});

  /// The frame that builds [child], the page's first one being 0.
  final int frame;

  /// Something with a place of its own, or below everything else.
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      usePageArrival() < frame ? const SizedBox.shrink() : child;
}

/// Leaves a list out of the first frame of an arriving page, then gives it the
/// top of its place and more of it in every frame. A list builds the rows it
/// has room for, so they are spread over those frames.
///
/// Not for a list that is scrolled to a place in the page's first frame.
class ArrivingList extends HookWidget {
  /// Creates an [ArrivingList] around the scrollable in [child].
  const new({required this.child, super.key});

  /// A scrollable that fills its place.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final frame = usePageArrival();
    if (frame == 0) return const SizedBox.shrink();
    return _TopPart(
      share: math.min(frame / PageArrival._listFrames, 1),
      child: child,
    );
  }
}

class _TopPart extends SingleChildRenderObjectWidget {
  const new({required this.share, required Widget super.child});

  final double share;

  @override
  _RenderTopPart createRenderObject(BuildContext context) =>
      _RenderTopPart(share);

  @override
  void updateRenderObject(BuildContext context, _RenderTopPart renderObject) =>
      renderObject.share = share;
}

class _RenderTopPart extends RenderProxyBox {
  new(this._share);

  double _share;
  set share(double value) {
    if (value == _share) return;
    _share = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final child = this.child;
    // Without a fixed height the list is as long as its rows.
    if (child == null || _share == 1 || !constraints.hasTightHeight) {
      return super.performLayout();
    }
    final height = constraints.maxHeight * _share;
    child.layout(
      constraints.copyWith(minHeight: height, maxHeight: height),
      parentUsesSize: true,
    );
    size = constraints.constrain(child.size);
  }
}
