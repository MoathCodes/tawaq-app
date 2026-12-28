import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:tawaq/feature/hadith/presentation/widgets/results/hadith_card_layout.dart';
import 'package:tawaq/theme/theme.dart';

/// Prose previews have paragraphs rather than record attribution and actions.
class HadithProseLoading extends StatelessWidget {
  const HadithProseLoading({super.key});
  @override
  Widget build(BuildContext context) => Skeletonizer.zone(
    effect: SolidColorEffect(color: context.theme.colors.muted),
    child: ListView.separated(
      itemCount: 3,
      separatorBuilder: (_, _) => const SizedBox(height: 32),
      itemBuilder: (_, _) => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Bone(height: 14),
          Bone(height: 14),
          FractionallySizedBox(widthFactor: .7, child: Bone(height: 14)),
          Bone(width: 80, height: 12),
        ],
      ),
    ),
  );
}

/// Static, neutral placeholders follow the loaded card's responsive slots.
class HadithLoadingCards extends StatelessWidget {
  const HadithLoadingCards({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final line = (theme.typography.body.xl.fontSize ?? 20) * 1.9;
    return Skeletonizer.zone(
      effect: SolidColorEffect(color: theme.colors.muted),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (_, _) => HadithCardFrame(
          key: const ValueKey('hadith-loading-card'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < 3; i++)
                    SizedBox(
                      height: line,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FractionallySizedBox(
                          widthFactor: i == 2 ? .62 : 1,
                          child: Bone(height: line * .55),
                        ),
                      ),
                    ),
                ],
              ),
              const Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Bone(width: 84, height: 30),
                  Bone(width: 130, height: 14),
                  Bone(width: 110, height: 14),
                  Bone(width: 160, height: 14),
                ],
              ),
              const Wrap(
                alignment: WrapAlignment.end,
                spacing: AppSpacing.lg,
                children: [
                  Bone(width: 24, height: 30),
                  Bone(width: 24, height: 30),
                  Bone(width: 24, height: 30),
                  Bone(width: 60, height: 30),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
