import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Holds a number as "12.5" and shows it in the app's digits.
///
/// The text stays Western, so parsing and saving do not depend on the language.
class LocalizedNumberController extends TextEditingController {
  /// Creates a [LocalizedNumberController].
  new({super.text});

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    required bool withComposing,
    TextStyle? style,
  }) {
    final l10n = AppLocalizations.of(context);
    // Each digit and separator stays one character, which keeps the cursor
    // where the typed text has it.
    return TextSpan(
      style: style,
      text: l10n == null ? text : localizedDigits(l10n, text),
    );
  }
}

/// Lets Arabic and Persian digits, and the minus sign U+2212, be typed or pasted into a number field.
///
/// Goes before any formatter that allows only 0 to 9.
class WesternDigitsFormatter extends TextInputFormatter {
  /// Creates a [WesternDigitsFormatter].
  const new();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = westernDigits(newValue.text)
        .replaceAll('٫', '.')
        .replaceAll('\u2212', '-');
    return text == newValue.text
        ? newValue
        : newValue.copyWith(text: text, composing: TextRange.empty);
  }
}
