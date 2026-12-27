import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // Forui leaves a menu open after a choice unless the item hides it, and only
  // `menuBuilder` hands the item something to hide.
  test('every menu can close when something is chosen from it', () {
    final open = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final source = file.readAsStringSync();
      for (final menu in 'FPopoverMenu('.allMatches(source)) {
        final body = source.substring(menu.end);
        final end = body.indexOf('builder: (');
        final items = end < 0 ? body : body.substring(0, end);
        if (!items.contains('menuBuilder:') ||
            !items.contains('popover.hide()')) {
          open.add(file.path);
        }
      }
    }
    expect(open, isEmpty);
  });

  // Escape reaches a popover only while it has the focus, which a mouse click
  // does not give it. `PopoverFocusScope.toggle` does.
  test('every popover opens with the keyboard inside it', () {
    final toggle = RegExp(r'\b(popover|controller|menu)\.toggle\b');
    final deaf = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          if (file.readAsStringSync() case final source
              when source.contains(RegExp(r'FPopover(Menu)?\(')) &&
                  toggle.hasMatch(source))
            file.path,
    ];
    expect(deaf, isEmpty);
  });
}
