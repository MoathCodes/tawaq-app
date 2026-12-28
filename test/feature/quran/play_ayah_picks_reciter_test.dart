import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_models.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_settings.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_state.dart';
import 'package:tawaq/feature/quran/domain/models/reciter.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/ayah_selection_actions.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

class _Mushaf extends Mock implements MushafReaderController {}

class _Selected extends QuranSelectedAyahId {
  @override
  int? build() => 2;
}

class _Settings extends RecitationSettingsNotifier {
  @override
  Future<RecitationSettings> build() async => const RecitationSettings();
}

const _moshaf = Moshaf(
  id: 1,
  name: 'Hafs',
  server: 'https://example.com/',
  surahList: [1],
  surahTotal: 1,
  timingReadId: 1,
);
const _reciter = Reciter(id: 1, name: 'Reciter', moshaf: [_moshaf]);

class _Player extends RecitationController {
  final played = <(int, int?)>[];

  @override
  RecitationState build() => const RecitationState();

  @override
  Future<bool> playRange({
    required Reciter reciter,
    required Moshaf moshaf,
    required int surah,
    required int startAyah,
    required int endAyah,
  }) async {
    played.add((startAyah, endAyah));
    return true;
  }

  @override
  Future<void> playFromRangePreset({
    required RangeScopePreset preset,
    required Reciter reciter,
    required Moshaf moshaf,
    required AyahReference from,
    AyahReference? to,
  }) async {
    expect(preset, RangeScopePreset.continueFromHere);
    played.add((from.ayah, null));
  }
}

void main() {
  final untimed = _moshaf.copyWith(timingReadId: null);
  for (final (choice, ayah, moshaf, played) in [
    ('Play this ayah', 2, _moshaf, [(2, 2)]),
    // Goes on into the surahs that follow.
    ('Play from here', 2, _moshaf, [(2, null)]),
    // The start of a file needs no ayah timings.
    ('Play from here', 1, untimed, [(1, null)]),
    ('Play from here', 2, untimed, <(int, int?)>[]),
  ]) {
    testWidgets('$choice at ayah $ayah once a reciter is chosen, '
        '${moshaf.hasTiming ? 'with' : 'without'} timings', (tester) async {
      tester.view.physicalSize = const Size(900, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final player = _Player();
      SelectedRecitation? selected;
      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            recitationControllerProvider.overrideWith(() => player),
            recitationSettingsProvider.overrideWith(_Settings.new),
            recitersProvider.overrideWith((ref) async => const [_reciter]),
            selectedRecitationProvider.overrideWith((ref) async => selected),
            quranMushafControllerProvider.overrideWithValue(_Mushaf()),
            quranSelectedAyahIdProvider.overrideWith(_Selected.new),
            quranSelectedAyahProvider.overrideWithValue(
              AsyncData(
                Ayah(
                  ayahId: 2,
                  juz: 1,
                  page: 1,
                  surahNumber: 1,
                  numberInSurah: ayah,
                  text: '',
                  textPlain: '',
                ),
              ),
            ),
          ],
          child: FTheme(
            data: buildAppTheme(
              palette: AppPalette.neutral,
              themeMode: ThemeMode.light,
              touch: false,
              textScale: 1,
            ),
            child: FToaster(
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Builder(
                  builder: (context) {
                    container = ProviderScope.containerOf(context);
                    return Align(
                      alignment: Alignment.topCenter,
                      child: Consumer(
                        builder: (_, ref, _) => AyahActionsCard(
                          ayah: ref.watch(quranSelectedAyahProvider).value!,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Play'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(TawaqDialogShell), findsOneWidget);
      expect(player.played, isEmpty);

      selected = (reciter: _reciter, moshaf: moshaf);
      container.invalidate(selectedRecitationProvider);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));

      expect(player.played, played);
      expect(tester.takeException(), isNull);
      // Lets a message leave, so no timer outlives the test.
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
    });
  }
}
