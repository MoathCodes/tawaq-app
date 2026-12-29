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
      offenders(RegExp(r'\bFSelectTile\(')),
      isEmpty,
      reason: 'It puts the tick first. Use FSelectTile.suffix.',
    );
  });

  test('a click outside a menu only closes it', () {
    expect(
      offenders(
        RegExp(r'\bFPopover(Menu)?\((?![^;]{0,80}groupId: focus)'),
        except: const [
          // The page stays in use beside these: the study panel while an ayah
          // is chosen, and the results under a search box.
          'widgets/quran_header_widget.dart',
          'selectors/quran_search_field.dart',
          'location_section/location_controls.dart',
        ],
      ),
      isEmpty,
      reason: 'Wrap it in PopoverFocus and give it the scope as its groupId.',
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
