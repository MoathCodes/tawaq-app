import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:tawaq/theme/spacing.dart';

/// Width of the column every reading and settings page keeps to.
///
/// Pages that spread cards or a calendar over the window use all of it.
const double kPageWidth = 960;

/// Widest a page that spreads over the window gets.
const double kWidePageWidth = 1320;

/// Space on each side of the page's column in a window of [width].
///
/// For slivers, which a [PageColumn] cannot hold.
double pageGutter(double width) =>
    math.max(AppSpacing.lg, (width - kPageWidth) / 2);

/// Centres [child] in the page's column.
///
/// The rows of a list each take one, so the list itself spans the window and
/// scrolls from its margins too.
class PageColumn extends StatelessWidget {
  /// Creates a [PageColumn].
  const new({required this.child, this.width = kPageWidth, super.key});

  /// Content of the column.
  final Widget child;

  /// Widest the content gets.
  final double width;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width + AppSpacing.lg * 2),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}
