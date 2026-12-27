part of 'recitation_drawer.dart';

// The drawer shares the localized surah-name rule with the compact transport.

// --- header ---

/// Picks a reciter and, the first time, starts the surah that is on the page.
///
/// A range stays one press away in the player. When this reciter has no
/// recording of that surah, the range dialog opens so another can be chosen.
///
/// The picker is intentionally result-based. This lets cancellation remain a
/// true no-op and prevents a stale [selectedRecitationProvider] recompute from
/// being mistaken for a new selection. Existing sessions are handed to
/// [RecitationController.switchReciter], which preserves their whole-surah or
/// custom-range shape.
Future<void> _selectReciterAndListen(
  BuildContext context,
  WidgetRef ref,
) async {
  final playbackBefore = ref.read(recitationControllerProvider);
  final hadExplicitSelection =
      playbackBefore.reciter != null ||
      ref.read(selectedRecitationProvider).value != null;

  final pick = await showReciterDialog(context, pickOnly: true);
  if (!context.mounted) return;
  if (pick == null) return;

  await ref
      .read(recitationControllerProvider.notifier)
      .switchReciter(pick.reciter, pick.moshaf);
  if (!context.mounted || hadExplicitSelection) return;

  await _playPageSurah(context, ref, pick);
}

/// Plays the surah on the current page, or asks for a range when [pick] has no
/// recording of it.
Future<void> _playPageSurah(
  BuildContext context,
  WidgetRef ref,
  ReciterPick pick,
) async {
  final surah = ref
      .read(quranMushafControllerProvider)
      .currentPageInfo
      ?.primarySurahNumber;
  if (surah == null || !pick.moshaf.hasSurah(surah)) {
    await showRangeRepeatDialog(context);
    return;
  }
  await ref
      .read(recitationControllerProvider.notifier)
      .playSurah(reciter: pick.reciter, moshaf: pick.moshaf, surah: surah);
}

/// First step for someone who has not picked a reciter yet.
class _DrawerIdle extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    return Column(
      children: [
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.primary.withValues(alpha: 0.12),
          ),
          child: Icon(FLucideIcons.headphones, size: 28, color: colors.primary),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.playerIdleTitle,
          textAlign: TextAlign.center,
          style: theme.typography.body.xl.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppSpacing.xs),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Text(
            l10n.playerIdleBody,
            textAlign: TextAlign.center,
            style: theme.typography.body.sm.copyWith(
              color: colors.mutedForeground,
              height: 1.5,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FButton(
          mainAxisSize: MainAxisSize.min,
          onPress: () => _selectReciterAndListen(context, ref),
          child: Text(l10n.globalPlaybackChooseReciter),
        ),
      ],
    );
  }
}

/// Header row for the expanded recitation drawer.
class _DrawerHeader extends ConsumerWidget {
  /// Creates the drawer header.
  const new({
    required this.reciterName,
    required this.riwayah,
    required this.isInitializing,
    required this.onGoToQuran,
  });

  final String reciterName;
  final String riwayah;
  final bool isInitializing;
  final VoidCallback? onGoToQuran;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final subtitleStyle = theme.typography.body.xs.copyWith(
      color: colors.mutedForeground,
    );

    final header = ref.watch(
      recitationControllerProvider.select(
        (p) => (
          surah: p.surah,
          rangeFrom: p.rangeFrom,
          rangeTo: p.rangeTo,
          active: p.active,
          repeatsRemaining: p.repeatsRemaining,
          currentAyah: p.currentAyah,
          isInitializing: p.isInitializing,
        ),
      ),
    );
    final settings = ref.watch(recitationSettingsProvider).value;
    final mushaf = ref.read(quranMushafControllerProvider);

    final surah = header.surah;
    final isMetadataLoading = isInitializing || header.isInitializing;
    final surahName = AyahReferenceLogic.surahName(
      isMetadataLoading || surah == null ? null : mushaf.getSurahSync(surah),
      surah ?? 0,
      preferArabic: Localizations.localeOf(context).languageCode == 'ar',
      fallbackName: '',
    );
    final rangeLabel = header.rangeFrom != null
        ? formatAyahRangeLabel(
            mushaf: mushaf,
            l10n: l10n,
            from: header.rangeFrom!,
            to: header.rangeTo,
          )
        : surahName;
    final ayahRepeat = settings?.ayahRepeatCount ?? 1;
    final rangeRepeat = settings?.rangeRepeatCount ?? 1;
    final showPlaybackStatus = header.active && rangeLabel.isNotEmpty;

    final identity = isMetadataLoading
        ? FSkeletonizer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Reciter', style: theme.typography.body.md),
                const SizedBox(height: AppSpacing.xs),
                Text('Riwayah', style: subtitleStyle),
              ],
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                reciterName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.md.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.foreground,
                ),
              ),
              if (riwayah.isNotEmpty)
                Text(
                  riwayah,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: subtitleStyle,
                ),
              if (showPlaybackStatus) ...[
                const SizedBox(height: AppSpacing.xs),
                _DrawerPlaybackStatus(
                  rangeLabel: rangeLabel,
                  rangeRepeatCount: rangeRepeat,
                  repeatsRemaining: header.repeatsRemaining,
                  ayahRepeatCount: ayahRepeat,
                  // A range of one ayah already names it.
                  currentAyah:
                      header.rangeFrom != null &&
                          header.rangeFrom == header.rangeTo
                      ? null
                      : header.currentAyah,
                ),
              ],
            ],
          );

    return MouseClick(
      disabled: isMetadataLoading,
      onClick: isMetadataLoading
          ? null
          : () => _selectReciterAndListen(context, ref),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: identity),
          const SizedBox(width: AppSpacing.md),
          AppTooltip(
            tipBuilder: (_, _) => Text(l10n.quranRecitationGoToQuran),
            child: FButton.icon(
              variant: .ghost,
              semanticsLabel: l10n.quranRecitationGoToQuran,
              onPress: isMetadataLoading || surah == null
                  ? null
                  : () {
                      // This drawer is a shell overlay, not a Navigator route.
                      // Popping here removes the destination instead of closing it.
                      ref.read(recitationDrawerProvider.notifier).close();
                      onGoToQuran?.call();
                      unawaited(
                        ref
                            .read(recitationControllerProvider.notifier)
                            .goToPlaybackInMushaf(),
                      );
                    },
              child: const Icon(FLucideIcons.bookOpen),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          FButton(
            size: .sm,
            onPress: isMetadataLoading
                ? null
                : () => _selectReciterAndListen(context, ref),
            variant: .outline,
            child: Text(
              ref.watch(
                    recitationControllerProvider.select(
                      (p) => p.reciter != null,
                    ),
                  )
                  ? l10n.quranRecitationSwitchReciter
                  : l10n.globalPlaybackChooseReciter,
            ),
          ),
        ],
      ),
    );
  }
}

/// Live playback status: range, current ayah, and repeat progress.
class _DrawerPlaybackStatus extends HookWidget {
  /// Creates a playback status line.
  const new({
    required this.rangeLabel,
    required this.rangeRepeatCount,
    required this.repeatsRemaining,
    required this.ayahRepeatCount,
    this.currentAyah,
  });

  final String rangeLabel;
  final int rangeRepeatCount;
  final int repeatsRemaining;
  final int ayahRepeatCount;
  final int? currentAyah;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final l10n = context.l10n;
    final colors = theme.colors;
    final subtitleStyle = theme.typography.body.xs.copyWith(
      color: colors.mutedForeground,
    );

    final prevRepeats = useRef(repeatsRemaining);
    final pulseTick = useState(0);
    useEffect(() {
      if (rangeRepeatCount > 1 &&
          repeatsRemaining < prevRepeats.value &&
          repeatsRemaining > 0) {
        pulseTick.value++;
      }
      prevRepeats.value = repeatsRemaining;
      return null;
    }, [repeatsRemaining, rangeRepeatCount]);

    final suffixParts = <String>[];
    final ayah = currentAyah;
    if (ayah != null) {
      suffixParts.add('${l10n.ayahLabel} $ayah');
    }
    if (ayahRepeatCount > 1) {
      suffixParts.add(
        '${l10n.quranRangeRepeatChip(ayahRepeatCount)} '
        '${l10n.quranRangeRepeatEachAyah}',
      );
    }
    if (rangeRepeatCount > 1) {
      final loopCurrent = rangeRepeatCount - repeatsRemaining + 1;
      suffixParts.add(
        l10n.quranRecitationSelectionLoopProgress(
          loopCurrent.clamp(1, rangeRepeatCount),
          rangeRepeatCount,
        ),
      );
    }
    final suffix = suffixParts.isEmpty
        ? ''
        : localizedDigits(l10n, ' · ${suffixParts.join(' · ')}');

    final baseLabel = AyahRangeLabelText(
      rangeLabel,
      style: subtitleStyle,
      suffix: suffix,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );

    if (pulseTick.value == 0) return baseLabel;

    return baseLabel
        .animate(key: ValueKey(pulseTick.value))
        .fadeIn(duration: theme.durations.fast)
        .scale(
          begin: const Offset(0.98, 0.98),
          end: const Offset(1, 1),
          duration: theme.durations.normal,
          curve: Curves.easeOutCubic,
        );
  }
}

// --- transport ---

/// Transport, seek bar, and elapsed time for the recitation drawer.
class _DrawerTransportSection extends HookConsumerWidget {
  /// Creates the transport section.
  const new({
    required this.surahLeftSlot,
    required this.surahRightSlot,
    this.ayahLeftSlot,
    this.ayahRightSlot,
  });

  final SkipControl surahLeftSlot;
  final SkipControl surahRightSlot;
  final SkipControl? ayahLeftSlot;
  final SkipControl? ayahRightSlot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Status/chrome only — position ticks rebuild seek/time below.
    final chrome = ref.watch(
      recitationViewProvider.select(
        (view) => (
          isLoading: view.isLoading,
          isInitializing: view.isInitializing,
          canPlay: view.canPlay,
          isEnded: view.isEnded,
          isPlaying: view.isPlaying,
          bufferedRanges: view.bufferedRanges,
          surah: view.session.surah,
          reciter: view.session.reciter,
          moshaf: view.session.moshaf,
        ),
      ),
    );
    final controller = ref.read(recitationControllerProvider.notifier);
    // A reciter without a surah: play starts what is on the page.
    final startPick =
        chrome.surah == null && chrome.reciter != null && chrome.moshaf != null
        ? (reciter: chrome.reciter!, moshaf: chrome.moshaf!)
        : null;
    final downloadProgress = ref.watch(recitationDownloadProgressProvider);
    final showDownload = chrome.isLoading && downloadProgress != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showDownload) ...[
          _DrawerDownloadProgress(
            progress: downloadProgress,
            onCancel: controller.cancelDownload,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        RecitationDrawerTransportControls(
          isPlaying: chrome.isPlaying,
          isLoading: chrome.isLoading,
          isInitializing: chrome.isInitializing,
          canPlay: chrome.canPlay || startPick != null,
          isEnded: chrome.isEnded,
          onPlayPause: chrome.canPlay
              ? controller.togglePlayPause
              : startPick != null
              ? () => _playPageSurah(context, ref, startPick)
              : null,
          surahLeftSlot: surahLeftSlot,
          surahRightSlot: surahRightSlot,
          ayahLeftSlot: ayahLeftSlot,
          ayahRightSlot: ayahRightSlot,
        ),
        const SizedBox(height: AppSpacing.lg),
        _DrawerSeekAndTime(
          bufferedRanges: chrome.bufferedRanges,
          onSeek: controller.seekTo,
        ),
      ],
    );
  }
}

/// Seek bar + elapsed/duration labels — the only drawer subtree that watches
/// position so chrome does not rebuild on every tick.
class _DrawerSeekAndTime extends ConsumerWidget {
  const new({required this.bufferedRanges, required this.onSeek});

  final List<PlaybackBufferRange> bufferedRanges;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final view = ref.watch(recitationViewProvider);
    final playback = view.session;
    final controller = ref.read(recitationControllerProvider.notifier);
    final timing = controller.currentTiming;
    final timeline = timing != null ? timelineFor(playback, timing) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RecitationSegmentedSeekBar(
          playback: playback,
          position:
              playback.pendingSeekTarget ??
              (playback.isEnded && timeline != null
                  ? timeline.beforeRangeEnd(view.position)
                  : timeline?.landedOn(playback.currentAyah, view.position) ??
                        view.position),
          duration: view.duration,
          timeline: timeline,
          bufferedRanges: bufferedRanges,
          isLoading: playback.isLoading,
          onSeek: onSeek,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _DrawerTimeLabel(
              playback.isEnded
                  ? l10n.quranRecitationEnded
                  : localizedDigits(
                      l10n,
                      playback.currentAyah != null
                          ? '${formatPlaybackDuration(view.position)} · '
                                '${l10n.ayahLabel} ${playback.currentAyah}'
                          : formatPlaybackDuration(view.position),
                    ),
            ),
            _DrawerTimeLabel(
              view.duration > Duration.zero
                  ? localizedDigits(l10n, formatPlaybackDuration(view.duration))
                  : playback.surah == null
                  ? ''
                  : l10n.quranRecitationDurationUnknown,
            ),
          ],
        ),
      ],
    );
  }
}

/// Maps recitation state into the neutral [SegmentedSeekBar].
class _RecitationSegmentedSeekBar extends HookConsumerWidget {
  const new({
    required this.playback,
    required this.position,
    required this.duration,
    required this.timeline,
    required this.bufferedRanges,
    required this.onSeek,
    this.isLoading = false,
  });

  final RecitationState playback;
  final Duration position;
  final Duration duration;
  final RecitationTimeline? timeline;
  final List<PlaybackBufferRange> bufferedRanges;
  final ValueChanged<Duration> onSeek;
  final bool isLoading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final colors = theme.colors;
    final typography = theme.typography;
    final durations = theme.durations;
    final isArabic = ref.watch(localeProvider).value == 'ar';
    final mushaf = ref.read(quranMushafControllerProvider);
    final surah = playback.surah;

    String formatAyahNumber(int ayah) =>
        isArabic ? ayah.toHinduArabic() : '$ayah';

    final timing = timeline?.timing;
    final segments = useMemoized(
      () => timing == null
          ? const <SeekBarSegment>[]
          : [
              for (final a in timing.ayat)
                if (a.ayah > 0)
                  SeekBarSegment(
                    index: a.ayah,
                    start: Duration(milliseconds: a.startMs),
                    end: Duration(milliseconds: a.endMs),
                  ),
            ],
      [timing],
    );

    final buffered = useMemoized(
      () => bufferedRanges
          .map((range) => (range.start, range.end))
          .toList(growable: false),
      [bufferedRanges],
    );

    RepeatStatus? repeat;
    if (playback.ayahRepeatCount > 1 && playback.currentAyah != null) {
      repeat = RepeatStatus(
        remaining: playback.ayahRepeatsRemaining,
        total: playback.ayahRepeatCount,
        segmentIndex: playback.currentAyah!,
      );
    }

    final style = SegmentedSeekBarStyle(
      activeColor: colors.primary,
      inactiveColor: colors.mutedForeground,
      bufferedColor: colors.primary.withValues(alpha: 0.3),
      thumbColor: colors.primary,
      thumbBorderColor: colors.primaryForeground,
      repeatBadgeColor: colors.primary,
      repeatBadgeTextColor: colors.primaryForeground,
      repeatPulseColor: colors.primary,
      tooltipTextStyle: typography.body.xs.copyWith(
        color: colors.foreground,
        fontWeight: FontWeight.w600,
      ),
      tooltipBackgroundColor: colors.card,
      tooltipBorderColor: colors.border,
      ayahGlowColor: colors.primary,
      thumbRadius: 8,
      trackHeight: 4,
      previewRadius: theme.radii.md,
      thumbTweenDuration: durations.fast,
      snapScaleDuration: durations.instant,
      pulseDuration: durations.slow,
      revealDuration: durations.normal,
    );

    // Non-Hafs: numbers only — Hafs Uthmani would be missing/wrong for extra
    // timing verses. Keep full timing segments so scrub still matches audio.
    final showUthmaniExcerpt = seekBarShowsUthmaniExcerpt(
      playback.moshaf?.name,
    );

    return SegmentedSeekBar(
      position: position,
      duration: duration,
      enabled: duration.inMilliseconds > 0 && !isLoading,
      segments: segments,
      bufferedRanges: buffered,
      repeat: repeat,
      onSeek: onSeek,
      style: style,
      segmentLabel: (index) => '${l10n.ayahLabel} ${formatAyahNumber(index)}',
      segmentNumberLabel: formatAyahNumber,
      segmentContentKey: (surah: surah, moshaf: playback.moshaf?.id),
      segmentUthmaniExcerpt: !showUthmaniExcerpt || surah == null
          ? null
          : (index) async {
              final ayah = await mushafAyahOrNull(mushaf, surah, index);
              if (ayah == null) return null;
              final preview = ayahSearchPreviewText(ayah);
              return preview.isEmpty ? null : preview;
            },
      repeatLabel: l10n.quranRecitationRepeatProgress,
      remainingLabel: l10n.quranRecitationPlaysRemaining,
      semanticsLabel: l10n.quranRecitationSeekBarLabel,
      unavailableLabel: l10n.quranRecitationUnavailable,
    );
  }
}

/// Download progress row shown while a surah is caching.
class _DrawerDownloadProgress extends StatelessWidget {
  /// Creates the download progress row.
  const new({required this.progress, required this.onCancel});

  final DownloadProgress progress;
  final Future<void> Function() onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final l10n = context.l10n;
    final fraction = progress.fraction;

    return Row(
      children: [
        Expanded(
          child: Container(
            height: 6,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: colors.secondary,
              borderRadius: theme.radii.full,
            ),
            child: fraction == null
                ? null
                : FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: fraction.clamp(0.0, 1.0),
                    child: ColoredBox(color: colors.primary),
                  ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        AppTooltip(
          tipBuilder: (_, _) => Text(l10n.quranRecitationCancel),
          child: MouseClick(
            onClick: () => unawaited(onCancel()),
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.secondary,
                shape: BoxShape.circle,
                border: Border.all(color: colors.border),
              ),
              child: Icon(FLucideIcons.x, size: 16, color: colors.destructive),
            ),
          ),
        ),
      ],
    );
  }
}

class _DrawerTimeLabel extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Text(
      text,
      style: theme.typography.body.xs.copyWith(
        color: theme.colors.mutedForeground,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

// --- actions ---

/// Offline files, range/repeat, and sleep timer tiles in the drawer.
class _DrawerActionsSection extends ConsumerWidget {
  /// Creates the actions section.
  const new({
    required this.configuredRangeLabel,
    required this.ayahRepeatCount,
    required this.rangeRepeatCount,
    required this.wide,
  });

  /// Whether the three actions fit side by side.
  final bool wide;
  final String configuredRangeLabel;
  final int ayahRepeatCount;
  final int rangeRepeatCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final actions = ref.watch(
      recitationControllerProvider.select(
        (p) => (
          sleep: p.sleep,
          isLoading: p.isLoading,
          reciter: p.reciter,
          moshaf: p.moshaf,
          surah: p.surah,
        ),
      ),
    );

    final sleepLabel = switch (actions.sleep) {
      RecitationSleep.off => l10n.quranRecitationSleepOff,
      RecitationSleep.endOfAyah => l10n.quranRecitationSleepEndOfAyah,
      RecitationSleep.endOfRange => l10n.quranRecitationSleepEndOfRange,
      RecitationSleep.endOfSurah => l10n.quranRecitationSleepEndOfSurah,
      RecitationSleep.after10 => l10n.quranRecitationSleepAfter('10'),
      RecitationSleep.after20 => l10n.quranRecitationSleepAfter('20'),
      RecitationSleep.after30 => l10n.quranRecitationSleepAfter('30'),
    };

    final configParts = <String>[
      if (configuredRangeLabel.isNotEmpty) configuredRangeLabel,
    ];
    if (ayahRepeatCount > 1) {
      configParts.add(
        '${l10n.quranRangeRepeatChip(ayahRepeatCount)} '
        '${l10n.quranRangeRepeatEachAyah}',
      );
    }
    if (rangeRepeatCount > 1) {
      configParts.add(
        '${l10n.quranRangeRepeatChip(rangeRepeatCount)} '
        '${l10n.quranRecitationRepeatScopeSelection}',
      );
    }
    final rangeConfigSubtitle = configParts.join(' · ');

    final offline = ref.watch(
      recitationOfflineStoreProvider.select(
        (state) => (
          totalBytes: state.value?.totalBytes ?? 0,
          saveProgress: state.value?.saveProgress,
          error: state.value?.error,
        ),
      ),
    );
    final saveSnapshot = offline.saveProgress;
    final reciter = actions.reciter;
    final moshaf = actions.moshaf;
    final surah = actions.surah;
    final isExplicitSaving =
        saveSnapshot != null &&
        reciter != null &&
        moshaf != null &&
        surah != null &&
        saveSnapshot.matches(
          reciterId: reciter.id,
          moshafId: moshaf.id,
          surah: surah,
        );
    final tiles = [
      // A range belongs to a recitation, so it waits for a reciter.
      if (reciter != null)
        _DrawerAction(
          icon: FLucideIcons.repeat,
          title: l10n.quranRecitationRangeRepeat,
          value: rangeConfigSubtitle,
          onPress: () => showRangeRepeatDialog(context),
        ),
      if (reciter != null)
        _DrawerAction(
          icon: FLucideIcons.moon,
          title: l10n.quranRecitationSleepTimer,
          value: sleepLabel,
          onPress: () => showSleepTimerDialog(context),
        ),
      _DrawerAction(
        icon: FLucideIcons.folderDown,
        title: l10n.quranRecitationOfflineFiles,
        value: formatByteSize(l10n, offline.totalBytes),
        onPress: () => showOfflineFilesDialog(context),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (wide)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [for (final tile in tiles) Expanded(child: tile)],
            ),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: tiles,
          ),
        // Explicit offline-save progress only — play downloads use transport.
        if (isExplicitSaving) ...[
          const SizedBox(height: AppSpacing.sm),
          _DrawerDownloadProgress(
            progress: saveSnapshot.progress,
            onCancel: ref
                .read(recitationControllerProvider.notifier)
                .cancelOfflineSave,
          ),
        ],
        if (offline.error case final error?) ...[
          const SizedBox(height: AppSpacing.sm),
          Stack(
            children: [
              FAlert(
                variant: .destructive,
                icon: const Icon(FLucideIcons.triangleAlert),
                title: Text(
                  l10n.errorOccurredWhile(l10n.quranRecitationSaveOffline),
                ),
                subtitle: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 36),
                  child: Text(error),
                ),
              ),
              PositionedDirectional(
                top: AppSpacing.sm,
                end: AppSpacing.sm,
                child: AppTooltip(
                  tipBuilder: (_, _) => Text(l10n.cancel),
                  child: FButton.icon(
                    variant: .ghost,
                    onPress: ref
                        .read(recitationOfflineStoreProvider.notifier)
                        .clearError,
                    child: const Icon(FLucideIcons.x, size: 16),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// One player action with its current setting underneath.
class _DrawerAction extends StatelessWidget {
  const new({
    required this.icon,
    required this.title,
    required this.value,
    required this.onPress,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    return FTappable(
      semanticsLabel: value.isEmpty ? title : '$title, $value',
      excludeSemantics: true,
      onPress: onPress,
      builder: (context, states, _) => FFocusedOutline(
        focused: states.contains(FTappableVariant.primaryFocused),
        child: AnimatedContainer(
          duration: reduceMotion(context)
              ? Duration.zero
              : theme.durations.fast,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            borderRadius: theme.radii.md,
            color: states.contains(FTappableVariant.hovered)
                ? colors.secondary
                : colors.muted,
          ),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              Icon(icon, size: 18, color: colors.primary),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.sm.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (value.isNotEmpty)
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.body.xs.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- settings ---

/// Volume slider and playback toggles in the recitation drawer.
class _DrawerSettingsSection extends ConsumerWidget {
  /// Creates the settings section.
  const new({required this.isNarrow, required this.persistedVolume});

  final bool isNarrow;
  final double persistedVolume;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final controller = ref.read(recitationControllerProvider.notifier);
    final settings = ref.watch(recitationSettingsProvider).value;
    final moshaf = ref.watch(selectedRecitationProvider).value?.moshaf;
    final nonHafs = moshaf != null && !isHafsRiwayah(moshaf.name);
    final highlightOn = settings?.highlightAyah ?? true;
    final showHighlightWarning = nonHafs && highlightOn;
    final hasAyahTiming = ref.watch(recitationHasAyahTimingProvider);

    final volumeSlider = PersistedVolumeSlider(
      persistedVolume: persistedVolume,
      onPreview: (v) => unawaited(controller.setVolumePreview(v)),
      onCommit: (v) => unawaited(controller.commitVolume(v)),
    );

    Widget toggle({
      required String label,
      required String description,
      required bool value,
      required ValueChanged<bool> onChange,
      bool enabled = true,
      Widget? trailing,
    }) => FlushSwitch(
      semanticsLabel: label,
      value: value,
      enabled: enabled,
      onChange: onChange,
      label: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppTooltip(
                tipBuilder: (_, _) => Text(description),
                child: Text(label, style: theme.typography.body.sm),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
    final autoScrollToggle = toggle(
      label: l10n.quranRecitationAutoScroll,
      description: l10n.quranRecitationAutoScrollDesc,
      value: settings?.autoScroll ?? true,
      enabled: hasAyahTiming,
      onChange: (v) =>
          ref.read(recitationSettingsProvider.notifier).setAutoScroll(value: v),
    );
    final highlightToggle = toggle(
      label: l10n.quranRecitationHighlight,
      description: l10n.quranRecitationHighlightDesc,
      value: highlightOn,
      enabled: hasAyahTiming,
      onChange: (v) => ref
          .read(recitationSettingsProvider.notifier)
          .setHighlightAyah(value: v),
      trailing: nonHafs
          ? AppTooltip(
              tipBuilder: (_, _) =>
                  Text(l10n.quranRecitationHighlightNonHafsWarning),
              child: Icon(
                FLucideIcons.triangleAlert,
                size: 16,
                semanticLabel: l10n.quranRecitationHighlightNonHafsWarning,
              ),
            )
          : null,
    );

    final highlightWarningAlert = showHighlightWarning
        ? Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Opacity(
              opacity: 0.88,
              child: FAlert(
                icon: const Icon(FLucideIcons.triangleAlert, size: 16),
                title: Text(
                  l10n.quranRecitationHighlightNonHafsWarning,
                  style: theme.typography.body.sm,
                ),
              ),
            ),
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ?highlightWarningAlert,
        volumeSlider,
        const SizedBox(height: AppSpacing.md),
        if (isNarrow) ...[
          autoScrollToggle,
          const SizedBox(height: AppSpacing.sm),
          highlightToggle,
        ] else
          Row(
            spacing: AppSpacing.xl,
            children: [
              Expanded(child: autoScrollToggle),
              Expanded(child: highlightToggle),
            ],
          ),
      ],
    );
  }
}
