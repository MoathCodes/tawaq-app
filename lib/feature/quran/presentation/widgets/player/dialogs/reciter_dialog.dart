import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/text/arabic_search_normalize.dart';
import 'package:tawaq/core/widgets/app_search_field.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_models.dart';
import 'package:tawaq/feature/quran/domain/models/reciter.dart';
import 'package:tawaq/feature/quran/domain/services/reciter_tags.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/l10n/app_localizations.dart';
import 'package:tawaq/theme/theme.dart';

/// The reciter/riwayah a user picked.
typedef ReciterPick = ({Reciter reciter, Moshaf moshaf});

/// Opens the reciter & riwayah picker.
Future<ReciterPick?> showReciterDialog(
  BuildContext context, {
  RecitationPickIntent intent = RecitationPickIntent.general,
  bool pickOnly = false,
  bool initialTimedFilter = false,
}) => showAppDialog<ReciterPick>(
  context: context,
  builder: (_) => _ReciterDialog(
    intent: intent,
    pickOnly: pickOnly,
    initialTimedFilter: initialTimedFilter,
  ),
);

class _ReciterDialog extends HookConsumerWidget {
  const new({
    required this.intent,
    required this.pickOnly,
    required this.initialTimedFilter,
  });

  final RecitationPickIntent intent;
  final bool pickOnly;
  final bool initialTimedFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;

    final query = useState('');
    final filtersOpen = useState(initialTimedFilter);
    final downloadedFilter = useState(false);
    final timedFilter = useState(initialTimedFilter);
    final styleFilter = useState<Set<RecitationStyle>>(const {});
    final riwayahFilter = useState<Set<String>>(const {});

    final recitersAsync = ref.watch(recitersProvider);
    final reciters = recitersAsync.value ?? const <Reciter>[];
    final settings = ref.watch(recitationSettingsProvider).value;
    final selectedReciterId = settings?.reciterId;
    final selectedMoshafId = settings?.moshafId;

    final cached = ref.watch(
      recitationOfflineStoreProvider.select(
        (state) => state.value?.files ?? const [],
      ),
    );
    final downloadedKeys = useMemoized(
      () => cached.map((c) => (c.reciterId, c.moshafId)).toSet(),
      [cached],
    );

    final riwayahOptions = useMemoized(() {
      final set = <String>{};
      for (final r in reciters) {
        for (final m in r.moshaf) {
          final t = moshafTags(m.name).riwayah;
          if (t != null) set.add(t);
        }
      }
      return set.toList()..sort();
    }, [reciters]);

    final filter = query.value.trim().toLowerCase();
    bool matches(Reciter r) {
      if (filter.isNotEmpty &&
          !r.name.toLowerCase().contains(filter) &&
          !arabicSearchContains(r.name, filter)) {
        return false;
      }
      if (downloadedFilter.value &&
          !r.moshaf.any((m) => downloadedKeys.contains((r.id, m.id)))) {
        return false;
      }
      if (timedFilter.value && !r.hasTiming) {
        return false;
      }
      if (styleFilter.value.isNotEmpty &&
          !r.moshaf.any(
            (m) => styleFilter.value.contains(moshafTags(m.name).style),
          )) {
        return false;
      }
      if (riwayahFilter.value.isNotEmpty &&
          !r.moshaf.any(
            (m) => riwayahFilter.value.contains(moshafTags(m.name).riwayah),
          )) {
        return false;
      }
      return true;
    }

    var filtered = reciters.where(matches).toList();
    if (intent == RecitationPickIntent.ayahLevel) {
      filtered = [
        ...filtered.where((r) => r.hasTiming),
        ...filtered.where((r) => !r.hasTiming),
      ];
    }

    final visibleReciterList = useMemoized(
      () => _visibleReciters(filtered: filtered, intent: intent),
      [filtered, intent],
    );

    final initialFocusId = useMemoized(() {
      if (selectedReciterId == null) return null;
      final selected = visibleReciterList
          .where((r) => r.id == selectedReciterId)
          .firstOrNull;
      if (selected == null) return null;
      return _selectableMoshafs(selected, intent).length > 1
          ? selected.id
          : null;
    }, [visibleReciterList, selectedReciterId, intent]);

    final focusedReciterId = useState<int?>(initialFocusId);
    final applyingReciterId = useState<int?>(null);

    final activeFilterCount = [
      if (downloadedFilter.value) 1,
      if (timedFilter.value) 1,
      styleFilter.value.length,
      riwayahFilter.value.length,
    ].fold<int>(0, (sum, n) => sum + n);

    Future<void> apply(Reciter r, Moshaf m) async {
      applyingReciterId.value = r.id;
      try {
        final resolved = intent == RecitationPickIntent.ayahLevel
            ? r.resolveMoshaf(m.id, intent: intent)
            : m;
        if (resolved == null) return;

        if (resolved.id != m.id && context.mounted) {
          final riwayahName =
              moshafTags(resolved.name).riwayah ?? resolved.name;
          showFToast(
            context: context,
            icon: const Icon(FLucideIcons.info),
            title: Text(l10n.quranReciterRiwayahUpgraded(riwayahName)),
          );
        }

        final currentSettings = ref.read(recitationSettingsProvider).value;
        final playback = ref.read(recitationControllerProvider);
        if (pickOnly) {
          if (!context.mounted) return;
          Navigator.of(context).pop((reciter: r, moshaf: resolved));
          return;
        }

        if (currentSettings?.reciterId == r.id &&
            currentSettings?.moshafId == resolved.id &&
            playback.surah != null) {
          if (context.mounted) Navigator.of(context).pop();
          return;
        }

        final autoHighlight = await ref
            .read(recitationControllerProvider.notifier)
            .switchReciter(r, resolved);

        if (autoHighlight != null && context.mounted) {
          showRecitationHighlightAutoChangeToast(
            context,
            enabled: autoHighlight,
          );
        }

        if (context.mounted) Navigator.of(context).pop();
      } finally {
        applyingReciterId.value = null;
      }
    }

    void onPick(Reciter reciter, Moshaf moshaf) {
      unawaited(apply(reciter, moshaf));
    }

    void onReciterPress(Reciter reciter) {
      if (reciter.id == focusedReciterId.value) {
        focusedReciterId.value = null;
        return;
      }
      final selectable = _selectableMoshafs(reciter, intent);
      if (selectable.length == 1) {
        onPick(reciter, selectable.first);
        return;
      }
      focusedReciterId.value = reciter.id;
    }

    final focusedReciter = focusedReciterId.value == null
        ? null
        : visibleReciterList
              .where((r) => r.id == focusedReciterId.value)
              .firstOrNull;

    return TawaqDialogShell(
      title: l10n.quranReciterRiwayahTitle,
      width: 560,
      maxHeight: 640,
      headerBottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppSearchField(
                  hint: l10n.quranReciterSearchHint,
                  onChange: (value) => query.value = value,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FButton.icon(
                variant: filtersOpen.value || activeFilterCount > 0
                    ? FButtonVariant.primary
                    : FButtonVariant.outline,
                onPress: () => filtersOpen.value = !filtersOpen.value,
                child: Badge(
                  isLabelVisible: activeFilterCount > 0,
                  label: Text(localizedDigits(l10n, '$activeFilterCount')),
                  backgroundColor: theme.colors.background,
                  offset: const Offset(-12, -12),
                  child: const Icon(FLucideIcons.slidersHorizontal, size: 16),
                ),
              ),
            ],
          ),
          if (filtersOpen.value) ...[
            const SizedBox(height: AppSpacing.sm),
            _ReciterFilterBar(
              downloadedFilter: downloadedFilter,
              timedFilter: timedFilter,
              styleFilter: styleFilter,
              riwayahFilter: riwayahFilter,
              riwayahOptions: riwayahOptions,
            ),
          ],
        ],
      ),
      child: recitersAsync.isLoading && reciters.isEmpty
          ? const Center(child: FCircularProgress())
          : visibleReciterList.isEmpty
          ? Center(
              child: EmptyStatePanel(
                icon: FLucideIcons.searchX,
                title: l10n.quranNoMatchingReciters,
              ),
            )
          : _ReciterListPane(
              reciters: visibleReciterList,
              intent: intent,
              selectedReciterId: selectedReciterId,
              selectedMoshafId: selectedMoshafId,
              focusedReciterId: focusedReciterId.value,
              downloadedKeys: downloadedKeys,
              onReciterPress: onReciterPress,
              inlineRiwayahFor: focusedReciter,
              onPick: onPick,
              applyingReciterId: applyingReciterId.value,
            ),
    );
  }
}

// --- shared helpers ---

/// Same padding with and without a trailing icon, so every row is as tall.
const _kReciterRowPadding = EdgeInsets.symmetric(
  horizontal: AppSpacing.lg,
  vertical: 10,
);

/// Tile style for reciter rows in the picker.
const _reciterTileStyle = FItemStyleDelta.delta(
  contentStyle: .delta(
    titleSpacing: 2,
    suffixedPadding: .value(_kReciterRowPadding),
    unsuffixedPadding: .value(_kReciterRowPadding),
    prefixIconSpacing: AppSpacing.sm,
  ),
);

/// Tile style for inline/detail riwayah rows.
const _riwayahTileStyle = FItemStyleDelta.delta(
  contentStyle: .delta(
    titleSpacing: 2,
    suffixedPadding: .value(
      EdgeInsetsDirectional.fromSTEB(AppSpacing.xxl, 10, AppSpacing.lg, 10),
    ),
    unsuffixedPadding: .value(
      EdgeInsetsDirectional.fromSTEB(AppSpacing.xxl, 10, AppSpacing.lg, 10),
    ),
  ),
);

/// Primary label for a moshaf row.
String _moshafPrimaryLabel(Moshaf moshaf, AppLocalizations l10n) {
  final tags = moshafTags(moshaf.name);
  final parts = <String>[];
  if (tags.riwayah != null) parts.add(tags.riwayah!);
  if (tags.style != null) {
    parts.add(switch (tags.style!) {
      RecitationStyle.murattal => l10n.quranReciterStyleMurattal,
      RecitationStyle.mujawwad => l10n.quranReciterStyleMujawwad,
    });
  }
  return parts.isNotEmpty ? parts.join(' · ') : moshaf.name;
}

/// Icon-only meta badge with tooltip for reciter/moshaf rows.
class _ReciterMetaIcon extends StatelessWidget {
  /// Creates a meta icon.
  const new({required this.message, required this.icon, required this.color});

  /// Tooltip and semantics label.
  final String message;

  /// Icon glyph.
  final IconData icon;

  /// Icon color.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppTooltip(
      tipBuilder: (_, _) => Text(message),
      child: Semantics(
        label: message,
        tooltip: message,
        child: Icon(icon, size: 16, color: color),
      ),
    );
  }
}

/// Download/timing meta icons for a reciter header row.
class _ReciterHeaderMeta extends StatelessWidget {
  /// Creates reciter header meta icons.
  const new({required this.reciter, required this.downloadedKeys});

  /// Reciter being displayed.
  final Reciter reciter;

  /// Set of downloaded (reciterId, moshafId) pairs.
  final Set<(int, int)> downloadedKeys;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = context.theme.colors.mutedForeground;
    final downloaded = reciter.moshaf.any(
      (m) => downloadedKeys.contains((reciter.id, m.id)),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        if (reciter.hasTiming)
          _ReciterMetaIcon(
            message: l10n.quranReciterTimed,
            icon: FLucideIcons.audioLines,
            color: muted,
          ),
        if (downloaded)
          _ReciterMetaIcon(
            message: l10n.quranReciterFilterDownloaded,
            icon: FLucideIcons.download,
            color: muted,
          ),
      ],
    );
  }
}

/// Download/timing meta icons for a moshaf row.
class _MoshafMetaRow extends StatelessWidget {
  /// Creates moshaf meta icons.
  const new({required this.moshaf, required this.downloaded});

  /// Moshaf being displayed.
  final Moshaf moshaf;

  /// Whether this moshaf is cached offline.
  final bool downloaded;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = context.theme.colors.mutedForeground;

    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        if (moshaf.hasTiming)
          _ReciterMetaIcon(
            message: l10n.quranReciterTimed,
            icon: FLucideIcons.audioLines,
            color: muted,
          ),
        if (downloaded)
          _ReciterMetaIcon(
            message: l10n.quranReciterFilterDownloaded,
            icon: FLucideIcons.download,
            color: muted,
          ),
      ],
    );
  }
}

// --- filters ---

/// Filter chips for the reciter dialog search bar.
class _ReciterFilterBar extends StatelessWidget {
  /// Creates the filter bar.
  const new({
    required this.downloadedFilter,
    required this.timedFilter,
    required this.styleFilter,
    required this.riwayahFilter,
    required this.riwayahOptions,
  });

  /// Downloaded-only filter toggle.
  final ValueNotifier<bool> downloadedFilter;

  /// Timed-only (ayah-sync) filter toggle.
  final ValueNotifier<bool> timedFilter;

  /// Selected recitation styles.
  final ValueNotifier<Set<RecitationStyle>> styleFilter;

  /// Selected riwayah names.
  final ValueNotifier<Set<String>> riwayahFilter;

  /// Distinct riwayah labels from the catalog.
  final List<String> riwayahOptions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _FilterChip(
          label: l10n.quranReciterFilterDownloaded,
          active: downloadedFilter.value,
          onPress: () => downloadedFilter.value = !downloadedFilter.value,
        ),
        _FilterChip(
          label: l10n.quranReciterTimed,
          active: timedFilter.value,
          onPress: () => timedFilter.value = !timedFilter.value,
        ),
        _FilterChip(
          label: l10n.quranReciterStyleMurattal,
          active: styleFilter.value.contains(RecitationStyle.murattal),
          onPress: () => styleFilter.value = _toggle(
            styleFilter.value,
            RecitationStyle.murattal,
          ),
        ),
        _FilterChip(
          label: l10n.quranReciterStyleMujawwad,
          active: styleFilter.value.contains(RecitationStyle.mujawwad),
          onPress: () => styleFilter.value = _toggle(
            styleFilter.value,
            RecitationStyle.mujawwad,
          ),
        ),
        for (final riwayah in riwayahOptions)
          _FilterChip(
            label: riwayah,
            active: riwayahFilter.value.contains(riwayah),
            onPress: () =>
                riwayahFilter.value = _toggle(riwayahFilter.value, riwayah),
          ),
      ],
    );
  }

  static Set<T> _toggle<T>(Set<T> set, T value) {
    final next = {...set};
    if (!next.remove(value)) next.add(value);
    return next;
  }
}

class _FilterChip extends StatelessWidget {
  const new({required this.label, required this.active, required this.onPress});

  final String label;
  final bool active;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    return FButton(
      variant: active ? FButtonVariant.primary : FButtonVariant.outline,
      size: FButtonSizeVariant.sm,
      mainAxisSize: MainAxisSize.min,
      onPress: onPress,
      child: Text(label),
    );
  }
}

// --- list panes ---

/// Filters reciters that have at least one selectable moshaf for [intent].
List<Reciter> _visibleReciters({
  required List<Reciter> filtered,
  required RecitationPickIntent intent,
}) {
  final visible = <Reciter>[];
  for (final reciter in filtered) {
    if (_selectableMoshafs(reciter, intent).isEmpty) continue;
    visible.add(reciter);
  }
  return visible;
}

/// Returns moshafs the user can pick for the given [intent].
List<Moshaf> _selectableMoshafs(Reciter reciter, RecitationPickIntent intent) {
  if (intent == RecitationPickIntent.ayahLevel) {
    return reciter.moshaf.where((m) => m.hasTiming).toList();
  }
  return reciter.moshaf;
}

sealed class _ReciterListEntry {
  const new();
}

final class _ReciterRowEntry extends _ReciterListEntry {
  const new(this.reciter);

  final Reciter reciter;
}

final class _InlineMoshafEntry extends _ReciterListEntry {
  const new(this.reciter, this.moshaf);

  final Reciter reciter;
  final Moshaf moshaf;
}

List<_ReciterListEntry> _reciterListEntries({
  required List<Reciter> reciters,
  required RecitationPickIntent intent,
  Reciter? inlineRiwayahFor,
}) {
  final entries = <_ReciterListEntry>[];
  for (final reciter in reciters) {
    entries.add(_ReciterRowEntry(reciter));
    if (inlineRiwayahFor?.id == reciter.id) {
      final selectable = _selectableMoshafs(reciter, intent);
      if (selectable.length > 1) {
        for (final moshaf in selectable) {
          entries.add(_InlineMoshafEntry(reciter, moshaf));
        }
      }
    }
  }
  return entries;
}

/// Scrollable reciter list for the picker dialog.
class _ReciterListPane extends StatelessWidget {
  /// Creates the list pane.
  const new({
    required this.reciters,
    required this.intent,
    required this.selectedReciterId,
    required this.selectedMoshafId,
    required this.focusedReciterId,
    required this.downloadedKeys,
    required this.onReciterPress,
    this.inlineRiwayahFor,
    this.onPick,
    this.applyingReciterId,
  });

  final List<Reciter> reciters;
  final RecitationPickIntent intent;
  final int? selectedReciterId;
  final int? selectedMoshafId;
  final int? focusedReciterId;
  final Set<(int, int)> downloadedKeys;
  final ValueChanged<Reciter> onReciterPress;
  final Reciter? inlineRiwayahFor;
  final void Function(Reciter reciter, Moshaf moshaf)? onPick;
  final int? applyingReciterId;

  @override
  Widget build(BuildContext context) {
    final entries = _reciterListEntries(
      reciters: reciters,
      intent: intent,
      inlineRiwayahFor: inlineRiwayahFor,
    );

    return FTileGroup.builder(
      style: pickOneTileStyle(context),
      divider: FItemDivider.full,
      tileBuilder: (context, index) {
        if (index >= entries.length) return null;
        return switch (entries[index]) {
          _ReciterRowEntry(:final reciter) => _buildReciterTile(
            context,
            reciter: reciter,
            intent: intent,
            selectedReciterId: selectedReciterId,
            selectedMoshafId: selectedMoshafId,
            focusedReciterId: focusedReciterId,
            downloadedKeys: downloadedKeys,
            onReciterPress: onReciterPress,
            applying: applyingReciterId == reciter.id,
          ),
          _InlineMoshafEntry(:final reciter, :final moshaf) =>
            _buildInlineMoshafTile(
              context,
              reciter: reciter,
              moshaf: moshaf,
              intent: intent,
              selectedReciterId: selectedReciterId,
              selectedMoshafId: selectedMoshafId,
              downloadedKeys: downloadedKeys,
              onPick: onPick!,
            ),
        };
      },
      count: entries.length,
    );
  }
}

FTile _buildReciterTile(
  BuildContext context, {
  required Reciter reciter,
  required RecitationPickIntent intent,
  required int? selectedReciterId,
  required int? selectedMoshafId,
  required int? focusedReciterId,
  required Set<(int, int)> downloadedKeys,
  required ValueChanged<Reciter> onReciterPress,
  bool applying = false,
}) {
  final l10n = context.l10n;
  final colors = context.theme.colors;
  final selectable = _selectableMoshafs(reciter, intent);
  final isApplied = selectedReciterId == reciter.id;
  final isFocused = focusedReciterId == reciter.id;
  final activeMoshaf = isApplied && selectedMoshafId != null
      ? reciter.moshaf.where((m) => m.id == selectedMoshafId).firstOrNull
      : null;
  final multi = selectable.length > 1;

  return FTile(
    style: _reciterTileStyle,
    title: Text(
      reciter.name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.theme.typography.body.md.copyWith(
        fontWeight: FontWeight.w600,
      ),
    ),
    subtitle: Text(
      activeMoshaf != null
          ? _moshafPrimaryLabel(activeMoshaf, l10n)
          : multi
          ? l10n.quranReciterRiwayahCount(selectable.length)
          : _moshafPrimaryLabel(selectable.first, l10n),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
    details: _ReciterHeaderMeta(
      reciter: reciter,
      downloadedKeys: downloadedKeys,
    ),
    suffix: applying
        ? const SizedBox(
            width: 16,
            height: 16,
            child: FCircularProgress(size: FCircularProgressSizeVariant.sm),
          )
        : multi
        ? Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.sm,
            children: [
              if (isApplied)
                Icon(FLucideIcons.check, size: 16, color: colors.primary),
              Icon(
                isFocused
                    ? FLucideIcons.chevronDown
                    : FLucideIcons.chevronRight,
                size: 16,
                color: colors.mutedForeground,
              ),
            ],
          )
        : (isApplied
              ? Icon(FLucideIcons.check, size: 16, color: colors.primary)
              : null),
    selected: isApplied,
    onPress: () => onReciterPress(reciter),
  );
}

FTile _buildInlineMoshafTile(
  BuildContext context, {
  required Reciter reciter,
  required Moshaf moshaf,
  required RecitationPickIntent intent,
  required int? selectedReciterId,
  required int? selectedMoshafId,
  required Set<(int, int)> downloadedKeys,
  required void Function(Reciter reciter, Moshaf moshaf) onPick,
}) {
  final l10n = context.l10n;
  final colors = context.theme.colors;
  final ayahIntent = intent == RecitationPickIntent.ayahLevel;
  final selectable = !ayahIntent || moshaf.hasTiming;
  final isApplied =
      selectedReciterId == reciter.id && selectedMoshafId == moshaf.id;

  return FTile(
    style: _riwayahTileStyle,
    enabled: selectable,
    // The source's own name: two readings can share their short label.
    title: Text(moshaf.name, maxLines: 2, overflow: TextOverflow.ellipsis),
    subtitle: selectable ? null : Text(l10n.quranReciterSurahOnly),
    details: _MoshafMetaRow(
      moshaf: moshaf,
      downloaded: downloadedKeys.contains((reciter.id, moshaf.id)),
    ),
    suffix: isApplied
        ? Icon(FLucideIcons.check, size: 16, color: colors.primary)
        : null,
    selected: isApplied,
    onPress: selectable ? () => onPick(reciter, moshaf) : null,
  );
}
