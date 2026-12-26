import 'package:material_ui/material_ui.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Provides quick access to localized strings from a [BuildContext].
extension LocalizationExtension on BuildContext {
  /// Returns the strongly typed localization instance for this context.
  AppLocalizations get l10n => AppLocalizations.of(this)!;

  /// Whether the interface is in Arabic.
  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';
}
