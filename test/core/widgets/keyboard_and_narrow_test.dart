import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/widgets/page_header.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

Widget _app(Widget page) => FTheme(
  data: buildAppTheme(
    palette: AppPalette.manuscript,
    themeMode: ThemeMode.light,
    touch: true,
    textScale: 1,
  ),
  child: MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(resizeToAvoidBottomInset: false, body: page),
  ),
);

void main() {
  testWidgets("a dialog stays clear of a phone's keyboard", (tester) async {
    tester.view
      ..physicalSize = const Size(390, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppDialog<void>(
              context: context,
              builder: (_) => const TawaqDialogShell(
                title: 'Title',
                action: SizedBox(key: ValueKey('action'), height: 40),
                child: SizedBox(height: 900),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final action = find.byKey(const ValueKey('action'));
    expect(tester.getRect(action).bottom, greaterThan(500));

    // The keyboard comes up while the dialog is open.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(action).bottom, lessThanOrEqualTo(500));
    expect(tester.getRect(find.text('Title')).top, greaterThanOrEqualTo(0));
  });

  testWidgets('a page keeps what is typed when its search box moves', (
    tester,
  ) async {
    Widget page(double width) => _app(
      Center(
        child: SizedBox(
          width: width,
          child: const PageHeader(title: 'Page', search: TextField()),
        ),
      ),
    );
    await tester.pumpWidget(page(700));
    await tester.enterText(find.byType(TextField), 'typed');
    for (final width in [400.0, 700.0]) {
      await tester.pumpWidget(page(width));
      await tester.pump();
      expect(find.text('typed'), findsOneWidget);
      final field = tester.state<EditableTextState>(find.byType(EditableText));
      expect(field.widget.focusNode.hasFocus, isTrue);
    }
  });
}
