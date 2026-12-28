// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/app/jump/jump_box.dart';
import 'package:tawaq/app/jump/jump_items.dart';
import 'package:tawaq/app/shell/shell_shortcut_scope.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_session_state.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_search_results.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/settings/data/models/theme_prefs.dart';
import 'package:tawaq/feature/settings/presentation/provider/theme_settings_provider.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

class _Mushaf extends Mock implements MushafReaderController {}

class _Settings extends QuranScreenSettingsNotifier {
  @override
  Future<QuranScreenState> build() async =>
      QuranScreenState.initial().copyWith(lastPageNumber: 77);
}

class _Theme extends ThemeNotifier {
  @override
  Future<ThemePrefs> build() async => ThemePrefs.defaults();
}

const _sleep = FortressCategory(
  chapterId: 29,
  title: 'أَذْكَارُ النَّوْمِ',
  recurrence: null,
  supplicationCount: 13,
);

void main() {
  late _Mushaf mushaf;
  late GoRouter router;
  late ProviderContainer container;

  setUp(() {
    mushaf = _Mushaf();
    when(
      () => mushaf.search(
        any(),
        maxSurahs: any(named: 'maxSurahs'),
        maxAyahs: any(named: 'maxAyahs'),
      ),
    ).thenAnswer(
      (call) async => call.positionalArguments.first == 'kahf'
          ? [
              QuranSearchResult(
                QuranSearchKind.surah,
                18,
                surah: Surah(
                  number: 18,
                  glyph: '',
                  hasBasmalah: true,
                  nameEnglish: 'Al-Kahf',
                  nameArabic: 'سُورَةُ ٱلْكَهْفِ',
                  startPage: 293,
                ),
              ),
            ]
          : const [],
    );
    when(() => mushaf.getStartPageForSurah(18)).thenAnswer((_) async => 293);
  });

  Future<void> show(
    WidgetTester tester, {
    String language = 'en',
    Size size = const Size(1200, 860),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    container = ProviderContainer(
      overrides: [
        quranMushafControllerProvider.overrideWithValue(mushaf),
        quranScreenSettingsProvider.overrideWith(_Settings.new),
        themeProvider.overrideWith(_Theme.new),
        fortressRecommendedCategoriesProvider.overrideWithValue(const [_sleep]),
        fortressSearchResultsProvider.overrideWith(
          (ref, query) async => query == 'النوم'
              ? const FortressSearchResults(
                  titles: [_sleep],
                  contents: [],
                  totalTitles: 1,
                  totalContents: 0,
                )
              : FortressSearchResults.empty,
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(quranScreenSettingsProvider.future);
    router = GoRouter(
      initialLocation: '/home',
      routes: [
        ShellRoute(
          builder: (_, _, child) => ShellShortcutScope(child: child),
          routes: [
            for (final path in [
              '/home',
              '/prayer',
              '/prayer/log',
              '/quran',
              '/hadith',
              '/muslim_fortress',
              '/settings',
            ])
              GoRoute(
                path: path,
                builder: (_, state) => Center(child: Text('at ${state.uri}')),
              ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          locale: Locale(language),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (_, child) => FTheme(
            data: buildAppTheme(
              palette: AppPalette.manuscript,
              themeMode: ThemeMode.dark,
              touch: false,
              textScale: 1,
            ),
            child: FToaster(child: Material(child: child)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(key);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const ValueKey('jump-field')), text);
    await tester.pump(kJumpDebounce * 2);
    await tester.pumpAndSettle();
  }

  final desktop = TargetPlatformVariant.only(TargetPlatform.linux);

  for (final size in [const Size(1200, 860), const Size(390, 760)]) {
    testWidgets('opens and closes every way at $size', (tester) async {
      await show(tester, size: size);
      final box = find.byType(JumpBox);
      final ways = <String, Future<void> Function()>{
        'the shortcut again': () => press(tester, LogicalKeyboardKey.keyK),
        'Escape': () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        'the cross': () => tester.tap(find.bySemanticsLabel('Close').last),
        'a click outside': () =>
            tester.tapAt(Offset(size.width / 2, size.height - 3)),
        'Back': () async {
          await tester.binding.handlePopRoute();
        },
      };
      for (final MapEntry(key: way, value: close) in ways.entries) {
        await press(tester, LogicalKeyboardKey.keyK);
        expect(box, findsOneWidget, reason: 'before $way');
        await close();
        await tester.pumpAndSettle();
        expect(box, findsNothing, reason: way);
        expect(find.text('at /home'), findsOneWidget, reason: way);
      }
      // A page without a search of its own answers Ctrl+F with the box.
      await press(tester, LogicalKeyboardKey.keyF);
      expect(box, findsOneWidget);
      expect(tester.takeException(), isNull);
    }, variant: desktop);
  }

  testWidgets('starts with what to go on with', (tester) async {
    await show(tester);
    await press(tester, LogicalKeyboardKey.keyK);
    expect(find.text('Continue reading'), findsOneWidget);
    expect(find.text('Page 77'), findsOneWidget);
    expect(find.text(_sleep.title), findsOneWidget);
    expect(find.text('Prayer log'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
    expect(find.text('at /quran?page=77'), findsOneWidget);
  }, variant: desktop);

  testWidgets('Enter opens the first result and arrows choose another', (
    tester,
  ) async {
    await show(tester);
    await press(tester, LogicalKeyboardKey.keyK);
    await type(tester, 'kahf');
    expect(find.text('Surah Al-Kahf'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
    expect(find.text('at /quran?page=293'), findsOneWidget);

    await press(tester, LogicalKeyboardKey.keyK);
    await type(tester, 'location');
    // Down to the hadith search, then back up to the setting.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
    expect(find.text('at /settings?tab=location'), findsOneWidget);
  }, variant: desktop);

  testWidgets('Enter pressed before the results are in waits for them', (
    tester,
  ) async {
    await show(tester);
    await press(tester, LogicalKeyboardKey.keyK);
    await tester.enterText(find.byKey(const ValueKey('jump-field')), 'kahf');
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pump(kJumpDebounce * 2);
    await tester.pumpAndSettle();
    expect(find.text('at /quran?page=293'), findsOneWidget);
  }, variant: desktop);

  testWidgets('an early Enter never sends the words to the hadith service', (
    tester,
  ) async {
    await show(tester);
    await press(tester, LogicalKeyboardKey.keyK);
    await tester.enterText(find.byKey(const ValueKey('jump-field')), 'kahff');
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pump(kJumpDebounce * 2);
    await tester.pumpAndSettle();
    expect(find.text('at /home'), findsOneWidget);
    // Now the row is on screen, and Enter chooses it.
    expect(find.text('Search hadith for “kahff”'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
    expect(find.text('at /hadith'), findsOneWidget);
  }, variant: desktop);

  testWidgets('the hadith search looks in hadiths after explanations', (
    tester,
  ) async {
    await show(tester);
    final hold = container.listen(hadithSessionControllerProvider, (_, _) {});
    addTearDown(hold.close);
    await container
        .read(hadithSessionControllerProvider.notifier)
        .setTarget(HadithSearchTarget.prose);
    await press(tester, LogicalKeyboardKey.keyK);
    await type(tester, 'kahff');
    await tester.tap(find.text('Search hadith for “kahff”'));
    await tester.pumpAndSettle();
    final session = container.read(hadithSessionControllerProvider);
    expect(session.target, HadithSearchTarget.records);
    expect(session.query, 'kahff');
  }, variant: desktop);

  testWidgets('a surah is named once in Arabic', (tester) async {
    await show(tester, language: 'ar');
    await press(tester, LogicalKeyboardKey.keyK);
    await type(tester, 'kahf');
    expect(find.text('سُورَةُ ٱلْكَهْفِ'), findsOneWidget);
  }, variant: desktop);

  testWidgets('a chapter opens in the Fortress', (tester) async {
    await show(tester, language: 'ar');
    await press(tester, LogicalKeyboardKey.keyK);
    await type(tester, 'النوم');
    await tester.tap(find.text(_sleep.title));
    await tester.pumpAndSettle();
    expect(find.text('at /muslim_fortress'), findsOneWidget);
    expect(
      container.read(fortressScreenControllerProvider).selectedChapterId,
      _sleep.chapterId,
    );
  }, variant: desktop);

  testWidgets('stays shut while another dialog is open', (tester) async {
    await show(tester);
    final context = tester.element(find.text('at /home'));
    showDialog<void>(
      context: context,
      builder: (_) => const Text('another dialog'),
    ).ignore();
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.keyK);
    expect(find.byType(JumpBox), findsNothing);
    expect(find.text('another dialog'), findsOneWidget);
  }, variant: desktop);

  test('pages are found in either language', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final ar = lookupAppLocalizations(const Locale('ar'));
    List<String> titles(AppLocalizations l10n, String query) => [
      for (final item in jumpPageMatches(l10n, query, canSwitchTheme: true))
        item.title,
    ];
    expect(titles(en, 'prayer log'), ['Prayer log']);
    expect(titles(en, 'سجل'), contains('Prayer log'));
    expect(titles(ar, 'settings'), contains(ar.settings));
    expect(titles(ar, 'الاعدادات'), contains(ar.settings));
    expect(titles(en, 'theme'), contains(en.shortcutToggleThemeLabel));
    expect(
      jumpPageMatches(
        en,
        'theme',
        canSwitchTheme: false,
      ).where((item) => item.id == 'action-theme'),
      isEmpty,
    );
    expect(titles(en, '   '), isEmpty);
  });
}
