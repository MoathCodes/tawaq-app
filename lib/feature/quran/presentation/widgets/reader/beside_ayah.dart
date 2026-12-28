import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/theme/theme.dart';

/// Floats [child] beside the ayah that is highlighted in [reader].
///
/// The Mushaf draws a page as a few long texts, so the ayah has no widget to
/// hang something on. Its place is read from the highlighted part of the text.
class BesideAyah extends HookWidget {
  /// Places [child] by the highlight drawn in [highlight].
  const new({
    required this.reader,
    required this.highlight,
    required this.layoutKey,
    required this.scrolled,
    required this.child,
    super.key,
  });

  /// The reader's part of the tree.
  final GlobalKey reader;

  /// Background colour of the highlighted ayah.
  final Color highlight;

  /// Changes whenever the text may have moved, such as with the zoom.
  final Object layoutKey;

  /// Tells when the text scrolls under the reader.
  final Listenable scrolled;

  /// What to show beside the ayah.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final lines = useState<({Rect first, Rect last})?>(null);
    List<Rect> find() {
      final root = reader.currentContext?.findRenderObject();
      return root is RenderBox && root.hasSize
          ? highlightedLines(root, highlight)
          : const [];
    }

    void place(List<Rect> found) => lines.value = found.isEmpty
        ? null
        : (first: found.first, last: found.last);

    useEffect(() {
      // The text has moved by the end of the frame. An ayah that left the page
      // takes this with it.
      var waiting = false;
      void follow() {
        if (waiting) return;
        waiting = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          waiting = false;
          if (context.mounted) place(find());
        });
      }

      scrolled.addListener(follow);
      return () => scrolled.removeListener(follow);
    }, [scrolled, reader, highlight]);
    useEffect(() {
      var current = true;
      // The page draws the highlight a frame or two after the choice, and a
      // page that is still loading takes longer.
      var tries = 30;
      void measure(Duration _) {
        if (!current || !context.mounted) return;
        final found = find();
        if (found.isEmpty && tries-- > 0) {
          WidgetsBinding.instance
            ..addPostFrameCallback(measure)
            ..scheduleFrame();
          return;
        }
        place(found);
      }

      WidgetsBinding.instance
        ..addPostFrameCallback(measure)
        ..scheduleFrame();
      return () => current = false;
    }, [reader, highlight, layoutKey]);

    final at = lines.value;
    if (at == null) return const SizedBox.shrink();
    return CustomSingleChildLayout(
      delegate: _BesideLines(at.first, at.last),
      child: reduceMotion(context)
          ? child
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: context.theme.durations.fast,
              curve: Curves.easeOutCubic,
              builder: (context, t, child) => Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, 6 * (1 - t)),
                  child: child,
                ),
              ),
              child: child,
            ),
    );
  }
}

/// The lines under [root] whose text has the background [highlight], from the
/// top down.
List<Rect> highlightedLines(RenderBox root, Color highlight) {
  final boxes = <Rect>[];
  void visit(RenderObject object) {
    if (object is RenderParagraph && object.hasSize) {
      final text = object.text;
      if (text is TextSpan) {
        var offset = 0;
        for (final span in text.children ?? const <InlineSpan>[]) {
          final end = offset + span.toPlainText().length;
          if (span.style?.backgroundColor == highlight) {
            final toRoot = object.getTransformTo(root);
            boxes.addAll([
              for (final box in object.getBoxesForSelection(
                TextSelection(baseOffset: offset, extentOffset: end),
              ))
                MatrixUtils.transformRect(toRoot, box.toRect()),
            ]);
          }
          offset = end;
        }
      }
    }
    object.visitChildren(visit);
  }

  visit(root);
  final page = Offset.zero & root.size;
  // Neighbouring pages stay built outside the view.
  final shown = boxes.where((box) => box.width > 1 && page.overlaps(box))
      .toList()
    ..sort((a, b) => a.center.dy.compareTo(b.center.dy));
  final lines = <Rect>[];
  for (final box in shown) {
    if (lines.isNotEmpty &&
        (box.center.dy - lines.last.center.dy).abs() < box.height / 2) {
      lines.last = lines.last.expandToInclude(box);
    } else {
      lines.add(box);
    }
  }
  return lines;
}

/// Just above the first line, or below the last one when there is no room.
class _BesideLines extends SingleChildLayoutDelegate {
  const new(this.first, this.last);

  final Rect first;
  final Rect last;

  static const _gap = AppSpacing.sm;
  static const _edge = AppSpacing.sm;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().deflate(const EdgeInsets.all(_edge));

  @override
  Offset getPositionForChild(Size size, Size child) {
    final above = first.top - _gap - child.height;
    final fits = above >= _edge;
    final line = fits ? first : last;
    return Offset(
      (line.center.dx - child.width / 2).clamp(
        _edge,
        math.max(_edge, size.width - child.width - _edge),
      ),
      (fits ? above : last.bottom + _gap).clamp(
        _edge,
        math.max(_edge, size.height - child.height - _edge),
      ),
    );
  }

  @override
  bool shouldRelayout(_BesideLines old) =>
      old.first != first || old.last != last;
}
