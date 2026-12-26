import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';
import 'package:tawaq/core/widgets/f_skeletonizer.dart';
import 'package:tawaq/feature/prayer/domain/qibla.dart';
import 'package:tawaq/feature/prayer/presentation/location_display_name.dart';
import 'package:tawaq/feature/prayer/presentation/provider/date_formatter.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_calendar_provider.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/qibla_labels.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_subpage.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/qibla/qibla_dial.dart';
import 'package:tawaq/theme/theme.dart';

/// Direction and distance to the Kaaba from the saved location.
class QiblaScreen extends ConsumerWidget {
  /// Creates a [QiblaScreen].
  const new({
    required this.onBack,
    required this.onSetLocation,
    required this.onSetMethod,
    super.key,
  });

  /// Returns to the Prayer screen.
  final VoidCallback onBack;

  /// Opens the location settings.
  final VoidCallback onSetLocation;

  /// Opens the calculation method.
  final VoidCallback onSetMethod;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final qibla = ref.watch(qiblaDirectionProvider);
    final name = ref.watch(
      effectivePrayerSettingsProvider.select((s) => s?.locationName),
    );

    return PrayerSubpage(
      title: l10n.qiblaTitle,
      subtitle: name == null ? null : resolveLocationDisplayName(l10n, name),
      onBack: onBack,
      onSetLocation: onSetLocation,
      onSetMethod: onSetMethod,
      child: switch (qibla) {
        null => const FSkeletonizer(child: SizedBox.expand()),
        QiblaDirection(isAtKaaba: true) => Center(
          child: EmptyStatePanel(
            icon: FLucideIcons.mapPin,
            title: l10n.qiblaAtKaaba,
            hint: l10n.qiblaAtKaabaHint,
          ),
        ),
        final direction => _QiblaContent(direction: direction),
      },
    );
  }
}

class _QiblaContent extends StatelessWidget {
  const new({required this.direction});

  final QiblaDirection direction;

  @override
  Widget build(BuildContext context) {
    final scale = context.theme.typography.body.sm.fontSize! / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        final sideBySide = constraints.maxWidth >= 720 * scale;
        final notes = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            _Summary(direction: direction),
            const _SunCard(),
            const _TrueNorthNote(),
          ],
        );
        final dial = QiblaDial(direction: direction);

        return SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: sideBySide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.xl,
                      children: [
                        Expanded(
                          child: Center(
                            child: SizedBox.square(
                              dimension: _dialSize(constraints, share: 0.5),
                              child: dial,
                            ),
                          ),
                        ),
                        Expanded(child: notes),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.lg,
                      children: [
                        Center(
                          child: SizedBox.square(
                            dimension: _dialSize(constraints, share: 0.8),
                            child: dial,
                          ),
                        ),
                        notes,
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  /// The dial never outgrows the visible page, so it is seen whole.
  static double _dialSize(BoxConstraints constraints, {required double share}) {
    final width = constraints.maxWidth * share - AppSpacing.xl;
    return [
      width,
      constraints.maxHeight,
      560.0,
    ].reduce((a, b) => a < b ? a : b).clamp(200, 560);
  }
}

class _Summary extends StatelessWidget {
  const new({required this.direction});

  final QiblaDirection direction;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final l10n = context.l10n;
    final body = theme.typography.body;
    final muted = body.sm.copyWith(color: theme.colors.mutedForeground);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.md,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            Text(
              l10n.qiblaDegrees(qiblaBearingLabel(l10n, direction.bearing)),
              // Digits and the degree sign keep their order in Arabic.
              textDirection: TextDirection.ltr,
              style: body.xl4.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.2,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              compassPointName(l10n, direction.compassPoint),
              style: body.xl2.copyWith(
                color: theme.colors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        Text(l10n.qiblaFromTrueNorth, style: muted),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.qiblaDistance(qiblaDistanceLabel(l10n, direction.distanceKm)),
          style: body.md,
        ),
      ],
    );
  }
}

class _SunCard extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sun = ref.watch(qiblaSunTodayProvider);
    if (sun == null) return const SizedBox.shrink();
    final theme = context.theme;
    final l10n = context.l10n;
    final body = theme.typography.body;
    final format = ref.watch(timeFormatterProvider);

    return _NoteCard(
      icon: FLucideIcons.sun,
      title: l10n.qiblaSunTitle,
      children: [
        if (sun.moments.isEmpty)
          Text(l10n.qiblaSunNone, style: body.sm)
        else ...[
          for (final (:time, :alignment) in sun.moments)
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    format.format(time),
                    style: body.lg.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(switch (alignment) {
                    QiblaSunAlignment.towards => l10n.qiblaSunTowards,
                    QiblaSunAlignment.opposite => l10n.qiblaSunOpposite,
                  }, style: body.sm),
                ],
              ),
            ),
          Text(
            l10n.qiblaSunSafety,
            style: body.xs.copyWith(color: theme.colors.mutedForeground),
          ),
        ],
      ],
    );
  }
}

class _TrueNorthNote extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => _NoteCard(
    icon: FLucideIcons.info,
    title: context.l10n.qiblaTrueNorthTitle,
    children: [
      Text(
        context.l10n.qiblaTrueNorthNote,
        style: context.theme.typography.body.sm,
      ),
    ],
  );
}

class _NoteCard extends StatelessWidget {
  const new({required this.icon, required this.title, required this.children});

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colors.card,
        borderRadius: theme.radii.lg,
        border: Border.all(color: theme.surfaces.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.md,
          children: [
            Row(
              spacing: AppSpacing.sm,
              children: [
                Icon(icon, size: 18, color: theme.colors.primary),
                Expanded(
                  child: Text(
                    title,
                    style: theme.typography.body.md.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}
