import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/share/hadith_share_content.dart';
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
  test('every ruling is in the copied text and on the card', () {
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
      final card = hadithShareContent(hadith: record, includes: {}, l10n: l10n);
      expect(
        card.source.map((line) => line.text),
        containsAll(expected),
        reason: 'every card says how sound the hadith is',
      );
    }
  });

  test('the source and the ruling cannot be left off a card', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    for (final (hadith, tone) in [
      (fixture, ShareSourceTone.unmarked),
      (
        fixture.copyWith(grade: 'ضعيف', verdictTone: VerdictTone.negative),
        ShareSourceTone.negative,
      ),
      // Dorar gave no colour, so the app must not read the words itself.
      (fixture.copyWith(grade: 'صحيح'), ShareSourceTone.unmarked),
      (
        fixture.copyWith(grade: 'صحيح', verdictTone: VerdictTone.positive),
        ShareSourceTone.positive,
      ),
    ]) {
      final card = hadithShareContent(hadith: hadith, includes: {}, l10n: l10n);
      expect(card.blocks.single.text, hadith.hadith);
      expect(card.source.first.text, 'Fixture book (151)');
      expect(card.source[1].text, hadith.grade);
      expect(card.source[1].tone, tone);
      expect(card.source.last.text, hadith.mohdith);
      expect(card.source.map((line) => line.text), isNot(contains('-')));
    }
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
