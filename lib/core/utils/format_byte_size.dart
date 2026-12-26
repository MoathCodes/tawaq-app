import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Writes a byte count for the interface, such as "834 KB" or "٨٣٤ ك.ب".
String formatByteSize(AppLocalizations l10n, int bytes) {
  final (amount, english, arabic) = switch (bytes) {
    >= 1024 * 1024 * 1024 => (
      (bytes / (1024 * 1024 * 1024)).toStringAsFixed(1),
      'GB',
      'غ.ب',
    ),
    >= 1024 * 1024 => ((bytes / (1024 * 1024)).toStringAsFixed(0), 'MB', 'م.ب'),
    >= 1024 => ((bytes / 1024).toStringAsFixed(0), 'KB', 'ك.ب'),
    _ => ('$bytes', 'B', 'بايت'),
  };
  final unit = l10n.localeName == 'ar' ? arabic : english;
  return '${localizedDigits(l10n, amount)} $unit';
}
