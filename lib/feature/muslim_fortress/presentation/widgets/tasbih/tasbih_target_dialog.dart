import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/widgets/whole_number_field.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/tasbih_count.dart';
import 'package:tawaq/theme/theme.dart';

/// Asks for a target of the user's own. Returns it, or null.
Future<int?> showTasbihTargetDialog(BuildContext context, {int? target}) =>
    showDialog<int>(
      context: context,
      builder: (_) => _TargetDialog(target: target),
    );

class _TargetDialog extends HookWidget {
  const new({this.target});

  final int? target;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final value = useState(target);
    return TawaqDialogShell(
      title: l10n.fortressTasbihTarget,
      width: 380,
      scrollableBody: true,
      footer: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: AppSpacing.sm,
          children: [
            FButton(
              variant: .outline,
              mainAxisSize: MainAxisSize.min,
              onPress: () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            FButton(
              mainAxisSize: MainAxisSize.min,
              onPress: value.value == null
                  ? null
                  : () => Navigator.of(context).pop(value.value),
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Center(
          child: WholeNumberField(
            label: l10n.fortressTasbihTarget,
            value: value.value,
            max: kMaxTasbihTarget,
            onChanged: (number) => value.value = number,
          ),
        ),
      ),
    );
  }
}
