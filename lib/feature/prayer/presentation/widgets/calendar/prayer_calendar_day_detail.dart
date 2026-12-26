import 'package:adhan_dart/adhan_dart.dart';
import 'package:forui/forui.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/prayer/domain/calendar/dated_occasion.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_day.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_calendar_labels.dart';
import 'package:tawaq/theme/theme.dart';

/// Everything about one calendar day.
class PrayerCalendarDayDetail extends StatelessWidget {
  /// Creates a [PrayerCalendarDayDetail].
  const new({
    required this.day,
    required this.labels,
    required this.timeFormat,
    required this.iqamahMinutes,
    this.inline = false,
    super.key,
  });

  /// The day.
  final PrayerCalendarDay day;

  /// Words and dates.
  final PrayerCalendarLabels labels;

  /// 12 or 24 hour format.
  final DateFormat timeFormat;

  /// Minutes from adhan to iqamah, for the prayers the user set.
  final Map<Prayer, int> iqamahMinutes;

  /// Spreads out sideways under the day's row instead of standing beside the
  /// table as a card.
  final bool inline;

  String? _iqamah(Prayer prayer) {
    final minutes = iqamahMinutes[prayer] ?? 0;
    final adhan = day.timeOf(prayer);
    if (minutes <= 0 || adhan == null) return null;
    return timeFormat.format(adhan.add(Duration(minutes: minutes)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = labels.l10n;
    final body = theme.typography.body;
    final muted = body.xs.copyWith(color: colors.mutedForeground, height: 1.4);

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            labels.fullDate(day),
            style: (inline ? body.md : body.lg).copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Text(
          labels.hijriFullDate(day),
          style: body.sm.copyWith(color: colors.mutedForeground),
        ),
      ],
    );
    final occasions = [
      for (final occasion in day.occasions)
        _Occasion(
          name: labels.occasion(occasion),
          kind: occasion.kind,
          reference: occasion.hadithReference,
        ),
    ];

    final fast = day.fastingDuration;
    final facts = [
      if (fast != null)
        _Fact(
          label: l10n.prayerCalendarFastLength,
          hint: l10n.prayerCalendarFastLengthHint,
          // A lone Arabic zero is a dot, easy to misread between two letters.
          value: fast.inMinutes % 60 == 0
              ? l10n.prayerCalendarHours(labels.number(fast.inHours))
              : l10n.prayerCalendarHoursMinutes(
                  labels.number(fast.inHours),
                  labels.number(fast.inMinutes % 60),
                ),
          spokenValue: l10n.prayerCalendarHoursMinutesSpoken(
            fast.inHours,
            fast.inMinutes % 60,
          ),
        ),
      if (day.middleOfNight case final time?)
        _Fact(
          label: l10n.prayerCalendarMiddleOfNight,
          hint: l10n.prayerCalendarNightSection,
          value: timeFormat.format(time),
        ),
      if (day.lastThirdOfNight case final time?)
        _Fact(
          label: l10n.prayerCalendarLastThird,
          hint: l10n.prayerCalendarNightSection,
          value: timeFormat.format(time),
        ),
    ];

    final noTimes = Text(l10n.prayerCalendarNoTimesHint, style: muted);

    if (inline) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [heading, ...occasions],
            ),
            if (day.schedule == null)
              noTimes
            else
              // The adhan times are in the row above. This adds the rest.
              Wrap(
                spacing: AppSpacing.xl,
                runSpacing: AppSpacing.md,
                children: [
                  for (final prayer in kPrayerCalendarTimes)
                    if (_iqamah(prayer) case final iqamah?)
                      _Fact(
                        label: labels.prayer(prayer, date: day.date),
                        hint: l10n.iqamah,
                        value: iqamah,
                        stacked: true,
                      ),
                  for (final fact in facts) fact.asStacked(),
                ],
              ),
          ],
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: theme.radii.lg,
        border: Border.all(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            heading,
            if (occasions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: occasions,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            if (day.schedule == null)
              noTimes
            else ...[
              for (final prayer in kPrayerCalendarTimes)
                _TimeLine(
                  name: labels.prayer(prayer, date: day.date),
                  adhan: labels.time(day, prayer, timeFormat),
                  iqamah: switch (_iqamah(prayer)) {
                    null => null,
                    final time => l10n.prayerCalendarIqamahAt(time),
                  },
                  secondary: prayer == Prayer.sunrise,
                ),
              const SizedBox(height: AppSpacing.md),
              const FDivider(style: .delta(padding: .value(EdgeInsets.zero))),
              const SizedBox(height: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.md,
                children: facts,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimeLine extends StatelessWidget {
  const new({
    required this.name,
    required this.adhan,
    required this.iqamah,
    required this.secondary,
  });

  final String name;
  final String adhan;
  final String? iqamah;
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final body = theme.typography.body;
    final color = secondary ? colors.mutedForeground : colors.foreground;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            Expanded(
              child: Text(name, style: body.sm.copyWith(color: color)),
            ),
            if (iqamah case final iqamah?)
              Text(
                iqamah,
                style: body.xs.copyWith(color: colors.mutedForeground),
              ),
            Text(
              adhan,
              style: body.sm.copyWith(
                color: color,
                fontWeight: secondary ? FontWeight.w500 : FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const new({
    required this.label,
    required this.hint,
    required this.value,
    this.spokenValue,
    this.stacked = false,
  });

  final String label;
  final String hint;
  final String value;
  final String? spokenValue;
  final bool stacked;

  _Fact asStacked() => _Fact(
    label: label,
    hint: hint,
    value: value,
    spokenValue: spokenValue,
    stacked: true,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final body = context.theme.typography.body;
    final names = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: body.sm.copyWith(height: 1.3)),
        Text(
          hint,
          style: body.xs.copyWith(color: colors.mutedForeground, height: 1.3),
        ),
      ],
    );
    final number = Text(
      value,
      semanticsLabel: spokenValue,
      style: body.sm.copyWith(
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    return MergeSemantics(
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [names, number],
            )
          : Row(
              spacing: AppSpacing.md,
              children: [
                Expanded(child: names),
                number,
              ],
            ),
    );
  }
}

class _Occasion extends StatelessWidget {
  const new({required this.name, required this.kind, required this.reference});

  final String name;
  final DatedOccasionKind kind;
  final String? reference;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final body = context.theme.typography.body;
    final icon = switch (kind) {
      DatedOccasionKind.ramadan => FLucideIcons.moon,
      DatedOccasionKind.voluntaryFast => FLucideIcons.moonStar,
      DatedOccasionKind.eid => FLucideIcons.sparkles,
      DatedOccasionKind.tashriq => FLucideIcons.sun,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.12),
            borderRadius: context.theme.radii.full,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.xs,
              children: [
                Icon(icon, size: 14, color: colors.primary),
                Text(
                  name,
                  style: body.xs.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (reference case final reference?)
          Text(
            reference,
            style: body.xs.copyWith(color: colors.mutedForeground),
          ),
      ],
    );
  }
}
