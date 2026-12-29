import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The app has one widget for each of these. A second one looks and works a
/// little differently, and the two drift further apart with every change.
void main() {
  Iterable<String> offenders(
    RegExp pattern, {
    List<String> except = const [],
  }) => [
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File &&
          file.path.endsWith('.dart') &&
          !except.any(file.path.endsWith) &&
          pattern.hasMatch(file.readAsStringSync()))
        file.path,
  ];

  test('every tab bar is a SegmentedChoice', () {
    expect(
      offenders(RegExp(r'\bFTabs\b\s*[(.]')),
      isEmpty,
      reason: 'FTabs cuts a long label off. Use SegmentedChoice.',
    );
  });

  test('every tick stands at the end of its row', () {
    expect(
      // The share windows pick several at once, with a box before each.
      offenders(
        RegExp(r'\bFSelectTile\('),
        except: const ['_share_window.dart'],
      ),
      isEmpty,
      reason: 'It puts the tick first. Use FSelectTile.suffix.',
    );
  });

  test('every search field is an AppSearchField', () {
    expect(
      offenders(
        RegExp(r'\bFTextField\([^;]{0,900}FLucideIcons\.search\b'),
        except: const ['core/widgets/app_search_field.dart'],
      ),
      isEmpty,
      reason: 'Use AppSearchField.',
    );
  });
}
