import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
// Only the platform interface can redirect the Downloads folder in a test.
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/core/share_card/share_card_drag.dart';
import 'package:tawaq/core/share_card/share_card_look.dart';
import 'package:tawaq/core/share_card/share_card_preview.dart';
import 'package:tawaq/core/share_card/share_card_window.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/l10n/app_localizations.dart';

import 'share_window_app.dart';

class _Downloads extends PathProviderPlatform {
  _Downloads(this.path);
  final String path;

  @override
  Future<String?> getDownloadsPath() async => path;
}

ShareCardContent _content(int words) => ShareCardContent(
  name: 'Fixture',
  blocks: [
    ShareBlock(
      id: 'text',
      role: ShareTextRole.hero,
      runs: [ShareRun(List.filled(words, 'نصٌّ تجريبيٌّ.').join(' '))],
    ),
  ],
  source: const [ShareSourceLine('Fixture book')],
);

void _open(
  BuildContext context,
  ShareCardContent? content, {
  ShareProblem? problem,
  bool loading = false,
  String? plainText,
}) => showAppDialog<void>(
  context: context,
  builder: (_) => ShareCardWindow(
    title: 'Fixture window',
    fileName: 'Fixture',
    content: content,
    loading: loading,
    plainText: plainText,
    problem: problem,
  ),
);

/// Sends saved files to a folder of their own, and keeps the drag plugin, which
/// a test does not have, from answering.
Directory _downloads() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('dev.irondash.engine_context'),
        (_) => Completer<Object?>().future,
      );
  final oldPaths = PathProviderPlatform.instance;
  final folder = Directory.systemTemp.createTempSync('share-window-');
  PathProviderPlatform.instance = _Downloads(folder.path);
  addTearDown(() {
    PathProviderPlatform.instance = oldPaths;
    folder.deleteSync(recursive: true);
  });
  return folder;
}

int _shownPage(WidgetTester tester) =>
    tester.widget<ShareCardPreview>(find.byType(ShareCardPreview)).index;

void main() {
  setUpAll(loadShareFonts);
  final l10n = lookupAppLocalizations(const Locale('en'));

  for (final (name, size) in [
    ('a desktop', const Size(1440, 900)),
    ('a tablet', const Size(800, 1000)),
    ('a phone', const Size(390, 844)),
  ]) {
    testWidgets('closes every way and opens again on $name', (tester) async {
      useWindow(tester, size);
      final content = _content(4);
      await tester.pumpWidget(
        shareWindowApp((context) => _open(context, content)),
      );
      final ways = <String, Future<void> Function()>{
        'the X': () => tester.tap(find.bySemanticsLabel(l10n.close).last),
        'a click outside': () => tester.tapAt(const Offset(3, 3)),
        'Escape': () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        'Back': () => tester.binding.handlePopRoute(),
      };
      for (final MapEntry(key: way, value: close) in ways.entries) {
        await openShareWindow(tester);
        expect(find.byType(ShareCardPreview), findsOneWidget, reason: way);
        expect(find.text(l10n.shareCopyImage).hitTestable(), findsOneWidget);
        await close();
        await tester.pumpAndSettle();
        expect(find.byType(ShareCardWindow), findsNothing, reason: way);
        expect(tester.takeException(), isNull, reason: way);
      }
    });
  }

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('the arrow keys turn the cards in $locale', (tester) async {
      useWindow(tester, const Size(1440, 900));
      final content = _content(400);
      await tester.pumpWidget(
        shareWindowApp((context) => _open(context, content), locale: locale),
      );
      await openShareWindow(tester);
      expect(shownSet(tester).pages.length, greaterThan(2));
      final (on, back) = locale.languageCode == 'ar'
          ? (LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.arrowRight)
          : (LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(on);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(on);
      await tester.pumpAndSettle();
      expect(_shownPage(tester), 2);
      await tester.sendKeyEvent(back);
      await tester.pumpAndSettle();
      expect(_shownPage(tester), 1);
    });

    testWidgets('fits a small window with large text in $locale', (
      tester,
    ) async {
      useWindow(tester, const Size(360, 640));
      final content = _content(400);
      await tester.pumpWidget(
        shareWindowApp(
          (context) => _open(context, content),
          locale: locale,
          textScale: 1.6,
          mode: ThemeMode.dark,
        ),
      );
      await openShareWindow(tester);
      expect(find.byType(ShareCardPreview), findsOneWidget);
    });
  }

  testWidgets('a picked look stays for the next window', (tester) async {
    useWindow(tester, const Size(1440, 900));
    final content = _content(4);
    await tester.pumpWidget(
      shareWindowApp((context) => _open(context, content)),
    );
    await openShareWindow(tester);
    expect(shownSet(tester).colors.look, ShareCardLook.paper);
    await tester.tap(find.bySemanticsLabel(l10n.shareLookDusk));
    await tester.pumpAndSettle();
    expect(shownSet(tester).colors.look, ShareCardLook.dusk);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await openShareWindow(tester);
    expect(shownSet(tester).colors.look, ShareCardLook.dusk);
  });

  testWidgets('nothing can be shared while there is a problem', (tester) async {
    useWindow(tester, const Size(1440, 900));
    var retried = 0;
    await tester.pumpWidget(
      shareWindowApp(
        (context) => _open(
          context,
          null,
          problem: ShareProblem('Fixture problem', () => retried++),
        ),
      ),
    );
    await openShareWindow(tester);
    expect(find.text('Fixture problem'), findsOneWidget);
    for (final label in [
      l10n.shareCopyImage,
      l10n.shareSaveImage,
      l10n.menuCopyText,
    ]) {
      expect(shareButton(tester, label).onPress, isNull);
    }
    await tester.tap(find.text(l10n.retryAction));
    await tester.pumpAndSettle();
    expect(retried, 1);
  });

  testWidgets('a card about to be replaced can be seen, not shared', (
    tester,
  ) async {
    useWindow(tester, const Size(1440, 900));
    await tester.pumpWidget(
      shareWindowApp((context) => _open(context, _content(3), loading: true)),
    );
    await openShareWindow(tester);
    expect(find.byType(ShareCardPreview), findsOneWidget);
    expect(
      tester.widget<ShareCardDrag>(find.byType(ShareCardDrag)).png,
      isNull,
    );
    for (final label in [
      l10n.shareCopyImage,
      l10n.shareSaveImage,
      l10n.fortressSavePdf,
      l10n.menuCopyText,
    ]) {
      expect(shareButton(tester, label).onPress, isNull);
    }
  });

  testWidgets('a text of its own can be copied without a card', (tester) async {
    useWindow(tester, const Size(1440, 900));
    await tester.pumpWidget(
      shareWindowApp(
        (context) => _open(
          context,
          null,
          plainText: 'Fixture text',
          problem: ShareProblem('Fixture problem', () {}),
        ),
      ),
    );
    await openShareWindow(tester);
    expect(shareButton(tester, l10n.menuCopyText).onPress, isNotNull);
    expect(shareButton(tester, l10n.shareCopyImage).onPress, isNull);
  });

  testWidgets('saved images cannot be dragged once the choice changes', (
    tester,
  ) async {
    useWindow(tester, const Size(1440, 900));
    final folder = _downloads();
    final loading = ValueNotifier(false);
    addTearDown(loading.dispose);
    final content = _content(125);
    await tester.pumpWidget(
      shareWindowApp((context) {
        showAppDialog<void>(
          context: context,
          builder: (_) => ValueListenableBuilder<bool>(
            valueListenable: loading,
            builder: (_, loading, _) => ShareCardWindow(
              title: 'Share',
              content: content,
              fileName: 'Old range',
              loading: loading,
            ),
          ),
        );
      }),
    );
    await openShareWindow(tester);
    final count = shownSet(tester).pages.length;
    expect(count, greaterThan(1));
    await tester.runAsync(() async {
      await tester.tap(find.text(l10n.shareSaveImages(count)));
      for (
        var i = 0;
        i < 100 && !Directory('${folder.path}/Old range').existsSync();
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pumpAndSettle();
    final finder = find.byType(ShareFilesDrag);
    expect(finder, findsOneWidget);
    expect(tester.widget<ShareFilesDrag>(finder).files, hasLength(count));
    loading.value = true;
    await tester.pump();
    expect(shareButton(tester, l10n.shareSaveImages(count)).onPress, isNull);
    expect(finder, findsNothing);
  });

  testWidgets('a save can be cancelled after the choice changes to one card', (
    tester,
  ) async {
    useWindow(tester, const Size(1440, 900));
    final folder = _downloads();
    final content = ValueNotifier(_content(400));
    addTearDown(content.dispose);
    await tester.pumpWidget(
      shareWindowApp((context) {
        showAppDialog<void>(
          context: context,
          builder: (_) => ValueListenableBuilder(
            valueListenable: content,
            builder: (_, content, _) => ShareCardWindow(
              title: 'Share',
              content: content,
              fileName: 'Fixture',
              loading: false,
            ),
          ),
        );
      }),
    );
    await openShareWindow(tester);
    final count = shownSet(tester).pages.length;
    expect(count, greaterThan(2));
    // The files are written in real time, so the save stands still meanwhile.
    await tester.tap(find.text(l10n.shareSaveImages(count)));
    await tester.pumpAndSettle();
    expect(find.text(l10n.cancel), findsOneWidget);

    content.value = _content(3);
    await tester.pumpAndSettle();
    expect(shownSet(tester).pages, hasLength(1));
    expect(find.text(l10n.shareCopyImage), findsNothing);
    await tester.tap(find.text(l10n.cancel));
    for (
      var i = 0;
      i < 100 && find.text(l10n.cancel).evaluate().isNotEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(shareButton(tester, l10n.shareCopyImage).onPress, isNotNull);
    expect(folder.listSync(), isEmpty);
  });
}
