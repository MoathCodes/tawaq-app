import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/localized_number_editing.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/l10n/app_localizations_delegates.dart';

void main() {
  for (final (locale, shown) in [('ar', '-١٨٫٥'), ('en', '-18.5')]) {
    testWidgets('a number typed in either digits is kept as -18.5 ($locale)', (
      tester,
    ) async {
      final controller = LocalizedNumberController(text: '7');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(locale),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Material(
            child: TextField(
              controller: controller,
              inputFormatters: [
                const WesternDigitsFormatter(),
                FilteringTextInputFormatter.allow(RegExp('[0-9.-]')),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final typed in ['-18.5', '-١٨٫٥', '\u2212۱۸٫۵']) {
        await tester.enterText(find.byType(TextField), '7');
        await tester.enterText(find.byType(TextField), typed);
        await tester.pump();

        expect(controller.text, '-18.5');
        final field = tester.state<EditableTextState>(
          find.byType(EditableText),
        );
        expect(field.renderEditable.text!.toPlainText(), shown);
      }
    });
  }
}
