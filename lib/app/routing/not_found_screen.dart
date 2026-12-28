import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/app/routing/route_provider.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/widgets/empty_state_panel.dart';

/// A screen that is displayed when a route is not found.
class NotFoundScreen extends StatelessWidget {
  /// Creates a not found screen.
  const new({super.key});

  @override
  Widget build(BuildContext context) => FScaffold(
    child: Center(
      child: SingleChildScrollView(
        child: EmptyStatePanel(
          icon: FLucideIcons.fileQuestion,
          title: context.l10n.pageNotFound,
          action: FButton(
            mainAxisSize: MainAxisSize.min,
            onPress: () => const PrayerRoute().go(context),
            child: Text(context.l10n.goToPrayerPage),
          ),
        ),
      ),
    ),
  );
}
