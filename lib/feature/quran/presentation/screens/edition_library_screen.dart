import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/centered_viewport_shell.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/format_byte_size.dart';
import 'package:tawaq/core/widgets/custom_cards.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/page_keys.dart';
import 'package:tawaq/core/widgets/text_menu.dart';
import 'package:tawaq/feature/quran/data/editions/edition_downloader.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_editions.dart';
import 'package:tawaq/feature/quran/presentation/providers/edition_library_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/editions/edition_download_control.dart';
import 'package:tawaq/feature/quran/presentation/widgets/editions/edition_labels.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/edition_select.dart';
import 'package:tawaq/theme/theme.dart';

/// Lists every tafsir and translation, to choose, download, update or delete.
class EditionLibraryScreen extends HookConsumerWidget {
  /// Creates the library, open on [kind].
  const new({required this.kind, required this.onBack, super.key});

  final QuranEditionKind kind;
  final VoidCallback onBack;

  static const double _contentWidth = 800;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final shown = useState(kind);
    final query = useState('');
    final checking = useState(false);
    final isTafsir = shown.value == .tafsir;
    final library =
        ref.watch(editionLibraryProvider).value ?? const EditionLibraryState();
    final settings = ref.watch(quranScreenSettingsProvider).value;
    final selected = isTafsir
        ? settings?.selectedTafsir ?? kDefaultTafsir
        : settings?.selectedTranslation ?? kDefaultTranslation;

    final sections = _sections(
      context,
      isTafsir ? QuranEditions.tafsirs : QuranEditions.translations,
      query.value,
      library,
    );
    final rows = [
      for (final MapEntry(:key, :value) in sections.entries) ...[
        _SectionHeading(key),
        for (final edition in value)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _EditionRow(
              key: ValueKey(edition.id),
              edition: edition,
              library: library,
              selected: edition == selected,
            ),
          ),
      ],
    ];

    Future<void> check() async {
      checking.value = true;
      try {
        await ref.read(editionLibraryProvider.notifier).checkForUpdates();
        if (!context.mounted) return;
        final found = ref.read(editionLibraryProvider).value?.updates.length;
        showFToast(
          context: context,
          title: Text(l10n.editionUpdatesFound(found ?? 0)),
        );
      } on EditionDownloadException catch (error) {
        if (!context.mounted) return;
        showFToast(
          context: context,
          variant: .destructive,
          title: Text(l10n.editionFailure(error.failure)),
        );
      } finally {
        if (context.mounted) checking.value = false;
      }
    }

    return PageKeys(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): onBack},
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: CenteredViewportShell(
          maxContentWidth: _contentWidth,
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              Row(
                spacing: AppSpacing.sm,
                children: [
                  FButton.icon(
                    variant: .ghost,
                    onPress: onBack,
                    child: Icon(
                      // Mirrors itself in right-to-left layouts.
                      FLucideIcons.arrowLeft,
                      semanticLabel: l10n.back,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      l10n.editionLibraryTitle,
                      style: context.theme.typography.body.xl.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  FButton(
                    size: .sm,
                    variant: .ghost,
                    mainAxisSize: .min,
                    prefix: checking.value
                        ? const FCircularProgress()
                        : const Icon(FLucideIcons.refreshCw),
                    onPress: checking.value ? null : () => unawaited(check()),
                    child: Text(l10n.editionCheckUpdates),
                  ),
                ],
              ),
              FTabs(
                control: .lifted(
                  index: isTafsir ? 0 : 1,
                  onChange: (index) =>
                      shown.value = index == 0 ? .tafsir : .translation,
                ),
                children: [
                  FTabEntry(
                    label: Text(l10n.editionTafsirsTab),
                    child: const SizedBox.shrink(),
                  ),
                  FTabEntry(
                    label: Text(l10n.editionTranslationsTab),
                    child: const SizedBox.shrink(),
                  ),
                ],
              ),
              FTextField(
                contextMenuBuilder: TextMenu.field,
                control: .managed(
                  onChange: (value) => query.value = value.text,
                ),
                hint: isTafsir
                    ? l10n.editionSearchTafsirs
                    : l10n.editionSearchTranslations,
                prefixBuilder: (_, _, _) => const Padding(
                  padding: EdgeInsetsDirectional.only(start: AppSpacing.md),
                  child: Icon(FLucideIcons.search, size: 16),
                ),
                clearable: (value) => value.text.isNotEmpty,
              ),
            ],
          ),
          body: rows.isEmpty
              ? EmptyStatePanel(
                  icon: FLucideIcons.searchX,
                  title: l10n.editionNoMatches,
                )
              : ListView.builder(
                  key: PageStorageKey(shown.value),
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  itemCount: rows.length,
                  // The list spans the window so its margins scroll too.
                  itemBuilder: (_, index) => Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _contentWidth,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: rows[index],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  /// Tafsirs by category in catalogue order. Translations by language, after
  /// the ones that can be read now.
  static Map<String, List<QuranEdition>> _sections(
    BuildContext context,
    List<QuranEdition> editions,
    String query,
    EditionLibraryState library,
  ) {
    final l10n = context.l10n;
    final isArabic = context.isArabic;
    final here = <QuranEdition>[];
    final sections = <String, List<QuranEdition>>{};
    for (final edition in editions) {
      if (!editionMatches(edition, query)) continue;
      if (edition.kind == .translation && library.isAvailable(edition)) {
        here.add(edition);
        continue;
      }
      final category = edition.category;
      final heading = category == null
          ? edition.language(isArabic: isArabic)
          : l10n.tafsirCategory(category);
      sections.putIfAbsent(heading, () => []).add(edition);
    }
    if (editions.firstOrNull?.kind != .translation) return sections;
    final languages = sections.keys.toList()..sort();
    return {
      if (here.isNotEmpty) l10n.editionOnThisComputer: here,
      for (final language in languages) language: sections[language]!,
    };
  }
}

class _SectionHeading extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.sm),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: context.theme.typography.body.sm.copyWith(
          fontWeight: FontWeight.w600,
          color: context.theme.colors.mutedForeground,
        ),
      ),
    ),
  );
}

class _EditionRow extends ConsumerWidget {
  const new({
    required this.edition,
    required this.library,
    required this.selected,
    super.key,
  });

  final QuranEdition edition;
  final EditionLibraryState library;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;
    final isArabic = context.isArabic;
    final muted = theme.typography.body.xs.copyWith(
      color: theme.colors.mutedForeground,
    );
    final installed = library.installed[edition.id];
    final available = library.isAvailable(edition);
    final version = edition.publisher == .quranEnc && available
        ? ref.watch(editionVersionProvider(edition)).value
        : null;
    final details = [
      // Its heading says where it is, so the row has to say the language.
      if (edition.kind == .translation && available)
        edition.language(isArabic: isArabic),
      ?l10n.editionAuthor(edition),
      l10n.editionPublisher(edition.publisher),
      if (version != null) l10n.editionVersion(version),
      // What a download costs, or what deleting it gives back.
      if (!edition.isBundled || installed != null)
        formatByteSize(l10n, installed?.bytes ?? edition.bytes),
    ].join(' · ');

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        Text(
          edition.label(isArabic: isArabic),
          style: theme.typography.body.sm.copyWith(fontWeight: FontWeight.w600),
        ),
        Text(details, style: muted),
        if (edition.credit(isArabic: isArabic) case final credit?)
          Text(credit, style: muted),
        if (library.transfers[edition.id] case EditionTransferFailed(
          :final failure,
        ))
          EditionFailureText(failure),
        if (library.withdrawn.contains(edition.id))
          Text(
            l10n.editionWithdrawnNote,
            style: muted.copyWith(color: theme.colors.error),
          ),
      ],
    );
    final actions = _actions(context, ref, installed: installed != null);

    return StaticCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth < 480
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [text, actions],
              )
            : Row(
                spacing: AppSpacing.md,
                children: [
                  Expanded(child: text),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth / 2,
                    ),
                    child: actions,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _actions(
    BuildContext context,
    WidgetRef ref, {
    required bool installed,
  }) {
    final l10n = context.l10n;
    final available = library.isAvailable(edition);
    final updatable =
        library.updates.containsKey(edition.id) ||
        (available && library.transfers.containsKey(edition.id));
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (!available)
          EditionDownloadControl(edition: edition, showFailure: false)
        else if (updatable)
          EditionDownloadControl(
            edition: edition,
            label: l10n.editionUpdate,
            showFailure: false,
          ),
        if (available)
          if (selected)
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.xs,
              children: [
                Icon(
                  FLucideIcons.check,
                  size: 16,
                  color: context.theme.colors.primary,
                ),
                Text(
                  l10n.editionInUse,
                  style: context.theme.typography.body.sm.copyWith(
                    color: context.theme.colors.primary,
                  ),
                ),
              ],
            )
          else
            FButton(
              size: .sm,
              variant: .outline,
              mainAxisSize: .min,
              onPress: () => _select(ref, edition),
              child: Text(l10n.editionUse),
            ),
        if (installed)
          FButton.icon(
            size: .sm,
            variant: .ghost,
            onPress: () => unawaited(_delete(context, ref)),
            child: Icon(FLucideIcons.trash2, semanticLabel: l10n.editionDelete),
          ),
      ],
    );
  }

  static void _select(WidgetRef ref, QuranEdition edition) {
    final settings = ref.read(quranScreenSettingsProvider.notifier);
    if (edition.kind == .tafsir) {
      settings.setSelectedTafsir(edition);
    } else {
      settings.setSelectedTranslation(edition);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final name = edition.label(isArabic: context.isArabic);
    final confirmed = await showFDialog<bool>(
      context: context,
      // Above the whole window, so Escape reaches it.
      useRootNavigator: true,
      builder: (dialogContext, style, animation) => FDialog(
        style: style,
        animation: animation,
        builder: (_, dialogStyle) => ForuiDialogLayout(
          style: dialogStyle,
          title: Text(l10n.editionDelete),
          body: Text(
            edition.isBundled
                ? l10n.editionDeleteUpdateConfirm(name)
                : l10n.editionDeleteConfirm(name),
          ),
          actions: [
            FButton(
              variant: .secondary,
              onPress: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FButton(
              variant: .destructive,
              onPress: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.editionDelete),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;
    // Deleting the text on screen would leave the study panel empty.
    if (selected && !edition.isBundled) {
      _select(ref, QuranEditions.defaultOf(edition.kind));
    }
    try {
      await ref.read(editionLibraryProvider.notifier).remove(edition);
    } on Object {
      if (!context.mounted) return;
      showFToast(
        context: context,
        variant: .destructive,
        title: Text(l10n.editionDeleteFailed),
      );
    }
  }
}
