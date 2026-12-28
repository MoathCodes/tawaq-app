import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/whole_number_field.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  testWidgets('a number typed again faster than a frame is reported', (
    tester,
  ) async {
    int? value = 83;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: FTheme(
          data: buildAppTheme(
            palette: AppPalette.manuscript,
            themeMode: ThemeMode.light,
            touch: false,
            textScale: 1,
          ),
          child: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => WholeNumberField(
                label: 'Fixture',
                value: value,
                max: 83,
                onChanged: (next) => setState(() => value = next),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.showKeyboard(find.byType(EditableText));
    // No frame is drawn between the two digits.
    tester.testTextInput
      ..enterText('8')
      ..enterText('83');
    await tester.pumpAndSettle();
    expect(value, 83);

    await tester.tap(find.byIcon(FLucideIcons.minus));
    await tester.pumpAndSettle();
    expect(value, 82);
    expect(find.text('82'), findsOneWidget);
  });
}
