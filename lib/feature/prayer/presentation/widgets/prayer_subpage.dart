import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/page_width.dart';
import 'package:tawaq/core/widgets/page_header.dart';
import 'package:tawaq/core/widgets/page_keys.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_day.dart';
import 'package:tawaq/feature/prayer/presentation/widgets/prayer_setup_alert.dart';
import 'package:tawaq/theme/theme.dart';

/// Frame of a page opened from the Prayer screen: a way back, a title, the
/// keyboard shortcuts, and the location prompt when no place is set.
class PrayerSubpage extends ConsumerWidget {
  /// Creates a [PrayerSubpage].
  const new({
    required this.title,
    required this.onBack,
    required this.onSetLocation,
    required this.onSetMethod,
    required this.child,
    this.subtitle,
    this.trailing,
    this.shortcuts = const {},
    super.key,
  });

  /// Page title.
  final String title;

  /// Optional line under the title.
  final String? subtitle;

  /// Returns to the Prayer screen. Also runs on Escape.
  final VoidCallback onBack;

  /// Opens the location settings.
  final VoidCallback onSetLocation;

  /// Opens the calculation method.
  final VoidCallback onSetMethod;

  /// Actions at the end of the title row.
  final Widget? trailing;

  /// Extra page-level keys.
  final Map<SingleActivator, VoidCallback> shortcuts;

  /// Page content, shown once the settings it needs are chosen.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setup = ref.watch(prayerSetupNeededProvider);

    return PageKeys(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): onBack,
        if (setup == null) ...shortcuts,
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kWidePageWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                PageHeader(
                  title: title,
                  subtitle: switch (subtitle) {
                    final subtitle? => Text(subtitle),
                    null => null,
                  },
                  onBack: onBack,
                  trailing: setup == null ? trailing : null,
                ),
                Expanded(
                  child: setup == null
                      ? child
                      : Center(
                          child: SingleChildScrollView(
                            child: PrayerSetupAlert(
                              step: setup,
                              onOpenSettings: switch (setup) {
                                PrayerSetupStep.location => onSetLocation,
                                PrayerSetupStep.method => onSetMethod,
                              },
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
