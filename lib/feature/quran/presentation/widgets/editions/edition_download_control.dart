import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/format_byte_size.dart';
import 'package:tawaq/feature/quran/data/editions/edition_downloader.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/presentation/providers/edition_library_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/editions/edition_labels.dart';
import 'package:tawaq/theme/theme.dart';

/// Downloads an edition and shows how that is going.
///
/// The button becomes a progress bar with a way to stop, and a failure says
/// what happened with a way to try again.
class EditionDownloadControl extends ConsumerWidget {
  /// Creates the control. [label] replaces the plain download wording.
  ///
  /// Without [showFailure] the caller says why a download failed.
  const new({
    required this.edition,
    this.label,
    this.showFailure = true,
    super.key,
  });

  final QuranEdition edition;
  final String? label;
  final bool showFailure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;
    final library = ref.watch(editionLibraryProvider);
    final transfer = library.value?.transfers[edition.id];
    final notifier = ref.read(editionLibraryProvider.notifier);
    final name = edition.label(isArabic: context.isArabic);

    final button = Semantics(
      label: '${label ?? l10n.editionDownload}, $name',
      button: true,
      excludeSemantics: true,
      child: FButton(
        size: .sm,
        variant: .secondary,
        mainAxisSize: .min,
        prefix: const Icon(FLucideIcons.download),
        onPress: library.hasValue ? () => notifier.download(edition) : null,
        child: Text(
          transfer is EditionTransferFailed
              ? l10n.retryAction
              : label ?? l10n.editionDownload,
        ),
      ),
    );

    return switch (transfer) {
      null => button,
      EditionTransferFailed() when !showFailure => button,
      EditionTransferRunning(:final progress) => Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [
          SizedBox(
            width: 120,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text(
                  progress == null
                      ? l10n.editionPreparing
                      : l10n.editionDownloading((progress * 100).round()),
                  style: theme.typography.body.xs.copyWith(
                    color: theme.colors.mutedForeground,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (progress == null)
                  const FProgress()
                else
                  FDeterminateProgress(value: progress),
              ],
            ),
          ),
          FButton.icon(
            size: .sm,
            variant: .ghost,
            onPress: () => notifier.cancel(edition),
            child: Icon(FLucideIcons.x, semanticLabel: l10n.cancel),
          ),
        ],
      ),
      EditionTransferFailed(:final failure) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [EditionFailureText(failure), button],
      ),
    };
  }
}

/// Says why a download failed.
class EditionFailureText extends StatelessWidget {
  /// Creates the message for [failure].
  const new(this.failure, {super.key});

  final EditionDownloadFailure failure;

  @override
  Widget build(BuildContext context) => Text(
    context.l10n.editionFailure(failure),
    style: context.theme.typography.body.xs.copyWith(
      color: context.theme.colors.error,
      height: 1.4,
    ),
  );
}

/// Stands in for an edition's text until the reader downloads it.
class EditionDownloadPrompt extends StatelessWidget {
  /// Creates the prompt.
  const new({required this.edition, super.key});

  final QuranEdition edition;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [
        Text(
          l10n.editionNotDownloaded(edition.label(isArabic: context.isArabic)),
          style: theme.typography.body.sm.copyWith(
            color: theme.colors.mutedForeground,
          ),
        ),
        EditionDownloadControl(
          edition: edition,
          label: l10n.editionDownloadSize(formatByteSize(l10n, edition.bytes)),
        ),
      ],
    );
  }
}
