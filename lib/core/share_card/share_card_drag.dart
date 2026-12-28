import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:super_drag_and_drop/super_drag_and_drop.dart';

/// Lets a card be dragged into another app: as a file for a folder or a chat,
/// and as a picture for an editor.
class ShareCardDrag extends StatelessWidget {
  /// Creates the drag surface.
  const new({
    required this.name,
    required this.png,
    required this.child,
    super.key,
  });

  /// File name without an ending.
  final String name;

  /// Draws the card. Null while there is none to drag.
  final Future<Uint8List> Function()? png;

  /// What is dragged.
  final Widget child;

  @override
  Widget build(BuildContext context) => DragItemWidget(
    allowedOperations: () => [DropOperation.copy],
    dragItemProvider: (_) async {
      final bytes = await png?.call();
      if (bytes == null) return null;
      final item = DragItem(suggestedName: '$name.png')
        ..add(Formats.png(bytes));
      final file = await _onDisk(bytes);
      if (file != null) item.add(Formats.fileUri(file.uri));
      return item;
    },
    child: DraggableWidget(
      isLocationDraggable: (_) => png != null,
      child: child,
    ),
  );

  /// The app that receives a file reads it after the drop, so it stays. The
  /// next drag clears what an hour has passed for.
  Future<File?> _onDisk(Uint8List bytes) async {
    try {
      final folder = Directory(
        p.join(Directory.systemTemp.path, 'tawaq-share'),
      );
      await folder.create(recursive: true);
      final old = DateTime.now().subtract(const Duration(hours: 1));
      for (final entry in folder.listSync()) {
        if (entry.statSync().modified.isBefore(old)) {
          entry.deleteSync(recursive: true);
        }
      }
      final own = await folder.createTemp();
      final file = File(p.join(own.path, '$name.png'));
      return await file.writeAsBytes(bytes, flush: true);
    } on FileSystemException {
      return null;
    }
  }
}

/// Lets several saved [files] be dragged together by [child].
class ShareFilesDrag extends StatefulWidget {
  /// Creates the drag surface.
  const new({required this.files, required this.child, super.key});

  /// The files.
  final List<File> files;

  /// What is dragged.
  final Widget child;

  @override
  State<ShareFilesDrag> createState() => _ShareFilesDragState();
}

class _ShareFilesDragState extends State<ShareFilesDrag> {
  late List<GlobalKey<DragItemWidgetState>> _keys = _fresh();

  List<GlobalKey<DragItemWidgetState>> _fresh() => [
    for (final _ in widget.files) GlobalKey(),
  ];

  @override
  void didUpdateWidget(ShareFilesDrag old) {
    super.didUpdateWidget(old);
    if (old.files.length != widget.files.length) _keys = _fresh();
  }

  @override
  Widget build(BuildContext context) {
    Widget result = DraggableWidget(
      dragItemsProvider: (_) => [for (final key in _keys) ?key.currentState],
      child: widget.child,
    );
    for (final (index, file) in widget.files.indexed.toList().reversed) {
      result = DragItemWidget(
        key: _keys[index],
        allowedOperations: () => [DropOperation.copy],
        dragItemProvider: (_) =>
            DragItem(suggestedName: p.basename(file.path))
              ..add(Formats.fileUri(file.uri)),
        child: result,
      );
    }
    return result;
  }
}
