import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/calendar_day_provider.dart';
import 'package:tawaq/core/widgets/custom_cards.dart';
import 'package:tawaq/core/widgets/numeric_step_button.dart';
import 'package:tawaq/feature/quran/domain/models/khatmah.dart';
import 'package:tawaq/feature/quran/domain/models/quran_bookmark.dart';
import 'package:tawaq/feature/quran/domain/services/khatmah_schedule.dart';
import 'package:tawaq/feature/quran/presentation/providers/khatmah_provider.dart';
import 'package:tawaq/feature/quran/presentation/providers/quran_mushaf_controller_provider.dart';
import 'package:tawaq/feature/quran/presentation/widgets/library/khatmah_labels.dart';
import 'package:tawaq/feature/quran/presentation/widgets/selectors/surah_selector.dart';
import 'package:tawaq/theme/theme.dart';

enum _Start { beginning, currentPage, juz, surah }

enum _Pace { days30, days60, juz, customDays, customPages }

/// Form for a new khatmah plan, with its result spelled out before it starts.
class KhatmahSetup extends HookConsumerWidget {
  /// Creates a [KhatmahSetup].
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final controller = ref.watch(quranMushafControllerProvider);
    final juzStarts = ref.watch(khatmahJuzStartPagesProvider).value;
    final today = ref.watch(calendarTodayProvider);

    final start = useState(_Start.beginning);
    final pace = useState(_Pace.days30);
    final juz = useState<int?>(controller.currentPageInfo?.juzNumber ?? 1);
    final surah = useState(controller.currentPageInfo?.surahNumbers.first ?? 1);
    final days = useState<int?>(90);
    final pages = useState<int?>(10);
    final starting = useState(false);
    final currentPage = controller.currentPage;

    final startPage = switch (start.value) {
      _Start.beginning => 1,
      _Start.currentPage => currentPage,
      _Start.juz => juz.value == null ? null : juzStarts?[juz.value! - 1],
      _Start.surah => controller.getStartPageForSurahSync(surah.value),
    };
    final List<int>? ends;
    if (startPage == null) {
      ends = null;
    } else {
      final dayCount = switch (pace.value) {
        _Pace.days30 => 30,
        _Pace.days60 => 60,
        _ => days.value,
      };
      ends = switch (pace.value) {
        _Pace.juz =>
          juzStarts == null
              ? null
              : khatmahEndsForJuz(
                  startPage: startPage,
                  juzStartPages: juzStarts,
                ),
        _Pace.customPages =>
          pages.value == null
              ? null
              : khatmahEndsForPages(
                  startPage: startPage,
                  pagesPerDay: pages.value!,
                ),
        _ =>
          dayCount == null
              ? null
              : khatmahEndsForDays(startPage: startPage, days: dayCount),
      };
    }
    // A length is a promise about the date; an amount is one about the day.
    final catchUp = switch (pace.value) {
      _Pace.days30 ||
      _Pace.days60 ||
      _Pace.customDays => KhatmahCatchUp.keepFinishDate,
      _Pace.juz || _Pace.customPages => KhatmahCatchUp.keepDailyPortion,
    };

    Future<void> begin(List<int> dayEnds) async {
      if (starting.value) return;
      starting.value = true;
      try {
        await ref
            .read(khatmahStoreProvider.notifier)
            .start(startPage: startPage!, dayEnds: dayEnds, catchUp: catchUp);
      } on Object {
        if (context.mounted) showKhatmahSaveFailedToast(context);
      } finally {
        if (context.mounted) starting.value = false;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            Text(
              l10n.khatmahSetupTitle,
              style: theme.typography.body.lg.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              l10n.khatmahSetupHint,
              style: theme.typography.body.sm.copyWith(
                color: theme.colors.mutedForeground,
              ),
            ),
          ],
        ),
        _Field(
          label: l10n.khatmahStartFrom,
          choices: [
            for (final option in _Start.values)
              _Choice(
                label: switch (option) {
                  _Start.beginning => l10n.khatmahStartBeginning,
                  _Start.currentPage => l10n.khatmahStartCurrentPage(
                    currentPage,
                  ),
                  _Start.juz => l10n.khatmahStartJuz,
                  _Start.surah => l10n.khatmahStartSurah,
                },
                selected: option == start.value,
                onPress: () => start.value = option,
              ),
          ],
          detail: switch (start.value) {
            _Start.juz => _NumberField(
              label: l10n.khatmahStartJuz,
              value: juz.value,
              max: 30,
              onChanged: (value) => juz.value = value,
            ),
            _Start.surah => SizedBox(
              width: 280,
              child: SurahSearchSelect(
                label: l10n.khatmahStartSurah,
                showLabel: false,
                value: surah.value,
                onChanged: (value) => surah.value = value,
              ),
            ),
            _ => null,
          },
        ),
        _Field(
          label: l10n.khatmahPace,
          choices: [
            for (final option in _Pace.values)
              _Choice(
                label: switch (option) {
                  _Pace.days30 => l10n.khatmahPaceDays(30),
                  _Pace.days60 => l10n.khatmahPaceDays(60),
                  _Pace.juz => l10n.khatmahPaceJuz,
                  _Pace.customDays => l10n.khatmahPaceCustomDays,
                  _Pace.customPages => l10n.khatmahPaceCustomPages,
                },
                selected: option == pace.value,
                onPress: () => pace.value = option,
              ),
          ],
          detail: switch (pace.value) {
            _Pace.customDays => _NumberField(
              label: l10n.khatmahDaysField,
              value: days.value,
              max: kLastQuranPage,
              onChanged: (value) => days.value = value,
            ),
            _Pace.customPages => _NumberField(
              label: l10n.khatmahPagesField,
              value: pages.value,
              max: kLastQuranPage,
              onChanged: (value) => pages.value = value,
            ),
            _ => null,
          },
        ),
        if (ends != null && startPage != null && today != null)
          _Summary(startPage: startPage, ends: ends, today: today),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FButton(
            mainAxisSize: MainAxisSize.min,
            onPress: ends == null || today == null || starting.value
                ? null
                : () => begin(ends!),
            child: Text(l10n.khatmahStart),
          ),
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const new({required this.startPage, required this.ends, required this.today});

  final int startPage;
  final List<int> ends;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final sizes = [
      for (final (index, end) in ends.indexed)
        end - (index == 0 ? startPage - 1 : ends[index - 1]),
    ];
    final least = sizes.reduce((a, b) => a < b ? a : b);
    final most = sizes.reduce((a, b) => a > b ? a : b);
    return StaticCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      backgroundColor: context.theme.colors.background,
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            Text(
              khatmahPagesLabel(l10n, (from: startPage, to: ends.last)),
              style: typography.body.md.copyWith(fontWeight: FontWeight.w600),
            ),
            Text(
              least == most
                  ? l10n.khatmahSummaryDaily(most)
                  : l10n.khatmahSummaryDailyRange(least, most),
              style: typography.body.sm,
            ),
            Text(
              l10n.khatmahSummaryFinish(
                l10n.khatmahPaceDays(ends.length),
                khatmahDateLabel(l10n, addKhatmahDays(today, ends.length - 1)),
              ),
              style: typography.body.sm,
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const new({required this.label, required this.choices, this.detail});

  final String label;
  final List<Widget> choices;
  final Widget? detail;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.sm,
    children: [
      Text(
        label,
        style: context.theme.typography.body.sm.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: choices,
      ),
      ?detail,
    ],
  );
}

class _Choice extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.onPress,
  });

  final String label;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    return FTappable(
      selected: selected,
      onPress: onPress,
      builder: (context, variants, child) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected
              ? colors.primary.withValues(alpha: 0.18)
              : variants.contains(FTappableVariant.hovered)
              ? colors.secondary
              : colors.background,
          borderRadius: theme.radii.md,
          border: Border.all(
            color: selected
                ? colors.primary.withValues(alpha: 0.55)
                : colors.border,
          ),
        ),
        child: child,
      ),
      child: Text(
        label,
        style: theme.typography.body.sm.copyWith(
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
  }
}

/// Whole number from 1 to [max]. Empty input reports null.
class _NumberField extends HookWidget {
  const new({
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int? value;
  final int max;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = useTextEditingController(text: '${value ?? ''}');
    final focusNode = useFocusNode();
    useListenable(focusNode);
    void step(int delta) {
      final next = ((value ?? 0) + delta).clamp(1, max);
      controller.text = '$next';
      onChanged(next);
    }

    return StepperFrame(
      highlighted: focusNode.hasFocus,
      children: [
        NumericStepButton(
          icon: FLucideIcons.minus,
          enabled: (value ?? 0) > 1,
          label: '$label: ${l10n.khatmahFewer}',
          onPress: () => step(-1),
        ),
        SizedBox(
          width: 56,
          child: Semantics(
            label: label,
            child: FTextField(
              control: FTextFieldControl.managed(
                controller: controller,
                onChange: (text) {
                  final number = int.tryParse(text.text);
                  if (number != value) onChanged(number);
                },
              ),
              focusNode: focusNode,
              size: .sm,
              textAlign: TextAlign.center,
              style: const .delta(
                border: FVariants.all(InputBorder.none),
                contentPadding: .value(EdgeInsets.only(top: 9, bottom: 7)),
                color: FVariants.all(Colors.transparent),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [_NumberFormatter(max)],
            ),
          ),
        ),
        NumericStepButton(
          icon: FLucideIcons.plus,
          enabled: (value ?? 0) < max,
          label: '$label: ${l10n.khatmahMore}',
          onPress: () => step(1),
        ),
      ],
    );
  }
}

/// Accepts Western and Arabic digits, and refuses numbers outside 1 to [max].
class _NumberFormatter extends TextInputFormatter {
  const new(this.max);
  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = String.fromCharCodes([
      for (final rune in newValue.text.runes)
        if (rune >= 0x0660 && rune <= 0x0669)
          rune - 0x0660 + 0x30
        else if (rune >= 0x06F0 && rune <= 0x06F9)
          rune - 0x06F0 + 0x30
        else
          rune,
    ]);
    if (digits.isEmpty) return newValue;
    final number = int.tryParse(digits);
    if (number == null || number < 1 || number > max) return oldValue;
    return newValue.copyWith(text: digits, composing: TextRange.empty);
  }
}
