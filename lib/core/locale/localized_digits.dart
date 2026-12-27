import 'package:intl/intl.dart' show DateFormat;
import 'package:intl/number_symbols_data.dart' show numberFormatSymbols;
import 'package:tawaq/l10n/app_localizations.dart';

/// Rewrites the Western digits in [text] in the digits that dates and times of
/// [locale] use, so one line never mixes "٢٦" with "17".
///
/// Asks the date symbols rather than `NumberFormat`: for Arabic the two do not
/// agree, and prayer times go through `DateFormat`.
String localizeDigits(String text, String locale) {
  final zero = DateFormat.E(locale).dateSymbols.ZERODIGIT?.codeUnitAt(0);
  if (zero == null || zero == 0x30) return text;
  return text
      .replaceAllMapped(RegExp(r'(\d)\.(\d)'), (m) => '${m[1]}٫${m[2]}')
      .replaceAllMapped(RegExp(r'(\d),(\d)'), (m) => '${m[1]}٬${m[2]}')
      .replaceAllMapped(RegExp(r'(\d)%'), (m) => '${m[1]}٪')
      .replaceAllMapped(
        RegExp('[0-9]'),
        (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0x30 + zero),
      );
}

/// Makes numbers inside translated Arabic texts use the digits of the dates.
///
/// `intl` gives plain Arabic Western digits and Egyptian Arabic the digits that
/// `DateFormat` uses for both, so plain Arabic takes the Egyptian symbols.
void useArabicDigitsInTranslations() =>
    numberFormatSymbols['ar'] = numberFormatSymbols['ar_EG']!;

/// [localizeDigits] for the interface language of [l10n].
///
/// Only for interface text, never for source text.
String localizedDigits(AppLocalizations l10n, String text) =>
    localizeDigits(text, l10n.localeName);

/// Reads Arabic and Persian digits in [text] as Western ones, for parsing.
String westernDigits(String text) => String.fromCharCodes([
  for (final rune in text.runes)
    if (rune >= 0x0660 && rune <= 0x0669)
      rune - 0x0660 + 0x30
    else if (rune >= 0x06F0 && rune <= 0x06F9)
      rune - 0x06F0 + 0x30
    else
      rune,
]);
