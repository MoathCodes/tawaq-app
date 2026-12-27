import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/utils/format_byte_size.dart';
import 'package:tawaq/core/utils/reveal_folder.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/widgets/flush_switch.dart';
import 'package:tawaq/core/widgets/settings_rows.dart';
import 'package:tawaq/feature/quran/data/sources/recitation_cache.dart';
import 'package:tawaq/feature/quran/domain/services/ayah_reference_logic.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/surah_name_text.dart';
import 'package:tawaq/theme/theme.dart';

Future<void> showOfflineFilesDialog(BuildContext context) => showFDialog<void>(
  context: context,
  useRootNavigator: true,
  builder: (context, style, animation) => const _OfflineFilesDialog(),
);

class _OfflineFilesDialog extends HookConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.theme.colors;
    final selected = useState<Set<String>>({});
    final deleting = useState(false);
    final offline = ref.watch(recitationOfflineStoreProvider);
    final files = offline.value?.files ?? const <CachedRecitation>[];
    final totalBytes = offline.value?.totalBytes ?? 0;
    final reciters = ref.watch(recitersProvider).value ?? const [];
    final fileSetKey = files.map((file) => file.file.path).join('|');
    final reciterSetKey = reciters
        .map((reciter) => '${reciter.id}:${reciter.name}')
        .join('|');
    useEffect(() {
      // External scans/catalog refreshes start a new management session. A
      // deletion keeps its failed files selected for retry by holding this
      // reset while the operation is running.
      if (!deleting.value) selected.value = {};
      return null;
    }, [fileSetKey, reciterSetKey]);
    final mushaf = ref.read(quranMushafControllerProvider);
    final future = useMemoized(
      () =>
          Future.wait([for (final file in files) mushaf.getSurah(file.surah)]),
      [for (final file in files) file.file.path],
    );
    final metadata = useFuture(future);
    final autoSave =
        ref.watch(
          recitationSettingsProvider.select(
            (state) => state.value?.autoSaveRecitations,
          ),
        ) ??
        true;

    String reciterName(CachedRecitation file) =>
        reciters
            .where((reciter) => reciter.id == file.reciterId)
            .map((reciter) => reciter.name)
            .firstOrNull ??
        l10n.quranSelectReciter;
    String riwayah(CachedRecitation file) {
      final reciter = reciters.where((r) => r.id == file.reciterId).firstOrNull;
      return reciter?.moshaf
              .where((moshaf) => moshaf.id == file.moshafId)
              .map((moshaf) => moshaf.name)
              .firstOrNull ??
          '';
    }

    final names = <String, String>{};
    if (metadata.hasData) {
      for (var i = 0; i < files.length; i++) {
        names[files[i].file.path] = AyahReferenceLogic.surahName(
          metadata.data![i],
          files[i].surah,
          preferArabic: Localizations.localeOf(context).languageCode == 'ar',
          fallbackName: '',
        );
      }
    }
    final ordered = [...files]
      ..sort((a, b) {
        final name = (names[a.file.path] ?? '').compareTo(
          names[b.file.path] ?? '',
        );
        if (name != 0) return name;
        final reciter = reciterName(a).compareTo(reciterName(b));
        return reciter != 0 ? reciter : riwayah(a).compareTo(riwayah(b));
      });
    final targets = files
        .where((f) => selected.value.contains(f.file.path))
        .toList();

    Future<void> deleteFiles(List<CachedRecitation> targets) async {
      if (targets.isEmpty || deleting.value) return;
      final playing = ref.read(recitationControllerProvider);
      final affectsPlayback = targets.any(
        (f) =>
            playing.reciter?.id == f.reciterId &&
            playing.moshaf?.id == f.moshafId &&
            playing.surah == f.surah &&
            !playing.userStopped,
      );
      final confirmed = await _confirm(context, targets, affectsPlayback);
      if (!confirmed || !context.mounted) return;
      deleting.value = true;
      if (affectsPlayback) {
        await ref
            .read(recitationControllerProvider.notifier)
            .stopAndReleaseForOfflineDeletion();
      }
      final outcome = await ref
          .read(recitationOfflineStoreProvider.notifier)
          .deleteFiles(targets.map((f) => f.file.path));
      selected.value = {...selected.value}..removeAll(outcome.deletedPaths);
      deleting.value = false;
      if (outcome.hasFailures && context.mounted) {
        showFToast(
          context: context,
          variant: .destructive,
          icon: const Icon(FLucideIcons.triangleAlert),
          title: Text(
            l10n.quranRecitationOfflineDeleteFailed(outcome.failedPaths.length),
          ),
        );
      }
    }

    final theme = context.theme;
    final muted = theme.typography.body.xs.copyWith(
      color: colors.mutedForeground,
    );
    final loading =
        offline.isLoading || metadata.connectionState != ConnectionState.done;
    final divider = Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      color: theme.surfaces.hairline,
    );

    return TawaqDialogShell(
      title: l10n.quranRecitationOfflineFiles,
      width: 760,
      maxHeight: 700,
      scrollableBody: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FlushSwitch(
            label: Text(
              l10n.quranRecitationOfflineAutoSave,
              style: theme.typography.body.md.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            description: Text(
              l10n.quranRecitationOfflineAutoSaveHint,
              style: theme.typography.body.sm.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            value: autoSave,
            onChange: (value) => ref
                .read(recitationSettingsProvider.notifier)
                .setAutoSaveRecitations(value: value),
          ),
          divider,
          SettingsRow(
            title: l10n.quranRecitationOfflineStorage,
            subtitle: localizedDigits(
              l10n,
              '${l10n.quranRecitationOfflineFileCount(files.length)} · ${formatByteSize(l10n, totalBytes)}',
            ),
            shrinkControl: true,
            control: FButton(
              variant: .outline,
              size: .sm,
              mainAxisSize: MainAxisSize.min,
              prefix: const Icon(FLucideIcons.folderOpen, size: 16),
              onPress: deleting.value
                  ? null
                  : () => unawaited(_reveal(context, ref)),
              child: Text(l10n.quranRecitationOfflineOpenFolder),
            ),
          ),
          divider,
          if (loading)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: FCircularProgress()),
            )
          else if (files.isEmpty)
            Text(
              l10n.quranRecitationOfflineEmpty,
              style: theme.typography.body.sm.copyWith(
                color: colors.mutedForeground,
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 560;
                return Column(
                  children: [
                    SizedBox(
                      height: 40,
                      child: Row(
                        children: [
                          SizedBox(
                            width: _selectWidth,
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: FCheckbox(
                                value: targets.length == files.length,
                                enabled: !deleting.value,
                                semanticsLabel:
                                    l10n.quranRecitationOfflineSelectAll,
                                onChange: (value) => selected.value = {
                                  if (value)
                                    for (final file in files) file.file.path,
                                },
                              ),
                            ),
                          ),
                          if (targets.isNotEmpty) ...[
                            Expanded(
                              child: Text(
                                localizedDigits(
                                  l10n,
                                  l10n.quranRecitationOfflineSelected(
                                    targets.length,
                                  ),
                                ),
                                style: theme.typography.body.sm.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            FButton(
                              variant: .destructive,
                              size: .sm,
                              mainAxisSize: MainAxisSize.min,
                              onPress: deleting.value
                                  ? null
                                  : () => unawaited(deleteFiles(targets)),
                              child: Text(
                                l10n.quranRecitationOfflineDeleteSelected,
                              ),
                            ),
                          ] else if (wide) ...[
                            for (final (index, label) in [
                              l10n.quranRecitationOfflineSurah,
                              l10n.quranRecitationOfflineReciter,
                              l10n.quranRecitationOfflineRiwayah,
                              l10n.quranRecitationOfflineSize,
                            ].indexed)
                              Expanded(
                                flex: _columnFlex[index],
                                child: Text(label, style: muted),
                              ),
                            const SizedBox(width: _deleteWidth),
                          ] else
                            Expanded(
                              child: Text(
                                l10n.quranRecitationOfflineSelectAll,
                                style: muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    for (final file in ordered)
                      _row(
                        context,
                        file,
                        wide,
                        selected.value.contains(file.file.path),
                        !deleting.value,
                        reciterName(file),
                        riwayah(file),
                        names[file.file.path] ?? '',
                        (value) => selected.value = value
                            ? {...selected.value, file.file.path}
                            : ({...selected.value}..remove(file.file.path)),
                        () => unawaited(deleteFiles([file])),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  static const _selectWidth = 32.0;
  static const _deleteWidth = 40.0;

  /// Share of the row for surah, reciter, riwayah and size.
  static const _columnFlex = [3, 4, 6, 2];

  Widget _row(
    BuildContext context,
    CachedRecitation file,
    bool wide,
    bool selected,
    bool enabled,
    String reciter,
    String riwayah,
    String surah,
    ValueChanged<bool> onSelected,
    VoidCallback onDelete,
  ) {
    final theme = context.theme;
    final l10n = context.l10n;
    final text = theme.typography.body.sm;
    final muted = theme.typography.body.xs.copyWith(
      color: theme.colors.mutedForeground,
    );
    final size = formatByteSize(l10n, file.sizeBytes);
    final surahName = Text(
      surah,
      style: textStyleForSurahName(
        surah,
        text.copyWith(fontWeight: FontWeight.w600),
      ),
    );
    final delete = AppTooltip(
      tipBuilder: (context, controller) =>
          Text(l10n.quranRecitationOfflineDelete),
      child: FButton.icon(
        semanticsLabel: l10n.quranRecitationOfflineDelete,
        variant: .ghost,
        size: .sm,
        onPress: enabled ? onDelete : null,
        child: const Icon(FLucideIcons.trash2, size: 16),
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: theme.surfaces.hairline)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: _selectWidth,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FCheckbox(
                value: selected,
                enabled: enabled,
                semanticsLabel: '$reciter $surah',
                onChange: onSelected,
              ),
            ),
          ),
          if (wide) ...[
            Expanded(flex: _columnFlex[0], child: surahName),
            Expanded(
              flex: _columnFlex[1],
              child: Text(reciter, style: text),
            ),
            Expanded(
              flex: _columnFlex[2],
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
                child: Text(riwayah, style: muted),
              ),
            ),
            Expanded(
              flex: _columnFlex[3],
              child: Text(size, style: text),
            ),
          ] else
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  surahName,
                  Text('$reciter · $riwayah · $size', style: muted),
                ],
              ),
            ),
          SizedBox(
            width: _deleteWidth,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: delete,
            ),
          ),
        ],
      ),
    );
  }

  static Future<bool> _confirm(
    BuildContext context,
    List<CachedRecitation> files,
    bool stopsPlayback,
  ) async {
    final confirmed = await showFDialog<bool>(
      context: context,
      builder: (dialogContext, style, animation) => FDialog(
        style: style,
        animation: animation,
        builder: (context, dialogStyle) => ForuiDialogLayout(
          style: dialogStyle,
          title: Text(context.l10n.quranRecitationOfflineDeleteTitle),
          body: Text(
            localizedDigits(
              context.l10n,
              '${context.l10n.quranRecitationOfflineDeleteConfirm(files.length, formatByteSize(context.l10n, files.fold(0, (sum, file) => sum + file.sizeBytes)))}${stopsPlayback ? ' ${context.l10n.quranRecitationOfflinePlaybackStops}' : ''}',
            ),
          ),
          actions: [
            FButton(
              variant: .secondary,
              onPress: () => Navigator.of(dialogContext).pop(false),
              child: Text(context.l10n.cancel),
            ),
            FButton(
              variant: .destructive,
              onPress: () => Navigator.of(dialogContext).pop(true),
              child: Text(context.l10n.quranRecitationOfflineDelete),
            ),
          ],
        ),
      ),
    );
    return confirmed == true;
  }

  static Future<void> _reveal(BuildContext context, WidgetRef ref) async {
    final opened = await revealFolderInFileManager(
      (await ref.read(recitationCacheProvider).audioDirectory()).path,
    );
    if (!opened && context.mounted) {
      showFToast(
        context: context,
        variant: .destructive,
        icon: const Icon(FLucideIcons.triangleAlert),
        title: Text(context.l10n.openFolderFailed),
      );
    }
  }
}
