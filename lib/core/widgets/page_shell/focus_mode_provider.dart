import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'focus_mode_provider.g.dart';

/// Whether the open page has asked the shell to step aside.
///
/// Lasts until the page leaves it, and never across a restart.
@Riverpod(keepAlive: true)
class FocusMode extends _$FocusMode {
  @override
  bool build() => false;

  /// Hides or shows what surrounds the page.
  void set({required bool on}) => state = on;

  /// Flips between the two.
  void toggle() => state = !state;
}
