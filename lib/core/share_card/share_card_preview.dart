import 'package:flutter/widgets.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/core/share_card/share_card_set.dart';

/// Shows one card of [set] exactly as it will be exported.
class ShareCardPreview extends StatelessWidget {
  /// Creates the preview.
  const new({required this.set, required this.index, super.key});

  /// The cards.
  final ShareCardSet set;

  /// Which card.
  final int index;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: [
      set.content.name,
      if (set.pages.length > 1)
        set.l10n.sharePosition(index + 1, set.pages.length),
      for (final slice in set.pages[index].slices)
        if (slice.block.role != ShareTextRole.title)
          slice.block.plain ?? slice.text,
      if (!set.content.isBooklet)
        for (final line in set.sourceOf(index)) line.text,
    ].join('\n'),
    child: FittedBox(
      child: RepaintBoundary(
        child: CustomPaint(
          size: ShareCardSet.size,
          painter: _CardPainter(set, index),
        ),
      ),
    ),
  );
}

class _CardPainter extends CustomPainter {
  const new(this.set, this.index);

  final ShareCardSet set;
  final int index;

  @override
  void paint(Canvas canvas, Size size) => set.paint(canvas, index);

  @override
  bool shouldRepaint(_CardPainter old) => old.set != set || old.index != index;
}
