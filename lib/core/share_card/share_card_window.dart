import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/core/share_card/share_card_drag.dart';
import 'package:tawaq/core/share_card/share_card_files.dart';
import 'package:tawaq/core/share_card/share_card_look.dart';
import 'package:tawaq/core/share_card/share_card_preview.dart';
import 'package:tawaq/core/share_card/share_card_set.dart';
import 'package:tawaq/core/share_card/share_look_picker.dart';
import 'package:tawaq/core/share_card/share_look_provider.dart';
import 'package:tawaq/core/utils/clipboard_image.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/utils/share_card_export.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/segmented_choice.dart';
import 'package:tawaq/core/widgets/share_card_dialog_layout.dart';
import 'package:tawaq/theme/theme.dart';

/// What kept a share window from having something to share.
class ShareProblem {
  /// Creates a problem.
  const new(this.message, this.onRetry);

  /// Says what went wrong.
  final String message;

  /// Tries again.
  final VoidCallback onRetry;
}

/// The window every share starts in.
///
/// A feature says what is shared and which details may be left out. The window
/// does the rest the same way for all of them: the look, turning the cards,
/// copying, saving and dragging.
class ShareCardWindow extends ConsumerStatefulWidget {
  /// Creates a [ShareCardWindow].
  const new({
    required this.title,
    required this.content,
    required this.fileName,
    required this.loading,
    this.plainText,
    this.look,
    this.lead,
    this.options,
    this.problem,
    super.key,
  });

  /// Heading of the window.
  final String title;

  /// What is shared. Null while it loads. The cards are laid out again when
  /// another object is given.
  final ShareCardContent? content;

  /// Whether [content] is about to be replaced, because the person chose
  /// something else. It stays in view, but cannot be shared any more.
  final bool loading;

  /// Name of the saved files, without an ending.
  final String fileName;

  /// The text to copy, when it is not the text of [content]. It can be copied
  /// even when there is no card.
  final String? plainText;

  /// The look that suits the content, such as dawn for the morning adhkar.
  /// When null, the last one picked, or the one closest to the app's theme.
  final ShareCardLook? look;

  /// Chooses what is shared.
  final Widget? lead;

  /// The details that may be left out.
  final Widget? options;

  /// Why there is nothing to share, or why a detail is missing.
  final ShareProblem? problem;

  @override
  ConsumerState<ShareCardWindow> createState() => _ShareCardWindowState();
}

class _ShareCardWindowState extends ConsumerState<ShareCardWindow> {
  static const _scales = [0.8, 1.0, 1.3, 1.6];

  ShareCardSet? _set;
  ShareCardColors? _colors;

  /// The look and the palette that [_colors] were made from.
  (ShareCardLook, FColors)? _colorSource;
  ShareCardLook? _picked;
  int _page = 0;
  double _textScale = 1;

  /// Newer than the layout or export that was started with an older number.
  int _epoch = 0;
  bool _composing = false;
  bool _failed = false;

  /// How far an export is, from 0 to 1. Null when there is none.
  double? _progress;
  ShareCardFiles? _job;
  List<File> _saved = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _recolour();
    if (_set == null && !_composing) unawaited(_compose());
  }

  @override
  void didUpdateWidget(ShareCardWindow old) {
    super.didUpdateWidget(old);
    if (!identical(old.content, widget.content)) {
      unawaited(_compose());
    }
    if (old.look != widget.look) _recolour();
  }

  @override
  void dispose() {
    _epoch++;
    _job?.cancel();
    super.dispose();
  }

  ShareCardLook get _look =>
      _picked ??
      widget.look ??
      ref.read(pickedShareLookProvider) ??
      ShareCardLook.matching(context.theme);

  void _recolour() {
    final theme = context.theme;
    final source = (_look, theme.colors);
    // A resized window keeps its colours, and the files saved in them.
    if (source == _colorSource) return;
    _colorSource = source;
    final colors = _colors = ShareCardColors.of(theme, _look);
    _set = _set?.recoloured(colors);
    _saved = const [];
  }

  void _pick(ShareCardLook look) {
    ref.read(pickedShareLookProvider.notifier).pick(look);
    setState(() {
      _picked = look;
      _recolour();
    });
  }

  Future<void> _compose() async {
    final epoch = ++_epoch;
    final content = widget.content;
    _saved = const [];
    _failed = false;
    if (content == null) {
      _set = null;
      _composing = false;
      return;
    }
    _composing = true;
    final kept = _set;
    try {
      final set = await ShareCardSet.compose(
        content: content,
        colors: _colors!,
        l10n: context.l10n,
        textScale: content.isBooklet ? _textScale : 1,
        cancelled: () => epoch != _epoch,
      );
      if (epoch != _epoch) return;
      setState(() {
        // The look may have changed in the meantime.
        _set = set.recoloured(_colors!);
        _composing = false;
        _page = kept?.pages.length == set.pages.length ? _page : 0;
      });
    } on ShareCardCancelled {
      // A newer layout is on its way.
    } on Object catch (error, stack) {
      _report('Share card layout failed', error, stack);
      if (epoch != _epoch) return;
      setState(() {
        _set = null;
        _composing = false;
        _failed = true;
      });
    }
  }

  void _report(String message, Object error, StackTrace stack) =>
      ref.read(loggerProvider).e(message, error: error, stackTrace: stack);

  void _toast(String message, {bool failed = false}) {
    if (!mounted) return;
    showFToast(
      context: context,
      variant: failed ? .destructive : .primary,
      icon: Icon(failed ? FLucideIcons.circleX : FLucideIcons.circleCheck),
      title: Text(message),
    );
  }

  Future<void> _copyText() async {
    final l10n = context.l10n;
    try {
      await Clipboard.setData(
        ClipboardData(text: widget.plainText ?? widget.content!.plainText),
      );
      _toast(l10n.shareTextCopied);
    } on Object catch (error, stack) {
      _report('Copying shared text failed', error, stack);
      _toast(l10n.shareTextCopyFailed, failed: true);
    }
  }

  Future<void> _copyImage() async {
    final l10n = context.l10n;
    await _export(l10n.shareImageExportFailed, (set) async {
      final failure = await copyPngToClipboard(
        await set.png(_page),
        l10n: l10n,
      );
      _toast(failure ?? l10n.shareImageCopied, failed: failure != null);
    });
  }

  Future<void> _save({required bool pdf}) async {
    final l10n = context.l10n;
    await _export(l10n.prayerCalendarExportFailed, (set) async {
      final job = _job = ShareCardFiles(set, name: widget.fileName);
      final epoch = _epoch;
      void progress(double done) {
        if (mounted) setState(() => _progress = done);
      }

      final files = await exportFiles(
        (directory) async => pdf
            ? [await job.pdf(directory, onProgress: progress)]
            : await job.images(directory, onProgress: progress),
      );
      if (!mounted) return;
      // The cards may have changed while these were written.
      if (files.length > 1 && epoch == _epoch) _saved = files;
      showSavedFileToast(
        context: context,
        file: files.first,
        inFolder: files.length > 1,
        title: pdf
            ? l10n.sharePdfSaved
            : files.length > 1
            ? l10n.shareImagesSaved(files.length)
            : l10n.shareImageSavedTitle,
        primaryColor: context.theme.colors.primary,
        l10n: l10n,
      );
    });
  }

  Future<void> _export(
    String failure,
    Future<void> Function(ShareCardSet set) work,
  ) async {
    final set = _set;
    if (set == null || _progress != null) return;
    setState(() => _progress = 0);
    try {
      await work(set);
    } on ShareCardCancelled {
      // The person stopped it.
    } on Object catch (error, stack) {
      _report('Share card export failed', error, stack);
      _toast(failure, failed: true);
    } finally {
      _job = null;
      if (mounted) setState(() => _progress = null);
    }
  }

  void _turn(int by) {
    final last = (_set?.pages.length ?? 1) - 1;
    final next = (_page + by).clamp(0, last);
    if (next != _page) setState(() => _page = next);
  }

  /// The arrow keys turn the cards, unless a text is being edited.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final by = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => -1,
      LogicalKeyboardKey.arrowRight => 1,
      _ => 0,
    };
    if (by == 0 ||
        event is KeyUpEvent ||
        (_set?.pages.length ?? 1) < 2 ||
        primaryFocus?.context?.findAncestorWidgetOfExactType<EditableText>() !=
            null) {
      return KeyEventResult.ignored;
    }
    _turn(Directionality.of(context) == TextDirection.rtl ? -by : by);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final set = _set;
    final many = set != null && set.pages.length > 1;
    // One card is done in a moment. To swap the buttons for that long would
    // only make them flicker. The cards on show may have changed since.
    final busy = _progress != null && (_job?.set.pages.length ?? 0) > 1;
    final ready =
        set != null && !_composing && !widget.loading && widget.problem == null;
    final hasText =
        widget.plainText != null ||
        (widget.content != null && !widget.loading && widget.problem == null);
    final problem =
        widget.problem ??
        (_failed
            ? ShareProblem(
                l10n.shareCouldNotCreateImage,
                () => setState(() => unawaited(_compose())),
              )
            : null);

    return PopScope(
      onPopInvokedWithResult: (popped, _) {
        if (popped) _job?.cancel();
      },
      child: Focus(
        autofocus: true,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: ShareCardDialog(
          title: widget.title,
          actions: busy
              ? [
                  FButton(
                    variant: .outline,
                    mainAxisSize: MainAxisSize.min,
                    onPress: _job!.cancel,
                    child: Text(l10n.cancel),
                  ),
                ]
              : [
                  FButton(
                    variant: .ghost,
                    mainAxisSize: MainAxisSize.min,
                    onPress: hasText ? _copyText : null,
                    child: Text(l10n.menuCopyText),
                  ),
                  FButton(
                    variant: .outline,
                    mainAxisSize: MainAxisSize.min,
                    onPress: ready ? () => unawaited(_save(pdf: true)) : null,
                    child: Text(l10n.fortressSavePdf),
                  ),
                  FButton(
                    variant: .outline,
                    mainAxisSize: MainAxisSize.min,
                    onPress: ready ? () => unawaited(_save(pdf: false)) : null,
                    child: Text(
                      many
                          ? l10n.shareSaveImages(set.pages.length)
                          : l10n.shareSaveImage,
                    ),
                  ),
                  FButton(
                    mainAxisSize: MainAxisSize.min,
                    onPress: ready ? _copyImage : null,
                    child: Text(l10n.shareCopyImage),
                  ),
                ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              Expanded(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: ShareCardDialogLayout(
                        preview: _preview(problem, ready: ready),
                        settings: _settings(busy),
                      ),
                    ),
                    // In the margin under the card, so that nothing moves when
                    // an export starts.
                    if (busy)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: -AppSpacing.md,
                        child: FDeterminateProgress(
                          value: _progress!,
                          semanticsLabel: l10n.fortressPreparingPages,
                        ),
                      ),
                  ],
                ),
              ),
              if (problem != null && set != null)
                InlineError(message: problem.message, onRetry: problem.onRetry),
            ],
          ),
        ),
      ),
    );
  }

  Widget _settings(bool busy) {
    final l10n = context.l10n;
    final theme = context.theme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        ?widget.lead,
        ShareLookPicker(value: _look, onChange: busy ? null : _pick),
        if (widget.content?.isBooklet ?? false)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              Text(
                l10n.fortressExportTextSize,
                style: theme.typography.body.sm.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              SegmentedChoice<double>(
                value: _textScale,
                onChange: busy
                    ? null
                    : (scale) {
                        setState(() => _textScale = scale);
                        unawaited(_compose());
                      },
                options: [
                  for (final scale in _scales)
                    SegmentedOption(
                      value: scale,
                      label: localizedDigits(l10n, '${(scale * 100).round()}%'),
                    ),
                ],
              ),
            ],
          ),
        // Last, since it is the one that may be too long for the window.
        ?widget.options,
      ],
    );
  }

  Widget _preview(ShareProblem? problem, {required bool ready}) {
    final l10n = context.l10n;
    final theme = context.theme;
    final set = _set;
    if (set == null) {
      return problem == null
          ? const FCircularProgress.loader()
          : ErrorStatePanel(
              message: problem.message,
              retryLabel: l10n.retryAction,
              onRetry: problem.onRetry,
            );
    }
    final total = set.pages.length;
    final page = _page.clamp(0, total - 1);
    final card = AnimatedSwitcher(
      duration: reduceMotion(context) ? Duration.zero : theme.durations.fast,
      // The new card appears over the old one. If both faded, the window would
      // shine through for a moment.
      switchOutCurve: const Threshold(0),
      child: DecoratedBox(
        key: ValueKey((set, page)),
        decoration: const BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Color(0x40000000),
              blurRadius: 24,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: AspectRatio(
          aspectRatio: ShareCardSet.size.aspectRatio,
          child: ShareCardPreview(set: set, index: page),
        ),
      ),
    );
    return Column(
      spacing: AppSpacing.md,
      children: [
        Expanded(
          child: Center(
            child: ShareCardDrag(
              name: ShareCardFiles.safeName(
                total == 1 ? widget.fileName : '${widget.fileName} ${page + 1}',
              ),
              png: ready ? () => set.png(page) : null,
              child: card,
            ),
          ),
        ),
        if (total > 1)
          // A narrow window has the button for the whole set under the counter.
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.sm,
                children: [
                  FButton.icon(
                    variant: .ghost,
                    size: .sm,
                    semanticsLabel: l10n.fortressPrevious,
                    onPress: page > 0 ? () => _turn(-1) : null,
                    child: theme.icons.chevronLeft(context),
                  ),
                  Flexible(
                    child: Text(
                      l10n.sharePosition(page + 1, total),
                      textAlign: TextAlign.center,
                      style: theme.typography.body.sm.copyWith(
                        color: theme.colors.mutedForeground,
                      ),
                    ),
                  ),
                  FButton.icon(
                    variant: .ghost,
                    size: .sm,
                    semanticsLabel: l10n.next,
                    onPress: page < total - 1 ? () => _turn(1) : null,
                    child: theme.icons.chevronRight(context),
                  ),
                ],
              ),
              if (ready && _saved.isNotEmpty)
                ShareFilesDrag(
                  files: _saved,
                  child: FButton(
                    variant: .outline,
                    size: .sm,
                    mainAxisSize: MainAxisSize.min,
                    prefix: const Icon(FLucideIcons.grip, size: 16),
                    onPress: () {},
                    child: Text(l10n.shareDragImages(_saved.length)),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
