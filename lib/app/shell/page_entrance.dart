import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/page_arrival.dart';
import 'package:tawaq/theme/theme.dart';

/// Lets a page settle in when the user goes to another one.
///
/// Only a new path counts. Turning a Quran page or changing a settings tab
/// rewrites the address without leaving the page, and must not move it.
class PageEntrance extends HookWidget {
  /// Wraps the page area in [child].
  const new({required this.child, super.key});

  /// The current page.
  final Widget child;

  /// How far below its place a page starts.
  static const _rise = 10.0;

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    final controller = useAnimationController(
      duration: context.theme.durations.normal,
      initialValue: 1,
    );
    final arrival = useMemoized(ArrivalFrames.new);
    useEffect(() => arrival.dispose, [arrival]);
    final delegate = GoRouter.of(context).routerDelegate;

    useEffect(() {
      var path = delegate.currentConfiguration.uri.path;
      void moved() {
        final next = delegate.currentConfiguration.uri.path;
        if (next == path) return;
        path = next;
        // Without the fade, a page that fills up in steps would be seen.
        if (still) return;
        arrival.start();
        controller.forward(from: 0);
      }

      delegate.addListener(moved);
      return () => delegate.removeListener(moved);
    }, [delegate, controller, arrival, still]);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(controller.value);
        return Opacity(
          opacity: 0.15 + 0.85 * t,
          child: Transform.translate(
            offset: Offset(0, _rise * (1 - t)),
            child: child,
          ),
        );
      },
      child: RepaintBoundary(
        child: PageArrival(notifier: arrival, child: child),
      ),
    );
  }
}
