import 'package:tawaq/l10n/app_localizations.dart';

/// Writes the digits of [text] the way the interface language does.
///
/// Arabic clock times and dates already use ٠-٩, so counts and durations shown
/// beside them have to match. Only for interface text, never for source text.
String localizedDigits(AppLocalizations l10n, String text) {
  if (!l10n.localeName.startsWith('ar')) return text;
  return text.replaceAllMapped(
    RegExp('[0-9]'),
    (match) => String.fromCharCode(match[0]!.codeUnitAt(0) - 0x30 + 0x0660),
  );
}
