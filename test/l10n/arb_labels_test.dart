import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// JSON keeps the last of two equal keys without a word, so a label changed in
/// its first place would not change in the app.
void main() {
  for (final language in ['ar', 'en']) {
    test('no label is listed twice in app_$language.arb', () {
      final seen = <String>{};
      final twice = [
        for (final line in File('lib/l10n/app_$language.arb').readAsLinesSync())
          if (RegExp(r'^  "([^"]+)":').firstMatch(line)?[1] case final key?)
            if (!seen.add(key)) key,
      ];
      expect(twice, isEmpty);
      expect(seen, isNotEmpty);
    });
  }
}
