import 'dart:math' as math;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/widgets/animation_entry.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/feature/prayer/domain/calendar/dated_occasion.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_day.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_calendar_labels.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/theme/theme.dart';

const double _rowPadding = AppSpacing.md;

/// Column widths that fit the longest text of the month at the current text
/// size, so nothing is cut off in either language.
@immutable
class PrayerCalendarTableLayout {
  const new _({
    required this.compact,
    required this.gap,
    required this.weekday,
    required this.date,
    required this.hijri,
    required this.times,
  });

  /// Measures the columns for [days].
  ///
  /// The [compact] layout puts the weekday, date and Hijri date in one column.
  /// It keeps all six times on screen in a narrow window or with large text.
  factory measure(
    BuildContext context, {
    required List<PrayerCalendarDay> days,
    required PrayerCalendarLabels labels,
    required DateFormat timeFormat,
    required bool compact,
  }) {
    final cell = _cellStyle(context).copyWith(fontWeight: FontWeight.w700);
    final caption = _captionStyle(context)
        .copyWith(fontWeight: FontWeight.w600);
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    double widest({
      Iterable<String> cells = const [],
      Iterable<String> captions = const [],
    }) {
      var width = 0.0;
      for (final (values, style) in [(cells, cell), (captions, caption)]) {
        for (final value in values.toSet()) {
          painter
            ..text = TextSpan(text: value, style: style)
            ..layout();
          width = math.max(width, painter.width);
        }
      }
      return width.ceilToDouble();
    }

    // Digits share one width, so one time of each length stands for the rest.
    Iterable<String> distinctTimes(Prayer prayer) => {
      for (final day in days)
        if (labels.time(day, prayer, timeFormat) case final time)
          (time.length, time.characters.last): time,
    }.values;

    try {
      final l10n = labels.l10n;
      final occasions = [
        for (final day in days) ..._rowOccasions(day).map(labels.occasion),
      ];
      return PrayerCalendarTableLayout._(
        compact: compact,
        gap: compact ? AppSpacing.md : AppSpacing.lg,
        weekday: compact
            ? 0
            : widest(
                cells: days.map(labels.weekday),
                captions: [
                  l10n.prayerCalendarToday,
                  l10n.prayerCalendarWeekday,
                ],
              ),
        date: widest(
          cells: compact
              ? days.map((day) => _compactDate(labels, day))
              : days.map(labels.dayAndMonth),
          captions: [
            l10n.prayerCalendarGregorianDate,
            if (compact) ...[
              l10n.prayerCalendarToday,
              ...days.map(labels.hijriDayAndMonth),
              ...occasions,
            ],
          ],
        ),
        hijri: compact
            ? 0
            : widest(
                cells: days.map(labels.hijriDayAndMonth),
                captions: [l10n.prayerCalendarHijriDate, ...occasions],
              ),
        times: [
          for (final prayer in kPrayerCalendarTimes)
            widest(
              cells: distinctTimes(prayer),
              captions: [labels.prayer(prayer)],
            ),
        ],
      );
    } finally {
      painter.dispose();
    }
  }

  /// Whether the weekday and both dates share one column.
  final bool compact;

  /// Space between columns.
  final double gap;

  /// Weekday column.
  final double weekday;

  /// Gregorian date column. Holds every date when [compact].
  final double date;

  /// Hijri date and occasion column.
  final double hijri;

  /// The six time columns.
  final List<double> times;

  /// Narrowest table that shows every column in full.
  double get minWidth =>
      _rowPadding * 2 +
      weekday +
      date +
      hijri +
      (compact ? 0 : gap * 2) +
      times.fold(0, (sum, width) => sum + width + gap);
}

/// "Sat 26 Dec".
String _compactDate(PrayerCalendarLabels labels, PrayerCalendarDay day) =>
    '${labels.weekday(day)} ${labels.dayAndMonth(day)}';

/// Occasions worth a caption in the row. "Ramadan" would only repeat the month
/// name beside it, thirty times.
Iterable<DatedOccasion> _rowOccasions(PrayerCalendarDay day) =>
    day.occasions.where((o) => o.kind != DatedOccasionKind.ramadan);

TextStyle _cellStyle(BuildContext context) => context.theme.typography.body.sm
    .copyWith(height: 1.3, fontFeatures: const [FontFeature.tabularFigures()]);

TextStyle _captionStyle(BuildContext context) =>
    context.theme.typography.body.xs.copyWith(height: 1.3);

/// A month of prayer times, one row per day.
class PrayerCalendarTable extends HookWidget {
  /// Creates a [PrayerCalendarTable].
  const new({
    required this.days,
    required this.layout,
    required this.labels,
    required this.timeFormat,
    required this.todayKey,
    required this.selectedKey,
    required this.chosenKey,
    required this.onSelect,
    required this.expandedBuilder,
    super.key,
  });

  /// Rows.
  final List<PrayerCalendarDay> days;

  /// Column widths.
  final PrayerCalendarTableLayout layout;

  /// Words and dates.
  final PrayerCalendarLabels labels;

  /// 12 or 24 hour format.
  final DateFormat timeFormat;

  /// Today, when known.
  final int? todayKey;

  /// Highlighted row, when any.
  final int? selectedKey;

  /// Row the user chose, kept in view as the arrow keys move it.
  final int? chosenKey;

  /// Called with the key of a pressed row.
  final ValueChanged<int> onSelect;

  /// Builds the details under the chosen row. Null shows none here.
  final Widget Function(PrayerCalendarDay day)? expandedBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    // A new page opens on the chosen day, else on today.
    final revealKey = chosenKey ?? todayKey;
    final revealed = useMemoized(GlobalKey.new, [revealKey]);
    final scroll = useScrollController();
    final sideways = useScrollController();
    final page = days.first.key;
    final lastPage = useRef<int?>(null);

    useEffect(() {
      final newPage = lastPage.value != page;
      lastPage.value = page;
      if (!newPage && chosenKey == null) return null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || !scroll.hasClients) return;
        final row = revealed.currentContext?.findRenderObject();
        if (row != null) _reveal(scroll.position, row, center: newPage);
      });
      return null;
    }, [page, chosenKey, expandedBuilder == null]);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: theme.radii.lg,
        border: Border.all(color: context.theme.surfaces.hairline),
      ),
      child: ClipRRect(
        borderRadius: theme.radii.lg,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final table = NonSelectable(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _HeaderRow(layout: layout, labels: labels),
                  Expanded(
                    child: ScrollEdgeFade(
                      color: colors.card,
                      // A month begins at its top, never where the last one was
                      // left.
                      child: AnimationEntry(
                        key: ValueKey(page),
                        child: SingleChildScrollView(
                          controller: scroll,
                          // Rows answer to the page's arrow keys, so Tab does not
                          // have to pass through a whole month.
                          child: ExcludeFocus(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final day in days)
                                  KeyedSubtree(
                                    key: day.key == revealKey
                                        ? revealed
                                        : ValueKey(day.key),
                                    child: _DayRow(
                                      day: day,
                                      layout: layout,
                                      labels: labels,
                                      timeFormat: timeFormat,
                                      isToday: day.key == todayKey,
                                      isSelected: day.key == selectedKey,
                                      onPress: () => onSelect(day.key),
                                      expanded: day.key == selectedKey
                                          ? expandedBuilder?.call(day)
                                          : null,
                                      canExpand: expandedBuilder != null,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
            if (constraints.maxWidth >= layout.minWidth) return table;
            return Scrollbar(
              controller: sideways,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: sideways,
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: layout.minWidth, child: table),
              ),
            );
          },
        ),
      ),
    );
  }

  static void _reveal(
    ScrollPosition position,
    RenderObject row, {
    required bool center,
  }) {
    final viewport = RenderAbstractViewport.of(row);
    final top = viewport.getOffsetToReveal(row, 0).offset;
    final bottom = viewport.getOffsetToReveal(row, 1).offset;
    final double target;
    if (center) {
      target = (top + bottom) / 2;
    } else if (position.pixels > top) {
      target = top;
    } else if (position.pixels < bottom) {
      target = math.min(bottom, top);
    } else {
      return;
    }
    position.jumpTo(
      target.clamp(position.minScrollExtent, position.maxScrollExtent),
    );
  }
}

/// Lays the cells of one row out on the shared column widths.
class _Cells extends StatelessWidget {
  const new({
    required this.layout,
    required this.weekday,
    required this.date,
    required this.hijri,
    required this.times,
  });

  final PrayerCalendarTableLayout layout;

  /// Left out, with [hijri], when the layout is compact.
  final Widget weekday;
  final Widget date;
  final Widget hijri;

  /// One per time column, or a single one that spans them all.
  final List<Widget> times;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: _rowPadding),
    child: Row(
      children: [
        if (!layout.compact) ...[
          SizedBox(width: layout.weekday, child: weekday),
          SizedBox(width: layout.gap),
        ],
        SizedBox(width: layout.date, child: date),
        if (!layout.compact) ...[
          SizedBox(width: layout.gap),
          SizedBox(width: layout.hijri, child: hijri),
        ],
        for (final (i, time) in times.indexed)
          Expanded(
            // Spare room is shared in proportion, so no column drops below
            // the width it needs.
            flex: times.length == 1
                ? 1
                : (layout.times[i] + layout.gap).round(),
            child: Padding(
              padding: EdgeInsetsDirectional.only(start: layout.gap),
              child: time,
            ),
          ),
      ],
    ),
  );
}

class _HeaderRow extends StatelessWidget {
  const new({required this.layout, required this.labels});

  final PrayerCalendarTableLayout layout;
  final PrayerCalendarLabels labels;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final style = _captionStyle(context)
        .copyWith(color: colors.mutedForeground, fontWeight: FontWeight.w600);
    // Every row reads its own labels aloud, so the headings stay silent.
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.secondary,
          border: Border(
            bottom: BorderSide(color: context.theme.surfaces.hairline),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: _Cells(
            layout: layout,
            weekday: Text(labels.l10n.prayerCalendarWeekday, style: style),
            date: Text(labels.l10n.prayerCalendarGregorianDate, style: style),
            hijri: Text(labels.l10n.prayerCalendarHijriDate, style: style),
            times: [
              for (final prayer in kPrayerCalendarTimes)
                Text(
                  labels.prayer(prayer),
                  style: style,
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const new({
    required this.day,
    required this.layout,
    required this.labels,
    required this.timeFormat,
    required this.isToday,
    required this.isSelected,
    required this.onPress,
    required this.expanded,
    required this.canExpand,
  });

  final PrayerCalendarDay day;
  final PrayerCalendarTableLayout layout;
  final PrayerCalendarLabels labels;
  final DateFormat timeFormat;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onPress;
  final Widget? expanded;
  final bool canExpand;

  String get _spoken {
    final l10n = labels.l10n;
    return [
      if (isToday) l10n.prayerCalendarToday,
      labels.fullDate(day),
      labels.hijriFullDate(day),
      ...day.occasions.map(labels.occasion),
      if (day.schedule == null)
        l10n.prayerCalendarNoTimes
      else
        for (final prayer in kPrayerCalendarTimes)
          [
            labels.prayer(prayer, date: day.date),
            timeFormat.format(day.timeOf(prayer)!),
            if (day.estimated.contains(prayer)) l10n.prayerCalendarEstimated,
          ].join(' '),
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final style = _cellStyle(context).copyWith(color: colors.foreground);
    final caption = _captionStyle(context).copyWith(color: colors.primary);
    final strong = isToday || isSelected;
    final lead = style.copyWith(
      fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
    );
    final weekdayStyle = day.isFriday
        ? lead.copyWith(color: colors.primary, fontWeight: FontWeight.w700)
        : lead;
    final todayMark = isToday
        ? Text(
            labels.l10n.prayerCalendarToday,
            maxLines: 1,
            style: caption.copyWith(fontWeight: FontWeight.w600),
          )
        : null;
    final occasions = _rowOccasions(day).map(labels.occasion).join(' · ');
    final occasionMark = occasions.isEmpty
        ? null
        : Text(occasions, maxLines: 1, style: caption);

    Widget time(Prayer prayer) => Text(
      labels.time(day, prayer, timeFormat),
      textAlign: TextAlign.center,
      maxLines: 1,
      style: style.copyWith(
        fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
        // Sunrise is not a prayer. It ends the time of Fajr.
        color: prayer == Prayer.sunrise ? colors.mutedForeground : null,
      ),
    );

    final row = FTappable(
      selected: isSelected,
      semanticsLabel: _spoken,
      semanticsExpanded: canExpand ? isSelected : null,
      excludeSemantics: true,
      onPress: onPress,
      builder: (context, states, child) => ColoredBox(
        color: isSelected
            ? context.theme.surfaces.selected
            : states.contains(FTappableVariant.hovered)
            ? colors.foreground.withValues(alpha: 0.05)
            : isToday
            ? colors.primary.withValues(alpha: 0.08)
            : day.isFriday
            ? colors.secondary.withValues(alpha: 0.5)
            : Colors.transparent,
        child: child,
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: _Cells(
              layout: layout,
              weekday: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(labels.weekday(day), maxLines: 1, style: weekdayStyle),
                  ?todayMark,
                ],
              ),
              date: layout.compact
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _compactDate(labels, day),
                          maxLines: 1,
                          style: weekdayStyle,
                        ),
                        Text(
                          labels.hijriDayAndMonth(day),
                          maxLines: 1,
                          style: caption.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                        ?occasionMark,
                        ?todayMark,
                      ],
                    )
                  : Text(labels.dayAndMonth(day), maxLines: 1, style: lead),
              hijri: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(labels.hijriDayAndMonth(day), maxLines: 1, style: style),
                  ?occasionMark,
                ],
              ),
              times: day.schedule == null
                  ? [
                      Text(
                        labels.l10n.prayerCalendarNoTimes,
                        textAlign: TextAlign.center,
                        style: style.copyWith(color: colors.mutedForeground),
                      ),
                    ]
                  : [for (final p in kPrayerCalendarTimes) time(p)],
            ),
          ),
          if (isToday)
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: 0,
              child: ColoredBox(
                color: colors.primary,
                child: const SizedBox(width: 3),
              ),
            ),
        ],
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: context.theme.surfaces.hairline),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [row, ?expanded],
      ),
    );
  }
}
