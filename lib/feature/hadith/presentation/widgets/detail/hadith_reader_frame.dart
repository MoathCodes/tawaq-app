import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/animation_entry.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_reader_scroll.dart';
import 'package:tawaq/theme/theme.dart';

/// The one frame an open hadith is read in, whatever list it comes from.
///
/// Its actions stand at the start, the cross at the end corner, and every line
/// below keeps to one edge.
class HadithReaderFrame extends ConsumerWidget {
  /// Creates a [HadithReaderFrame].
  const HadithReaderFrame({
    required this.scrollKey,
    required this.actions,
    required this.children,
    this.onClose,
    this.ready = true,
    super.key,
  });

  /// Space between the edge of the reader and its content.
  static const gutter = 20.0;

  /// Tells one open hadith from the next, to keep its reading position.
  final String scrollKey;

  /// What can be done with the open hadith.
  final Widget actions;

  /// The hadith, from its ruling down.
  final List<Widget> children;

  /// Closes the reader.
  final VoidCallback? onClose;

  /// Whether [children] have their full height.
  final bool ready;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.read(hadithSessionControllerProvider.notifier);
    final entry = ref.read(hadithSessionControllerProvider).reader;
    final nested = ref.watch(
      hadithSessionControllerProvider.select((s) => s.readerTrail.length > 1),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NonSelectable(
          child: Padding(
            // A button's empty margin hangs into the gutter, so its icon lines
            // up with the text below.
            padding: const EdgeInsets.symmetric(
              horizontal: gutter - 10,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                if (nested)
                  FButton.icon(
                    variant: .ghost,
                    semanticsTooltip: l10n.back,
                    onPress: controller.readerBack,
                    child: const Icon(FLucideIcons.arrowLeft, size: 18),
                  ),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: actions,
                  ),
                ),
                if (entry != null)
                  FButton.icon(
                    variant: .ghost,
                    semanticsTooltip: l10n.hadithCloseReader,
                    onPress: onClose ?? controller.clearSelection,
                    child: const Icon(FLucideIcons.x, size: 18),
                  ),
              ],
            ),
          ),
        ),
        Container(height: 1, color: context.theme.surfaces.hairline),
        Expanded(
          child: AnimationEntry(
            key: ValueKey(scrollKey),
            child: HadithReaderScroll(
              initialOffset: entry?.offset ?? 0,
              ready: ready,
              onOffsetChanged: (offset) =>
                  controller.setReaderPosition(offset: offset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.lg,
                children: children,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// How the text of an open hadith is set.
TextStyle hadithReaderTextStyle(BuildContext context) {
  final base = context.theme.typography.body.xl;
  return base.copyWith(fontSize: (base.fontSize ?? 20) * 1.2, height: 1.8);
}

/// The parts of an open hadith, one shown at a time.
class HadithReaderSections extends StatelessWidget {
  /// Creates [HadithReaderSections].
  const HadithReaderSections({
    required this.labels,
    required this.active,
    required this.body,
    required this.onChange,
    super.key,
  });

  /// Names of the parts.
  final List<String> labels;

  /// Index of the shown part.
  final int active;

  /// The shown part.
  final Widget body;

  /// Shows another part.
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      ClipRRect(
        borderRadius: context.theme.radii.md,
        child: ScrollEdgeFade(
          axis: Axis.horizontal,
          color: context.theme.colors.muted,
          child: FTabs(
            scrollable: true,
            expands: false,
            style: const .delta(spacing: 0),
            control: FTabControl.lifted(index: active, onChange: onChange),
            children: [
              for (final label in labels)
                FTabEntry(
                  label: NonSelectable(child: Text(label)),
                  child: const SizedBox.shrink(),
                ),
            ],
          ),
        ),
      ),
      body,
    ],
  );
}
