import 'package:flutter/widgets.dart';

/// Lines a borderless button's text or icon up with the edge above and below.
///
/// A ghost button keeps empty space around its label for the hover surface.
/// At the end of a row that space reads as uneven padding, so the button moves
/// out by [inset] and only its hover surface passes the edge.
class FlushEnd extends StatelessWidget {
  /// Creates a [FlushEnd].
  const new({required this.child, this.inset = 10, super.key});

  /// The button at the end of the row.
  final Widget child;

  /// Empty space between the button's edge and its label.
  final double inset;

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: Offset(
      Directionality.of(context) == TextDirection.rtl ? -inset : inset,
      0,
    ),
    child: child,
  );
}
