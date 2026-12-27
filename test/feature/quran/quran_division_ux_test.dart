import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/feature/quran/domain/services/ayah_number_search.dart';
import 'package:tawaq/l10n/app_localizations_en.dart';

import 'hizb_selector_subtitle_test_helper.dart';

void main() {
  group('searchAyahNumbers', () {
    test('exact match ranks first', () {
      expect(
        searchAyahNumbers(ayahCount: 286, query: '286').first,
        286,
      );
    });

    test('prefix match finds partial numbers', () {
      final results = searchAyahNumbers(ayahCount: 286, query: '20').toList();
      expect(results, contains(20));
      expect(results, contains(200));
      expect(results.first, 20);
    });

    test('empty query returns full range', () {
      expect(searchAyahNumbers(ayahCount: 7, query: '').length, 7);
    });
  });

  group('hizbSelectorStartAyahSubtitleForTest', () {
    testWidgets('shows Uthmani ayah preview from denormalized fields', (
      tester,
    ) async {
      final controller = MushafReaderController.withRepository(
        repository: _SubtitleTestRepo(),
      );
      addTearDown(controller.dispose);
      await controller.ensureReady();
      const uthmani = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

      await tester.pumpWidget(
        hizbSelectorStartAyahSubtitleForTest(
          hizb: Hizb(
            number: 15,
            startSurahNumber: 16,
            startAyahInSurah: 1,
            startAyahUthmaniText: uthmani,
          ),
          controller: controller,
          isArabic: true,
          l10n: AppLocalizationsEn(),
          fallbackSurahName: 'Surah 16',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(uthmani), findsOneWidget);
    });

    testWidgets('English subtitle includes surah reference and Uthmani text', (
      tester,
    ) async {
      final controller = MushafReaderController.withRepository(
        repository: _SubtitleTestRepo(),
      );
      addTearDown(controller.dispose);
      await controller.ensureReady();
      const uthmani = 'الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ';

      await tester.pumpWidget(
        hizbSelectorStartAyahSubtitleForTest(
          hizb: Hizb(
            number: 15,
            startSurahNumber: 16,
            startAyahInSurah: 1,
            startAyahUthmaniText: uthmani,
          ),
          controller: controller,
          isArabic: false,
          l10n: AppLocalizationsEn(),
          fallbackSurahName: 'Surah 16',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('An-Nahl'), findsOneWidget);
      expect(find.text(uthmani), findsOneWidget);
    });
  });

}

class _SubtitleTestRepo implements IQuranRepository {
  @override
  Future<void> ensureReady() async {}

  @override
  Future<List<Surah>> getAllSurahs() async => [
    Surah(
      number: 16,
      glyph: 'S16',
      hasBasmalah: true,
      nameEnglish: 'An-Nahl',
    ),
  ];

  @override
  Future<Ayah> getAyah(int ayahId, [bool removeNewLines = true]) =>
      throw UnimplementedError();

  @override
  Future<Ayah> getAyahBySurah(
    int surah,
    int ayahInSurah, [
    bool removeNewLines = true,
  ]) => throw UnimplementedError();

  @override
  Future<String> getBasmalah() async => '';

  @override
  String? getBasmalahSync() => null;

  @override
  Future<Juz> getJuz(int number) => throw UnimplementedError();

  @override
  Future<List<Juz>> getJuzs() async => [];

  @override
  Map<int, Juz> getJuzsSync() => {};

  @override
  Future<int> getJuzStartPage(int juzNumber) async => 1;

  @override
  Juz? getJuzSync(int number) => null;

  @override
  ({int startAyahId, int endAyahId})? juzAyahBounds(int juzNumber) => null;

  @override
  Future<Hizb> getHizb(int number) => throw UnimplementedError();

  @override
  Future<List<Hizb>> getHizbs() async => [];

  @override
  Map<int, Hizb> getHizbsSync() => {};

  @override
  Future<int> getHizbStartPage(int hizbNumber) async => 1;

  @override
  Hizb? getHizbSync(int number) => null;

  @override
  ({int startAyahId, int endAyahId})? hizbAyahBounds(int hizbNumber) => null;

  @override
  Future<QuranPage> getPage(int page) async {
    return QuranPage(
      pageNumber: page,
      glyphText: '',
      surahs: const [],
      juzNumber: 1,
    );
  }

  @override
  QuranPage? peekCachedPage(int page) => null;

  @override
  Future<int> getPageForAyah(int ayahId) async => 1;

  @override
  Future<int> getStartPageForSurah(int surahNumber) async => 1;

  @override
  Future<Surah?> getSurah(int surahNumber) async => null;

  @override
  List<Surah> getSurahsSync() => [];

  @override
  Surah? getSurahSync(int number) {
    if (number == 16) {
      return Surah(
        number: 16,
        glyph: 'S16',
        hasBasmalah: true,
        nameEnglish: 'An-Nahl',
      );
    }
    return null;
  }

  @override
  Future<List<Ayah>> searchAyahs(
    String query, {
    int? surahNumber,
    int maxResults = 100,
  }) async => [];

  @override
  Future<void> warmUpSearchIndex() async {}
}
