import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/hooks/hooks.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';
import 'package:tawaq/core/utils/reduce_motion.dart';
import 'package:tawaq/core/widgets/localized_search_clear_button.dart';
import 'package:tawaq/core/widgets/text_menu.dart';
import 'package:tawaq/feature/muslim_fortress/data/repository/fortress_repository.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/tasbih_counts.dart';
import 'package:tawaq/feature/muslim_fortress/domain/fortress_models.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/models/fortress_routes.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/provider/muslim_fortress_provider.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/home/fortress_day_card.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/home/fortress_library.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/search/fortress_search_results.dart';
import 'package:tawaq/theme/theme.dart';

const _maxWidth = 1120.0;

/// The first view of the Fortress: search, the adhkar of the day, and every
/// chapter.
class FortressHome extends HookConsumerWidget {
  /// Creates the view.
  const new({
    required this.repository,
    required this.searchFocus,
    super.key,
  });

  /// The adhkar.
  final FortressRepository repository;

  /// Focus of the search field.
  final FocusNode searchFocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(
      fortressScreenControllerProvider.select((s) => s.query),
    );
    final searching = query.length >= fortressSearchMinQueryLength;
    return LayoutBuilder(
      builder: (context, constraints) {
        final margin = math.max<double>(
          AppSpacing.lg,
          (constraints.maxWidth - _maxWidth) / 2,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                margin,
                AppSpacing.lg,
                margin,
                AppSpacing.md,
              ),
              child: _Search(focusNode: searchFocus),
            ),
            Expanded(
              child: searching
                  ? Padding(
                      padding: EdgeInsets.symmetric(horizontal: margin),
                      child: const FortressSearchResultsPane(),
                    )
                  : SingleChildScrollView(
                      // Coming back from a chapter finds the same place.
                      key: const PageStorageKey('fortress-home'),
                      padding: EdgeInsets.fromLTRB(
                        margin,
                        AppSpacing.xs,
                        margin,
                        AppSpacing.xl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.lg,
                        children: [
                          const FortressDayCard(),
                          const _Tools(),
                          FortressLibrary(chapters: repository.loadChapters()),
                        ],
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _Search extends HookConsumerWidget {
  const new({required this.focusNode});

  final FocusNode focusNode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final query = ref.watch(
      fortressScreenControllerProvider.select((s) => s.query),
    );
    final controller = ref.read(fortressScreenControllerProvider.notifier);
    final text = useTextEditingController(text: query);
    final commit = useDebouncedCallback(
      () => controller.setQuery(text.text),
      duration: const Duration(milliseconds: 250),
    );
    useEffect(() {
      // Cleared from elsewhere, as by pressing the page's name again.
      if (query.isEmpty && text.text.isNotEmpty) {
        commit.cancel();
        text.clear();
      }
      return null;
    }, [query]);

    return FTextField(
      key: const ValueKey('fortress-search'),
      contextMenuBuilder: TextMenu.field,
      focusNode: focusNode,
      hint: l10n.fortressSearchHint,
      textInputAction: TextInputAction.search,
      onSubmit: (value) {
        commit.cancel();
        controller.setQuery(value);
      },
      control: .managed(controller: text, onChange: (_) => commit()),
      clearIconBuilder: localizedSearchClearButton,
      clearable: (value) => value.text.isNotEmpty,
      prefixBuilder: (context, style, variants) => Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Icon(
          FLucideIcons.search,
          color: context.theme.colors.mutedForeground,
        ),
      ),
    );
  }
}

/// The tasbih and the user's own adhkar.
class _Tools extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final day = ref.watch(tasbihTodayProvider);
    final counted = ref.watch(
      tasbihCountsStoreProvider.select(
        (counts) =>
            counts.value?.values.fold(0, (sum, row) => sum + row.countOn(day)),
      ),
    );
    final own = ref.watch(
      fortressRepositoryProvider.select((r) => r.value?.ownAdhkar.length),
    );
    final tools = [
      _Tool(
        key: const ValueKey('fortress-tasbih'),
        leading: const _Beads(),
        label: l10n.fortressTasbih,
        count: counted,
        onPress: () => context.go(kTasbihPath),
      ),
      _Tool(
        key: const ValueKey('fortress-own'),
        leading: Icon(
          FLucideIcons.notebookPen,
          size: 24,
          color: context.theme.colors.primary,
        ),
        label: l10n.fortressOwnAdhkar,
        count: own,
        onPress: () => ref
            .read(fortressScreenControllerProvider.notifier)
            .openChapter(kOwnAdhkarChapterId),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 520
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: tools,
            )
          : Row(
              spacing: AppSpacing.lg,
              children: [for (final tool in tools) Expanded(child: tool)],
            ),
    );
  }
}

class _Tool extends StatelessWidget {
  const new({
    required this.leading,
    required this.label,
    required this.count,
    required this.onPress,
    super.key,
  });

  final Widget leading;
  final String label;

  /// Shown at the end, unless there is nothing yet.
  final int? count;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final count = this.count ?? 0;
    final number = count == 0
        ? null
        : localizedDigits(context.l10n, '$count');
    return FTappable(
      semanticsLabel: [label, ?number].join('. '),
      excludeSemantics: true,
      onPress: onPress,
      builder: (context, states, _) => FFocusedOutline(
        focused: states.contains(FTappableVariant.primaryFocused),
        child: AnimatedContainer(
          duration: reduceMotion(context)
              ? Duration.zero
              : theme.durations.fast,
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: theme.radii.lg,
            border: Border.all(
              color: states.contains(FTappableVariant.hovered)
                  ? colors.primary
                  : theme.surfaces.hairline,
            ),
          ),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              SizedBox.square(dimension: 40, child: Center(child: leading)),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.lg.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (number != null)
                Text(
                  number,
                  style: theme.typography.body.lg.copyWith(
                    color: colors.mutedForeground,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small tasbih.
class _Beads extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(40),
    painter: _BeadsPainter(context.theme.colors.primary),
  );
}

class _BeadsPainter extends CustomPainter {
  const new(this.color);

  final Color color;

  static const _beads = 11;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.width / 2 - 4;
    for (var i = 0; i < _beads; i++) {
      final angle = math.pi / 2 + (i + 1) * 2 * math.pi / (_beads + 1);
      canvas.drawCircle(
        centre + Offset.fromDirection(angle, radius),
        3.4,
        Paint()..color = color.withValues(alpha: 0.35 + 0.65 * i / _beads),
      );
    }
    final knot = centre.translate(0, radius);
    canvas.drawLine(
      knot.translate(0, -3),
      knot.translate(0, 4),
      Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_BeadsPainter old) => old.color != color;
}
