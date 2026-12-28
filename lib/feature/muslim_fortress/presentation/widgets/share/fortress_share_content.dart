import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_dua_item.dart';
import 'package:tawaq/feature/muslim_fortress/domain/services/fortress_commentary_parser.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_share_include.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_text_spans.dart';
import 'package:tawaq/gen/fonts.gen.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// A commentary text the person chose could not be read.
class FortressShareDetailFailure implements Exception {
  /// Creates the failure.
  const new(this.itemNumber, this.field);

  /// Number of the item, from 1.
  final int itemNumber;

  /// Which text.
  final FortressShareInclude field;
}

/// One dhikr as a share card, or a whole chapter as a booklet.
///
/// The reference is always there: at the foot of a card, and under each item of
/// a booklet.
ShareCardContent fortressShareContent({
  required List<FortressDuaItem> items,
  required String title,
  required bool booklet,
  required Set<FortressShareInclude> includes,
  required Map<int, HisnCommentary?> commentary,
  required AppLocalizations l10n,
}) {
  final blocks = <ShareBlock>[];
  for (final (index, item) in items.indexed) {
    void add(
      String key,
      List<ShareRun> runs, {
      ShareTextRole role = ShareTextRole.prose,
      String heading = '',
      String family = FontFamily.iBMPlexSansArabic,
      double lineHeight = 1.75,
      int count = 0,
    }) {
      final text = runs.map((run) => run.text).join();
      if (text.trim().isEmpty) return;
      blocks.add(
        ShareBlock(
          id: '${item.contentId}:$key',
          runs: runs,
          role: role,
          heading: heading,
          family: family,
          lineHeight: lineHeight,
          item: booklet ? index + 1 : 0,
          count: count,
          direction: dhikrDirection(text),
          stops: _ayahEnds(runs),
        ),
      );
    }

    add(
      'text',
      _dhikrRuns(item),
      role: ShareTextRole.hero,
      family: FontFamily.uthmanTN,
      lineHeight: 1.76,
      count: includes.contains(FortressShareInclude.repetition)
          ? item.targetCount
          : 0,
    );
    if (includes.contains(FortressShareInclude.virtue) &&
        item.hasDistinctVirtue) {
      add('virtue', [
        ShareRun(item.virtue!.trim()),
      ], heading: l10n.fortressVirtue);
    }
    if (includes.contains(FortressShareInclude.note) && item.hasNote) {
      add('note', [
        ShareRun(item.note!.trim()),
      ], heading: l10n.fortressOwnNoteField);
    }
    if (booklet) {
      add(
        'source',
        [ShareRun(_sourceOf(item, l10n).join('\n'))],
        role: ShareTextRole.source,
        lineHeight: 1.6,
      );
    }
    final details = commentary[item.contentId] ?? item.commentary;
    void study(
      FortressShareInclude include,
      String heading,
      String? text, {
      required bool available,
    }) {
      if (!includes.contains(include) || !available) return;
      if (text == null || text.trim().isEmpty) {
        throw FortressShareDetailFailure(index + 1, include);
      }
      final parts = <String>[];
      for (final block in FortressCommentaryParser.parse(text)) {
        final words = [
          if (block.listNumber != null) '${block.listNumber}.',
          block.body,
          ...block.citations,
        ].join('\n');
        // A line that announces what follows stays on the card with it.
        if (parts.isNotEmpty && parts.last.trimRight().endsWith(':')) {
          parts.last = '${parts.last}\n$words';
        } else {
          parts.add(words);
        }
      }
      for (final (part, words) in parts.indexed) {
        add('${include.name}-$part', [
          ShareRun(words),
        ], heading: part == 0 ? heading : '');
      }
    }

    study(
      FortressShareInclude.sharh,
      l10n.fortressSharh,
      details?.sharh,
      available: item.hasSharh,
    );
    study(
      FortressShareInclude.benefit,
      l10n.fortressBenefit,
      details?.benefit,
      available: item.hasBenefit,
    );
    study(
      FortressShareInclude.hadith,
      l10n.fortressRelatedHadith,
      details?.hadith,
      available: item.hasHadith,
    );
  }
  final collection = items.firstOrNull?.collection;
  return ShareCardContent(
    name: title,
    title: ShareRun(title),
    blocks: blocks,
    source: booklet || items.isEmpty
        ? const []
        : [
            for (final line in switch (_sourceOf(items.first, l10n)) {
              // The book itself, when it names nothing further back.
              [] => [collection!.book(l10n)],
              final lines => lines,
            })
              ShareSourceLine(line),
          ],
    cover: booklet
        ? ShareCover(
            title: title,
            subtitle: items.any((item) => item.isOwn)
                ? null
                : collection?.book(l10n),
          )
        : null,
    appName: includes.contains(FortressShareInclude.appName),
  );
}

/// Where [item] is from. The reader of a shared card must see whose words
/// these are.
List<String> _sourceOf(FortressDuaItem item, AppLocalizations l10n) => [
  if (item.isOwn) l10n.fortressOwnSharedNotice,
  if (item.sourceText(l10n) case final source?) source.trim(),
];

/// Where the ayat inside [runs] end, after their numbers. The bracket that
/// closes a quote stays with its last ayah.
List<int> _ayahEnds(List<ShareRun> runs) {
  final text = runs.map((run) => run.text).join();
  final ends = <int>[];
  var start = 0;
  for (final run in runs) {
    final end = start + run.text.length;
    if (run.family == FontFamily.uthmanicHafs) {
      for (final number in RegExp(
        r'[٠-٩]+\s*(?:﴾\s*)?',
      ).allMatches(text, start)) {
        if (number.start < end) ends.add(number.end);
      }
    }
    start = end;
  }
  return ends;
}

/// The text of [item], with the Quran inside it in its own font.
List<ShareRun> _dhikrRuns(FortressDuaItem item) {
  final text = item.text;
  final runs = <ShareRun>[];
  var cursor = 0;
  for (final quote in RegExp('﴿([^﴾]*)﴾', dotAll: true).allMatches(text)) {
    if (quote.start > cursor) {
      runs.add(ShareRun(text.substring(cursor, quote.start)));
    }
    runs
      ..add(const ShareRun('﴿'))
      ..add(
        ShareRun(
          // The number of an ayah stays on the line of its last word.
          quote.group(1)!.replaceAll(RegExp(r'\s(?=[٠-٩])'), '\u00A0'),
          family: FontFamily.uthmanicHafs,
        ),
      )
      ..add(const ShareRun('﴾'));
    cursor = quote.end;
  }
  if (cursor < text.length) {
    runs.add(
      ShareRun(
        text.substring(cursor),
        family: cursor == 0 && item.isQuranicPassage
            ? FontFamily.uthmanicHafs
            : null,
      ),
    );
  }
  return runs;
}
