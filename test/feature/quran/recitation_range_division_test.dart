import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_models.dart';
import 'package:tawaq/feature/quran/domain/models/reciter.dart';
import 'package:tawaq/feature/quran/domain/services/recitation_range.dart';

Moshaf _surahs(List<int> surahs) => Moshaf(
  id: 1,
  name: 'Hafs',
  server: 'https://example.com/',
  surahList: surahs,
  surahTotal: surahs.length,
);

void main() {
  group('recitation_range division resolution', () {
    late MushafReaderController controller;

    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();

      controller = MushafReaderController();
      await controller.ensureReady();
    });
    tearDownAll(() => controller.dispose());

    test('juzNumberForAyah resolves from From endpoint', () async {
      final juz = await juzNumberForAyah(controller, 8, 41);
      expect(juz, 10);
    });

    test('resolveJuzAyahRange ends at the last ayah of juz 10', () async {
      final range = await resolveJuzAyahRange(
        mushaf: controller,
        juzNumber: 10,
      );
      expect(range, isNotNull);
      expect(range!.from, const AyahReference(surah: 8, ayah: 41));
      expect(range.to, const AyahReference(surah: 9, ayah: 92));
    });

    test('hizbNumberForAyah resolves Al-Anfal 41', () async {
      final hizb = await hizbNumberForAyah(controller, 8, 41);
      expect(hizb, 19);
    });

    test('resolveHizbAyahRange ends at the last ayah of hizb 19', () async {
      final range = await resolveHizbAyahRange(
        mushaf: controller,
        hizbNumber: 19,
      );
      expect(range, isNotNull);
      expect(range!.from, const AyahReference(surah: 8, ayah: 41));
      expect(range.to, const AyahReference(surah: 9, ayah: 33));
    });

    test('resolveJuzRangeForAyah returns resolved range', () async {
      final result = await resolveJuzRangeForAyah(controller, 8, 41);
      expect(result.error, isNull);
      expect(result.range, isNotNull);
      expect(result.range!.from, const AyahReference(surah: 8, ayah: 41));
      expect(result.range!.to, const AyahReference(surah: 9, ayah: 92));
    });

    test('resolveHizbRangeForAyah returns resolved range', () async {
      final result = await resolveHizbRangeForAyah(controller, 8, 41);
      expect(result.error, isNull);
      expect(result.range, isNotNull);
      expect(result.range!.from, const AyahReference(surah: 8, ayah: 41));
      expect(result.range!.to, const AyahReference(surah: 9, ayah: 33));
    });
  });

  group('firstSegmentForRange', () {
    late MushafReaderController controller;

    setUp(() async {
      controller = MushafReaderController.withRepository(
        repository: _SegmentTestRepo(),
      );
      await controller.ensureReady();
    });

    test('cross-surah juz range 8:41→9:92', () {
      const from = AyahReference(surah: 8, ayah: 41);
      const to = AyahReference(surah: 9, ayah: 92);

      final first = firstSegmentForRange(
        from: from,
        to: to,
        moshaf: _surahs([8, 9]),
        mushaf: controller,
      );
      expect(first, (surah: 8, startAyah: 41, endAyah: 75));
    });

    test('a range starts at its first published surah', () {
      ({int surah, int startAyah, int endAyah}) first(List<int> surahs) =>
          firstSegmentForRange(
            from: const AyahReference(surah: 8, ayah: 41),
            to: const AyahReference(surah: 9, ayah: 92),
            moshaf: _surahs(surahs),
            mushaf: controller,
          );
      expect(first([9]), (surah: 9, startAyah: 1, endAyah: 92));
      expect(first([1, 10]), (surah: 8, startAyah: 41, endAyah: 75));
    });

    test('open-ended range first segment runs to end of starting surah', () {
      const from = AyahReference(surah: 8, ayah: 41);

      final first = firstSegmentForRange(
        from: from,
        to: null,
        moshaf: _surahs([8, 9]),
        mushaf: controller,
      );
      expect(first, (surah: 8, startAyah: 41, endAyah: 75));
    });

    test(
      'isGlobalRangeComplete is false until end of Quran for open-ended',
      () {
        expect(
          isGlobalRangeComplete(
            to: null,
            surah: 8,
            endAyah: 75,
            mushaf: controller,
          ),
          isFalse,
        );
        expect(
          isGlobalRangeComplete(
            to: null,
            surah: 9,
            endAyah: 129,
            mushaf: controller,
          ),
          isFalse,
        );
      },
    );
  });

  group('isWholeSurahEndpoints / rangeNeedsAyahTiming', () {
    late MushafReaderController controller;

    setUp(() async {
      controller = MushafReaderController.withRepository(
        repository: _SegmentTestRepo(),
      );
      await controller.ensureReady();
    });

    test('detects same-surah full endpoints', () {
      const from = AyahReference(surah: 8, ayah: 1);
      const to = AyahReference(surah: 8, ayah: 75);

      expect(isWholeSurahEndpoints(from, to, controller), isTrue);
      expect(
        rangeNeedsAyahTiming(
          preset: RangeScopePreset.custom,
          from: from,
          to: to,
          mushaf: controller,
        ),
        isFalse,
      );
    });

    test('detects cross-surah full endpoints', () {
      const from = AyahReference(surah: 8, ayah: 1);
      const to = AyahReference(surah: 9, ayah: 129);

      expect(isWholeSurahEndpoints(from, to, controller), isTrue);
      expect(
        rangeNeedsAyahTiming(
          preset: RangeScopePreset.custom,
          from: from,
          to: to,
          mushaf: controller,
        ),
        isFalse,
      );
    });

    test('partial custom range still needs timing', () {
      const from = AyahReference(surah: 8, ayah: 2);
      const to = AyahReference(surah: 8, ayah: 75);

      expect(isWholeSurahEndpoints(from, to, controller), isFalse);
      expect(
        rangeNeedsAyahTiming(
          preset: RangeScopePreset.custom,
          from: from,
          to: to,
          mushaf: controller,
        ),
        isTrue,
      );
    });
  });
}

class _SegmentTestRepo implements IQuranRepository {
  static final _surahs = <int, Surah>{
    8: Surah(number: 8, glyph: 'S8', hasBasmalah: true, ayahCount: 75),
    9: Surah(number: 9, glyph: 'S9', hasBasmalah: false, ayahCount: 129),
  };

  @override
  Future<void> ensureReady() async {}

  @override
  Future<List<Surah>> getAllSurahs() async => _surahs.values.toList();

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
  Future<Surah?> getSurah(int surahNumber) async => _surahs[surahNumber];

  @override
  List<Surah> getSurahsSync() => _surahs.values.toList();

  @override
  Surah? getSurahSync(int number) => _surahs[number];

  @override
  Future<List<Ayah>> searchAyahs(
    String query, {
    int? surahNumber,
    int maxResults = 100,
  }) async => [];

  @override
  Future<void> warmUpSearchIndex() async {}
}
