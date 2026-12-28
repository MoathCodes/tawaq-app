import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/collapsible_horizontal_split_pane.dart';
import 'package:tawaq/core/layout/side_panel_ui_state.dart';
import 'package:tawaq/core/layout/split_pane_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/theme/theme.dart';

const _kResizableSpacer = 20.0;
const _kSidePanelMaxExtent = 480.0;

/// Both panes need useful height as well as readable width.
bool quranReaderUsesSplit(BoxConstraints constraints) =>
    constraints.maxHeight >= 480 &&
    canUseHorizontalSplit(
      containerWidth: constraints.maxWidth - 2 * AppSpacing.lg,
      sideMin: kStudyPanelMinExtent,
      mainMin: kMushafPaneMinExtent,
      spacer: _kResizableSpacer,
    );

/// The Mushaf with one panel beside it: the contents or the study panel.
class QuranReaderLayout extends HookConsumerWidget {
  /// Creates the layout.
  const new({
    required this.mushaf,
    required this.side,
    required this.onClose,
    this.closeButton = true,
    super.key,
  });

  /// The shared mushaf reading pane.
  final Widget mushaf;

  /// The open panel, or null for the Mushaf alone.
  final Widget? side;

  /// Closes the open panel.
  final VoidCallback onClose;

  /// Whether the panel gets a close button in its corner.
  final bool closeButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textDirection = Directionality.of(context);
    final isRtl = textDirection == TextDirection.rtl;
    // The panel keeps its content while it slides away.
    final latest = useRef(side);
    if (side != null) latest.value = side;
    final ratio = ref.watch(
      quranScreenSettingsProvider.select(
        (v) => v.value?.sidePanelRatio ?? SidePanelDefaults.quranRatio,
      ),
    );
    final l10n = context.l10n;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!quranReaderUsesSplit(constraints)) return mushaf;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: CollapsibleHorizontalSplitPane.feature(
            sidePanelRatio: ratio,
            collapsed: side == null,
            sideOnStart: !isRtl,
            mainMin: kMushafPaneMinExtent,
            sideMaxFraction: 0.45,
            sideMaxPixels: _kSidePanelMaxExtent,
            spacer: _kResizableSpacer,
            peekTab: false,
            collapsePlacement: closeButton
                ? CollapsePlacement.overlay
                : CollapsePlacement.none,
            expandSemanticLabel: l10n.expandPanel,
            collapseSemanticLabel: l10n.collapsePanel,
            onCollapsedChanged: (_) => onClose(),
            onSidePanelRatioChanged: (ratio) => ref
                .read(quranScreenSettingsProvider.notifier)
                .setSidePanelRatio(ratio),
            sidePane: Padding(
              padding: EdgeInsets.only(
                left: isRtl ? AppSpacing.sm : 0,
                right: isRtl ? 0 : AppSpacing.sm,
                bottom: AppSpacing.md,
              ),
              child: RepaintBoundary(
                child: Directionality(
                  textDirection: textDirection,
                  child: latest.value ?? const SizedBox.shrink(),
                ),
              ),
            ),
            mainPane: Directionality(
              textDirection: textDirection,
              child: mushaf,
            ),
          ),
        );
      },
    );
  }
}
