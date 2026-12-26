import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/locale_provider.dart';
import 'package:tawaq/core/widgets/segmented_choice.dart';

/// English / Arabic language picker for onboarding and settings.
class LocaleChoice extends ConsumerWidget {
  /// Creates [LocaleChoice].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // Before a choice is saved the app already follows the system language.
    final current =
        ref.watch(localeProvider).value ??
        Localizations.localeOf(context).languageCode;

    return SegmentedChoice<String>(
      value: current,
      onChange: (code) =>
          ref.read(localeProvider.notifier).setLocale(Locale(code)),
      options: [
        SegmentedOption(value: 'en', label: l10n.onboardingLanguageEnglish),
        SegmentedOption(value: 'ar', label: l10n.onboardingLanguageArabic),
      ],
    );
  }
}
