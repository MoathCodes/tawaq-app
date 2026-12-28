import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// The situations the chapters of Hisn al-Muslim are looked up by.
///
/// They sort the list of chapters. The book itself has no such parts, so its
/// own order is kept inside each one.
enum FortressTopic {
  /// Waking, morning, evening and sleep.
  dayAndNight({3, 29, 30, 31, 32, 33, 34}),

  /// The mosque, wudu, and the prayer from its start to its end.
  prayer({
    10, 11, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, //
    35, 36, 45,
  }),

  /// Clothes, the toilet, and coming and going.
  home({4, 5, 6, 7, 8, 9, 12, 13}),

  /// Worry, fear, debt and sin.
  hardship({
    37, 38, 39, 40, 41, 42, 43, 44, 46, 47, 48, 49, 82, 92, 94, 125, 126, 128,
  }),

  /// Greetings, guests, marriage, children and gatherings.
  people({
    50, 51, 77, 78, 79, 80, 81, 84, 85, 86, 87, 89, 90, 91, 93, 108, 109, //
    112, 113, 114,
  }),

  /// Food, drink and the fast.
  food({68, 69, 70, 71, 72, 73, 74, 75, 127}),

  /// Setting out, on the way, and coming back.
  travel({95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105}),

  /// Illness, death and the grave.
  illness({52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 83, 124, 133}),

  /// Wind, thunder, rain, the new moon, fruit and animals.
  nature({63, 64, 65, 66, 67, 76, 110, 111, 134, 135}),

  /// The rites of hajj and umrah.
  hajj({115, 116, 117, 118, 119, 120, 121}),

  /// What belongs to no single situation.
  anyTime({1, 2, 88, 106, 107, 122, 123, 129, 130, 131, 132});

  const new(this.chapterIds);

  /// Ids of its chapters in the bundled book.
  final Set<int> chapterIds;

  /// The topic of [chapter]. Null for a chapter of another collection.
  static FortressTopic? of(FortressCategory chapter) =>
      chapter.collection == FortressCollection.hisn
      ? values.firstWhere(
          (topic) => topic.chapterIds.contains(chapter.chapterId),
          orElse: () => anyTime,
        )
      : null;

  /// Name shown over the chapters.
  String label(AppLocalizations l10n) => switch (this) {
    dayAndNight => l10n.fortressTopicDay,
    prayer => l10n.fortressTopicPrayer,
    home => l10n.fortressTopicHome,
    hardship => l10n.fortressTopicHardship,
    people => l10n.fortressTopicPeople,
    food => l10n.fortressTopicFood,
    travel => l10n.fortressTopicTravel,
    illness => l10n.fortressTopicIllness,
    nature => l10n.fortressTopicNature,
    hajj => l10n.fortressTopicHajj,
    anyTime => l10n.fortressTopicAnyTime,
  };
}
