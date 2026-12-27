import 'package:forui/localizations.dart' show FLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// App and Forui translations with standalone Material/Cupertino delegates.
///
/// Flutter 3.47 gen-l10n still emits legacy framework delegates. Keep generated
/// translations intact and use this list for Material UI app and test hosts.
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
