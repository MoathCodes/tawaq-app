import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/core/desktop/linux_launcher_icon.dart';
import 'package:tawaq/theme/app_icon.dart';

class _Files extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(await File(key).readAsBytes());
}

void main() {
  late Directory root;
  late String home;
  late String system;
  late LinuxLauncherIcon launcher;

  File icon(String folder, int size) =>
      File('$folder/icons/hicolor/${size}x$size/apps/tawaq.png');
  void install(String folder) {
    File('$folder/applications/tawaq.desktop').createSync(recursive: true);
    for (final size in AppIconFiles.sizes) {
      icon(folder, size)
        ..createSync(recursive: true)
        ..writeAsBytesSync(
          File(AppIcon.standard.picture(size)).readAsBytesSync(),
        );
    }
  }

  void expectOwn(AppIcon expected) {
    for (final size in AppIconFiles.sizes) {
      expect(
        icon(home, size).readAsBytesSync(),
        File(expected.picture(size)).readAsBytesSync(),
        reason: '$size',
      );
    }
  }

  setUp(() {
    root = Directory.systemTemp.createTempSync('tawaq-icon-');
    home = '${root.path}/home';
    system = '${root.path}/usr/share';
    launcher = LinuxLauncherIcon(
      environment: {
        'XDG_DATA_HOME': home,
        'XDG_DATA_DIRS': '${root.path}/none:$system',
      },
      assets: _Files(),
    );
  });
  tearDown(() => root.deleteSync(recursive: true));

  test('nothing is written without an installed launcher', () async {
    expect(await launcher.show(AppIcon.sageDark), isFalse);
    expect(Directory(home).existsSync(), isFalse);
  });

  test('a package keeps its icon, and the person gets their own', () async {
    install(system);
    await launcher.show(AppIcon.sageDark);
    expectOwn(AppIcon.sageDark);
    expect(
      icon(system, 256).readAsBytesSync(),
      File(AppIcon.standard.picture(256)).readAsBytesSync(),
    );

    // Back to the icon of the package: nothing of ours stays behind.
    await launcher.show(AppIcon.standard);
    expect(
      Directory(home).listSync(recursive: true).whereType<File>(),
      isEmpty,
    );
  });

  test('a copy in the home folder always keeps an icon', () async {
    install(home);
    await launcher.show(AppIcon.neutralDark);
    expectOwn(AppIcon.neutralDark);
    await launcher.show(AppIcon.standard);
    expectOwn(AppIcon.standard);
  });

  test('the top folder changes only when an icon does', () async {
    install(home);
    final top = Directory('$home/icons/hicolor');
    final neighbour = File('${top.path}/64x64/apps/other.png')
      ..writeAsStringSync('other');
    final old = DateTime(2020);
    Process.runSync('touch', ['-d', '2020-01-01', top.path]);
    expect(top.statSync().modified.year, old.year);

    expect(await launcher.show(AppIcon.standard), isFalse);
    expect(top.statSync().modified.year, old.year);
    expect(await launcher.show(AppIcon.sageLight), isTrue);
    expect(top.statSync().modified.year, isNot(old.year));
    expect(neighbour.readAsStringSync(), 'other');
    expect(
      top.listSync().where((entry) => entry.path.contains('.tawaq-')),
      isEmpty,
    );
  });

  for (final (name, dark) in [('chosen look', true), ('default look', false)]) {
    test("a person's own icon stays with the $name", () async {
      install(system);
      final own = icon(home, 256)
        ..createSync(recursive: true)
        ..writeAsStringSync('mine');
      final look = dark ? AppIcon.sageDark : AppIcon.standard;
      expect(await launcher.show(look), isFalse);
      expect(own.readAsStringSync(), 'mine');

      // A link counts as well, wherever it points.
      own.deleteSync();
      Link(own.path).createSync(icon(system, 256).path);
      expect(await launcher.show(look), isFalse);
      expect(FileSystemEntity.isLinkSync(own.path), isTrue);
      expect(
        Directory(home).listSync(recursive: true, followLinks: false),
        hasLength(5),
        reason: 'the icon and its four folders',
      );
    }, skip: !Platform.isLinux);
  }
}
