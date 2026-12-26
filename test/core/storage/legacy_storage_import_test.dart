import 'dart:io';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hivez_flutter/hivez_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:tawaq/core/storage/app_storage_paths.dart';
import 'package:tawaq/core/storage/legacy_storage_import.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/hive/hive_registrar.g.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(Hive.registerAdapters);

  late Directory sandbox;
  late Directory documents;
  late AppStoragePaths paths;

  setUp(() async {
    sandbox = await Directory.systemTemp.createTemp('tawaq-import-');
    documents = await Directory(p.join(sandbox.path, 'Documents')).create();
    final support = p.join(sandbox.path, 'AppData', 'Moath', 'Tawaq');
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => support);
    paths = await AppStoragePaths.resolve();
  });
  tearDown(() async {
    await Hive.close();
    await sandbox.delete(recursive: true);
  });

  Future<void> writeProfile(Directory folder) async {
    final settings = await Hive.openBox<String>(
      'riverpod_persist',
      path: folder.path,
    );
    await settings.put('PrayerSettingsNotifier', '{"saved":true}');
    final prayers = await Hive.openBox<PrayerCompletion>(
      'prayer_completions',
      path: folder.path,
    );
    await prayers.put(
      3,
      PrayerCompletion(
        id: 3,
        prayer: Prayer.asr,
        completionTime: DateTime.utc(2026, 10, 9, 21),
        status: CompletionStatus.jamaah,
      ),
    );
    await Hive.close();
  }

  Future<void> expectImported() async {
    final settings = await Hive.openBox<String>(
      'riverpod_persist',
      path: paths.hive.path,
    );
    expect(settings.get('PrayerSettingsNotifier'), '{"saved":true}');
    final prayers = await Hive.openBox<PrayerCompletion>(
      'prayer_completions',
      path: paths.hive.path,
    );
    expect(prayers.get(3)!.status, CompletionStatus.jamaah);
    await Hive.close();
  }

  Future<void> run({bool isMacOS = false, bool isWindows = false}) =>
      importLegacyStorage(
        paths,
        documentsDirectory: () async => documents,
        isMacOS: isMacOS,
        isWindows: isWindows,
      );

  test('beta.8 records in Documents are copied and left in place', () async {
    await writeProfile(documents);
    File(p.join(documents.path, 'thesis.hive')).writeAsStringSync('not ours');
    final before = File(p.join(documents.path, 'prayer_completions.hive'))
        .readAsBytesSync();

    await run();

    await expectImported();
    expect(File(p.join(paths.hive.path, 'thesis.hive')).existsSync(), isFalse);
    expect(
      File(p.join(documents.path, 'prayer_completions.hive')).readAsBytesSync(),
      before,
    );
  });

  test('an interrupted copy starts again from the originals', () async {
    await writeProfile(documents);
    final staging = Directory('${paths.hive.path}.importing')
      ..createSync(recursive: true);
    File(p.join(staging.path, 'riverpod_persist.hive')).writeAsBytesSync([1]);

    await run();

    await expectImported();
    expect(staging.existsSync(), isFalse);
  });

  test('current records are never replaced by older ones', () async {
    await writeProfile(documents);
    await paths.hive.create(recursive: true);
    await run();
    expect(paths.hive.listSync(), isEmpty);
  });

  test('a new user starts empty', () async {
    await run();
    expect(paths.hive.existsSync(), isFalse);
  });

  test('a failed copy throws and imports on the next try', () async {
    await writeProfile(documents);
    // A file where the staging folder belongs makes the copy fail.
    final blocker = File('${paths.hive.path}.importing')
      ..createSync(recursive: true);
    await expectLater(run(), throwsA(isA<FileSystemException>()));
    expect(paths.hive.existsSync(), isFalse);
    blocker.deleteSync();
    await run();
    await expectImported();
  });

  test('Linux without a Documents folder starts empty', () async {
    await importLegacyStorage(
      paths,
      documentsDirectory: () async =>
          throw MissingPlatformDirectoryException('none'),
      isMacOS: false,
      isWindows: false,
    );
    expect(paths.hive.existsSync(), isFalse);
  });

  test('records the system refuses to open are not skipped', () async {
    await writeProfile(documents);
    Process.runSync('chmod', ['000', documents.path]);
    addTearDown(() => Process.runSync('chmod', ['700', documents.path]));
    await expectLater(run(), throwsA(isA<FileSystemException>()));
    expect(paths.hive.existsSync(), isFalse);

    Process.runSync('chmod', ['700', documents.path]);
    await run();
    await expectImported();
  }, testOn: 'linux || mac-os');

  test('macOS reads Documents only after an earlier version ran', () async {
    await writeProfile(documents);
    await run(isMacOS: true);
    expect(paths.hive.existsSync(), isFalse);

    File(p.join(paths.logs.path, 'tawaq.log')).createSync(recursive: true);
    await run(isMacOS: true);
    await expectImported();
  });

  test('Windows data saved under the old company name is found', () async {
    final old = p.join(sandbox.path, 'AppData', 'com.example', 'Tawaq');
    await writeProfile(
      await Directory(p.join(old, 'hive')).create(recursive: true),
    );
    File(p.join(old, 'recitations', 'a.mp3')).createSync(recursive: true);
    await run(isWindows: true);
    await expectImported();
    expect(File(p.join(paths.recitations.path, 'a.mp3')).existsSync(), isTrue);
  });

  test('saved recitations move to the new folder', () async {
    File(p.join(paths.root.path, 'tawaq', 'recitations', '1-1 x', '001.mp3'))
        .createSync(recursive: true);
    await run();
    expect(
      File(p.join(paths.recitations.path, '1-1 x', '001.mp3')).existsSync(),
      isTrue,
    );
  });
}
