import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Lucide chevrons and arrows already mirror themselves in Arabic. Picking the
/// opposite one by hand flips them twice, so they point the wrong way.
void main() {
  test('no screen flips a chevron or arrow by hand', () {
    final manualFlip = RegExp(
      r'(?:TextDirection\.rtl|[rR]tl)\s*\?\s*FLucideIcons\.'
      r'(?:chevrons?|arrow)(?:Left|Right)\b',
    );
    final offenders = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            manualFlip.hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(offenders, isEmpty);
  });

  test('no dropdown draws its own arrow', () {
    // Forui's arrow already has the field's padding. A bare icon touches the
    // edge.
    final bareArrow = RegExp(
      r'suffixBuilder:[^;]{0,300}FLucideIcons\.chevronDown\b',
    );
    final offenders = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            bareArrow.hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(offenders, isEmpty);
  });
}
