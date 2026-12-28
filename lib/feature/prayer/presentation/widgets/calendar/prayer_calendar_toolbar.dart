import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/merged_action_semantics.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_day.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_month.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_calendar_labels.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_calendar_provider.dart';
import 'package:tawaq/core/widgets/numeric_step_button.dart';
import 'package:tawaq/core/widgets/popover_focus.dart';
import 'package:tawaq/core/widgets/text_menu.dart';
import 'package:tawaq/theme/theme.dart';

/// Page turning, the month picker and the choice of calendar.
class PrayerCalendarToolbar extends ConsumerWidget {
  /// Creates a [PrayerCalendarToolbar].
  const new({required this.month, required this.days, super.key});

  /// The open page.
  final PrayerCalendarMonth month;

  /// Days on it, for the months of the other calendar they cover.
  final List<PrayerCalendarDay> days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;
    final labels = PrayerCalendarLabels(l10n);
    final controller = ref.read(prayerCalendarControllerProvider.notifier);

    // The chevrons mirror themselves in right-to-left layouts.
    Widget turn(String label, IconData icon, String key, VoidCallback? press) =>
        MergedActionSemantics(
          label: label,
          enabled: press != null,
          child: AppTooltip(
            tipBuilder: (_, _) => Text('$label ($key)'),
            child: FButton.icon(
              variant: .outline,
              onPress: press,
              child: Icon(icon),
            ),
          ),
        );

    final pages = Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        turn(
          l10n.prayerCalendarPreviousMonth,
          FLucideIcons.chevronLeft,
          'Page Up',
          month.hasPrevious ? () => controller.shift(-1) : null,
        ),
        _MonthPicker(month: month, labels: labels),
        turn(
          l10n.prayerCalendarNextMonth,
          FLucideIcons.chevronRight,
          'Page Down',
          month.hasNext ? () => controller.shift(1) : null,
        ),
        FButton(
          variant: .outline,
          mainAxisSize: MainAxisSize.min,
          onPress: controller.openToday,
          child: Text(l10n.prayerCalendarToday),
        ),
        Text(
          labels.otherCalendarSpan(month.paging, days),
          style: theme.typography.body.sm.copyWith(
            color: theme.colors.mutedForeground,
          ),
        ),
      ],
    );

    final pagingLabels = {
      PrayerCalendarPaging.gregorian: l10n.prayerCalendarByGregorian,
      PrayerCalendarPaging.hijri: l10n.prayerCalendarByHijri,
    };
    final paging = Semantics(
      container: true,
      label: l10n.prayerCalendarPagingLabel,
      child: SizedBox(
        width: _tabsWidth(context, pagingLabels.values),
        child: FTabs(
          style: theme.tabs.compact,
          control: .lifted(
            index: month.paging.index,
            onChange: (index) =>
                controller.setPaging(PrayerCalendarPaging.values[index]),
          ),
          children: [
            for (final paging in PrayerCalendarPaging.values)
              .entry(
                label: Text(pagingLabels[paging]!),
                child: const SizedBox.shrink(),
              ),
          ],
        ),
      ),
    );

    return NonSelectable(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.sm,
        children: [pages, paging],
      ),
    );
  }

  /// Equal tabs wide enough for the longer label. FTabs itself always fills
  /// the space it gets.
  static double _tabsWidth(BuildContext context, Iterable<String> labels) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    var widest = 0.0;
    for (final label in labels) {
      painter
        ..text = TextSpan(
          text: label,
          style: context.theme.typography.body.xs.copyWith(
            fontWeight: FontWeight.w600,
          ),
        )
        ..layout();
      if (painter.width > widest) widest = painter.width;
    }
    painter.dispose();
    return (widest.ceilToDouble() + AppSpacing.xxl + AppSpacing.md) *
        labels.length;
  }
}

/// The month title. Opens a picker for any month of any supported year.
class _MonthPicker extends HookConsumerWidget {
  const new({required this.month, required this.labels});

  final PrayerCalendarMonth month;
  final PrayerCalendarLabels labels;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final focus = useMemoized(PopoverFocusScope.new);
    useEffect(() => focus.dispose, [focus]);
    return FPopover(
      focusNode: focus,
      // Grows away from the sidebar, which would cover a centred picker.
      popoverAnchor: AlignmentDirectional.topStart,
      childAnchor: AlignmentDirectional.bottomStart,
      semanticsLabel: labels.l10n.prayerCalendarChooseMonth,
      popoverBuilder: (context, popover) => _MonthGrid(
        month: month,
        labels: labels,
        onChoose: (month) {
          unawaited(popover.hide());
          ref.read(prayerCalendarControllerProvider.notifier).open(month);
        },
      ),
      builder: (context, popover, _) => AppTooltip(
        tipBuilder: (_, _) => Text(labels.l10n.prayerCalendarChooseMonth),
        child: FButton(
          key: const ValueKey('prayer-calendar-month'),
          variant: .outline,
          mainAxisSize: MainAxisSize.min,
          onPress: () => focus.toggle(popover),
          suffix: const Icon(FLucideIcons.chevronDown),
          child: Semantics(
            liveRegion: true,
            child: Text(labels.monthTitle(month)),
          ),
        ),
      ),
    );
  }
}

class _MonthGrid extends HookWidget {
  const new({
    required this.month,
    required this.labels,
    required this.onChoose,
  });

  final PrayerCalendarMonth month;
  final PrayerCalendarLabels labels;
  final ValueChanged<PrayerCalendarMonth> onChoose;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final l10n = labels.l10n;
    final years = month.paging.years;
    final controller = useTextEditingController(
      text: labels.number(month.year),
    );
    final text = useValueListenable(controller).text;
    final typed = _parse(text);
    final valid = typed != null && typed >= years.first && typed <= years.last;

    void step(int by) {
      final next = ((typed ?? month.year) + by).clamp(years.first, years.last);
      controller.text = labels.number(next);
    }

    final focusNode = useFocusNode();
    useListenable(focusNode);
    final shownYear = typed ?? month.year;

    final scale = theme.typography.body.sm.fontSize! / 14;
    return SizedBox(
      width: 340 * scale,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            StepperFrame(
              highlighted: focusNode.hasFocus,
              children: [
                NumericStepButton(
                  icon: FLucideIcons.minus,
                  enabled: shownYear > years.first,
                  label: l10n.prayerCalendarPreviousYear,
                  onPress: () => step(-1),
                ),
                Expanded(
                  child: Semantics(
                    label: l10n.prayerCalendarYear,
                    child: FTextField(
                      contextMenuBuilder: TextMenu.field,
                      key: const ValueKey('prayer-calendar-year'),
                      control: .managed(controller: controller),
                      focusNode: focusNode,
                      size: .sm,
                      textAlign: TextAlign.center,
                      style: const .delta(
                        border: FVariants.all(InputBorder.none),
                        contentPadding: .value(
                          EdgeInsets.only(top: 9, bottom: 7),
                        ),
                        color: FVariants.all(Colors.transparent),
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩]')),
                        LengthLimitingTextInputFormatter(4),
                      ],
                      onSubmit: (_) {
                        if (valid) onChoose(_at(typed, month.month));
                      },
                    ),
                  ),
                ),
                NumericStepButton(
                  icon: FLucideIcons.plus,
                  enabled: shownYear < years.last,
                  label: l10n.prayerCalendarNextYear,
                  onPress: () => step(1),
                ),
              ],
            ),
            if (!valid)
              Text(
                l10n.prayerCalendarYearRange(
                  labels.number(years.first),
                  labels.number(years.last),
                ),
                style: theme.typography.body.xs.copyWith(
                  color: theme.colors.error,
                ),
              ),
            for (var row = 0; row < 4; row++)
              Row(
                spacing: AppSpacing.sm,
                children: [
                  for (
                    var number = row * 3 + 1;
                    number <= row * 3 + 3;
                    number++
                  )
                    Expanded(
                      child: FButton(
                        variant: .outline,
                        selected: number == month.month && typed == month.year,
                        style: number == month.month && typed == month.year
                            ? .delta(
                                decoration: .delta([
                                  .all(
                                    .shapeDelta(color: theme.surfaces.selected),
                                  ),
                                ]),
                              )
                            : const .context(),
                        size: .sm,
                        onPress: valid
                            ? () => onChoose(_at(typed, number))
                            : null,
                        child: Flexible(
                          child: Text(
                            labels.monthName(month.paging, number),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  PrayerCalendarMonth _at(int year, int number) =>
      PrayerCalendarMonth(paging: month.paging, year: year, month: number);

  /// Reads Western and Arabic-Indic digits.
  static int? _parse(String text) => int.tryParse(
    String.fromCharCodes([
      for (final unit in text.codeUnits)
        unit >= 0x660 && unit <= 0x669 ? unit - 0x660 + 0x30 : unit,
    ]),
  );
}
