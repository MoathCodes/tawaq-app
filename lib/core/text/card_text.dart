/// [text] as a card shows it: without the empty lines and edge spaces its
/// source has. Only white space changes, never a word.
///
/// An empty line at the end of a card's room hides that the text goes on.
String cardText(String text) => [
  for (final line in text.split('\n'))
    if (line.trim().isNotEmpty) line.trim(),
].join('\n');
