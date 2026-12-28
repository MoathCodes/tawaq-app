import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/quran/presentation/models/quran_ui_models.dart';

void main() {
  test('settings saved with the older reading layouts still open', () {
    final saved =
        QuranScreenState.initial()
            .copyWith(lastPageNumber: 293, mushafZoom: 1.1)
            .toJson()
          ..remove('spread')
          ..remove('studyPanelClosed');
    for (final layout in ['mushaf', 'doublePage', 'study']) {
      final read = QuranScreenState.fromJson({
        ...saved,
        'layout': layout,
        'sidePanelCollapsed': false,
      });
      expect(read.lastPageNumber, 293);
      expect(read.mushafZoom, 1.1);
      expect(read.spread, QuranPageSpread.two);
      // The book opens alone.
      expect(read.sidePanelCollapsed, isTrue);
    }
  });

  test('an open study panel is remembered', () {
    final open = QuranScreenState.initial().copyWith(sidePanelCollapsed: false);
    expect(
      QuranScreenState.fromJson(open.toJson()).sidePanelCollapsed,
      isFalse,
    );
  });

  test('the chosen number of pages is kept', () {
    final one = QuranScreenState.initial().copyWith(
      spread: QuranPageSpread.one,
    );
    expect(QuranScreenState.fromJson(one.toJson()).spread, QuranPageSpread.one);
  });
}
