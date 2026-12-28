import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/theme/theme.dart';

/// Minimum remaining scroll extent before the bottom edge fades.
const double kScrollOverflowHintMinExtent = 32;

/// Scroll viewport whose bottom edge fades while more content is below.
class ScrollOverflowHintViewport extends StatefulWidget {
  /// Creates [ScrollOverflowHintViewport].
  const new({
    required this.builder,
    this.showHint = true,
    this.minOverflowExtent = kScrollOverflowHintMinExtent,
    this.resetTrigger,
    super.key,
  });

  /// Builds the scrollable child. Pass the provided [ScrollController] to it.
  final Widget Function(ScrollController controller) builder;

  /// When false, never fades the bottom edge.
  final bool showHint;

  /// Minimum scrollable distance below the viewport to show the hint.
  final double minOverflowExtent;

  /// When this value changes, scroll position resets and hint visibility
  /// is recalculated (e.g. the current onboarding step index).
  final Object? resetTrigger;

  @override
  State<ScrollOverflowHintViewport> createState() =>
      _ScrollOverflowHintViewportState();
}

class _ScrollOverflowHintViewportState
    extends State<ScrollOverflowHintViewport> {
  late final ScrollController _controller;
  var _showFade = false;
  var _syncScheduled = false;

  void _scheduleSync() {
    if (_syncScheduled) return;
    _syncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncScheduled = false;
      _syncHintVisibility();
    });
    // Metrics may arrive during post-frame callbacks. Drive the next frame
    // so that initial or asynchronously added overflow needs no user scroll.
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void initState() {
    super.initState();
    _controller = ScrollController()..addListener(_syncHintVisibility);
    _scheduleSync();
  }

  @override
  void didUpdateWidget(covariant ScrollOverflowHintViewport oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.resetTrigger != widget.resetTrigger) {
      _onContentChanged();
      return;
    }

    if (oldWidget.showHint != widget.showHint ||
        oldWidget.minOverflowExtent != widget.minOverflowExtent) {
      _syncHintVisibility();
    }
  }

  void _onContentChanged() {
    if (_showFade) {
      setState(() => _showFade = false);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_controller.hasClients && _controller.offset > 0) {
        _controller.jumpTo(0);
      }
      _syncHintVisibility();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _syncHintVisibility() {
    if (!mounted) return;

    final next = _shouldShowHint(_controller);
    if (next == _showFade) return;
    setState(() => _showFade = next);
  }

  bool _shouldShowHint(ScrollController controller) {
    if (!widget.showHint ||
        !controller.hasClients ||
        !controller.position.hasContentDimensions)
      return false;
    final remaining =
        controller.position.maxScrollExtent - controller.position.pixels;
    return remaining > widget.minOverflowExtent;
  }

  @override
  Widget build(BuildContext context) {
    final background = context.theme.colors.background;
    final duration = reduceMotion(context)
        ? Duration.zero
        : context.theme.durations.fast;

    return Stack(
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.none,
      children: [
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (notification) {
            if (notification.depth == 0) _scheduleSync();
            return false;
          },
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification.depth == 0) _syncHintVisibility();
              return false;
            },
            child: widget.builder(_controller),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 48,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _showFade ? 1 : 0,
              duration: duration,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [background.withValues(alpha: 0), background],
                    stops: const [0, 0.8],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
