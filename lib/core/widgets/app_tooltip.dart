import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

/// Forui's tooltip, drawn above the whole window.
///
/// Forui places a tip by the window's size but draws it inside the nearest
/// page, which clips it. A tip over a button at the top of a page was then cut
/// off by the title bar.
class AppTooltip extends StatelessWidget {
  /// Creates an [AppTooltip].
  const new({
    required this.tipBuilder,
    this.child,
    this.builder = FTooltip.defaultBuilder,
    this.tipAnchor = .bottomCenter,
    this.childAnchor = .topCenter,
    super.key,
  });

  /// Builds the tip.
  final Widget Function(BuildContext context, FTooltipController controller)
  tipBuilder;

  /// The control the tip belongs to.
  final Widget? child;

  /// Builds the control when it needs the tooltip's controller.
  final ValueWidgetBuilder<FTooltipController> builder;

  /// The point of the tip that touches [childAnchor].
  final AlignmentGeometry tipAnchor;

  /// The point of the control the tip is placed at.
  final AlignmentGeometry childAnchor;

  @override
  Widget build(BuildContext context) => FTooltip(
    tipBuilder: tipBuilder,
    builder: builder,
    tipAnchor: tipAnchor,
    childAnchor: childAnchor,
    overlayLocation: OverlayChildLocation.rootOverlay,
    child: child,
  );
}
