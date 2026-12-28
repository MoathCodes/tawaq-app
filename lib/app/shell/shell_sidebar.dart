import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/jump/jump_box.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/app/shell/shell_next_prayer.dart';
import 'package:tawaq/core/layout/responsive.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/shortcuts/shortcuts.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/merged_action_semantics.dart';
import 'package:tawaq/core/widgets/page_shell/sidebar_settings_provider.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/core/widgets/shell_a11y.dart';
import 'package:tawaq/core/widgets/shortcuts/shortcut_indicator.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_session_state.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/gen/assets.gen.dart';
import 'package:tawaq/theme/theme.dart';

/// Sidebar width when only icons show.
const kSidebarCollapsedWidth = 72.0;

/// Sidebar width when labels show.
const kSidebarExpandedWidth = 232.0;

/// Icons keep this column in both states, so only the labels move.
const _kGutter = 12.0;
const _kIconSlot = kSidebarCollapsedWidth - _kGutter * 2;

/// The sidebar for the main shell.
class ShellSidebar extends HookConsumerWidget {
  /// Creates a new instance of [ShellSidebar].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;
    final router = GoRouter.of(context);
    final duration = reduceMotion(context)
        ? Duration.zero
        : theme.durations.normal;
    final isTablet = isLessThan(context, FBreakpoint.lg);
    // A window that turns narrow folds the sidebar until it is wide again or the
    // user opens it. Only the user's own choice is saved.
    final wasTablet = usePrevious(isTablet);
    final autoFolded = useMemoized(
      () => ValueNotifier(wasTablet != null && isTablet),
      [isTablet],
    );
    useListenable(autoFolded);
    final isCollapsed =
        ref.watch(sidebarSettingsProvider.select((s) => s.value ?? isTablet)) ||
        autoFolded.value;

    useListenable(router.routeInformationProvider);
    final location = router.routeInformationProvider.value.uri.path;

    final controller = useAnimationController(
      duration: duration,
      initialValue: isCollapsed ? 0.0 : 1.0,
    );
    final animation = useMemoized(
      () => CurveTween(curve: Curves.easeInOutCubic).animate(controller),
      [controller],
    );

    useEffect(() {
      isCollapsed ? controller.reverse() : controller.forward();
      return null;
    }, [isCollapsed, duration]);

    void toggle() {
      autoFolded.value = false;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) async => ref
            .read(sidebarSettingsProvider.notifier)
            .setCollapsed(collapsed: !isCollapsed),
      );
    }

    Widget routeItem(AppNavigationRoute route) => _SidebarItem(
      key: ValueKey(route.path),
      icon: route.icon,
      label: route.localizedLabel(l10n),
      selected: route.containsLocation(location),
      hint: route.navigationEnabled ? null : ShellA11y.navDisabledHint(l10n),
      onPress: route.navigationEnabled ? () => route.activate(context) : null,
      expansion: animation,
    );

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => FSidebar.raw(
        style: FSidebarStyleDelta.delta(
          decoration: .value(BoxDecoration(color: theme.surfaces.chrome)),
          headerPadding: const .value(EdgeInsets.zero),
          contentPadding: const .value(EdgeInsets.zero),
          footerPadding: const .value(EdgeInsets.zero),
          constraints: BoxConstraints.tightFor(
            width:
                kSidebarCollapsedWidth +
                animation.value *
                    (kSidebarExpandedWidth - kSidebarCollapsedWidth),
          ),
        ),
        child: child!,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _kGutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.sm),
            _Brand(expansion: animation),
            const SizedBox(height: AppSpacing.md),
            _SearchEntry(expansion: animation),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: ScrollEdgeFade(
                color: theme.surfaces.chrome,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.xs,
                    children: [
                      for (final route in kMainRoutes)
                        if (route is HadithRoute)
                          _HadithItems(
                            active: route.containsLocation(location),
                            home: routeItem(route),
                            expansion: animation,
                          )
                        else if (route is PrayerRoute)
                          _PrayerItems(
                            location: location,
                            home: routeItem(route),
                            expansion: animation,
                          )
                        else
                          routeItem(route),
                    ],
                  ),
                ),
              ),
            ),
            if (location != const PrayerRoute().location)
              AnimatedBuilder(
                animation: animation,
                // The card's text needs the full width, so it waits for it.
                builder: (_, _) =>
                    ShellNextPrayer(expanded: animation.value == 1),
              ),
            const SizedBox(height: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs,
              children: [
                routeItem(const SettingsRoute()),
                _SidebarItem(
                  key: const ValueKey('sidebar-toggle'),
                  icon: isCollapsed
                      ? FLucideIcons.panelLeftOpen
                      : FLucideIcons.panelLeftClose,
                  label: isCollapsed
                      ? ShellA11y.expandSidebarLabel(l10n)
                      : l10n.collapse,
                  onPress: toggle,
                  expansion: animation,
                  mirrored: true,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const new({required this.expansion});

  final Animation<double> expansion;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          SizedBox(
            width: _kIconSlot,
            child: Center(
              child: ExcludeSemantics(
                child: Assets.images.appIcon.image(
                  width: 34,
                  height: 34,
                  cacheWidth: 102,
                ),
              ),
            ),
          ),
          Expanded(
            child: FadeTransition(
              opacity: expansion,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: AppSpacing.xs),
                child: Text(
                  'توّاق',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: theme.typography.body.xl.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens the jump box, and names its shortcut.
class _SearchEntry extends StatelessWidget {
  const new({required this.expansion});

  final Animation<double> expansion;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final label = context.l10n.jumpOpen;
    return _CollapsedTip(
      label: label,
      expansion: expansion,
      child: FTappable(
        key: const ValueKey('sidebar-search'),
        semanticsLabel: label,
        excludeSemantics: true,
        onPress: () => toggleJumpBox(context),
        builder: (context, states, _) => FFocusedOutline(
          focused: states.contains(FTappableVariant.primaryFocused),
          child: AnimatedContainer(
            duration: reduceMotion(context)
                ? Duration.zero
                : theme.durations.fast,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: theme.radii.md,
              border: Border.all(color: theme.surfaces.hairline),
              color: colors.foreground.withValues(
                alpha: states.contains(FTappableVariant.hovered) ? 0.09 : 0.04,
              ),
            ),
            child: Row(
              children: [
                SizedBox(
                  // One pixel each side belongs to the border.
                  width: _kIconSlot - 2,
                  child: Center(
                    child: Icon(
                      FLucideIcons.search,
                      size: 18,
                      color: colors.mutedForeground,
                    ),
                  ),
                ),
                Expanded(
                  child: FadeTransition(
                    opacity: expansion,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.fade,
                      style: theme.typography.body.sm.copyWith(
                        height: 1.3,
                        color: colors.mutedForeground,
                      ),
                    ),
                  ),
                ),
                if (supportsKeyboardShortcuts)
                  SizeTransition(
                    axis: Axis.horizontal,
                    sizeFactor: expansion,
                    fixedCrossAxisSizeFactor: 1,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: AppSpacing.sm,
                      ),
                      child: ShortcutIndicator(shortcut: AppShortcut.jump),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One row of the sidebar.
///
/// The same widget serves both widths: the icon stays put and the label fades
/// in the space beside it. Nothing swaps mid-animation, so nothing can
/// overflow while the sidebar moves.
class _SidebarItem extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.onPress,
    required this.expansion,
    this.selected = false,
    this.child = false,
    this.mirrored = false,
    this.hint,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPress;
  final Animation<double> expansion;
  final bool selected;

  /// Whether this row sits beneath a parent destination.
  final bool child;

  /// Whether the icon points along the reading direction.
  final bool mirrored;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final enabled = onPress != null;
    final color = !enabled
        ? colors.disable(colors.mutedForeground)
        : selected
        ? colors.primary
        : colors.mutedForeground;

    Widget glyph = Icon(icon, size: child ? 16 : 20, color: color);
    if (mirrored && Directionality.of(context) == TextDirection.rtl) {
      glyph = Transform.flip(flipX: true, child: glyph);
    }

    final row = FTappable(
      onPress: onPress,
      selected: selected,
      excludeSemantics: true,
      builder: (context, states, _) => FFocusedOutline(
        focused: states.contains(FTappableVariant.primaryFocused),
        child: AnimatedContainer(
          duration: reduceMotion(context)
              ? Duration.zero
              : theme.durations.instant,
          constraints: BoxConstraints(minHeight: child ? 34 : 38),
          decoration: BoxDecoration(
            borderRadius: theme.radii.md,
            color: selected
                ? theme.surfaces.selected
                : enabled && states.contains(FTappableVariant.hovered)
                ? colors.foreground.withValues(alpha: 0.06)
                : Colors.transparent,
          ),
          child: Row(
            children: [
              // A child row steps in once there is a label to line it up with.
              if (child)
                SizeTransition(
                  axis: Axis.horizontal,
                  sizeFactor: expansion,
                  child: const SizedBox(width: AppSpacing.lg),
                ),
              SizedBox(
                width: _kIconSlot,
                child: Center(child: glyph),
              ),
              Expanded(
                child: FadeTransition(
                  opacity: expansion,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: theme.typography.body.sm.copyWith(
                      height: 1.3,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: !enabled
                          ? colors.disable(colors.foreground)
                          : selected
                          ? colors.foreground
                          // The page leads; the way to the others steps back.
                          : Color.lerp(
                              colors.foreground,
                              colors.mutedForeground,
                              0.4,
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return MergedActionSemantics(
      label: label,
      hint: hint,
      selected: selected,
      enabled: enabled,
      onTap: onPress,
      child: _CollapsedTip(label: label, expansion: expansion, child: row),
    );
  }
}

/// Names a row while the sidebar shows only its icon.
class _CollapsedTip extends StatelessWidget {
  const new({
    required this.label,
    required this.expansion,
    required this.child,
  });

  final String label;
  final Animation<double> expansion;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: expansion,
    builder: (context, _) => expansion.value > 0
        ? child
        : AppTooltip(
            tipAnchor: AlignmentDirectional.centerStart.resolve(
              Directionality.of(context),
            ),
            childAnchor: AlignmentDirectional.centerEnd.resolve(
              Directionality.of(context),
            ),
            tipBuilder: (_, _) => Text(label),
            child: child,
          ),
  );
}

/// The calendar and the prayer log sit beneath Today while it is open.
class _PrayerItems extends StatelessWidget {
  const new({
    required this.location,
    required this.home,
    required this.expansion,
  });

  final String location;
  final Widget home;
  final Animation<double> expansion;

  @override
  Widget build(BuildContext context) {
    const route = PrayerRoute();
    if (!route.containsLocation(location)) return home;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        _SidebarItem(
          key: ValueKey(route.path),
          icon: route.icon,
          label: route.localizedLabel(l10n),
          selected: location == route.location,
          onPress: () => route.activate(context),
          expansion: expansion,
        ),
        _SidebarItem(
          key: const ValueKey('prayer-sidebar-calendar'),
          icon: FLucideIcons.calendarDays,
          label: l10n.prayerCalendarOpen,
          selected: location == const PrayerCalendarRoute().location,
          onPress: () => const PrayerCalendarRoute().go(context),
          expansion: expansion,
          child: true,
        ),
        _SidebarItem(
          key: const ValueKey('prayer-sidebar-log'),
          icon: FLucideIcons.listChecks,
          label: l10n.prayerLog,
          selected: location == const PrayerLogRoute().location,
          onPress: () => const PrayerLogRoute().go(context),
          expansion: expansion,
          child: true,
        ),
      ],
    );
  }
}

/// The study desk is the parent destination; its collections are available
/// beneath it whenever Hadith is open, including the collapsed sidebar.
class _HadithItems extends ConsumerWidget {
  const new({
    required this.active,
    required this.home,
    required this.expansion,
  });

  final bool active;
  final Widget home;
  final Animation<double> expansion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!active) return home;
    const route = HadithRoute();
    final l10n = context.l10n;
    final collection = ref.watch(
      hadithSessionControllerProvider.select((s) => s.context),
    );
    final controller = ref.read(hadithSessionControllerProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        _SidebarItem(
          key: ValueKey(route.path),
          icon: route.icon,
          label: route.localizedLabel(l10n),
          selected: collection is SearchCollection,
          onPress: () => route.activate(context),
          expansion: expansion,
        ),
        _SidebarItem(
          key: const ValueKey('hadith-sidebar-topics'),
          icon: FLucideIcons.library,
          label: l10n.hadithTopics,
          selected:
              collection is TopicsCollection ||
              collection is CategoryCollection,
          onPress: controller.openTopics,
          expansion: expansion,
          child: true,
        ),
        _SidebarItem(
          key: const ValueKey('hadith-sidebar-inauthentic'),
          icon: FLucideIcons.triangleAlert,
          label: l10n.hadithInauthentic,
          selected: collection is InauthenticCollection,
          onPress: () => controller.openInauthentic(),
          expansion: expansion,
          child: true,
        ),
        _SidebarItem(
          key: const ValueKey('hadith-sidebar-references'),
          icon: FLucideIcons.bookMarked,
          label: l10n.hadithReferences,
          selected: collection is ReferencesCollection,
          onPress: controller.openReferences,
          expansion: expansion,
          child: true,
        ),
        _SidebarItem(
          key: const ValueKey('hadith-sidebar-saved'),
          icon: FLucideIcons.bookmark,
          label: l10n.bookmarks,
          selected: collection is SavedCollection,
          onPress: () => controller.openBookmarks(),
          expansion: expansion,
          child: true,
        ),
      ],
    );
  }
}
