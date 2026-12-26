import 'package:adhan_dart/adhan_dart.dart';
import 'package:hivez_flutter/hivez_flutter.dart';
import 'package:tawaq/feature/hadith/data/models/hadith_favorite.dart';
import 'package:tawaq/feature/hadith/data/models/hadith_recent_search.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/own_dhikr.dart';
import 'package:tawaq/feature/muslim_fortress/domain/models/tasbih_count.dart';
import 'package:tawaq/feature/prayer/domain/models/prayer_completion.dart';
import 'package:tawaq/feature/quran/data/models/quran_note.dart';
import 'package:tawaq/feature/quran/domain/models/khatmah.dart';
import 'package:tawaq/feature/quran/domain/models/quran_bookmark.dart';

part 'hive_adapters.g.dart';

/// Class for generating Hive adapters.
@GenerateAdapters(
  [
    AdapterSpec<PrayerCompletion>(),
    AdapterSpec<Prayer>(),
    AdapterSpec<CompletionStatus>(),
    AdapterSpec<HadithFavorite>(),
    AdapterSpec<HadithRecentSearch>(),
    AdapterSpec<QuranNote>(),
    AdapterSpec<QuranBookmark>(),
    AdapterSpec<QuranBookmarkKind>(),
    AdapterSpec<QuranBookmarkColor>(),
    AdapterSpec<Khatmah>(),
    AdapterSpec<KhatmahMark>(),
    AdapterSpec<KhatmahCatchUp>(),
    AdapterSpec<OwnDhikr>(),
    AdapterSpec<TasbihCount>(),
  ],
)
class HiveAdapters {}
