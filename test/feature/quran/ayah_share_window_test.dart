// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/core/share_card/share_card_look.dart';
import 'package:tawaq/core/share_card/share_card_set.dart';
import 'package:tawaq/core/widgets/whole_number_field.dart';
import 'package:tawaq/feature/quran/presentation/models/ayah_share_include.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/translation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/surah_selector.dart';
import 'package:tawaq/feature/quran/presentation/widgets/share/ayah_share_content.dart';
import 'package:tawaq/feature/quran/presentation/widgets/share/ayah_share_window.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

import '../../core/share_card/share_window_app.dart';

class _Controller extends Mock implements MushafReaderController {}

class _Settings extends QuranScreenSettingsNotifier {
  @override
  Future<QuranScreenState> build() async => QuranScreenState.initial();
}

// Letters stand in for the mushaf's glyphs, so no Quran text is invented.
Ayah _ayah(int number, {int surah = 2, int page = 2}) => Ayah(
  ayahId: surah * 1000 + number,
  juz: 1,
  page: page,
  surahNumber: surah,
  numberInSurah: number,
  text: 'glyphs\n$number',
  textPlain: 'Fixture ayah $number',
);

final _surah = Surah(
  number: 2,
  glyph: 'name',
  hasBasmalah: true,
  nameArabic: 'Fixture Arabic',
  nameEnglish: 'Fixture English',
  ayahCount: 9,
);

final _next = Surah(
  number: 3,
  glyph: 'next',
  hasBasmalah: true,
  nameArabic: 'Next Arabic',
  nameEnglish: 'Next English',
  ayahCount: 200,
);

final _paper = ShareCardColors.of(
  buildAppTheme(
    palette: AppPalette.manuscript,
    themeMode: ThemeMode.light,
    touch: false,
    textScale: 1,
  ),
  ShareCardLook.paper,
);

/// Types into the field for the first ayah, or for the last one.
Future<void> _type(
  WidgetTester tester, {
  required bool first,
  required int to,
}) => tester.enterText(
  find.descendant(
    of: find.byType(WholeNumberField).at(first ? 0 : 1),
    matching: find.byType(EditableText),
  ),
  '$to',
);

void main() {
  // Loads the digits of each language, as the app does.
  setUpAll(() => GlobalMaterialLocalizations.delegate.load(const Locale('en')));
  final l10n = lookupAppLocalizations(const Locale('en'));

  ShareCardContent content(List<Ayah> ayat, {bool details = true}) =>
      ayahShareContent(
        ayat: ayat,
        surahs: {2: _surah, 3: _next},
        basmalah: (glyphs: 'basmalah', text: 'Fixture basmalah'),
        l10n: l10n,
        showSurahName: details,
        showBasmalah: details,
        showAppName: details,
        translation: details
            ? AyahShareTranslation(
                texts: [
                  for (final ayah in ayat)
                    (text: 'Meaning ${ayah.numberInSurah}', notes: null),
                ],
                credit: 'Fixture edition',
                label: 'Translation:',
                direction: TextDirection.ltr,
              )
            : null,
      );

  test('the surah and the ayah numbers cannot be left off a card', () {
    expect(
      content([_ayah(5)], details: false).source.single.text,
      'Fixture English • Ayah 5',
    );
    expect(
      content([_ayah(5), _ayah(6)], details: false).source.single.text,
      'Fixture English • Ayat 5–6',
    );
  });

  test('each ayah is set in the font of its own mushaf page', () {
    final block = content([
      _ayah(5),
      _ayah(6, page: 3),
    ], details: false).blocks.single;
    expect(block.runs.map((run) => run.family), [
      MushafFonts.forPage(2),
      MushafFonts.forPage(3),
    ]);
    // A card may end after either ayah.
    expect(block.stops, [block.runs.first.text.length, block.text.length]);
    expect(block.plain, 'Fixture ayah 5 (5) Fixture ayah 6 (6)');
  });

  test('a translation names its edition and numbers a range', () {
    final card = content([_ayah(5), _ayah(6)]);
    expect(card.source.last.text, 'Fixture edition');
    expect(
      card.blocks.map((block) => block.text),
      containsAllInOrder(['5. Meaning 5', '6. Meaning 6']),
    );
  });

  test('each card of a range names its own ayat and translates only them', () {
    final part = content([_ayah(5), _ayah(6), _ayah(7)]).part!(1, 2);
    expect(part.source.first.text, 'Fixture English • Ayat 6–7');
    expect(part.blocks.map((block) => block.text), [
      '${_ayah(6).codeV4}${_ayah(7).codeV4}'.replaceAll('\n', ''),
      '6. Meaning 6',
      '7. Meaning 7',
    ]);
    // A card with one ayah of the range still says which one.
    expect(
      content([_ayah(5), _ayah(6)]).part!(1, 1).blocks.last.text,
      '6. Meaning 6',
    );
  });

  test('a basmalah stands before the first ayah only', () {
    bool opens(Ayah ayah) => content([ayah]).blocks.first.text == 'basmalah';
    expect(opens(_ayah(1)), isTrue);
    expect(opens(_ayah(2)), isFalse);
    // Al-Fatiha counts its own, and At-Tawbah has none.
    expect(opensWithBasmalah(_ayah(1, surah: 1)), isFalse);
    expect(opensWithBasmalah(_ayah(1, surah: 9)), isFalse);
  });

  test('a copied basmalah is text, not glyphs', () {
    final text = content([_ayah(1)]).plainText;
    expect(text, startsWith('Fixture basmalah\n\nFixture ayah 1'));
  });

  test('a range over two surahs names each, with its own meanings', () {
    final card = content([_ayah(9), _ayah(1, surah: 3)]);
    expect(card.title, isNull);
    expect(card.source.map((line) => line.text), [
      'Fixture English • Ayah 9',
      'Next English • Ayah 1',
      'Fixture edition',
    ]);
    expect(card.blocks.map((block) => block.id), [
      'surah-2',
      'ayat-2009',
      'translation-2009',
      'surah-3',
      'basmalah-3',
      'ayat-3001',
      'translation-3001',
    ]);
    // A card with one of them still says which surah it is from.
    expect(card.part!(1, 1).blocks.first.id, 'surah-3');
  });

  test('a card names at most three surahs, however long the range', () async {
    final set = await ShareCardSet.compose(
      content: ayahShareContent(
        ayat: [
          for (var surah = 80; surah <= 114; surah++) _ayah(2, surah: surah),
        ],
        surahs: {
          for (var surah = 80; surah <= 114; surah++)
            surah: Surah(
              number: surah,
              glyph: 'name',
              hasBasmalah: true,
              nameArabic: 'Arabic $surah',
              nameEnglish: 'English $surah',
              ayahCount: 9,
            ),
        },
        basmalah: (glyphs: '', text: ''),
        l10n: l10n,
        showSurahName: false,
        showBasmalah: false,
        showAppName: true,
      ),
      colors: _paper,
      l10n: l10n,
    );
    expect(set.pages.length, greaterThan(1));
    expect([
      for (var i = 0; i < set.pages.length; i++) set.sourceOf(i).length,
    ], everyElement(inInclusiveRange(1, 3)));
  });

  test('a set of several surahs breaks between them', () async {
    final set = await ShareCardSet.compose(
      content: content([
        for (var i = 1; i <= 3; i++) _ayah(i),
        for (var i = 1; i <= 4; i++) _ayah(i, surah: 3),
      ]),
      colors: _paper,
      l10n: l10n,
    );
    expect(set.pages, hasLength(2));
    expect(set.sourceOf(0).first.text, 'Fixture English • Ayat 1–3');
    expect(set.sourceOf(1).first.text, 'Next English • Ayat 1–4');
  });

  testWidgets(
    'nothing of the old range can be shared while the new one loads',
    (tester) async {
      useWindow(tester, const Size(1440, 900));
      final controller = _Controller();
      final slow = Completer<Ayah>();
      var meaning = 'Old meaning';
      when(() => controller.basmalah).thenReturn('basmalah');
      when(() => controller.getSurahSync(2)).thenReturn(_surah);
      when(() => controller.getSurahSync(3)).thenReturn(_next);
      when(controller.getAllSurahs).thenAnswer((_) async => [_surah, _next]);
      when(() => controller.getAyahBySurah(any(), any())).thenAnswer((call) {
        final [surah as int, number as int, ...] = call.positionalArguments;
        return surah == 2 && number == 5
            ? slow.future
            : Future.value(_ayah(number, surah: surah));
      });
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          quranMushafControllerProvider.overrideWithValue(controller),
          quranScreenSettingsProvider.overrideWith(_Settings.new),
          ayahTranslationProvider.overrideWith(
            (ref, args) async => AyahTranslation(text: meaning),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        shareWindowApp(
          (context) => showAyahShareDialog(context, ayah: _ayah(3)),
          container: container,
        ),
      );
      await openShareWindow(tester);
      final buttons = [
        l10n.menuCopyText,
        l10n.fortressSavePdf,
        l10n.shareSaveImage,
        l10n.shareCopyImage,
      ];
      void expectShareable(Matcher matcher) {
        for (final label in buttons) {
          expect(shareButton(tester, label).onPress, matcher, reason: label);
        }
      }

      expectShareable(isNotNull);
      await _type(tester, first: false, to: 5);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expectShareable(isNull);
      slow.complete(_ayah(5));
      await tester.pumpAndSettle();
      expectShareable(isNotNull);
      expect(
        shownContent(tester).source.first.text,
        'Fixture English • Ayat 3–5',
      );

      // A translation that is updated meanwhile reaches the card.
      expect(shownContent(tester).plainText, contains('3. Old meaning'));
      meaning = 'New meaning';
      container.invalidate(ayahTranslationProvider);
      await tester.pumpAndSettle();
      expect(shownContent(tester).plainText, contains('3. New meaning'));
      expect(shownContent(tester).plainText, isNot(contains('Old meaning')));
    },
  );

  testWidgets('a range can go on into the next surah', (tester) async {
    useWindow(tester, const Size(1440, 900));
    final controller = _Controller();
    when(() => controller.basmalah).thenReturn('basmalah');
    when(() => controller.getSurahSync(2)).thenReturn(_surah);
    when(() => controller.getSurahSync(3)).thenReturn(_next);
    when(controller.getAllSurahs).thenAnswer((_) async => [_surah, _next]);
    when(() => controller.getAyahBySurah(any(), any())).thenAnswer(
      (call) async => _ayah(
        call.positionalArguments[1] as int,
        surah: call.positionalArguments[0] as int,
      ),
    );
    final container = ProviderContainer(
      overrides: [
        quranMushafControllerProvider.overrideWithValue(controller),
        quranScreenSettingsProvider.overrideWith(_Settings.new),
        ayahTranslationProvider.overrideWith((ref, args) async => null),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      shareWindowApp(
        (context) => showAyahShareDialog(context, ayah: _ayah(286)),
        container: container,
      ),
    );
    await openShareWindow(tester);
    void pick(int at, int surah) => tester
        .widget<SurahSearchSelect>(find.byType(SurahSearchSelect).at(at))
        .onChanged(surah);
    pick(1, 3);
    await tester.pumpAndSettle();
    await _type(tester, first: false, to: 2);
    await tester.pumpAndSettle();
    expect(shownContent(tester).source.map((line) => line.text), [
      'Fixture English • Ayah 286',
      'Next English • Ayat 1–2',
    ]);
    // The last ayah goes along when the first is in a later surah.
    pick(1, 2);
    await tester.pumpAndSettle();
    pick(0, 3);
    await tester.pumpAndSettle();
    expect(shownContent(tester).source.single.text, 'Next English • Ayah 1');
  });

  testWidgets('a failed load can be tried again, and a range chosen', (
    tester,
  ) async {
    useWindow(tester, const Size(1440, 900));
    final controller = _Controller();
    var broken = true;
    when(() => controller.basmalah).thenReturn('basmalah');
    when(() => controller.getSurahSync(2)).thenReturn(_surah);
    when(controller.getAllSurahs).thenAnswer((_) async => [_surah, _next]);
    when(() => controller.getAyahBySurah(2, any())).thenAnswer((call) async {
      if (broken) throw StateError('private database diagnostic');
      return _ayah(call.positionalArguments[1] as int);
    });
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        quranMushafControllerProvider.overrideWithValue(controller),
        quranScreenSettingsProvider.overrideWith(_Settings.new),
        ayahTranslationProvider.overrideWith((ref, args) async => null),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      shareWindowApp(
        (context) => showAyahShareDialog(context, ayah: _ayah(3)),
        container: container,
      ),
    );
    await openShareWindow(tester);
    expect(find.text(l10n.sharePageLoadFailed), findsOneWidget);
    expect(find.textContaining('private database'), findsNothing);
    expect(shareButton(tester, l10n.shareCopyImage).onPress, isNull);
    // An edition that was never downloaded is not offered.
    expect(shareOption(AyahShareInclude.translation), findsNothing);

    broken = false;
    await tester.tap(find.text(l10n.retryAction));
    await tester.pumpAndSettle();
    expect(shareButton(tester, l10n.shareCopyImage).onPress, isNotNull);
    expect(shownContent(tester).source.single.text, 'Fixture English • Ayah 3');

    await _type(tester, first: false, to: 5);
    await tester.pumpAndSettle();
    expect(
      shownContent(tester).source.single.text,
      'Fixture English • Ayat 3–5',
    );
    // A first ayah after the last one takes the last one along.
    await _type(tester, first: true, to: 7);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(shownContent(tester).source.single.text, 'Fixture English • Ayah 7');
  });
}
