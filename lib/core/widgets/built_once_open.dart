import 'package:flutter/widgets.dart';

/// The content of a section that folds, built when it first opens.
///
/// Forui's accordion builds and measures its closed sections too. Most stay
/// closed. Closing keeps the content, so it can fold away and holds its state.
class BuiltOnceOpen extends StatefulWidget {
  /// Creates a [BuiltOnceOpen].
  const new({required this.open, required this.child, super.key});

  /// Whether the section is open.
  final bool open;

  /// The section's content.
  final Widget child;

  @override
  State<BuiltOnceOpen> createState() => _BuiltOnceOpenState();
}

class _BuiltOnceOpenState extends State<BuiltOnceOpen> {
  late bool _opened = widget.open;

  @override
  void didUpdateWidget(covariant BuiltOnceOpen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _opened |= widget.open;
  }

  @override
  Widget build(BuildContext context) =>
      _opened ? widget.child : const SizedBox.shrink();
}
