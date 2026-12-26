import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/shortcuts/shortcuts.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/merged_action_semantics.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_setup_alert.dart';
import 'package:tawaq/theme/theme.dart';

/// Frame of a page opened from the Prayer screen: a way back, a title, the
/// keyboard shortcuts, and the location prompt when no place is set.
class PrayerSubpage extends ConsumerWidget {
  /// Creates a [PrayerSubpage].
  const new({
    required this.title,
    required this.onBack,
    required this.onSetLocation,
    required this.onSetMethod,
    required this.child,
    this.subtitle,
    this.trailing,
    this.shortcuts = const {},
    super.key,
  });

  /// Page title.
  final String title;

  /// Optional line under the title.
  final String? subtitle;

  /// Returns to the Prayer screen. Also runs on Escape.
  final VoidCallback onBack;

  /// Opens the location settings.
  final VoidCallback onSetLocation;

  /// Opens the calculation method.
  final VoidCallback onSetMethod;

  /// Actions at the end of the title row.
  final Widget? trailing;

  /// Extra page-level keys.
  final Map<SingleActivator, VoidCallback> shortcuts;

  /// Page content, shown once the settings it needs are chosen.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;
    final setup = ref.watch(prayerSetupNeededProvider);

    return _PageKeys(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): onBack,
        if (setup == null) ...shortcuts,
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                Row(
                  spacing: AppSpacing.sm,
                  children: [
                    MergedActionSemantics(
                      label: l10n.back,
                      child: FTooltip(
                        tipBuilder: (_, _) => Text('${l10n.back} (Esc)'),
                        child: FButton.icon(
                          variant: .ghost,
                          onPress: onBack,
                          // The icon mirrors itself in right-to-left layouts.
                          child: const Icon(FLucideIcons.arrowLeft),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: theme.typography.body.xl.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (subtitle case final subtitle?)
                            Text(
                              subtitle,
                              style: theme.typography.body.sm.copyWith(
                                color: theme.colors.mutedForeground,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (setup == null) ?trailing,
                  ],
                ),
                Expanded(
                  child: setup == null
                      ? child
                      : Center(
                          child: SingleChildScrollView(
                            child: PrayerSetupAlert(
                              step: setup,
                              onOpenSettings: switch (setup) {
                                PrayerSetupStep.location => onSetLocation,
                                PrayerSetupStep.method => onSetMethod,
                              },
                            ),
                          ),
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

/// Runs [bindings] while this route is on top.
///
/// Focused buttons and scroll views use some of the same keys, so they are read
/// before the focused control, as the Quran reader does. Text fields, menus and
/// popovers keep their own keys.
class _PageKeys extends HookWidget {
  const new({required this.bindings, required this.child});

  final Map<SingleActivator, VoidCallback> bindings;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final focus = useFocusNode(debugLabel: 'Prayer page');
    final latest = useRef(bindings)..value = bindings;

    useEffect(() {
      KeyEventResult handle(KeyEvent event) {
        if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
          return KeyEventResult.ignored;
        }
        if (ModalRoute.of(context)?.isCurrent == false) {
          return KeyEventResult.ignored;
        }
        final primary = FocusManager.instance.primaryFocus;
        // Focus falls back to the root after an overlay closes. The open page
        // still owns its keys then.
        final atRoot =
            primary == null || primary == FocusManager.instance.rootScope;
        // The sidebar and title bar sit outside, and a popover has its own
        // focus scope.
        if (!atRoot &&
            (!focus.hasFocus || primary.nearestScope != focus.nearestScope)) {
          return KeyEventResult.ignored;
        }
        if (isTextInputFocused()) return KeyEventResult.ignored;
        for (final MapEntry(:key, :value) in latest.value.entries) {
          if (key.accepts(event, HardwareKeyboard.instance)) {
            value();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      }

      FocusManager.instance.addEarlyKeyEventHandler(handle);
      return () => FocusManager.instance.removeEarlyKeyEventHandler(handle);
    }, [focus]);

    return DesktopSelectionFocusAnchor(
      focusNode: focus,
      autofocus: true,
      child: child,
    );
  }
}
