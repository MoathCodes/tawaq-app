import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Moves [value] from 0 to 1 and back, for as long as [run] is on, in a few
/// steps a second.
///
/// An `AnimationController` that repeats asks for a frame on every refresh of
/// the screen, and on Linux each frame draws the whole window again. A small
/// decoration that moves for hours does not need that: give this to a painter
/// as its `repaint`, and only the steps draw.
class SteppedLoop extends ChangeNotifier implements ValueListenable<double> {
  /// Creates a [SteppedLoop] that takes [period] to go one way.
  new({required this.period, this.stepsPerSecond = defaultStepsPerSecond});

  /// Few enough to cost next to nothing, enough to read as movement.
  static const defaultStepsPerSecond = 8;

  /// Time from 0 to 1.
  Duration period;

  /// How often [value] changes.
  final int stepsPerSecond;

  Timer? _timer;
  AppLifecycleListener? _window;
  int _elapsedMicros = 0;

  @override
  double get value {
    final turns = _elapsedMicros / period.inMicroseconds % 2;
    return turns <= 1 ? turns : 2 - turns;
  }

  /// Starts or stops the loop. It carries on from where it stopped, and rests
  /// while the window is hidden.
  void run(bool on) {
    if (on == (_window != null)) return;
    if (on) {
      _window = AppLifecycleListener(onShow: _start, onHide: _rest);
      if (SchedulerBinding.instance.framesEnabled) _start();
    } else {
      _rest();
      _window?.dispose();
      _window = null;
    }
  }

  void _start() {
    final step = Duration(microseconds: 1000000 ~/ stepsPerSecond);
    _timer ??= Timer.periodic(step, (_) {
      _elapsedMicros += step.inMicroseconds;
      notifyListeners();
    });
  }

  void _rest() {
    _timer?.cancel();
    _timer = null;
  }

  /// Goes back to 0 and stops.
  void reset() {
    run(false);
    if (_elapsedMicros == 0) return;
    _elapsedMicros = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    run(false);
    super.dispose();
  }
}
