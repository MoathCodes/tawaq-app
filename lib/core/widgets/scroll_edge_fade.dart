import 'package:flutter/scheduler.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/theme/theme.dart';

/// Lets a list fade out at both ends while there is more of it there.
///
/// Without it a list ends in a hard cut through a card or a line of text.
class ScrollEdgeFade extends StatefulWidget {
  /// Creates a [ScrollEdgeFade] around the scrollable in [child].
  const new({
    required this.child,
    this.color,
    this.axis = Axis.vertical,
    super.key,
  });

  /// Holds one scrollable that fills it.
  final Widget child;

  /// Surface behind the list. The page background when null.
  final Color? color;

  /// Which way the list scrolls.
  final Axis axis;

  @override
  State<ScrollEdgeFade> createState() => _ScrollEdgeFadeState();
}

class _ScrollEdgeFadeState extends State<ScrollEdgeFade> {
  /// Too little left to scroll to be worth a fade.
  static const _least = 4.0;

  var _above = false;
  var _below = false;

  bool _update(ScrollMetrics metrics, int depth) {
    if (depth != 0 || metrics.axis != widget.axis) return false;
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
    final vertical = widget.axis == Axis.vertical;
    final (start, end) = vertical
        ? (AlignmentDirectional.topCenter, AlignmentDirectional.bottomCenter)
        : (AlignmentDirectional.centerStart, AlignmentDirectional.centerEnd);
    Widget edge({required bool first, required bool shown}) =>
        PositionedDirectional(
          key: ValueKey(first ? 'scroll-fade-top' : 'scroll-fade-bottom'),
          start: vertical || first ? 0 : null,
          end: vertical || !first ? 0 : null,
          top: !vertical || first ? 0 : null,
          bottom: !vertical || !first ? 0 : null,
          height: vertical ? (first ? 20 : 36) : null,
          width: vertical ? null : 36,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: shown ? 1 : 0,
              duration: duration,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: first ? end : start,
                    end: first ? start : end,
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
            edge(first: true, shown: _above),
            edge(first: false, shown: _below),
          ],
        ),
      ),
    );
  }
}
