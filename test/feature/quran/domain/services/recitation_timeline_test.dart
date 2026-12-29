import 'package:flutter_test/flutter_test.dart';
import 'package:tawaq/feature/quran/domain/models/surah_timing.dart';
import 'package:tawaq/feature/quran/domain/services/recitation_timeline.dart';

void main() {
  group('RecitationTimeline', () {
    const timing = SurahTiming(
      surah: 1,
      readId: 1,
      ayat: [
        AyahTiming(ayah: 1, startMs: 0, endMs: 5000),
        AyahTiming(ayah: 2, startMs: 5000, endMs: 12000),
        AyahTiming(ayah: 3, startMs: 12000, endMs: 20000),
      ],
    );

    test('hasTiming is false when timing is null', () {
      const timeline = RecitationTimeline();
      expect(timeline.hasTiming, isFalse);
    });

    test('totalDuration comes from timing totalMs', () {
      const timeline = RecitationTimeline(timing: timing);
      expect(timeline.totalDuration, const Duration(milliseconds: 20000));
    });

    test('ayahAt returns correct ayah for a position', () {
      const timeline = RecitationTimeline(timing: timing);
      expect(timeline.ayahAt(const Duration(milliseconds: 1000)), 1);
      expect(timeline.ayahAt(const Duration(milliseconds: 7000)), 2);
      expect(timeline.ayahAt(const Duration(milliseconds: 15000)), 3);
    });

    test('ayahAt returns null without timing', () {
      const timeline = RecitationTimeline();
      expect(timeline.ayahAt(const Duration(milliseconds: 1000)), isNull);
    });

    test('the ayah just recited lasts until the next one starts', () {
      // Read 282, surah 20: the pause after ayah 112 has no ayah of its own.
      const timeline = RecitationTimeline(
        timing: SurahTiming(
          surah: 20,
          readId: 282,
          ayat: [
            AyahTiming(ayah: 0, startMs: 0, endMs: 900000),
            AyahTiming(ayah: 111, startMs: 970010, endMs: 982581),
            AyahTiming(ayah: 112, startMs: 982870, endMs: 992141),
            AyahTiming(ayah: 113, startMs: 992610, endMs: 1007941),
          ],
        ),
      );
      int? at(int ms) => timeline.ayahAt(Duration(milliseconds: ms));
      expect(at(992140), 112);
      expect(at(992141), 112);
      expect(at(992609), 112);
      expect(at(992610), 113);
      expect(at(970009), isNull, reason: 'before the first ayah');
      expect(at(1009000), 113, reason: 'after the last ayah');
    });

    test('startOfAyah and endOfAyah return segment bounds', () {
      const timeline = RecitationTimeline(timing: timing);
      expect(timeline.startOfAyah(2), const Duration(milliseconds: 5000));
      expect(timeline.endOfAyah(2), const Duration(milliseconds: 12000));
    });

    test('rangeStart and rangeEnd use range markers when set', () {
      const timeline = RecitationTimeline(
        timing: timing,
        rangeStartAyah: 2,
        rangeEndAyah: 3,
      );
      expect(timeline.rangeStart, const Duration(milliseconds: 5000));
      expect(timeline.rangeEnd, const Duration(milliseconds: 20000));
    });

    test('clampToRange clamps inside range', () {
      const timeline = RecitationTimeline(
        timing: timing,
        rangeStartAyah: 2,
        rangeEndAyah: 3,
      );
      expect(
        timeline.clampToRange(const Duration(milliseconds: 1000)),
        const Duration(milliseconds: 5000),
      );
      expect(
        timeline.clampToRange(const Duration(milliseconds: 25000)),
        const Duration(milliseconds: 20000),
      );
      expect(
        timeline.clampToRange(const Duration(milliseconds: 7000)),
        const Duration(milliseconds: 7000),
      );
    });

    test('clampToRange passes through position when untimed', () {
      const timeline = RecitationTimeline();
      const target = Duration(milliseconds: 723046);
      expect(timeline.clampToRange(target), target);
    });

    test('clampToRange clamps whole timed surah to totalDuration', () {
      const timeline = RecitationTimeline(timing: timing);
      expect(
        timeline.clampToRange(const Duration(milliseconds: 25000)),
        const Duration(milliseconds: 20000),
      );
      expect(
        timeline.clampToRange(const Duration(milliseconds: 7000)),
        const Duration(milliseconds: 7000),
      );
    });

    test('snapToNearestAyah snaps to containing ayah start', () {
      const timeline = RecitationTimeline(timing: timing);
      expect(
        timeline.snapToNearestAyah(const Duration(milliseconds: 1000)),
        const Duration(),
      );
      expect(
        timeline.snapToNearestAyah(const Duration(milliseconds: 7000)),
        const Duration(milliseconds: 5000),
      );
      expect(
        timeline.snapToNearestAyah(const Duration(milliseconds: 9000)),
        const Duration(milliseconds: 5000),
      );
      expect(
        timeline.snapToNearestAyah(const Duration(milliseconds: 11900)),
        const Duration(milliseconds: 5000),
      );
      expect(
        timeline.snapToNearestAyah(const Duration(milliseconds: 15000)),
        const Duration(milliseconds: 12000),
      );
    });

    test('snapToNearestAyah returns original position without timing', () {
      const timeline = RecitationTimeline();
      const pos = Duration(milliseconds: 5000);
      expect(timeline.snapToNearestAyah(pos), pos);
    });

    test('nextAyahAtOrAfter finds next playable ayah', () {
      const timeline = RecitationTimeline(timing: timing);
      expect(
        timeline.nextAyahAtOrAfter(const Duration(milliseconds: 1000)),
        2,
      );
      expect(
        timeline.nextAyahAtOrAfter(const Duration(milliseconds: 5001)),
        3,
      );
      expect(
        timeline.nextAyahAtOrAfter(const Duration(milliseconds: 20000)),
        3,
      );
    });
  });
}
