import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/centered_viewport_shell.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/shortcuts/app_shortcut_platform.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/merged_action_semantics.dart';
import 'package:tawaq/core/widgets/scroll_overflow_hint_viewport.dart';
import 'package:tawaq/feature/settings/presentation/models/settings_tabs.dart';
import 'package:tawaq/feature/settings/presentation/provider/settings_screen_settings_provider.dart';
import 'package:tawaq/theme/theme.dart';

/// Screen for application settings: the sections, and the open one beside them.
class SettingsScreen extends HookConsumerWidget {
  /// Creates a new [SettingsScreen] instance.
  const new({this.tabKey, this.onTabChanged, this.about, super.key});

  /// Optional tab to open; null restores the persisted tab.
  final String? tabKey;

  /// Publishes the canonical tab wire value to app-level routing.
  final ValueChanged<String>? onTabChanged;

  /// Body of the About section, which another feature owns.
  final Widget? about;

  static const _navWidth = 216.0;
  static const _contentWidth = 720.0;

  /// Below this the sections sit in a row above the open one.
  static const _splitWidth = 760.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final checkpoint = ref.watch(settingsScreenSettingsProvider);
    final tabs = visibleTabs();
    final activeKey = resolveSettingsRouteTab(
      routeKey: tabKey,
      persistedKey: checkpoint.value,
      showKeyboardShortcuts: supportsKeyboardShortcuts,
    );
    // Without a route the last tab decides, and it is still being read.
    final ready = tabKey != null || checkpoint.hasValue;

    void remember(String key) {
      ref.read(settingsScreenSettingsProvider.notifier).setActiveTabKey(key);
      if (tabKey != key) onTabChanged?.call(key);
    }

    useEffect(() {
      if (!ready) return null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) remember(activeKey);
      });
      return null;
    }, [tabKey, ready]);

    if (!ready) return const SizedBox.shrink();
    final active = tabForKey(activeKey);

    return LayoutBuilder(
      builder: (context, constraints) {
        final split = constraints.maxWidth >= _splitWidth;
        final items = [
          for (final tab in tabs)
            _SectionButton(
              key: ValueKey('settings-section-${tab.key}'),
              icon: tab.icon,
              label: tab.label(l10n),
              selected: tab.id == active.id,
              compact: !split,
              onPress: () => remember(tab.key),
            ),
        ];
        final body = _SectionBody(
          key: ValueKey('settings-tab-${active.key}'),
          child: switch (about) {
            final about? when active.id == SettingsTabId.about => about,
            _ => active.builder(l10n),
          },
        );

        if (!split) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(spacing: AppSpacing.xs, children: items),
              ),
              Expanded(child: body),
            ],
          );
        }
        return Center(
          child: SizedBox(
            width: math.min(
              constraints.maxWidth,
              _navWidth + _contentWidth + AppSpacing.xl * 3,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: _navWidth + AppSpacing.xl,
                  child: SingleChildScrollView(
                    padding: const EdgeInsetsDirectional.only(
                      start: AppSpacing.xl,
                      // Puts the title on one line with the first heading.
                      top: AppSpacing.lg,
                      bottom: AppSpacing.xl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.xs,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: AppSpacing.md,
                            bottom: AppSpacing.md,
                          ),
                          child: Semantics(
                            header: true,
                            child: Text(
                              l10n.settings,
                              style: context.theme.typography.body.xl2.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        ...items,
                      ],
                    ),
                  ),
                ),
                Expanded(child: body),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionButton extends HookWidget {
  const new({
    required this.icon,
    required this.label,
    required this.selected,
    required this.compact,
    required this.onPress,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool selected;

  /// Whether the buttons share a row that scrolls sideways.
  final bool compact;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    useEffect(() {
      if (selected && compact) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted)
            Scrollable.ensureVisible(context, alignment: 0.5);
        });
      }
      return null;
    }, [selected, compact]);

    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.typography.body.sm.copyWith(
        height: 1.3,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        color: colors.foreground,
      ),
    );
    return MergedActionSemantics(
      label: label,
      selected: selected,
      onTap: onPress,
      child: NonSelectable(
        child: FTappable(
          onPress: onPress,
          selected: selected,
          excludeSemantics: true,
          builder: (context, states, _) => FFocusedOutline(
            focused: states.contains(FTappableVariant.primaryFocused),
            child: AnimatedContainer(
              duration: reduceMotion(context)
                  ? Duration.zero
                  : theme.durations.fast,
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              decoration: BoxDecoration(
                borderRadius: theme.radii.md,
                color: selected
                    ? theme.surfaces.selected
                    : colors.foreground.withValues(
                        alpha: states.contains(FTappableVariant.hovered)
                            ? 0.06
                            : 0,
                      ),
              ),
              child: Row(
                mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
                spacing: AppSpacing.md,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: selected ? colors.primary : colors.mutedForeground,
                  ),
                  if (compact) text else Expanded(child: text),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The open section, which starts at its top each time.
class _SectionBody extends StatelessWidget {
  const new({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final body = ScrollOverflowHintViewport(
      builder: (controller) => CenteredViewportShell.scrollTab(
        maxContentWidth: SettingsScreen._contentWidth + AppSpacing.xl * 2,
        controller: controller,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: child,
        ),
      ),
    );
    if (reduceMotion(context)) return body;
    return body.animate().fadeIn(
      duration: context.theme.durations.fast,
      curve: Curves.easeOut,
    );
  }
}
