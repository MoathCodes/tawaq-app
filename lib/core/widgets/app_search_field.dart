import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/text_menu.dart';
import 'package:tawaq/theme/theme.dart';

/// The app's search box: the glass at the start, a cross to empty it at the end.
class AppSearchField extends StatelessWidget {
  /// Creates an [AppSearchField].
  const new({
    required this.hint,
    this.controller,
    this.focusNode,
    this.onChange,
    this.onSubmit,
    this.submitLabel,
    this.leading,
    this.error,
    this.label,
    this.enabled = true,
    this.busy = false,
    this.autofocus = false,
    super.key,
  });

  /// What can be searched for.
  final String hint;

  /// The text, when the page changes it too.
  final TextEditingController? controller;

  /// Keyboard focus.
  final FocusNode? focusNode;

  /// Called with each new text.
  final ValueChanged<String>? onChange;

  /// Runs the search.
  final ValueChanged<String>? onSubmit;

  /// Turns the glass into a button with this name, for a search that starts
  /// only when it is asked for. Needs [controller] and [onSubmit].
  final String? submitLabel;

  /// Stands where the glass is, such as the choice of what to search. The page
  /// then has its own search button.
  final Widget? leading;

  /// What is wrong with the text.
  final Widget? error;

  /// Optional name over the box.
  final Widget? label;

  /// Whether the box takes text.
  final bool enabled;

  /// Whether a search is running.
  final bool busy;

  /// Whether the box takes the keyboard when it appears.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final glass = Icon(
      FLucideIcons.search,
      size: 16,
      color: colors.mutedForeground,
    );
    return FTextField(
      contextMenuBuilder: TextMenu.field,
      control: .managed(
        controller: controller,
        onChange: (value) => onChange?.call(value.text),
      ),
      enabled: enabled,
      autofocus: autofocus,
      focusNode: focusNode,
      label: label,
      hint: hint,
      error: error,
      textInputAction: TextInputAction.search,
      onSubmit: onSubmit,
      clearable: (value) => enabled && value.text.isNotEmpty,
      clearIconBuilder: (context, style, clear) => Padding(
        padding: style.clearButtonPadding,
        child: FButton.icon(
          style: style.clearButtonStyle,
          onPress: clear,
          child: context.theme.icons.x(
            context,
            semanticsLabel: context.l10n.clearSearchAction,
          ),
        ),
      ),
      prefixBuilder: (_, _, _) =>
          leading ??
          (submitLabel == null
              ? Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: AppSpacing.md,
                    end: AppSpacing.sm,
                  ),
                  child: glass,
                )
              : Padding(
                  padding: const EdgeInsetsDirectional.only(start: 2),
                  child: FButton.icon(
                    variant: .ghost,
                    size: .sm,
                    semanticsTooltip: submitLabel,
                    onPress: enabled
                        ? () => onSubmit?.call(controller?.text ?? '')
                        : null,
                    child: glass,
                  ),
                )),
      suffixBuilder: busy
          ? (_, _, _) => const Padding(
              padding: EdgeInsetsDirectional.only(end: AppSpacing.md),
              child: FCircularProgress(),
            )
          : null,
    );
  }
}
