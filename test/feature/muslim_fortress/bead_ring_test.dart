import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/tasbih/bead_ring.dart';

void main() {
  test('a round has one bead for each count, up to a hundred', () {
    expect(BeadRing.beadsFor(7), 7);
    expect(BeadRing.beadsFor(33), 33);
    expect(BeadRing.beadsFor(100), 100);
    expect(BeadRing.beadsFor(1000), kMostBeads);
    expect(BeadRing.beadsFor(0), kEndlessBeads);
  });

  test('a full round has carried every bead over', () {
    for (final target in [1, 7, 33, 100, 1000]) {
      expect(BeadRing.carried(0, target), 0);
      expect(
        BeadRing.carried(target, target),
        BeadRing.beadsFor(target),
        reason: '$target',
      );
    }
    expect(BeadRing.carried(500, 1000), 50);
  });

  test('without a target the string starts over', () {
    expect(BeadRing.carried(0, 0), 0);
    expect(BeadRing.carried(33, 0), 33);
    expect(BeadRing.carried(34, 0), 1);
  });
}
