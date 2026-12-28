import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/page_width.dart';
import 'package:tawaq/core/widgets/app_card.dart';
import 'package:tawaq/core/widgets/loading_bones.dart';
import 'package:tawaq/theme/theme.dart';

/// Neutral placeholders in the shape of the cards that are on their way.
class HadithLoadingCards extends StatelessWidget {
  const HadithLoadingCards({this.record = true, super.key});

  /// Whether the cards will name a ruling and a source.
  final bool record;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final line = (theme.typography.body.xl.fontSize ?? 20) * 1.9;
    return LoadingBones(
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (_, _) => PageColumn(
          child: AppCard(
            key: const ValueKey('hadith-loading-card'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                if (record)
                  const SizedBox(
                    height: 36,
                    child: Row(
                      spacing: 18,
                      children: [
                        LoadingBone(width: 84, height: 30),
                        Spacer(),
                        LoadingBone(width: 18, height: 18),
                        LoadingBone(width: 18, height: 18),
                        LoadingBone(width: 18, height: 18),
                      ],
                    ),
                  ),
                LoadingLinesBody(count: 3, height: line),
                if (record)
                  const Wrap(
                    spacing: AppSpacing.lg,
                    runSpacing: AppSpacing.sm,
                    children: [
                      LoadingBone(width: 130, height: 14),
                      LoadingBone(width: 110, height: 14),
                      LoadingBone(width: 160, height: 14),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
