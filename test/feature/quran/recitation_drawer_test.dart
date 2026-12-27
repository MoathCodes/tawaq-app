import 'package:flutter/services.dart';
// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hivez_flutter/hivez_flutter.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/audio/audio_player_provider.dart';
import 'package:tawaq/core/audio/audio_service.dart';
import 'package:tawaq/core/audio/playback_state.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/feature/quran/data/sources/recitation_cache.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_models.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_settings.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_state.dart';
import 'package:tawaq/feature/quran/domain/models/reciter.dart';
import 'package:tawaq/feature/quran/domain/models/surah_timing.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/recitation_drawer.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/recitation_transport.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/recitation_transport_controls.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/segmented_seek_bar.dart';
import 'package:tawaq/hive/hive_registrar.g.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';
import 'package:tawaq/theme/tawaq_icons.dart';

import '../../core/audio/fake_audio_player.dart';

/// Minimal theme wrapper so the drawer surface renders without a full
/// ProviderScope. The animation tests only need widget geometry, not the
/// Riverpod-backed panel content.
Widget _wrap(Widget child, {TextDirection dir = TextDirection.ltr}) {
  final theme = buildAppTheme(
    palette: AppPalette.neutral,
    themeMode: ThemeMode.light,
    touch: false,
    textScale: 1,
  );
  return FTheme(
    data: theme,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Directionality(textDirection: dir, child: child),
      ),
    ),
  );
}

class _TestRecitationOfflineStore extends RecitationOfflineStore {
  @override
  Future<RecitationOfflineState> build() async =>
      const RecitationOfflineState(totalBytes: 2 * 1024 * 1024);
}

class _CountingRecitationOfflineStore extends RecitationOfflineStore {
  new(this.onBuild);

  final VoidCallback onBuild;

  @override
  Future<RecitationOfflineState> build() async {
    onBuild();
    return const RecitationOfflineState();
  }
}

class _ErroredRecitationOfflineStore extends RecitationOfflineStore {
  @override
  Future<RecitationOfflineState> build() async => const RecitationOfflineState(
    error: 'network failed',
    saveProgress: OfflineSaveSnapshot(
      reciterId: 1,
      moshafId: 1,
      surah: 1,
      progress: DownloadProgress(receivedBytes: 1, totalBytes: 2),
    ),
  );
}

class _OfflineStoreConsumer extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(recitationOfflineStoreProvider);
    return const SizedBox.shrink();
  }
}

void main() {
  testWidgets('reduced-motion drawer opens and closes without delayed access', (
    tester,
  ) async {
    var open = false;
    late StateSetter update;
    await tester.pumpWidget(
      _wrap(
        FAccessibilityScope(
          data: const FAccessibility(
            accessibleNavigation: false,
            motion: FAccessibilityMotion.reduced,
            focusHighlight: true,
          ),
          child: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return RecitationDrawerSurface(
                open: open,
                onClose: () {},
                child: const Text('Playback controls'),
              );
            },
          ),
        ),
      ),
    );
    update(() => open = true);
    await tester.pump();
    final surface = tester.state<RecitationDrawerSurfaceState>(
      find.byType(RecitationDrawerSurface),
    );
    expect(surface.controller.isCompleted, isTrue);
    expect(surface.controller.isAnimating, isFalse);
    expect(find.text('Playback controls'), findsOneWidget);
    update(() => open = false);
    await tester.pump();
    expect(surface.controller.isDismissed, isTrue);
    expect(find.text('Playback controls'), findsNothing);
  });
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    registerAudioServiceFallbacks();

    Hive
      ..init('./test/hive_test_db')
      ..registerAdapters();
  });

  test('offline retry and dismissal clear persistent errors', () async {
    final container = ProviderContainer(
      overrides: [
        recitationOfflineStoreProvider.overrideWith(
          _ErroredRecitationOfflineStore.new,
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(recitationOfflineStoreProvider.future);
    final store = container.read(recitationOfflineStoreProvider.notifier);

    store.beginSave();
    expect(container.read(recitationOfflineStoreProvider).value?.error, isNull);
    expect(
      container.read(recitationOfflineStoreProvider).value?.saveProgress,
      isNull,
    );

    store.setError('failed again');
    store.clearError();
    expect(container.read(recitationOfflineStoreProvider).value?.error, isNull);
  });

  group('skip-control RTL helpers', () {
    test('LTR: left slot is previous (skipBack + skipPrevious)', () {
      final left = leftSkipControl(
        isRtl: false,
        skipPrevious: () async {},
        skipNext: () async {},
        previousLabel: 'Previous',
        nextLabel: 'Next',
      );
      expect(left.icon, TawaqIcons.skipBack);
      expect(left.label, 'Previous');
    });

    test('LTR: right slot is next (skipForward + skipNext)', () {
      final right = rightSkipControl(
        isRtl: false,
        skipPrevious: () async {},
        skipNext: () async {},
        previousLabel: 'Previous',
        nextLabel: 'Next',
      );
      expect(right.icon, TawaqIcons.skipForward);
      expect(right.label, 'Next');
    });

    test('RTL: left slot is next action with left-pointing icon', () {
      final left = leftSkipControl(
        isRtl: true,
        skipPrevious: () async {},
        skipNext: () async {},
        previousLabel: 'Previous',
        nextLabel: 'Next',
      );
      expect(left.icon, TawaqIcons.skipBack);
      expect(left.label, 'Next');
    });

    test('RTL: right slot is previous action with right-pointing icon', () {
      final right = rightSkipControl(
        isRtl: true,
        skipPrevious: () async {},
        skipNext: () async {},
        previousLabel: 'Previous',
        nextLabel: 'Next',
      );
      expect(right.icon, TawaqIcons.skipForward);
      expect(right.label, 'Previous');
    });

    test('custom icons: ayah uses arrows by side', () {
      final left = leftSkipControl(
        isRtl: false,
        skipPrevious: () async {},
        skipNext: () async {},
        previousLabel: 'Previous ayah',
        nextLabel: 'Next ayah',
        icon: FLucideIcons.arrowLeft,
      );
      final right = rightSkipControl(
        isRtl: false,
        skipPrevious: () async {},
        skipNext: () async {},
        previousLabel: 'Previous ayah',
        nextLabel: 'Next ayah',
        icon: FLucideIcons.arrowRight,
      );
      expect(left.icon, FLucideIcons.arrowLeft);
      expect(right.icon, FLucideIcons.arrowRight);
    });

    test('RTL: icons stay side-pointing while actions mirror', () {
      final left = leftSkipControl(
        isRtl: true,
        skipPrevious: () async {},
        skipNext: () async {},
        previousLabel: 'Previous ayah',
        nextLabel: 'Next ayah',
        icon: FLucideIcons.arrowLeft,
      );
      final right = rightSkipControl(
        isRtl: true,
        skipPrevious: () async {},
        skipNext: () async {},
        previousLabel: 'Previous ayah',
        nextLabel: 'Next ayah',
        icon: FLucideIcons.arrowRight,
      );
      expect(left.icon, FLucideIcons.arrowLeft);
      expect(left.label, 'Next ayah');
      expect(right.icon, FLucideIcons.arrowRight);
      expect(right.label, 'Previous ayah');
    });

    test('LTR left + right slots dispatch to distinct actions', () {
      var previousCalls = 0;
      var nextCalls = 0;
      final left = leftSkipControl(
        isRtl: false,
        skipPrevious: () async => previousCalls++,
        skipNext: () async => nextCalls++,
        previousLabel: 'Previous',
        nextLabel: 'Next',
      );
      final right = rightSkipControl(
        isRtl: false,
        skipPrevious: () async => previousCalls++,
        skipNext: () async => nextCalls++,
        previousLabel: 'Previous',
        nextLabel: 'Next',
      );
      unawaited(left.onPress());
      unawaited(right.onPress());
      expect(previousCalls, 1);
      expect(nextCalls, 1);
    });

    test('RTL left + right slots dispatch to distinct actions (mirrored)', () {
      var previousCalls = 0;
      var nextCalls = 0;
      final left = leftSkipControl(
        isRtl: true,
        skipPrevious: () async => previousCalls++,
        skipNext: () async => nextCalls++,
        previousLabel: 'Previous',
        nextLabel: 'Next',
      );
      final right = rightSkipControl(
        isRtl: true,
        skipPrevious: () async => previousCalls++,
        skipNext: () async => nextCalls++,
        previousLabel: 'Previous',
        nextLabel: 'Next',
      );
      // In RTL the left slot is "next", the right slot is "previous".
      unawaited(left.onPress());
      unawaited(right.onPress());
      expect(nextCalls, 1);
      expect(previousCalls, 1);
    });
  });

  group('RecitationDrawerSurface animation', () {
    testWidgets('closed surface does not initialize offline storage', (
      tester,
    ) async {
      var scans = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            recitationOfflineStoreProvider.overrideWith(
              () => _CountingRecitationOfflineStore(() => scans++),
            ),
          ],
          child: _wrap(
            RecitationDrawerSurface(
              open: false,
              onClose: () {},
              child: const _OfflineStoreConsumer(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(scans, 0);
    });

    testWidgets('runs forward (0 -> 1) when opened', (tester) async {
      await tester.pumpWidget(
        _wrap(
          RecitationDrawerSurface(
            open: false,
            onClose: () {},
            child: const SizedBox(height: 100, width: 100),
          ),
        ),
      );
      await tester.pump();

      // Closed initially: controller at 0, no panel in tree.
      final stateClosed = tester.state<RecitationDrawerSurfaceState>(
        find.byType(RecitationDrawerSurface),
      );
      expect(stateClosed.controller.value, 0);
      expect(find.byType(SizedBox), findsWidgets);

      // Swap to open and pump partway through the forward animation.
      await tester.pumpWidget(
        _wrap(
          RecitationDrawerSurface(
            open: true,
            onClose: () {},
            child: const SizedBox(height: 100, width: 100),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      final stateOpen = tester.state<RecitationDrawerSurfaceState>(
        find.byType(RecitationDrawerSurface),
      );
      // Forward animation has advanced past 0.
      expect(stateOpen.controller.value, greaterThan(0));
      expect(stateOpen.controller.value, lessThanOrEqualTo(1));

      // Let the forward animation finish.
      await tester.pumpAndSettle();
      expect(stateOpen.controller.value, 1);
    });

    testWidgets('runs reverse (1 -> 0) when closed', (tester) async {
      // Start open so the controller initializes at 1.
      await tester.pumpWidget(
        _wrap(
          RecitationDrawerSurface(
            open: true,
            onClose: () {},
            child: const SizedBox(height: 100, width: 100),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final stateOpen = tester.state<RecitationDrawerSurfaceState>(
        find.byType(RecitationDrawerSurface),
      );
      expect(stateOpen.controller.value, 1);

      // Close and pump partway through the reverse animation.
      await tester.pumpWidget(
        _wrap(
          RecitationDrawerSurface(
            open: false,
            onClose: () {},
            child: const SizedBox(height: 100, width: 100),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      final stateClosing = tester.state<RecitationDrawerSurfaceState>(
        find.byType(RecitationDrawerSurface),
      );
      // Reverse animation has started: value dropped below 1 but above 0.
      expect(stateClosing.controller.value, lessThan(1));
      expect(stateClosing.controller.value, greaterThanOrEqualTo(0));

      // Let the reverse animation finish.
      await tester.pumpAndSettle();
      expect(stateClosing.controller.value, 0);
    });

    testWidgets('scrim tap calls onClose only while open', (tester) async {
      var closeCalls = 0;
      await tester.pumpWidget(
        _wrap(
          RecitationDrawerSurface(
            open: true,
            onClose: () => closeCalls++,
            child: const SizedBox(height: 100, width: 100),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the scrim (the ColoredBox filling the stack behind the panel).
      await tester.tap(find.byType(ColoredBox).first);
      await tester.pumpAndSettle();
      expect(closeCalls, 1);
    });

    testWidgets('RTL directionality does not throw and animates open', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          Directionality(
            textDirection: TextDirection.rtl,
            child: RecitationDrawerSurface(
              open: true,
              onClose: () {},
              child: const SizedBox(height: 100, width: 100),
            ),
          ),
          dir: TextDirection.rtl,
        ),
      );
      await tester.pumpAndSettle();
      final state = tester.state<RecitationDrawerSurfaceState>(
        find.byType(RecitationDrawerSurface),
      );
      expect(state.controller.value, 1);
    });
  });

  group('cache management tile', () {
    late FakeAudioStreamHandles handles;
    late TawaqAudioService audioService;

    setUp(() {
      handles = buildFakeAudioPlayer();
      audioService = TawaqAudioService(player: handles.player);
    });

    tearDown(() async {
      await handles.dispose();
      await audioService.dispose();
    });

    Widget scopeWrap(
      Widget child, {
      Widget? instead,
      Locale locale = const Locale('en'),
      VoidCallback? onGoToQuran,
      RecitationController Function()? playback,
    }) {
      final theme = buildAppTheme(
        palette: AppPalette.neutral,
        themeMode: ThemeMode.light,
        touch: false,
        textScale: 1,
      );
      return ProviderScope(
        overrides: [
          recitationDrawerProvider.overrideWith(
            _TestRecitationDrawerNotifier.new,
          ),
          recitationControllerProvider.overrideWith(
            playback ?? _TestRecitationControllerNotifier.new,
          ),
          recitationSettingsProvider.overrideWith(
            _TestRecitationSettingsNotifier.new,
          ),
          quranScreenSettingsProvider.overrideWith(
            _TestQuranScreenSettingsNotifier.new,
          ),
          quranMushafControllerProvider.overrideWithValue(
            MushafReaderController.withRepository(repository: _FakeRepo()),
          ),
          recitationDownloadProgressProvider.overrideWithValue(null),
          audioSessionProvider.overrideWithValue(const AudioSessionSnapshot()),
          recitationOfflineStoreProvider.overrideWith(
            _TestRecitationOfflineStore.new,
          ),
          recitersProvider.overrideWithValue(const AsyncData(<Reciter>[])),
          localeProvider.overrideWith(_TestLocaleNotifier.new),
          tawaqAudioServiceProvider.overrideWithValue(audioService),
        ],
        child: FTheme(
          data: theme,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: locale,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MediaQuery(
              data: MediaQueryData(size: Size(400, 1600)),
              child: Scaffold(
                body: SizedBox(
                  width: 400,
                  child:
                      instead ??
                      RecitationDrawerOverlay(onGoToQuran: onGoToQuran),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets(
      'Go to Quran closes the overlay before routing and preserves the destination route',
      (tester) async {
        tester.view.physicalSize = const Size(400, 2000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final playback = _NavigableRecitationController();
        var routed = false;
        late BuildContext destination;
        await tester.pumpWidget(
          scopeWrap(
            const SizedBox.shrink(),
            playback: () => playback,
            onGoToQuran: () {
              final context = tester.element(
                find.byType(RecitationDrawerOverlay),
              );
              expect(
                ProviderScope.containerOf(context)
                    .read(recitationDrawerProvider),
                isFalse,
              );
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) {
                    destination = context;
                    return const Scaffold(
                      body: Text('Quran destination fixture'),
                    );
                  },
                ),
              );
              routed = true;
            },
          ),
        );
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.bySemanticsLabel(l10n.quranRecitationGoToQuran));
        await tester.pumpAndSettle();
        expect(routed, isTrue);
        expect(playback.navigationCount, 1);
        expect(find.text('Quran destination fixture'), findsOneWidget);
        expect(ModalRoute.of(destination)?.isCurrent, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a failed start offers a retry in place of the empty list', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final playback = _FailedRecitationController();
      await tester.pumpWidget(
        scopeWrap(const SizedBox.shrink(), playback: () => playback),
      );
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        find.text(l10n.quranRecitationInitializationFailed),
        findsOneWidget,
      );
      expect(find.text(l10n.globalPlaybackChooseReciter), findsNothing);
      await tester.tap(find.text(l10n.quranRecitationRetryInitialization));
      await tester.pumpAndSettle();
      expect(playback.retries, 1);
    });

    for (final (language, leftIsNext) in [('en', false), ('ar', true)]) {
      testWidgets('title-bar skips match the open player in $language', (
        tester,
      ) async {
        await tester.pumpWidget(
          scopeWrap(
            const SizedBox.shrink(),
            // As in the title bar, whose side is fixed for window controls.
            instead: const Directionality(
              textDirection: TextDirection.ltr,
              child: Center(child: RecitationTransport()),
            ),
            locale: Locale(language),
            playback: _PlayingRecitationController.new,
          ),
        );
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(Locale(language));
        final controls = tester.widget<RecitationTransportControls>(
          find.byType(RecitationTransportControls),
        );
        expect(controls.showSkip, isTrue);
        expect(
          (controls.leftSlot.label, controls.rightSlot.label),
          (
            leftIsNext
                ? l10n.quranRecitationNextSurah
                : l10n.quranRecitationPreviousSurah,
            leftIsNext
                ? l10n.quranRecitationPreviousSurah
                : l10n.quranRecitationNextSurah,
          ),
        );
      });
    }

    testWidgets('the seek bar stays on the ayah that finished', (tester) async {
      tester.view.physicalSize = const Size(400, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        scopeWrap(
          const SizedBox.shrink(),
          playback: _FinishedAyahController.new,
        ),
      );
      await tester.pumpAndSettle();
      final bar = tester.widget<SegmentedSeekBar>(
        find.byType(SegmentedSeekBar),
      );
      expect(segmentIndexForPosition(bar.segments, bar.position), 1);
    });

    testWidgets('Escape closes the player', (tester) async {
      tester.view.physicalSize = const Size(400, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(scopeWrap(const SizedBox.shrink()));
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(RecitationDrawerOverlay)),
      );
      expect(container.read(recitationDrawerProvider), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(container.read(recitationDrawerProvider), isFalse);
    });

    testWidgets('shows cache tile with formatted total bytes', (tester) async {
      tester.view.physicalSize = const Size(400, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(scopeWrap(const SizedBox.shrink()));
      await tester.pump();
      await tester.pumpAndSettle(const Duration(seconds: 1));

      expect(find.byType(RecitationDrawerOverlay), findsOneWidget);
      expect(find.text('Offline files'), findsOneWidget);
      expect(find.textContaining('2 MB'), findsOneWidget);
    });

    testWidgets('opens offline files dialog when cache tile tapped', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(scopeWrap(const SizedBox.shrink()));
      await tester.pump();
      await tester.pumpAndSettle(const Duration(seconds: 1));

      await tester.tap(find.text('Offline files'));
      await tester.pump();
      await tester.pumpAndSettle(const Duration(seconds: 1));

      expect(find.byType(TawaqDialogShell), findsOneWidget);
    });
  });
}

class _TestRecitationDrawerNotifier extends RecitationDrawer {
  @override
  bool build() => true;
}

class _TestRecitationControllerNotifier extends RecitationController {
  @override
  RecitationState build() => const RecitationState();
}

class _PlayingRecitationController extends RecitationController {
  @override
  RecitationState build() => const RecitationState(
    active: true,
    surah: 2,
    moshaf: _moshaf,
    reciter: Reciter(id: 1, name: 'Test reciter', moshaf: [_moshaf]),
  );

  static const _moshaf = Moshaf(
    id: 1,
    name: 'Hafs',
    server: '',
    surahList: [1, 2, 3],
    surahTotal: 3,
  );
}

/// Ayah 1 has finished, and the player stopped a little inside ayah 2.
class _FinishedAyahController extends RecitationController {
  @override
  RecitationState build() => const RecitationState(
    status: RecitationStatus.ended,
    active: true,
    surah: 2,
    moshaf: _PlayingRecitationController._moshaf,
    reciter: Reciter(
      id: 1,
      name: 'Test reciter',
      moshaf: [_PlayingRecitationController._moshaf],
    ),
    rangeFrom: AyahReference(surah: 2, ayah: 1),
    rangeTo: AyahReference(surah: 2, ayah: 1),
    position: Duration(milliseconds: 5080),
    duration: Duration(seconds: 10),
  );

  @override
  SurahTiming get currentTiming => const SurahTiming(
    surah: 2,
    readId: 1,
    ayat: [
      AyahTiming(ayah: 1, startMs: 0, endMs: 5000),
      AyahTiming(ayah: 2, startMs: 5000, endMs: 10000),
    ],
  );
}

class _FailedRecitationController extends RecitationController {
  int retries = 0;

  @override
  RecitationState build() => const RecitationState(
    initializationStatus: RecitationInitializationStatus.failed,
  );

  @override
  Future<void> retryInitialization() async => retries++;
}

class _TestRecitationSettingsNotifier extends RecitationSettingsNotifier {
  @override
  Future<RecitationSettings> build() async => RecitationSettings.initial();
}

class _TestQuranScreenSettingsNotifier extends QuranScreenSettingsNotifier {
  @override
  Future<QuranScreenState> build() async => QuranScreenState.initial();
}

class _FakeRepo implements IQuranRepository {
  @override
  Future<void> ensureReady() async {}

  @override
  Future<List<Surah>> getAllSurahs() async => [];

  @override
  Future<Ayah> getAyah(int ayahId, [bool removeNewLines = true]) async =>
      throw UnimplementedError();

  @override
  Future<Ayah> getAyahBySurah(
    int surah,
    int ayahInSurah, [
    bool removeNewLines = true,
  ]) async => throw UnimplementedError();

  @override
  Future<String> getBasmalah() async => '';

  @override
  String? getBasmalahSync() => null;

  @override
  Future<Juz> getJuz(int number) async => throw UnimplementedError();

  @override
  Future<List<Juz>> getJuzs() async => [];

  @override
  Map<int, Juz> getJuzsSync() => {};

  @override
  Future<int> getJuzStartPage(int juzNumber) async => 1;

  @override
  Juz? getJuzSync(int number) => null;

  @override
  ({int startAyahId, int endAyahId})? juzAyahBounds(int juzNumber) => null;

  @override
  Future<Hizb> getHizb(int number) async => throw UnimplementedError();

  @override
  Future<List<Hizb>> getHizbs() async => [];

  @override
  Map<int, Hizb> getHizbsSync() => {};

  @override
  Future<int> getHizbStartPage(int hizbNumber) async => 1;

  @override
  Hizb? getHizbSync(int number) => null;

  @override
  ({int startAyahId, int endAyahId})? hizbAyahBounds(int hizbNumber) => null;

  @override
  Future<QuranPage> getPage(int page) async => QuranPage(
    pageNumber: page,
    glyphText: '',
    surahs: const [],
    juzNumber: 1,
  );

  @override
  QuranPage? peekCachedPage(int page) => null;

  @override
  Future<int> getPageForAyah(int ayahId) async => 1;

  @override
  Future<int> getStartPageForSurah(int surahNumber) async => 1;

  @override
  Future<Surah?> getSurah(int number) async => null;

  @override
  List<Surah> getSurahsSync() => [];

  @override
  Surah? getSurahSync(int number) => null;

  @override
  Future<List<Ayah>> searchAyahs(
    String query, {
    int? surahNumber,
    int maxResults = 100,
  }) async => [];

  @override
  Future<void> warmUpSearchIndex() async {}

  bool isReady() => true;
}

class _TestLocaleNotifier extends LocaleNotifier {
  @override
  Future<String> build() async => 'en';
}

class _NavigableRecitationController extends _TestRecitationControllerNotifier {
  int navigationCount = 0;
  @override
  RecitationState build() => const RecitationState(
    surah: 2,
    reciter: Reciter(id: 1, name: 'Test reciter', moshaf: []),
  );
  @override
  Future<void> goToPlaybackInMushaf() async {
    navigationCount++;
  }
}
