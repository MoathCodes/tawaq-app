import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_share_include.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/share/hadith_share_text.dart';
import 'package:tawaq/l10n/app_localizations.dart';

// Source warning strings copied from the user's evidence; bodies below are
// explicitly synthetic UI fixtures, not authenticated religious content.
const fixture = DetailedHadith(
  hadith: 'Synthetic fixture body — unchanged',
  rawi: '-',
  mohdith: 'Fixture scholar',
  book: 'Fixture book',
  numberOrPage: '151',
  grade: 'فيه أبو داود النخعي كذاب',
);

void main() {
  test('placeholder and distinct rulings survive copy and mandatory image constraints', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    for (final fields in [
      ('ضعيف', '-'),
      ('-', 'ضعيف'),
      ('ضعيف', 'إسناده ضعيف'),
    ]) {
      final record = fixture.copyWith(
        grade: fields.$1,
        explainGrade: fields.$2,
      );
      final expected = [fields.$1, fields.$2].where(hasSourceValue).toList();
      expect(record.rulings.map((ruling) => ruling.text), expected);
      final text = hadithShareText(record, l10n);
      for (final ruling in expected) {
        expect(text, contains(ruling));
      }
      expect(
        HadithShareOptions(const {})
            .constrained(
              hadith: record,
              sharhAvailable: false,
              usulAvailable: false,
            )
            .contains(HadithShareInclude.grade),
        isTrue,
      );
    }
  });

  test('only a ruling Dorar marks as accepted can be left off the image', () {
    for (final hadith in [
      fixture,
      fixture.copyWith(grade: 'ضعيف', verdictTone: VerdictTone.negative),
      // Dorar gave no colour, so the app must not read the words itself.
      fixture.copyWith(grade: 'صحيح'),
      fixture.copyWith(
        grade: 'صحيح',
        explainGrade: 'إسناده ضعيف',
        verdictTone: VerdictTone.negative,
      ),
    ]) {
      final options = const HadithShareOptions({HadithShareInclude.narrator})
          .constrained(
            hadith: hadith,
            sharhAvailable: false,
            usulAvailable: false,
          );
      expect(options.includes, {HadithShareInclude.grade});
      expect(requiresHadithJudgment(hadith), isTrue);
    }
    final authentic = fixture.copyWith(
      grade: 'صحيح',
      verdictTone: VerdictTone.positive,
    );
    expect(
      const HadithShareOptions({})
          .constrained(
            hadith: authentic,
            sharhAvailable: false,
            usulAvailable: false,
          )
          .includes,
      isEmpty,
    );
  });

  test('text copy keeps complete ruling and skips missing metadata', () {
    for (final locale in [const Locale('ar'), const Locale('en')]) {
      final l10n = lookupAppLocalizations(locale);
      final text = hadithShareText(fixture, l10n);
      expect(text, startsWith(fixture.hadith));
      expect(text, contains('${l10n.hadithGrade}: ${fixture.grade}'));
      expect(text, contains(fixture.mohdith));
      expect(text, contains(fixture.book));
      expect(text, isNot(contains(l10n.hadithNarrator)));
    }
  });
}
