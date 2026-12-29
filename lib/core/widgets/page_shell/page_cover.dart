import 'package:material_ui/material_ui.dart';

/// Tells the pages below it whether something in the shell is over them.
class PageCover extends InheritedWidget {
  /// Creates a [PageCover].
  const new({required this.covered, required super.child, super.key});

  /// Whether something in the shell is over the pages.
  final bool covered;

  /// Whether the page around [context] is the one on screen.
  ///
  /// A page asks this before it takes the keyboard, and again when the answer
  /// changes. The page under another one is built too. Flutter lets it take
  /// the keyboard from the page on top, and gives nothing back to a page that
  /// was hidden for a while.
  static bool isOnTop(BuildContext context) =>
      (ModalRoute.isCurrentOf(context) ?? true) &&
      !(context.dependOnInheritedWidgetOfExactType<PageCover>()?.covered ??
          false);

  @override
  bool updateShouldNotify(PageCover oldWidget) => covered != oldWidget.covered;
}
