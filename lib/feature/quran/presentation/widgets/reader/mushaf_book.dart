import 'dart:math' as math;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/widgets/reader/mushaf_page_turn.dart';
import 'package:tawaq/theme/theme.dart';

/// Width of one page for each pixel of its height, margins included.
const _kPageAspect = 0.68;

/// Room beside the book for the edges of the pages under it.
const _kEdgeRoom = 10.0;

/// The size of the open book in [space], for a page zoom of [zoom].
///
/// Zoom past the size that fits widens the paper, so the text has room to grow.
Size mushafBookSize(
  BoxConstraints space, {
  required int pages,
  double zoom = 1,
}) {
  final height = space.maxHeight;
  final widest = math.max(0.0, space.maxWidth - 2 * _kEdgeRoom);
  final fitted = math.min(widest, height * _kPageAspect * pages);
  final growth = ((zoom - kMushafZoomFitPage) / (kMushafZoomMax - 1)).clamp(
    0.0,
    1.0,
  );
  // A line of the Mushaf stays comfortable to about this width.
  final grown = math.max(fitted, math.min(widest, 760 * pages));
  final natural = fitted / (_kPageAspect * pages);
  return Size(
    fitted + (grown - fitted) * growth,
    natural + (height - natural) * growth,
  );
}

/// The paper the Mushaf lies on: one leaf, or two that meet at the spine.
///
/// The leaves under it thin out on one side and pile up on the other as the
/// reader moves through the book. The Mushaf turns right to left in every
/// language, so the pages already read lie on the right.
class MushafBook extends StatelessWidget {
  /// Lays [child] on the paper.
  const new({
    required this.pages,
    required this.controller,
    required this.child,
    super.key,
  });

  /// Facing pages: 1 or 2.
  final int pages;

  /// Tells how far into the book the reader is.
  final MushafReaderController controller;

  /// The text of the open pages.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final dark = colors.brightness == Brightness.dark;
    final shape = BorderRadius.circular(6);
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          child: ListenableBuilder(
            listenable: controller.page,
            builder: (context, _) => CustomPaint(
              painter: _LeavesPainter(
                read: controller.currentPage / MushafConstants.pageCount,
                paper: Color.alphaBlend(
                  Colors.black.withValues(alpha: dark ? 0.2 : 0.035),
                  colors.card,
                ),
                edge: theme.surfaces.hairline,
              ),
            ),
          ),
        ),
        MushafPageTurn(
          controller: controller,
          pages: pages,
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: shape,
                  border: Border.all(color: theme.surfaces.hairline),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: dark ? 0.32 : 0.08),
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: shape,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    child: child,
                  ),
                ),
              ),
              if (pages == 2)
                IgnorePointer(
                  child: Center(
                    child: SizedBox(
                      width: 72,
                      height: double.infinity,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              for (final alpha in const [0.0, 0.05, 0.17, 0.05, 0.0])
                                dark
                                    ? Colors.black.withValues(alpha: alpha * 1.8)
                                    // Ink rather than black keeps the paper warm.
                                    : colors.foreground.withValues(alpha: alpha),
                            ],
                            stops: const [0, 0.3, 0.5, 0.7, 1],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LeavesPainter extends CustomPainter {
  const new({required this.read, required this.paper, required this.edge});

  /// How much of the book is behind the reader, 0 to 1.
  final double read;
  final Color paper;
  final Color edge;

  static const _most = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = paper;
    final line = Paint()
      ..color = edge
      ..style = PaintingStyle.stroke;
    void pile(double share, {required bool right}) {
      final leaves = (share * _most).ceil();
      for (var leaf = leaves; leaf >= 1; leaf--) {
        final reach = leaf * 2.0;
        final inset = leaf * 1.5;
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTRB(
            right ? size.width / 2 : -reach,
            inset,
            right ? size.width + reach : size.width / 2,
            size.height - inset,
          ),
          const Radius.circular(6),
        );
        canvas
          ..drawRRect(rect, fill)
          ..drawRRect(rect, line);
      }
    }

    pile(read, right: true);
    pile(1 - read, right: false);
  }

  @override
  bool shouldRepaint(_LeavesPainter old) =>
      old.read != read || old.paper != paper || old.edge != edge;
}
