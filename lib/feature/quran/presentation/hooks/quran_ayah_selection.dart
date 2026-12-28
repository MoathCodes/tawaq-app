import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_screen_settings_provider.dart';

/// Keeps [MushafReaderController] highlight aligned with session selection.
void useQuranAyahSelectionSync(WidgetRef ref, {int? page}) {
  final controller = ref.watch(quranMushafControllerProvider);
  final selectedAyahId = ref.watch(quranSelectedAyahIdProvider);

  // Jump only when [page] changes — not on every rebuild.
  final opened = useRef(false);
  useEffect(() {
    if (page == null) return null;
    if (!opened.value) {
      // Before the reader is built, so it opens on this page.
      opened.value = true;
      controller.jumpToPage(page);
      return null;
    }
    // An open reader reports the turn at once, and what listens to it may not
    // change during a build.
    var current = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (current) controller.jumpToPage(page);
    });
    return () => current = false;
  }, [page, controller]);

  useEffect(() {
    if (controller.selectedAyahId == selectedAyahId) return null;
    if (selectedAyahId == null) {
      controller.clearSelection();
    } else {
      controller.selectAyah(selectedAyahId);
    }
    return null;
  }, [selectedAyahId, controller]);
}

/// Updates session ayah selection (mushaf follows via [useQuranAyahSelectionSync]).
void setQuranSelectedAyah(WidgetRef ref, Ayah? ayah) {
  ref.read(quranSelectedAyahIdProvider.notifier).select(ayah?.ayahId);
}

/// Jumps to an ayah and selects it in session + mushaf.
Future<void> jumpToQuranAyah(WidgetRef ref, Ayah ayah) async {
  final controller = ref.read(quranMushafControllerProvider);
  ref.read(quranSelectedAyahIdProvider.notifier).select(ayah.ayahId);
  await controller.jumpToAyah(ayah.ayahId, select: true);
}

/// Toggles selection for the tapped ayah across mushaf and session state.
void toggleQuranAyahSelection(WidgetRef ref, Ayah ayah) {
  final previousId = ref.read(quranSelectedAyahIdProvider);
  if (previousId == ayah.ayahId) {
    setQuranSelectedAyah(ref, null);
  } else {
    setQuranSelectedAyah(ref, ayah);
  }
}

/// Opens Study with the first visible ayah when the reader has no selection.
/// Selection is kept on the current page even if its first fragment started on
/// the previous page. A late page load never replaces a newer user selection.
Future<bool> revealQuranStudy(WidgetRef ref) async {
  try {
    if (ref.read(quranSelectedAyahIdProvider) == null) {
      final controller = ref.read(quranMushafControllerProvider);
      final pageNumber = controller.currentPage;
      final page = await controller.getPage(pageNumber);
      if (!ref.context.mounted) return false;
      if (controller.currentPage != pageNumber) return false;
      final firstId = page.surahs.expand((s) => s.ayahs).firstOrNull?.ayahId;
      if (firstId == null) throw StateError('Current Quran page has no ayah');
      final ayah = await controller.getAyah(firstId);
      if (!ref.context.mounted || controller.currentPage != pageNumber)
        return false;
      if (ref.read(quranSelectedAyahIdProvider) == null) {
        setQuranSelectedAyah(ref, ayah);
        controller.selectAyah(ayah.ayahId);
      }
    }
    if (!ref.context.mounted) return false;
    ref
        .read(quranScreenSettingsProvider.notifier)
        .setSidePanelCollapsed(collapsed: false);
    return true;
  } catch (_) {
    if (ref.context.mounted) {
      showFToast(
        context: ref.context,
        variant: .destructive,
        title: Text(ref.context.l10n.studySelectionLoadFailed),
      );
    }
    return false;
  }
}

/// Moves study-mode ayah selection by [delta] (-1 / +1), or selects the first
/// ayah on the current page when nothing is selected.
///
/// Does nothing when the reader moved on before the ayah was loaded.
Future<void> navigateStudyAyah({
  required WidgetRef ref,
  required int delta,
}) async {
  final controller = ref.read(quranMushafControllerProvider);
  final selected = ref.read(quranSelectedAyahIdProvider);
  final ayah = await (delta > 0
      ? controller.selectNextAyah()
      : controller.selectPreviousAyah());
  if (ayah == null || !ref.context.mounted) return;
  if (ref.read(quranSelectedAyahIdProvider) != selected) return;
  setQuranSelectedAyah(ref, ayah);
}

/// Study-panel ayah navigation state shared by the panel body and header.
({
  int? currentAyahId,
  bool canGoNext,
  bool canGoPrevious,
  Future<void> Function(int delta) navigateAyah,
})
useStudyAyahNavigation(WidgetRef ref) {
  final currentAyahId = ref.watch(quranSelectedAyahIdProvider);

  return (
    currentAyahId: currentAyahId,
    canGoNext:
        currentAyahId == null || currentAyahId < MushafConstants.ayahCount,
    canGoPrevious: currentAyahId == null || currentAyahId > 1,
    navigateAyah: (delta) =>
        navigateStudyAyah(ref: ref, delta: delta),
  );
}
