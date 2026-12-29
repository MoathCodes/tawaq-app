import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

/// Focus scope of a popover, so Escape closes it.
///
/// Forui only hears Escape while the popover or its button has the focus, and a
/// mouse click gives it to neither. Its `autofocus` does nothing while the page
/// itself holds the focus. [toggle] moves the focus into the popover each time
/// it opens.
///
/// It is also the popover's `groupId`, so that [PopoverFocus] can tell a click
/// on it from a click outside.
class PopoverFocusScope extends FocusScopeNode {
  /// Creates a [PopoverFocusScope].
  PopoverFocusScope()
    : super(traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop);

  final _open = ValueNotifier(false);

  /// Opens [popover] with the keyboard inside it, or closes it.
  void toggle(FPopoverController popover) {
    unawaited(popover.toggle());
    if (!popover.status.isForwardOrCompleted) return;
    _open.value = true;
    void closed() {
      if (popover.status.isForwardOrCompleted) return;
      popover.removeListener(closed);
      _open.value = false;
    }

    popover.addListener(closed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context?.mounted ?? false) requestFocus();
    });
  }
}

/// Owns the [PopoverFocusScope] of the popover that [builder] returns.
///
/// While that popover is open, a click outside only closes it. Forui would let
/// the same click press what lies under the pointer as well.
class PopoverFocus extends StatefulWidget {
  /// Creates a [PopoverFocus].
  const new({required this.builder, super.key});

  /// Builds the popover. Give it the scope as its `focusNode` and its `groupId`,
  /// and open it with [PopoverFocusScope.toggle].
  final Widget Function(PopoverFocusScope focus) builder;

  @override
  State<PopoverFocus> createState() => _PopoverFocusState();
}

class _PopoverFocusState extends State<PopoverFocus> {
  final _focus = PopoverFocusScope();

  @override
  void dispose() {
    _focus.dispose();
    _focus._open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _focus._open,
    builder: (context, open, child) => TapRegion(
      groupId: _focus,
      enabled: open,
      consumeOutsideTaps: true,
      child: child,
    ),
    child: widget.builder(_focus),
  );
}
