import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:tawaq/core/widgets/page_shell/focus_mode_provider.dart';

/// Clears the shell from around this page while it is [active].
///
/// For what a person settles into, such as counting. The page needs its own
/// way out.
void useWholePage(WidgetRef ref, {bool active = true}) {
  final mode = ref.read(focusModeProvider.notifier);
  useEffect(() {
    if (!active) return null;
    void after({required bool on}) => WidgetsBinding.instance
        .addPostFrameCallback((_) => mode.set(on: on));
    after(on: true);
    return () => after(on: false);
  }, [mode, active]);
}
