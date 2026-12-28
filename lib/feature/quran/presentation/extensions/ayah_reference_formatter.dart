import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/feature/quran/domain/services/ayah_reference_logic.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Localized ayah reference for UI labels (e.g. "Al-Baqara • Ayah 255").
String localizedAyahReference({
  required Ayah ayah,
  required MushafReaderController controller,
  required AppLocalizations l10n,
  required bool isArabic,
}) {
  final surah = controller.getSurahSync(ayah.surahNumber);
  final surahName = AyahReferenceLogic.surahName(
    surah,
    ayah.surahNumber,
    preferArabic: isArabic,
    fallbackName: '',
  );
  return surahName.isEmpty
      ? localizedAyahNumber(l10n, ayah.numberInSurah)
      : localizedDigits(
          l10n,
          l10n.surahAyahInfo(surahName, ayah.numberInSurah),
        );
}

/// Verse number only, e.g. "Ayah 7" / "الآية 7".
String localizedAyahNumber(AppLocalizations l10n, int numberInSurah) {
  return localizedDigits(l10n, '${l10n.ayahLabel} $numberInSurah');
}
