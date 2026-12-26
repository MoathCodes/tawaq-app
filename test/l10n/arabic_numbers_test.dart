import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Years, page numbers and ids that can pass 999, which the number format would
/// write as "1,376". Where they are shown, `localizedDigits` writes them.
const _ungrouped = {
  'editionAuthorDied',
  'fortressItemIdentity',
  'tafsirPrintedPage',
  'tafsirPrintedPlace',
};

/// Product names, and an example of what to type.
const _literalDigits = {'shareClipboardInstallHint', 'signedExampleHint'};

void main() {
  for (final language in ['en', 'ar']) {
    final arb = jsonDecode(
      File('lib/l10n/app_$language.arb').readAsStringSync(),
    ) as Map<String, dynamic>;

    test('every number in a text has a number format ($language)', () {
      final missing = <String>[];
      for (final MapEntry(:key, :value) in arb.entries) {
        if (key.startsWith('@') || value is! String) continue;
        final about = arb['@$key'] as Map<String, dynamic>?;
        final placeholders =
            about?['placeholders'] as Map<String, dynamic>? ?? const {};
        for (final MapEntry(key: name, value: details)
            in placeholders.entries) {
          final placeholder = details as Map<String, dynamic>;
          if (placeholder['type'] == 'int' &&
              value.contains('{$name}') &&
              placeholder['format'] == null &&
              !_ungrouped.contains(key)) {
            missing.add('$key.$name');
          }
        }
      }
      expect(missing, isEmpty);
    });

    if (language == 'en') continue;
    test('Arabic texts are written with Arabic digits', () {
      final western = [
        for (final MapEntry(:key, :value) in arb.entries)
          if (!key.startsWith('@') &&
              !_literalDigits.contains(key) &&
              value is String &&
              value.contains(RegExp(r'(?<![=\w])[0-9]')))
            key,
      ];
      expect(western, isEmpty);
    });
  }

  test('translated numbers use the digits of the language', () {
    useArabicDigitsInTranslations();
    final ar = lookupAppLocalizations(const Locale('ar'));
    expect(ar.pageLabel(604), 'صفحة ٦٠٤');
    expect(ar.khatmahPageRange(12, 30), contains('١٢'));
    expect(ar.khatmahDaysLeft(15), contains('١٥'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(en.pageLabel(604), 'Page 604');
  });
}
