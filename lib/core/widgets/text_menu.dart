import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// The right-click menu of selected text and text fields, drawn like the app's
/// other menus.
///
/// Give [TextMenu.field] to a text field and [TextMenu.reading] to a selection
/// area as their `contextMenuBuilder`.
class TextMenu extends StatefulWidget {
  const new _({required this.at, required this.items, required this.onHide});

  /// Menu of a text field.
  static Widget field(BuildContext context, EditableTextState field) =>
      TextMenu._(
        at: field.contextMenuAnchors.primaryAnchor,
        items: field.contextMenuButtonItems,
        onHide: field.hideToolbar,
      );

  /// Menu of selectable reading text.
  static Widget reading(BuildContext context, SelectableRegionState region) =>
      TextMenu._(
        at: region.contextMenuAnchors.primaryAnchor,
        items: region.contextMenuButtonItems,
        onHide: region.hideToolbar,
      );

  static int _shown = 0;

  /// Whether a text menu is on screen, so that Escape is its key.
  ///
  /// Flutter gives an early key to every early handler, also when one of them
  /// has handled it. A handler that takes Escape early has to ask.
  static bool get isOpen => _shown > 0;

  /// Where the pointer was pressed, in the window.
  final Offset at;

  /// What can be done with the text now.
  final List<ContextMenuButtonItem> items;

  /// Closes the menu.
  final VoidCallback onHide;

  @override
  State<TextMenu> createState() => _TextMenuState();
}

class _TextMenuState extends State<TextMenu> {
  @override
  void initState() {
    super.initState();
    TextMenu._shown++;
    // The text keeps the focus, or its selection would be lost. So Escape is
    // caught here, before the page takes it as "go back".
    FocusManager.instance.addEarlyKeyEventHandler(_closeOnEscape);
  }

  @override
  void dispose() {
    TextMenu._shown--;
    FocusManager.instance.removeEarlyKeyEventHandler(_closeOnEscape);
    super.dispose();
  }

  KeyEventResult _closeOnEscape(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    widget.onHide();
    return KeyEventResult.handled;
  }

  static IconData? _icon(ContextMenuButtonType type) => switch (type) {
    ContextMenuButtonType.cut => FLucideIcons.scissors,
    ContextMenuButtonType.copy => FLucideIcons.copy,
    ContextMenuButtonType.paste => FLucideIcons.clipboardPaste,
    ContextMenuButtonType.selectAll => FLucideIcons.textSelect,
    ContextMenuButtonType.delete => FLucideIcons.trash2,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final style = context.theme.popoverMenuStyle;
    return CustomSingleChildLayout(
      delegate: _TextMenuLayout(
        at: widget.at,
        direction: Directionality.of(context),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: style.minWidth,
          maxWidth: style.maxWidth,
        ),
        // The text hears clicks on itself only, so a click anywhere else on the
        // page would leave the menu open.
        child: TapRegion(
          onTapOutside: (_) => widget.onHide(),
          child: Container(
            decoration: style.decoration,
            clipBehavior: Clip.antiAlias,
            child: FItemGroup(
              style: style.itemGroupStyle,
              intrinsicWidth: true,
              children: [
                for (final item in widget.items)
                  .item(
                    prefix: switch (_icon(item.type)) {
                      final icon? => Icon(icon),
                      null => null,
                    },
                    title: Text(
                      AdaptiveTextSelectionToolbar.getButtonLabel(
                        context,
                        item,
                      ),
                    ),
                    onPress: item.onPressed,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the menu at the pointer, towards the end of the line, and keeps it
/// inside the window.
class _TextMenuLayout extends SingleChildLayoutDelegate {
  const new({required this.at, required this.direction});

  static const _margin = 8.0;

  final Offset at;
  final TextDirection direction;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().deflate(const EdgeInsets.all(_margin));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final left = direction == TextDirection.rtl
        ? at.dx - childSize.width
        : at.dx;
    final top = at.dy + childSize.height + _margin <= size.height
        ? at.dy
        : at.dy - childSize.height;
    return Offset(
      left.clamp(_margin, size.width - childSize.width - _margin),
      top.clamp(_margin, size.height - childSize.height - _margin),
    );
  }

  @override
  bool shouldRelayout(_TextMenuLayout old) =>
      old.at != at || old.direction != direction;
}
