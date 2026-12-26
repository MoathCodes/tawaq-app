import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/feature/quran/domain/models/recitation_models.dart';
import 'package:tawaq/feature/quran/presentation/providers/recitation_provider.dart';
import 'package:tawaq/theme/theme.dart';

/// Opens the sleep-timer dialog.
Future<void> showSleepTimerDialog(BuildContext context) => showFDialog<void>(
  context: context,
  useRootNavigator: true,
  builder: (context, style, animation) => const _SleepTimerDialog(),
);

class _SleepTimerDialog extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final current = ref.watch(
      recitationControllerProvider.select((p) => p.sleep),
    );
    final controller = ref.read(recitationControllerProvider.notifier);

    String label(RecitationSleep mode) => switch (mode) {
      RecitationSleep.off => l10n.quranRecitationSleepOff,
      RecitationSleep.endOfAyah => l10n.quranRecitationSleepEndOfAyah,
      RecitationSleep.endOfRange => l10n.quranRecitationSleepEndOfRange,
      RecitationSleep.endOfSurah => l10n.quranRecitationSleepEndOfSurah,
      RecitationSleep.after10 => l10n.quranRecitationSleepAfter(
        localizedDigits(l10n, '10'),
      ),
      RecitationSleep.after20 => l10n.quranRecitationSleepAfter(
        localizedDigits(l10n, '20'),
      ),
      RecitationSleep.after30 => l10n.quranRecitationSleepAfter(
        localizedDigits(l10n, '30'),
      ),
    };

    Widget option(RecitationSleep mode) => DialogOption(
      label: label(mode),
      selected: mode == current,
      onPress: () {
        controller.setSleep(mode);
        Navigator.of(context).maybePop();
      },
    );

    // Boundary modes (off / end-of-…) are grouped apart from timed countdowns.
    const boundary = [
      RecitationSleep.off,
      RecitationSleep.endOfAyah,
      RecitationSleep.endOfRange,
      RecitationSleep.endOfSurah,
    ];
    const timed = [
      RecitationSleep.after10,
      RecitationSleep.after20,
      RecitationSleep.after30,
    ];

    const listInset = TawaqDialogShell.gutter - DialogOption.inset;
    return TawaqDialogShell(
      title: l10n.quranRecitationSleepTimer,
      width: 400,
      scrollableBody: true,
      padding: const EdgeInsets.fromLTRB(
        listInset,
        0,
        listInset,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 2,
        children: [
          for (final mode in boundary) option(mode),
          Container(
            height: 1,
            margin: const EdgeInsets.symmetric(
              horizontal: DialogOption.inset,
              vertical: AppSpacing.sm,
            ),
            color: context.theme.surfaces.hairline,
          ),
          for (final mode in timed) option(mode),
        ],
      ),
    );
  }
}
