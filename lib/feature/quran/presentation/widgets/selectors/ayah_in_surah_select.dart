import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/widgets/numeric_step_button.dart';
import 'package:tawaq/core/widgets/text_menu.dart';
import 'package:tawaq/feature/quran/domain/services/ayah_reference_logic.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/quran_semantics.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/ayah_range_formatters.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// [TextInputFormatter] for ayah input that converts Hindu-Arabic numerals and
/// filters non-digit characters.
class AyahInputFormatter extends TextInputFormatter {
  /// Shows the digits of [l10n].
  const new(this.l10n);

  /// Language whose digits the field shows.
  final AppLocalizations l10n;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;

    final normalized = localizedDigits(l10n, normalizeAyahInput(newValue.text));
    if (normalized != newValue.text) {
      return TextEditingValue(
        text: normalized,
        selection: TextSelection.collapsed(offset: normalized.length),
      );
    }
    return newValue;
  }
}

/// Inline ayah input within a surah for range endpoint editing.
class AyahInSurahSelect extends HookConsumerWidget {
  const new({
    required this.surah,
    required this.ayah,
    required this.onChanged,
    required this.label,
    this.enabled = true,
    super.key,
  });

  final int surah;
  final int ayah;
  final ValueChanged<int> onChanged;
  final String label;
  final bool enabled;

  String _surahName(
    MushafReaderController mushaf,
    AppLocalizations l10n,
    bool isArabic,
  ) {
    final surahMeta = mushaf.getSurahSync(surah);
    return AyahReferenceLogic.surahName(
      surahMeta,
      surah,
      preferArabic: isArabic,
      fallbackName: '',
    );
  }

  String _ayahReference(
    AppLocalizations l10n,
    String surahName,
    int ayahNumber,
  ) => l10n.surahAyahInfo(surahName, ayahNumber);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mushaf = ref.watch(quranMushafControllerProvider);
    final l10n = context.l10n;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final ayahCount = mushaf.getSurahSync(surah)?.ayahCount ?? ayah;
    final surahName = _surahName(mushaf, l10n, isArabic);

    String shown(int number) => localizedDigits(l10n, '$number');
    final controller = useTextEditingController(text: shown(ayah));
    final focusNode = useFocusNode();
    useListenable(focusNode);

    void setAyah(int v) {
      final clamped = v.clamp(1, ayahCount);
      controller
        ..text = shown(clamped)
        ..selection = TextSelection.collapsed(offset: controller.text.length);
      onChanged(clamped);
    }

    void handleSubmitted(String value) {
      final normalized = normalizeAyahInput(value);
      final parsed = int.tryParse(normalized);
      if (parsed != null) {
        setAyah(parsed);
      } else {
        controller
          ..text = shown(ayah)
          ..selection = TextSelection.collapsed(offset: controller.text.length);
      }
    }

    useEffect(() {
      if (!focusNode.hasFocus && controller.text != shown(ayah)) {
        controller.text = shown(ayah);
      }
      return null;
    }, [ayah, surah, l10n]);

    return QuranSemantics.labeledControl(
      name: label,
      value: _ayahReference(l10n, surahName, ayah),
      enabled: enabled,
      child: StepperFrame(
        highlighted: focusNode.hasFocus,
        children: [
          NumericStepButton(
            icon: FLucideIcons.chevronsLeft,
            enabled: enabled && ayah > 1,
            onPress: () => setAyah(1),
            label: l10n.quranRangeFirstAyah,
          ),
          NumericStepButton(
            icon: FLucideIcons.minus,
            enabled: enabled && ayah > 1,
            onPress: () => setAyah(ayah - 1),
            label: l10n.stepDecrease,
          ),
          SizedBox(
            width: 44,
            child: FTextField(
              contextMenuBuilder: TextMenu.field,
              control: FTextFieldControl.managed(controller: controller),
              focusNode: focusNode,
              size: FTextFieldSizeVariant.sm,
              textAlign: TextAlign.center,
              style: const .delta(
                border: FVariants.all(InputBorder.none),
                contentPadding: .value(EdgeInsets.only(top: 9, bottom: 7)),
                color: FVariants.all(Colors.transparent),
              ),
              inputFormatters: [AyahInputFormatter(l10n)],
              onSubmit: handleSubmitted,
              onTapOutside: (_) => handleSubmitted(controller.text),
              enabled: enabled,
            ),
          ),
          NumericStepButton(
            icon: FLucideIcons.plus,
            enabled: enabled && ayah < ayahCount,
            onPress: () => setAyah(ayah + 1),
            label: l10n.stepIncrease,
          ),
          NumericStepButton(
            icon: FLucideIcons.chevronsRight,
            enabled: enabled && ayah < ayahCount,
            onPress: () => setAyah(ayahCount),
            label: l10n.quranRangeLastAyah,
          ),
        ],
      ),
    );
  }
}
