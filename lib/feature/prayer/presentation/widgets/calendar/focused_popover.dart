import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

/// Focus scope of a popover on a page that has its own keyboard shortcuts.
///
/// Forui's `autofocus` does nothing while the page itself holds the focus, as
/// it does after a mouse click. Escape would then leave the page and not close
/// the popover. [toggle] moves the focus into the popover each time it opens.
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
