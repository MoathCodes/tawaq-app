import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/theme/theme.dart';

/// One option of a [SegmentedChoice].
class SegmentedOption<T> {
  /// Creates an option.
  const new({required this.value, required this.label, this.icon});

  /// Value reported when this option is picked.
  final T value;

  /// Visible and announced name.
  final String label;

  /// Optional leading icon.
  final IconData? icon;
}

/// A few short choices on one track, with exactly one selected.
///
/// The app's only tab bar: tabs of a page, views of a panel and options of a
/// setting all look and move the same. No label is ever cut: the choices share
/// the width, and go onto a second row when they do not fit in one.
class SegmentedChoice<T> extends StatelessWidget {
  /// Creates a segmented choice.
  const new({
    required this.options,
    required this.value,
    required this.onChange,
    this.shrink = false,
    super.key,
  });

  /// Choices in display order.
  final List<SegmentedOption<T>> options;

  /// Selected value, or null while it is loading.
  final T? value;

  /// Called with a newly picked value. Null disables the control.
  final ValueChanged<T>? onChange;

  /// Whether the track is only as wide as its labels need.
  final bool shrink;

  static const _padding = 3.0;
  static const _gap = AppSpacing.sm;
  static const _iconSize = 16.0;

  static TextStyle _style(BuildContext context) => context
      .theme
      .typography
      .body
      .sm
      .copyWith(height: 1.2, fontWeight: FontWeight.w600);

  /// The width each of [labels] needs, and the height of one row.
  static (List<double>, double) _measure(
    BuildContext context,
    Iterable<String> labels, {
    bool icons = false,
  }) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    final widths = <double>[];
    var height = 0.0;
    for (final label in labels) {
      painter
        ..text = TextSpan(text: label, style: _style(context))
        ..layout();
      widths.add(
        painter.width.ceilToDouble() +
            _gap * 2 +
            (icons ? _iconSize + _gap : 0),
      );
      height = math.max(height, painter.height);
    }
    painter.dispose();
    return (widths, math.max(30, height.ceilToDouble() + 12));
  }

  /// Narrowest track that keeps [labels] in one row of equal parts.
  static double oneRowWidth(BuildContext context, Iterable<String> labels) {
    final (widths, _) = _measure(context, labels);
    return widths.reduce(math.max) * widths.length + _padding * 2;
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.tabBar,
      child: Opacity(
        opacity: onChange == null ? 0.55 : 1,
        child: DecoratedBox(
          decoration: theme.tabsStyle.decoration,
          child: Padding(
            padding: const EdgeInsets.all(_padding),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final (needs, rowHeight) = _measure(context, [
                  for (final option in options) option.label,
                ], icons: options.any((option) => option.icon != null));
                final widest = needs.reduce(math.max);
                final natural = widest * needs.length + _gap * 2 * needs.length;
                final width = shrink || !constraints.hasBoundedWidth
                    ? math.min(natural, constraints.maxWidth)
                    : constraints.maxWidth;
                final slots = _slots(needs, widest, width, rowHeight);
                final selected = options.indexWhere((o) => o.value == value);
                return SizedBox(
                  width: width,
                  height: slots.last.bottom,
                  child: Stack(
                    children: [
                      if (selected >= 0)
                        AnimatedPositionedDirectional(
                          duration: reduceMotion(context)
                              ? Duration.zero
                              : theme.durations.normal,
                          curve: Curves.easeOutCubic,
                          start: slots[selected].left,
                          top: slots[selected].top,
                          width: slots[selected].width,
                          height: slots[selected].height,
                          child: DecoratedBox(
                            decoration: theme.tabsStyle.indicatorDecoration,
                          ),
                        ),
                      for (final (i, option) in options.indexed)
                        PositionedDirectional(
                          start: slots[i].left,
                          top: slots[i].top,
                          width: slots[i].width,
                          height: slots[i].height,
                          child: _Segment(
                            label: option.label,
                            icon: option.icon,
                            selected: i == selected,
                            // The chosen one keeps its press, or it would lose
                            // the keyboard and read as switched off.
                            onPress: onChange == null
                                ? null
                                : () {
                                    if (i != selected) onChange!(option.value);
                                  },
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Where each choice stands: equal parts of one row, else parts that follow
  /// the labels, else equal parts of several rows.
  static List<Rect> _slots(
    List<double> needs,
    double widest,
    double width,
    double height,
  ) {
    final count = needs.length;
    final sum = needs.reduce((a, b) => a + b);
    if (widest * count <= width) {
      final part = width / count;
      return [
        for (var i = 0; i < count; i++)
          Rect.fromLTWH(part * i, 0, part, height),
      ];
    }
    if (sum <= width) {
      final slack = (width - sum) / count;
      var start = 0.0;
      return [
        for (final need in needs)
          Rect.fromLTWH(
            (start += need + slack) - need - slack,
            0,
            need + slack,
            height,
          ),
      ];
    }
    final most = (width / widest).floor().clamp(1, count);
    final rows = (count / most).ceil();
    final columns = (count / rows).ceil();
    return [
      for (var i = 0; i < count; i++)
        () {
          final row = i ~/ columns;
          final inRow = math.min(columns, count - row * columns);
          final part = width / inRow;
          return Rect.fromLTWH(
            part * (i % columns),
            row * height,
            part,
            height,
          );
        }(),
    ];
  }
}

class _Segment extends StatelessWidget {
  const new({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onPress,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    return FTappable.static(
      selected: selected,
      semanticsLabel: label,
      semanticsRole: SemanticsRole.tab,
      excludeSemantics: true,
      onPress: onPress,
      builder: (context, states, _) {
        final hovered = states.contains(FTappableVariant.hovered);
        final ink = selected || hovered
            ? colors.foreground
            : colors.mutedForeground;
        return FFocusedOutline(
          focused: states.contains(FTappableVariant.primaryFocused),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: NonSelectable(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: SegmentedChoice._gap,
                children: [
                  if (icon != null)
                    Icon(
                      icon,
                      size: SegmentedChoice._iconSize,
                      color: selected ? colors.primary : ink,
                    ),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SegmentedChoice._style(context).copyWith(
                        color: ink,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
