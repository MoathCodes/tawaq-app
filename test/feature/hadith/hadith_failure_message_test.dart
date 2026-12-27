import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_failure_message.dart';
import 'package:tawaq/l10n/app_localizations.dart';

void main() {
  test('a refusal by Dorar is not blamed on the reader connection', () {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(Locale(locale.languageCode));
      const refusal = DorarAccessDeniedException('refused', statusCode: 403);
      final message = hadithFailureMessage(refusal, l10n);
      expect(message, l10n.hadithSourceRefused);
      expect(message, isNot(l10n.hadithRequestFailed));
    }
  });
}
