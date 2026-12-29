// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/audio/audio_player_provider.dart';
import 'package:tawaq/core/audio/playback_state.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_models.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_state.dart';
import 'package:tawaq/feature/quran/domain/models/reciter.dart';
import 'package:tawaq/feature/quran/domain/models/surah_timing.dart';
import 'package:tawaq/feature/quran/domain/services/recitation_state_machine.dart';
import 'package:tawaq/feature/quran/domain/services/recitation_timeline.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/recitation_drawer.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

import '../../support/quran_study_harness.dart' show loadStudyFonts;

void main() {
  late MushafReaderController mushaf;
  late _Recitation recitation;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    mushaf = MushafReaderController();
    await mushaf.ensureReady();
    await loadStudyFonts();
  });
  tearDownAll(() => mushaf.dispose());

  Future<ProviderContainer> open(
    WidgetTester tester, {
    RecitationState? state,
  }) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    recitation = _Recitation(state ?? _playing);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recitationControllerProvider.overrideWith(() => recitation),
          recitationHasAyahTimingProvider.overrideWithValue(true),
          quranScreenSettingsProvider.overrideWith(_Settings.new),
          quranMushafControllerProvider.overrideWithValue(mushaf),
          recitationDownloadProgressProvider.overrideWithValue(null),
          audioSessionProvider.overrideWithValue(const AudioSessionSnapshot()),
        ],
        child: FTheme(
          data: buildAppTheme(
            palette: AppPalette.manuscript,
            themeMode: ThemeMode.light,
            touch: false,
            textScale: 1,
          ),
          // Arabic leaves out the translation, which needs a download.
          child: const MaterialApp(
            locale: Locale('ar'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Stack(
                children: [ListeningViewOverlay(), RecitationDrawerOverlay()],
              ),
            ),
          ),
        ),
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ListeningViewOverlay)),
    );
    container.read(listeningViewProvider.notifier).open();
    await tester.pumpAndSettle();
    return container;
  }

  Finder ayah(int number) => find.byWidgetPredicate(
    (widget) =>
        widget is Text &&
        (widget.data?.endsWith(' ${number.toHinduArabic()}') ?? false),
  );
  final close = find.byKey(const ValueKey('listening-view-close'));
  final back = find.byKey(const ValueKey('listening-view-back'));

  testWidgets('follows the reciter, near and far', (tester) async {
    await open(tester);
    expect(ayah(1), findsOneWidget);

    recitation.moveTo(2);
    await tester.pumpAndSettle();
    final near = tester.getCenter(ayah(2)).dy;

    recitation.moveTo(250);
    await tester.pumpAndSettle();
    final far = tester.getCenter(ayah(250)).dy;

    expect(near, inInclusiveRange(100, 500));
    expect(far, inInclusiveRange(100, 500));
    // Only the text around the reciter is laid out.
    expect(ayah(100), findsNothing);

    recitation.moveTo(286);
    await tester.pumpAndSettle();
    expect(tester.getCenter(ayah(286)).dy, inInclusiveRange(100, 650));
  });

  testWidgets('stays on the recited ayah in the pause after it', (
    tester,
  ) async {
    await open(tester, state: _playing.copyWith(currentAyah: 112));
    Color? ink(int number) {
      final rich = tester.widget<RichText>(
        find.descendant(of: ayah(number), matching: find.byType(RichText)),
      );
      return rich.text.style?.color;
    }

    recitation.playTo(const Duration(milliseconds: 1119000));
    await tester.pumpAndSettle();
    final place = tester.getCenter(ayah(112));
    final (lit, dim) = (ink(112), ink(113));
    expect(lit, isNot(dim));

    recitation.playTo(const Duration(milliseconds: 1119700));
    await tester.pumpAndSettle();
    expect(ayah(112), findsOneWidget);
    expect(tester.getCenter(ayah(112)), place);
    expect(ink(112), lit);
    expect(ink(113), dim);

    recitation.playTo(const Duration(milliseconds: 1120000));
    await tester.pumpAndSettle();
    expect(ink(112), dim);
    expect(ink(113), lit);
  });

  for (final (name, scroll) in [
    (
      'dragging',
      (WidgetTester tester) => tester.drag(ayah(20), const Offset(0, -900)),
    ),
    (
      'the wheel',
      (WidgetTester tester) => tester.sendEventToBinding(
        PointerScrollEvent(
          position: tester.getCenter(ayah(20)),
          scrollDelta: const Offset(0, 900),
        ),
      ),
    ),
  ]) {
    testWidgets('$name away stops following until asked back', (tester) async {
      await open(tester, state: _playing.copyWith(currentAyah: 20));
      expect(back, findsNothing);

      await scroll(tester);
      await tester.pumpAndSettle();
      expect(back, findsOneWidget);

      recitation.moveTo(21);
      await tester.pumpAndSettle();
      expect(back, findsOneWidget);

      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(back, findsNothing);
      expect(tester.getCenter(ayah(21)).dy, inInclusiveRange(100, 500));
    });
  }

  testWidgets('pressing an ayah moves the reciter to it', (tester) async {
    await open(tester);
    await tester.tap(ayah(2));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(recitation.soughtTo, const Duration(seconds: 10));
  });

  testWidgets('closes with its button and with Escape', (tester) async {
    final container = await open(tester);
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(close, findsNothing);

    container.read(listeningViewProvider.notifier).open();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(close, findsNothing);
  });

  testWidgets('Escape closes the player over it first', (tester) async {
    final container = await open(tester);
    container.read(recitationDrawerProvider.notifier).open();
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(container.read(recitationDrawerProvider), isFalse);
    expect(close, findsOneWidget);
  });

  testWidgets('Go to Quran in the player over it shows the Quran', (
    tester,
  ) async {
    final container = await open(tester);
    container.read(recitationDrawerProvider.notifier).open();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(FLucideIcons.bookOpen));
    await tester.pumpAndSettle();
    expect(container.read(recitationDrawerProvider), isFalse);
    expect(container.read(listeningViewProvider), isFalse);
  });

  testWidgets('never shows the Hafs text for another riwayah', (tester) async {
    final container = await open(
      tester,
      state: _playing.copyWith(moshaf: _moshaf('ورش عن نافع')),
    );
    expect(ayah(1), findsNothing);
    expect(container.read(listeningViewProvider), isFalse);
  });

  testWidgets('shows only the ayat of a range', (tester) async {
    await open(
      tester,
      state: _playing.copyWith(
        rangeFrom: const AyahReference(surah: 2, ayah: 5),
        rangeTo: const AyahReference(surah: 2, ayah: 6),
        currentAyah: 5,
      ),
    );
    expect(ayah(4), findsNothing);
    expect(ayah(5), findsOneWidget);
    expect(ayah(6), findsOneWidget);
    expect(ayah(7), findsNothing);
  });
}

Moshaf _moshaf(String name) => Moshaf(
  id: 1,
  name: name,
  server: '',
  surahList: const [1, 2, 3],
  surahTotal: 3,
);

final _playing = RecitationState(
  active: true,
  surah: 2,
  currentAyah: 1,
  moshaf: _moshaf('حفص عن عاصم'),
  reciter: const Reciter(id: 1, name: 'Reciter', moshaf: []),
);

class _Recitation extends RecitationController {
  new(this._initial);

  final RecitationState _initial;
  Duration? soughtTo;

  @override
  RecitationState build() => _initial;

  void moveTo(int ayah) => state = state.copyWith(currentAyah: ayah);

  /// Moves the player to [position], as its position ticks do.
  void playTo(Duration position) => state = transition(
    state.copyWith(status: RecitationStatus.playing),
    AudioPosition(position),
    timeline: timelineFor(state, currentTiming),
    defaultAyahRepeatCount: 1,
    defaultRangeRepeatCount: 1,
  ).state;

  @override
  SurahTiming get currentTiming => SurahTiming(
    surah: 2,
    readId: 1,
    ayat: [
      for (var ayah = 1; ayah <= 286; ayah++)
        AyahTiming(
          ayah: ayah,
          startMs: (ayah - 1) * 10000,
          // A pause before the next ayah, as in most real timings.
          endMs: ayah * 10000 - 500,
        ),
    ],
  );

  @override
  Future<void> seekTo(Duration position) async => soughtTo = position;
}

class _Settings extends QuranScreenSettingsNotifier {
  @override
  Future<QuranScreenState> build() async => QuranScreenState.initial();
}
