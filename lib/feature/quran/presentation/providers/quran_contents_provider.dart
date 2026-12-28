import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'quran_contents_provider.g.dart';

/// The lists of the contents panel.
enum QuranContentsTab { surahs, bookmarks, reflections, khatmah }

/// The contents panel: whether it is open, and the list it shows.
///
/// The list is remembered while the app runs, so it reopens where it was left.
@Riverpod(keepAlive: true)
class QuranContents extends _$QuranContents {
  @override
  ({bool open, QuranContentsTab tab}) build() =>
      (open: false, tab: QuranContentsTab.surahs);

  /// Opens or closes the panel.
  void setOpen({required bool open}) => state = (open: open, tab: state.tab);

  /// Shows [tab].
  void show(QuranContentsTab tab) => state = (open: state.open, tab: tab);
}
