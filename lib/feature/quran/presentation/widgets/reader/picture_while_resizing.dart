import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Scales one picture of [child] while its room changes from frame to frame.
///
/// A page of the Mushaf takes too long to draw at a new size in every frame of
/// a panel that slides in or a window that is dragged wider. So the page keeps
/// the size it had, its picture follows the room, and once the room rests the
/// page is laid out and drawn sharp.
class PictureWhileResizing extends StatefulWidget {
  /// Keeps [child] still while its room changes.
  const new({required this.contentKey, required this.child, super.key});

  /// What [child] shows. When this changes, [child] is laid out at once.
  final Object contentKey;

  /// The page, which keeps its proportions in any room.
  final Widget child;

  @override
  State<PictureWhileResizing> createState() => _PictureWhileResizingState();
}

class _PictureWhileResizingState extends State<PictureWhileResizing> {
  /// Frames without a change after which the room rests.
  static const _restFrames = 4;

  final _picture = SnapshotController();

  /// The size [PictureWhileResizing.child] is laid out at, and its room.
  Size? _laid;
  Size? _room;

  /// Frames since the room last changed, or null while it rests.
  int? _quiet;

  @override
  void didUpdateWidget(PictureWhileResizing old) {
    super.didUpdateWidget(old);
    if (old.contentKey != widget.contentKey) _rest();
  }

  @override
  void dispose() {
    _picture.dispose();
    super.dispose();
  }

  void _rest() {
    _laid = null;
    _room = null;
    _quiet = null;
    _picture.allowSnapshotting = false;
  }

  void _moved() {
    final waiting = _quiet != null;
    _quiet = 0;
    if (waiting) return;
    _picture.allowSnapshotting = true;
    _countFrame();
  }

  void _countFrame() => SchedulerBinding.instance.scheduleFrameCallback((_) {
    final quiet = _quiet;
    if (!mounted || quiet == null) return;
    _quiet = quiet + 1;
    if (quiet + 1 < _restFrames) return _countFrame();
    setState(_rest);
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final room = constraints.biggest;
      if (_room != null && _room != room) _moved();
      _room = room;
      return FittedBox(
        child: SizedBox.fromSize(
          size: _laid ??= room,
          child: SnapshotWidget(controller: _picture, child: widget.child),
        ),
      );
    },
  );
}
