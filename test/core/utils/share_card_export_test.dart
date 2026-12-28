// The fakes stand in for the plugins, which only they are written against.
// ignore_for_file: depend_on_referenced_packages

import 'dart:io';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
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
    final fake = FileSelectorPlatform.instance = _Picker(null);
    expect((await save()).parent.path, folder.path);
    expect((fake as _Picker).asked, 0);
  });

  test('another folder can be chosen when Downloads refuses', () async {
    PathProviderPlatform.instance = _Downloads('${folder.path}/missing');
    FileSelectorPlatform.instance = _Picker(folder.path);
    expect((await save()).parent.path, folder.path);
  });

  test('choosing no folder reports the failure', () {
    PathProviderPlatform.instance = _Downloads('${folder.path}/missing');
    FileSelectorPlatform.instance = _Picker(null);
    expect(save(), throwsA(isA<FileSystemException>()));
  });
}
