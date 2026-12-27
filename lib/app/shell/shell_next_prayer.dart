import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/core/widgets/app_tooltip.dart';
import 'package:tawaq/core/widgets/mouse_click.dart';
import 'package:tawaq/feature/prayer/domain/prayer_slots.dart';
import 'package:tawaq/feature/prayer/presentation/models/prayer_images.dart';
import 'package:tawaq/feature/prayer/presentation/next_prayer_copy.dart';
import 'package:tawaq/feature/prayer/presentation/provider/date_formatter.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/theme/theme.dart';

/// Next prayer and its remaining time, visible from every other screen.
///
/// Opens the prayer page. Renders nothing until a location is set.
class ShellNextPrayer extends ConsumerWidget {
  /// Creates the sidebar glance. [expanded] shows the text beside the icon.
  const new({required this.expanded, super.key});

  /// Whether the sidebar has room for text.
  final bool expanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(prayerMinuteSnapshotProvider);
    final next = day == null ? null : resolveNextAdhanGlance(day);
    if (day == null || next == null) return const SizedBox.shrink();

    final l10n = context.l10n;
    final theme = context.theme;
    final colors = theme.colors;
    final name = next.prayer.getLocaleName(l10n, date: next.adhanTime);
    final time = ref.watch(timeFormatterProvider).format(next.adhanTime);
    final remaining = l10n.durationIn(
      compactDuration(l10n, next.adhanTime.difference(day.now)),
    );
    final label = '${l10n.nextPrayerInline(name)}, $time, $remaining';

    final card = MouseClick(
      semanticsLabel: label,
      onClick: () => const PrayerRoute().go(context),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: theme.radii.lg,
          border: Border.all(color: theme.surfaces.hairline),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(next.prayer.icon, size: 20, color: colors.primary),
            if (expanded) ...[
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.sm.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      remaining,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.xs.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                time,
                style: theme.typography.body.sm.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ],
        ),
      ),
    );
    if (expanded) return card;
    return AppTooltip(tipBuilder: (_, _) => Text(label), child: card);
  }
}
