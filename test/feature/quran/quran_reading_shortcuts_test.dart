// Independent controller fixtures do not read persisted user settings.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/text_menu.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_reading_shortcuts.dart';

class _Controller extends Mock implements MushafReaderController {}

class _Selection extends QuranSelectedAyahId {
  @override
  int? build() => 10;
}

Ayah _ayah(int id) => Ayah(
  ayahId: id,
  juz: 1,
  page: 1,
  surahNumber: 2,
  numberInSurah: id,
  text: '',
  textPlain: 'Fixture $id',
);

void main() {
  late _Controller controller;
  late ProviderContainer container;
  setUp(() {
    controller = _Controller();
    when(() => controller.nextPage()).thenAnswer((_) async {});
    when(() => controller.previousPage()).thenAnswer((_) async {});
    when(controller.selectNextAyah).thenAnswer((_) async => _ayah(11));
    when(controller.selectPreviousAyah).thenAnswer((_) async => _ayah(10));
    container = ProviderContainer(
      overrides: [
        quranMushafControllerProvider.overrideWithValue(controller),
        quranSelectedAyahIdProvider.overrideWith(_Selection.new),
      ],
    );
  });
  tearDown(() => container.dispose());
  Widget host(Widget child, {VoidCallback? onEscape}) =>
      UncontrolledProviderScope(
        container: container,
        // Around the whole app, as menus stand above its pages.
        child: FTheme(
          data: buildAppTheme(
            palette: AppPalette.neutral,
            themeMode: ThemeMode.light,
            touch: false,
            textScale: 1,
          ),
          child: MaterialApp(
            home: Scaffold(
              body: DesktopSelectionArea(
                child: QuranReadingShortcuts(onEscape: onEscape, child: child),
              ),
            ),
          ),
        ),
      );

  testWidgets('arrows turn the page and Space presses the focused button', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    var activated = 0;
    await tester.pumpWidget(
      host(
        TextButton(
          focusNode: focus,
          onPressed: () => activated++,
          child: const Text('Fixture action'),
        ),
      ),
    );
    await tester.pump();
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    verify(() => controller.nextPage()).called(1);
    verify(() => controller.previousPage()).called(1);
    expect(activated, 1);
    focus.unfocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    verify(() => controller.nextPage()).called(1);
  });
  testWidgets('root focus fallback keeps current reader navigation available', (
    tester,
  ) async {
    await tester.pumpWidget(host(const SizedBox()));
    await tester.pump();
    FocusManager.instance.rootScope.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    verify(() => controller.nextPage()).called(1);
  });
  testWidgets('choosing a search result gives the keys back', (tester) async {
    final search = FocusNode();
    addTearDown(search.dispose);
    await tester.pumpWidget(host(TextField(focusNode: search)));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    verifyNever(() => controller.nextPage());
    // What the search box does once the result is open.
    search.unfocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    verify(() => controller.nextPage()).called(1);
  });
  testWidgets('Escape closes what floats over the reader', (tester) async {
    var closed = 0;
    await tester.pumpWidget(host(const SizedBox(), onEscape: () => closed++));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(closed, 1);

    // Nothing is open: Escape stays free for others.
    await tester.pumpWidget(host(const SizedBox()));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(closed, 1);
  });
  testWidgets('Escape closes only the menu that is open over the reader', (
    tester,
  ) async {
    var closed = 0;
    final menu = FocusScopeNode();
    addTearDown(menu.dispose);
    await tester.pumpWidget(
      host(
        FocusScope(node: menu, child: const SizedBox()),
        onEscape: () => closed++,
      ),
    );
    // A menu that has just opened holds the focus on its scope.
    menu.requestFocus();
    await tester.pump();
    expect(FocusManager.instance.primaryFocus, menu);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(closed, 0);
  });
  testWidgets('Escape closes the menu of selected text before the ayah', (
    tester,
  ) async {
    var closed = 0;
    await tester.pumpWidget(
      host(
        const Center(
          child: ScopedSelectableText(
            'Fixture prose',
            style: TextStyle(fontSize: 20),
          ),
        ),
        onEscape: () => closed++,
      ),
    );
    final prose = tester.getRect(find.text('Fixture prose'));
    await tester.dragFrom(
      prose.centerLeft + const Offset(1, 0),
      Offset(prose.width - 2, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tapAt(
      prose.center,
      buttons: kSecondaryButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(find.byType(TextMenu), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(TextMenu), findsNothing);
    expect(closed, 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(closed, 1);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  testWidgets('readonly prose keeps Up and Down for ayah selection', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const ScopedSelectableText(
          'Fixture prose',
          style: TextStyle(fontSize: 20),
        ),
      ),
    );
    await tester.tap(find.text('Fixture prose'));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(container.read(quranSelectedAyahIdProvider), 11);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(container.read(quranSelectedAyahIdProvider), 10);
  });
  testWidgets('editable search and portal focus scopes keep their own keys', (
    tester,
  ) async {
    final text = TextEditingController(text: 'Fixture');
    addTearDown(text.dispose);
    await tester.pumpWidget(host(TextField(controller: text)));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    verifyNever(() => controller.nextPage());
    verifyNever(controller.selectNextAyah);
    await tester.enterText(find.byType(TextField), 'Fixture search');
    expect(text.text, 'Fixture search');
    final portalFocus = FocusNode();
    addTearDown(portalFocus.dispose);
    await tester.pumpWidget(
      host(
        FocusScope(
          child: Focus(
            focusNode: portalFocus,
            child: const Text('Fixture portal'),
          ),
        ),
      ),
    );
    portalFocus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    verifyNever(() => controller.nextPage());
  });
  testWidgets('drawer pauses reading shortcuts and disposal removes handler', (
    tester,
  ) async {
    await tester.pumpWidget(host(const SizedBox()));
    await tester.pump();
    container.read(recitationDrawerProvider.notifier).open();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    verifyNever(() => controller.nextPage());
    container.read(recitationDrawerProvider.notifier).close();
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    verifyNever(() => controller.nextPage());
    expect(tester.takeException(), isNull);
  });
  testWidgets('the Escape that closes the player or the listening view stops '
      'there', (tester) async {
    var closed = 0;
    await tester.pumpWidget(host(const SizedBox(), onEscape: () => closed++));
    RecitationDrawer drawer() =>
        container.read(recitationDrawerProvider.notifier);
    ListeningView listening() => container.read(listeningViewProvider.notifier);
    // Both close themselves before the page hears the key.
    bool closeFirst(KeyEvent event) {
      drawer().close();
      listening().close();
      return true;
    }

    HardwareKeyboard.instance.addHandler(closeFirst);
    addTearDown(() => HardwareKeyboard.instance.removeHandler(closeFirst));
    for (final open in [drawer().open, listening().open]) {
      open();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(closed, 0);
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(closed, 1);
  });
  testWidgets('late ayah load cannot overwrite a newer selection', (
    tester,
  ) async {
    final gate = Completer<Ayah>();
    when(controller.selectNextAyah).thenAnswer((_) => gate.future);
    await tester.pumpWidget(host(const SizedBox()));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    container.read(quranSelectedAyahIdProvider.notifier).select(20);
    gate.complete(_ayah(11));
    await tester.pump();
    expect(container.read(quranSelectedAyahIdProvider), 20);
  });
}
