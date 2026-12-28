import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/theme/theme.dart';

/// Lets [child] settle in when it appears.
///
/// It fades and rises a little, in one movement and in the time a page takes.
/// What it replaces leaves at once, so two texts never lie over each other.
/// Give it a new [key] to play it for new content.
class AnimationEntry extends HookWidget {
  /// Creates an animation entry.
  const new({
    required this.child,
    this.delay = Duration.zero,
    this.shown = true,
    super.key,
  });

  /// What appears.
  final Widget child;

  /// How long to wait, so the items of a list can follow one another.
  final Duration delay;

  /// Whether [child] is seen. Hidden, it keeps its state, and it settles in
  /// again when it comes back.
  final bool shown;

  /// How far below its place [child] starts.
  static const _rise = 10.0;

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    final controller = useAnimationController(
      duration: context.theme.durations.normal,
      initialValue: still ? 1 : 0,
    );
    useEffect(() {
      if (still) {
        controller.value = 1;
        return null;
      }
      controller.value = 0;
      if (!shown) return null;
      final timer = Timer(delay, controller.forward);
      return timer.cancel;
    }, [controller, shown]);
    final eased = useMemoized(
      () => CurvedAnimation(parent: controller, curve: Curves.easeOutCubic),
      [controller],
    );
    useEffect(() => eased.dispose, [eased]);

    return Offstage(
      offstage: !shown,
      child: TickerMode(
        enabled: shown,
        child: ExcludeFocus(
          excluding: !shown,
          child: FadeTransition(
            opacity: eased,
            child: AnimatedBuilder(
              animation: eased,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, _rise * (1 - eased.value)),
                child: child,
              ),
              child: RepaintBoundary(child: child),
            ),
          ),
        ),
      ),
    );
  }
}
