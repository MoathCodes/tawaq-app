import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/page_width.dart';
import 'package:tawaq/core/layout/responsive.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/animation_entry.dart';
import 'package:tawaq/core/widgets/page_arrival.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/core/widgets/sky/sky_scene.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/hero_header/prayer_sky_panel.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_link_button.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_setup_alert.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/today/today_prayers_card.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/today/week_glance_card.dart';
import 'package:tawaq/theme/sky_tone.dart';
import 'package:tawaq/theme/theme.dart';

/// Takes the place of the live times on the few polar days without them.
class _NoLiveTimes extends StatelessWidget {
  const new({required this.gap, required this.onOpenCalendar});
  final PrayerTimesGap gap;
  final VoidCallback? onOpenCalendar;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (title, body) = switch (gap) {
      .today => (l10n.prayerCalendarNoTimes, l10n.prayerCalendarNoTimesHint),
      .lastNight => (l10n.prayerNoLiveTimes, l10n.prayerNoLiveTimesHint),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        FAlert(
          icon: const Icon(FLucideIcons.sunDim),
          title: Text(title),
          subtitle: Text(body),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FButton(
            mainAxisSize: MainAxisSize.min,
            onPress: onOpenCalendar,
            prefix: const Icon(FLucideIcons.calendarDays),
            child: Text(l10n.prayerCalendarOpen),
          ),
        ),
      ],
    );
  }
}

/// Today: the sky and the prayers under it, then what to go on with.
class PrayerScreen extends ConsumerWidget {
  /// Creates a [PrayerScreen] instance.
  const new({
    this.onSetLocation,
    this.onSetMethod,
    this.onOpenCalendar,
    this.onOpenLog,
    this.companions = const [],
    super.key,
  });

  /// Focused location recovery, supplied by the app router.
  final VoidCallback? onSetLocation;

  /// Opens the calculation method, supplied by the app router.
  final VoidCallback? onSetMethod;

  /// Opens the prayer times calendar, supplied by the app router.
  final VoidCallback? onOpenCalendar;

  /// Opens the prayer log on a day, or on today when null.
  final ValueChanged<DateTime?>? onOpenLog;

  /// Cards of other features, placed before the week's prayers.
  final List<Widget> companions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final setup = ref.watch(prayerSetupNeededProvider);
    final gap = ref.watch(prayerTimesGapProvider);
    final cards = [
      ...companions,
      // The log lists prayer times, so it waits for the same settings.
      if (setup == null)
        WeekGlanceCard(onOpenDay: (day) => onOpenLog?.call(day)),
    ];

    return ScrollEdgeFade(
      child: ArrivingList(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: kWidePageWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.lg,
                children: [
                  if (setup != null)
                    ClipRRect(
                      borderRadius: context.theme.radii.lg,
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child: SkyScene(tone: SkyTone.dawn),
                          ),
                          Container(
                            constraints: const BoxConstraints(minHeight: 340),
                            // Clear of the ground at the foot of the scene.
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              AppSpacing.xxl,
                              AppSpacing.lg,
                              AppSpacing.xxl + kPrayerSkyGroundHeight,
                            ),
                            alignment: Alignment.center,
                            child: PrayerSetupAlert(
                              step: setup,
                              onOpenSettings: switch (setup) {
                                PrayerSetupStep.location => onSetLocation,
                                PrayerSetupStep.method => onSetMethod,
                              },
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (gap == null)
                    const AnimationEntry(
                      child: TodayPrayersCard(
                        key: ValueKey('today_prayers_card'),
                      ),
                    )
                  else
                    _NoLiveTimes(gap: gap, onOpenCalendar: onOpenCalendar),
                  // Wider windows list these pages in the sidebar.
                  if (setup == null && isLessThan(context, FBreakpoint.sm))
                    Row(
                      spacing: AppSpacing.sm,
                      children: [
                        Expanded(
                          child: PrayerLinkButton(
                            key: const ValueKey('prayer-open-calendar'),
                            icon: FLucideIcons.calendarDays,
                            label: l10n.prayerCalendarOpen,
                            onPress: onOpenCalendar,
                          ),
                        ),
                        Expanded(
                          child: PrayerLinkButton(
                            key: const ValueKey('prayer-open-log'),
                            icon: FLucideIcons.listChecks,
                            label: l10n.prayerLog,
                            onPress: () => onOpenLog?.call(null),
                          ),
                        ),
                      ],
                    ),
                  if (cards.isNotEmpty)
                    AnimationEntry(
                      delay: const Duration(milliseconds: 140),
                      child: _Cards(children: cards),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cards side by side while each has room, else one under another.
class _Cards extends StatelessWidget {
  const new({required this.children});

  final List<Widget> children;

  static const _minWidth = 280.0;
  static const _height = 216.0;

  @override
  Widget build(BuildContext context) {
    final scale = (context.theme.typography.body.sm.fontSize ?? 14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final perRow =
            ((constraints.maxWidth + AppSpacing.lg) /
                    (_minWidth * scale + AppSpacing.lg))
                .floor()
                .clamp(1, children.length);
        final rows = [
          for (var i = 0; i < children.length; i += perRow)
            children.sublist(i, math.min(i + perRow, children.length)),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            for (final row in rows)
              SizedBox(
                height: _height * scale,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.lg,
                  children: [
                    for (final card in row)
                      Expanded(
                        // The row has its height already, and it fades in
                        // later than the rest of the page.
                        child: ArrivesLater(
                          frame: math.min(
                            children.indexOf(card) + 2,
                            PageArrival.complete,
                          ),
                          child: card,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
