import 'dart:io';

import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/desktop/widgets/title_bar_drag_area.dart';
import 'package:tawaq/app/desktop/widgets/window_controls.dart';
import 'package:tawaq/app/shell/app_bar.dart';
import 'package:tawaq/app/shell/covered_page.dart';
import 'package:tawaq/app/shell/page_entrance.dart';
import 'package:tawaq/app/shell/shell_navigation_bar.dart';
import 'package:tawaq/app/shell/shell_shortcut_scope.dart';
import 'package:tawaq/app/shell/shell_sidebar.dart';
import 'package:tawaq/core/layout/responsive.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/page_shell/focus_mode_provider.dart';
import 'package:tawaq/feature/settings/presentation/provider/desktop_settings_provider.dart';
import 'package:tawaq/theme/theme.dart';

/// The main shell of the application.
///
/// Layout-only chrome: sidebar, title bar, bottom nav, and content area.
/// Feature-specific widgets (recitation transport, toasts, overlays) are injected
/// via [titleBarCenter], [contentWrapper], and [contentOverlay].
class PageShell extends ConsumerWidget {
  /// Creates a new instance of [PageShell].
  const new({
    required this.child,
    this.titleBarCenter = const SizedBox.shrink(),
    this.contentWrapper,
    this.contentOverlay = const SizedBox.shrink(),
    super.key,
  });

  /// The child to display in the shell.
  final Widget child;

  /// Optional widget centered in the title bar (e.g. recitation transport).
  final Widget titleBarCenter;

  /// Optional wrapper around route content (e.g. toast listeners).
  final Widget Function(Widget child)? contentWrapper;

  /// Optional overlay stacked above the content area (e.g. recitation drawer).
  final Widget contentOverlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = isLessThan(context, FBreakpoint.sm);
    final theme = context.theme;
    final colors = theme.colors;
    final surfaces = theme.surfaces;

    // Window controls sit on a fixed physical side, independent of locale
    // direction: macOS on the left, Windows/Linux on the right. The title bar
    // is forced LTR below, so changing language never mirrors their position
    // or button order.
    final forceMacStyle = ref.watch(
      desktopSettingsProvider.select(
        (s) => s.value?.forceMacStyleWindowControls ?? false,
      ),
    );
    final controlsOnLeft = Platform.isMacOS || forceMacStyle;
    const dragArea = TitleBarDragArea();
    final controls = WindowControls(forceMacStyle: forceMacStyle);
    // The shell actions (location, date, language, theme) live on the title
    // bar row with the window controls to reclaim vertical space.
    const actions = ShellAppBar(dragArea: dragArea);
    // Reserve space on each side so the centered transport never overlaps the
    // window controls or shell action clusters.
    const titleBarSideReserve = 200.0;

    final wrappedChild = contentWrapper?.call(child) ?? child;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        NonSelectable(
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            color: surfaces.chrome,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final gap = constraints.maxWidth - titleBarSideReserve * 2;
                final maxTransportWidth = gap > 0 ? gap : 0.0;
                return Directionality(
                  textDirection: TextDirection.ltr,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Row(
                        children: controlsOnLeft
                            ? [
                                controls,
                                const SizedBox(width: 8),
                                const Expanded(child: actions),
                              ]
                            : [
                                const Expanded(child: actions),
                                const SizedBox(width: 8),
                                controls,
                              ],
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: maxTransportWidth,
                        ),
                        child: titleBarCenter,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        Expanded(
          child: Stack(
            children: [
              CoveredPage(
                child: FScaffold(
                  scaffoldStyle: FScaffoldStyleDelta.delta(
                    backgroundColor: isMobile
                        ? colors.background
                        : surfaces.chrome,
                    sidebarBackgroundColor: surfaces.chrome,
                    childPadding: const .value(.zero),
                  ),
                  sidebar: isAtLeast(context, FBreakpoint.sm)
                      ? const NonSelectable(
                          child: _StepAside(child: ShellSidebar()),
                        )
                      : null,
                  footer: isMobile
                      ? const NonSelectable(child: ShellBottomNavigationBar())
                      : null,
                  child: _PageSurface(
                    framed: !isMobile,
                    child: RepaintBoundary(
                      child: ShellShortcutScope(
                        child: DesktopSelectionArea(
                          child: PageEntrance(child: wrappedChild),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(child: contentOverlay),
            ],
          ),
        ),
      ],
    );
  }
}

/// Slides the sidebar out of the window while a page is in focus mode.
class _StepAside extends ConsumerWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final away = ref.watch(focusModeProvider);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: away ? 0 : 1),
      duration: reduceMotion(context)
          ? Duration.zero
          : context.theme.durations.normal,
      curve: Curves.easeInOutCubic,
      builder: (context, shown, child) => ExcludeFocus(
        excluding: away,
        child: ExcludeSemantics(
          excluding: away,
          child: ClipRect(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              widthFactor: shown,
              child: child,
            ),
          ),
        ),
      ),
      child: child,
    );
  }
}

/// The page itself, laid on the window chrome like a sheet of paper.
class _PageSurface extends ConsumerWidget {
  const new({required this.framed, required this.child});

  /// Whether the sheet shows its rounded edge. Narrow windows go edge to edge.
  final bool framed;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!framed) return child;
    final theme = context.theme;
    return Padding(
      padding: EdgeInsetsDirectional.only(
        // The sidebar gives the page this margin while it is there.
        start: ref.watch(focusModeProvider) ? AppSpacing.sm : 0,
        end: AppSpacing.sm,
        bottom: AppSpacing.sm,
      ),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: theme.radii.lg,
          border: Border.all(color: theme.surfaces.hairline),
        ),
        child: ClipRect(
          child: CustomPaint(
            foregroundPainter: _SheetCorners(
              radius: theme.radii.lg.topLeft.x,
              color: theme.surfaces.chrome,
            ),
            child: ColoredBox(color: theme.colors.background, child: child),
          ),
        ),
      ),
    );
  }
}

/// Rounds the sheet by painting the chrome over its corners.
///
/// A rounded clip around the page would reach everything drawn on it: the
/// graphics driver builds a second program for each kind of shape that touches
/// a corner. That was memory, and a slow first frame for every page.
class _SheetCorners extends CustomPainter {
  const new({required this.radius, required this.color});

  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final corner = Path()
      ..lineTo(radius, 0)
      ..arcToPoint(
        Offset(0, radius),
        radius: Radius.circular(radius),
        clockwise: false,
      )
      ..close();
    final paint = Paint()..color = color;
    for (final (x, y) in const [
      (1.0, 1.0),
      (-1.0, 1.0),
      (1.0, -1.0),
      (-1.0, -1.0),
    ]) {
      canvas
        ..save()
        ..translate(x > 0 ? 0 : size.width, y > 0 ? 0 : size.height)
        ..scale(x, y)
        ..drawPath(corner, paint)
        ..restore();
    }
  }

  @override
  bool? hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_SheetCorners old) =>
      old.radius != radius || old.color != color;
}
