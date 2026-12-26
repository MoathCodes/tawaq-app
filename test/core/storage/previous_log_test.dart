import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/core/logging/logger_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the last session log survives one restart', () async {
    final root = await Directory.systemTemp.createTemp('tawaq-log-');
    addTearDown(() async {
      await logger.close();
      await root.delete(recursive: true);
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => root.path,
        );
    final log = File('${root.path}/logs/tawaq.log')
      ..createSync(recursive: true)
      ..writeAsStringSync('crash details');
    final previous = File('${root.path}/logs/tawaq.previous.log')
      ..writeAsStringSync('older session');

    await initFileLogging();
    // A startup retry in the same session keeps both files.
    await initFileLogging();

    expect(previous.readAsStringSync(), 'crash details');
    expect(log.readAsStringSync(), isNot(contains('crash details')));
  });
}
