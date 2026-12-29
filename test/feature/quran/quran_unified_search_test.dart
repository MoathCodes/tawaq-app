import 'package:tawaq/feature/quran/presentation/widgets/study/study_content_section.dart';

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:tawaq/feature/quran/presentation/hooks/quran_ayah_selection.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_notes_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/tafsir_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/translation_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_editions.dart';
import 'package:tawaq/feature/quran/presentation/providers/edition_library_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/tafsir_source_selector.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/translation_source_selector.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_contents_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_state.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/screens/quran_screen.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_header_widget.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/quran_search_field.dart';
import 'package:tawaq/feature/quran/presentation/widgets/study/study_panel.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/quran_contents_panel.dart';
import 'package:tawaq/core/widgets/page_shell/focus_mode_provider.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme.dart';
import 'package:tawaq/theme/theme_model.dart';

import '../../support/edition_library_fake.dart';

class _Repository extends Mock implements IQuranRepository {}

class _Notes extends QuranNotesStore {
  @override
  Future<QuranNotesState> build() async => QuranNotesState({});
}

class _Settings extends QuranScreenSettingsNotifier {
  @override
  Future<QuranScreenState> build() async =>
      QuranScreenState.initial().copyWith(sidePanelCollapsed: false);
}

/// Settings that are still being read from the disk.
class _LateSettings extends QuranScreenSettingsNotifier {
  _LateSettings(this.saved);
  final Future<QuranScreenState> saved;

  @override
  Future<QuranScreenState> build() => saved;
}

/// Stopped on the Throne Verse, page 42.
class _Paused extends RecitationController {
  @override
  RecitationState build() => const RecitationState(surah: 2, currentAyah: 255);
}

void main() {
  late _Repository repository;
  late MushafReaderController controller;
  final surah = Surah(
    number: 2,
    glyph: '',
    hasBasmalah: true,
    nameEnglish: 'Al-Baqarah',
    nameArabic: 'سُورَةُ الْبَقَرَةِ',
    ayahCount: 286,
    startPage: 2,
  );
  final ayah = Ayah(
    ayahId: 262,
    juz: 3,
    page: 42,
    surahNumber: 2,
    numberInSurah: 255,
    text: 'glyph',
    uthmaniText: 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ',
    textPlain: 'الله لا إله إلا هو',
  );
  setUp(() async {
    repository = _Repository();
    when(repository.ensureReady).thenAnswer((_) async {});
    when(repository.getBasmalah).thenAnswer((_) async => '');
    when(repository.getJuzs).thenAnswer(
      (_) async => List.generate(
        30,
        (i) => Juz(number: i + 1, glyph: '', startAyahId: 262),
      ),
    );
    when(() => repository.getJuz(any())).thenAnswer(
      (call) async => Juz(
        number: call.positionalArguments.single as int,
        glyph: '',
        startAyahId: 262,
      ),
    );
    when(repository.getHizbs).thenAnswer(
      (_) async =>
          List.generate(60, (i) => Hizb(number: i + 1, startAyahId: 262)),
    );
    when(() => repository.getHizb(any())).thenAnswer(
      (call) async => Hizb(
        number: call.positionalArguments.single as int,
        startAyahId: 262,
      ),
    );
    when(() => repository.getAyah(262, any())).thenAnswer((_) async => ayah);
    when(repository.getAllSurahs).thenAnswer(
      (_) async => [
        surah,
        Surah(number: 20, glyph: '', hasBasmalah: true, nameEnglish: 'Taa-Haa'),
      ],
    );
    when(() => repository.getAyahBySurah(2, 255)).thenAnswer((_) async => ayah);
    when(() => repository.searchAyahs(any(), maxResults: 20))
        .thenAnswer((_) async => [ayah]);
    when(() => repository.getPageForAyah(262)).thenAnswer((_) async => 42);
    when(() => repository.getPage(any())).thenAnswer(
      (call) async => QuranPage(
        pageNumber: call.positionalArguments.single as int,
        glyphText: '',
        surahs: [
          SurahBlock(
            surahNumber: 2,
            glyph: '',
            start: 0,
            end: 1,
            hasBasmalah: false,
            ayahs: [AyahFragment(ayahId: 262, start: 0, end: 1)],
          ),
        ],
        juzNumber: 1,
      ),
    );
    controller = MushafReaderController.withRepository(repository: repository);
    await controller.ensureReady();
    addTearDown(controller.dispose);
  });
  test('a number preserves the distinction between navigation types', () async {
    final found = await controller.search('٢');
    expect(found.map((r) => r.kind), [
      QuranSearchKind.surah,
      QuranSearchKind.juz,
      QuranSearchKind.hizb,
      QuranSearchKind.page,
    ]);
  });
  test(
    'English and Arabic explicit divisions are bounded and distinct',
    () async {
      final search = controller;
      for (final term in ['juz 3', 'جزء ٣', 'الجزء 3']) {
        final result = await search.search(term);
        expect(result.single.kind, QuranSearchKind.juz);
        expect(result.single.number, 3);
      }
      expect((await search.search('حزب ٧')).single.kind, QuranSearchKind.hizb);
      for (final term in ['juz 31', 'hizb 61', 'juz 0', '2:287', '115:1']) {
        expect(await search.search(term), isEmpty, reason: term);
      }
      verifyNever(() => repository.getAyahBySurah(2, 287));
      verifyNever(() => repository.searchAyahs('juz 31', maxResults: 20));
    },
  );
  test('numeric and named references resolve the actual source ayah', () async {
    for (final query in ['2:255', '٢:٢٥٥', 'Al-Baqarah 255', 'البقرة ٢٥٥']) {
      final found = await controller.search(query);
      expect(found.single.ayah, ayah, reason: query);
    }
  });
  test(
    'common Latin name spelling and punctuation resolve sourced names',
    () async {
      for (final name in ['Al Baqara', 'baqarah', 'albaqara']) {
        expect((await controller.search('surah $name')).single.surah, surah);
      }
    },
  );
  test(
    'a word beginning with a division name still searches Quran text',
    () async {
      expect((await controller.search('حزبهم')).single.ayah, ayah);
      // Words of the Quran that start like a reference.
      for (final words in ['حزب الله', 'جزء مقسوم', 'سورة أنزلناها']) {
        expect((await controller.search(words)).single.ayah, ayah);
      }
      verify(() => repository.searchAyahs('حزبهم', maxResults: 20)).called(1);
    },
  );
  test('name and source-text search keep source content unchanged', () async {
    expect((await controller.search('سورة البقرة')).single.surah, surah);
    final found = await controller.search('الله');
    expect(found.single.ayah!.uthmaniText, ayah.uthmaniText);
    verify(() => repository.searchAyahs('الله', maxResults: 20)).called(1);
  });

  test('division results carry their sourced opening ayah', () async {
    for (final query in ['juz 21', 'hizb 21']) {
      final result = (await controller.search(query)).single;
      expect(result.ayah, same(ayah));
      expect(result.surah, same(surah));
      expect(result.number, 21);
    }
  });

  void emptyPages() =>
      when(() => repository.getPage(any())).thenAnswer((call) async {
        final page = call.positionalArguments.single as int;
        return QuranPage(
          pageNumber: page,
          glyphText: '',
          surahs: const [],
          juzNumber: page < 22 ? 1 : 2,
        );
      });

  Future<ProviderContainer> mount(
    WidgetTester tester,
    Widget child, {
    Future<QuranScreenState>? lateSettings,
    RecitationController Function()? recitation,
  }) async {
    final container = ProviderContainer(
      overrides: [
        quranMushafControllerProvider.overrideWithValue(controller),
        if (recitation != null)
          recitationControllerProvider.overrideWith(recitation),
        quranScreenSettingsProvider.overrideWith(
          lateSettings == null
              ? _Settings.new
              : () => _LateSettings(lateSettings),
        ),
        editionLibraryProvider.overrideWith(FakeEditionLibrary.new),
        quranNotesStoreProvider.overrideWith(_Notes.new),
        tafsirForAyahProvider(
          kDefaultTafsir,
          2,
          255,
        ).overrideWith((_) async => null),
        ayahTranslationProvider(
          kDefaultTranslation,
          2,
          255,
        ).overrideWith((_) async => null),
      ],
    );
    addTearDown(container.dispose);
    if (lateSettings == null) {
      await container.read(quranScreenSettingsProvider.future);
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: FTheme(
          data: buildAppTheme(
            palette: AppPalette.manuscript,
            themeMode: ThemeMode.light,
            touch: false,
            textScale: 1,
          ),
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: child),
          ),
        ),
      ),
    );
    if (lateSettings == null) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
    return container;
  }

  testWidgets(
    'loaded commentary is immediate with reduced motion',
    (tester) async {
      await mount(
        tester,
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: _ReducedCommentary(),
        ),
      );
      expect(find.text('Loaded commentary'), findsOneWidget);
      expect(find.byType(AnimatedSwitcher), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    },
    semanticsEnabled: false,
    variant: TargetPlatformVariant({TargetPlatform.linux}),
  );

  testWidgets(
    'Forui popup groups destinations and selecting an ayah navigates',
    (tester) async {
      final container = await mount(
        tester,
        const Padding(padding: EdgeInsets.all(20), child: QuranSearchField()),
      );
      await tester.tap(find.byType(TextField));
      await tester.enterText(find.byType(TextField), '2');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('Surahs'), findsOneWidget);
      expect(find.text('286 ayahs • Page 2'), findsOneWidget);
      expect(find.text('Juz'), findsOneWidget);
      expect(find.text('Hizb'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '2:255');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text(ayah.uthmaniText!), findsOneWidget);
      await tester.tap(find.text(ayah.uthmaniText!));
      await tester.pumpAndSettle();
      expect(controller.currentPage, 42);
      expect(container.read(quranSelectedAyahIdProvider), 262);
      expect(find.text(ayah.uthmaniText!), findsNothing);
    },
    semanticsEnabled: false,
  );
  testWidgets('a page number finds the page and opens it', (tester) async {
    final container = await mount(
      tester,
      const Padding(padding: EdgeInsets.all(20), child: QuranSearchField()),
    );
    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'page 50');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.text('Pages'), findsOneWidget);
    await tester.tap(find.text('Page 50'));
    await tester.pumpAndSettle();
    expect(controller.currentPage, 50);
    expect(container.read(quranSelectedAyahIdProvider), isNull);
    expect(find.text('Pages'), findsNothing);
  }, semanticsEnabled: false);
  testWidgets('left without a choice, the box shows the open place again', (
    tester,
  ) async {
    await mount(
      tester,
      const Padding(padding: EdgeInsets.all(20), child: QuranSearchField()),
    );
    controller.jumpToPage(3);
    await tester.pumpAndSettle();
    final place = find.byKey(const ValueKey('quran-place'));
    expect(place, findsOneWidget);

    await tester.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'page 50');
    await tester.pumpAndSettle();
    expect(place, findsNothing);

    // One press closes the list, the next leaves the box.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('page 50'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('page 50'), findsNothing);
    expect(place, findsOneWidget);
  }, semanticsEnabled: false);
  test('with two pages the second one says which juz is open', () async {
    emptyPages();
    controller
      ..pagesPerViewport = 2
      ..jumpToPage(22);
    await controller.loadCurrentPageInfo();
    expect(controller.currentPages, (21, 22));
    expect(controller.lastPageInfo?.juzNumber, 2);
    controller
      ..pagesPerViewport = 1
      ..jumpToPage(21);
    await controller.loadCurrentPageInfo();
    expect(controller.lastPageInfo?.juzNumber, 1);
  });
  testWidgets('no page shows before the saved page is known', (tester) async {
    emptyPages();
    final saved = Completer<QuranScreenState>();
    await mount(tester, const QuranScreen(), lateSettings: saved.future);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MushafReader), findsNothing);
    saved.complete(QuranScreenState.initial().copyWith(lastPageNumber: 444));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MushafReader), findsOneWidget);
    expect(controller.currentPage, 444);
  }, semanticsEnabled: false);
  testWidgets('an open Quran turns when its address changes', (tester) async {
    emptyPages();
    final page = ValueNotifier(1);
    addTearDown(page.dispose);
    final settled = <int>[];
    final container = await mount(
      tester,
      ValueListenableBuilder(
        valueListenable: page,
        builder: (_, value, _) =>
            QuranScreen(page: value, onPageChanged: settled.add),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(controller.currentPage, 1);
    page.value = 293;
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(controller.currentPage, 293);
    expect(
      container.read(quranScreenSettingsProvider).value?.lastPageNumber,
      293,
    );
  }, semanticsEnabled: false);
  // Two pages are open, and the one on the right gives the place its number.
  for (final (page, lands) in [(293, 293), (null, 41)]) {
    testWidgets(
      'with a paused recitation on page 42, page $page opens on $lands',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1800, 1000));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        emptyPages();
        await mount(tester, QuranScreen(page: page), recitation: _Paused.new);
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        expect(controller.currentPage, lands);
      },
      semanticsEnabled: false,
    );
  }
  testWidgets(
    'late search responses cannot replace a newer query',
    (tester) async {
      final old = Completer<List<Ayah>>();
      when(() => repository.searchAyahs('old', maxResults: 20))
          .thenAnswer((_) => old.future);
      when(() => repository.searchAyahs('new', maxResults: 20))
          .thenAnswer((_) async => []);
      await mount(tester, const QuranSearchField());
      await tester.tap(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'old');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.enterText(find.byType(TextField), 'new');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('No results found'), findsOneWidget);
      old.complete([ayah]);
      await tester.pumpAndSettle();
      expect(find.text(ayah.uthmaniText!), findsNothing);
      expect(find.text('No results found'), findsOneWidget);
    },
    semanticsEnabled: false,
    variant: TargetPlatformVariant({TargetPlatform.linux}),
  );
  testWidgets(
    'search failure is recoverable in the same popover',
    (tester) async {
      var attempts = 0;
      when(() => repository.searchAyahs('الله', maxResults: 20))
          .thenAnswer((_) async {
            if (attempts++ == 0) throw StateError('fixture index failure');
            return [ayah];
          });
      await mount(tester, const QuranSearchField());
      await tester.tap(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'الله');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('Search could not load. Try again.'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text(ayah.uthmaniText!), findsOneWidget);
    },
    semanticsEnabled: false,
    variant: TargetPlatformVariant({TargetPlatform.linux}),
  );
  testWidgets(
    'keyboard can move through results and Escape dismisses',
    (tester) async {
      await mount(tester, const QuranSearchField());
      await tester.tap(find.byType(TextField));
      await tester.enterText(find.byType(TextField), '2');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      final selected = tester
          .widgetList<FItem>(find.byType(FItem))
          .where((item) => item.selected)
          .single;
      expect(
        find.descendant(
          of: find.byWidget(selected),
          matching: find.text('Juz 2'),
        ),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(FItem), findsNothing);
      await tester.enterText(find.byType(TextField), '3');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(find.text('Juz 3'), findsOneWidget);
    },
    semanticsEnabled: false,
    variant: TargetPlatformVariant({TargetPlatform.linux}),
  );
  testWidgets(
    'mouse and keyboard share one active result',
    (tester) async {
      await mount(tester, const QuranSearchField());
      await tester.tap(find.byType(TextField));
      await tester.enterText(find.byType(TextField), '2');
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(0, 0));
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('Hizb 2')));
      await tester.pumpAndSettle();
      FItem activeItem() => tester
          .widgetList<FItem>(find.byType(FItem))
          .where((w) => w.selected)
          .single;
      expect(
        find.descendant(
          of: find.byWidget(activeItem()),
          matching: find.text('Hizb 2'),
        ),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byWidget(activeItem()),
          matching: find.text('Juz 2'),
        ),
        findsOneWidget,
      );
      final context = tester.element(find.byWidget(activeItem()));
      for (final item in tester.widgetList<FItem>(find.byType(FItem))) {
        final style = item.style(context.theme.itemStyles.primary);
        final hovered = style.contentDecoration.resolve({
          FTappableVariant.hovered,
        }) as ShapeDecoration;
        expect(
          hovered.color,
          item.selected ? context.theme.surfaces.selected : Colors.transparent,
        );
      }
      expect(find.byIcon(FLucideIcons.arrowUpRight), findsNothing);
    },
    semanticsEnabled: false,
    variant: TargetPlatformVariant({TargetPlatform.linux}),
  );

  testWidgets(
    'compact Study opens with a hint and the same button closes it',
    (tester) async {
      var opened = false;
      await mount(
        tester,
        StatefulBuilder(
          builder: (context, setState) => QuranHeaderWidget(
            studyInPopover: true,
            studyOpen: opened,
            onStudy: () => setState(() => opened = !opened),
            onStudyDismiss: () => setState(() => opened = false),
          ),
        ),
      );
      await tester.tap(find.byIcon(FLucideIcons.bookOpenText));
      await tester.pumpAndSettle();
      expect(find.text('Select an ayah in the Mushaf.'), findsOneWidget);
      await tester.tapAt(const Offset(5, 500));
      await tester.pumpAndSettle();
      expect(opened, isTrue);
      await tester.tap(find.byIcon(FLucideIcons.bookOpenText));
      await tester.pumpAndSettle();
      expect(find.text('Select an ayah in the Mushaf.'), findsNothing);
    },
    semanticsEnabled: false,
    variant: TargetPlatformVariant({TargetPlatform.linux}),
  );
  testWidgets(
    'nested source menus keep the Study companion open',
    (tester) async {
      var opened = false;
      final container = await mount(
        tester,
        StatefulBuilder(
          builder: (context, setState) => FPopover(
            hideRegion: FPopoverHideRegion.none,
            control: FPopoverControl.lifted(
              shown: opened,
              onChange: (value) => setState(() => opened = value),
            ),
            popoverBuilder: (context, _) => const SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Study companion'),
                  TafsirSourceSelector(),
                  TranslationSourceSelector(),
                ],
              ),
            ),
            child: FButton(
              onPress: () => setState(() => opened = true),
              child: const Text('Study trigger'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Study trigger'));
      await tester.pumpAndSettle();
      final selects = find.byWidgetPredicate((w) => w is FSelect<QuranEdition>);
      await tester.tap(selects.first);
      await tester.pumpAndSettle();
      final tafsir = QuranEditions.tafsirs.firstWhere(
        (id) =>
            id.isBundled &&
            id !=
                container
                    .read(quranScreenSettingsProvider)
                    .value!
                    .selectedTafsir,
      );
      await tester.tap(find.text(tafsir.englishName));
      await tester.pumpAndSettle();
      expect(opened, isTrue);
      expect(
        container.read(quranScreenSettingsProvider).value!.selectedTafsir,
        tafsir,
      );
      expect(find.text('Study companion'), findsOneWidget);
      await tester.tap(selects.last);
      await tester.pumpAndSettle();
      final translation = QuranEditions.translations.firstWhere(
        (id) =>
            id.isBundled &&
            id !=
                container
                    .read(quranScreenSettingsProvider)
                    .value!
                    .selectedTranslation,
      );
      await tester.ensureVisible(find.text(translation.englishName));
      await tester.pumpAndSettle();
      await tester.tap(find.text(translation.englishName));
      await tester.pumpAndSettle();
      expect(opened, isTrue);
      expect(
        container.read(quranScreenSettingsProvider).value!.selectedTranslation,
        translation,
      );
    },
    semanticsEnabled: false,
    variant: TargetPlatformVariant({TargetPlatform.linux}),
  );
  testWidgets(
    'one or two pages can be chosen while the popover stays open',
    (tester) async {
      final container = await mount(tester, const QuranHeaderWidget());
      final settings = container.listen(quranScreenSettingsProvider, (_, _) {});
      QuranPageSpread spread() => settings.read().value!.spread;
      await tester.pumpAndSettle();
      expect(spread(), QuranPageSpread.two);
      await tester.tap(find.byIcon(FLucideIcons.aLargeSmall));
      await tester.pumpAndSettle();
      await tester.tap(find.text('One page'));
      await tester.pumpAndSettle();
      expect(spread(), QuranPageSpread.one);
      await tester.tap(find.text('Two pages'));
      await tester.pumpAndSettle();
      expect(spread(), QuranPageSpread.two);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('One page'), findsNothing);
    },
    semanticsEnabled: false,
    variant: TargetPlatformVariant({TargetPlatform.linux}),
  );
  testWidgets(
    'opening Study ignores a stale page load',
    (tester) async {
      final pending = Completer<QuranPage>();
      when(() => repository.getPage(42)).thenAnswer((_) => pending.future);
      final container = await mount(
        tester,
        Consumer(
          builder: (context, ref, _) => FButton(
            onPress: () => revealQuranStudy(ref),
            child: const Text('Open Study'),
          ),
        ),
      );
      controller.jumpToPage(42);
      await tester.tap(find.text('Open Study'));
      controller.jumpToPage(43);
      pending.complete(
        QuranPage(
          pageNumber: 42,
          glyphText: '',
          juzNumber: 1,
          surahs: [
            SurahBlock(
              surahNumber: 2,
              glyph: '',
              start: 0,
              end: 1,
              hasBasmalah: false,
              ayahs: [AyahFragment(ayahId: 262, start: 0, end: 1)],
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(container.read(quranSelectedAyahIdProvider), isNull);
      expect(controller.currentPage, 43);
    },
    semanticsEnabled: false,
    variant: TargetPlatformVariant({TargetPlatform.linux}),
  );

  testWidgets(
    'opening Study preserves a newer user selection',
    (tester) async {
      final pending = Completer<Ayah>();
      when(() => repository.getAyah(262, any()))
          .thenAnswer((_) => pending.future);
      final container = await mount(
        tester,
        Consumer(
          builder: (context, ref, _) => FButton(
            onPress: () => revealQuranStudy(ref),
            child: const Text('Open Study'),
          ),
        ),
      );
      await tester.tap(find.text('Open Study'));
      await tester.pump();
      container.read(quranSelectedAyahIdProvider.notifier).select(6236);
      pending.complete(ayah);
      await tester.pumpAndSettle();
      expect(container.read(quranSelectedAyahIdProvider), 6236);
    },
    semanticsEnabled: false,
    variant: TargetPlatformVariant({TargetPlatform.linux}),
  );

  group('the open book', () {
    final linux = TargetPlatformVariant({TargetPlatform.linux});
    const wide = Size(1500, 900);
    const narrow = Size(760, 700);

    Future<ProviderContainer> open(WidgetTester tester, Size size) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      when(repository.getSurahsSync).thenReturn([surah]);
      when(() => repository.getSurahSync(any())).thenReturn(surah);
      when(() => repository.peekCachedPage(any())).thenReturn(null);
      when(() => repository.getPage(any())).thenAnswer(
        (call) async => QuranPage(
          pageNumber: call.positionalArguments.single as int,
          glyphText: 'first\nsecond\n',
          surahs: [
            SurahBlock(
              surahNumber: 2,
              glyph: '',
              start: 0,
              end: 13,
              hasBasmalah: false,
              ayahs: [AyahFragment(ayahId: 262, start: 0, end: 13)],
            ),
          ],
          juzNumber: 1,
        ),
      );
      final container = await mount(tester, const QuranScreen(page: 41));
      container
          .read(quranScreenSettingsProvider.notifier)
          .setSidePanelCollapsed(collapsed: true);
      await tester.pumpAndSettle();
      return container;
    }

    Future<void> press(
      WidgetTester tester,
      LogicalKeyboardKey key, {
      bool control = false,
      bool shift = false,
    }) async {
      if (control) {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      }
      if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(key);
      if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      if (control) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
    }

    testWidgets(
      'the actions float by the chosen ayah without resizing the book',
      (tester) async {
        final container = await open(tester, wide);
        final actions = find.byKey(const ValueKey('ayah-actions'));
        final before = tester.getSize(find.byType(MushafReader));
        expect(actions, findsNothing);
        container.read(quranSelectedAyahIdProvider.notifier).select(262);
        await tester.pumpAndSettle();
        expect(actions, findsOneWidget);
        expect(tester.getSize(find.byType(MushafReader)), before);
        await press(tester, LogicalKeyboardKey.escape);
        expect(actions, findsNothing);
        expect(container.read(quranSelectedAyahIdProvider), isNull);
      },
      semanticsEnabled: false,
      variant: linux,
    );

    testWidgets(
      'Study opens on the page start and closes without losing the ayah',
      (tester) async {
        final container = await open(tester, wide);
        expect(find.byType(StudyPanel), findsNothing);
        final study = find.byIcon(FLucideIcons.bookOpenText).first;
        await tester.tap(study);
        await tester.pumpAndSettle();
        expect(container.read(quranSelectedAyahIdProvider), 262);
        expect(find.byType(StudyPanel), findsOneWidget);
        expect(controller.currentPage, 41);
        await tester.tap(study);
        await tester.pumpAndSettle();
        expect(find.byType(StudyPanel).hitTestable(), findsNothing);
        expect(container.read(quranSelectedAyahIdProvider), 262);
      },
      semanticsEnabled: false,
      variant: linux,
    );

    testWidgets(
      'Escape lets go of the ayah while Study is open beside the book',
      (tester) async {
        final container = await open(tester, wide);
        await tester.tap(find.byIcon(FLucideIcons.bookOpenText).first);
        await tester.pumpAndSettle();
        expect(find.byType(StudyPanel).hitTestable(), findsOneWidget);
        await press(tester, LogicalKeyboardKey.escape);
        expect(container.read(quranSelectedAyahIdProvider), isNull);
        expect(find.byType(StudyPanel).hitTestable(), findsNothing);
        // Study mode stays on for the next ayah.
        container.read(quranSelectedAyahIdProvider.notifier).select(262);
        await tester.pumpAndSettle();
        expect(find.byType(StudyPanel).hitTestable(), findsOneWidget);
      },
      semanticsEnabled: false,
      variant: linux,
    );

    testWidgets(
      'the contents open beside the book, by button and by keys',
      (tester) async {
        final container = await open(tester, wide);
        final button = find.byIcon(FLucideIcons.tableOfContents);
        final panel = find.byType(QuranContentsPanel).hitTestable();
        container.read(quranContentsProvider.notifier).setOpen(open: false);
        await tester.pumpAndSettle();
        expect(panel, findsNothing);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
        expect(panel, findsOneWidget);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(panel, findsNothing);
        await press(
          tester,
          LogicalKeyboardKey.keyB,
          control: true,
          shift: true,
        );
        expect(panel, findsOneWidget);
      },
      semanticsEnabled: false,
      variant: linux,
    );

    testWidgets(
      'a narrow window shows the contents over the book',
      (tester) async {
        await open(tester, narrow);
        final button = find.byIcon(FLucideIcons.tableOfContents);
        final panel = find.byType(QuranContentsPanel);
        expect(panel, findsNothing);
        for (final close in [
          () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
          () => tester.tapAt(const Offset(4, 4)),
          () => tester.tap(find.byIcon(FLucideIcons.x).last),
        ]) {
          await tester.tap(button);
          await tester.pumpAndSettle();
          expect(panel, findsOneWidget);
          await close();
          await tester.pumpAndSettle();
          expect(panel, findsNothing);
        }
        expect(tester.takeException(), isNull);
      },
      semanticsEnabled: false,
      variant: linux,
    );

    testWidgets(
      'focus mode leaves only the book, and every way out works',
      (tester) async {
        final container = await open(tester, wide);
        final enter = find.byKey(const ValueKey('quran-focus-mode'));
        final leave = find.byKey(const ValueKey('quran-focus-mode-leave'));
        for (final (goIn, goOut) in [
          (() => tester.tap(enter), () => tester.tap(leave)),
          (
            () => tester.sendKeyEvent(LogicalKeyboardKey.keyF),
            () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
          ),
          (
            () => tester.sendKeyEvent(LogicalKeyboardKey.keyF),
            () => tester.sendKeyEvent(LogicalKeyboardKey.keyF),
          ),
        ]) {
          await goIn();
          await tester.pumpAndSettle();
          expect(container.read(focusModeProvider), isTrue);
          expect(find.byType(QuranHeaderWidget), findsNothing);
          expect(find.byType(MushafReader), findsOneWidget);
          await goOut();
          await tester.pumpAndSettle();
          expect(container.read(focusModeProvider), isFalse);
          expect(find.byType(QuranHeaderWidget), findsOneWidget);
        }
        expect(controller.currentPage, 41);
      },
      semanticsEnabled: false,
      variant: linux,
    );

    testWidgets(
      'the arrow keys move the page slider while it has the focus',
      (tester) async {
        await open(tester, wide);
        final slider = find.byKey(const ValueKey('quran-page-slider'));
        for (
          var i = 0;
          i < 40 &&
              FocusManager.instance.primaryFocus?.context
                      ?.findAncestorWidgetOfExactType<FSlider>() ==
                  null;
          i++
        ) {
          await press(tester, LogicalKeyboardKey.tab);
        }
        expect(slider, findsOneWidget);
        await press(tester, LogicalKeyboardKey.arrowLeft);
        // A twentieth of the Mushaf, where a page turn is two pages.
        expect(controller.currentPage, closeTo(71, 2));
        await press(tester, LogicalKeyboardKey.arrowRight);
        expect(controller.currentPage, closeTo(41, 2));
      },
      semanticsEnabled: false,
      variant: linux,
    );

    testWidgets(
      'the page slider opens the page it is let go on',
      (tester) async {
        await open(tester, wide);
        final slider = tester.getRect(
          find.byKey(const ValueKey('quran-page-slider')),
        );
        // The Mushaf starts on the right, so the left end is its last page.
        final thumb = slider.centerRight - const Offset(48, 0);
        final drag = await tester.startGesture(thumb);
        await drag.moveBy(const Offset(-40, 0));
        await drag.moveBy(Offset(-slider.width, 0));
        await tester.pump();
        expect(controller.currentPage, 41);
        await drag.up();
        await tester.pumpAndSettle();
        expect(controller.currentPage, greaterThan(600));
      },
      semanticsEnabled: false,
      variant: linux,
    );
  });
}

class _ReducedCommentary extends StatelessWidget {
  const _ReducedCommentary();
  @override
  Widget build(BuildContext context) => StudyContentSection<String>(
    asyncValue: const AsyncData('Loaded commentary'),
    contentKey: 'commentary',
    errorMessage: 'Error',
    emptyMessage: 'Empty',
    sourceSelector: const Text('Source'),
    contentBuilder: (data) => Text(data),
  );
}
