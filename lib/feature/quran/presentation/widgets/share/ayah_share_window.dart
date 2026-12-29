import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/share_card/share_card_content.dart';
import 'package:tawaq/core/share_card/share_card_window.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/widgets/whole_number_field.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_editions.dart';
import 'package:tawaq/feature/quran/presentation/models/ayah_share_include.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/translation_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/surah_selector.dart';
import 'package:tawaq/feature/quran/presentation/widgets/share/ayah_share_content.dart';
import 'package:tawaq/theme/theme.dart';

/// Opens the share window on [ayah].
Future<void> showAyahShareDialog(BuildContext context, {required Ayah ayah}) =>
    showAppDialog<void>(
      context: context,
      builder: (_) => AyahShareWindow(ayah: ayah),
    );

/// Shares an ayah, or a range of ayat.
class AyahShareWindow extends HookConsumerWidget {
  /// Creates an [AyahShareWindow].
  const new({required this.ayah, super.key});

  /// The ayah the window opened on.
  final Ayah ayah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isArabic = context.isArabic;
    final controller = ref.watch(quranMushafControllerProvider);
    final opened = AyahReference(
      surah: ayah.surahNumber,
      ayah: ayah.numberInSurah,
    );
    final range = useState((opened, opened));
    final attempt = useState(0);
    final edition = ref.watch(
      quranScreenSettingsProvider.select(
        (s) => s.value?.selectedTranslation ?? kDefaultTranslation,
      ),
    );
    // Null when the edition was never downloaded.
    final hasTranslation =
        ref
            .watch(ayahTranslationProvider(edition, opened.surah, opened.ayah))
            .value !=
        null;
    final includes = useState({
      AyahShareInclude.surahHeader,
      AyahShareInclude.basmalah,
      if (!isArabic) AyahShareInclude.translation,
      AyahShareInclude.appName,
    });
    final (from, to) = range.value;
    final passages = [
      for (var surah = from.surah; surah <= to.surah; surah++)
        (
          surah: surah,
          first: surah == from.surah ? from.ayah : 1,
          last: surah == to.surah
              ? to.ayah
              : MushafConstants.ayahsInSurah(surah),
        ),
    ];
    final opensSurah = passages.any(
      (p) => p.first == 1 && p.surah != 1 && p.surah != 9,
    );
    final translated =
        hasTranslation && includes.value.contains(AyahShareInclude.translation);
    final meanings = [
      if (translated)
        for (final p in passages)
          ayatTranslationProvider(edition, p.surah, p.first, p.last),
    ];
    final texts = [for (final meaning in meanings) ref.watch(meaning)];
    final waiting = texts.any((text) => text.isLoading);

    Future<ShareCardContent> load() async {
      final ayat = await Future.wait([
        for (final p in passages)
          for (var i = p.first; i <= p.last; i++)
            controller.getAyahBySurah(p.surah, i),
      ]);
      final surahs = {
        for (final p in passages)
          p.surah:
              (controller.getSurahSync(p.surah) ??
              await controller.getSurah(p.surah))!,
      };
      final showBasmalah =
          opensSurah && includes.value.contains(AyahShareInclude.basmalah);
      return ayahShareContent(
        ayat: ayat,
        surahs: surahs,
        basmalah: showBasmalah
            ? (
                glyphs: controller.basmalah ?? await controller.getBasmalah(),
                // The first ayah of the Quran is the basmalah.
                text: (await controller.getAyahBySurah(1, 1)).textPlain ?? '',
              )
            : (glyphs: '', text: ''),
        l10n: l10n,
        showSurahName: includes.value.contains(AyahShareInclude.surahHeader),
        showBasmalah: showBasmalah,
        showAppName: includes.value.contains(AyahShareInclude.appName),
        translation: translated
            ? AyahShareTranslation(
                texts: [
                  for (final text in texts)
                    for (final meaning
                        in text.value ??
                            (throw StateError('No translation of these ayat')))
                      (text: meaning.text, notes: meaning.notes),
                ],
                credit: edition.label(isArabic: isArabic),
                label: l10n.hadithFieldLabel(l10n.translation),
                direction: edition.isRtl
                    ? TextDirection.rtl
                    : TextDirection.ltr,
              )
            : null,
      );
    }

    final loaded = useFuture(
      useMemoized(() => waiting ? null : load(), [
        controller,
        range.value,
        // A new set each time a detail is turned on or off.
        includes.value,
        waiting,
        // The translation may be updated while the window is open.
        for (final text in texts) text.value,
        edition.id,
        attempt.value,
        l10n.localeName,
      ]),
    );
    final loading = loaded.connectionState != ConnectionState.done;
    String nameOf(int surah) =>
        controller.getSurahSync(surah)?.localizedName(arabic: isArabic) ??
        l10n.surahNameDefault(surah);
    final position = from == to ? '${from.ayah}' : '${from.ayah}-${to.ayah}';

    return ShareCardWindow(
      title: l10n.shareVerses,
      fileName: from.surah == to.surah
          ? '${nameOf(from.surah)} $position'
          : '${nameOf(from.surah)} ${from.ayah} - '
                '${nameOf(to.surah)} ${to.ayah}',
      content: loaded.data,
      loading: loading,
      problem: loaded.hasError && !loading
          ? ShareProblem(l10n.sharePageLoadFailed, () {
              meanings.forEach(ref.invalidate);
              attempt.value++;
            })
          : null,
      lead: _RangeFields(
        from: from,
        to: to,
        onChange: (from, to) => range.value = (from, to),
      ),
      options: FSelectTileGroup<AyahShareInclude>(
        label: Text(l10n.shareIncludeInImage),
        control: .lifted(
          value: includes.value,
          onChange: (next) => includes.value = {...next},
        ),
        children: [
          FSelectTile.suffix(
            value: AyahShareInclude.surahHeader,
            title: Text(l10n.shareSurahHeader),
          ),
          if (opensSurah)
            FSelectTile.suffix(
              value: AyahShareInclude.basmalah,
              title: Text(l10n.shareBasmalah),
            ),
          if (hasTranslation)
            FSelectTile.suffix(
              value: AyahShareInclude.translation,
              title: Text(l10n.translation),
              subtitle: Text(edition.label(isArabic: isArabic)),
            ),
          FSelectTile.suffix(
            value: AyahShareInclude.appName,
            title: Text(l10n.shareAppName),
          ),
        ],
      ),
    );
  }
}

/// The first and the last ayah.
class _RangeFields extends StatefulWidget {
  const new({required this.from, required this.to, required this.onChange});

  final AyahReference from;
  final AyahReference to;
  final void Function(AyahReference from, AyahReference to) onChange;

  @override
  State<_RangeFields> createState() => _RangeFieldsState();
}

class _RangeFieldsState extends State<_RangeFields> {
  Timer? _settle;

  /// Changes when a field must show a number nobody typed into it.
  int _fresh = 0;

  @override
  void dispose() {
    _settle?.cancel();
    super.dispose();
  }

  /// Takes a number at once, unless it turns the range around. Then it may be
  /// half typed, so the other end follows only after a pause.
  void _type(AyahReference from, AyahReference to, {required bool keepFrom}) {
    _settle?.cancel();
    if (from.compareTo(to) <= 0) {
      widget.onChange(from, to);
      return;
    }
    _settle = Timer(const Duration(milliseconds: 700), () {
      setState(() => _fresh++);
      keepFrom ? widget.onChange(from, from) : widget.onChange(to, to);
    });
  }

  /// Goes to the start of [surah], or to its end for the last ayah. The other
  /// end follows when it would be on the wrong side.
  void _pick(int surah, {required bool first}) {
    _settle?.cancel();
    setState(() => _fresh++);
    var from = first ? AyahReference(surah: surah, ayah: 1) : widget.from;
    var to = first
        ? widget.to
        : AyahReference(
            surah: surah,
            ayah: MushafConstants.ayahsInSurah(surah),
          );
    if (from.compareTo(to) > 0) {
      first ? to = from : from = AyahReference(surah: surah, ayah: 1);
    }
    widget.onChange(from, to);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (from, to) = (widget.from, widget.to);
    Widget end(
      AyahReference at, {
      required bool first,
      required String heading,
      required String surahLabel,
      required String ayahLabel,
      required ValueChanged<int> onType,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        Text(
          heading,
          style: context.theme.typography.body.sm.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        Row(
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: SurahSearchSelect(
                value: at.surah,
                label: surahLabel,
                showLabel: false,
                size: .sm,
                onChanged: (surah) => _pick(surah, first: first),
              ),
            ),
            WholeNumberField(
              key: ValueKey('share-$first-$_fresh'),
              label: ayahLabel,
              value: at.ayah,
              max: MushafConstants.ayahsInSurah(at.surah),
              onChanged: (ayah) {
                if (ayah != null) onType(ayah);
              },
            ),
          ],
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        end(
          from,
          first: true,
          heading: l10n.quranRangeFromShort,
          surahLabel: l10n.quranRangeFromSurah,
          ayahLabel: l10n.shareFromAyah,
          onType: (ayah) => _type(
            AyahReference(surah: from.surah, ayah: ayah),
            to,
            keepFrom: true,
          ),
        ),
        end(
          to,
          first: false,
          heading: l10n.quranRangeToShort,
          surahLabel: l10n.quranRangeToSurah,
          ayahLabel: l10n.shareToAyah,
          onType: (ayah) => _type(
            from,
            AyahReference(surah: to.surah, ayah: ayah),
            keepFrom: false,
          ),
        ),
      ],
    );
  }
}
