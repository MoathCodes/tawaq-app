import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ship gate propagates failed generation, analysis, test and package commands', () async {
    final root = await Directory.systemTemp.createTemp('tawaq-checks-fixture-');
    addTearDown(() => root.delete(recursive: true));
    final tool = await Directory('${root.path}/tool').create();
    await File('tool/checks.sh').copy('${tool.path}/checks.sh');
    await File('tool/step8_shipgate_verify.sh')
        .copy('${tool.path}/step8_shipgate_verify.sh');
    await File('${tool.path}/codegen.sh').writeAsString(r'''#!/usr/bin/env bash
if [[ "$FAIL_STAGE" == codegen ]]; then exit 77; fi
''');
    final bin = await Directory('${root.path}/bin').create();
    for (final command in ['dart', 'flutter', 'python3']) {
      final file = File('${bin.path}/$command');
      await file.writeAsString(r'''#!/usr/bin/env bash
stage="$(basename "$0") $*"
if [[ "$FAIL_STAGE" == "$stage" ]]; then exit 77; fi
if [[ "$FAIL_STAGE" == package && "$PWD" == */packages/mushaf_reader ]]; then exit 77; fi
exit 0
''');
      await Process.run('chmod', ['+x', file.path]);
    }
    for (final package in [
      'mushaf_reader/example',
      'hisn_elmoslem',
      'adhan_dart',
      'desktop_tray',
    ]) {
      await Directory('${root.path}/packages/$package').create(recursive: true);
    }
    for (final stage in [
      'codegen',
      'dart analyze',
      'flutter analyze --no-fatal-infos',
      'flutter test',
      "python3 -m unittest discover -s tool/release -p test_*.py",
      'package',
      'none',
    ]) {
      final result = await Process.run(
        'bash',
        ['tool/step8_shipgate_verify.sh'],
        workingDirectory: root.path,
        environment: {
          'PATH': '${bin.path}:${Platform.environment['PATH']}',
          'FAIL_STAGE': stage,
          'GITHUB_STEP_SUMMARY': '${root.path}/summary-${stage.hashCode}.md',
        },
      );
      expect(
        result.exitCode,
        stage == 'none' ? 0 : 77,
        reason: '$stage: ${result.stdout}\n${result.stderr}',
      );
      // Timing never hides a failure, and a failed run still reports how far it got.
      final summary = File('${root.path}/summary-${stage.hashCode}.md')
          .readAsStringSync();
      expect(summary, contains('| Stage | Seconds |'), reason: stage);
      expect(
        summary,
        contains(stage == 'none' ? '| adhan_dart |' : '| app codegen |'),
      );
    }
  });
}
