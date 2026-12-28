import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_day.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_month.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_calendar_labels.dart';
import 'package:tawaq/feature/prayer/presentation/provider/date_formatter.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_calendar_provider.dart';
import 'package:tawaq/theme/sky_tone.dart';
import 'package:tawaq/theme/theme.dart';

/// The sky of every hour of the open year, one narrow column for each day.
///
/// Midnight is at both edges and noon in the middle, so the days grow and
/// shrink across it. Pressing or dragging opens the day under the pointer.
///
/// The toolbar and the table offer the same days to a screen reader and to the
/// keyboard, so this stays out of their way.
class PrayerYearSky extends HookConsumerWidget {
  /// Creates the year.
  const new({
    required this.month,
    required this.labels,
    required this.selectedKey,
    super.key,
  });

  /// The open page.
  final PrayerCalendarMonth month;

  /// Words and dates.
  final PrayerCalendarLabels labels;

  /// Day on show (`yyyymmdd`), if any.
  final int? selectedKey;

  /// Height of the sky, without the names of the months.
  static const height = 84.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final days =
        ref.watch(prayerCalendarYearProvider(month.paging, month.year)).value;
    final time = ref.watch(timeFormatterProvider);
    final todayKey = ref.watch(prayerCalendarTodayKeyProvider);
    final hovered = useState<int?>(null);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final caption = theme.typography.body.xs.copyWith(
      color: colors.mutedForeground,
      height: 1.3,
    );
    final shown = days == null || days.isEmpty ? null : days;

    // Index of the first day of each month, and the end.
    final starts = useMemoized(() {
      if (shown == null) return const <int>[];
      int monthOf(PrayerCalendarDay day) =>
          month.paging == PrayerCalendarPaging.gregorian
          ? day.date.month
          : day.hijriMonth;
      return [
        for (var i = 0; i < shown.length; i++)
          if (i == 0 || monthOf(shown[i]) != monthOf(shown[i - 1])) i,
        shown.length,
      ];
    }, [shown, month.paging]);

    int? indexOf(int? key) {
      if (shown == null || key == null) return null;
      final index = shown.indexWhere((day) => day.key == key);
      return index < 0 ? null : index;
    }

    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          int dayAt(Offset position) {
            final x = rtl ? width - position.dx : position.dx;
            return (x / width * shown!.length).floor().clamp(
              0,
              shown.length - 1,
            );
          }

          void open(Offset position) => ref
              .read(prayerCalendarControllerProvider.notifier)
              .openDay(shown![dayAt(position)].key);

          final under = hovered.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.xs,
            children: [
              MouseRegion(
                cursor: SystemMouseCursors.click,
                onHover: shown == null
                    ? null
                    : (event) => hovered.value = dayAt(event.localPosition),
                onExit: (_) => hovered.value = null,
                child: GestureDetector(
                  key: const ValueKey('prayer-year-sky'),
                  behavior: HitTestBehavior.opaque,
                  onTapDown: shown == null
                      ? null
                      : (details) => open(details.localPosition),
                  onHorizontalDragUpdate: shown == null
                      ? null
                      : (details) {
                          hovered.value = dayAt(details.localPosition);
                          open(details.localPosition);
                        },
                  // A finger leaves no pointer behind to read from.
                  onHorizontalDragEnd: (_) => hovered.value = null,
                  child: SizedBox(
                    height: height,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: theme.radii.lg,
                            child: ColoredBox(
                              color: colors.muted,
                              child: shown == null
                                  ? null
                                  : RepaintBoundary(
                                      child: CustomPaint(
                                        painter: _YearPainter(
                                          days: shown,
                                          surfaces: theme.surfaces,
                                          rtl: rtl,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                        if (shown != null)
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _MarksPainter(
                                count: shown.length,
                                month: starts.length > month.month
                                    ? (
                                        starts[month.month - 1],
                                        starts[month.month],
                                      )
                                    : null,
                                today: indexOf(todayKey),
                                selected: indexOf(selectedKey),
                                hovered: under,
                                paper: colors.background,
                                accent: colors.primary,
                                rtl: rtl,
                              ),
                            ),
                          ),
                        if (shown != null &&
                            under != null &&
                            under < shown.length)
                          Positioned.fill(
                            child: CustomSingleChildLayout(
                              delegate: _ReadoutPlace(
                                (rtl
                                        ? shown.length - under - 0.5
                                        : under + 0.5) /
                                    shown.length,
                              ),
                              child: _Readout(
                                date: labels.dayAndMonth(shown[under]),
                                times: [
                                  for (final prayer in const [
                                    Prayer.fajr,
                                    Prayer.sunrise,
                                    Prayer.maghrib,
                                  ])
                                    (
                                      labels.prayer(prayer),
                                      labels.time(shown[under], prayer, time),
                                    ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (starts.length == 13)
                Row(
                  children: [
                    for (var i = 0; i < 12; i++)
                      Expanded(
                        flex: starts[i + 1] - starts[i],
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => ref
                              .read(prayerCalendarControllerProvider.notifier)
                              .open(
                                PrayerCalendarMonth(
                                  paging: month.paging,
                                  year: month.year,
                                  month: i + 1,
                                ),
                              ),
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: Text(
                              labels.monthName(month.paging, i + 1),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: i + 1 == month.month
                                  ? caption.copyWith(
                                      color: colors.primary,
                                      fontWeight: FontWeight.w700,
                                    )
                                  : caption,
                            ),
                          ),
                        ),
                      ),
                  ],
                )
              else
                Text('', style: caption),
            ],
          );
        },
      ),
    );
  }
}

/// The date and the edges of its daylight, under the pointer.
class _Readout extends StatelessWidget {
  const new({required this.date, required this.times});

  final String date;
  final List<(String, String)> times;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final style = theme.typography.body.xs.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      height: 1.4,
    );
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colors.card,
          borderRadius: theme.radii.md,
          border: Border.all(color: theme.surfaces.hairline),
          boxShadow: theme.surfaces.cardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.md,
            children: [
              Text(date, style: style.copyWith(fontWeight: FontWeight.w700)),
              for (final (name, time) in times)
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$name ',
                        style: TextStyle(color: theme.colors.mutedForeground),
                      ),
                      TextSpan(text: time),
                    ],
                  ),
                  style: style,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Above the sky, over the day it speaks of.
class _ReadoutPlace extends SingleChildLayoutDelegate {
  const new(this.at);

  /// Share of the width, from the left.
  final double at;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      const BoxConstraints();

  @override
  Offset getPositionForChild(Size size, Size child) => Offset(
    (size.width * at - child.width / 2).clamp(
      0,
      math.max(0, size.width - child.width),
    ),
    -child.height - AppSpacing.xs,
  );

  @override
  bool shouldRelayout(_ReadoutPlace old) => old.at != at;
}

class _YearPainter extends CustomPainter {
  const new({required this.days, required this.surfaces, required this.rtl});

  final List<PrayerCalendarDay> days;
  final AppSurfaces surfaces;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final columns = [
      for (final (i, day) in days.indexed)
        yearSkyColumn(day, before: i == 0 ? null : days[i - 1]),
    ];
    final colors = {
      for (final light in YearLight.values)
        light: light.color(surfaces).toARGB32(),
    };
    final points = <double>[];
    final shades = <int>[];
    final corners = <int>[];
    double x(int day) {
      final along = size.width * day / days.length;
      return rtl ? size.width - along : along;
    }

    for (final (i, column) in columns.indexed) {
      // The sun gives no times on a few days beyond the polar circles.
      if (column == null) continue;
      final next = i + 1 < columns.length ? columns[i + 1] ?? column : column;
      for (var stop = 0; stop + 1 < column.length; stop++) {
        final first = points.length ~/ 2;
        for (final (at, (minute, light)) in [
          (x(i), column[stop]),
          (x(i + 1), next[stop]),
          (x(i + 1), next[stop + 1]),
          (x(i), column[stop + 1]),
        ]) {
          points
            ..add(at)
            ..add(minute / Duration.minutesPerDay * size.height);
          shades.add(colors[light]!);
        }
        corners.addAll([
          first, first + 1, first + 2, //
          first, first + 2, first + 3,
        ]);
      }
    }
    final vertices = ui.Vertices.raw(
      VertexMode.triangles,
      Float32List.fromList(points),
      colors: Int32List.fromList(shades),
      indices: Uint16List.fromList(corners),
    );
    canvas.drawVertices(vertices, BlendMode.dst, Paint());
    vertices.dispose();
  }

  @override
  bool shouldRepaint(_YearPainter old) =>
      old.days != days || old.surfaces != surfaces || old.rtl != rtl;
}

/// How light it is at a turning point of the day.
enum YearLight {
  /// Between isha and the first light.
  night(SkyTone.night),

  /// Fajr, and the last light before isha.
  twilight(SkyTone.dawn),

  /// The sun on the horizon.
  low(SkyTone.sunrise),

  /// The sun well up.
  day(SkyTone.morning),

  /// The sun at its highest.
  noon(SkyTone.noon);

  const new(this.tone);

  /// The sky it is taken from.
  final SkyTone tone;

  /// Its colour in a narrow column.
  Color color(AppSurfaces surfaces) {
    final own = tone.inPalette(surfaces);
    return switch (this) {
      night => own.middle,
      twilight => Color.lerp(own.middle, own.horizon, 0.35)!,
      low => own.horizon,
      day => Color.lerp(own.middle, own.horizon, 0.7)!,
      noon => Color.lerp(own.horizon, own.glow, 0.45)!,
    };
  }
}

/// The light of one day, as minutes from its midnight in time order, or null
/// for a day without times.
///
/// Every day has the same number of stops, so neighbours can be joined up.
@visibleForTesting
List<(double, YearLight)>? yearSkyColumn(
  PrayerCalendarDay day, {
  PrayerCalendarDay? before,
}) {
  double? minute(PrayerCalendarDay of, Prayer prayer) {
    final time = of.timeOf(prayer);
    if (time == null) return null;
    // Past midnight counts on, as a late isha does in the far north.
    final days = DateTime.utc(
      time.year,
      time.month,
      time.day,
    ).difference(DateTime.utc(of.date.year, of.date.month, of.date.day)).inDays;
    return days * 1440.0 + time.hour * 60 + time.minute;
  }

  final fajr = minute(day, Prayer.fajr);
  final sunrise = minute(day, Prayer.sunrise);
  final noon = minute(day, Prayer.dhuhr);
  final sunset = minute(day, Prayer.maghrib);
  final isha = minute(day, Prayer.isha);
  if (fajr == null ||
      sunrise == null ||
      noon == null ||
      sunset == null ||
      isha == null) {
    return null;
  }
  final late = before == null ? null : minute(before, Prayer.isha);
  final spill = late == null ? 0.0 : math.max(0.0, late - 1440);
  final stops = [
    (0.0, spill > 0 ? YearLight.twilight : YearLight.night),
    (spill, YearLight.night),
    (fajr, YearLight.night),
    (fajr + (sunrise - fajr) * 0.4, YearLight.twilight),
    (sunrise, YearLight.low),
    (sunrise + (noon - sunrise) * 0.3, YearLight.day),
    (noon, YearLight.noon),
    (sunset - (sunset - noon) * 0.3, YearLight.day),
    (sunset, YearLight.low),
    (isha - (isha - sunset) * 0.4, YearLight.twilight),
    (isha, YearLight.night),
    (1440.0, YearLight.night),
  ];
  var last = 0.0;
  return [
    for (final (at, light) in stops)
      (last = at.clamp(last, 1440.0), light),
  ];
}

class _MarksPainter extends CustomPainter {
  const new({
    required this.count,
    required this.month,
    required this.today,
    required this.selected,
    required this.hovered,
    required this.paper,
    required this.accent,
    required this.rtl,
  });

  final int count;

  /// First day of the open page, and the day after its last.
  final (int, int)? month;
  final int? today;
  final int? selected;
  final int? hovered;
  final Color paper;
  final Color accent;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    double x(num day) {
      final along = size.width * day / count;
      return rtl ? size.width - along : along;
    }

    if (month case final month?) {
      final a = x(month.$1);
      final b = x(month.$2);
      final page = Rect.fromLTRB(
        math.min(a, b),
        0,
        math.max(a, b),
        size.height,
      );
      final rounded = RRect.fromRectAndRadius(
        page.inflate(1),
        const Radius.circular(8),
      );
      canvas
        ..drawRRect(
          rounded.inflate(1.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = paper,
        )
        ..drawRRect(
          rounded,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = accent,
        );
    }
    void line(int? day, Color color, double width) {
      if (day == null) return;
      final at = x(day + 0.5);
      canvas.drawLine(
        Offset(at, 0),
        Offset(at, size.height),
        Paint()
          ..strokeWidth = width
          ..color = color,
      );
    }

    line(hovered, Colors.white.withValues(alpha: 0.7), 1);
    if (selected != today) line(selected, Colors.white, 2);
    if (today case final day?) {
      line(day, Colors.white, 2);
      canvas
        ..drawCircle(
          Offset(x(day + 0.5), size.height / 2),
          6,
          Paint()..color = Colors.white,
        )
        ..drawCircle(
          Offset(x(day + 0.5), size.height / 2),
          4,
          Paint()..color = const Color(0xFFE08A2E),
        );
    }
  }

  @override
  bool shouldRepaint(_MarksPainter old) =>
      old.count != count ||
      old.month != month ||
      old.today != today ||
      old.selected != selected ||
      old.hovered != hovered ||
      old.paper != paper ||
      old.accent != accent ||
      old.rtl != rtl;
}
