import 'package:dorar_hadith/dorar_hadith.dart';

enum HadithShareInclude {
  narrator,
  muhaddith,
  source,
  number,
  grade,
  takhrij,
  sharh,
  usul,
  appName,
}

class HadithShareOptions {
  const new(this.includes);

  factory defaults() {
    return const HadithShareOptions({
      HadithShareInclude.narrator,
      HadithShareInclude.source,
      HadithShareInclude.grade,
      HadithShareInclude.appName,
    });
  }

  final Set<HadithShareInclude> includes;

  bool contains(HadithShareInclude value) => includes.contains(value);

  HadithShareOptions copyWith(Set<HadithShareInclude> next) =>
      HadithShareOptions(next);

  HadithShareOptions constrained({
    required DetailedHadith hadith,
    required bool sharhAvailable,
    required bool usulAvailable,
  }) {
    final next = {...includes};
    if (!hasSourceValue(hadith.rawi)) {
      next.remove(HadithShareInclude.narrator);
    }
    if (!hasSourceValue(hadith.mohdith)) {
      next.remove(HadithShareInclude.muhaddith);
    }
    if (!hasSourceValue(hadith.book)) next.remove(HadithShareInclude.source);
    if (!hasSourceValue(hadith.numberOrPage)) {
      next.remove(HadithShareInclude.number);
    }
    if (hadith.rulings.isEmpty) next.remove(HadithShareInclude.grade);
    if (!hasSourceValue(hadith.takhrij)) {
      next.remove(HadithShareInclude.takhrij);
    }
    if (requiresHadithJudgment(hadith)) next.add(HadithShareInclude.grade);
    if (!sharhAvailable) next.remove(HadithShareInclude.sharh);
    if (!usulAvailable) next.remove(HadithShareInclude.usul);
    return HadithShareOptions(next);
  }
}

/// A ruling may be left out only when Dorar highlights every one as positive.
///
/// The wording is never interpreted. An unmarked ruling stays, because the app
/// cannot tell whether it is a warning.
bool requiresHadithJudgment(DetailedHadith hadith) =>
    hadith.rulings.any((ruling) => ruling.tone != VerdictTone.positive);
