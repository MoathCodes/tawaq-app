import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/recitation_drawer.dart';
import 'package:tawaq/l10n/app_localizations.dart';

void main() {
  setUpAll(initializeDateFormatting);

  test('the player names the ayah and the round of a repeated range', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    String at({required int rounds, required int left, int? ayah = 3}) =>
        playbackProgress(
          l10n,
          ayah: ayah,
          rangeRepeat: rounds,
          repeatsRemaining: left,
        );
    expect(at(rounds: 2, left: 2), 'Ayah 3 · Loop 1 of 2');
    expect(at(rounds: 2, left: 1), 'Ayah 3 · Loop 2 of 2');
    expect(at(rounds: 1, left: 1), 'Ayah 3');
    expect(at(rounds: 1, left: 1, ayah: null), isEmpty);
  });
}
