part of 'recitation_drawer.dart';

/// The recitation as large text that follows the reciter.
///
/// Covers everything under the title bar while [listeningViewProvider] is on.
class ListeningViewOverlay extends HookConsumerWidget {
  /// Creates the overlay.
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(listeningViewProvider);
    final session = ref.watch(
      recitationControllerProvider.select(
        (p) =>
            (surah: p.surah, moshaf: p.moshaf?.name, segment: p.currentSegment),
      ),
    );
    final surah = session.surah;
    // The ayah text is the Hafs reading. Under another riwayah it would show
    // words the reciter does not say.
    final readable =
        surah != null && seekBarShowsUthmaniExcerpt(session.moshaf);
    useEffect(() {
      if (!open || readable) return null;
      final view = ref.read(listeningViewProvider.notifier);
      WidgetsBinding.instance.addPostFrameCallback((_) => view.close());
      return null;
    }, [open, readable]);

    return AnimatedSwitcher(
      // Quick, so the light page does not pass through grey to the night sky.
      duration: reduceMotion(context)
          ? Duration.zero
          : context.theme.durations.fast,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: open && readable
          ? _ListeningView(
              key: const ValueKey('listening-view'),
              surah: surah,
              firstAyah: session.segment?.startAyah ?? 1,
              lastAyah: session.segment?.endAyah,
            )
          : const SizedBox.shrink(),
    );
  }
}

class _ListeningView extends HookConsumerWidget {
  const new({
    required this.surah,
    required this.firstAyah,
    required this.lastAyah,
    super.key,
  });

  final int surah;
  final int firstAyah;

  /// Null when the recitation runs to the end of the surah.
  final int? lastAyah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = context.theme;
    final touch = context.platformVariant.touch;
    final theme = useMemoized(() => buildSkyTheme(base, touch: touch), [
      base,
      touch,
    ]);
    final l10n = context.l10n;
    final close = ref.read(listeningViewProvider.notifier).close;
    // Read when built, not when the key comes: the player closes on the same
    // key press, a moment earlier.
    final playerOpen = useRef(false)
      ..value = ref.watch(recitationDrawerProvider);

    useEffect(() {
      bool onKey(KeyEvent event) {
        if (event is! KeyDownEvent ||
            playerOpen.value ||
            ModalRoute.of(context)?.isCurrent == false) {
          return false;
        }
        if (event.logicalKey != LogicalKeyboardKey.escape) return false;
        close();
        return true;
      }

      HardwareKeyboard.instance.addHandler(onKey);
      return () => HardwareKeyboard.instance.removeHandler(onKey);
    }, const []);

    // A short window keeps its room for the ayat.
    final short = MediaQuery.sizeOf(context).height < 640;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.space): () => unawaited(
          ref.read(recitationControllerProvider.notifier).togglePlayPause(),
        ),
      },
      child: FTheme(
        data: theme,
        child: Focus(
          autofocus: true,
          child: SkyBackdrop(
            borderRadius: BorderRadius.zero,
            light: Alignment.topCenter,
            child: AnimationEntry(
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _RecitedText(
                          surah: surah,
                          firstAyah: firstAyah,
                          lastAyah: lastAyah,
                        ),
                      ),
                      if (!context.isArabic && !short)
                        _RecitedMeaning(surah: surah),
                      Center(
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 680),
                          margin: const EdgeInsets.all(AppSpacing.lg),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xl,
                            vertical: AppSpacing.lg,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colors.card,
                            border: Border.all(
                              color: theme.surfaces.skyInk.withValues(
                                alpha: 0.1,
                              ),
                            ),
                            borderRadius: theme.radii.xl,
                          ),
                          child: const _DrawerTransportSection(),
                        ),
                      ),
                    ],
                  ),
                  PositionedDirectional(
                    // Where the adhkar and tasbih readers have theirs.
                    top: AppSpacing.md,
                    start: AppSpacing.lg,
                    child: FButton.icon(
                      key: const ValueKey('listening-view-close'),
                      variant: .ghost,
                      semanticsLabel: l10n.close,
                      onPress: close,
                      child: const Icon(FLucideIcons.x),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The ayat of the recitation, with the recited one lit and kept in view.
class _RecitedText extends HookConsumerWidget {
  const new({
    required this.surah,
    required this.firstAyah,
    required this.lastAyah,
  });

  final int surah;
  final int firstAyah;
  final int? lastAyah;

  /// Where the recited ayah rests, from the top of the screen.
  static const _rest = 0.4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final l10n = context.l10n;
    final mushaf = ref.watch(quranMushafControllerProvider);
    final last = lastAyah ?? mushaf.getSurahSync(surah)?.ayahCount;
    final ayat = useFuture(
      useMemoized(
        () => Future.wait([
          if (last != null)
            for (var ayah = firstAyah; ayah <= last; ayah++)
              mushaf.getAyahBySurah(surah, ayah),
        ]),
        [mushaf, surah, firstAyah, last],
      ),
      preserveState: false,
    ).data;
    final playing = ref.watch(
      recitationControllerProvider.select((p) => p.currentAyah),
    );
    final hasTiming = ref.watch(recitationHasAyahTimingProvider);
    if (ayat == null || ayat.isEmpty) return const SizedBox.shrink();

    return AnimationEntry(
      key: ValueKey((surah, firstAyah, last)),
      child: _FollowedList(
        length: ayat.length,
        current: ((playing ?? firstAyah) - firstAyah).clamp(0, ayat.length - 1),
        rest: _rest,
        header: _SurahOpening(surah: surah, fromStart: firstAyah == 1),
        backLabel: l10n.quranBackToPlayingAyah,
        itemBuilder: (context, index) {
          final ayah = ayat[index];
          return _RecitedAyah(
            ayah: ayah,
            // Without timings no single ayah is known to be recited.
            lit: playing == null || ayah.numberInSurah == playing,
            onPress: hasTiming
                ? () {
                    final controller = ref.read(
                      recitationControllerProvider.notifier,
                    );
                    final start = controller.currentTiming
                        ?.forAyah(ayah.numberInSurah)
                        ?.startMs;
                    if (start == null) return;
                    unawaited(controller.seekTo(Duration(milliseconds: start)));
                  }
                : null,
            theme: theme,
          );
        },
      ),
    );
  }
}

/// A list that keeps item [current] in view until the person scrolls it away.
///
/// The list is built outwards from one item, so a jump to a distant ayah of a
/// long surah lays out one screen of text and not everything before it.
class _FollowedList extends StatefulWidget {
  const new({
    required this.length,
    required this.current,
    required this.rest,
    required this.header,
    required this.backLabel,
    required this.itemBuilder,
  });

  final int length;
  final int current;
  final double rest;
  final Widget header;
  final String backLabel;
  final IndexedWidgetBuilder itemBuilder;

  @override
  State<_FollowedList> createState() => _FollowedListState();
}

class _FollowedListState extends State<_FollowedList> {
  final _scroll = ScrollController();
  final _viewport = GlobalKey();
  late int _origin = widget.current;
  var _items = <int, GlobalKey>{};
  var _center = GlobalKey();
  bool _away = false;

  /// Share of the height that fades out at each end.
  static const _faded = 0.12;

  @override
  void initState() {
    super.initState();
    _afterFrame(() => _reveal(Duration.zero));
  }

  @override
  void didUpdateWidget(_FollowedList old) {
    super.didUpdateWidget(old);
    if (old.current != widget.current && !_away) _follow();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _afterFrame(VoidCallback action) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) action();
      });

  /// Brings the current item to rest, rebuilding around it when it is far.
  void _follow() {
    if (_items[widget.current]?.currentContext == null) {
      _origin = widget.current;
      _items = {};
      _center = GlobalKey();
      if (_scroll.hasClients) _scroll.jumpTo(0);
      _afterFrame(() => _reveal(Duration.zero));
      return;
    }
    _afterFrame(
      () => _reveal(
        reduceMotion(context) ? Duration.zero : context.theme.durations.slow,
      ),
    );
  }

  void _reveal(Duration duration) {
    final item = _items[widget.current]?.currentContext;
    final height = item?.size?.height;
    if (item == null || height == null) return;
    // The recitation opens with the surah's name, whole and in view, when the
    // first ayah still fits under it.
    final box = item.findRenderObject();
    if (widget.current == 0 && box != null) {
      final under = RenderAbstractViewport.of(box)
          .getOffsetToReveal(box, 1 - _faded)
          .offset;
      final top = _scroll.position.minScrollExtent;
      if (under <= top) {
        if (duration == Duration.zero) {
          _scroll.jumpTo(top);
        } else {
          unawaited(
            _scroll.animateTo(
              top,
              duration: duration,
              curve: Curves.easeInOutCubic,
            ),
          );
        }
        return;
      }
    }
    // An ayah taller than the screen starts at its first line.
    final fits = height < _scroll.position.viewportDimension;
    unawaited(
      Scrollable.ensureVisible(
        item,
        alignment: fits ? widget.rest : 0,
        duration: duration,
        curve: Curves.easeInOutCubic,
      ),
    );
  }

  bool get _currentOnScreen {
    final item = _items[widget.current]?.currentContext?.findRenderObject();
    final viewport = _viewport.currentContext?.findRenderObject();
    if (item is! RenderBox || viewport is! RenderBox) return false;
    final top = item.localToGlobal(Offset.zero, ancestor: viewport).dy;
    return top < viewport.size.height && top + item.size.height > 0;
  }

  bool _onScroll(ScrollUpdateNotification notification) {
    if (_scroll.position.userScrollDirection == ScrollDirection.idle) {
      return false;
    }
    // The items move when the next frame lays them out, not on the scroll.
    _afterFrame(() {
      final away = !_currentOnScreen;
      if (away != _away) setState(() => _away = away);
    });
    return false;
  }

  Widget _item(BuildContext context, int index) => KeyedSubtree(
    key: _items.putIfAbsent(index, GlobalKey.new),
    child: widget.itemBuilder(context, index),
  );

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return Stack(
      children: [
        NotificationListener<ScrollUpdateNotification>(
          onNotification: _onScroll,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black,
                Colors.black,
                Colors.transparent,
              ],
              stops: [0, _faded, 1 - _faded, 1],
            ).createShader(bounds),
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context)
                  .copyWith(scrollbars: false),
              child: CustomScrollView(
                key: _viewport,
                controller: _scroll,
                center: _center,
                slivers: [
                  SliverToBoxAdapter(child: widget.header),
                  SliverList.builder(
                    itemCount: _origin,
                    itemBuilder: (context, index) =>
                        _item(context, _origin - 1 - index),
                  ),
                  SliverList.builder(
                    key: _center,
                    itemCount: widget.length - _origin,
                    itemBuilder: (context, index) =>
                        _item(context, _origin + index),
                  ),
                  // Lets the last ayah rise to where the others rest.
                  const SliverToBoxAdapter(child: SizedBox(height: 240)),
                ],
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: AnimatedSwitcher(
            duration: reduceMotion(context)
                ? Duration.zero
                : theme.durations.fast,
            child: _away
                ? Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: FButton(
                      key: const ValueKey('listening-view-back'),
                      variant: .secondary,
                      mainAxisSize: MainAxisSize.min,
                      onPress: () {
                        setState(() => _away = false);
                        _follow();
                      },
                      prefix: const Icon(FLucideIcons.locateFixed),
                      child: Text(widget.backLabel),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

/// The surah's name, and the basmalah when the recitation opens the surah.
class _SurahOpening extends StatelessWidget {
  const new({required this.surah, required this.fromStart});

  final int surah;
  final bool fromStart;

  @override
  Widget build(BuildContext context) {
    final ink = context.theme.surfaces.skyInk;
    // A short window keeps the first ayah under the name.
    final short = MediaQuery.sizeOf(context).height < 800;
    return Padding(
      padding: EdgeInsets.only(top: short ? 56 : 96, bottom: AppSpacing.xl),
      child: Column(
        children: [
          SurahNameWidget.fromSurahNumber(
            surah,
            fontSize: 56,
            // The glyphs reach past the font's own line.
            textStyle: TextStyle(color: ink, height: 1.4),
          ),
          // Al-Fatihah counts it as its first ayah; At-Tawbah has none.
          if (fromStart && surah != 1 && surah != 9)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: BasmalahWidget(
                fontSize: 30,
                textStyle: TextStyle(color: ink),
              ),
            ),
        ],
      ),
    );
  }
}

class _RecitedAyah extends StatelessWidget {
  const new({
    required this.ayah,
    required this.lit,
    required this.onPress,
    required this.theme,
  });

  final Ayah ayah;
  final bool lit;
  final VoidCallback? onPress;
  final FThemeData theme;

  @override
  Widget build(BuildContext context) {
    final surfaces = theme.surfaces;
    final body = theme.typography.body;
    final size = isAtLeast(context, FBreakpoint.lg) ? body.xl5 : body.xl3;
    final text = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.md,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: AnimatedDefaultTextStyle(
            duration: reduceMotion(context)
                ? Duration.zero
                : theme.durations.normal,
            textAlign: TextAlign.center,
            style: size.copyWith(
              fontFamily: FontFamily.uthmanicHafs,
              height: 1.9,
              color: lit
                  ? surfaces.skyInk
                  // Opaque: joined letters overlap, and would show through.
                  : Color.lerp(surfaces.skyBottom, surfaces.skyInk, 0.38),
            ),
            child: Text(
              // The font draws Arabic digits as the ayah's end mark.
              '${ayah.readableText} ${ayah.numberInSurah.toHinduArabic()}',
              textDirection: TextDirection.rtl,
            ),
          ),
        ),
      ),
    );
    final onPress = this.onPress;
    if (onPress == null) return text;
    return Semantics(
      button: true,
      selected: lit,
      child: MouseClick(onClick: onPress, child: text),
    );
  }
}

/// What the recited ayah means, in the translation the reader chose.
class _RecitedMeaning extends ConsumerWidget {
  const new({required this.surah});

  final int surah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final surfaces = theme.surfaces;
    final ayah = ref.watch(
      recitationControllerProvider.select((p) => p.currentAyah),
    );
    final edition = ref.watch(
      quranScreenSettingsProvider.select(
        (s) => s.value?.selectedTranslation ?? kDefaultTranslation,
      ),
    );
    final meaning = ayah == null
        ? null
        : ref.watch(ayahTranslationProvider(edition, surah, ayah)).value;
    if (meaning == null) return const SizedBox.shrink();
    final small = theme.typography.body.xs.copyWith(
      color: surfaces.skyInkMuted,
    );
    return Center(
      child: Container(
        height: 112,
        constraints: const BoxConstraints(maxWidth: 720),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: SingleChildScrollView(
          key: ValueKey(ayah),
          child: Column(
            spacing: AppSpacing.xs,
            children: [
              Text(
                meaning.text,
                textAlign: TextAlign.center,
                textDirection: edition.isRtl
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                style: theme.typography.body.lg.copyWith(
                  height: 1.5,
                  color: surfaces.skyInk,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              if (meaning.notes case final notes?)
                Text(notes, textAlign: TextAlign.center, style: small),
              DefaultTextStyle.merge(
                textAlign: TextAlign.center,
                child: TranslationCredit(edition, style: small),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
