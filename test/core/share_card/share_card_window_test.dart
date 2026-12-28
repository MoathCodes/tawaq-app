import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/core/share_card/share_card_drag.dart';
import 'package:tawaq/core/share_card/share_card_look.dart';
import 'package:tawaq/core/share_card/share_card_preview.dart';
import 'package:tawaq/core/share_card/share_card_window.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/l10n/app_localizations.dart';

import 'share_window_app.dart';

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
}
