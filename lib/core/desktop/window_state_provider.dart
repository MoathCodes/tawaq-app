import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tawaq/core/utils/platform.dart';
import 'package:window_manager/window_manager.dart';

part 'window_state_provider.g.dart';

/// Canonical native window flags.
class NativeWindowSnapshot {
  const new({required this.visible, required this.maximized});

  final bool visible;
  final bool maximized;
}

/// Single listener-backed authority for native window flags.
@Riverpod(keepAlive: true)
class NativeWindowState extends _$NativeWindowState {
  bool _closed = false;

  @override
  Future<NativeWindowSnapshot> build() async {
    if (!isDesktopPlatform) {
      return const NativeWindowSnapshot(visible: true, maximized: false);
    }
    final listener = _NativeWindowListener(refresh);
    windowManager.addListener(listener);
    ref.onDispose(() => windowManager.removeListener(listener));
    return await _query() ??
        const NativeWindowSnapshot(visible: true, maximized: false);
  }

  /// Stops asking the native window. Call it right before destroying the
  /// window: closing sends more events, and on Linux a question to a window
  /// that is gone crashes the app.
  void close() => _closed = true;

  Future<NativeWindowSnapshot?> _query() async {
    if (_closed) return null;
    final visible = await windowManager.isVisible();
    if (_closed) return null;
    final maximized = await windowManager.isMaximized();
    return NativeWindowSnapshot(visible: visible, maximized: maximized);
  }

  /// Re-queries native state after a command or OS event.
  Future<void> refresh() async {
    if (!isDesktopPlatform) return;
    final next = await _query();
    if (next != null && ref.mounted) state = AsyncData(next);
  }
}

class _NativeWindowListener with WindowListener {
  new(this._refresh);

  final Future<void> Function() _refresh;

  @override
  void onWindowEvent(String eventName) => _refresh();

  @override
  void onWindowMaximize() => _refresh();

  @override
  void onWindowUnmaximize() => _refresh();
}
