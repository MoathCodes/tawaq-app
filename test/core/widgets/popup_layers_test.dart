import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/text_menu.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

/// A page under a title bar, as in the app: the page has its own layer.
Widget _window({
  required Widget page,
  Locale locale = const Locale('en'),
  VoidCallback? onEscape,
}) => FTheme(
  data: buildAppTheme(
    palette: AppPalette.manuscript,
    themeMode: ThemeMode.light,
    touch: false,
    textScale: 1,
  ),
  child: MaterialApp(
    locale: locale,
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): ?onEscape},
      child: Column(
        children: [
          const SizedBox(height: 52),
          Expanded(
            child: Navigator(
              onGenerateRoute: (_) =>
                  PageRouteBuilder<void>(pageBuilder: (_, _, _) => page),
            ),
          ),
        ],
      ),
    ),
  ),
);

void _ignore() {}

void main() {
  testWidgets('a tip over the top of the page is above the title bar', (
    tester,
  ) async {
    await tester.pumpWidget(
      _window(
        page: Align(
          alignment: Alignment.topCenter,
          child: AppTooltip(
            tipBuilder: (_, _) => const Text('Back'),
            child: const SizedBox.square(
              key: ValueKey('button'),
              dimension: 40,
            ),
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byKey(const ValueKey('button'))));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // Over the title bar, and in the window's layer rather than the page's.
    expect(tester.getRect(find.text('Back')).bottom, lessThan(52));
    final layer = tester.renderObject(find.byType(Navigator).last);
    for (
      var node = tester.renderObject(find.text('Back')).parent;
      node != null;
      node = node.parent
    ) {
      expect(node, isNot(same(layer)));
    }
    await mouse.removePointer();
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  for (final language in ['en', 'ar']) {
    testWidgets('right-clicking text opens the app menu ($language)', (
      tester,
    ) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      var pageEscapes = 0;
      await tester.pumpWidget(
        _window(
          locale: Locale(language),
          onEscape: () => pageEscapes++,
          page: const Center(
            child: DesktopSelectionArea(child: Text('reading')),
          ),
        ),
      );
      final menu = find.byType(TextMenu);
      final at = tester.getCenter(find.text('reading'));
      Future<void> open() async {
        final text = tester.getRect(find.text('reading'));
        await tester.dragFrom(
          text.centerLeft + const Offset(1, 0),
          Offset(text.width - 2, 0),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        await tester.tapAt(
          at,
          buttons: kSecondaryButton,
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        expect(menu, findsOneWidget);
      }

      await open();
      final group = tester.getRect(find.byType(FItemGroup));
      expect(
        language == 'ar' ? group.right : group.left,
        moreOrLessEquals(at.dx, epsilon: 1),
      );

      // Escape closes the menu, and the page does not hear it.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(menu, findsNothing);
      expect(pageEscapes, 0);

      await open();
      await tester.tapAt(const Offset(5, 590), kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      expect(menu, findsNothing);

      await open();
      await tester.tap(
        find.byIcon(FLucideIcons.copy),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(copied, ['reading']);
      expect(menu, findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  }

  testWidgets('right-clicking a control opens no text menu', (tester) async {
    await tester.pumpWidget(
      _window(
        page: DesktopSelectionArea(
          child: Column(
            children: [
              const Text('reading'),
              const NonSelectable(child: Text('control')),
              const OwnContextMenu(child: Text('card with a menu')),
              FButton(onPress: _ignore, child: Text('button')),
            ],
          ),
        ),
      ),
    );
    Future<void> rightClick(String text) async {
      await tester.tap(
        find.text(text),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
    }

    await rightClick('reading');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    for (final control in ['control', 'card with a menu', 'button']) {
      await rightClick(control);
      expect(find.byType(TextMenu), findsNothing, reason: control);
    }
    // Nothing is left open that the next click would have to close first.
    await rightClick('reading');
    expect(find.byType(TextMenu), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  testWidgets('a text field pastes and selects from the app menu', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => switch (call.method) {
        'Clipboard.getData' => {'text': 'pasted'},
        'Clipboard.hasStrings' => {'value': true},
        _ => null,
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final text = TextEditingController();
    addTearDown(text.dispose);
    await tester.pumpWidget(
      _window(
        page: Center(
          child: FTextField(
            contextMenuBuilder: TextMenu.field,
            control: .managed(controller: text),
          ),
        ),
      ),
    );
    Future<void> choose(IconData icon) async {
      await tester.tapAt(
        tester.getCenter(find.byType(EditableText)),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(icon), kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
    }

    await choose(FLucideIcons.clipboardPaste);
    expect(text.text, 'pasted');
    await choose(FLucideIcons.textSelect);
    expect(text.selection.textInside(text.text), 'pasted');
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
}
