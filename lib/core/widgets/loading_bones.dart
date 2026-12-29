import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:tawaq/core/widgets/animation_entry.dart';
import 'package:tawaq/theme/theme.dart';

/// Still, quiet shapes where content is on its way.
///
/// They wait a moment before they show, so a quick load never flashes them.
class LoadingBones extends StatelessWidget {
  /// Creates [LoadingBones] around a layout made of [LoadingBone]s.
  const new({required this.child, super.key});

  /// The layout of what is coming.
  final Widget child;

  static const _patience = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) => AnimationEntry(
    delay: _patience,
    child: Skeletonizer.zone(
      effect: SolidColorEffect(color: context.theme.colors.muted),
      child: child,
    ),
  );
}

/// One line, name or button that is on its way.
class LoadingBone extends StatelessWidget {
  /// Creates a [LoadingBone].
  const new({this.width, this.height = 14, super.key});

  /// Fixed width. Null fills the space.
  final double? width;

  /// Height of the shape.
  final double height;

  @override
  Widget build(BuildContext context) => Bone(
    width: width ?? double.infinity,
    height: height,
    borderRadius: context.theme.radii.sm,
  );
}

/// A paragraph that is on its way.
class LoadingLines extends StatelessWidget {
  /// Creates [LoadingLines].
  const new({this.count = 3, this.height = 30, this.rtl = true, super.key});

  /// Number of lines. The last one is shorter.
  final int count;

  /// Height of a line with its spacing.
  final double height;

  /// Whether the text reads from the right, as every source does.
  final bool rtl;

  @override
  Widget build(BuildContext context) => LoadingBones(
    child: LoadingLinesBody(count: count, height: height, rtl: rtl),
  );
}

/// The shapes of [LoadingLines], for a card that has other shapes too.
class LoadingLinesBody extends StatelessWidget {
  /// Creates [LoadingLinesBody].
  const new({
    required this.count,
    required this.height,
    this.rtl = true,
    super.key,
  });

  /// Number of lines. The last one is shorter.
  final int count;

  /// Height of a line with its spacing.
  final double height;

  /// Whether the text reads from the right.
  final bool rtl;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (var i = 0; i < count; i++)
        SizedBox(
          height: height,
          child: Align(
            alignment: rtl ? Alignment.centerRight : Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: i == count - 1 && count > 1 ? .62 : 1,
              child: LoadingBone(height: height * .5),
            ),
          ),
        ),
    ],
  );
}
