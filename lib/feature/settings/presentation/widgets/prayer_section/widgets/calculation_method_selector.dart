import 'package:adhan_dart/adhan_dart.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/layout/viewport_dialog_constraints.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/utils/prayer_extensions.dart';
import 'package:tawaq/core/widgets/desktop_selection.dart';
import 'package:tawaq/core/widgets/select_empty_content.dart';
import 'package:tawaq/feature/prayer/presentation/provider/prayer_settings_provider.dart';

/// Builds a search [FSelect] for [CalculationMethod] tied to prayer settings.
///
/// Persists the chosen method through [prayerSettingsProvider].
Widget buildCalculationMethodSelector(
  BuildContext context,
  WidgetRef ref,
  CalculationMethod methodValue,
) {
  final enabled = ref.watch(
    prayerSettingsProvider.select((value) => value.hasValue),
  );
  final l10n = context.l10n;
  return NonSelectable(
    child: FSelect<CalculationMethod>.searchBuilder(
      enabled: enabled,
      contentConstraints: selectPopoverPortalConstraints(context),
      control: .lifted(
        value: methodValue,
        onChange: (value) async {
          if (value != null) {
            await ref
                .read(prayerSettingsProvider.notifier)
                .update((settings) => settings.copyWith(method: value));
          }
        },
      ),
      format: (method) => method.getLocaleName(l10n),
      filter: (query) async {
        // The empty "Other" preset has no angles, so it cannot be chosen.
        // Custom angles are set on top of any preset.
        return CalculationMethod.values.where(
          (method) =>
              method is! OtherCalculationMethod &&
              method
                  .getLocaleName(l10n)
                  .toLowerCase()
                  .contains(query.toLowerCase()),
        );
      },
      contentBuilder: (_, _, data) => data
          .map(
            (method) => FSelectItem(
              title: Text(method.getLocaleName(l10n)),
              value: method,
            ),
          )
          .toList(),
      contentEmptyBuilder: (_, _) => const SelectEmptyContent(),
      contentLoadingBuilder: (_, _) => const FCircularProgress(),
    ),
  );
}
