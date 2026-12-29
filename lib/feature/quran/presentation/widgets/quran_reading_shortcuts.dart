import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/shortcuts/shortcuts.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/page_shell/focus_mode_provider.dart';
import 'package:tawaq/core/widgets/text_menu.dart';
import 'package:tawaq/feature/quran/presentation/hooks/quran_ayah_selection.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/bookmark_actions.dart';

final _arrows = {
  LogicalKeyboardKey.arrowLeft,
  LogicalKeyboardKey.arrowRight,
  LogicalKeyboardKey.arrowUp,
  LogicalKeyboardKey.arrowDown,
};

/// Turns one page, or one spread when two pages are shown. A positive [delta]
/// goes forward.
///
/// The pages change at once. The book turns the leaf over them.
void turnMushafPage(MushafReaderController controller, int delta) =>
    unawaited(delta > 0 ? controller.nextPage() : controller.previousPage());

/// One reading scope for the header, Mushaf, and study pane. Editable fields
/// and separate dialog/popover focus scopes keep their own keyboard behavior.
class QuranReadingShortcuts extends HookConsumerWidget {
  const new({required this.child, this.onEscape, this.onContents, super.key});

  final Widget child;

  /// Closes what floats over the reader while the reader keeps the keyboard.
  final VoidCallback? onEscape;

  /// Opens or closes the contents, on the bookmarks.
  final VoidCallback? onContents;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(quranMushafControllerProvider);
    final selecting = useRef(false);
    final focus = useFocusNode(debugLabel: 'Quran reading');
    final escape = useRef(onEscape)..value = onEscape;
    final contents = useRef(onContents)..value = onContents;

    // The player and the listening view close themselves on Escape before the
    // key gets here, so this goes by what was on screen when it was pressed.
    final player = ref.watch(recitationDrawerProvider);
    final listening = ref.watch(listeningViewProvider);
    final covered = useRef(false)..value = player || listening;

    void movePage(int delta) => turnMushafPage(controller, delta);

    Future<void> moveAyah(int delta) async {
      if (selecting.value) return;
      selecting.value = true;
      try {
        await navigateStudyAyah(ref: ref, delta: delta);
      } on Object {
        if (context.mounted) {
          showFToast(
            context: context,
            variant: .destructive,
            title: Text(context.l10n.studySelectionLoadFailed),
          );
        }
      } finally {
        selecting.value = false;
      }
    }

    useEffect(() {
      final handlers = <ShortcutDef, VoidCallback>{
        AppShortcut.quranPageNext: () => movePage(1),
        AppShortcut.quranPagePrev: () => movePage(-1),
        AppShortcut.quranAyahNext: () => unawaited(moveAyah(1)),
        AppShortcut.quranAyahPrev: () => unawaited(moveAyah(-1)),
        AppShortcut.quranBookmark: () =>
            unawaited(toggleReadingBookmark(context, ref)),
        AppShortcut.quranLibrary: () => contents.value?.call(),
        AppShortcut.quranFocusMode: ref.read(focusModeProvider.notifier).toggle,
      };
      KeyEventResult handle(KeyEvent event) {
        if ((event is! KeyDownEvent && event is! KeyRepeatEvent) ||
            ModalRoute.of(context)?.isCurrent == false ||
            covered.value) {
          return KeyEventResult.ignored;
        }
        final primary = FocusManager.instance.primaryFocus;
        // Desktop focus can fall back to the root after traversal or an
        // overlay closes, and to the route after a search result is chosen.
        // This current route still owns the reading keys.
        final nothingFocused =
            primary == FocusManager.instance.rootScope ||
            primary == focus.enclosingScope;
        if (!focus.hasFocus && !nothingFocused) return KeyEventResult.ignored;
        // Portal controls have their own scope and arrow-key navigation. A menu
        // that has just opened holds the focus on that scope itself.
        if (!nothingFocused && primary?.nearestScope != focus.enclosingScope) {
          return KeyEventResult.ignored;
        }
        final editable = primary?.context
            ?.findAncestorWidgetOfExactType<EditableText>();
        if (editable != null && !editable.readOnly) {
          return KeyEventResult.ignored;
        }
        if (event.logicalKey == LogicalKeyboardKey.escape) {
          final close = escape.value;
          if (close == null || TextMenu.isOpen) return KeyEventResult.ignored;
          close();
          return KeyEventResult.handled;
        }
        // A focused button is pressed with the space bar.
        if (event.logicalKey == LogicalKeyboardKey.space &&
            primary?.context != null &&
            Actions.maybeFind<ActivateIntent>(primary!.context!) != null) {
          return KeyEventResult.ignored;
        }
        // The page slider moves with the arrow keys itself.
        if (_arrows.contains(event.logicalKey) &&
            primary?.context?.findAncestorWidgetOfExactType<FSlider>() !=
                null) {
          return KeyEventResult.ignored;
        }
        for (final entry in handlers.entries) {
          if (entry.key.activators.any(
            (key) => key.accepts(event, HardwareKeyboard.instance),
          )) {
            entry.value();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      }

      // Read-only selectable prose and focused buttons otherwise consume these
      // keys before a parent shortcut sees them. Limit early handling to this
      // mounted route and its reading scope, never to the whole application.
      FocusManager.instance.addEarlyKeyEventHandler(handle);
      return () => FocusManager.instance.removeEarlyKeyEventHandler(handle);
    }, [controller, focus]);

    return DesktopSelectionFocusAnchor(
      focusNode: focus,
      autofocus: true,
      child: child,
    );
  }
}
