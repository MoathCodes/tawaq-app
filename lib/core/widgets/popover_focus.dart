import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

/// Focus scope of a popover, so Escape closes it.
///
/// Forui only hears Escape while the popover or its button has the focus, and a
/// mouse click gives it to neither. Its `autofocus` does nothing while the page
/// itself holds the focus. [toggle] moves the focus into the popover each time
/// it opens.
class PopoverFocusScope extends FocusScopeNode {
  /// Creates a [PopoverFocusScope].
  PopoverFocusScope()
    : super(traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop);

  /// Opens [popover] with the keyboard inside it, or closes it.
  void toggle(FPopoverController popover) {
    unawaited(popover.toggle());
    if (!popover.status.isForwardOrCompleted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context?.mounted ?? false) requestFocus();
    });
  }
}

/// Owns the [PopoverFocusScope] of the popover that [builder] returns.
class PopoverFocus extends StatefulWidget {
  /// Creates a [PopoverFocus].
  const new({required this.builder, super.key});

  /// Builds the popover. Give it the scope as its `focusNode`, and open it with
  /// [PopoverFocusScope.toggle].
  final Widget Function(PopoverFocusScope focus) builder;

  @override
  State<PopoverFocus> createState() => _PopoverFocusState();
}

class _PopoverFocusState extends State<PopoverFocus> {
  final _focus = PopoverFocusScope();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_focus);
}
