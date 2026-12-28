import 'package:flutter/scheduler.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/theme/theme.dart';

/// Lets a list fade out at its top and bottom while there is more of it there.
///
/// Without it a list ends in a hard cut through a card or a line of text.
class ScrollEdgeFade extends StatefulWidget {
  /// Creates a [ScrollEdgeFade] around the vertical scrollable in [child].
  const new({required this.child, this.color, super.key});

  /// Holds one vertical scrollable that fills it.
  final Widget child;

  /// Surface behind the list. The page background when null.
  final Color? color;

  @override
  State<ScrollEdgeFade> createState() => _ScrollEdgeFadeState();
}

class _ScrollEdgeFadeState extends State<ScrollEdgeFade> {
  /// Too little left to scroll to be worth a fade.
  static const _least = 4.0;

  var _above = false;
  var _below = false;

  bool _update(ScrollMetrics metrics, int depth) {
    if (depth != 0 || metrics.axis != Axis.vertical) return false;
    final above = metrics.extentBefore > _least;
    final below = metrics.extentAfter > _least;
    if (above == _above && below == _below) return false;
    void apply() {
      if (!mounted) return;
      setState(() {
        _above = above;
        _below = below;
      });
    }

    // A list that jumps while it is laid out must wait for the frame to end.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => apply());
      SchedulerBinding.instance.ensureVisualUpdate();
    } else {
      apply();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.theme.colors.background;
    final duration = reduceMotion(context)
        ? Duration.zero
        : context.theme.durations.fast;
    Widget edge({required bool top, required bool shown}) => Positioned(
      key: ValueKey(top ? 'scroll-fade-top' : 'scroll-fade-bottom'),
      left: 0,
      right: 0,
      top: top ? 0 : null,
      bottom: top ? null : 0,
      height: top ? 20 : 36,
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: shown ? 1 : 0,
          duration: duration,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: top ? Alignment.bottomCenter : Alignment.topCenter,
                end: top ? Alignment.topCenter : Alignment.bottomCenter,
                colors: [color.withValues(alpha: 0), color],
              ),
            ),
          ),
        ),
      ),
    );
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _update(n.metrics, n.depth),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _update(n.metrics, n.depth),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child,
            edge(top: true, shown: _above),
            edge(top: false, shown: _below),
          ],
        ),
      ),
    );
  }
}
