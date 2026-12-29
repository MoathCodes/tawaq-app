import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/theme/theme.dart';

/// What a sheet that lies over the page is made of: its colour, and an edge
/// that sets it apart from the page it covers.
class SheetSurface extends StatelessWidget {
  /// Creates a [SheetSurface] around the sheet's [child].
  const new({required this.atEnd, required this.child, super.key});

  /// Whether the sheet stands at the end of the page, so its edge is at its
  /// start.
  final bool atEnd;

  /// The sheet.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final edge = BorderSide(color: theme.surfaces.hairline);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colors.background,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 24,
          ),
        ],
      ),
      // In front, because most sheets paint their own background.
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: BorderDirectional(
            start: atEnd ? edge : BorderSide.none,
            end: atEnd ? BorderSide.none : edge,
          ),
        ),
        child: child,
      ),
    );
  }
}
