import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/share_card/share_card_window.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_share_include.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/share/hadith_share_content.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/share/hadith_share_text.dart';

/// Opens the share window on [hadith].
Future<void> showHadithShareDialog(
  BuildContext context,
  DetailedHadith hadith,
) => showAppDialog<void>(
  context: context,
  builder: (_) => HadithShareWindow(hadith: hadith),
);

/// Shares a hadith with its source and its ruling.
class HadithShareWindow extends HookConsumerWidget {
  /// Creates a [HadithShareWindow].
  const new({required this.hadith, super.key});

  /// What is shared.
  final DetailedHadith hadith;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final explanationId = hadith.explanationId;
    final recordId = hadith.offersUsul ? hadith.recordId : null;
    final includes = useState({HadithShareInclude.appName});
    final wantsSharh =
        explanationId != null &&
        includes.value.contains(HadithShareInclude.sharh);
    final wantsUsul =
        recordId != null && includes.value.contains(HadithShareInclude.usul);
    final AsyncValue<Sharh?> sharh = wantsSharh
        ? ref.watch(hadithSharhProvider(explanationId))
        : const AsyncData(null);
    final AsyncValue<ApiResponse<UsulHadith>?> usul = wantsUsul
        ? ref.watch(hadithUsulProvider(recordId))
        : const AsyncData(null);

    // A detail that is asked for but missing must never drop out silently.
    final failed = [
      if (wantsSharh &&
          !sharh.isLoading &&
          !hasSourceValue(sharh.value?.sharhText))
        l10n.hadithSharh,
      if (wantsUsul &&
          !usul.isLoading &&
          (usul.value?.data.sources.isEmpty ?? true))
        l10n.hadithUsulHadith,
    ];
    final loading = sharh.isLoading || usul.isLoading;
    final content = useMemoized(
      () => loading || failed.isNotEmpty
          ? null
          : hadithShareContent(
              hadith: hadith,
              includes: includes.value,
              sharh: sharh.value,
              usul: usul.value?.data,
              l10n: l10n,
            ),
      [
        hadith,
        includes.value,
        loading,
        failed.length,
        sharh.value,
        usul.value,
        l10n.localeName,
      ],
    );

    return ShareCardWindow(
      title: l10n.hadithShare,
      fileName: hasSourceValue(hadith.numberOrPage)
          ? '${hadith.book} ${hadith.numberOrPage}'
          : hadith.book,
      content: content,
      loading: loading,
      plainText: hadithShareText(hadith, l10n),
      problem: failed.isEmpty
          ? null
          : ShareProblem(l10n.hadithShareDetailsFailed(failed.join(' • ')), () {
              if (wantsSharh) {
                ref.invalidate(hadithSharhProvider(explanationId));
              }
              if (wantsUsul) ref.invalidate(hadithUsulProvider(recordId));
            }),
      options: FSelectTileGroup<HadithShareInclude>(
        label: Text(l10n.shareIncludeInImage),
        control: .lifted(
          value: includes.value,
          onChange: (next) => includes.value = {...next},
        ),
        children: [
          if (hasSourceValue(hadith.takhrij))
            FSelectTile.suffix(
              value: HadithShareInclude.takhrij,
              title: Text(l10n.hadithTakhrij),
            ),
          if (explanationId != null)
            FSelectTile.suffix(
              value: HadithShareInclude.sharh,
              title: Text(l10n.hadithSharh),
            ),
          if (recordId != null)
            FSelectTile.suffix(
              value: HadithShareInclude.usul,
              title: Text(l10n.hadithUsulHadith),
            ),
          FSelectTile.suffix(
            value: HadithShareInclude.appName,
            title: Text(l10n.shareAppName),
          ),
        ],
      ),
    );
  }
}
