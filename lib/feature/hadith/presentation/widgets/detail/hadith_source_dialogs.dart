import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_detail_pane.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_references.dart';

/// Shows who [name] is, in Dorar's words.
Future<void> showHadithScholarDialog(
  BuildContext context, {
  required String id,
  required String name,
}) => showFDialog<void>(
  context: context,
  builder: (_, _, _) => Consumer(
    builder: (context, ref, _) {
      final provider = hadithScholarProvider(id);
      return TawaqDialogShell(
        title: name,
        subtitle: context.l10n.hadithMuhaddith,
        scrollableBody: true,
        child: HadithAsyncDetailsSection<MohdithInfo>(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          dataBuilder: (scholar) => scholar.info.trim().isEmpty
              ? const HadithSectionPlaceholder()
              : Text(
                  scholar.info,
                  textDirection: TextDirection.rtl,
                  style: context.theme.typography.body.md.copyWith(height: 1.8),
                ),
        ),
      );
    },
  ),
);

/// Shows the printed edition that Dorar's page numbers refer to.
Future<void> showHadithBookDialog(
  BuildContext context, {
  required String id,
  required String name,
}) => showFDialog<void>(
  context: context,
  builder: (_, _, _) => Consumer(
    builder: (context, ref, _) {
      final provider = hadithBookProvider(id);
      return TawaqDialogShell(
        title: name,
        subtitle: context.l10n.hadithSource,
        scrollableBody: true,
        child: HadithAsyncDetailsSection<BookInfo>(
          value: ref.watch(provider),
          onRetry: () => ref.invalidate(provider),
          dataBuilder: (book) => HadithEditionFields(
            author: book.author,
            editor: book.reviewer,
            publisher: book.publisher,
            edition: book.edition,
            year: book.editionYear,
          ),
        ),
      );
    },
  ),
);
