import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_day.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_calendar_labels.dart';

const _crlf = '\r\n';

/// The month as readable text, one line per day, with times written the way
/// the app shows them.
String prayerCalendarText({
  required String title,
  required List<PrayerCalendarDay> days,
  required PrayerCalendarLabels labels,
  required DateFormat timeFormat,
}) {
  final comma = labels.l10n.localeName == 'ar' ? '، ' : ', ';
  return [
    title,
    '',
    for (final day in days)
      [
        labels.weekday(day),
        ' ${labels.dayAndMonth(day)} (${labels.hijriDayAndMonth(day)}): ',
        if (day.schedule == null)
          labels.l10n.prayerCalendarNoTimes
        else
          [
            for (final prayer in kPrayerCalendarTimes)
              [
                labels.prayer(prayer, date: day.date),
                labels.time(day, prayer, timeFormat),
              ].join(' '),
          ].join(comma),
        for (final occasion in day.occasions) ' · ${labels.occasion(occasion)}',
      ].join(),
    if (days.any((day) => day.estimated.isNotEmpty)) ...[
      '',
      labels.l10n.prayerCalendarEstimatedHint,
    ],
  ].join('\n');
}

/// The month as a spreadsheet: ISO dates and 24 hour times, so that software
/// reads them the same in every language.
///
/// Starts with a byte order mark. Without it Excel garbles the Arabic.
String prayerCalendarCsv({
  required List<PrayerCalendarDay> days,
  required PrayerCalendarLabels labels,
}) {
  final l10n = labels.l10n;
  final isoDate = DateFormat('yyyy-MM-dd', 'en');
  final time = DateFormat('HH:mm', 'en');
  final comma = l10n.localeName == 'ar' ? '، ' : ', ';

  String notes(PrayerCalendarDay day) => [
    ...day.occasions.map(labels.occasion),
    if (day.schedule == null) l10n.prayerCalendarNoTimes,
    if (day.estimated.isNotEmpty)
      '${l10n.prayerCalendarEstimated}: ${[for (final prayer in kPrayerCalendarTimes)
        if (day.estimated.contains(prayer)) labels.prayer(prayer)].join(comma)}',
  ].join('; ');

  String cell(DateTime? value) => value == null ? '' : time.format(value);

  final rows = <List<String>>[
    [
      l10n.prayerCalendarGregorianDate,
      l10n.prayerCalendarWeekday,
      l10n.prayerCalendarHijriDate,
      for (final prayer in kPrayerCalendarTimes) labels.prayer(prayer),
      l10n.prayerCalendarMiddleOfNight,
      l10n.prayerCalendarLastThird,
      l10n.prayerCalendarNotes,
    ],
    for (final day in days)
      [
        isoDate.format(day.date),
        labels.weekday(day),
        labels.hijriFullDate(day),
        for (final prayer in kPrayerCalendarTimes) cell(day.timeOf(prayer)),
        cell(day.middleOfNight),
        cell(day.lastThirdOfNight),
        notes(day),
      ],
  ];
  return '\uFEFF${rows.map((row) => row.map(_csvField).join(',')).join(_crlf)}'
      '$_crlf';
}

String _csvField(String value) => value.contains(RegExp('[",\r\n]'))
    ? '"${value.replaceAll('"', '""')}"'
    : value;

/// The month's five daily prayers as an iCalendar file (RFC 5545).
///
/// Every start is the exact instant in UTC, so another device shows the prayer
/// at the right local moment whatever its own timezone. Seconds are dropped to
/// land on the minute the app shows. Importing the same month again updates
/// the events instead of doubling them, because each event keeps its id.
String prayerCalendarIcs({
  required String title,
  required String locationName,
  required List<PrayerCalendarDay> days,
  required PrayerCalendarLabels labels,
  required DateTime exportedAt,
}) {
  final utc = DateFormat("yyyyMMdd'T'HHmm'00Z'", 'en');
  final stamp = utc.format(exportedAt.toUtc());
  final lines = <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Tawaq//Prayer Times Calendar//EN',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
    'X-WR-CALNAME:${_icsText(title)}',
  ];
  for (final day in days) {
    for (final prayer in kObligatoryPrayers) {
      final time = day.timeOf(prayer);
      if (time == null) continue;
      lines.addAll([
        'BEGIN:VEVENT',
        'UID:${day.key}-${prayer.name}@tawaq',
        'DTSTAMP:$stamp',
        'DTSTART:${utc.format(time.toUtc())}',
        'SUMMARY:${_icsText(labels.prayer(prayer, date: day.date))}',
        'LOCATION:${_icsText(locationName)}',
        if (day.estimated.contains(prayer))
          'DESCRIPTION:${_icsText(labels.l10n.prayerCalendarEstimated)}',
        // A prayer time must not mark the user as busy.
        'TRANSP:TRANSPARENT',
        'END:VEVENT',
      ]);
    }
  }
  lines.add('END:VCALENDAR');
  return '${lines.map(_icsFold).join(_crlf)}$_crlf';
}

String _icsText(String value) => value
    .replaceAll(r'\', r'\\')
    .replaceAll(';', r'\;')
    .replaceAll(',', r'\,')
    .replaceAll('\n', r'\n');

/// Breaks [line] so that no part is longer than 75 octets, without cutting
/// through a character.
String _icsFold(String line) {
  final out = StringBuffer();
  var octets = 0;
  for (final rune in line.runes) {
    final char = String.fromCharCode(rune);
    final size = utf8.encode(char).length;
    if (octets + size > 75) {
      out.write('$_crlf ');
      octets = 1;
    }
    out.write(char);
    octets += size;
  }
  return out.toString();
}
