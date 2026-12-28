import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/f_skeletonizer.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_day.dart';
import 'package:tawaq/feature/prayer/presentation/location_display_name.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_calendar_labels.dart';
import 'package:tawaq/feature/prayer/presentation/provider/date_formatter.dart';
import 'package:tawaq/feature/prayer/presentation/provider/hijri_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_calendar_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/calendar/prayer_calendar_day_detail.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/calendar/prayer_calendar_export_menu.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/calendar/prayer_calendar_table.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/calendar/prayer_calendar_toolbar.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/calendar/prayer_year_sky.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_subpage.dart';
import 'package:tawaq/theme/theme.dart';

/// Prayer times of a whole month, with the details of any day on it.
class PrayerCalendarScreen extends ConsumerWidget {
  /// Creates a [PrayerCalendarScreen].
  const new({
    required this.onBack,
    required this.onSetLocation,
    required this.onSetMethod,
    super.key,
  });

  /// Returns to the Prayer screen.
  final VoidCallback onBack;

  /// Opens the location settings.
  final VoidCallback onSetLocation;

  /// Opens the calculation method.
  final VoidCallback onSetMethod;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final place = ref.watch(
      effectivePrayerSettingsProvider.select(
        (settings) => settings == null
            ? null
            : (name: settings.locationName, method: settings.method),
      ),
    );
    final view = ref.watch(prayerCalendarControllerProvider);
    final days = ref.watch(prayerCalendarDaysProvider);
    PrayerCalendarController controller() =>
        ref.read(prayerCalendarControllerProvider.notifier);

    final subtitle = place == null
        ? null
        : '${resolveLocationDisplayName(l10n, place.name)} · '
              '${place.method.getLocaleName(l10n)}';

    return PrayerSubpage(
      title: l10n.prayerCalendarOpen,
      subtitle: subtitle,
      onBack: onBack,
      onSetLocation: onSetLocation,
      onSetMethod: onSetMethod,
      shortcuts: {
        const SingleActivator(LogicalKeyboardKey.pageUp): () =>
            controller().shift(-1),
        const SingleActivator(LogicalKeyboardKey.pageDown): () =>
            controller().shift(1),
        const SingleActivator(LogicalKeyboardKey.home): () =>
            controller().openToday(),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
            controller().moveSelection(-1),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
            controller().moveSelection(1),
      },
      trailing: view == null
          ? null
          : PrayerCalendarExportMenu(
              month: view.month,
              days: days.value ?? const [],
              subtitle: subtitle ?? '',
            ),
      child: view == null
          ? const _LoadingTable()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                PrayerCalendarToolbar(
                  month: view.month,
                  days: days.value ?? const [],
                ),
                // A low window keeps its room for the table.
                if (MediaQuery.sizeOf(context).height >= 720)
                  PrayerYearSky(
                    month: view.month,
                    labels: PrayerCalendarLabels(l10n),
                    selectedKey: view.selectedKey,
                  ),
                Expanded(
                  child: switch (days) {
                    // The previous page stays up for the frame it takes to
                    // work out the next one, so turning pages does not flash.
                    AsyncValue(hasError: true, isLoading: false) =>
                      ErrorStatePanel(
                        message: l10n.prayerCalendarLoadFailed,
                        retryLabel: l10n.retryAction,
                        onRetry: () =>
                            ref.invalidate(prayerCalendarDaysProvider),
                      ),
                    AsyncValue(:final value?) when value.isNotEmpty =>
                      _Calendar(days: value, view: view),
                    _ => const _LoadingTable(),
                  },
                ),
              ],
            ),
    );
  }
}

class _Calendar extends ConsumerWidget {
  const new({required this.days, required this.view});

  final List<PrayerCalendarDay> days;
  final PrayerCalendarView view;

  static const _detailWidth = 340.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;
    final labels = PrayerCalendarLabels(l10n);
    final timeFormat = ref.watch(timeFormatterProvider);
    final todayKey = ref.watch(prayerCalendarTodayKeyProvider);
    final iqamah = ref.watch(
      effectivePrayerSettingsProvider.select(
        (settings) => settings?.iqamahSettings ?? const <Prayer, int>{},
      ),
    );
    final adjustment = ref.watch(hijriAdjustmentDaysProvider);

    PrayerCalendarDay? find(int? key) =>
        days.where((day) => day.key == key).firstOrNull;
    final chosen = find(view.selectedKey);

    final notes = [
      ?labels.hijriAdjustment(adjustment),
      if (days.any((day) => day.estimated.isNotEmpty))
        l10n.prayerCalendarEstimatedHint,
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        PrayerCalendarTableLayout measure({required bool compact}) =>
            PrayerCalendarTableLayout.measure(
              context,
              days: days,
              labels: labels,
              timeFormat: timeFormat,
              compact: compact,
            );
        final full = measure(compact: false);
        final layout = constraints.maxWidth >= full.minWidth
            ? full
            : measure(compact: true);
        final detailWidth =
            _detailWidth * (theme.typography.body.sm.fontSize! / 14);
        final sideBySide =
            constraints.maxWidth >=
            layout.minWidth + AppSpacing.lg + detailWidth;

        final table = PrayerCalendarTable(
          days: days,
          layout: layout,
          labels: labels,
          timeFormat: timeFormat,
          todayKey: todayKey,
          // Beside the table there is always a day on show. Without the room,
          // a day opens under its row only when it is chosen.
          selectedKey: sideBySide
              ? (chosen ?? find(todayKey) ?? days.first).key
              : chosen?.key,
          chosenKey: chosen?.key,
          onSelect: (key) => ref
              .read(prayerCalendarControllerProvider.notifier)
              .select(!sideBySide && key == chosen?.key ? null : key),
          expandedBuilder: sideBySide
              ? null
              : (day) => PrayerCalendarDayDetail(
                  day: day,
                  labels: labels,
                  timeFormat: timeFormat,
                  iqamahMinutes: iqamah,
                  inline: true,
                ),
        );

        final content = sideBySide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.lg,
                children: [
                  Expanded(child: table),
                  SizedBox(
                    width: detailWidth,
                    child: ScrollEdgeFade(
                      child: SingleChildScrollView(
                        child: PrayerCalendarDayDetail(
                          day: chosen ?? find(todayKey) ?? days.first,
                          labels: labels,
                          timeFormat: timeFormat,
                          iqamahMinutes: iqamah,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : table;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Expanded(child: content),
            if (notes.isNotEmpty)
              Text(
                notes.join('\n'),
                style: theme.typography.body.xs.copyWith(
                  color: theme.colors.mutedForeground,
                  height: 1.4,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _LoadingTable extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.prayerCalendarLoading,
    child: FSkeletonizer(
      child: ClipRect(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            spacing: AppSpacing.sm,
            children: [
              for (var i = 0; i < 12; i++)
                Container(
                  height: 36,
                  decoration: BoxDecoration(
                    color: context.theme.colors.muted,
                    borderRadius: context.theme.radii.md,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
