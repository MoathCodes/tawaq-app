import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/numeric_step_button.dart';

/// Whole number from 1 to [max]. Empty input reports null.
class WholeNumberField extends HookWidget {
  /// Creates a whole-number field with step buttons.
  const new({
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
    super.key,
  });

  /// Announced name of the field and its buttons.
  final String label;

  /// Number shown first.
  final int? value;

  /// Largest number accepted.
  final int max;

  /// Reports each change, and null while the field is empty.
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
          width: 64,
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
