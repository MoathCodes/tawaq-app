// Fixture overrides belong to an independent root test scope.
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
// The scheduler is where Riverpod decides to ask for a frame.
// ignore: depend_on_referenced_packages, invalid_use_of_internal_member
import 'package:riverpod/src/framework.dart' show InternalProviderContainer;
import 'package:tawaq/core/audio/audio_lease.dart';
import 'package:tawaq/core/audio/audio_player_provider.dart';
import 'package:tawaq/core/audio/playback_state.dart';
import 'package:tawaq/core/widgets/stepped_loop.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_settings.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_state.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/player/recitation_equalizer.dart';

/// People listen for hours. Every frame draws the whole window again, so these
/// keep the parts that move all the time from asking for frames nobody sees.
void main() {
  group('the playhead', () {
    testWidgets('asks for no frame from the providers the app watches', (
      tester,
    ) async {
      late WidgetRef ref;
      await tester.pumpWidget(
        _scope(
          Consumer(
            builder: (context, r, _) {
              ref = r;
              r
                ..watch(recitationViewProvider)
                ..watch(recitationHasAyahTimingProvider);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (var ms = 33; ms < 1000; ms += 33) {
        _tick(ref, Duration(milliseconds: ms));
        // Riverpod asks for a frame as soon as one provider waits here.
        final waiting = ref.container.scheduler.stateToRefresh;
        expect(waiting, isEmpty, reason: 'at $ms ms');
      }
    });

    testWidgets('asks for one frame a step where it is shown', (tester) async {
      late WidgetRef ref;
      final shown = <Duration>[];
      await tester.pumpWidget(
        _scope(
          Consumer(
            builder: (context, r, _) {
              ref = r;
              shown.add(watchPlayhead(r, step: const Duration(seconds: 1)));
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      shown.clear();

      for (var ms = 100; ms <= 3000; ms += 100) {
        _tick(ref, Duration(milliseconds: ms));
        await tester.pump();
      }
      expect(shown, const [
        Duration(seconds: 1),
        Duration(seconds: 2),
        Duration(seconds: 3),
      ]);

      _tick(ref, const Duration(milliseconds: 9400));
      await tester.pump();
      expect(shown.last, const Duration(milliseconds: 9400));
    });
  });

  group('the bars', () {
    testWidgets('move a few times a second and repaint only themselves', (
      tester,
    ) async {
      final around = _CountingPainter();
      await tester.pumpWidget(_bars(around: around, animating: true));
      await tester.pump();
      final painted = around.count;

      var steps = 0;
      for (var ms = 0; ms < 2000; ms += 16) {
        await tester.binding.delayed(const Duration(milliseconds: 16));
        final bars = tester.renderObject(find.byType(CustomPaint).last);
        if (bars.debugNeedsPaint) steps++;
        await tester.pump();
      }
      expect(steps, 2 * SteppedLoop.defaultStepsPerSecond);
      expect(around.count, painted);
    });

    testWidgets('begin where the text begins', (tester) async {
      Future<List<double>> places(TextDirection direction) async {
        await tester.pumpWidget(_bars(animating: true, direction: direction));
        await tester.pump();
        final places = <double>[];
        final bars = tester.renderObject(find.byType(CustomPaint).last);
        expect(
          bars,
          paints..everything((method, arguments) {
            if (method == #drawRRect) {
              final bar = arguments.first as RRect;
              places.add(bar.left);
            }
            return true;
          }),
        );
        return places;
      }

      final english = await places(TextDirection.ltr);
      final arabic = await places(TextDirection.rtl);
      expect(english, hasLength(3));
      expect(english.first, lessThan(english.last));
      expect(arabic, english.reversed);
    });

    testWidgets('stand still when they should', (tester) async {
      Future<bool> moves(Widget widget) async {
        await tester.pumpWidget(widget);
        await tester.pump();
        final before = tester.binding.hasScheduledFrame;
        await tester.binding.delayed(const Duration(seconds: 1));
        return before || tester.binding.hasScheduledFrame;
      }

      expect(await moves(_bars(animating: true)), isTrue);
      expect(await moves(_bars(animating: false)), isFalse);
      expect(
        await moves(TickerMode(enabled: false, child: _bars(animating: true))),
        isFalse,
        reason: 'on a page nobody sees',
      );
      expect(
        await moves(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: _bars(animating: true),
          ),
        ),
        isFalse,
        reason: 'with reduced motion',
      );
    });

    testWidgets('stop while the window is hidden, then carry on', (
      tester,
    ) async {
      await tester.pumpWidget(_bars(animating: true));
      await tester.pump();
      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      expect(SchedulerBinding.instance.framesEnabled, isFalse);
      await tester.binding.delayed(const Duration(seconds: 1));
      final bars = tester.renderObject(find.byType(CustomPaint).last);
      expect(bars.debugNeedsPaint, isFalse);

      [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      await tester.pump();
      await tester.binding.delayed(const Duration(seconds: 1));
      expect(bars.debugNeedsPaint, isTrue);
    });
  });
}

void _tick(WidgetRef ref, Duration position) {
  (ref.read(audioSessionProvider.notifier) as _Audio).move(position);
  (ref.read(recitationControllerProvider.notifier) as _Playing).move(position);
}

Widget _scope(Widget child) => ProviderScope(
  overrides: [
    recitationControllerProvider.overrideWith(_Playing.new),
    audioSessionProvider.overrideWith(_Audio.new),
    recitationSettingsProvider.overrideWith(_Settings.new),
  ],
  child: child,
);

Widget _bars({
  required bool animating,
  CustomPainter? around,
  TextDirection direction = TextDirection.rtl,
}) =>
    Directionality(
      textDirection: direction,
      child: CustomPaint(
        painter: around,
        child: Center(
          child: RecitationEqualizer(
            color: const Color(0xFF000000),
            animating: animating,
          ),
        ),
      ),
    );

class _CountingPainter extends CustomPainter {
  int count = 0;

  @override
  void paint(Canvas canvas, Size size) => count++;

  @override
  bool shouldRepaint(_CountingPainter oldDelegate) => false;
}

class _Playing extends RecitationController {
  @override
  RecitationState build() => const RecitationState(
    status: RecitationStatus.playing,
    active: true,
    surah: 2,
  );

  void move(Duration position) => state = state.copyWith(position: position);
}

class _Audio extends AudioSession {
  @override
  AudioSessionSnapshot build() => const AudioSessionSnapshot(
    owner: kRecitationLeaseOwner,
    lifecycle: AudioSessionLifecycle.playing,
    duration: Duration(minutes: 60),
  );

  void move(Duration position) => state = state.copyWith(position: position);
}

class _Settings extends RecitationSettingsNotifier {
  @override
  Future<RecitationSettings> build() async => RecitationSettings.initial();
}
