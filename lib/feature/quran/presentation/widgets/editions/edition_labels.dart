import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/feature/quran/data/editions/edition_downloader.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Wording shared by every place that names an edition.
extension EditionLabels on AppLocalizations {
  /// "Ismail ibn Umar ibn Kathir (d. 774 AH)", or null without an author.
  String? editionAuthor(QuranEdition edition) {
    final author = edition.author(isArabic: localeName.startsWith('ar'));
    final death = edition.authorDeathHijri;
    return author == null || death == null
        ? author
        : localizedDigits(this, editionAuthorDied(author, death));
  }

  /// The publisher's own name.
  String editionPublisher(EditionPublisher publisher) => switch (publisher) {
    .kingFahdComplex => editionPublisherKingFahd,
    .tafsirCenter => editionPublisherTafsirCenter,
    .quranpedia => editionPublisherQuranpedia,
    .quranEnc => 'QuranEnc.com',
    .tanzil => 'Tanzil',
  };

  /// Heading of a tafsir group.
  String tafsirCategory(TafsirCategory category) => switch (category) {
    .brief => tafsirCategoryBrief,
    .narrated => tafsirCategoryNarrated,
    .comprehensive => tafsirCategoryComprehensive,
    .sciences => tafsirCategorySciences,
  };

  /// What went wrong and what to do about it.
  String editionFailure(EditionDownloadFailure failure) => switch (failure) {
    .offline => editionFailedOffline,
    .unavailable => editionFailedUnavailable,
    .withdrawn => editionFailedWithdrawn,
    .damaged => editionFailedDamaged,
    .storage => editionFailedStorage,
  };
}
