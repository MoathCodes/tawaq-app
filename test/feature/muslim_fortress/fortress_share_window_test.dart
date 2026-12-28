// Independent share fixtures do not access the user's data.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/core/share_card/share_card_look.dart';
import 'package:tawaq/core/share_card/share_card_window.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_dua_item.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_share_include.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/share/fortress_share_content.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/share/fortress_share_window.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/l10n/app_localizations.dart';

import '../../core/share_card/share_window_app.dart';

class _Repository extends Mock implements FortressRepository;

const _dua = FortressDuaItem(
  contentId: 7,
  category: 'Synthetic fixture chapter',
  text: 'Synthetic fixture dhikr body',
  targetCount: 3,
  lines: [HisnPlainLine('Synthetic fixture dhikr body')],
  source: 'Synthetic fixture source',
  virtue: 'Synthetic fixture virtue',
  commentaryFlags: HisnCommentaryFlags(
    hasSharh: true,
    hasHadith: false,
    hasBenefit: false,
  ),
);
const _bare = FortressDuaItem(
  contentId: 8,
  category: 'Synthetic fixture chapter',
  text: 'Synthetic fixture text without a reference',
  targetCount: 1,
  lines: [],
);
const _commentary = HisnCommentary(
  id: 1,
  contentId: 7,
  sharh: 'Synthetic fixture commentary',
  hadith: '',
  benefit: '',
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  ShareCardContent content(
    List<FortressDuaItem> items, {
    bool booklet = false,
    Set<FortressShareInclude> includes = const {},
  }) => fortressShareContent(
    items: items,
    title: items.first.category,
    booklet: booklet,
    includes: includes,
    commentary: const {7: _commentary},
    l10n: l10n,
  );
  Future<void> show(
    WidgetTester tester, {
    ProviderContainer? container,
    List<FortressDuaItem>? chapter,
    FortressDuaItem dua = _dua,
  }) async {
    useWindow(tester, const Size(1440, 900));
    await tester.pumpWidget(
      shareWindowApp(
        (context) =>
            showFortressShareDialog(context, dua, number: 7, chapter: chapter),
        container: container,
      ),
    );
    await openShareWindow(tester);
  }

  test('the reference cannot be left off a card or a booklet', () {
    final card = content([_dua]);
    expect(card.blocks.single.text, _dua.text);
    expect(card.source.single.text, _dua.source);
    // Without a reference of its own, the card names the book.
    expect(content([_bare]).source.single.text, _bare.collection.book(l10n));

    final booklet = content([_dua, _bare], booklet: true);
    expect(booklet.source, isEmpty);
    expect(booklet.cover!.title, _dua.category);
    expect(
      booklet.blocks
          .where((block) => block.role == ShareTextRole.source)
          .map((block) => (block.item, block.text)),
      [(1, _dua.source)],
    );
  });

  test('every detail that is asked for is on the card, unchanged', () {
    final card = content([_dua], includes: FortressShareInclude.values.toSet());
    expect(card.blocks.first.count, 3);
    expect(card.blocks.map((block) => block.text), [
      _dua.text,
      _dua.virtue,
      _commentary.sharh,
    ]);
  });

  test('a line that announces a list stays with the list', () {
    const announced = HisnCommentary(
      id: 1,
      contentId: 7,
      sharh: 'Synthetic list:\n\n1 - First fixture\n\n2 - Second fixture',
      hadith: '',
      benefit: '',
    );
    final card = fortressShareContent(
      items: const [_dua],
      title: _dua.category,
      booklet: false,
      includes: const {FortressShareInclude.sharh},
      commentary: const {7: announced},
      l10n: l10n,
    );
    final [_, first, ...others] = card.blocks;
    expect(first.text, startsWith('Synthetic list:\n'));
    expect(first.text, contains('First fixture'));
    expect(others.map((block) => block.text).join(), contains('Second'));
  });

  test('a virtue that only repeats the reference is not shown twice', () {
    const item = FortressDuaItem(
      contentId: 1,
      category: 'Synthetic fixture',
      text: 'Synthetic fixture body',
      targetCount: 1,
      lines: [],
      source: 'Synthetic attribution',
      virtue: ' Synthetic attribution ',
    );
    expect(item.hasVirtue, isTrue);
    expect(item.hasDistinctVirtue, isFalse);
    expect(
      content([item], includes: {FortressShareInclude.virtue}).blocks,
      hasLength(1),
    );
  });

  test('Quran inside a dhikr keeps the mushaf font', () {
    const item = FortressDuaItem(
      contentId: 255,
      category: 'Fixture',
      text: 'Before ﴿Quran typography fixture﴾ after',
      targetCount: 1,
      lines: [],
    );
    final block = content([item]).blocks.single;
    expect(block.text, item.text);
    expect(
      block.runs.singleWhere((run) => run.text.contains('Quran')).family,
      FontFamily.uthmanicHafs,
    );
  });

  test('Quran inside a dhikr may be split after an ayah', () {
    const item = FortressDuaItem(
      contentId: 255,
      category: 'Fixture',
      text: 'Before ﴿first ١ second ٢﴾ after ٣ times',
      targetCount: 1,
      lines: [],
    );
    final block = content([item]).blocks.single;
    expect(
      [for (final stop in block.stops) block.text.substring(0, stop)],
      ['Before ﴿first\u00A0١ ', 'Before ﴿first\u00A0١ second\u00A0٢﴾ '],
    );
  });

  testWidgets('one dhikr and its chapter are one choice apart', (tester) async {
    await show(tester, chapter: const [_dua, _bare]);
    String fileName() =>
        tester.widget<ShareCardWindow>(find.byType(ShareCardWindow)).fileName;
    expect(shownContent(tester).isBooklet, isFalse);
    expect(find.text(l10n.fortressShare), findsOneWidget);
    expect(fileName(), '${_dua.category} 7');
    await tester.tap(find.text(l10n.fortressEntireChapter));
    await tester.pumpAndSettle();
    expect(shownContent(tester).isBooklet, isTrue);
    expect(find.text(l10n.fortressShareChapter), findsOneWidget);
    expect(fileName(), _dua.category);
    expect(shownSet(tester).pages.first.isCover, isTrue);
    expect(shareButton(tester, l10n.fortressSavePdf).onPress, isNotNull);

    double size() => shownSet(tester).pages[1].slices.first.size;
    final before = size();
    await tester.ensureVisible(find.text('160%'));
    await tester.tap(find.text('160%'));
    await tester.pumpAndSettle();
    expect(size(), greaterThan(before));

    await tester.ensureVisible(find.text(l10n.fortressShareThisDhikr));
    await tester.tap(find.text(l10n.fortressShareThisDhikr));
    await tester.pumpAndSettle();
    expect(shownContent(tester).isBooklet, isFalse);
    expect(find.text('160%'), findsNothing);
  });

  testWidgets('the morning adhkar open on the dawn look', (tester) async {
    await show(
      tester,
      dua: const FortressDuaItem(
        contentId: 1,
        category: HisnFeaturedTitles.morning,
        text: 'Synthetic fixture body',
        targetCount: 1,
        lines: [],
      ),
    );
    expect(shownSet(tester).colors.look, ShareCardLook.dawn);
  });

  for (final missing in [false, true]) {
    testWidgets(
      '${missing ? 'a missing' : 'a failed'} detail blocks the export until it '
      'loads or is turned off',
      (tester) async {
        final repository = _Repository();
        var broken = true;
        when(() => repository.loadCommentaryForContent(7)).thenAnswer((_) {
          if (!broken) return _commentary;
          if (missing) return null;
          throw StateError('Synthetic load failure');
        });
        final container = ProviderContainer(
          overrides: [
            fortressRepositoryProvider.overrideWith((ref) async => repository),
          ],
        );
        addTearDown(container.dispose);
        await show(tester, container: container);
        final failure = find.text(
          l10n.fortressExportDetailFailed(1, l10n.fortressSharh),
        );
        VoidCallback? copy() =>
            shareButton(tester, l10n.shareCopyImage).onPress;
        await toggleShareOption(tester, FortressShareInclude.sharh);
        expect(failure, findsOneWidget);
        expect(copy(), isNull);

        await toggleShareOption(tester, FortressShareInclude.sharh);
        expect(failure, findsNothing);
        expect(copy(), isNotNull);

        await toggleShareOption(tester, FortressShareInclude.sharh);
        expect(failure, findsOneWidget);
        broken = false;
        await tester.tap(find.text(l10n.retryAction));
        await tester.pumpAndSettle();
        expect(failure, findsNothing);
        expect(copy(), isNotNull);
        expect(shownContent(tester).blocks.last.text, _commentary.sharh);
      },
    );
  }

  testWidgets('closing while a detail loads is safe', (tester) async {
    final gate = Completer<FortressRepository>();
    final repository = _Repository();
    when(() => repository.loadCommentaryForContent(7)).thenReturn(_commentary);
    final container = ProviderContainer(
      overrides: [
        fortressRepositoryProvider.overrideWith((ref) => gate.future),
      ],
    );
    addTearDown(container.dispose);
    await show(tester, container: container);
    await tester.tap(shareOption(FortressShareInclude.sharh));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel(l10n.close).last);
    await tester.pumpAndSettle();
    gate.complete(repository);
    await tester.pumpAndSettle();
    expect(find.byType(FortressShareWindow), findsNothing);
  });
}
