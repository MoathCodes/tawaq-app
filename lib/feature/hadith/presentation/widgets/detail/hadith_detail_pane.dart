import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:dorar_hadith/dorar_hadith.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/app_card.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/page_header.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_reader_frame.dart';
import 'package:tawaq/feature/hadith/presentation/provider/hadith_provider.dart';
import 'package:tawaq/feature/hadith/presentation/models/hadith_failure_message.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_sharh_text.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/detail/hadith_source_dialogs.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_meta_field.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_source_ruling.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_result_card.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/hadith_actions.dart';
import 'package:tawaq/theme/theme.dart';

/// Full reader with a persistent action row and one source-aware content scroll.
class HadithSelectedDetailsPane extends HookConsumerWidget {
  const HadithSelectedDetailsPane({
    required this.hadith,
    this.onClose,
    super.key,
  });
  final VoidCallback? onClose;
  final DetailedHadith hadith;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.read(hadithSessionControllerProvider.notifier);
    final entry = ref.read(hadithSessionControllerProvider).reader;
    final selectedSection = useState(entry?.section);
    useEffect(() {
      selectedSection.value = entry?.section;
      return null;
    }, [hadith.recordKey]);
    var sectionReady = true;
    Widget load<T>({
      required AsyncValue<T> value,
      required VoidCallback onRetry,
      required Widget Function(T) dataBuilder,
    }) {
      sectionReady = !value.isLoading;
      return HadithAsyncDetailsSection<T>(
        value: value,
        onRetry: onRetry,
        dataBuilder: dataBuilder,
      );
    }

    // Old saved records may contain an unusable remote identifier. Keep their
    // sourced content readable without constructing an invalid endpoint.
    final id = hadith.recordId;
    final explanationId = hadith.explanationId;
    void retry(VoidCallback action) {
      controller.retryInitialization();
      action();
    }

    Widget related(DetailedHadith record) => HadithResultCard(
      hadith: record,
      isSelected: false,
      onSelect: () => controller.pushReader(record),
    );
    // Dorar heads some groups with the hadith they were gathered for. It is
    // worth a card only when it is not the open one.
    List<Widget> groupSource(DetailedHadith? source) => [
      if (source != null && !source.hasSameContentAs(hadith)) ...[
        PageHeader.section(title: l10n.hadithRelatedSource),
        related(source),
      ],
    ];
    final sections = <({String id, String label, Widget Function() build})>[
      if (explanationId != null)
        (
          id: 'explanation',
          label: l10n.hadithSharh,
          build: () => load<Sharh>(
            value: ref.watch(hadithSharhProvider(explanationId)),
            onRetry: () =>
                retry(() => ref.invalidate(hadithSharhProvider(explanationId))),
            dataBuilder: (value) => HadithSharhContent(
              sharh: value,
              origin: hadith.explanationReference,
              selectedHadith: hadith,
            ),
          ),
        ),
      if (hasSourceValue(hadith.takhrij))
        (
          id: 'takhrij',
          label: l10n.hadithTakhrij,
          build: () => SizedBox(
            // Full width, so a short text starts at the right like a long one.
            width: double.infinity,
            child: Text(
              hadith.takhrij!,
              textDirection: TextDirection.rtl,
              style: context.theme.typography.body.md.copyWith(height: 1.8),
            ),
          ),
        ),
      if (id != null && hadith.asbabAvailability == Availability.advertised)
        (
          id: 'asbab',
          label: l10n.hadithAsbab,
          build: () => load<ApiResponse<AsbabResult>>(
            value: ref.watch(hadithAsbabProvider(id)),
            onRetry: () => retry(() => ref.invalidate(hadithAsbabProvider(id))),
            dataBuilder: (response) => response.data.narrations.isEmpty
                ? const HadithSectionPlaceholder()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.lg,
                    children: [
                      ...groupSource(response.data.source),
                      for (final narration in response.data.narrations) ...[
                        if (narration.rawLabel.isNotEmpty)
                          Text(narration.rawLabel),
                        // The card holds the text; the document adds to it
                        // only when Dorar wrote more.
                        if (narration.document.sourceText.trim() !=
                            narration.hadith.hadith.trim())
                          HadithSharhText(
                            document: narration.document,
                            text: narration.document.sourceText,
                          ),
                        related(narration.hadith),
                      ],
                    ],
                  ),
          ),
        ),
      if (id != null && hadith.offersUsul)
        (
          id: 'usul',
          label: l10n.hadithUsulHadith,
          build: () => load<ApiResponse<UsulHadith>>(
            value: ref.watch(hadithUsulProvider(id)),
            onRetry: () => retry(() => ref.invalidate(hadithUsulProvider(id))),
            dataBuilder: (response) => response.data.sources.isEmpty
                ? const HadithSectionPlaceholder()
                : Column(
                    spacing: AppSpacing.lg,
                    children: [
                      for (final source in response.data.sources)
                        HadithUsulSourceCard(source: source),
                    ],
                  ),
          ),
        ),
      for (final kind in RelatedHadithKind.values)
        if (id != null &&
            (kind == RelatedHadithKind.similar
                ? hadith.hasSimilarHadith
                : hadith.hasAlternateHadithSahih))
          (
            id: kind.name,
            label: kind == RelatedHadithKind.similar
                ? l10n.hadithSimilarHadith
                : l10n.hadithAuthenticAlternative,
            build: () => load<ApiResponse<RelatedHadithResult>>(
              value: ref.watch(hadithRelatedProvider(id, kind)),
              onRetry: () =>
                  retry(() => ref.invalidate(hadithRelatedProvider(id, kind))),
              dataBuilder: (response) => response.data.related.isEmpty
                  ? const HadithSectionPlaceholder()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.lg,
                      children: [
                        ...groupSource(response.data.source),
                        for (final record in response.data.related)
                          related(record),
                      ],
                    ),
            ),
          ),
    ];
    final index = sections.indexWhere((s) => s.id == selectedSection.value);
    final firstMeaningful = sections.indexWhere(
      (s) =>
          s.id == 'explanation' ||
          s.id == 'takhrij' ||
          (s.id == 'asbab' &&
              hadith.asbabAvailability == Availability.advertised) ||
          (s.id == 'usul' && hadith.offersUsul) ||
          s.id == RelatedHadithKind.similar.name ||
          s.id == RelatedHadithKind.alternate.name,
    );
    final active = index < 0
        ? (firstMeaningful < 0 ? 0 : firstMeaningful)
        : index;
    final sectionBody = sections.isEmpty ? null : sections[active].build();
    return HadithReaderFrame(
      scrollKey: hadith.recordKey,
      onClose: onClose,
      ready: sectionReady,
      actions: HadithRecordActions(hadith: hadith, inReader: true),
      children: [
        if (hadith.rulings.isNotEmpty) HadithRulingList(hadith),
        ScopedSelectableText(
          hadith.hadith,
          textDirection: TextDirection.rtl,
          style: hadithReaderTextStyle(context),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HadithMetaField(
              label: l10n.hadithNarrator,
              value: hadith.rawi,
              layout: HadithMetaFieldLayout.row,
            ),
            HadithMetaField(
              label: l10n.hadithMuhaddith,
              layout: HadithMetaFieldLayout.row,
              value: hadith.mohdith,
              onPress: switch (hadith.mohdithId) {
                final id? when id.isNotEmpty => () => showHadithScholarDialog(
                  context,
                  id: id,
                  name: hadith.mohdith,
                ),
                _ => null,
              },
            ),
            HadithMetaField(
              label: l10n.hadithSource,
              layout: HadithMetaFieldLayout.row,
              value: l10n.hadithSourceCitation(
                hadith.book,
                hadith.numberOrPage,
              ),
              onPress: switch (hadith.bookId) {
                final id? when id.isNotEmpty => () => showHadithBookDialog(
                  context,
                  id: id,
                  name: hadith.book,
                ),
                _ => null,
              },
            ),
          ],
        ),
        if (id == null) Text(l10n.hadithNoRemoteId),
        if (sections.isNotEmpty)
          HadithReaderSections(
            key: ValueKey(
              '${hadith.recordKey}:${sections.map((s) => s.id).join(",")}',
            ),
            labels: [for (final section in sections) section.label],
            active: active,
            body: sectionBody!,
            onChange: (value) {
              selectedSection.value = sections[value].id;
              controller.setReaderPosition(section: sections[value].id);
            },
          ),
      ],
    );
  }
}

class HadithAsyncDetailsSection<T> extends StatelessWidget {
  const new({
    required this.value,
    required this.dataBuilder,
    required this.onRetry,
    this.page = false,
    super.key,
  });

  /// Whether this is all the page has to show, and not one part of it.
  final bool page;
  final VoidCallback onRetry;
  final AsyncValue<T> value;
  final Widget Function(T value) dataBuilder;

  @override
  Widget build(BuildContext context) {
    return switch (value) {
      AsyncLoading() => Padding(
        padding: EdgeInsets.symmetric(
          vertical: page ? AppSpacing.xxxl : AppSpacing.md,
        ),
        child: const Center(child: FCircularProgress.loader()),
      ),
      AsyncError() when page => Center(
        child: ErrorStatePanel(
          message: hadithFailureMessage(value.error, context.l10n),
          retryLabel: context.l10n.retryAction,
          onRetry: onRetry,
        ),
      ),
      AsyncError() => InlineError(
        message: hadithFailureMessage(value.error, context.l10n),
        onRetry: onRetry,
      ),
      AsyncData(:final value) => dataBuilder(value),
    };
  }
}

class HadithUsulSourceCard extends StatelessWidget {
  const new({required this.source, super.key});

  final UsulSource source;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          Text(
            source.source,
            style: theme.typography.body.sm.copyWith(
              color: theme.colors.mutedForeground,
            ),
          ),
          HadithSharhText(document: source.chainContent, text: source.chain),
          HadithSharhText(
            document: source.narrationContent,
            text: source.hadithText,
          ),
        ],
      ),
    );
  }
}

class HadithSectionPlaceholder extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.noDataAvailable,
      style: context.theme.typography.body.md.copyWith(
        color: context.theme.colors.mutedForeground,
      ),
    );
  }
}

/// A prose result opens its explanation without becoming a bookmarkable record.
class HadithProseDetailsPane extends ConsumerWidget {
  const HadithProseDetailsPane({required this.id, this.onClose, super.key});
  final VoidCallback? onClose;
  final SharhId id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(hadithSharhProvider(id));
    return HadithReaderFrame(
      scrollKey: 'prose:${id.value}',
      onClose: onClose,
      ready: !value.isLoading,
      actions: HadithOpenOnDorar(id.webUri),
      children: [
        HadithAsyncDetailsSection<Sharh>(
          value: value,
          onRetry: () {
            ref
                .read(hadithSessionControllerProvider.notifier)
                .retryInitialization();
            ref.invalidate(hadithSharhProvider(id));
          },
          dataBuilder: (sharh) => HadithSharhContent(sharh: sharh),
        ),
      ],
    );
  }
}
