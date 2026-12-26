import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/feature/quran/domain/editions/quran_edition.dart';

/// Path of the tafsir reading page. The app router owns the route itself.
const kTafsirReaderPath = '/quran/tafsir';

/// Path of the page that manages tafsirs and translations.
const kEditionLibraryPath = '/quran/library';

/// Address of the tafsir page for one ayah.
String tafsirReaderLocation({required int sura, required int aya}) =>
    '$kTafsirReaderPath?sura=$sura&aya=$aya';

/// Address of the library page, open on [kind].
String editionLibraryLocation(QuranEditionKind kind) =>
    '$kEditionLibraryPath?kind=${kind.name}';

/// Opens [location] over the Quran page, so going back returns to it.
///
/// On narrow windows the study panel is itself a dialog above the page; it is
/// closed first, or the new page would open behind it.
void openQuranStudyRoute(BuildContext context, String location) {
  final router = GoRouter.of(context);
  final route = ModalRoute.of(context);
  if (route is PopupRoute) Navigator.of(context).removeRoute(route);
  router.push<void>(location);
}
