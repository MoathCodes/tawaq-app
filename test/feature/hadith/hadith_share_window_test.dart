// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_share_include.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/share/hadith_share_content.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/share/hadith_share_window.dart';
import 'package:tawaq/l10n/app_localizations.dart';

import '../../core/share_card/share_window_app.dart';
import 'hadith_judgment_test.dart' show fixture;

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('every detail that is asked for is on the card, unchanged', () {
    const record = DetailedHadith(
      hadithId: 'fixture',
      hadith: 'Synthetic narration',
      rawi: 'Primary narrator',
      mohdith: 'Primary scholar',
      book: 'Primary source',
      numberOrPage: '42',
      grade: 'Primary source ruling',
      verdictTone: VerdictTone.positive,
      takhrij: 'Synthetic takhrij',
    );
    final related = record.copyWith(
      mohdith: 'Related scholar',
      book: 'Related source',
      grade: 'Distinct qualified ruling',
    );
    final card = hadithShareContent(
      hadith: record,
      includes: HadithShareInclude.values.toSet(),
      l10n: l10n,
      sharh: Sharh(
        hadith: record,
        embeddedHadith: related,
        sharhMetadata: const SharhMetadata(
          id: '1',
          sharh: 'Synthetic commentary.',
        ),
      ),
      usul: UsulHadith(
        hadith: record,
        sources: const [
          UsulSource(
            source: 'Synthetic origin source (1)',
            // Dorar puts the colon after the source's name here.
            chain: ' :\nSynthetic chain.',
            hadithText: 'Synthetic narration',
          ),
        ],
        count: 1,
      ),
    );
    final texts = {for (final block in card.blocks) block.id: block};
    expect(texts['hadith']!.text, record.hadith);
    expect(texts['takhrij']!.text, record.takhrij);
    expect(texts['sharh']!.text, 'Synthetic commentary.');
    expect(texts['usul-0']!.text, 'Synthetic chain.');
    expect(texts['usul-0']!.heading, 'Synthetic origin source (1)');
    // An explanation of another narration says which one.
    for (final word in [related.book, related.mohdith, related.grade]) {
      expect(texts['sharh-embedded']!.text, contains(word));
    }
    expect(card.source.map((line) => line.text), [
      'Primary source (42)',
      record.grade,
      record.mohdith,
      record.rawi,
    ]);
  });

  testWidgets('copied text keeps the ruling and skips missing details', (
    tester,
  ) async {
    useWindow(tester, const Size(1440, 900));
    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String;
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
    await tester.pumpWidget(
      shareWindowApp(
        (context) => showHadithShareDialog(context, fixture),
        locale: const Locale('ar'),
      ),
    );
    await openShareWindow(tester);
    // A detail this hadith does not have is not offered.
    expect(shareOption(HadithShareInclude.takhrij), findsNothing);
    expect(shareOption(HadithShareInclude.sharh), findsNothing);
    final arabic = lookupAppLocalizations(const Locale('ar'));
    await tester.tap(find.text(arabic.menuCopyText));
    await tester.pumpAndSettle();
    expect(clipboard, startsWith(fixture.hadith));
    expect(clipboard, contains(fixture.grade));
    expect(clipboard, isNot(contains(arabic.hadithNarrator)));
  });

  testWidgets(
    'a detail that fails blocks the export until it loads or is turned off',
    (tester) async {
      useWindow(tester, const Size(1440, 900));
      final hadith = fixture.copyWith(
        hasSharhMetadata: true,
        sharhMetadata: const SharhMetadata(id: '3', isContainSharh: false),
      );
      var calls = 0;
      var fail = true;
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          hadithSharhProvider(SharhId('3')).overrideWith((ref) async {
            calls++;
            if (fail) throw StateError('Synthetic network failure');
            return const Sharh(
              hadith: fixture,
              sharhMetadata: SharhMetadata(
                id: '3',
                isContainSharh: true,
                sharh: 'Synthetic commentary fixture',
              ),
            );
          }),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        shareWindowApp(
          (context) => showHadithShareDialog(context, hadith),
          container: container,
        ),
      );
      await openShareWindow(tester);
      await toggleShareOption(tester, HadithShareInclude.sharh);
      final failure = l10n.hadithShareDetailsFailed(l10n.hadithSharh);
      VoidCallback? save() => shareButton(tester, l10n.shareSaveImage).onPress;
      expect(find.text(failure), findsOneWidget);
      expect(save(), isNull);
      expect(calls, 1);

      fail = false;
      await tester.tap(find.text(l10n.retryAction));
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(find.text(failure), findsNothing);
      expect(shownContent(tester).blocks.last.text, contains('commentary'));
      expect(save(), isNotNull);

      await toggleShareOption(tester, HadithShareInclude.sharh);
      expect(shownContent(tester).blocks.single.text, hadith.hadith);
      expect(save(), isNotNull);
    },
  );

  testWidgets('a detail that failed can be turned off again', (tester) async {
    useWindow(tester, const Size(1440, 900));
    final hadith = fixture.copyWith(
      hasSharhMetadata: true,
      sharhMetadata: const SharhMetadata(id: '3', isContainSharh: false),
    );
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        hadithSharhProvider(SharhId('3')).overrideWith(
          (ref) async => throw StateError('Synthetic network failure'),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      shareWindowApp(
        (context) => showHadithShareDialog(context, hadith),
        container: container,
      ),
    );
    await openShareWindow(tester);
    await toggleShareOption(tester, HadithShareInclude.sharh);
    expect(find.text(l10n.retryAction), findsOneWidget);
    await toggleShareOption(tester, HadithShareInclude.sharh);
    expect(find.text(l10n.retryAction), findsNothing);
    expect(shownContent(tester).blocks.single.text, hadith.hadith);
    expect(shareButton(tester, l10n.shareSaveImage).onPress, isNotNull);
  });
}
