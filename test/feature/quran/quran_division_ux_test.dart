import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/quran/domain/services/ayah_number_search.dart';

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
}
