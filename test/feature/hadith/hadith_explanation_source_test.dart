// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies
import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/utils/external_link_provider.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_detail_pane.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  testWidgets('Source opens the page Dorar really has for an explanation', (
    tester,
  ) async {
    final opened = <Uri>[];
    final id = SharhId('91511');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hadithSharhProvider(id).overrideWith(
            (ref) async => throw const DorarTimeoutException(
              'fixture',
              timeout: Duration(seconds: 1),
            ),
          ),
          externalLinkLauncherProvider.overrideWithValue((uri) async {
            opened.add(uri);
            return true;
          }),
        ],
        child: FTheme(
          data: buildAppTheme(
            palette: AppPalette.manuscript,
            themeMode: ThemeMode.light,
            touch: false,
            textScale: 1,
          ),
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: HadithProseDetailsPane(id: id)),
          ),
        ),
      ),
    );
    await tester.pump();
    final l10n = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.bySemanticsLabel(l10n.hadithOpenOnDorar));
    await tester.pump(const Duration(seconds: 1));
    // dorar.net/sharh/<id> answers 404.
    expect(opened.single.path, '/hadith/sharh/91511');
  });
}
