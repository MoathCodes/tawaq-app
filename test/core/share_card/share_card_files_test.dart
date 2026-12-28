import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/core/share_card/share_card_files.dart';
import 'package:tawaq/core/share_card/share_card_look.dart';
import 'package:tawaq/core/share_card/share_card_set.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/app_theme_builder.dart';
import 'package:tawaq/theme/theme_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => GlobalMaterialLocalizations.delegate.load(const Locale('ar')));
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('share-files-'));
  tearDown(() => folder.deleteSync(recursive: true));

  Future<ShareCardSet> cards(int words) => ShareCardSet.compose(
    content: ShareCardContent(
      name: 'Fixture',
      blocks: [
        ShareBlock(
          id: 'text',
          role: ShareTextRole.hero,
          runs: [ShareRun(List.filled(words, 'نصٌّ تجريبيٌّ.').join(' '))],
        ),
      ],
    ),
    colors: ShareCardColors.of(
      buildAppTheme(
        palette: AppPalette.manuscript,
        themeMode: ThemeMode.light,
        touch: false,
        textScale: 1,
      ),
      .paper,
    ),
    l10n: lookupAppLocalizations(const Locale('ar')),
  );
  List<String> names(Directory directory) =>
      [for (final entry in directory.listSync()) p.basename(entry.path)]
        ..sort();

  test('one card is one picture, and saving again keeps the first', () async {
    final set = await cards(2);
    await ShareCardFiles(set, name: 'Fixture').images(folder);
    final second = await ShareCardFiles(set, name: 'Fixture').images(folder);
    expect(names(folder), hasLength(2));
    final image = await decodeImageFromList(second.single.readAsBytesSync());
    expect(ui.Size(image.width / 1, image.height / 1), const Size(1620, 2025));
    image.dispose();
  });

  test('a set gets a folder of its own, in order', () async {
    final set = await cards(120);
    expect(set.pages.length, greaterThan(1));
    for (var i = 0; i < 2; i++) {
      final files = await ShareCardFiles(set, name: 'Fixture').images(folder);
      expect(files, hasLength(set.pages.length));
      expect(files.every((file) => file.existsSync()), isTrue);
      expect(p.basename(files.first.path), 'Fixture 01.png');
    }
    expect(names(folder), ['Fixture', 'Fixture (2)']);
  });

  test('a stopped or failed export leaves nothing behind', () async {
    final set = await cards(120);
    final job = ShareCardFiles(set, name: 'Fixture');
    await expectLater(
      job.images(folder, onProgress: (_) => job.cancel()),
      throwsA(isA<ShareCardCancelled>()),
    );
    await expectLater(
      ShareCardFiles(set, name: 'Fixture').images(
        folder,
        onProgress: (_) => throw const FileSystemException('Fixture failure'),
      ),
      throwsA(isA<FileSystemException>()),
    );
    final one = ShareCardFiles(await cards(2), name: 'Fixture')..cancel();
    await expectLater(one.images(folder), throwsA(isA<ShareCardCancelled>()));
    final booklet = ShareCardFiles(set, name: 'Fixture');
    await expectLater(
      booklet.pdf(folder, onProgress: (_) => booklet.cancel()),
      throwsA(isA<ShareCardCancelled>()),
    );
    expect(names(folder), isEmpty);
  });

  test('a name suits every file system', () {
    expect(ShareCardFiles.safeName('أَذْكَارُ الصَّبَاحِ'), 'أذكار الصباح');
    expect(ShareCardFiles.safeName('سُورَةُ ٱلۡكَافِرُونَ'), 'سورة الكافرون');
    expect(ShareCardFiles.safeName('Book (2/430): a?'), 'Book (2-430)- a-');
    expect(ShareCardFiles.safeName(' \u064B '), 'Tawaq');
    expect(ShareCardFiles.safeName('س' * 300).length, 80);
  });
}
