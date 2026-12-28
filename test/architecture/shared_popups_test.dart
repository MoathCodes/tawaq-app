import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  List<String> filesWith(bool Function(String source) wrong) => [
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File && file.path.endsWith('.dart'))
        if (wrong(file.readAsStringSync())) file.path,
  ];

  // Forui draws a tip inside the page, where the title bar cuts it off.
  test('every tooltip is drawn above the whole window', () {
    expect(filesWith(RegExp(r'\bFTooltip\(').hasMatch), [
      'lib/core/widgets/app_tooltip.dart',
    ]);
  });

  // One frame, one backdrop and one entrance for every dialog.
  test('every dialog opens with showAppDialog', () {
    expect(
      filesWith(
        RegExp(
          r'\b(showDialog|showFDialog|showGeneralDialog|FDialog|AlertDialog)'
          r'(\.\w+)?[<(]',
        ).hasMatch,
      ),
      unorderedEquals([
        'lib/core/widgets/dialog_shell.dart',
        // The jump box is a search, not a framed dialog.
        'lib/app/jump/jump_box.dart',
      ]),
    );
  });

  // Without a builder, Flutter draws its own menu, unlike the app's others.
  test('text fields and reading text share one right-click menu', () {
    final field = RegExp(
      r'\b(FTextField(\.multiline)?|FAutocomplete<\w+>\.builder|SelectionArea)'
      r'\((?=\n)',
    );
    expect(
      filesWith((source) {
        for (final match in field.allMatches(source)) {
          final start = source.substring(match.end).trimLeft();
          final arguments = start.split('\n').take(4).join();
          if (!arguments.contains('contextMenuBuilder:') ||
              !arguments.contains('TextMenu.')) {
            return true;
          }
        }
        return false;
      }),
      isEmpty,
    );
  });
}
