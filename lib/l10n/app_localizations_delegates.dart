import 'package:forui/localizations.dart' show FLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// The app's, Forui's and the standalone Material and Cupertino translations.
///
/// Use this instead of the generated list, which has neither Forui's
/// translations nor the digits of the language.
const appLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  _AppLocalizationsDelegate(),
  FLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

/// The generated translations, with numbers in the digits of the language.
class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const new();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.delegate.isSupported(locale);

  @override
  Future<AppLocalizations> load(Locale locale) {
    useArabicDigitsInTranslations();
    return AppLocalizations.delegate.load(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
