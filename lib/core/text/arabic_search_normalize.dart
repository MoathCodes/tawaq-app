/// Arabic search matching for the whole app.
///
/// `mushaf_reader` owns the rules. Apply them to **both** the query and the
/// text it is compared with. `dorar_hadith` has a copy of its own
/// (`normalizeArabicSearch`), because the two packages do not know each other.
library;

export 'package:mushaf_reader/mushaf_reader.dart'
    show arabicSearchContains, arabicSearchStartsWith, normalizeArabicForSearch;
