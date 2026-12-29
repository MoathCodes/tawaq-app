import 'package:dorar_hadith/dorar_hadith.dart' show findArabicMatches;
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tawaq/core/text/card_text.dart';
import 'package:tawaq/core/widgets/app_card.dart';
import 'package:tawaq/core/widgets/flush_end.dart';
import 'package:tawaq/theme/theme.dart';

/// The one card a hadith is shown on, whatever list it comes from.
///
/// From the top: its ruling and what can be done with it, its text, where it
/// comes from, and a note. A part the source does not give is left out.
class HadithCard extends StatelessWidget {
  /// Creates a [HadithCard].
  const HadithCard({
    required this.text,
    required this.semanticsLabel,
    required this.onSelect,
    this.selected = false,
    this.focusNode,
    this.query = '',
    this.ruling,
    this.actions,
    this.fields = const [],
    this.note,
    super.key,
  });

  /// Lines of [text] shown before the hadith is opened.
  static const maxLines = 4;

  /// Dorar's text.
  final String text;

  /// Announced instead of the visible text.
  final String semanticsLabel;

  /// Opens the hadith in the reader.
  final VoidCallback onSelect;

  /// Whether the reader shows it.
  final bool selected;

  /// Keyboard focus.
  final FocusNode? focusNode;

  /// Words to mark in [text].
  final String query;

  /// Dorar's ruling.
  final Widget? ruling;

  /// Buttons at the end of the first row.
  final Widget? actions;

  /// Narrator, scholar and source.
  final List<Widget> fields;

  /// A last line about the hadith.
  final HadithNote? note;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    return AppCard(
      selected: selected,
      focusNode: focusNode,
      semanticsLabel: semanticsLabel,
      onPress: onSelect,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ruling != null || actions != null) ...[
            // A ruling too long to share the row gets one of its own.
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.end,
              overflowSpacing: AppSpacing.xs,
              children: [
                if (ruling case final ruling?)
                  ExcludeSemantics(child: ruling)
                else
                  const SizedBox.shrink(),
                if (actions case final actions?) FlushEnd(child: actions),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          ExcludeSemantics(
            child: Text.rich(
              _highlight(
                cardText(text),
                query,
                theme.colors,
                on: AppCard.decoration(theme, selected: selected).color!,
              ),
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.rtl,
              style: theme.typography.body.xl.copyWith(height: 1.9),
            ),
          ),
          if (fields.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: ExcludeSemantics(
                child: Wrap(
                  spacing: AppSpacing.lg,
                  runSpacing: AppSpacing.xs,
                  children: fields,
                ),
              ),
            ),
          if (note case final note?)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: note,
            ),
        ],
      ),
    );
  }
}

/// One quiet line about a hadith, such as an authentic one in its place.
class HadithNote extends StatelessWidget {
  /// Creates a [HadithNote].
  const HadithNote({required this.icon, required this.text, super.key});

  /// Sign of the note.
  final IconData icon;

  /// The note.
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final muted = theme.colors.mutedForeground;
    return Row(
      spacing: AppSpacing.sm,
      children: [
        Icon(icon, size: 16, color: muted),
        Expanded(
          child: Text(
            text,
            style: theme.typography.body.sm.copyWith(color: muted),
          ),
        ),
      ],
    );
  }
}

/// Marks [query] in [source], where the text lies [on] this colour.
TextSpan _highlight(
  String source,
  String query,
  FColors colors, {
  required Color on,
}) {
  final ranges = findArabicMatches(source, query);
  if (ranges.isEmpty) return TextSpan(text: source);
  var offset = 0;
  final spans = <TextSpan>[];
  for (final range in ranges) {
    if (range.start > offset)
      spans.add(TextSpan(text: source.substring(offset, range.start)));
    spans.add(
      TextSpan(
        text: source.substring(range.start, range.end),
        style: TextStyle(
          backgroundColor: Color.alphaBlend(
            colors.primary.withValues(alpha: 0.18),
            on,
          ),
          // No other weight: a match can end inside a word, and a second
          // font would break the joining of its Arabic letters.
          color: colors.foreground,
        ),
      ),
    );
    offset = range.end;
  }
  if (offset < source.length)
    spans.add(TextSpan(text: source.substring(offset)));
  return TextSpan(children: spans);
}
