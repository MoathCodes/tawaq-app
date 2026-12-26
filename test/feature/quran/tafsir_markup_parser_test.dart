import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/quran/domain/models/tafsir_document.dart';
import 'package:tawaq/feature/quran/domain/services/tafsir_markup_parser.dart';

List<TafsirRun> _runs(String markup) =>
    (TafsirMarkupParser.parse(markup).blocks.single as TafsirParagraph).runs;

void main() {
  test('separates quoted ayat, references and prose', () {
    expect(
      _runs(
        'قوله:<span class="book-ayah text-primary">﴿ الرحمن ﴾</span>'
        '<span class="surah-ref">[طه: ٥]</span>، يعني <strong>كذا</strong>',
      ),
      const [
        TafsirRun('قوله: '),
        TafsirRun('﴿الرحمن﴾ ', TafsirRunKind.ayah),
        TafsirRun('[طه: ٥]', TafsirRunKind.reference),
        TafsirRun('، يعني '),
        TafsirRun('كذا', TafsirRunKind.emphasis),
      ],
    );
  });

  test('closes gaps around punctuation and changes no word', () {
    expect(_runs('قال ، صلى الله عليه وسلم : ( نعم ) .').single.text,
        'قال، صلى الله عليه وسلم: (نعم).');
  });

  test('unknown and stray tags lose no text', () {
    final document = TafsirMarkupParser.parse(
      '</div>أول <weird a="1">ثان</weird> &amp; ثالث &laquo;رابع&raquo; <3',
    );
    expect(
      (document.blocks.single as TafsirParagraph).runs.single.text,
      'أول ثان & ثالث «رابع» <3',
    );
  });

  test('breaks, headings, verse and footnotes become blocks', () {
    final document = TafsirMarkupParser.parse(
      '<h٣>باب</h٣>أول<br />ثان'
      '<table class="poem"><tr><td>صدر</td><td>عجز</td></tr></table>'
      '<div class="foot-notes">(١) حاشية<br>(٢) أخرى</div>',
      firstAya: 3,
      lastAya: 5,
    );
    expect(document.blocks, hasLength(4));
    expect((document.blocks[0] as TafsirParagraph).isHeading, isTrue);
    expect((document.blocks[1] as TafsirParagraph).isHeading, isFalse);
    expect((document.blocks[3] as TafsirPoem).lines, [
      ['صدر', 'عجز'],
    ]);
    expect(document.footnotes, hasLength(2));
    expect(document.coversSeveralAyat, isTrue);
  });
}
