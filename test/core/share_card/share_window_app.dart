import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/core/share_card/share_card_preview.dart';
import 'package:tawaq/core/share_card/share_card_set.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

/// An app with one button, "Share", that calls [onShare].
Widget shareWindowApp(
  void Function(BuildContext context) onShare, {
  Locale locale = const Locale('en'),
  ThemeMode mode = ThemeMode.light,
  double textScale = 1,
  ProviderContainer? container,
}) {
  final app = FTheme(
    data: buildAppTheme(
      palette: AppPalette.manuscript,
      themeMode: mode,
      touch: false,
      textScale: textScale,
    ),
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => FToaster(child: child!),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => onShare(context),
            child: const Text('Share'),
          ),
        ),
      ),
    ),
  );
  return container == null
      ? ProviderScope(child: app)
      : UncontrolledProviderScope(container: container, child: app);
}

/// Loads the app's own font. The font of the test tool is much wider, so a
/// button that fits would seem not to.
Future<void> loadShareFonts() async {
  final loader = FontLoader(FontFamily.iBMPlexSansArabic);
  for (final weight in ['Regular', 'Medium', 'SemiBold']) {
    loader.addFont(
      rootBundle.load(
        'assets/fonts/IBM_Plex_Sans_Arabic/IBMPlexSansArabic-$weight.ttf',
      ),
    );
  }
  await loader.load();
}

/// The size of the whole window, not only of the drawing area.
void useWindow(WidgetTester tester, Size size) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Presses the button of [shareWindowApp] and waits for the cards.
Future<void> openShareWindow(WidgetTester tester) async {
  await tester.tap(find.text('Share'));
  await tester.pumpAndSettle();
}

/// The cards on show.
ShareCardSet shownSet(WidgetTester tester) =>
    tester.widget<ShareCardPreview>(find.byType(ShareCardPreview)).set;

/// What the cards on show say.
ShareCardContent shownContent(WidgetTester tester) => shownSet(tester).content;

/// The button that says [label].
FButton shareButton(WidgetTester tester, String label) =>
    tester.widget<FButton>(find.widgetWithText(FButton, label));

/// The row that turns [value] on or off.
Finder shareOption<T>(T value) => find.byWidgetPredicate(
  (widget) => widget is FSelectTile<T> && widget.value == value,
);

/// Turns [value] on or off.
Future<void> toggleShareOption<T>(WidgetTester tester, T value) async {
  await tester.ensureVisible(shareOption(value));
  await tester.pumpAndSettle();
  await tester.tap(shareOption(value));
  await tester.pumpAndSettle();
}
