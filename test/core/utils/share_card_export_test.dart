// The fakes stand in for the plugins, which only they are written against.
// ignore_for_file: depend_on_referenced_packages

import 'dart:io';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:tawaq/core/utils/share_card_export.dart';

class _Downloads extends PathProviderPlatform {
  _Downloads(this.path);
  final String path;

  @override
  Future<String?> getDownloadsPath() async => path;
}

class _Picker extends FileSelectorPlatform {
  _Picker(this.path);
  final String? path;
  int asked = 0;

  @override
  Future<String?> getDirectoryPathWithOptions(FileDialogOptions options) async {
    asked++;
    return path;
  }
}

void main() {
  final (paths, picker) = (
    PathProviderPlatform.instance,
    FileSelectorPlatform.instance,
  );
  late Directory folder;

  setUp(() => folder = Directory.systemTemp.createTempSync('export-test-'));
  tearDown(() {
    PathProviderPlatform.instance = paths;
    FileSelectorPlatform.instance = picker;
    folder.deleteSync(recursive: true);
  });

  Future<File> save() => exportFiles(
    (directory) => File('${directory.path}/fixture.txt').writeAsString('text'),
  );

  test('a file is saved in Downloads without a question', () async {
    PathProviderPlatform.instance = _Downloads(folder.path);
    final fake = _Picker(null);
    FileSelectorPlatform.instance = fake;
    expect((await save()).parent.path, folder.path);
    expect(fake.asked, 0);
  });

  test('another folder can be chosen when Downloads refuses', () async {
    PathProviderPlatform.instance = _Downloads('${folder.path}/missing');
    FileSelectorPlatform.instance = _Picker(folder.path);
    expect((await save()).parent.path, folder.path);
  });

  test('a file that fails half way leaves nothing behind', () async {
    await expectLater(
      saveFile(folder, 'Fixture', 'pdf', (made) async {
        await made.writeAsString('half');
        // Only the hidden name exists until the file is whole.
        expect(File('${folder.path}/Fixture.pdf').existsSync(), isFalse);
        throw const FileSystemException('No space left on device');
      }),
      throwsA(isA<FileSystemException>()),
    );
    expect(folder.listSync(), isEmpty);
  });

  test('a second file never replaces the first', () async {
    for (final text in ['first', 'second']) {
      await saveFile(folder, 'Fixture', 'pdf', (made) async {
        await made.writeAsString(text);
      });
    }
    expect(File('${folder.path}/Fixture.pdf').readAsStringSync(), 'first');
    expect(File('${folder.path}/Fixture (2).pdf').readAsStringSync(), 'second');
    expect(folder.listSync(), hasLength(2));
  });

  for (final direction in TextDirection.values) {
    test('an Arabic file name keeps its order in ${direction.name}', () {
      const name = 'سورة الفاتحة 2-4';
      final text = readableFileName(name);
      final painter = TextPainter(
        text: TextSpan(text: text, style: const TextStyle(fontSize: 20)),
        textDirection: direction,
      )..layout();
      addTearDown(painter.dispose);
      double left(String part) {
        final start = text.indexOf(part);
        return painter
            .getBoxesForSelection(
              TextSelection(
                baseOffset: start,
                extentOffset: start + part.length,
              ),
            )
            .first
            .left;
      }

      // Read from the right: the name, then the range the right way round.
      expect(left('سورة'), greaterThan(left('الفاتحة')));
      expect(left('الفاتحة'), greaterThan(left('4')));
      expect(left('4'), greaterThan(left('2')));
    });
  }

  test('choosing no folder reports the failure', () {
    PathProviderPlatform.instance = _Downloads('${folder.path}/missing');
    FileSelectorPlatform.instance = _Picker(null);
    expect(save(), throwsA(isA<FileSystemException>()));
  });
}
