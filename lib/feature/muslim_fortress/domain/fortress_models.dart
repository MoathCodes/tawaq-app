import 'package:flutter/foundation.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// The book a chapter comes from.
///
/// The names of the bundled ones are the `collection` values in
/// `collections.db`.
enum FortressCollection {
  /// Hisn al-Muslim.
  hisn,

  /// Ibn Uthaymeen's morning and evening adhkar.
  ibnUthaymeen,

  /// Duas from the Quran.
  quranDuas,

  /// Duas from the Sunnah.
  sunnahDuas,

  /// Ruqyah.
  ruqyah,

  /// Adhkar the user wrote.
  own;

  /// The book's own title, or the name of the user's list.
  String book(AppLocalizations l10n) => switch (this) {
    hisn => l10n.fortressBookHisn,
    ibnUthaymeen => l10n.fortressBookIbnUthaymeen,
    quranDuas || sunnahDuas => l10n.fortressBookDua,
    ruqyah => l10n.fortressBookRuqyah,
    own => l10n.fortressOwnAdhkar,
  };

  /// Who compiled the book, or a note that the user wrote it.
  String author(AppLocalizations l10n) => switch (this) {
    hisn || quranDuas || sunnahDuas => l10n.fortressAuthorQahtani,
    ibnUthaymeen => l10n.fortressAuthorIbnUthaymeen,
    ruqyah => l10n.fortressAuthorJuraisi,
    own => l10n.fortressOwnNotice,
  };
}

/// Chapter id of the user's own adhkar. Bundled chapter ids stay below it.
const kOwnAdhkarChapterId = 2000;

/// Chapter id of the longest ruqyah, the one chapter that is not whole.
const kLongRuqyahChapterId = 1301;

/// A chapter for browse and category cards.
@immutable
class FortressCategory {
  /// Creates a category row.
  const new({
    required this.chapterId,
    required this.title,
    required this.recurrence,
    required this.supplicationCount,
    this.collection = FortressCollection.hisn,
    this.featured = false,
  });

  /// Title id. Unique across every collection.
  final int chapterId;

  /// Chapter name. Bundled ones are Arabic.
  final String title;

  /// How often the chapter is read, when its book says so.
  final HisnRecurrence? recurrence;

  /// The book this chapter comes from.
  final FortressCollection collection;

  /// Number of dhikr items in this title.
  final int supplicationCount;

  /// Whether this title is in the Hisn featured set.
  final bool featured;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FortressCategory && other.chapterId == chapterId;

  @override
  int get hashCode => chapterId.hashCode;
}

/// Parsed commentary segment (intro prose or a numbered list item).
class FortressCommentaryBlock {
  /// Creates a commentary block.
  const new({
    required this.body,
    this.listNumber,
    this.citations = const [],
  });

  /// Optional list marker (`7` in `7- قوله: …`).
  final int? listNumber;

  /// Main prose with `/55` citation markers removed.
  final String body;

  /// Source lines extracted from `/55 … /55` pairs.
  final List<String> citations;
}

/// Ordered name fragments for first-run default fortress bookmarks.
const List<String> fortressDefaultBookmarkFragments = [
  ...HisnFeaturedTitles.fragments,
  'الأَذْكَارُ بَعْدَ السَّلاَمِ',
  'دُعَاءُ السَّفَرِ',
  'دُخُولِ السُّوقِ',
  'فَضْلُ الصَّلاَةِ عَلَى النَّبيِّ',
];

/// Who wrote [category], for chapters listed beside other authors' books. Null
/// for Hisn al-Muslim, the default book, and for the user's own adhkar.
String? fortressChapterAuthor(
  FortressCategory category,
  AppLocalizations l10n,
) => switch (category.collection) {
  FortressCollection.hisn || FortressCollection.own => null,
  final other => other.author(l10n),
};

/// Spoken and searchable line for a chapter: how often to read a Hisn chapter,
/// and which book any other chapter is from.
String fortressChapterCaption(
  FortressCategory category,
  AppLocalizations l10n,
) => switch (category) {
  FortressCategory(collection: FortressCollection.own) => l10n.fortressOwnNotice,
  FortressCategory(
    collection: FortressCollection.hisn,
    :final recurrence?,
  ) =>
    fortressRecurrenceLabel(recurrence, l10n),
  _ => category.collection.author(l10n),
};

/// Localized recurrence label for fortress chapter subtitles.
String fortressRecurrenceLabel(
  HisnRecurrence recurrence,
  AppLocalizations l10n,
) =>
    switch (recurrence) {
      HisnRecurrence.daily => l10n.daily,
      HisnRecurrence.weekly => l10n.weekly,
      HisnRecurrence.monthly => l10n.monthly,
      HisnRecurrence.yearly => l10n.yearly,
    };
