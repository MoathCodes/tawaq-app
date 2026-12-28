import 'package:forui/forui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/feature/quran/domain/services/khatmah_schedule.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Full date for a calendar day, in the digits the rest of the app uses.
String khatmahDateLabel(AppLocalizations l10n, DateTime day) {
  final format = DateFormat.yMMMMd(l10n.localeName);
  return format.format(day);
}

/// "Pages 3 to 9", or "Page 3" for a single page.
String khatmahPagesLabel(AppLocalizations l10n, KhatmahPages pages) =>
    pages.from == pages.to
    ? l10n.khatmahSinglePage(pages.from)
    : l10n.khatmahPageRange(pages.from, pages.to);

/// Reports a khatmah write that did not reach the disk.
void showKhatmahSaveFailedToast(BuildContext context) => showFToast(
  context: context,
  variant: .destructive,
  icon: const Icon(FLucideIcons.triangleAlert),
  title: Text(context.l10n.khatmahSaveFailed),
);
