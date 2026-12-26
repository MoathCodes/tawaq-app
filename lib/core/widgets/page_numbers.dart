import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:tawaq/core/locale/locale_extension.dart';
import 'package:tawaq/core/locale/localized_digits.dart';

/// The pages [PageNumbers] offers when [page] of [pages] is open. Null is a gap.
///
/// Long lists always give seven places, so the buttons stay put while paging.
List<int?> pageNumberSlots({required int page, required int pages}) {
  if (pages <= 7) return [for (var i = 1; i <= pages; i++) i];
  if (page <= 4) return [1, 2, 3, 4, 5, null, pages];
  if (page >= pages - 3) {
    return [1, null, for (var i = pages - 4; i <= pages; i++) i];
  }
  return [1, null, page - 1, page, page + 1, null, pages];
}

/// Numbered pages in the app's language.
///
/// Looks like [FPagination], which can only write 1, 2, 3.
class PageNumbers extends StatelessWidget {
  /// Creates [PageNumbers].
  const new({
    required this.pages,
    required this.page,
    required this.onChange,
    super.key,
  });

  /// How many pages there are.
  final int pages;

  /// The open page, from 1.
  final int page;

  /// Called with the chosen page, from 1.
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    final style = context.theme.paginationStyle;
    final labels = FLocalizations.of(context) ?? FDefaultLocalizations();

    Widget item({
      required String label,
      required FTappableStyle tappableStyle,
      required VoidCallback? onPress,
      required Widget child,
      bool selected = false,
      Key? key,
    }) => Padding(
      key: key,
      padding: style.itemPadding,
      child: FTappable(
        style: tappableStyle,
        focusedOutlineStyle: style.focusedOutlineStyle,
        semanticsLabel: label,
        selected: selected,
        onPress: onPress,
        builder: (_, variants, _) => DecoratedBox(
          decoration: style.itemDecoration.resolve(variants),
          child: ConstrainedBox(
            constraints: style.itemConstraints,
            child: DefaultTextStyle(
              style: style.itemTextStyle.resolve(variants),
              child: IconTheme(
                data: style.itemIconStyle.resolve(variants),
                child: ExcludeSemantics(child: Center(child: child)),
              ),
            ),
          ),
        ),
      ),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        item(
          label: context.l10n.fortressPrevious,
          tappableStyle: style.actionTappableStyle,
          onPress: page > 1 ? () => onChange(page - 1) : null,
          child: context.theme.icons.chevronLeft(context),
        ),
        for (final slot in pageNumberSlots(page: page, pages: pages))
          if (slot == null)
            Padding(
              padding: style.itemPadding,
              child: ConstrainedBox(
                constraints: style.itemConstraints,
                child: DefaultTextStyle(
                  style: style.ellipsisTextStyle,
                  child: const ExcludeSemantics(
                    child: Center(child: Text('…')),
                  ),
                ),
              ),
            )
          else
            item(
              key: ValueKey(slot),
              label: labels.paginationPageSemanticsLabel(slot),
              tappableStyle: style.pageTappableStyle,
              selected: slot == page,
              onPress: () => onChange(slot),
              child: Text(localizedDigits(context.l10n, '$slot')),
            ),
        item(
          label: context.l10n.next,
          tappableStyle: style.actionTappableStyle,
          onPress: page < pages ? () => onChange(page + 1) : null,
          child: context.theme.icons.chevronRight(context),
        ),
      ],
    );
  }
}
