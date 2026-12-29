import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/shortcuts/shortcuts.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/page_shell/page_cover.dart';

/// Runs [bindings] while this page is on top.
///
/// Focused buttons and scroll views use some of the same keys, so they are read
/// before the focused control, as the Quran reader does. Text fields, menus and
/// popovers keep their own keys.
class PageKeys extends HookWidget {
  /// Creates [PageKeys].
  const new({required this.bindings, required this.child, super.key});

  /// What each key does.
  final Map<SingleActivator, VoidCallback> bindings;

  /// The page.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final focus = useFocusNode(debugLabel: 'Page');
    final latest = useRef(bindings)..value = bindings;
    // What covers the page closes itself on Escape before the key gets here,
    // so this goes by what was on screen when the key was pressed.
    final onTop = PageCover.isOnTop(context);
    final wasOnTop = useRef(onTop)..value = onTop;

    useEffect(() {
      KeyEventResult handle(KeyEvent event) {
        if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
          return KeyEventResult.ignored;
        }
        if (!wasOnTop.value || ModalRoute.of(context)?.isCurrent == false) {
          return KeyEventResult.ignored;
        }
        final primary = FocusManager.instance.primaryFocus;
        // Focus falls back to a scope above the page after an overlay or the
        // focused control closes. The open page still owns its keys then.
        final unclaimed = primary == null || focus.ancestors.contains(primary);
        // The sidebar and title bar sit outside, and a popover has its own
        // focus scope.
        if (!unclaimed &&
            (!focus.hasFocus || primary.nearestScope != focus.nearestScope)) {
          return KeyEventResult.ignored;
        }
        if (isTextInputFocused()) return KeyEventResult.ignored;
        for (final MapEntry(:key, :value) in latest.value.entries) {
          if (key.accepts(event, HardwareKeyboard.instance)) {
            value();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      }

      FocusManager.instance.addEarlyKeyEventHandler(handle);
      return () => FocusManager.instance.removeEarlyKeyEventHandler(handle);
    }, [focus]);

    return DesktopSelectionFocusAnchor(
      focusNode: focus,
      autofocus: onTop,
      child: child,
    );
  }
}
