import 'dart:math' as math;

import 'package:forui/forui.dart';
import 'package:hisn_elmoslem/hisn_elmoslem.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/loading_bones.dart';
import 'package:tawaq/core/widgets/scroll_edge_fade.dart';
import 'package:tawaq/core/widgets/segmented_choice.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/fortress_dua_item.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_text_spans.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/study/fortress_commentary_text.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/theme.dart';

enum FortressDetailKind {
  note,
  virtue,
  source,
  benefit,
  sharh,
  hadith;

  String label(AppLocalizations l10n) => switch (this) {
    note => l10n.fortressOwnNoteField,
    virtue => l10n.fortressVirtue,
    source => l10n.fortressSourceReference,
    benefit => l10n.fortressBenefit,
    sharh => l10n.fortressSharh,
    hadith => l10n.fortressRelatedHadith,
  };

  static List<FortressDetailKind> available(FortressDuaItem dua) => [
    if (dua.hasNote) note,
    if (dua.hasDistinctVirtue) virtue,
    if (dua.hasSource || dua.lacksReference) source,
    if (dua.hasBenefit) benefit,
    if (dua.hasSharh) sharh,
    if (dua.hasHadith) hadith,
  ];
}

final fortressStudyCommentaryProvider = FutureProvider.autoDispose
    .family<HisnCommentary?, int>((ref, id) async {
      final repository = await ref.watch(fortressRepositoryProvider.future);
      return repository.loadCommentaryForContent(id);
    });

/// A bounded, tabbed reader shared by docked sheets and browse details.
class FortressStudyPanel extends ConsumerWidget {
  const FortressStudyPanel({
    required this.dua,
    required this.kind,
    required this.onKindChanged,
    required this.onClose,
    required this.bucket,
    this.onExpand,
    this.expanded = false,
    this.beside = false,
    this.position,
    this.onNext,
    this.onPrevious,
    super.key,
  });

  final FortressDuaItem dua;
  final FortressDetailKind kind;
  final ValueChanged<FortressDetailKind> onKindChanged;
  final VoidCallback onClose;
  final VoidCallback? onExpand;
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;
  final PageStorageBucket bucket;
  final bool expanded;

  /// Whether the reading it belongs to stands next to it.
  final bool beside;

  /// Which dhikr of the chapter this is, shown while the reading is covered.
  final String? position;

  /// Narrowest panel that keeps the parts of every one of [duas] in one row,
  /// beside its two buttons. A single part has no tab bar.
  static double minimumWidth(
    BuildContext context,
    Iterable<FortressDuaItem> duas,
  ) {
    final rows = <String, List<String>>{};
    for (final dua in duas) {
      final labels = [
        for (final kind in FortressDetailKind.available(dua))
          kind.label(context.l10n),
      ];
      if (labels.length > 1) rows[labels.join('|')] = labels;
    }
    return rows.values.fold(
      0,
      (widest, labels) => math.max(
        widest,
        SegmentedChoice.oneRowWidth(context, labels) + AppSpacing.lg * 2 + 88,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final kinds = FortressDetailKind.available(dua);
    final selected = kinds.contains(kind) ? kind : kinds.first;
    final parts = kinds.length == 1
        ? Text(
            selected.label(l10n),
            style: theme.typography.body.md.copyWith(
              fontWeight: FontWeight.w600,
            ),
          )
        : SegmentedChoice<FortressDetailKind>(
            value: selected,
            onChange: onKindChanged,
            options: [
              for (final kind in kinds)
                SegmentedOption(value: kind, label: kind.label(l10n)),
            ],
          );
    Widget body(String? text) {
      if (text == null || text.trim().isEmpty) {
        return ErrorStatePanel(
          message: l10n.fortressShareDetailsFailed,
          retryLabel: l10n.fortressRetry,
          onRetry: () =>
              ref.invalidate(fortressStudyCommentaryProvider(dua.contentId)),
        );
      }
      return Directionality(
        textDirection: dhikrDirection(text),
        child: PageStorage(
          bucket: bucket,
          child: _DetailScrollBody(
            key: ValueKey((dua.contentId, selected)),
            storageKey: PageStorageKey((dua.contentId, selected)),
            text: text,
            source: selected == FortressDetailKind.source,
          ),
        ),
      );
    }

    final content = switch (selected) {
      FortressDetailKind.note => body(dua.note),
      FortressDetailKind.virtue => body(dua.virtue),
      FortressDetailKind.source => body(dua.sourceText(l10n)),
      _ =>
        dua.commentary != null
            ? body(_field(dua.commentary!, selected))
            : ref
                  .watch(fortressStudyCommentaryProvider(dua.contentId))
                  .when(
                    data: (commentary) => body(
                      commentary == null ? null : _field(commentary, selected),
                    ),
                    loading: () => const Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: LoadingLines(count: 6),
                    ),
                    error: (_, _) => ErrorStatePanel(
                      message: l10n.fortressLoadError,
                      retryLabel: l10n.fortressRetry,
                      onRetry: () => ref.invalidate(
                        fortressStudyCommentaryProvider(dua.contentId),
                      ),
                    ),
                  ),
    };

    return DefaultTextStyle(
      style: theme.typography.body.md,
      child: ColoredBox(
        color: theme.colors.background,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: Row(
                spacing: AppSpacing.xs,
                children: [
                  Expanded(
                    // Beside the reading, its name is already in view.
                    child: beside
                        ? parts
                        : Row(
                            spacing: AppSpacing.md,
                            children: [
                              Flexible(
                                child: Text(
                                  dua.category,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.body.lg.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (position case final position?)
                                Text(
                                  localizedDigits(l10n, position),
                                  textDirection: TextDirection.ltr,
                                  style: theme.typography.body.sm.copyWith(
                                    color: theme.colors.mutedForeground,
                                  ),
                                ),
                            ],
                          ),
                  ),
                  if (onPrevious != null)
                    FButton.icon(
                      variant: .ghost,
                      onPress: onPrevious,
                      semanticsLabel: l10n.fortressPrevious,
                      child: const Icon(FLucideIcons.chevronLeft),
                    ),
                  if (onNext != null)
                    FButton.icon(
                      variant: .ghost,
                      onPress: onNext,
                      semanticsLabel: l10n.next,
                      child: const Icon(FLucideIcons.chevronRight),
                    ),
                  if (onExpand != null)
                    FButton.icon(
                      variant: .ghost,
                      onPress: onExpand,
                      semanticsLabel: expanded
                          ? l10n.fortressRestoreDetails
                          : l10n.fortressExpandDetails,
                      child: Icon(
                        expanded
                            ? FLucideIcons.minimize2
                            : FLucideIcons.maximize2,
                      ),
                    ),
                  FButton.icon(
                    variant: .ghost,
                    onPress: onClose,
                    semanticsLabel: l10n.close,
                    child: const Icon(FLucideIcons.x),
                  ),
                ],
              ),
            ),
            if (!beside)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: parts,
              ),
            Divider(height: 1, color: theme.colors.border),
            Expanded(child: content),
          ],
        ),
      ),
    );
  }

  String _field(HisnCommentary commentary, FortressDetailKind kind) =>
      switch (kind) {
        FortressDetailKind.sharh => commentary.sharh,
        FortressDetailKind.hadith => commentary.hadith,
        FortressDetailKind.benefit => commentary.benefit,
        _ => '',
      };
}

class _DetailScrollBody extends StatefulWidget {
  const _DetailScrollBody({
    required this.storageKey,
    required this.text,
    required this.source,
    super.key,
  });
  final PageStorageKey<(int, FortressDetailKind)> storageKey;
  final String text;
  final bool source;

  @override
  State<_DetailScrollBody> createState() => _DetailScrollBodyState();
}

class _DetailScrollBodyState extends State<_DetailScrollBody> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _scroll,
    child: ScrollEdgeFade(
      child: SingleChildScrollView(
        key: widget.storageKey,
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
        child: DesktopSelectionArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Commentary joins its line breaks into prose. A reference keeps
              // them, so the grading stays on its own line.
              for (final part
                  in widget.source ? widget.text.split('\n') : [widget.text])
                FortressCommentaryText(
                  text: part,
                  baseStyle: context.theme.typography.body.md.copyWith(
                    fontSize: widget.source ? 16 : 18,
                    height: 1.8,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
