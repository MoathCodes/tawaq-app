import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/logging/logger_provider.dart';
import 'package:tawaq/core/widgets/dialog_shell.dart';
import 'package:tawaq/core/widgets/whole_number_field.dart';
import 'package:tawaq/feature/muslim_fortress/data/sources/own_adhkar.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/own_dhikr.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/own/own_adhkar_actions.dart';
import 'package:tawaq/feature/muslim_fortress/presentation/widgets/reading/fortress_text_spans.dart';
import 'package:tawaq/theme/theme.dart';

const _maxTextLength = 5000;
const _maxDetailLength = 1000;

/// Writes a new dhikr, or edits [dhikr]. Returns what was saved, or null.
Future<OwnDhikr?> showOwnDhikrEditor(BuildContext context, {OwnDhikr? dhikr}) =>
    showDialog<OwnDhikr>(
      context: context,
      builder: (_) => _OwnDhikrEditor(dhikr: dhikr),
    );

class _OwnDhikrEditor extends HookConsumerWidget {
  const new({this.dhikr});

  final OwnDhikr? dhikr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = context.theme;
    final text = useTextEditingController(text: dhikr?.text);
    final note = useTextEditingController(text: dhikr?.note);
    final source = useTextEditingController(text: dhikr?.source);
    final repeat = useState<int?>(dhikr?.repeatCount ?? 1);
    final saving = useState(false);
    useListenable(Listenable.merge([text, note, source]));

    final changed =
        text.text != (dhikr?.text ?? '') ||
        note.text != (dhikr?.note ?? '') ||
        source.text != (dhikr?.source ?? '') ||
        repeat.value != (dhikr?.repeatCount ?? 1);
    final count = repeat.value;
    final ready = text.text.trim().isNotEmpty && count != null;

    Future<void> save() async {
      if (saving.value || !ready) return;
      saving.value = true;
      final store = ref.read(ownAdhkarStoreProvider.notifier);
      String? optional(TextEditingController field) =>
          field.text.trim().isEmpty ? null : field.text.trim();
      try {
        final OwnDhikr saved;
        if (dhikr case final old?) {
          saved = old.copyWith(
            text: text.text.trim(),
            repeatCount: count,
            note: optional(note),
            source: optional(source),
          );
          await store.save(saved);
        } else {
          saved = await store.add(
            text: text.text.trim(),
            repeatCount: count,
            note: optional(note),
            source: optional(source),
          );
        }
        if (context.mounted) Navigator.of(context).pop(saved);
      } on Object catch (error, stack) {
        ref
            .read(loggerProvider)
            .e('Saving a dhikr failed', error: error, stackTrace: stack);
        if (!context.mounted) return;
        saving.value = false;
        showOwnSaveFailedToast(context);
      }
    }

    Widget field(
      TextEditingController controller,
      String label, {
      required String hint,
      required int maxLength,
      int minLines = 1,
      int maxLines = 3,
      bool autofocus = false,
    }) => FTextField.multiline(
      control: FTextFieldControl.managed(controller: controller),
      label: Text(label),
      hint: hint,
      // The text may be in another language than the interface.
      textDirection: controller.text.trim().isEmpty
          ? null
          : dhikrDirection(controller.text),
      autofocus: autofocus,
      minLines: minLines,
      maxLines: maxLines,
      inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
    );

    return PopScope(
      canPop: !changed && !saving.value,
      onPopInvokedWithResult: (popped, _) async {
        if (popped || saving.value) return;
        // Escape or a click outside must not throw away typed text.
        final navigator = Navigator.of(context);
        if (await _confirmDiscard(context) && navigator.mounted) {
          navigator.pop();
        }
      },
      child: TawaqDialogShell(
        title: dhikr == null ? l10n.fortressOwnAdd : l10n.fortressOwnEdit,
        subtitle: l10n.fortressOwnEditorHint,
        width: 560,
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
                onPress: () => Navigator.of(context).maybePop(),
                child: Text(l10n.cancel),
              ),
              FButton(
                mainAxisSize: MainAxisSize.min,
                onPress: ready && !saving.value ? save : null,
                child: Text(l10n.save),
              ),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              field(
                text,
                l10n.fortressOwnTextField,
                hint: l10n.fortressOwnTextHint,
                maxLength: _maxTextLength,
                minLines: 3,
                maxLines: 8,
                autofocus: true,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.sm,
                children: [
                  Text(
                    l10n.fortressRepetition,
                    style: theme.typography.body.sm.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  WholeNumberField(
                    label: l10n.fortressRepetition,
                    value: repeat.value,
                    max: kMaxOwnDhikrRepeat,
                    onChanged: (value) => repeat.value = value,
                  ),
                ],
              ),
              field(
                source,
                l10n.fortressOwnSourceField,
                hint: l10n.fortressOwnSourceHint,
                maxLength: _maxDetailLength,
              ),
              field(
                note,
                l10n.fortressOwnNoteField,
                hint: l10n.fortressOwnNoteHint,
                maxLength: _maxDetailLength,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<bool> _confirmDiscard(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => TawaqDialogShell(
        title: context.l10n.fortressOwnDiscardTitle,
        width: 440,
        scrollableBody: true,
        footer: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FButton(
                variant: .outline,
                mainAxisSize: MainAxisSize.min,
                autofocus: true,
                onPress: () => Navigator.of(context).pop(false),
                child: Text(context.l10n.fortressOwnKeepEditing),
              ),
              FButton(
                variant: .destructive,
                mainAxisSize: MainAxisSize.min,
                onPress: () => Navigator.of(context).pop(true),
                child: Text(context.l10n.fortressOwnDiscard),
              ),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(
            context.l10n.fortressOwnDiscardBody,
            style: context.theme.typography.body.sm,
          ),
        ),
      ),
    ) ??
    false;
