import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_state.dart';
import 'package:tawaq/feature/quran/domain/services/recitation_range.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';

/// Projects playback highlighting into the mounted Quran reader only.
///
/// A reader [openedOnPage] stays there until the recitation moves on.
///
/// Someone who turns to another page is left there, and gets true from this.
/// The reader follows again once the ayah being recited is on the open pages,
/// whether they went back to it or the recitation caught up.
bool useQuranPlaybackFollower(WidgetRef ref, {required bool openedOnPage}) {
  final controller = ref.watch(quranMushafControllerProvider);
  final target = ref.watch(
    recitationControllerProvider.select((s) => (s.surah, s.currentAyah)),
  );
  final preferences = ref.watch(recitationSettingsProvider).value;
  final highlight = preferences?.highlightAyah ?? true;
  final autoScroll = preferences?.autoScroll ?? true;
  final leftAlone = useRef(openedOnPage ? target : null);

  // The page being recited, and whether another one is open.
  final recited = useRef<int?>(null);
  final previous = useRef<(int, int)?>(null);
  final away = useState(false);
  void look() {
    final page = recited.value;
    final (first, second) = controller.currentPages;
    away.value = page != null && page != first && page != second;
  }

  useEffect(() {
    void onPage() => look();
    controller.page.addListener(onPage);
    return () => controller.page.removeListener(onPage);
  }, [controller]);

  useEffect(() {
    final (surah, number) = target;
    if (surah == null || number == null || (!highlight && !autoScroll)) {
      return null;
    }
    if (target == leftAlone.value) return null;
    leftAlone.value = null;
    final before = previous.value;
    previous.value = (surah, number);
    // What the person started or moved to is somewhere they asked to be.
    final carriedOn =
        before != null &&
        isNextInRecitation(
          before,
          (surah, number),
          state: ref.read(recitationControllerProvider),
          lastAyah: controller.getSurahSync(before.$1)?.ayahCount,
        );
    var cancelled = false;
    unawaited(
      Future<void>(() async {
        final ayah = await mushafAyahOrNull(controller, surah, number);
        if (cancelled || ayah == null) return;
        final stay = autoScroll && away.value && carriedOn;
        recited.value = ayah.page;
        look();
        if (stay && away.value) return;
        if (highlight) {
          ref.read(quranSelectedAyahIdProvider.notifier).select(ayah.ayahId);
        }
        if (autoScroll) {
          await controller.jumpToAyah(ayah.ayahId, select: highlight);
        }
      }),
    );
    return () => cancelled = true;
  }, [controller, target, highlight, autoScroll]);

  return autoScroll && target.$2 != null && away.value;
}

/// Whether playback went from [before] to [after] by itself.
///
/// [lastAyah] is the number of the last ayah in the surah of [before].
@visibleForTesting
bool isNextInRecitation(
  (int, int) before,
  (int, int) after, {
  required RecitationState state,
  required int? lastAyah,
}) {
  final (surah, ayah) = before;
  if (after == (surah, ayah + 1)) return true;
  // On to the next surah, or the same one over again.
  if (ayah == lastAyah && (after == (surah + 1, 1) || after == (surah, 1))) {
    return true;
  }
  // A range that repeats.
  final from = state.rangeFrom;
  final to = state.rangeTo;
  return from != null &&
      to != null &&
      before == (to.surah, to.ayah) &&
      after == (from.surah, from.ayah);
}
