import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/l10n/app_localizations.dart';

/// A single dhikr or dua, bundled or written by the user.
class FortressDuaItem {
  /// Creates a dhikr item.
  const new({
    required this.contentId,
    required this.category,
    required this.text,
    required this.targetCount,
    required this.lines,
    this.collection = FortressCollection.hisn,
    this.source,
    this.grading,
    this.note,
    this.virtue,
    this.commentary,
    this.commentaryFlags,
    this.audioUrl,
  });

  /// Content id. Unique across every collection.
  final int contentId;

  /// Parent chapter title for display.
  final String category;

  /// Plain-text dhikr body.
  final String text;

  /// Repeat target (from Hisn, minimum 1).
  final int targetCount;

  /// Structured lines (prose, Quran ranges, mushaf pages).
  final List<HisnContentLine> lines;

  /// The book this item comes from.
  final FortressCollection collection;

  /// Takhreej / source reference.
  final String? source;

  /// The grading word its data has, as it is.
  final String? grading;

  /// The user's own note on an item they wrote.
  final String? note;

  /// Fadl / virtue text when present.
  final String? virtue;

  /// Loaded sharh commentary when present.
  final HisnCommentary? commentary;

  /// Lightweight flags for study affordances without loading commentary bodies.
  final HisnCommentaryFlags? commentaryFlags;

  /// Remote audio URL when present.
  final String? audioUrl;

  /// Takhreej / source reference (alias: [source]).
  String? get reference => source;

  /// Whether this thikr contains Quranic passages.
  bool get isQuranicPassage => lines.any((line) => line is HisnQuranLine);

  /// Whether loaded commentary has any sharh/hadith/benefit text.
  bool get hasCommentary =>
      commentary?.isNotEmpty ?? commentaryFlags?.isNotEmpty ?? false;

  /// Whether [commentary] includes non-empty sharh.
  bool get hasSharh {
    final text = commentary?.sharh;
    if (text != null && text.trim().isNotEmpty) return true;
    return commentaryFlags?.hasSharh ?? false;
  }

  /// Whether [virtue] is present.
  bool get hasVirtue => virtue != null && virtue!.trim().isNotEmpty;

  /// Whether the supplied virtue adds content beyond the source reference.
  /// Raw fields remain available; previews and sharing omit exact duplicates.
  bool get hasDistinctVirtue =>
      hasVirtue && virtue!.trim() != reference?.trim();

  /// Whether [commentary] includes non-empty related hadith.
  bool get hasHadith {
    final text = commentary?.hadith;
    if (text != null && text.trim().isNotEmpty) return true;
    return commentaryFlags?.hasHadith ?? false;
  }

  /// Whether [commentary] includes non-empty benefit.
  bool get hasBenefit {
    final text = commentary?.benefit;
    if (text != null && text.trim().isNotEmpty) return true;
    return commentaryFlags?.hasBenefit ?? false;
  }

  /// Sharh, hadith, benefit, or مصدر (not including الفضل).
  bool get hasStudyContent => hasSharh || hasHadith || hasBenefit || hasSource;

  /// Study affordance in focus nav (sharh / hadith / benefit — not مصدر alone).
  bool get hasFocusStudyAction => hasSharh || hasHadith || hasBenefit;

  /// Labels for sections available inside on-demand study (for nav hint).
  List<String> studySectionLabels(AppLocalizations l10n) => [
    if (hasSharh) l10n.fortressSharh,
    if (hasHadith) l10n.fortressRelatedHadith,
    if (hasBenefit) l10n.fortressBenefit,
    if (hasSource) l10n.fortressSourceReference,
  ];

  /// Whether a takhreej line exists.
  bool get hasSource => reference != null && reference!.trim().isNotEmpty;

  /// Whether the user wrote this item.
  bool get isOwn => collection == FortressCollection.own;

  /// Whether a bundled collection gives no reference for this item.
  ///
  /// The interface says so, so the gap does not look like an error.
  bool get lacksReference =>
      !hasSource && !isOwn && collection != FortressCollection.hisn;

  /// The reference with its grading, or a line that says there is none.
  String? sourceText(AppLocalizations l10n) {
    if (lacksReference) return l10n.fortressNoReference;
    if (!hasSource) return null;
    final grading = this.grading;
    return grading == null || grading.trim().isEmpty
        ? source
        // Isolated, so an English label stays in order beside Arabic.
        : '$source\n\u2068${l10n.fortressGrading(grading.trim())}\u2069';
  }

  /// Whether the user added a note.
  bool get hasNote => note != null && note!.trim().isNotEmpty;

  /// Virtue, on-demand study, or both.
  bool get hasInsights => hasVirtue || hasStudyContent;

  /// First Quranic range, if any (legacy helper for simple layouts).
  HisnVerseRange? get primaryQuranRange {
    for (final line in lines) {
      if (line is HisnQuranLine && line.ranges.isNotEmpty) {
        return line.ranges.first;
      }
    }
    return null;
  }
}
