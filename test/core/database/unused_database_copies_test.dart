import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:tawaq/core/database/unused_database_copies.dart';
import 'package:tawaq/core/storage/app_storage_paths.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory sandbox;
  late AppStoragePaths paths;

  File file(Directory directory, String name) =>
      File(p.join(directory.path, name));

  setUp(() async {
    sandbox = await Directory.systemTemp.createTemp('tawaq-copies-');
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => sandbox.path);
    paths = await AppStoragePaths.resolve();
  });
  tearDown(() => sandbox.delete(recursive: true));

  final copies = <File Function()>[
    () => file(paths.contentDatabases, 'Quraan_IK.db'),
    () => file(paths.contentDatabases, 'Quraan_IK.db.version.json'),
    () => file(paths.fortress, 'corpus-abc-ready/hisn_elmoslem.db'),
  ];
  final quranCopies = <File Function()>[
    () => file(paths.quran, 'ayahs.hive'),
    () => file(paths.quran, 'ayahs.lock'),
    () => file(paths.quran, 'manifest.json'),
  ];
  final kept = <File Function()>[
    () => file(paths.quran, 'something_else.hive'),
    () => file(paths.dorar, 'cache.db'),
    () => file(paths.editions, 'mujahid.db'),
    () => file(paths.hive, 'quran_ayah_notes.hive'),
    () => file(paths.contentDatabases, 'something_else.db'),
  ];

  Future<void> writeAll() async {
    for (final entry in [...copies, ...quranCopies, ...kept]) {
      await entry().create(recursive: true);
    }
  }

  test('deletes old copies and nothing else', () async {
    await writeAll();

    await deleteUnusedDatabaseCopies(paths, assetsRoot: sandbox);

    for (final entry in [...copies, ...quranCopies]) {
      expect(entry().existsSync(), isFalse, reason: entry().path);
    }
    for (final entry in kept) {
      expect(entry().existsSync(), isTrue, reason: entry().path);
    }
    // A second start finds nothing to do.
    await deleteUnusedDatabaseCopies(paths, assetsRoot: sandbox);
  });

  test('keeps the copies where assets cannot be read in place', () async {
    await writeAll();

    await deleteUnusedDatabaseCopies(paths);

    for (final entry in copies) {
      expect(entry().existsSync(), isTrue, reason: entry().path);
    }
    // The Quran is read from memory on every platform.
    for (final entry in quranCopies) {
      expect(entry().existsSync(), isFalse, reason: entry().path);
    }
  });
}
