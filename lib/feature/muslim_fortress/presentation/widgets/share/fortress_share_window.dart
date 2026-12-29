import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/core/share_card/share_card_look.dart';
import 'package:tawaq/core/share_card/share_card_window.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/widgets/segmented_choice.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_dua_item.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_share_include.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/share/fortress_share_content.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// Opens the share window on [dua], or on its whole [chapter].
///
/// [number] is the place of [dua] in its chapter, counted from 1.
Future<void> showFortressShareDialog(
  BuildContext context,
  FortressDuaItem dua, {
  required int number,
  List<FortressDuaItem>? chapter,
  bool entireChapter = false,
}) => showAppDialog<void>(
  context: context,
  builder: (_) => FortressShareWindow(
    dua: dua,
    number: number,
    chapter: chapter,
    entireChapter: entireChapter,
  ),
);

/// Shares one dhikr as a card, or its chapter as a booklet.
class FortressShareWindow extends HookConsumerWidget {
  /// Creates a [FortressShareWindow].
  const new({
    required this.dua,
    required this.number,
    this.chapter,
    this.entireChapter = false,
    super.key,
  });

  /// The dhikr the window opened on.
  final FortressDuaItem dua;

  /// The place of [dua] in its chapter. It keeps the files of one dhikr apart
  /// from those of the next, and from those of the chapter.
  final int number;

  /// All of its chapter, when that can be shared too.
  final List<FortressDuaItem>? chapter;

  /// Whether the window opens on the chapter.
  final bool entireChapter;

  static const _defaults = {
    FortressShareInclude.repetition,
    FortressShareInclude.virtue,
    FortressShareInclude.appName,
  };

  static const _study = [
    FortressShareInclude.sharh,
    FortressShareInclude.hadith,
    FortressShareInclude.benefit,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final booklet = useState(entireChapter && chapter != null);
    final includes = useState(_defaults);
    final attempt = useState(0);
    final items = booklet.value ? chapter! : [dua];

    Future<ShareCardContent> load() async => fortressShareContent(
      items: items,
      title: dua.category,
      booklet: booklet.value,
      includes: includes.value,
      commentary: await _commentary(ref, items, includes.value),
      l10n: l10n,
    );
    final loaded = useFuture(
      useMemoized(load, [
        booklet.value,
        // A new set each time a detail is turned on or off.
        includes.value,
        attempt.value,
        l10n.localeName,
      ]),
    );

    final loading = loaded.connectionState != ConnectionState.done;

    return ShareCardWindow(
      title: booklet.value ? l10n.fortressShareChapter : l10n.fortressShare,
      fileName: booklet.value ? dua.category : '${dua.category} $number',
      look: _lookOf(dua.category),
      content: items.isEmpty ? null : loaded.data,
      loading: loading,
      problem: loaded.hasError && !loading
          ? ShareProblem(switch (loaded.error) {
              FortressShareDetailFailure(:final itemNumber, :final field) =>
                l10n.fortressExportDetailFailed(
                  itemNumber,
                  _label(field, l10n),
                ),
              _ => l10n.fortressExportFailed,
            }, () => attempt.value++)
          : null,
      lead: (chapter?.length ?? 0) > 1
          ? SegmentedChoice<bool>(
              value: booklet.value,
              onChange: (value) {
                booklet.value = value;
                includes.value = {..._defaults};
              },
              options: [
                SegmentedOption(
                  value: false,
                  label: l10n.fortressShareThisDhikr,
                ),
                SegmentedOption(value: true, label: l10n.fortressEntireChapter),
              ],
            )
          : null,
      options: FSelectTileGroup<FortressShareInclude>(
        label: Text(l10n.shareIncludeInImage),
        control: .lifted(
          value: includes.value,
          onChange: (next) => includes.value = {...next},
        ),
        children: [
          for (final include in FortressShareInclude.values)
            if (items.any((item) => _has(item, include)))
              FSelectTile.suffix(
                value: include,
                title: Text(_label(include, l10n)),
              ),
        ],
      ),
    );
  }

  static bool _has(FortressDuaItem item, FortressShareInclude include) =>
      switch (include) {
        .repetition => item.targetCount > 1,
        .appName => true,
        .note => item.hasNote,
        .virtue => item.hasDistinctVirtue,
        .sharh => item.hasSharh,
        .hadith => item.hasHadith,
        .benefit => item.hasBenefit,
      };

  static String _label(FortressShareInclude include, AppLocalizations l10n) =>
      switch (include) {
        .repetition => l10n.fortressRepetition,
        .note => l10n.fortressOwnNoteField,
        .virtue => l10n.fortressVirtue,
        .sharh => l10n.fortressSharh,
        .hadith => l10n.fortressRelatedHadith,
        .benefit => l10n.fortressBenefit,
        .appName => l10n.shareAppName,
      };

  /// The hour a chapter is read at.
  static ShareCardLook? _lookOf(String chapter) {
    for (final (title, look) in const [
      (HisnFeaturedTitles.morning, ShareCardLook.dawn),
      (HisnFeaturedTitles.waking, ShareCardLook.dawn),
      (HisnFeaturedTitles.evening, ShareCardLook.dusk),
      (HisnFeaturedTitles.sleep, ShareCardLook.night),
    ]) {
      if (chapter.contains(title)) return look;
    }
    return null;
  }

  static Future<Map<int, HisnCommentary?>> _commentary(
    WidgetRef ref,
    List<FortressDuaItem> items,
    Set<FortressShareInclude> includes,
  ) async {
    final commentary = <int, HisnCommentary?>{};
    for (final (index, item) in items.indexed) {
      final asked = _study
          .where((field) => includes.contains(field) && _has(item, field))
          .firstOrNull;
      if (asked == null || item.commentary != null) continue;
      try {
        final source = await ref.read(fortressRepositoryProvider.future);
        commentary[item.contentId] = source.loadCommentaryForContent(
          item.contentId,
        );
      } on Object {
        throw FortressShareDetailFailure(index + 1, asked);
      }
    }
    return commentary;
  }
}
