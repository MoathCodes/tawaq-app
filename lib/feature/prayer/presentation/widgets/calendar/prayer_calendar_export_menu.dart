import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/utils/app_clock_provider.dart';
import 'package:tawaq/core/utils/clipboard_image.dart';
import 'package:tawaq/core/utils/image_pdf_export.dart';
import 'package:tawaq/core/utils/share_card_export.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/popover_focus.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_day.dart';
import 'package:tawaq/feature/prayer/domain/calendar/prayer_calendar_month.dart';
import 'package:tawaq/feature/prayer/presentation/export/prayer_calendar_export.dart';
import 'package:tawaq/feature/prayer/presentation/export/prayer_calendar_print_page.dart';
import 'package:tawaq/feature/prayer/presentation/location_display_name.dart';
import 'package:tawaq/feature/prayer/presentation/prayer_calendar_labels.dart';
import 'package:tawaq/feature/prayer/presentation/provider/date_formatter.dart';
import 'package:tawaq/feature/prayer/presentation/provider/hijri_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';

/// Copies or saves the open month.
class PrayerCalendarExportMenu extends ConsumerStatefulWidget {
  /// Creates a [PrayerCalendarExportMenu].
  const new({
    required this.month,
    required this.days,
    required this.subtitle,
    super.key,
  });

  /// The open page.
  final PrayerCalendarMonth month;

  /// Its days. Empty while they are being computed.
  final List<PrayerCalendarDay> days;

  /// Place and calculation method.
  final String subtitle;

  @override
  ConsumerState<PrayerCalendarExportMenu> createState() =>
      _PrayerCalendarExportMenuState();
}

enum _Format {
  image('png'),
  csv('csv'),
  ics('ics'),
  pdf('pdf');

  new(this.extension);
  final String extension;
}

class _PrayerCalendarExportMenuState
    extends ConsumerState<PrayerCalendarExportMenu> {
  final _focus = PopoverFocusScope();
  bool _busy = false;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  PrayerCalendarPrintPage _page() {
    final labels = PrayerCalendarLabels(context.l10n);
    return PrayerCalendarPrintPage(
      month: widget.month,
      place: widget.subtitle,
      notes: [
        ?labels.hijriAdjustment(ref.read(hijriAdjustmentDaysProvider)),
        if (widget.days.any((day) => day.estimated.isNotEmpty))
          labels.l10n.prayerCalendarEstimatedHint,
      ].join(' '),
      days: widget.days,
      labels: labels,
      timeFormat: ref.read(timeFormatterProvider),
      theme: context.theme,
    );
  }

  Future<void> _copyImage() async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = context.l10n;
    try {
      final failure = await copyPngToClipboard(await _page().png(), l10n: l10n);
      if (!mounted) return;
      showFToast(
        context: context,
        icon: Icon(
          failure == null ? FLucideIcons.circleCheck : FLucideIcons.circleX,
        ),
        title: Text(failure ?? l10n.shareImageCopied),
      );
    } on Object catch (error, stack) {
      _failed(l10n.shareImageExportFailed, error, stack);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyText() async {
    final l10n = context.l10n;
    final labels = PrayerCalendarLabels(l10n);
    try {
      await Clipboard.setData(
        ClipboardData(
          text: prayerCalendarText(
            title: '${labels.monthTitle(widget.month)} · ${widget.subtitle}',
            days: widget.days,
            labels: labels,
            timeFormat: ref.read(timeFormatterProvider),
          ),
        ),
      );
      if (mounted) {
        showFToast(
          context: context,
          icon: const Icon(FLucideIcons.circleCheck),
          title: Text(l10n.prayerCalendarCopied),
        );
      }
    } on Object catch (error, stack) {
      _failed(l10n.prayerCalendarCopyFailed, error, stack);
    }
  }

  Future<void> _save(_Format format) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = context.l10n;
    final primary = context.theme.colors.primary;
    try {
      final month = widget.month;
      final file = await exportFiles((directory) async {
        final file = unusedFile(
          directory,
          'tawaq-prayer-times-${month.paging.name}-${month.year}-'
          '${'${month.month}'.padLeft(2, '0')}',
          format.extension,
        );
        await _write(format, file);
        return file;
      });
      if (!mounted) return;
      showSavedFileToast(
        context: context,
        file: file,
        title: l10n.prayerCalendarSaved,
        primaryColor: primary,
        l10n: l10n,
      );
    } on Object catch (error, stack) {
      _failed(l10n.prayerCalendarExportFailed, error, stack);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _write(_Format format, File file) async {
    final labels = PrayerCalendarLabels(context.l10n);
    final title = labels.monthTitle(widget.month);
    switch (format) {
      case _Format.image:
        await file.writeAsBytes(await _page().png(), flush: true);
      case _Format.csv:
        await file.writeAsString(
          prayerCalendarCsv(days: widget.days, labels: labels),
          flush: true,
        );
      case _Format.ics:
        await file.writeAsBytes(
          utf8.encode(
            prayerCalendarIcs(
              title: '${labels.l10n.prayerCalendarTitle} · $title',
              locationName: resolveLocationDisplayName(
                labels.l10n,
                ref.read(effectivePrayerSettingsProvider)?.locationName ?? '',
              ),
              days: widget.days,
              labels: labels,
              exportedAt: ref.read(appClockProvider).value ?? DateTime.now(),
            ),
          ),
          flush: true,
        );
      case _Format.pdf:
        final page = await _page().png();
        final staging = await Directory.systemTemp.createTemp(
          'tawaq-calendar-',
        );
        try {
          final image = File(p.join(staging.path, 'page.png'));
          await image.writeAsBytes(page, flush: true);
          final made = p.join(staging.path, 'page.pdf');
          await ImagePdfExport().run(
            pages: [image.path],
            destination: made,
            pageSize: PrayerCalendarPrintPage.pageSize,
            onProgress: (_) {},
          );
          await File(made).copy(file.path);
        } finally {
          await staging.delete(recursive: true);
        }
    }
  }

  void _failed(String message, Object error, StackTrace stack) {
    ref
        .read(loggerProvider)
        .e('Prayer calendar export failed', error: error, stackTrace: stack);
    if (mounted) {
      showFToast(context: context, variant: .destructive, title: Text(message));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final enabled = !_busy && widget.days.isNotEmpty;

    FItem item(IconData icon, String label, VoidCallback onPress) =>
        FItem(prefix: Icon(icon), title: Text(label), onPress: onPress);

    return NonSelectable(
      child: FPopoverMenu(
        focusNode: _focus,
        menuAnchor: AlignmentDirectional.topEnd,
        childAnchor: AlignmentDirectional.bottomEnd,
        menuBuilder: (_, popover, _) {
          VoidCallback then(Future<void> Function() action) => () {
            unawaited(popover.hide());
            unawaited(action());
          };
          return [
            FItemGroup(
              children: [
                item(FLucideIcons.copy, l10n.shareCopyImage, then(_copyImage)),
                item(
                  FLucideIcons.type,
                  l10n.prayerCalendarCopyText,
                  then(_copyText),
                ),
              ],
            ),
            FItemGroup(
              children: [
                item(
                  FLucideIcons.image,
                  l10n.shareSaveImage,
                  then(() => _save(_Format.image)),
                ),
                item(
                  FLucideIcons.printer,
                  l10n.prayerCalendarExportPdf,
                  then(() => _save(_Format.pdf)),
                ),
                item(
                  FLucideIcons.table,
                  l10n.prayerCalendarExportCsv,
                  then(() => _save(_Format.csv)),
                ),
                item(
                  FLucideIcons.calendarPlus,
                  l10n.prayerCalendarExportIcs,
                  then(() => _save(_Format.ics)),
                ),
              ],
            ),
          ];
        },
        builder: (_, popover, _) => FButton(
          key: const ValueKey('prayer-calendar-export'),
          variant: .outline,
          mainAxisSize: MainAxisSize.min,
          onPress: enabled ? () => _focus.toggle(popover) : null,
          prefix: _busy
              ? const FCircularProgress()
              : const Icon(FLucideIcons.download),
          child: Text(l10n.prayerCalendarExport),
        ),
      ),
    );
  }
}
