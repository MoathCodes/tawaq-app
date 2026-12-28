import 'dart:async';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/mouse_click.dart';
import 'package:tawaq/core/widgets/popover_focus.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/presentation/extensions/completion_status_ui.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completion_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_semantics.dart';
import 'package:tawaq/theme/theme.dart';

/// Logs how a prayer was performed, from its schedule row.
///
/// A prayer that has not begun shows nothing. One that has begun offers its
/// three choices side by side, one click each. A logged prayer shows only the
/// recorded choice, which opens a menu to change or clear it.
class ScheduleStatusChips extends HookConsumerWidget {
  const new({
    required this.prayer,
    required this.completionDay,
    required this.prayerTime,
    this.showLabels = false,
    this.menu = false,
    super.key,
  });

  /// Whether the choices show their names instead of icons with tooltips.
  final bool showLabels;

  /// Whether the choices fold into one menu button, for short windows.
  final bool menu;
  final Prayer prayer;
  final DateTime completionDay;
  final DateTime prayerTime;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Counts what was logged here, so only the person's own click lights up.
    final logs = useState(0);
    final now = ref.watch(prayerMinuteSnapshotProvider)?.now;
    if (now == null || prayerTime.isAfter(now)) return const SizedBox.shrink();
    final status = ref.watch(
      completionStatusProvider(prayer, calendarDayKeyFromDate(completionDay)),
    );
    // Still loading: an empty control would read as "not logged".
    if (status == null) return const SizedBox.shrink();

    void log(CompletionStatus next) {
      if (next != CompletionStatus.none) logs.value++;
      unawaited(
        ref
            .read(prayerCompletionActionsProvider.notifier)
            .setPrayerStatus(
              prayer: prayer,
              completionDay: completionDay,
              status: next,
            ),
      );
    }

    final collapsed = menu || status != CompletionStatus.none;
    final duration = reduceMotion(context)
        ? Duration.zero
        : context.theme.durations.normal;
    // The choices shrink into the one that was picked, so the eye stays on it.
    return AnimatedSize(
      duration: duration,
      curve: Curves.easeOutCubic,
      alignment: AlignmentDirectional.centerEnd,
      child: AnimatedSwitcher(
        duration: duration,
        layoutBuilder: (current, previous) => Stack(
          alignment: AlignmentDirectional.centerEnd,
          children: [
            for (final child in previous)
              PositionedDirectional(
                end: 0,
                child: ExcludeSemantics(child: IgnorePointer(child: child)),
              ),
            ?current,
          ],
        ),
        child: collapsed
            ? _LoggedStatus(
                key: const ValueKey('logged'),
                status: status,
                logs: logs.value,
                onChange: log,
              )
            : _StatusChoices(
                key: const ValueKey('choices'),
                showLabels: showLabels,
                onSelect: log,
              ),
      ),
    );
  }
}

class _StatusChoices extends StatelessWidget {
  const new({required this.showLabels, required this.onSelect, super.key});

  final bool showLabels;
  final ValueChanged<CompletionStatus> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: theme.radii.full,
        border: Border.all(color: theme.colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final status in kTrackerCycleStatuses)
              _StatusChoice(
                status: status,
                showLabel: showLabels,
                onPress: () => onSelect(status),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusChoice extends StatelessWidget {
  const new({
    required this.status,
    required this.showLabel,
    required this.onPress,
  });

  final CompletionStatus status;
  final bool showLabel;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final name = status.getLocaleName(context.l10n);

    final button = FTappable(
      onPress: onPress,
      semanticsLabel: PrayerSemantics.statusOption(
        l10n: context.l10n,
        status: status,
        enabled: true,
      ),
      excludeSemantics: true,
      builder: (context, states, _) {
        final hovered = states.contains(FTappableVariant.hovered);
        final color = hovered ? colors.primary : colors.mutedForeground;
        return FFocusedOutline(
          focused: states.contains(FTappableVariant.primaryFocused),
          child: AnimatedContainer(
            duration: reduceMotion(context)
                ? Duration.zero
                : theme.durations.instant,
            height: 28,
            constraints: const BoxConstraints(minWidth: 32),
            padding: EdgeInsets.symmetric(horizontal: showLabel ? 10 : 8),
            alignment: showLabel ? null : Alignment.center,
            decoration: BoxDecoration(
              borderRadius: theme.radii.full,
              color: hovered
                  ? colors.primary.withValues(alpha: 0.12)
                  : Colors.transparent,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Icon(status.getIcon(), size: 14, color: color),
                if (showLabel)
                  Text(
                    name,
                    style: theme.typography.body.xs.copyWith(
                      color: hovered ? colors.primary : colors.foreground,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (showLabel) return button;
    return AppTooltip(tipBuilder: (_, _) => Text(name), child: button);
  }
}

class _LoggedStatus extends StatelessWidget {
  const new({
    required this.status,
    required this.logs,
    required this.onChange,
    super.key,
  });

  final CompletionStatus status;

  /// How many times the person logged this prayer since it came on screen.
  final int logs;
  final ValueChanged<CompletionStatus> onChange;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final logged = status != CompletionStatus.none;

    return PopoverFocus(
      builder: (focus) => FPopoverMenu(
        focusNode: focus,
        menuBuilder: (_, popover, _) => [
          FItemGroup(
            children: [
              for (final option in kTrackerCycleStatuses)
                FItem(
                  prefix: Icon(option.getIcon()),
                  title: Text(option.getLocaleName(l10n)),
                  semanticsChecked: option == status,
                  semanticsInMutuallyExclusiveGroup: true,
                  suffix: option == status
                      ? const Icon(FLucideIcons.check)
                      : null,
                  onPress: () {
                    unawaited(popover.hide());
                    onChange(option);
                  },
                ),
              if (logged)
                FItem(
                  prefix: const Icon(FLucideIcons.eraser),
                  title: Text(l10n.clearPrayerStatus),
                  onPress: () {
                    unawaited(popover.hide());
                    onChange(CompletionStatus.none);
                  },
                ),
            ],
          ),
        ],
        builder: (context, controller, _) => MouseClick(
          semanticsLabel: PrayerSemantics.statusMenuTrigger(
            l10n: l10n,
            status: status,
          ),
          onClick: () => focus.toggle(controller),
          child: TweenAnimationBuilder(
            // A new log starts at full colour and settles.
            key: ValueKey(logs),
            tween: Tween<double>(begin: logs > 0 ? 1 : 0, end: 0),
            duration: reduceMotion(context)
                ? Duration.zero
                : theme.durations.slower,
            curve: const Interval(0.35, 1, curve: Curves.easeInOut),
            builder: (context, glow, _) {
              final ink = Color.lerp(
                logged ? colors.primary : colors.foreground,
                colors.primaryForeground,
                glow,
              );
              return Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                decoration: BoxDecoration(
                  borderRadius: theme.radii.full,
                  color: logged
                      ? colors.primary.withValues(alpha: 0.12 + 0.88 * glow)
                      : null,
                  border: logged ? null : Border.all(color: colors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Transform.scale(
                      scale: 1 + 0.25 * glow,
                      child: Icon(
                        logged ? status.getIcon() : FLucideIcons.circleDashed,
                        size: 14,
                        color: logged ? ink : colors.mutedForeground,
                      ),
                    ),
                    Text(
                      logged
                          ? status.getLocaleName(l10n)
                          : l10n.logPrayerStatus,
                      style: theme.typography.body.xs.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
