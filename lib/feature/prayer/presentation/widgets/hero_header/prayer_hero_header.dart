import 'dart:async';
import 'dart:math' as math;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/animated_box.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/core/widgets/f_skeletonizer.dart';
import 'package:tawaq/core/widgets/mouse_click.dart';
import 'package:tawaq/core/widgets/popover_focus.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/prayer/domain/prayer_calendar.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/presentation/extensions/completion_status_ui.dart';
import 'package:tawaq/feature/prayer/presentation/next_prayer_copy.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_card/prayer_card_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completion_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_completions_for_date_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/hero_header/prayer_hero_labels.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/hero_header/prayer_sky_panel.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_semantics.dart';
import 'package:tawaq/theme/theme.dart';

/// Hero header showing the current or next prayer with a time-aware surface.
class PrayerHeroHeader extends ConsumerWidget {
  /// Creates a [PrayerHeroHeader] instance.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(prayerDayIsLoadingProvider)) {
      return Semantics(
        label: context.l10n.loadingSchedule,
        child: const FSkeletonizer(child: _HeroBody()),
      );
    }

    return const _HeroBody();
  }
}

class _HeroBody extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final surfaces = theme.surfaces;
    final l10n = context.l10n;
    final card = ref.watch(prayerCardStaticProvider);
    // The row under the sky logs today's prayers. Only last night's isha,
    // still current before fajr, has no place there.
    final canLog =
        card.canSetStatus &&
        ref.watch(
          prayerDayProvider.select(
            (day) => switch (day.value) {
              final day? => day.now.isBefore(day.timeline.fajrToday),
              null => false,
            },
          ),
        );
    final windowHeight = MediaQuery.sizeOf(context).height;
    final shortWindow = windowHeight <= 700;
    // From fajr on, the prayers under the sky have a row to log them in.
    final logging = ref.watch(
      prayerMinuteSnapshotProvider.select(
        (day) => day != null && !day.now.isBefore(day.timeline.fajrToday),
      ),
    );
    // The sky takes the height the rest of the page leaves free.
    final freeHeight = (windowHeight - (logging ? 492 : 450)).clamp(
      120.0,
      520.0,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            constraints.maxWidth < 520 ||
            MediaQuery.textScalerOf(context).scale(16) > 22;
        final beside = constraints.maxWidth >= kPrayerSkyRoomBesidePath;
        // Beside the text the path needs little height. Under it, much more.
        final showPath =
            !stacked && (beside ? freeHeight >= 200 : !shortWindow);
        final skyHeight = showPath && !beside
            ? math.max<double>(freeHeight, 324)
            : freeHeight;

        // In a low sky the large words would reach the names on the path.
        final low = skyHeight < 280;

        final identity = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _HeroStateLabel(prayer: card.prayer),
            const SizedBox(height: AppSpacing.xs),
            ConstrainedBox(
              // A long name shrinks before it reaches the path beside it.
              constraints: BoxConstraints(
                maxWidth: showPath && beside
                    ? constraints.maxWidth * 0.3
                    : double.infinity,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  card.prayer.getLocaleName(l10n),
                  style:
                      (!showPath
                              ? theme.typography.body.xl2
                              : low
                              ? theme.typography.body.xl4
                              : theme.typography.body.xl5)
                          .copyWith(
                            color: surfaces.skyInk,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                          ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.xs,
              children: [
                _HeroScheduledTime(
                  time: card.adhanTime,
                  label: card.prayer.isObligatory ? l10n.adhan : null,
                ),
                if (card.showIqamah)
                  _HeroScheduledTime(time: card.iqamahTime, label: l10n.iqamah),
              ],
            ),
            if (canLog) ...[
              const SizedBox(height: AppSpacing.md),
              const _HeroStatusPopover(),
            ],
          ],
        );
        final countdown = _HeroCountdownLabel(
          prayer: card.prayer,
          style: showPath && low
              ? theme.typography.body.xl4
              : theme.typography.body.xl5,
          alignment: stacked
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.end,
        );

        return PrayerSkyPanel(
          key: const ValueKey('prayer-hero-surface'),
          ground: theme.colors.card,
          showPath: showPath,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: stacked ? 0 : skyHeight),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.xl,
                shortWindow ? AppSpacing.md : AppSpacing.xl,
                AppSpacing.xl,
                showPath
                    ? kPrayerSkyGroundHeight + AppSpacing.lg
                    : shortWindow
                    ? AppSpacing.xl
                    : AppSpacing.xxl,
              ),
              child: stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        identity,
                        const SizedBox(height: AppSpacing.lg),
                        countdown,
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: identity),
                        const SizedBox(width: AppSpacing.xl),
                        countdown,
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _HeroScheduledTime extends StatelessWidget {
  const new({required this.time, this.label});

  final String time;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Semantics(
      label: PrayerSemantics.heroTimeSquare(time: time, caption: label),
      readOnly: true,
      excludeSemantics: true,
      child: Wrap(
        spacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (label != null)
            Text(
              label!,
              style: theme.typography.body.sm.copyWith(
                color: theme.surfaces.skyInkMuted,
              ),
            ),
          Text(
            time,
            textDirection: TextDirection.ltr,
            style: theme.typography.body.lg.copyWith(
              color: theme.surfaces.skyInk,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Isolates the 1 Hz countdown so the hero chrome does not rebuild each tick.
class _HeroCountdownLabel extends ConsumerWidget {
  const new({
    required this.prayer,
    required this.style,
    required this.alignment,
  });

  final Prayer prayer;

  /// Size of the running time.
  final TextStyle style;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final surfaces = theme.surfaces;
    final l10n = context.l10n;
    final isCountdown = ref.watch(
      prayerCardStaticProvider.select((card) => card.isCountdown),
    );
    final countdown = ref.watch(prayerCardCountdownProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        Text(
          prayerCardDurationLabel(
            l10n: l10n,
            prayer: prayer,
            isCountdown: isCountdown,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.body.sm.copyWith(color: surfaces.skyInkMuted),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            countdown,
            maxLines: 1,
            textDirection: TextDirection.ltr,
            key: const ValueKey('prayer-hero-countdown'),
            style: style.copyWith(
              height: 1.2,
              color: surfaces.skyAccent,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        if (!isCountdown || !prayer.isObligatory) const _HeroNextPrayer(),
      ],
    );
  }
}

/// Names the next prayer while the panel is showing something else.
class _HeroNextPrayer extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(prayerMinuteSnapshotProvider);
    final next = day == null ? null : resolveNextAdhanGlance(day);
    if (day == null || next == null) return const SizedBox.shrink();
    final theme = context.theme;
    final l10n = context.l10n;
    final name = next.prayer.getLocaleName(l10n, date: next.adhanTime);
    final remaining = l10n.durationIn(
      compactDuration(l10n, next.adhanTime.difference(day.now)),
    );
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Text(
        '${l10n.nextPrayerInline(name)} $remaining',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.typography.body.sm.copyWith(
          color: theme.surfaces.skyInk,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _HeroStateLabel extends ConsumerWidget {
  const new({required this.prayer});

  final Prayer prayer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final isCountdown = ref.watch(
      prayerCardStaticProvider.select((card) => card.isCountdown),
    );
    return Text(
      prayerCardStateLabel(
        l10n: context.l10n,
        prayer: prayer,
        isCountdown: isCountdown,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.typography.body.sm.copyWith(
        color: theme.surfaces.skyInkMuted,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _HeroStatusPopover extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final surfaces = theme.surfaces;
    final l10n = context.l10n;
    final (prayer, canSetStatus) = ref.watch(
      prayerCardStaticProvider.select((c) => (c.prayer, c.canSetStatus)),
    );
    final dayKey = ref.watch(prayerCalendarDayKeyProvider);
    if (!canSetStatus || dayKey == 0) {
      return const SizedBox.shrink();
    }
    // A prayer that began before fajr is yesterday's, so it is logged there.
    // Select so 1 Hz ticks do not rebuild until fajr/day boundary.
    final dayBefore = ref.watch(
      prayerDayProvider.select((asyncDay) {
        final day = asyncDay.value;
        if (day == null || !day.now.isBefore(day.timeline.fajrToday)) {
          return null;
        }
        // The schedule's own date: these can start after midnight.
        final y = completionCalendarDay(day.yesterday.date, day.location);
        return DateTime(y.year, y.month, y.day);
      }),
    );
    final completionDay = dayBefore ?? dateFromCalendarDayKey(dayKey);
    final status = ref.watch(
      completionStatusProvider(prayer, calendarDayKeyFromDate(completionDay)),
    );

    final menuTriggerLabel = PrayerSemantics.statusMenuTrigger(
      l10n: l10n,
      status: status,
    );

    return PopoverFocus(
      builder: (focus) => FPopoverMenu(
        focusNode: focus,
        groupId: focus,
        menuBuilder: (_, popover, _) => [
          FItemGroup(
            children: selectableCompletionStatuses
                .where((v) => v != CompletionStatus.none)
                .map(
                  (e) => FItem(
                    title: Text(e.getLocaleName(l10n)),
                    prefix: Icon(e.getIcon(), color: theme.colors.primary),
                    onPress: () async {
                      unawaited(popover.hide());
                      await ref
                          .read(prayerCompletionActionsProvider.notifier)
                          .setPrayerStatus(
                            prayer: prayer,
                            completionDay: completionDay,
                            status: e,
                          );
                    },
                  ),
                )
                .toList(),
          ),
        ],
        builder: (context, controller, _) {
          final logged = status;
          final isSet = logged != null && logged != CompletionStatus.none;
          return MouseClick(
            semanticsLabel: menuTriggerLabel,
            onClick: () => focus.toggle(controller),
            child: AnimatedBox(
              duration: context.theme.durations.normal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: isSet
                    ? surfaces.skyAccent
                    : surfaces.skyInk.withValues(alpha: 0.14),
                borderRadius: theme.radii.full,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isSet) ...[
                    Icon(
                      logged.getIcon(),
                      color: surfaces.skyTop,
                      size: theme.typography.body.md.fontSize,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        logged.getLocaleName(l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.body.sm.copyWith(
                          color: surfaces.skyTop,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      FLucideIcons.chevronDown,
                      color: surfaces.skyTop,
                      size: theme.typography.body.sm.fontSize,
                    ),
                  ] else ...[
                    Text(
                      l10n.logPrayerStatus,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.sm.copyWith(
                        color: surfaces.skyInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
