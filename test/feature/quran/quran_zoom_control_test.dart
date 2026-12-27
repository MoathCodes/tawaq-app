// The override belongs to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/scale/quran_zoom_control.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

class _Settings extends QuranScreenSettingsNotifier {
  @override
  Future<QuranScreenState> build() async => QuranScreenState.initial();
}

void main() {
  for (final held in [
    const Duration(milliseconds: 40),
    const Duration(milliseconds: 300),
  ]) {
    testWidgets('a ${held.inMilliseconds} ms click on the zoom track zooms', (
      tester,
    ) async {
      final container = ProviderContainer(
        overrides: [quranScreenSettingsProvider.overrideWith(_Settings.new)],
      );
      addTearDown(container.dispose);
      container.listen(quranScreenSettingsProvider, (_, _) {});
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: FTheme(
              data: buildAppTheme(
                palette: AppPalette.neutral,
                themeMode: ThemeMode.light,
                touch: false,
                textScale: 1,
              ),
              child: const Scaffold(
                body: Center(
                  child: SizedBox(width: 320, child: QuranZoomControl()),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      double zoom() =>
          container.read(quranScreenSettingsProvider).requireValue.mushafZoom;
      expect(zoom(), kMushafZoomFitPage);
      final label = tester.widget<Text>(find.textContaining('%')).data;
      expect(
        find.semantics.byPredicate((node) => node.value == label),
        findsOne,
        reason: 'a screen reader hears the size the label shows',
      );

      final track = tester.getRect(find.byType(FSlider));
      final click = await tester.startGesture(
        Offset(track.left + track.width * .8, track.top + 8),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump(held);
      if (held > kPressTimeout) {
        // The bubble and the label name the same size.
        await tester.pump(const Duration(milliseconds: 300));
        final sizes = tester
            .widgetList<Text>(find.textContaining('%'))
            .map((text) => text.data)
            .toList();
        expect(sizes, hasLength(2));
        expect(sizes.toSet(), hasLength(1), reason: '$sizes');
      }
      await click.up();
      await tester.pumpAndSettle();
      expect(zoom(), greaterThan(kMushafZoomFitPage + .02));
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  }
}
