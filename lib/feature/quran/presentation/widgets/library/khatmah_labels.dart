import 'package:forui/forui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/feature/quran/domain/services/khatmah_schedule.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/theme.dart';

/// Full date for a calendar day, in the digits the rest of the app uses.
String khatmahDateLabel(AppLocalizations l10n, DateTime day) {
  final format = DateFormat.yMMMMd(l10n.localeName)..useNativeDigits = false;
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

/// Asks before the plan's progress is cleared.
Future<bool> confirmKhatmahChange(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => TawaqDialogShell(
        title: title,
        width: 440,
        scrollableBody: true,
        footer: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            spacing: AppSpacing.sm,
            children: [
              FButton(
                variant: .outline,
                mainAxisSize: MainAxisSize.min,
                onPress: () => Navigator.of(context).pop(false),
                child: Text(context.l10n.cancel),
              ),
              FButton(
                variant: .destructive,
                mainAxisSize: MainAxisSize.min,
                onPress: () => Navigator.of(context).pop(true),
                child: Text(action),
              ),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(body, style: context.theme.typography.body.sm),
        ),
      ),
    ) ??
    false;
