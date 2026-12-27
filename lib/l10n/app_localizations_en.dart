// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get hadithLookupPrompt =>
      'Type at least two characters to search suggestions.';

  @override
  String get hadithLookupFailed => 'Could not load suggestions. Try again.';

  @override
  String get hadithRecentsLoadFailed =>
      'Could not load recent searches. Try again.';

  @override
  String get hadithRecentsUpdateFailed =>
      'Could not update recent searches. Try again.';

  @override
  String get quranSearchPrompt =>
      'Type at least two characters to search the Quran.';

  @override
  String get sharePageLoadFailed => 'Could not load this page. Try again.';

  @override
  String get shareImageExportFailed => 'Could not export the image. Try again.';

  @override
  String get reflectionsLoadFailed =>
      'Could not load your reflections. Try again.';

  @override
  String get reflectionDeleteFailed =>
      'Could not delete this reflection. Try again.';

  @override
  String get appStartupFailed => 'Could not start Tawaq. Try again.';

  @override
  String get prayerAnalyticsLoadFailed =>
      'Could not load prayer analytics. Try again.';

  @override
  String get prayerHistoryStartupFailed =>
      'Could not prepare prayer history. Try again.';

  @override
  String get studySelectionHint =>
      'Select an ayah in the Mushaf to open its tafsir, translation, and your reflection.';

  @override
  String get studySelectionLoadFailed =>
      'Could not load the selected ayah. Try again.';

  @override
  String get close => 'Close';

  @override
  String get globalPlaybackChooseMoshaf => 'Choose a recitation';

  @override
  String get globalPlaybackChooseReciter => 'Choose a reciter';

  @override
  String get globalPlaybackChooseSurah => 'Choose a surah';

  @override
  String get globalPlaybackReplay => 'Replay';

  @override
  String get a11yExpandSidebar => 'Expand sidebar';

  @override
  String get a11yNavigationUnavailable => 'Unavailable';

  @override
  String get a11yOpenLocationSettings => 'Open location settings';

  @override
  String a11ySettingsDecreaseIqamah(String prayer) {
    return 'Decrease $prayer iqamah minutes';
  }

  @override
  String a11ySettingsIncreaseIqamah(String prayer) {
    return 'Increase $prayer iqamah minutes';
  }

  @override
  String a11ySettingsResetIqamah(String prayer) {
    return 'Reset $prayer iqamah to default';
  }

  @override
  String get a11ySwitchToDarkTheme => 'Switch to dark theme';

  @override
  String get a11ySwitchToLightTheme => 'Switch to light theme';

  @override
  String get a11yWindowClose => 'Close window';

  @override
  String get a11yWindowMaximize => 'Maximize window';

  @override
  String get a11yWindowMinimize => 'Minimize window';

  @override
  String get a11yWindowRestore => 'Restore window';

  @override
  String get about => 'About';

  @override
  String get addReflection => 'Add a reflection...';

  @override
  String get adhan => 'Adhan';

  @override
  String get adhanAdjustments => 'Adhan adjustments (minutes)';

  @override
  String get adhanAlertPositionCenter => 'Center';

  @override
  String get adhanAlertPositionLabel => 'In-app alert position';

  @override
  String get adhanAlertPositionTopEnd => 'Top right';

  @override
  String get adhanAlertPositionTopStart => 'Top left';

  @override
  String adhanAlertTitle(String prayer) {
    return 'Adhan — $prayer';
  }

  @override
  String adhanHoursAgo(int hours) {
    final intl.NumberFormat hoursNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String hoursString = hoursNumberFormat.format(hours);

    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hoursString hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String adhanMinsAgo(int mins) {
    final intl.NumberFormat minsNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String minsString = minsNumberFormat.format(mins);

    String _temp0 = intl.Intl.pluralLogic(
      mins,
      locale: localeName,
      other: '$minsString minutes ago',
      one: '1 minute ago',
      zero: 'just now',
    );
    return '$_temp0';
  }

  @override
  String get adhanMuezzinAbedAlbasaei => 'Abed Al-Basaei';

  @override
  String get adhanMuezzinAhmadNufais => 'Ahmad Nufais';

  @override
  String get adhanMuezzinGhaziAlSaadoni => 'Ghazi Al-Saadoni';

  @override
  String get adhanMuezzinHamadDeghreri => 'Hamad Deghreri';

  @override
  String get adhanMuezzinHamdanAlMalki => 'Hamdan Al-Malki';

  @override
  String get adhanMuezzinIbrahimAlArkani => 'Ibrahim Al-Arkani';

  @override
  String get adhanMuezzinMajedAlHamathani => 'Majed Al-Hamathani';

  @override
  String get adhanMuezzinMakkah => 'Makkah';

  @override
  String get adhanMuezzinMansoorAlZahrani => 'Mansoor Az-Zahrani';

  @override
  String get adhanMuezzinMisharyAlafasi => 'Mishary Alafasi';

  @override
  String get adhanMuezzinMohammadAlMenshawy => 'Mohammad Al-Menshawy';

  @override
  String get adhanMuezzinMohammadRefat => 'Mohammad Refat';

  @override
  String get adhanMuezzinNasserAlQatami => 'Nasser Al-Qatami';

  @override
  String get adhanMuezzinSuhaibKhatba => 'Suhaib Khatba';

  @override
  String get adhanOsNotificationBody => 'It\'s time to pray.';

  @override
  String adhanPlayingTitle(String prayer) {
    return 'Adhan — $prayer';
  }

  @override
  String get adhanSectionSubtitle =>
      'Choose adhan and iqamah sounds and how prayer-time alerts appear. The alert menu on the Prayer page decides whether each event is silent, plays sound, or shows a notification.';

  @override
  String get adhanSectionTitle => 'Prayer alerts';

  @override
  String get adhanShowAlertLabel => 'Show in-app alert';

  @override
  String get adhanShowOsNotificationLabel => 'Show OS notification';

  @override
  String get adhanSoundLabel => 'Adhan sound';

  @override
  String get adhanStop => 'Stop';

  @override
  String get adhanVolumeLabel => 'Alert volume (adhan and iqamah)';

  @override
  String get advancedSettingsTitle => 'Advanced settings';

  @override
  String get appearance => 'Appearance';

  @override
  String get appName => 'Tawaq';

  @override
  String get appTextSize => 'App text size';

  @override
  String get appTextSizeCompact => 'Compact';

  @override
  String get appTextSizeExtraLarge => 'Extra large';

  @override
  String get appTextSizeLarge => 'Large';

  @override
  String get appTextSizeNormal => 'Default';

  @override
  String get appTextSizeShortExtraLarge => 'XL';

  @override
  String get appTextSizeSubtitle =>
      'Controls menus, labels, and other interface text.';

  @override
  String get arabic => 'Arabic';

  @override
  String get asr => 'Asr';

  @override
  String get autoLocationDisabled => 'Tap to enable automatic location';

  @override
  String get autoLocationEnabled => 'Location updates automatically';

  @override
  String get autoLocationMapOverlay =>
      'Location is updated automatically. Turn off the switch above to pick a location on the map.';

  @override
  String get autoSelectOrMap => 'Auto select or map';

  @override
  String get ayahBookmark => 'Bookmark';

  @override
  String ayahCopied(String reference) {
    return 'Copied $reference';
  }

  @override
  String get ayahActions => 'Ayah actions';

  @override
  String get ayahCopy => 'Copy';

  @override
  String get ayahLabel => 'Ayah';

  @override
  String get ayahShare => 'Share';

  @override
  String get back => 'Back';

  @override
  String get basicParametersTitle => 'Basic parameters';

  @override
  String get bestStreak => 'Best streak';

  @override
  String get blue => 'Blue';

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get calculationMethod => 'Calculation method';

  @override
  String get cancel => 'Cancel';

  @override
  String get changingTimezone => 'Changing timezone';

  @override
  String get chooseCalculationMethod => 'Choose your calculation method';

  @override
  String get chooseLocation => 'Choose location';

  @override
  String get collapse => 'Collapse';

  @override
  String get collapsePanel => 'Collapse panel';

  @override
  String get colorTheme => 'Color palette';

  @override
  String get colorThemeSubtitle => 'Choose a color palette.';

  @override
  String get completed => 'Completed';

  @override
  String get completionStatus => 'Completion status';

  @override
  String get coordinates => 'Coordinates';

  @override
  String get currentPrayer => 'Current prayer';

  @override
  String get currentEvent => 'Now';

  @override
  String get currentStreak => 'Current streak';

  @override
  String get prayerTimeRemaining => 'Time remaining';

  @override
  String get prayerTimeSinceStart => 'Since prayer began';

  @override
  String get eventTimeSinceStart => 'Since it began';

  @override
  String get eventTimeRemaining => 'Time remaining';

  @override
  String get customParametersCollapsedHint =>
      'Tap to configure custom calculation parameters';

  @override
  String get customParametersLabel => 'Custom parameters';

  @override
  String get customParametersTitle => 'Custom parameters';

  @override
  String get daily => 'Daily';

  @override
  String get dark => 'Dark';

  @override
  String get decimalPlaceholder => '0.0';

  @override
  String get defaultLocation => 'Default location';

  @override
  String get defaultSurahName => 'Al-Fatihah';

  @override
  String get deleteReflection => 'Delete reflection';

  @override
  String get deleteReflectionConfirm =>
      'Delete this reflection? This cannot be undone.';

  @override
  String get desktopForceMacStyleWindowControls =>
      'Use macOS-style window controls';

  @override
  String get desktopLaunchAtLogin => 'Start at login';

  @override
  String get desktopLaunchAtLoginHint =>
      'Start hidden in tray was also enabled so adhan alerts work after login.';

  @override
  String get desktopLaunchToTray => 'Start hidden in tray';

  @override
  String get desktopMinimizeToTray => 'Hide to tray when minimizing';

  @override
  String get desktopMinimizeToTrayOnClose =>
      'Hide to tray when closing the window';

  @override
  String get desktopSectionSubtitle =>
      'System tray, window behaviour, and startup on desktop.';

  @override
  String get desktopSectionTitle => 'Desktop';

  @override
  String get detectTimezone => 'Detect timezone';

  @override
  String get detectTimezoneNotImplemented =>
      'Timezone detection is not implemented here.';

  @override
  String get deviceLocationNotImplemented =>
      'Using device location is not implemented here.';

  @override
  String get dhuhr => 'Dhuhr';

  @override
  String get done => 'Done';

  @override
  String get dragTheMapTip => 'Drag the map to position the pin';

  @override
  String get dubai => 'Dubai';

  @override
  String get editsSavedDescription =>
      'Your changes have been saved successfully.';

  @override
  String get editsSavedTitle => 'Edits were saved';

  @override
  String get egyptian => 'Egyptian General Authority of Survey';

  @override
  String get english => 'English';

  @override
  String get englishLanguage => 'English';

  @override
  String get errorLoadingTafsir => 'Error loading tafsir';

  @override
  String get errorLoadingTranslation => 'Error loading translation';

  @override
  String get errorNotFoundPage =>
      'we couldn\'t find this page please make sure you entered the correct url.';

  @override
  String errorOccurredWhile(String whileError) {
    return 'Error occurred while $whileError';
  }

  @override
  String get errorUpdatingLocationDescription =>
      'Your coordinates were updated successfully, but we couldn\'t get your location name. This won\'t affect the app\'s functionality.';

  @override
  String get errorUpdatingLocationTitle =>
      'Error occurred while updating location';

  @override
  String get expandPanel => 'Expand panel';

  @override
  String get fajr => 'Fajr';

  @override
  String get fajrAngleLabel => 'Fajr angle (°)';

  @override
  String get footnote => 'Footnote';

  @override
  String get fortressBenefit => 'Benefit';

  @override
  String get fortressShareDetailsFailed =>
      'Could not load the selected study details. Retry, or deselect them to share the thikr.';

  @override
  String get fortressShare => 'Share dua';

  @override
  String get fortressRepetition => 'Repetition count';

  @override
  String get fortressBrowseWeakHadith => 'Weak & fabricated hadiths';

  @override
  String get fortressCompleted => 'Completed';

  @override
  String get fortressDhikrCopied => 'Dhikr copied';

  @override
  String get fortressEmptyFavoritesHint =>
      'Tap the bookmark icon next to any section to add it here';

  @override
  String get fortressEmptyFavoritesTitle => 'No favorite sections yet';

  @override
  String get fortressEmptySearchHint => 'Try different search terms';

  @override
  String get fortressEmptySearchTitle => 'No search results';

  @override
  String get fortressFakeHadithGuide => 'Weak & fabricated hadith guide';

  @override
  String get fortressFakeHadithIntro =>
      'Reference list from Hisn al-Muslim of hadiths scholars warn against.';

  @override
  String get fortressFavorites => 'Favorites';

  @override
  String get fortressFilterAuthenticity => 'Filter by grading';

  @override
  String get fortressFilterChaptersHint => 'Find a chapter';

  @override
  String get fortressFinish => 'Finish';

  @override
  String get fortressHideDetails => 'Hide details';

  @override
  String get fortressLoadError => 'Failed to load adhkar';

  @override
  String fortressMoreFavoriteChapters(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Plus $countString more chapters…',
      one: 'Plus 1 more chapter…',
    );
    return '$_temp0';
  }

  @override
  String get fortressNoAdhkarInChapter => 'No adhkar in this chapter';

  @override
  String get fortressNoFavoriteChapters =>
      'No favorites yet. The bookmark beside a chapter adds it here.';

  @override
  String get fortressNoRecommendations =>
      'No recommendations available right now';

  @override
  String get fortressNoSearchResults => 'No results found';

  @override
  String get fortressPrevious => 'Previous';

  @override
  String get fortressReadingHint =>
      'Tap the dhikr to count · Swipe horizontally to navigate · Space to count';

  @override
  String get fortressReadLong => 'Long reading';

  @override
  String get fortressReadMedium => 'Medium reading';

  @override
  String get fortressReadShort => 'Short reading';

  @override
  String get fortressRecommendedNow => 'Recommended now';

  @override
  String get fortressRelatedHadith => 'Related hadith';

  @override
  String fortressRemainingCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString remaining',
      one: '1 remaining',
      zero: 'None remaining',
    );
    return '$_temp0';
  }

  @override
  String get fortressRetry => 'Retry';

  @override
  String get fortressSearchContents => 'Adhkar';

  @override
  String get fortressSearchHint => 'Search all adhkar';

  @override
  String get fortressSearchLabel => 'Search all adhkar';

  @override
  String get fortressSearchOpen => 'Search adhkar';

  @override
  String get fortressSearchTitles => 'Chapters';

  @override
  String get fortressSharh => 'Explanation';

  @override
  String get fortressShowDetails => 'Show details';

  @override
  String get fortressShowLess => 'Show less';

  @override
  String get fortressShowMore => 'Show more';

  @override
  String get fortressShowSharh => 'Show explanation';

  @override
  String get fortressShowSource => 'Show source';

  @override
  String get fortressSourceReference => 'Source';

  @override
  String get fortressStartReading => 'Start reading';

  @override
  String fortressSupplicationCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString adhkar',
      one: '1 dhikr',
    );
    return '$_temp0';
  }

  @override
  String fortressSupplicationsInSection(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString adhkar in this section',
      one: '1 dhikr in this section',
    );
    return '$_temp0';
  }

  @override
  String get fortressVirtue => 'Virtue';

  @override
  String get fortressWeakHadithWarning =>
      'Warning: this dhikr is weak or fabricated';

  @override
  String get fortressWelcomeSubtitle =>
      'Browse chapters from the list, or start from recommendations for your time or favorites.';

  @override
  String get fortressWelcomeTitle => 'Choose a chapter and begin dhikr';

  @override
  String get gettingLocation => 'Getting location';

  @override
  String get goToPrayerPage => 'Go to Prayer Page';

  @override
  String get graphicalAnalysis => 'Graphical analysis';

  @override
  String get green => 'Green';

  @override
  String get hadith => 'Hadith';

  @override
  String get hadithActiveFilters => 'Active filters';

  @override
  String get hadithAlternateHadithSahih => 'Alternate authentic Hadith';

  @override
  String get hadithBackToSearch => 'Back to search';

  @override
  String get hadithBooks => 'Books';

  @override
  String get hadithClearAllFilters => 'Clear all filters';

  @override
  String get hadithClearAllRecents => 'Clear all';

  @override
  String get hadithCopyFailed => 'Could not copy the text. Try again.';

  @override
  String get hadithCopied => 'Hadith copied';

  @override
  String get hadithInauthenticCopied => 'Text copied with its ruling';

  @override
  String get hadithDegreeAll => 'All degrees';

  @override
  String get hadithDegreeAuthenticChain => 'Chains scholars ruled authentic';

  @override
  String get hadithDegreeAuthenticHadith => 'Hadiths scholars ruled authentic';

  @override
  String get hadithDegrees => 'Degrees';

  @override
  String get hadithDegreeWeakChain => 'Chains scholars ruled weak';

  @override
  String get hadithDegreeWeakHadith => 'Hadiths scholars ruled weak';

  @override
  String get hadithDetailsTab => 'Details';

  @override
  String hadithFieldLabel(String label) {
    return '$label:';
  }

  @override
  String get hadithFilterTab => 'Filters';

  @override
  String hadithShareDetailsFailed(String sections) {
    return 'Could not load: $sections. Retry or turn off the selected detail to export the image.';
  }

  @override
  String get hadithShareJudgmentRequired =>
      'The ruling stays on the image unless Dorar highlights it as acceptable.';

  @override
  String get hadithGradeExplanation => 'Grade explanation';

  @override
  String get hadithMuhaddith => 'Muhaddith';

  @override
  String get hadithMoreActions => 'More hadith actions';

  @override
  String get hadithNarrator => 'Narrator';

  @override
  String get hadithNarrators => 'Narrators';

  @override
  String get hadithNoDetailsSelected =>
      'Select a hadith from results to view details';

  @override
  String get hadithOpenFilters => 'Filters';

  @override
  String get hadithRecentSearches => 'Recent searches';

  @override
  String get hadithResetFilters => 'Reset filters';

  @override
  String hadithResultsOnPage(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString results on this page',
      one: '1 result on this page',
    );
    return '$_temp0';
  }

  @override
  String hadithResultsCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString results',
      one: '1 result',
      zero: 'No results',
    );
    return '$_temp0';
  }

  @override
  String hadithResultIdentity(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Result $numberString';
  }

  @override
  String get hadithScholars => 'Scholars';

  @override
  String get hadithScope => 'Scope';

  @override
  String get hadithSearchAction => 'Search';

  @override
  String get hadithSearchHint => 'Search hadith...';

  @override
  String get hadithSearchMethod => 'Search method';

  @override
  String get hadithSearchMethodAllWords => 'All words';

  @override
  String get hadithSearchMethodAnyWord => 'Any word';

  @override
  String get hadithSearchMethodExactMatch => 'Exact match';

  @override
  String get hadithSharh => 'Explanation';

  @override
  String get hadithShare => 'Share hadith';

  @override
  String get hadithNumberOrPage => 'Number or page';

  @override
  String get hadithSimilarHadith => 'Similar Hadith';

  @override
  String get hadithSource => 'Source';

  @override
  String hadithSourceCitation(String book, String reference) {
    return '$book ($reference)';
  }

  @override
  String get hadithSpecialist => 'With takhrij';

  @override
  String get hadithSpecialistHint =>
      'Only return hadiths that include takhrij in their metadata';

  @override
  String get hadithTakhrij => 'Takhrij';

  @override
  String get hadithTypeToSearch => 'Type to search...';

  @override
  String get hadithUsulHadith => 'Usul al-Hadith';

  @override
  String get highLatitudeRule_middleOfTheNight => 'Middle of the Night';

  @override
  String get highLatitudeRule_seventhOfTheNight => 'Seventh of the Night';

  @override
  String get highLatitudeRule_twilightAngle => 'Twilight angle';

  @override
  String get highLatitudeRuleLabel => 'High latitude rule';

  @override
  String hizbLabel(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Hizb $numberString';
  }

  @override
  String get integerPlaceholder => '0';

  @override
  String get invalidCoordinatesDescription =>
      'Please enter valid latitude and longitude values.';

  @override
  String get invalidCoordinatesTitle => 'Invalid coordinates';

  @override
  String get invalidParametersDescription =>
      'Check your values. The Fajr and Isha angles must be above 0 and at most 30 degrees, and the Isha interval cannot be negative.';

  @override
  String get invalidParametersTitle => 'Invalid parameters';

  @override
  String get iqamah => 'Iqamah';

  @override
  String get iqamahAdjustment => 'Iqamah adjustment';

  @override
  String get iqamahAfterAdhan => 'Iqamah (minutes after adhan)';

  @override
  String iqamahAlertTitle(String prayer) {
    return 'Iqamah — $prayer';
  }

  @override
  String get iqamahMuezzinMadinah => 'Madinah';

  @override
  String get iqamahMuezzinYasserAlDossari => 'Yasser Al-Dossari';

  @override
  String get iqamahOsNotificationBody => 'Iqamah time has arrived.';

  @override
  String iqamahPlayingTitle(String prayer) {
    return 'Iqamah — $prayer';
  }

  @override
  String get iqamahSavedDescription =>
      'Your iqamah adjustments have been saved successfully.';

  @override
  String iqamahSavedForPrayer(String prayer) {
    return 'Saved iqamah adjustment for $prayer.';
  }

  @override
  String get iqamahSavedTitle => 'Iqamah adjustments saved';

  @override
  String get iqamahSoundLabel => 'Iqamah sound';

  @override
  String iqamahSubtitleMessage(int iqamahMins) {
    final intl.NumberFormat iqamahMinsNumberFormat = intl.NumberFormat.compact(
      locale: localeName,
    );
    final String iqamahMinsString = iqamahMinsNumberFormat.format(iqamahMins);

    return '+$iqamahMinsString minutes';
  }

  @override
  String get isha => 'Isha';

  @override
  String get ishaAngleLabel => 'Isha angle (°)';

  @override
  String get ishaIntervalLabel => 'Isha interval (min)';

  @override
  String get islamicTheme => 'Manuscript';

  @override
  String get jamaah => 'Jamaah';

  @override
  String get jamaahRate => 'Jamaah rate';

  @override
  String get jumuah => 'Jumuah';

  @override
  String juzLabel(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Juz $numberString';
  }

  @override
  String get karachi => 'University of Islamic Sciences, Karachi';

  @override
  String get keyboardShortcutsCategorySubtitle =>
      'Available when using the app on desktop.';

  @override
  String get keyboardShortcutsSectionSubtitle =>
      'Reference list of keyboard shortcuts available on desktop. Shortcuts work app-wide from any screen, including this one. They cannot be customized.';

  @override
  String get keyboardShortcutsSectionTitle => 'Keyboard shortcuts';

  @override
  String get keyboardShortcutsTabTitle => 'Shortcuts';

  @override
  String get kuwait => 'Kuwait';

  @override
  String get languageLabel => 'Language';

  @override
  String get lastThirdOfTheNight => 'Last third of the night';

  @override
  String get late => 'Late';

  @override
  String get lateRate => 'Late rate';

  @override
  String get latitude => 'Latitude';

  @override
  String get light => 'Light';

  @override
  String get loading => 'Loading...';

  @override
  String get loadingAnalytics => 'Loading analytics';

  @override
  String get loadingLocationSettings => 'Loading location settings';

  @override
  String get loadingSchedule => 'Loading schedule';

  @override
  String get locationCoordinatesLookupFailed =>
      'Could not determine timezone from coordinates.';

  @override
  String get placeSearchFailed =>
      'Could not search for places. Check your connection and try again.';

  @override
  String get locationPermissionDenied => 'Location permission was denied.';

  @override
  String get locationPermissionDeniedForever =>
      'Location permission is permanently denied. Enable it in system settings.';

  @override
  String get locationSectionSubtitle =>
      'Set your geographical location and timezone for accurate prayer times.';

  @override
  String get locationSectionTitle => 'Location';

  @override
  String get locationServicesDisabled => 'Location services are disabled.';

  @override
  String get lockToPreventEdits => 'Lock to prevent edits';

  @override
  String get logPrayerStatus => 'Log this prayer';

  @override
  String get longitude => 'Longitude';

  @override
  String get madhab_hanafi => 'Hanafi';

  @override
  String get madhab_shafi => 'Shafi';

  @override
  String get madhabLabel => 'Madhab';

  @override
  String get maghrib => 'Maghrib';

  @override
  String get maghribAngleLabel => 'Maghrib angle (°)';

  @override
  String get mediaSessionAppName => 'Tawaq';

  @override
  String mediaSessionAudioBy(String source) {
    return 'Audio by $source';
  }

  @override
  String get menuAddBookmark => 'Add bookmark';

  @override
  String get menuAddFavorite => 'Add to favorites';

  @override
  String get menuCopyText => 'Copy text';

  @override
  String get menuOpen => 'Open';

  @override
  String get menuRemoveBookmark => 'Remove bookmark';

  @override
  String get menuRemoveFavorite => 'Remove from favorites';

  @override
  String get midnight => 'Midnight';

  @override
  String get minute => 'min';

  @override
  String get missed => 'Missed';

  @override
  String get missedRate => 'Missed rate';

  @override
  String get monthly => 'Monthly';

  @override
  String get moonsightingCommittee => 'Moonsighting Committee';

  @override
  String get morocco => 'Morocco';

  @override
  String get muslimFortress => 'Muslim Fortress';

  @override
  String get muslimWorldLeague => 'Muslim World League';

  @override
  String get sage => 'Sage';

  @override
  String get neutral => 'Neutral';

  @override
  String get omarchy => 'Omarchy';

  @override
  String get next => 'Next';

  @override
  String get nextPrayer => 'Next prayer';

  @override
  String get nextEvent => 'Up next';

  @override
  String get noDataAvailable => 'No data available';

  @override
  String get prayerAnalyticsPeriodLast7Days => 'Last 7 days';

  @override
  String get prayerAnalyticsPeriodLast30Days => 'Last 30 days';

  @override
  String get prayerAnalyticsPeriodLast365Days => 'Last 365 days';

  @override
  String get prayerAnalyticsNoRecords => 'No prayer records for this period';

  @override
  String get prayerAnalyticsNoRecordsHint =>
      'Record a prayer status in today’s schedule to see it here.';

  @override
  String get noReflectionsMatchSearch => 'No reflections match your search';

  @override
  String get noReflectionsYet =>
      'No reflections yet. Select an ayah and write one to see it here.';

  @override
  String get noResults => 'No results found.';

  @override
  String get noResultsFound => 'No results found';

  @override
  String get northAmerica => 'North America (ISNA)';

  @override
  String get noTafsirAvailable => 'No tafsir available for this ayah';

  @override
  String noteTimeDaysAgo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days ago',
      one: 'a day ago',
    );
    return '$_temp0';
  }

  @override
  String noteTimeMonthsAgo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString months ago',
      one: 'last month',
    );
    return '$_temp0';
  }

  @override
  String get noteTimeToday => 'Today';

  @override
  String noteTimeWeeksAgo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString weeks ago',
      one: 'a week ago',
    );
    return '$_temp0';
  }

  @override
  String noteTimeYearsAgo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString years ago',
      one: 'a year ago',
    );
    return '$_temp0';
  }

  @override
  String get noteTimeYesterday => 'Yesterday';

  @override
  String get noTranslationAvailable => 'No translation available for this ayah';

  @override
  String get nowActive => 'Now active';

  @override
  String get onboardingFinishAction => 'Get started';

  @override
  String get onboardingFinishPreviewUnavailable =>
      'Set your location to preview today\'s prayer times.';

  @override
  String get onboardingFinishSubtitle =>
      'Your prayer times are ready. You can adjust any setting later from Settings.';

  @override
  String get onboardingFinishTitle => 'You\'re all set';

  @override
  String get onboardingLanguageArabic => 'العربية';

  @override
  String get onboardingLanguageEnglish => 'English';

  @override
  String get onboardingLanguageStepHint =>
      'Choose the language you prefer for menus and labels.';

  @override
  String get onboardingLocationTipSubtitle =>
      'We use your city only to calculate accurate prayer times. Your location is stored on this device.';

  @override
  String get onboardingOpenSetupAction => 'Open setup';

  @override
  String get onboardingRerunSubtitle =>
      'Walk through language, location, prayer times, and notifications again.';

  @override
  String get onboardingRerunTitle => 'Run setup again';

  @override
  String get onboardingSetUpLater => 'Set up later';

  @override
  String get onboardingStepFinish => 'Ready to go';

  @override
  String onboardingStepFinishSubtitle(String appName) {
    return 'Review today\'s schedule and start using $appName.';
  }

  @override
  String get onboardingStepIqamah => 'Iqamah offsets';

  @override
  String get onboardingStepIqamahSubtitle =>
      'Minutes after adhan until iqamah for each prayer.';

  @override
  String get onboardingStepLanguage => 'Language';

  @override
  String get onboardingStepLanguageSubtitle =>
      'Pick how you\'d like to use the app.';

  @override
  String get onboardingStepLocation => 'Your location';

  @override
  String get onboardingStepLocationSubtitle =>
      'Set your city so prayer times match where you are.';

  @override
  String get onboardingStepNotifications => 'Notifications';

  @override
  String get onboardingStepNotificationsSubtitle =>
      'Choose adhan sounds and how alerts appear.';

  @override
  String get onboardingStepPrayerTimes => 'Prayer times';

  @override
  String get onboardingStepPrayerTimesSubtitle =>
      'Calculation method and time format.';

  @override
  String get onboardingStepTheme => 'Appearance';

  @override
  String get onboardingStepThemeSubtitle =>
      'Theme palette and interface text size.';

  @override
  String get onboardingStepWelcome => 'Welcome';

  @override
  String onboardingStepWelcomeSubtitle(String appName) {
    return 'A quick setup to personalize $appName for you.';
  }

  @override
  String get onboardingWelcomeSubtitle =>
      'We\'ll help you set up prayer times, notifications, and appearance in a few guided steps.';

  @override
  String get onboardingWelcomeTipSubtitle =>
      'You can revisit any of these choices later in Settings.';

  @override
  String onboardingWelcomeTitle(String appName) {
    return 'Welcome to $appName';
  }

  @override
  String get onTime => 'On time';

  @override
  String get onTimePrayersLast30Days => 'On time prayers (last 30 days)';

  @override
  String get onTimePrayersLast365Days => 'On time prayers (last 365 days)';

  @override
  String get onTimePrayersLast7Days => 'On time prayers (last 7 days)';

  @override
  String get onTimePrayersToday => 'On time prayers (today)';

  @override
  String get onTimeRate => 'On time rate';

  @override
  String get openFolder => 'Open folder';

  @override
  String get openFolderFailed => 'Could not open folder';

  @override
  String get optionalHint => 'Optional';

  @override
  String get or => 'or';

  @override
  String get orange => 'Orange';

  @override
  String get other => 'Other';

  @override
  String pageJuzInfo(int page, int juz) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);
    final intl.NumberFormat juzNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String juzString = juzNumberFormat.format(juz);

    return 'Page $pageString • Juz $juzString';
  }

  @override
  String pageLabel(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Page $pageString';
  }

  @override
  String get pageNotFound => 'Page not found';

  @override
  String get pageNotFoundDescription =>
      'This page doesn\'t exist. Please go back to the home page.';

  @override
  String get parametersSavedDescription =>
      'Your custom parameters have been saved successfully.';

  @override
  String get parametersSavedTitle => 'Parameters saved';

  @override
  String get performanceIndicator => 'Performance Indicator';

  @override
  String get placeholdersHint =>
      'Madhab and other options can be configured later. These inputs are placeholders.';

  @override
  String get playerAnalytics => 'Prayer analytics';

  @override
  String get pleaseSelectMethod => 'Please select a calculation method.';

  @override
  String get prayer => 'Prayer';

  @override
  String get prayerAlertDismiss => 'Dismiss';

  @override
  String get prayerLocationRequiredAction => 'Open location settings';

  @override
  String get prayerLocationRequiredSubtitle =>
      'Prayer times need your coordinates. Open location settings to pick a city on the map or enter them manually.';

  @override
  String get prayerLocationRequiredTitle => 'Set your location';

  @override
  String get prayerMethodRequiredSubtitle =>
      'The saved method has no Fajr and Isha angles, so prayer times cannot be calculated. Open the prayer settings and pick a method.';

  @override
  String get prayerMethodRequiredTitle => 'Choose a calculation method';

  @override
  String get prayerSettingsSubtitle =>
      'Settings for prayer times, tracking, and related configurations.';

  @override
  String get prayerSettingsTitle => 'Prayer settings';

  @override
  String get prayerTimeAdjustmentsTitle => 'Prayer time adjustments (minutes)';

  @override
  String get prayerTimes => 'Prayer times';

  @override
  String get prayerTrackerSubtitle =>
      'Track your prayers and stay consistent, click on a prayer to mark it as completed.';

  @override
  String get prayerTrackerTitle => 'Prayer tracker';

  @override
  String get prepareForPrayer => 'Prepare yourself for the prayer.';

  @override
  String get previewFailed => 'The preview could not play. Try again.';

  @override
  String get previewListen => 'Preview';

  @override
  String get qatar => 'Qatar';

  @override
  String get quran => 'Holy Quran';

  @override
  String quranAyahSearchPreviewTruncated(String preview) {
    return '$preview...';
  }

  @override
  String get quranDoublePageWidthFallback =>
      'Not enough width for a two-page spread — showing one page.';

  @override
  String get quranLayoutDoublePage => 'Double page';

  @override
  String get quranLayoutStudyMode => 'Study mode';

  @override
  String get quranStudyDismissSelection => 'Dismiss ayah selection';

  @override
  String get quranNoMatchingReciters => 'No matching reciters';

  @override
  String get quranPlayAyah => 'Play this ayah';

  @override
  String get quranPlayRange => 'Play a range…';

  @override
  String get quranPlaySelection => 'Play selection';

  @override
  String get quranPlaySurah => 'Play this surah';

  @override
  String get quranRangeChooseSyncedReciter => 'Choose synced reciter';

  @override
  String get quranRangeFirstAyah => 'First ayah';

  @override
  String get quranRangeFrom => 'From — surah & ayah';

  @override
  String get quranRangeFromAyah => 'From — ayah';

  @override
  String get quranRangeFromShort => 'From';

  @override
  String get quranRangeFromSurah => 'From — surah';

  @override
  String get quranRangeHizbBoundsNotFound => 'Could not load hizb boundaries';

  @override
  String get quranRangeHizbNotFound => 'Could not find the hizb for this ayah';

  @override
  String get quranRangeJuzBoundsNotFound => 'Could not load juz boundaries';

  @override
  String get quranRangeJuzNotFound => 'Could not find the juz for this ayah';

  @override
  String get quranRangeLastAyah => 'Last ayah';

  @override
  String get quranRangeModeLabel => 'End behavior';

  @override
  String get quranRangePlay => 'Play range';

  @override
  String get quranRangePresetAyah => 'This ayah';

  @override
  String get quranRangePresetContinueFromHere => 'From here on';

  @override
  String get quranRangePresetCustom => 'Custom';

  @override
  String get quranRangePresetFailed => 'Could not apply this range preset';

  @override
  String get quranRangePresetHizb => 'This hizb';

  @override
  String get quranRangePresetJuz => 'This juz';

  @override
  String get quranRangePresetSurah => 'This surah';

  @override
  String quranRangeRepeatChip(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '×$countString';
  }

  @override
  String get quranRangeRepeatEachAyah => 'Repeat each ayah';

  @override
  String get quranRangeRepeatOnce => 'Once';

  @override
  String get quranRangeRepeatSelection => 'Repeat range';

  @override
  String quranRangeRepeatTimes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString times';
  }

  @override
  String get quranRangeRepeatTwice => 'Twice';

  @override
  String get quranRangeRequiresTimedReciter =>
      'Select a synced reciter to play this ayah range';

  @override
  String get quranRangeSuggestedHint =>
      'Suggested from where you are reading. Playing it keeps it as your range.';

  @override
  String get quranRangeTitle => 'Range & repeat';

  @override
  String get quranRangeTo => 'To — surah & ayah';

  @override
  String get quranRangeToAyah => 'To — ayah';

  @override
  String get quranRangeToShort => 'To';

  @override
  String get quranRangeToSurah => 'To — surah';

  @override
  String get quranRecitationApply => 'Apply';

  @override
  String get quranRecitationAutoScroll => 'Auto-scroll';

  @override
  String get quranRecitationAutoScrollDesc =>
      'Automatically scroll the mushaf page to follow the recitation position.';

  @override
  String get quranRecitationCancel => 'Cancel';

  @override
  String get quranRecitationClosePlayer => 'Close player';

  @override
  String get quranRecitationComingSoon => 'Recitation playback coming soon';

  @override
  String get quranRecitationDownloading => 'Caching…';

  @override
  String get quranRecitationInitializationFailed =>
      'Couldn\'t load the saved recitation';

  @override
  String get quranRecitationRetryInitialization => 'Try again';

  @override
  String get quranRecitationEnded => 'Ended';

  @override
  String get quranRecitationGoToQuran => 'Go to Quran';

  @override
  String get quranRecitationHighlight => 'Highlight ayah';

  @override
  String get quranRecitationHighlightAutoDisabled =>
      'Highlight and auto-scroll disabled for this riwayah';

  @override
  String get quranRecitationHighlightAutoEnabled =>
      'Highlight and auto-scroll enabled for this riwayah';

  @override
  String get quranRecitationHighlightDesc =>
      'Highlight the currently playing ayah in the mushaf.';

  @override
  String get quranRecitationHighlightNonHafsWarning =>
      'Ayah highlighting may be inaccurate for this riwayah.';

  @override
  String get quranRecitationNext => 'Next';

  @override
  String get quranRecitationNextAyah => 'Next ayah';

  @override
  String get quranRecitationNextSurah => 'Next surah';

  @override
  String get quranRecitationNoTiming =>
      'Per-ayah playback isn\'t available for this reciter';

  @override
  String get quranRecitationOfflineAutoSave => 'Save while listening';

  @override
  String get quranRecitationOfflineAutoSaveOffHint =>
      'Listening still works online. Use Save for offline for the current surah.';

  @override
  String get quranRecitationOfflineAutoSaveOnHint =>
      'Recitations are saved automatically while you listen.';

  @override
  String get quranRecitationOfflineDelete => 'Delete download';

  @override
  String quranRecitationOfflineDeleteConfirm(int count, String size) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString recitations ($size) will be deleted.',
      one: '1 recitation ($size) will be deleted.',
    );
    return '$_temp0 You can listen again online at any time.';
  }

  @override
  String quranRecitationOfflineDeleteFailed(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$countString recitations could not be deleted. They stay selected so you can try again.',
      one: '1 recitation could not be deleted. It stays selected so you can try again.',
    );
    return '$_temp0';
  }

  @override
  String get quranRecitationOfflineDeleteSelected => 'Delete selected';

  @override
  String get quranRecitationOfflineDeleteTitle => 'Delete from this computer?';

  @override
  String get quranRecitationOfflineEmpty =>
      'No recitations saved yet. With saving on, each surah you play stays on this computer and plays without internet.';

  @override
  String quranRecitationOfflineFileCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString files',
      one: '1 file',
      zero: 'No files',
    );
    return '$_temp0';
  }

  @override
  String get quranRecitationOfflineFiles => 'Offline files';

  @override
  String get quranRecitationOfflineInFolder => 'In this folder';

  @override
  String get quranRecitationOfflineOpenFolder => 'Open folder';

  @override
  String get quranRecitationOfflinePlaybackStops =>
      'Playback will stop before the file is removed.';

  @override
  String get quranRecitationOfflineReciter => 'Reciter';

  @override
  String get quranRecitationOfflineRiwayah => 'Riwayah';

  @override
  String get quranRecitationOfflineSelectAll => 'Select all';

  @override
  String quranRecitationOfflineSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString selected';
  }

  @override
  String get quranRecitationOfflineSize => 'Size';

  @override
  String get quranRecitationOfflineStorageUsed => 'Storage used';

  @override
  String get quranRecitationOfflineSurah => 'Surah';

  @override
  String get quranRecitationOfflineSubtitle => 'Saved recitations';

  @override
  String get quranRecitationOpenPlayer => 'Open player';

  @override
  String get quranRecitationPause => 'Pause';

  @override
  String get quranRecitationPlay => 'Play';

  @override
  String quranRecitationPlaybackFailed(String error) {
    return 'Playback failed: $error';
  }

  @override
  String get quranRecitationPrevious => 'Previous';

  @override
  String get quranRecitationPreviousAyah => 'Previous ayah';

  @override
  String get quranRecitationPreviousSurah => 'Previous surah';

  @override
  String get quranRecitationRangeRepeat => 'Range & repeat';

  @override
  String quranRecitationPlaysRemaining(int remaining) {
    final intl.NumberFormat remainingNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String remainingString = remainingNumberFormat.format(remaining);

    String _temp0 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '$remainingString plays remaining',
      one: '1 play remaining',
    );
    return '$_temp0';
  }

  @override
  String quranRecitationRepeatProgress(int current, int total) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$currentString of $totalString';
  }

  @override
  String get quranRecitationRepeatScopeEachAyah => 'Repeat each ayah';

  @override
  String get quranRecitationRepeatScopeSelection => 'Repeat whole range';

  @override
  String get quranRecitationSeekBarLabel => 'Recitation position';

  @override
  String get quranRecitationSavedOffline => 'Saved offline';

  @override
  String get quranRecitationSaveOffline => 'Save for offline';

  @override
  String get quranRecitationSavingOffline => 'Saving…';

  @override
  String quranRecitationSelectionLoopProgress(int current, int total) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Loop $currentString of $totalString';
  }

  @override
  String quranRecitationSleepAfter(String minutes) {
    return 'After $minutes minutes';
  }

  @override
  String get quranRecitationSleepEndOfAyah => 'End of current ayah';

  @override
  String get quranRecitationSleepEndOfRange => 'End of range';

  @override
  String get quranRecitationSleepEndOfSurah => 'End of surah';

  @override
  String get quranRecitationSleepOff => 'Off';

  @override
  String get quranRecitationSleepTimer => 'Sleep timer';

  @override
  String get quranRecitationStop => 'Stop';

  @override
  String get quranRecitationSwitchReciter => 'Switch reciter';

  @override
  String get quranRecitationUnavailable =>
      'No reciter is available for playback';

  @override
  String get quranRecitationVolume => 'Volume';

  @override
  String get quranReciterFilterDownloaded => 'Downloaded';

  @override
  String get quranReciterFilters => 'Filters';

  @override
  String quranReciterRiwayahCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString riwayat';
  }

  @override
  String get quranReciterRiwayahTitle => 'Reciter & riwayah';

  @override
  String quranReciterRiwayahUpgraded(String riwayah) {
    return 'This riwayah doesn\'t support ayah sync. Switched to $riwayah.';
  }

  @override
  String get quranReciterSearchHint => 'Search for a reciter…';

  @override
  String get quranReciterStyleMujawwad => 'Mujawwad';

  @override
  String get quranReciterStyleMurattal => 'Murattal';

  @override
  String get quranReciterSurahOnly => 'Surah playback only';

  @override
  String get quranReciterTimed => 'Synced';

  @override
  String get quranSelectReciter => 'Select reciter';

  @override
  String quranSurahLabel(String surah) {
    return 'Surah $surah';
  }

  @override
  String get quranTextSize => 'Quran text size';

  @override
  String get quranTextSizeIndependentNote =>
      'Quran reading size is independent of app and system text scaling.';

  @override
  String get quranTextSizePreview => 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';

  @override
  String get quranTextSizePreviewLabel => 'Preview';

  @override
  String quranTranslationQuoted(String translation) {
    return '\"$translation\"';
  }

  @override
  String get quranZoomFillWidth => 'Fill';

  @override
  String get quranZoomFillWidthHint =>
      'Past Fit, the page may scroll vertically for larger text.';

  @override
  String get quranZoomFitPage => 'Fit';

  @override
  String quranZoomPercent(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return '$percentString%';
  }

  @override
  String get quranZoomReset => 'Reset to Fit';

  @override
  String get red => 'Red';

  @override
  String get reflectionPlaceholder =>
      'Write your reflection about this verse...';

  @override
  String reflectionsSummary(int noteCount, int surahCount) {
    final intl.NumberFormat noteCountNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String noteCountString = noteCountNumberFormat.format(noteCount);
    final intl.NumberFormat surahCountNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String surahCountString = surahCountNumberFormat.format(surahCount);

    String _temp0 = intl.Intl.pluralLogic(
      surahCount,
      locale: localeName,
      other: '$surahCountString surahs',
      one: '1 surah',
    );
    String _temp1 = intl.Intl.pluralLogic(
      surahCount,
      locale: localeName,
      other: '$surahCountString surahs',
      one: '1 surah',
    );
    String _temp2 = intl.Intl.pluralLogic(
      noteCount,
      locale: localeName,
      other: '$noteCountString reflections in $_temp0',
      one: '1 reflection in $_temp1',
      zero: 'No reflections',
    );
    return '$_temp2';
  }

  @override
  String get remembrance => 'Remembrance';

  @override
  String get resetCompleteDescription =>
      'Parameters have been reset to default values.';

  @override
  String get resetCompleteTitle => 'Reset complete';

  @override
  String get resetToDefaults => 'Reset to Defaults';

  @override
  String get rose => 'Rose';

  @override
  String get save => 'Save';

  @override
  String get saveParameters => 'Save parameters';

  @override
  String scheduleAlertEventAdhan(String prayer) {
    return '$prayer adhan';
  }

  @override
  String scheduleAlertEventIqamah(String prayer) {
    return '$prayer iqamah';
  }

  @override
  String scheduleAlertEventSunnah(String prayer) {
    return '$prayer';
  }

  @override
  String get scheduleAlertIqamahSound => 'Sound';

  @override
  String get scheduleAlertIqamahSoundHint => 'Play alert when the time arrives';

  @override
  String get scheduleAlertNotify => 'Notify';

  @override
  String get scheduleAlertNotifyHint => 'Show a notification without sound';

  @override
  String get scheduleAlertOff => 'Silent';

  @override
  String get scheduleAlertOffHint => 'No alert for this time';

  @override
  String scheduleAlertPickerTitle(String event) {
    return 'Alert for $event';
  }

  @override
  String get scheduleAlertSound => 'Adhan';

  @override
  String get scheduleAlertSoundHint => 'Play adhan when the time arrives';

  @override
  String get scrollMoreHint => 'More below';

  @override
  String get searchForMore => 'Search for more options';

  @override
  String get searchingPlace => 'Searching for a place';

  @override
  String get searchPlaceAction => 'Search';

  @override
  String get searchPlaceLabel => 'Search for a place';

  @override
  String get searchPlaceQueryHint => 'City, region, or address';

  @override
  String get searchQuran => 'Search Quran...';

  @override
  String get searchYourReflections => 'Search your reflections';

  @override
  String get selectAyahToSeeContent => 'Select an ayah to see the content.';

  @override
  String get selectVerseToAddReflection =>
      'Please select a verse to add a reflection';

  @override
  String get settings => 'Settings';

  @override
  String get setupPrayerSettingsSubtitle =>
      'We\'ll guide you through a few quick steps. You can change these later in Settings.';

  @override
  String get setupPrayerSettingsTitle => 'Let\'s set up your prayer settings.';

  @override
  String get setupPreferences => 'Let\'s set up your preferences.';

  @override
  String get shareAppName => 'App name';

  @override
  String get shareAttributionPrefix => 'Using';

  @override
  String get shareBasmalah => 'Basmalah';

  @override
  String shareByApp(String appName) {
    return 'Using $appName';
  }

  @override
  String get shareClipboardInstallHint =>
      'Install wl-clipboard (Wayland) or xclip (X11) to copy images';

  @override
  String get shareCopyImage => 'Copy image';

  @override
  String get shareCouldNotCreateImage => 'Could not create image';

  @override
  String shareExportFailed(String error) {
    return 'Export failed: $error';
  }

  @override
  String shareFailedToLoadPage(String error) {
    return 'Failed to load page: $error';
  }

  @override
  String get shareImageCopied => 'Image copied to clipboard';

  @override
  String shareImageCopyFailed(String error) {
    return 'Could not copy image: $error';
  }

  @override
  String get shareImageSavedTitle => 'Image saved';

  @override
  String get shareIncludeInImage => 'Include in image';

  @override
  String get sharePreserveLineBreaks => 'Mushaf line breaks';

  @override
  String get sharePreview => 'Preview';

  @override
  String shareRangeDescription(
    String startReference,
    String endReference,
    String verseCount,
  ) {
    return '$startReference – $endReference ($verseCount)';
  }

  @override
  String shareRangeOnPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Range on page $pageString';
  }

  @override
  String shareRangeSingleDescription(String reference, String verseCount) {
    return '$reference ($verseCount)';
  }

  @override
  String get shareSaveImage => 'Save image';

  @override
  String get shareSurahHeader => 'Surah header';

  @override
  String shareVerseCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString verses',
      one: '1 verse',
    );
    return '$_temp0';
  }

  @override
  String get shareVerses => 'Share verses';

  @override
  String get shortcutCategoryFortress => 'Muslim Fortress';

  @override
  String get shortcutCategoryGlobal => 'Global';

  @override
  String get shortcutCategoryHadith => 'Hadith';

  @override
  String get shortcutCategoryQuran => 'Quran';

  @override
  String get shortcutFocusSearchDescription =>
      'Open or focus the search field on Quran, Hadith, and Muslim Fortress.';

  @override
  String get shortcutFocusSearchLabel => 'Focus search';

  @override
  String get shortcutFocusSearchUnavailable =>
      'Search is not available on this screen.';

  @override
  String get shortcutFortressCountDescription =>
      'Decrement the repeat counter during focus reading.';

  @override
  String get shortcutFortressCountLabel => 'Count thikr';

  @override
  String get shortcutFortressThikrNextDescription =>
      'Go to the next thikr during focus reading.';

  @override
  String get shortcutFortressThikrNextLabel => 'Next thikr';

  @override
  String get shortcutFortressThikrPrevDescription =>
      'Go to the previous thikr during focus reading.';

  @override
  String get shortcutFortressThikrPrevLabel => 'Previous thikr';

  @override
  String get shortcutHadithResultNextDescription =>
      'Select the next hadith in the results list.';

  @override
  String get shortcutHadithResultNextLabel => 'Next hadith';

  @override
  String get shortcutHadithResultPrevDescription =>
      'Select the previous hadith in the results list.';

  @override
  String get shortcutHadithResultPrevLabel => 'Previous hadith';

  @override
  String get shortcutOpenSettingsDescription => 'Go to the settings screen.';

  @override
  String get shortcutOpenSettingsLabel => 'Open settings';

  @override
  String get shortcutQuranAyahNextDescription =>
      'Select the next ayah in study mode.';

  @override
  String get shortcutQuranAyahNextLabel => 'Next ayah';

  @override
  String get shortcutQuranAyahPrevDescription =>
      'Select the previous ayah in study mode.';

  @override
  String get shortcutQuranAyahPrevLabel => 'Previous ayah';

  @override
  String get shortcutQuranPageNextDescription =>
      'Go to the next mushaf page (RTL reading direction).';

  @override
  String get shortcutQuranPageNextLabel => 'Next page';

  @override
  String get shortcutQuranPageNextSpaceDescription =>
      'Advance to the next mushaf page.';

  @override
  String get shortcutQuranPageNextSpaceLabel => 'Next page (Space)';

  @override
  String get shortcutQuranPagePrevDescription =>
      'Go to the previous mushaf page.';

  @override
  String get shortcutQuranPagePrevLabel => 'Previous page';

  @override
  String get shortcutQuranZoomInDescription =>
      'Zoom the mushaf page larger (Ctrl/⌘ + scroll also works). Vertical scroll only when needed.';

  @override
  String get shortcutQuranZoomInLabel => 'Zoom in';

  @override
  String get shortcutQuranZoomOutDescription => 'Zoom the mushaf page smaller.';

  @override
  String get shortcutQuranZoomOutLabel => 'Zoom out';

  @override
  String get shortcutQuranZoomResetDescription =>
      'Reset mushaf zoom to the saved text-size preference.';

  @override
  String get shortcutQuranZoomResetLabel => 'Reset zoom';

  @override
  String get shortcutToggleLocaleDescription =>
      'Switch between English and Arabic.';

  @override
  String get shortcutToggleLocaleLabel => 'Toggle language';

  @override
  String get shortcutToggleThemeDescription =>
      'Switch between light and dark mode.';

  @override
  String get shortcutToggleThemeLabel => 'Toggle theme';

  @override
  String get signedExampleHint => '20 or -10';

  @override
  String get singapore => 'Singapore';

  @override
  String get skip => 'Skip';

  @override
  String get slate => 'Slate';

  @override
  String get sourceLabel => 'Source:';

  @override
  String get status => 'Status';

  @override
  String get stone => 'Stone';

  @override
  String streakInDays(int streak) {
    final intl.NumberFormat streakNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String streakString = streakNumberFormat.format(streak);

    String _temp0 = intl.Intl.pluralLogic(
      streak,
      locale: localeName,
      other: '$streakString days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get studyMode => 'Study mode';

  @override
  String get studyTabCurrentAyah => 'Current ayah';

  @override
  String get studyTabMyReflections => 'My reflections';

  @override
  String sunnahAlertTitle(String prayer) {
    return '$prayer';
  }

  @override
  String get sunnahOsNotificationBody => 'Sunnah prayer time has arrived.';

  @override
  String get sunnahTimes => 'Sunnah times';

  @override
  String get sunrise => 'Sunrise';

  @override
  String surahAyahInfo(String surahName, int ayahNumber) {
    final intl.NumberFormat ayahNumberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String ayahNumberString = ayahNumberNumberFormat.format(ayahNumber);

    return '$surahName • Ayah $ayahNumberString';
  }

  @override
  String surahNameDefault(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Surah $numberString';
  }

  @override
  String get tafsir => 'Tafsir';

  @override
  String get tehran => 'Tehran';

  @override
  String get timeSectionSubtitle =>
      'Configure calculation method, time format, and Iqamah settings.';

  @override
  String get timeSectionTitle => 'Prayer times';

  @override
  String get timezone => 'Timezone';

  @override
  String get todayAchievement => 'Today’s prayers';

  @override
  String get todaysSchedule => 'Today’s schedule';

  @override
  String get toggleArabic => 'Toggle Arabic';

  @override
  String get total => 'Total';

  @override
  String get translation => 'Translation';

  @override
  String get trayHideApp => 'Hide Tawaq';

  @override
  String trayNextPrayerStatus(String prayer, String time, String remaining) {
    return 'Next: $prayer · $time · in $remaining';
  }

  @override
  String get trayQuit => 'Quit';

  @override
  String get trayShowApp => 'Show Tawaq';

  @override
  String get trayStopAdhan => 'Stop adhan';

  @override
  String get tryDifferentSearchTerm => 'Try a different search term';

  @override
  String get turkiye => 'Turkey (Diyanet)';

  @override
  String get typographySectionSubtitle =>
      'Adjust UI text size and Quran reading size separately.';

  @override
  String get typographySectionTitle => 'Text & scaling';

  @override
  String get ummAlQura => 'Umm Al-Qura University';

  @override
  String get unavailableShort => '—';

  @override
  String get unknownLocation => 'Unknown location';

  @override
  String get unlockToEditCoordinates => 'Unlock to edit coordinates';

  @override
  String get use24HourFormat => 'Use 24-hour format';

  @override
  String get useDeviceLocation => 'Use device location';

  @override
  String get useMyLocation => 'Use my location';

  @override
  String get useSystemTimezone => 'Use system timezone';

  @override
  String get violet => 'Violet';

  @override
  String get weekly => 'Weekly';

  @override
  String get welcomeToApp => 'Welcome to the app!';

  @override
  String get yearly => 'Yearly';

  @override
  String get yellow => 'Yellow';

  @override
  String get zinc => 'Zinc';

  @override
  String get onboardingSaveFailed =>
      'Could not save setup. Your choices are still here; try again.';

  @override
  String get saving => 'Saving…';

  @override
  String onboardingStepCount(int current, int total) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Step $currentString of $totalString';
  }

  @override
  String get themeModeLabel => 'Theme mode';

  @override
  String get systemThemeLabel => 'System';

  @override
  String get notesSavePending => 'Unsaved changes';

  @override
  String get notesSaveSucceeded => 'Saved';

  @override
  String get notesSaveFailed => 'Could not save reflection. Try again.';

  @override
  String get quranNavigation => 'More Quran controls';

  @override
  String get backToReading => 'Back to reading';

  @override
  String get retryAction => 'Retry';

  @override
  String get desktopAutostartRegistrationHint =>
      'Registers Tawaq for XDG autostart. Your desktop session must run an autostart consumer. Direct Hyprland sessions may not; registration does not confirm startup at login.';

  @override
  String get fortressBackToCatalog => 'Back to chapters';

  @override
  String get advancedLocationOptions => 'Advanced location options';

  @override
  String get deviceLocationUnavailable =>
      'Device location is unavailable. Choose a city or enter coordinates, or retry the service check.';

  @override
  String get deviceLocationTimedOut =>
      'Device location timed out. Try again or choose a city.';

  @override
  String get checkingDeviceLocation => 'Checking device location…';

  @override
  String get quranRecitationDurationUnknown => 'Duration unavailable';

  @override
  String get hadithRequestFailed =>
      'Could not load hadith. Check your connection and try again.';

  @override
  String get hadithBookmarkFailed => 'Could not save the bookmark. Try again.';

  @override
  String get hadithClearRecentsConfirm => 'Clear all recent searches?';

  @override
  String get quitSaveFailed =>
      'Your reflection could not be saved. Tawaq is still open; your draft is retained.';

  @override
  String get quitRetry => 'Save and quit again';

  @override
  String get clearSearchAction => 'Clear search';

  @override
  String get quranUnifiedSearchHint => 'Surah, juz, hizb, page, or ayah…';

  @override
  String get quranUnifiedSearchHelp =>
      'Search a name or Quran text. Try “juz 3”, “hizb 7”, “page 50”, or “2:255”.';

  @override
  String get quranSearchSurahs => 'Surahs';

  @override
  String get quranSearchJuzs => 'Juz';

  @override
  String get quranSearchHizbs => 'Hizb';

  @override
  String get quranSearchPages => 'Pages';

  @override
  String get quranSearchAyahs => 'Ayahs';

  @override
  String get quranSearchFailed => 'Search could not load. Try again.';

  @override
  String get hadithGrade => 'Source ruling';

  @override
  String get hadithRelatedSource => 'Related collection source';

  @override
  String get hadithExplanationHeader => 'Explanation page narration';

  @override
  String get hadithExplanationCitation => 'Narration cited in the explanation';

  @override
  String get hadithSearchRecords => 'Hadith records';

  @override
  String get hadithSearchProse => 'Explanation prose';

  @override
  String get hadithProseFiltersHint =>
      'Record filters are retained and apply only to Hadith records.';

  @override
  String get hadithTypeMarfoo => 'Marfoo hadiths';

  @override
  String get hadithTypeQudsi => 'Qudsi hadiths';

  @override
  String get hadithTypeCompanionAthar => 'Companion narrations';

  @override
  String get hadithTypeWithExplanation => 'Records with an explanation';

  @override
  String get hadithTopics => 'Topics';

  @override
  String get hadithStudyDesk => 'Hadith study desk';

  @override
  String get hadithStudyDeskHint =>
      'Search narrations, inspect their sources, and read their explanations.';

  @override
  String get hadithScholarRuling => 'Scholar’s ruling';

  @override
  String get hadithAsbab => 'Circumstances';

  @override
  String get hadithUnavailable => 'The source does not advertise this content.';

  @override
  String get hadithNoRemoteId =>
      'This saved record has no source identifier. Remote details cannot be opened.';

  @override
  String get hadithAdvanced => 'Advanced search';

  @override
  String get hadithExclude => 'Excluded words or phrases';

  @override
  String get hadithOptionalPhrase => 'Optional phrase';

  @override
  String get hadithDegreeOrder => 'Order by source degree';

  @override
  String get hadithTopicSearch => 'Search topics';

  @override
  String get hadithCloseReader => 'Close reader';

  @override
  String get hadithInvalidSearch =>
      'Use at most 500 characters per search field and four optional phrases.';

  @override
  String get hadithUnreadableSaved =>
      'This saved entry cannot be read. Its original data is retained.';

  @override
  String get shortcutHadithFiltersLabel => 'Toggle Hadith filters';

  @override
  String get shortcutHadithFiltersDescription =>
      'Show the filter column or open compact filters.';

  @override
  String get shortcutHadithSearchLabel => 'Focus Hadith search';

  @override
  String get shortcutHadithSearchDescription =>
      'Focus the Hadith search field.';

  @override
  String get hadithSearchInterrupted =>
      'The search was stopped when you changed collection. Retry to finish it.';

  @override
  String get hadithSourceUnreadable =>
      'The source response could not be read. Retry or try a different query.';

  @override
  String get hadithRequestTimedOut =>
      'The source request timed out. Try again.';

  @override
  String get hadithSourceRateLimited =>
      'Dorar is limiting requests. Try again later.';

  @override
  String get hadithSourceServerFailed =>
      'Dorar could not complete the request. Try again later.';

  @override
  String get hadithSourceRefused =>
      'Dorar refused the request. Try again later, or open Dorar in your browser.';

  @override
  String get hadithInauthentic => 'Not authentic';

  @override
  String get hadithInauthenticHint =>
      'Widespread sayings that Dorar lists as not authentic, with the ruling on each.';

  @override
  String get hadithInauthenticRuling => 'Dorar’s ruling';

  @override
  String get hadithInauthenticHasAlternative =>
      'Dorar gives an authentic hadith instead';

  @override
  String get hadithInauthenticAlternatives => 'The authentic hadith instead';

  @override
  String get hadithOpenOnDorar => 'Open on Dorar';

  @override
  String get hadithReferences => 'References';

  @override
  String get hadithReferencesSearch => 'Search by title or name';

  @override
  String get hadithEditions => 'Hadith books';

  @override
  String get hadithEditionsHint =>
      'The printed editions that Dorar’s page and hadith numbers refer to.';

  @override
  String get hadithExplanationSources => 'Explanation books';

  @override
  String get hadithExplanationSourcesHint =>
      'The books Dorar’s explanations are drawn from.';

  @override
  String get hadithReferenceScholars => 'Scholars';

  @override
  String get hadithScholarBiographiesHint =>
      'Short biographies of the scholars whose rulings Dorar cites.';

  @override
  String get hadithBookAuthor => 'Author';

  @override
  String get hadithBookEditor => 'Editor';

  @override
  String get hadithBookPublisher => 'Publisher';

  @override
  String get hadithBookEdition => 'Edition';

  @override
  String get hadithBookYear => 'Year';

  @override
  String get hadithRichContentUnavailable =>
      'Saved text is available; its rich source content could not be recovered.';

  @override
  String get hadithTargetRecords => 'Hadith';

  @override
  String get hadithTargetProse => 'Explanations';

  @override
  String get hadithSearchMethodHelp =>
      'All words: the narration contains every search word. Any word: it contains at least one. Exact phrase: words appear in the order you entered.';

  @override
  String get hadithScopeHelp =>
      'With explanation searches narration text for records with explanations. To search explanation text, choose Explanations in the search field.';

  @override
  String get hadithDegreesHelp =>
      'These are scholars’ judgments on Dorar. A judgment on the chain differs from a judgment on the hadith.';

  @override
  String get hadithExcludeHelp =>
      'Enter words or phrases you do not want in the results.';

  @override
  String get hadithAddPhrase => 'Add search phrase';

  @override
  String get hadithRemovePhrase => 'Remove phrase';

  @override
  String get hadithUpdating => 'Updating results…';

  @override
  String get hadithDorarOrder => 'Dorar order';

  @override
  String get hadithDegreeOrderHelp =>
      'Orders results by source degree as presented by Dorar.';

  @override
  String get hadithSpecialistHelp =>
      'Shows narrations with takhrij information using Dorar’s specialist mode.';

  @override
  String get hadithSimilarExplanation => 'Explanation of a similar hadith';

  @override
  String get fortressExitFocus => 'Exit reading';

  @override
  String fortressCountProgress(int completed, int target) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$completedString of $targetString';
  }

  @override
  String get fortressStudyPaused => 'Reading details · counting paused';

  @override
  String get fortressReachedEnd => 'Reached the end';

  @override
  String fortressChapterProgress(int completed, int total) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$completedString of $totalString adhkar completed';
  }

  @override
  String get fortressContinueUnfinished => 'Continue unfinished';

  @override
  String get fortressReadAgain => 'Read again';

  @override
  String get fortressReturnChapter => 'Return to chapter';

  @override
  String get fortressUndoCount => 'Undo last count';

  @override
  String get fortressExpandDetails => 'Expand details';

  @override
  String get fortressRestoreDetails => 'Restore panel';

  @override
  String get fortressShareChapter => 'Share chapter';

  @override
  String get fortressShareThisDhikr => 'This dhikr';

  @override
  String get fortressEntireChapter => 'Entire chapter';

  @override
  String get fortressReadingEdition => 'Reading edition';

  @override
  String get fortressStudyEdition => 'Study edition';

  @override
  String get fortressBooklet => 'Chapter booklet';

  @override
  String get fortressSavePages => 'Save all pages';

  @override
  String get fortressSavePdf => 'Save PDF';

  @override
  String get fortressCopyText => 'Copy complete text';

  @override
  String fortressExportSummary(int pages, String format) {
    final intl.NumberFormat pagesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pagesString = pagesNumberFormat.format(pages);

    return '$pagesString pages · $format';
  }

  @override
  String get fortressPreparingPdf => 'Preparing PDF…';

  @override
  String get fortressExportTextSize => 'Text size';

  @override
  String fortressPagePosition(int page, int total) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Page $pageString of $totalString';
  }

  @override
  String get fortressContinued => 'Continued';

  @override
  String get fortressExportCancelled => 'Export cancelled';

  @override
  String get fortressExportFailed =>
      'Could not create the booklet. Retry or remove unavailable details.';

  @override
  String get fortressExportReady => 'Booklet saved';

  @override
  String get fortressPdfVisualNote =>
      'PDF preserves these pages as images. Use Copy complete text for text.';

  @override
  String get fortressPreparingPages => 'Preparing pages…';

  @override
  String get fortressDragBooklet => 'Drag all pages to another app';

  @override
  String get fortressImages => 'Images';

  @override
  String get fortressExportFormat => 'Format';

  @override
  String get fortressExportScope => 'Content';

  @override
  String get fortressExportEdition => 'Edition';

  @override
  String get fortressFocusInputHint =>
      'Click the counter or reading space · Space / Enter to count · ← / ↓ next · → / ↑ previous · Esc to exit';

  @override
  String get shortcutFortressUndoLabel => 'Undo count';

  @override
  String get shortcutFortressUndoDescription =>
      'Undo the last repetition in focus reading';

  @override
  String fortressItemPosition(int item, int total) {
    final intl.NumberFormat itemNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String itemString = itemNumberFormat.format(item);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Item $itemString of $totalString';
  }

  @override
  String fortressItemIdentity(int item) {
    return 'Item $item';
  }

  @override
  String fortressExportDetailFailed(int item, String field) {
    final intl.NumberFormat itemNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String itemString = itemNumberFormat.format(item);

    return 'Could not load $field for item $itemString. Retry, or deselect this field to omit it.';
  }

  @override
  String get deviceTimezoneUnavailable =>
      'Device timezone could not be detected. Retry or choose a timezone manually.';

  @override
  String get alertPositionPreview => 'Alert preview';

  @override
  String get alertPositionPreviewDisabled =>
      'Enable in-app alerts to use this position.';

  @override
  String get hadithSavedEmptyTitle => 'No saved hadith yet';

  @override
  String get hadithSavedEmptyHint =>
      'Use the bookmark button on a hadith to keep it here.';

  @override
  String get hadithBrowseAction => 'Browse hadith';

  @override
  String get hadithSearchEmptyHint =>
      'Try another phrase or adjust your search filters.';

  @override
  String get hadithEditSearchAction => 'Edit search';

  @override
  String get notificationsSummaryEnabled => 'Enabled';

  @override
  String get notificationsSummaryDisabled => 'Off';

  @override
  String durationHoursMinutes(String hours, String minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String durationMinutesShort(String minutes) {
    return '${minutes}m';
  }

  @override
  String durationIn(String duration) {
    return 'in $duration';
  }

  @override
  String nextPrayerInline(String prayer) {
    return 'Next: $prayer';
  }

  @override
  String get listenToQuran => 'Listen to the Quran';

  @override
  String prayersLogged(String count, String total) {
    return '$count of $total logged';
  }

  @override
  String get clearPrayerStatus => 'Clear';

  @override
  String get switchToArabic => 'Switch to Arabic';

  @override
  String get switchToEnglish => 'Switch to English';

  @override
  String get playerIdleTitle => 'Listen while you read';

  @override
  String get playerIdleBody =>
      'Choose a reciter, then play a surah or any range of ayahs. The page follows along.';

  @override
  String get hadithFilterAny => 'Any';

  @override
  String get edit => 'Edit';

  @override
  String get quranRecitationOfflineAutoSaveHint =>
      'Each surah you play stays on this computer for listening without internet.';

  @override
  String get quranRecitationOfflineStorage => 'Saved on this computer';

  @override
  String get stepDecrease => 'Decrease';

  @override
  String get stepIncrease => 'Increase';

  @override
  String trayNewVersion(String version) {
    return 'Get Tawaq $version';
  }

  @override
  String get editionLibraryTitle => 'Tafsirs and translations';

  @override
  String get editionMoreTafsirs => 'More tafsirs';

  @override
  String get editionMoreTranslations => 'More translations';

  @override
  String get editionTafsirsTab => 'Tafsirs';

  @override
  String get editionTranslationsTab => 'Translations';

  @override
  String get editionSearchTafsirs => 'Search by book or author';

  @override
  String get editionSearchTranslations => 'Search by language or translator';

  @override
  String get editionNoMatches => 'No book matches your search';

  @override
  String get tafsirCategoryBrief => 'Brief';

  @override
  String get tafsirCategoryNarrated => 'By narration';

  @override
  String get tafsirCategoryComprehensive => 'Comprehensive';

  @override
  String get tafsirCategorySciences =>
      'Words, grammar and occasions of revelation';

  @override
  String get editionPublisherKingFahd => 'King Fahd Quran Complex';

  @override
  String get editionPublisherTafsirCenter => 'Tafsir Center';

  @override
  String get editionPublisherQuranpedia => 'Quranpedia';

  @override
  String editionVersion(String version) {
    return 'Version $version';
  }

  @override
  String editionAuthorDied(String author, int year) {
    return '$author (d. $year AH)';
  }

  @override
  String get editionDownload => 'Download';

  @override
  String editionDownloadSize(String size) {
    return 'Download ($size)';
  }

  @override
  String editionDownloading(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'Downloading $percentString%';
  }

  @override
  String get editionPreparing => 'Preparing';

  @override
  String get editionUse => 'Use';

  @override
  String get editionInUse => 'In use';

  @override
  String get editionUpdate => 'Update';

  @override
  String get editionCheckUpdates => 'Check for updates';

  @override
  String editionUpdatesFound(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString updates available',
      one: '1 update available',
      zero: 'Everything is up to date',
    );
    return '$_temp0';
  }

  @override
  String get editionDelete => 'Delete download';

  @override
  String get editionDeleteFailed => 'The file could not be deleted';

  @override
  String editionDeleteConfirm(String name) {
    return 'Delete $name from this computer? You can download it again.';
  }

  @override
  String editionDeleteUpdateConfirm(String name) {
    return 'Delete the downloaded update of $name? The version that came with the app will be used.';
  }

  @override
  String editionNotDownloaded(String name) {
    return '$name is not on this computer yet. Download it once and read it without internet.';
  }

  @override
  String get editionFailedOffline =>
      'Could not reach the publisher. Check your internet connection and try again.';

  @override
  String get editionFailedUnavailable =>
      'The publisher\'s site did not provide the file. Try again later.';

  @override
  String get editionFailedWithdrawn =>
      'The publisher no longer offers this book.';

  @override
  String get editionFailedDamaged =>
      'The file arrived damaged, so it was not installed. Try again.';

  @override
  String get editionFailedStorage =>
      'The file could not be saved. Check that the disk has free space.';

  @override
  String get editionWithdrawnNote =>
      'The publisher has taken this book down. Please delete your copy.';

  @override
  String tafsirCoversAyat(int first, int last) {
    final intl.NumberFormat firstNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String firstString = firstNumberFormat.format(first);
    final intl.NumberFormat lastNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String lastString = lastNumberFormat.format(last);

    return 'Ayat $firstString to $lastString';
  }

  @override
  String tafsirPrintedPlace(int volume, int page) {
    return 'Vol. $volume, p. $page';
  }

  @override
  String tafsirPrintedPage(int page) {
    return 'p. $page';
  }

  @override
  String get tafsirFootnotes => 'Footnotes';

  @override
  String get tafsirContinueReading => 'Continue reading';

  @override
  String get tafsirOpenReader => 'Open in full view';

  @override
  String get tafsirCompare => 'Compare with another tafsir';

  @override
  String get tafsirCompareClose => 'Close comparison';

  @override
  String get prayerCalendarOpen => 'Calendar';

  @override
  String get prayerCalendarTitle => 'Prayer times calendar';

  @override
  String get prayerCalendarByGregorian => 'Gregorian months';

  @override
  String get prayerCalendarByHijri => 'Hijri months';

  @override
  String get prayerCalendarPagingLabel => 'Turn pages by';

  @override
  String get prayerCalendarPreviousMonth => 'Previous month';

  @override
  String get prayerCalendarNextMonth => 'Next month';

  @override
  String get prayerCalendarToday => 'Today';

  @override
  String get prayerCalendarChooseMonth => 'Choose month and year';

  @override
  String get prayerCalendarYear => 'Year';

  @override
  String get prayerCalendarPreviousYear => 'Previous year';

  @override
  String get prayerCalendarNextYear => 'Next year';

  @override
  String prayerCalendarYearRange(String first, String last) {
    return 'Enter a year from $first to $last.';
  }

  @override
  String get prayerCalendarGregorianDate => 'Date';

  @override
  String get prayerCalendarHijriDate => 'Hijri';

  @override
  String prayerCalendarHijriYear(String year) {
    return '$year AH';
  }

  @override
  String get prayerCalendarWeekday => 'Weekday';

  @override
  String get prayerCalendarNotes => 'Notes';

  @override
  String get prayerCalendarFastLength => 'Length of the fast';

  @override
  String get prayerCalendarFastLengthHint => 'From Fajr to Maghrib';

  @override
  String prayerCalendarHours(String hours) {
    return '$hours h';
  }

  @override
  String prayerCalendarHoursMinutes(String hours, String minutes) {
    return '$hours h $minutes min';
  }

  @override
  String prayerCalendarHoursMinutesSpoken(int hours, int minutes) {
    final intl.NumberFormat hoursNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);
    final intl.NumberFormat minutesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String minutesString = minutesNumberFormat.format(minutes);

    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '$hoursString hours',
      one: '1 hour',
    );
    String _temp1 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutesString minutes',
      one: '1 minute',
      zero: '',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String get prayerCalendarNightSection => 'The night that follows';

  @override
  String get prayerCalendarMiddleOfNight => 'Middle of the night';

  @override
  String get prayerCalendarLastThird => 'Last third begins';

  @override
  String prayerCalendarIqamahAt(String time) {
    return 'Iqamah $time';
  }

  @override
  String get prayerCalendarEstimated => 'Estimated';

  @override
  String get prayerCalendarEstimatedHint =>
      '≈ marks an estimated time. At this latitude the sun does not reach the angle the calculation method needs on that day.';

  @override
  String get prayerCalendarNoTimes => 'No times for this day';

  @override
  String get prayerCalendarNoTimesHint =>
      'At this latitude the sun gives no usable sunrise or sunset around this day. Follow your local mosque.';

  @override
  String get prayerNoLiveTimes => 'Live times are paused today';

  @override
  String get prayerNoLiveTimesHint =>
      'The sun gave no usable times last night, so Tawaq cannot follow this day or sound the adhan. Today\'s times are in the calendar.';

  @override
  String get prayerCalendarHijriSource =>
      'Hijri dates follow the Umm al-Qura calendar.';

  @override
  String prayerCalendarHijriSourceAdjusted(String days) {
    return 'Hijri dates follow the Umm al-Qura calendar, set $days.';
  }

  @override
  String get prayerCalendarLoading => 'Loading the prayer times calendar';

  @override
  String get prayerCalendarLoadFailed =>
      'Could not work out the prayer times for this month.';

  @override
  String get prayerCalendarExport => 'Export';

  @override
  String get prayerCalendarCopyText => 'Copy as text';

  @override
  String get prayerCalendarExportCsv => 'Spreadsheet (CSV)';

  @override
  String get prayerCalendarExportIcs => 'Calendar file (ICS)';

  @override
  String get prayerCalendarExportPdf => 'Printable page (PDF)';

  @override
  String get prayerCalendarCopied => 'Month copied';

  @override
  String get prayerCalendarCopyFailed => 'Could not copy the month. Try again.';

  @override
  String get prayerCalendarSaved => 'Calendar saved';

  @override
  String get prayerCalendarExportFailed =>
      'Could not save the file. Try again.';

  @override
  String get prayerCalendarOccasionRamadan => 'Ramadan';

  @override
  String get prayerCalendarOccasionEidAlFitr => 'Eid al-Fitr';

  @override
  String get prayerCalendarOccasionTasua => '9 Muharram (Tasua)';

  @override
  String get prayerCalendarOccasionAshura => 'Ashura';

  @override
  String get prayerCalendarOccasionArafah => 'Day of Arafah';

  @override
  String get prayerCalendarOccasionEidAlAdha => 'Eid al-Adha';

  @override
  String get prayerCalendarOccasionTashriq => 'Day of Tashriq';

  @override
  String get prayerCalendarOccasionWhiteDays => 'White day';

  @override
  String get hijriAdjustmentTitle => 'Hijri date adjustment';

  @override
  String get hijriAdjustmentSubtitle =>
      'The app follows the Umm al-Qura calendar. Move the date if your local moon sighting differs.';

  @override
  String hijriAdjustmentValue(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'minus2': '2 days behind',
      'minus1': '1 day behind',
      'plus1': '1 day ahead',
      'plus2': '2 days ahead',
      'other': 'No change',
    });
    return '$_temp0';
  }

  @override
  String hijriAdjustmentToday(String date) {
    return 'Today: $date';
  }

  @override
  String get hijriAdjustmentDecrease => 'Move the Hijri date back one day';

  @override
  String get hijriAdjustmentIncrease => 'Move the Hijri date forward one day';

  @override
  String get hijriAdjustmentIshaNote =>
      'With the Umm al-Qura method, the later Ramadan Isha follows this date too.';

  @override
  String get qiblaOpen => 'Qibla';

  @override
  String get qiblaTitle => 'Qibla direction';

  @override
  String qiblaDegrees(String degrees) {
    return '$degrees°';
  }

  @override
  String get qiblaFromTrueNorth => 'clockwise from true north';

  @override
  String qiblaDistance(String distance) {
    return '$distance km to the Kaaba';
  }

  @override
  String get qiblaTrueNorthTitle => 'This is not a magnetic compass';

  @override
  String get qiblaTrueNorthNote =>
      'The bearing is measured from true north, the direction of the North Pole on a map. A magnetic compass points to magnetic north, which can differ by several degrees where you are.';

  @override
  String get qiblaSunTitle => 'Find it with the sun today';

  @override
  String get qiblaSunTowards =>
      'The sun is in the direction of the Qibla. Face the sun.';

  @override
  String get qiblaSunOpposite =>
      'The sun is directly opposite the Qibla. Turn your back to it and your shadow points to the Qibla.';

  @override
  String get qiblaSunNone =>
      'The sun does not line up with the Qibla in daylight today.';

  @override
  String get qiblaSunSafety =>
      'Never look straight at the sun. Use the shadow of an upright object.';

  @override
  String get qiblaAtKaaba => 'You are at the Kaaba';

  @override
  String get qiblaAtKaabaHint =>
      'Your saved location is too close to the Kaaba for a bearing to help.';

  @override
  String qiblaDialLabel(String degrees, String direction) {
    return 'Qibla dial. North is at the top. The Qibla is $degrees degrees, $direction.';
  }

  @override
  String get qiblaNorth => 'north';

  @override
  String get qiblaNorthEast => 'north-east';

  @override
  String get qiblaEast => 'east';

  @override
  String get qiblaSouthEast => 'south-east';

  @override
  String get qiblaSouth => 'south';

  @override
  String get qiblaSouthWest => 'south-west';

  @override
  String get qiblaWest => 'west';

  @override
  String get qiblaNorthWest => 'north-west';

  @override
  String get qiblaNorthShort => 'N';

  @override
  String get qiblaEastShort => 'E';

  @override
  String get qiblaSouthShort => 'S';

  @override
  String get qiblaWestShort => 'W';

  @override
  String get editionOnThisComputer => 'On this computer';

  @override
  String hadithBukhari(String number) {
    return 'Sahih al-Bukhari $number';
  }

  @override
  String hadithMuslim(String number) {
    return 'Sahih Muslim $number';
  }

  @override
  String hadithAbuDawud(String number) {
    return 'Sunan Abi Dawud $number, graded sahih by al-Albani';
  }

  @override
  String get quranBookmarkLibraryTitle => 'Bookmarks and khatmah';

  @override
  String get quranBookmarkTab => 'Bookmarks';

  @override
  String get quranBookmarkAdd => 'Bookmark';

  @override
  String get quranBookmarkRemove => 'Remove bookmark';

  @override
  String get quranBookmarkPageAdd => 'Bookmark this page';

  @override
  String get quranBookmarkPageRemove => 'Remove this page\'s bookmark';

  @override
  String quranBookmarkPageHasAyat(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString bookmarked ayat on this page',
      one: '1 bookmarked ayah on this page',
    );
    return '$_temp0';
  }

  @override
  String quranBookmarkAdded(String place) {
    return 'Bookmarked: $place';
  }

  @override
  String quranBookmarkRemoved(String place) {
    return 'Bookmark removed: $place';
  }

  @override
  String get quranBookmarkUndo => 'Undo';

  @override
  String get quranBookmarkEdit => 'Label and color';

  @override
  String get quranBookmarkLabelField => 'Label (optional)';

  @override
  String get quranBookmarkLabelHint => 'For example: my memorization';

  @override
  String get quranBookmarkColorField => 'Color';

  @override
  String get quranBookmarkColorAccent => 'Theme color';

  @override
  String get quranBookmarkColorGreen => 'Green';

  @override
  String get quranBookmarkColorBlue => 'Blue';

  @override
  String get quranBookmarkColorRose => 'Rose';

  @override
  String get quranBookmarkOrderMushaf => 'Mushaf order';

  @override
  String get quranBookmarkOrderNewest => 'Newest first';

  @override
  String quranBookmarkCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString bookmarks',
      one: '1 bookmark',
    );
    return '$_temp0';
  }

  @override
  String get quranBookmarkEmptyTitle => 'No bookmarks yet';

  @override
  String quranBookmarkEmptyHint(String shortcut) {
    return 'Select an ayah and press $shortcut to bookmark it. With no ayah selected, $shortcut bookmarks the page.';
  }

  @override
  String get quranBookmarkOpen => 'Open';

  @override
  String get quranBookmarkLoadFailed => 'Your bookmarks could not be loaded.';

  @override
  String get quranBookmarkSaveFailed =>
      'The bookmark could not be saved. Nothing changed.';

  @override
  String get quranBookmarkOpenFailed => 'This place could not be opened.';

  @override
  String get quranBookmarkShortcutLabel => 'Bookmark';

  @override
  String get quranBookmarkShortcutDescription =>
      'Bookmark the selected ayah, or the page when no ayah is selected';

  @override
  String get quranBookmarkLibraryShortcutLabel => 'Bookmarks and khatmah';

  @override
  String get quranBookmarkLibraryShortcutDescription =>
      'Open your bookmarks and khatmah plan';

  @override
  String get khatmahTab => 'Khatmah';

  @override
  String get khatmahSetupTitle => 'Plan a khatmah';

  @override
  String get khatmahSetupHint =>
      'Choose where to start and how much to read. Opening a page never counts as reading it. You confirm each portion.';

  @override
  String get khatmahStartFrom => 'Start from';

  @override
  String get khatmahStartBeginning => 'Beginning';

  @override
  String get khatmahStartJuz => 'Juz';

  @override
  String get khatmahStartSurah => 'Surah';

  @override
  String khatmahStartCurrentPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Page $pageString';
  }

  @override
  String get khatmahPace => 'Pace';

  @override
  String khatmahPaceDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get khatmahPaceJuz => 'A juz a day';

  @override
  String get khatmahPaceCustomDays => 'Other length';

  @override
  String get khatmahPaceCustomPages => 'Pages a day';

  @override
  String get khatmahDaysField => 'Days to finish';

  @override
  String get khatmahPagesField => 'Pages a day';

  @override
  String get khatmahFewer => 'Fewer';

  @override
  String get khatmahMore => 'More';

  @override
  String khatmahPageRange(int from, int to) {
    final intl.NumberFormat fromNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String fromString = fromNumberFormat.format(from);
    final intl.NumberFormat toNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String toString = toNumberFormat.format(to);

    return 'Pages $fromString to $toString';
  }

  @override
  String khatmahSinglePage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Page $pageString';
  }

  @override
  String khatmahSurahRange(String first, String last) {
    return '$first to $last';
  }

  @override
  String khatmahSummaryDaily(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pages a day',
      one: '1 page a day',
    );
    return '$_temp0';
  }

  @override
  String khatmahSummaryDailyRange(int from, int to) {
    final intl.NumberFormat fromNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String fromString = fromNumberFormat.format(from);
    final intl.NumberFormat toNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String toString = toNumberFormat.format(to);

    return '$fromString to $toString pages a day';
  }

  @override
  String khatmahSummaryFinish(String days, String date) {
    return '$days, finishing $date';
  }

  @override
  String get khatmahStart => 'Start khatmah';

  @override
  String get khatmahToday => 'Today\'s portion';

  @override
  String get khatmahTodayDone => 'Today\'s portion is read';

  @override
  String get khatmahNothingDue => 'Nothing is due today';

  @override
  String khatmahNextPortion(String pages) {
    return 'Next: $pages';
  }

  @override
  String get khatmahMarkToday => 'Mark today\'s portion read';

  @override
  String get khatmahMarkNext => 'Mark the next portion read';

  @override
  String khatmahMarkThroughPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'I read through page $pageString';
  }

  @override
  String khatmahOpenPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'Open page $pageString';
  }

  @override
  String get khatmahUndoMark => 'Undo last mark';

  @override
  String khatmahProgress(int read, int total) {
    final intl.NumberFormat readNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String readString = readNumberFormat.format(read);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$readString of $totalString pages read';
  }

  @override
  String khatmahDaysLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String get khatmahFinishDate => 'Finish date';

  @override
  String get khatmahStatus => 'Status';

  @override
  String get khatmahTimeLeft => 'Time left';

  @override
  String get khatmahOnTrack => 'On track';

  @override
  String khatmahBehind(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pages behind',
      one: '1 page behind',
    );
    return '$_temp0';
  }

  @override
  String khatmahAhead(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString pages ahead',
      one: '1 page ahead',
    );
    return '$_temp0';
  }

  @override
  String get khatmahDatePassed =>
      'The first finish date has passed. You now read one planned portion a day until the end.';

  @override
  String get khatmahMissedTitle => 'If you miss a day';

  @override
  String get khatmahKeepDate => 'Keep the finish date';

  @override
  String get khatmahKeepDateHint =>
      'Unread pages are spread over the days left.';

  @override
  String get khatmahKeepPortion => 'Keep the daily portion';

  @override
  String get khatmahKeepPortionHint => 'The finish date moves later.';

  @override
  String get khatmahRestart => 'Start again';

  @override
  String get khatmahRestartTitle => 'Start this khatmah again?';

  @override
  String khatmahRestartBody(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'The plan starts today from page $pageString. Your progress so far is cleared.';
  }

  @override
  String get khatmahRestarted => 'The khatmah starts again today';

  @override
  String get khatmahDelete => 'Delete plan';

  @override
  String get khatmahDeleteTitle => 'Delete this plan?';

  @override
  String get khatmahDeleteBody =>
      'The plan and its progress are removed. Finished khatmahs stay.';

  @override
  String get khatmahDeleted => 'Khatmah plan deleted';

  @override
  String get khatmahAllRead => 'Every page of this plan is read';

  @override
  String get khatmahAllReadHint =>
      'Finish it to keep it in your list and start another.';

  @override
  String get khatmahFinish => 'Finish khatmah';

  @override
  String get khatmahFinished => 'Khatmah finished and saved';

  @override
  String khatmahCompletedCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString finished khatmahs',
      one: '1 finished khatmah',
    );
    return '$_temp0';
  }

  @override
  String khatmahCompletedOn(String date) {
    return 'Finished $date';
  }

  @override
  String get khatmahRemoveCompleted => 'Remove from the list';

  @override
  String get khatmahRemoved => 'Khatmah removed';

  @override
  String get khatmahLoadFailed => 'Your khatmah could not be loaded.';

  @override
  String get khatmahSaveFailed =>
      'This change could not be saved. Nothing changed.';

  @override
  String get backupTabTitle => 'Backup';

  @override
  String get backupSectionTitle => 'Backup and restore';

  @override
  String get backupSectionSubtitle =>
      'Keep a copy of your own data in one file, or move it to another computer.';

  @override
  String get backupPrivacyTitle =>
      'The file holds your location and personal notes';

  @override
  String get backupPrivacyBody =>
      'It is not encrypted. Anyone who opens it can read them.';

  @override
  String get backupIncludes => 'In the file';

  @override
  String get backupExcludes =>
      'Not in the file: downloaded recitations, recent hadith searches, and the setting to open at login.';

  @override
  String get backupCreate => 'Save a backup';

  @override
  String get backupCreating => 'Saving…';

  @override
  String get backupRestore => 'Restore from a file';

  @override
  String get backupFileType => 'Tawaq backup';

  @override
  String get backupSaved => 'Backup saved';

  @override
  String get backupSaveFailed =>
      'The backup could not be saved. Choose another place and try again.';

  @override
  String get backupPickerFailed => 'The file window could not be opened.';

  @override
  String get backupSafetyCopies => 'Open safety copies';

  @override
  String get backupReviewTitle => 'Restore this backup?';

  @override
  String backupMadeOn(String date, String version) {
    return 'Made on $date by Tawaq $version';
  }

  @override
  String get backupSectionSettings => 'Settings and location';

  @override
  String get backupSectionPrayerHistory => 'Prayer history';

  @override
  String get backupSectionQuranNotes => 'Quran reflections';

  @override
  String get backupSectionQuranBookmarks => 'Quran bookmarks';

  @override
  String get backupSectionKhatmahs => 'Khatmah plans';

  @override
  String get backupSectionHadithFavorites => 'Saved hadiths';

  @override
  String get backupSectionFortressFavorites => 'Favorite Fortress chapters';

  @override
  String get backupMerge => 'Merge';

  @override
  String get backupMergeHint =>
      'Adds what this computer is missing. Nothing here is removed. Settings and an active khatmah here stay as they are.';

  @override
  String get backupReplace => 'Replace';

  @override
  String get backupReplaceHint =>
      'Makes this computer match the file. Anything that is not in the file is removed.';

  @override
  String get backupColumnFile => 'In the file';

  @override
  String get backupColumnHere => 'Here now';

  @override
  String get backupColumnAfter => 'After';

  @override
  String get backupSettingsKept => 'Kept';

  @override
  String get backupSettingsReplaced => 'Replaced';

  @override
  String get backupSafetyNote =>
      'A safety copy of this computer\'s data is saved first.';

  @override
  String get backupApplyMerge => 'Merge backup';

  @override
  String get backupApplyReplace => 'Replace my data';

  @override
  String get backupApplying => 'Restoring. Keep Tawaq open.';

  @override
  String get backupRestored => 'Your data is restored';

  @override
  String get backupRestoredHint =>
      'The data from before is in your safety copies.';

  @override
  String get backupProblemTitle => 'This file was not restored';

  @override
  String get backupProblemForeign => 'This is not a Tawaq backup.';

  @override
  String get backupProblemNewer =>
      'A newer version of Tawaq made this backup. Update Tawaq, then try again.';

  @override
  String get backupProblemDamaged =>
      'The backup is damaged or was changed outside Tawaq.';

  @override
  String get backupProblemUnreadable =>
      'The file could not be opened. Check that it still exists and that you may read it.';

  @override
  String get backupProblemUnchanged => 'Nothing on this computer changed.';

  @override
  String get backupRestoreRolledBack =>
      'The restore failed partway. Your data was put back as it was.';

  @override
  String get backupRestoreInterrupted =>
      'The restore failed and could not be undone yet. Close and reopen Tawaq to put your data back.';

  @override
  String get reminderSectionTitle => 'Reminders';

  @override
  String get reminderSectionSubtitle =>
      'Silent notifications while Tawaq is running. All start off. Muting prayer alerts mutes these too.';

  @override
  String get reminderBeforeAdhan => 'Before the adhan';

  @override
  String get reminderOff => 'Off';

  @override
  String reminderMinutesBefore(int count, String minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$minutes minutes before',
    );
    return '$_temp0';
  }

  @override
  String reminderBeforeAdhanTitle(int count, String prayer, String minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$prayer in $minutes minutes',
      one: '$prayer in 1 minute',
    );
    return '$_temp0';
  }

  @override
  String get reminderMorningAdhkar => 'Morning adhkar';

  @override
  String reminderMorningAdhkarHint(String minutes) {
    return '$minutes minutes after Fajr';
  }

  @override
  String get reminderEveningAdhkar => 'Evening adhkar';

  @override
  String reminderEveningAdhkarHint(String minutes) {
    return '$minutes minutes after Asr';
  }

  @override
  String get reminderKahf => 'Surat al-Kahf on Friday';

  @override
  String reminderKahfHint(String minutes, String number) {
    return '$minutes minutes after sunrise. Scholars differ on its hadith: al-Albani graded it sahih (Sahih al-Jami\' $number), and others held it to be the words of the Companion.';
  }

  @override
  String get reminderOpen => 'Open';

  @override
  String get reminderFastingGroup => 'Fasting days, the evening before';

  @override
  String get reminderFastMondayThursday => 'Mondays and Thursdays';

  @override
  String get reminderFastWhiteDays =>
      'The white days: 13, 14 and 15 of each Hijri month';

  @override
  String get reminderFastAshuraDays => 'Tasu\'a and Ashura: 9 and 10 Muharram';

  @override
  String get reminderFastingTitle => 'Tomorrow is a day for voluntary fasting';

  @override
  String get reminderFastMonday => 'Monday';

  @override
  String get reminderFastThursday => 'Thursday';

  @override
  String get reminderFastWhiteDay => 'A white day';

  @override
  String get reminderFastTasua => 'Tasu\'a';

  @override
  String get reminderFastAshura => 'Ashura';

  @override
  String get reminderFastArafah => 'The day of Arafah';

  @override
  String get fortressBookHisn => 'Hisn al-Muslim';

  @override
  String get fortressBookIbnUthaymeen =>
      'Adhkar said in the morning and evening';

  @override
  String get fortressBookDua => 'Dua from the Quran and Sunnah';

  @override
  String get fortressBookRuqyah => 'Ruqyah';

  @override
  String get fortressAuthorQahtani => 'Sa’id ibn Ali ibn Wahf al-Qahtani';

  @override
  String get fortressAuthorIbnUthaymeen => 'Muhammad ibn Salih al-Uthaymeen';

  @override
  String get fortressAuthorJuraisi => 'Khalid al-Juraisi';

  @override
  String get fortressRuqyahLeftOut => 'Without two duas its source grades weak';

  @override
  String get fortressHisnTab => 'Hisn';

  @override
  String get fortressCollections => 'Collections';

  @override
  String get fortressNoReference => 'The book gives no source for this item.';

  @override
  String fortressGrading(String grading) {
    return 'Grading: $grading';
  }

  @override
  String get fortressOwnAdhkar => 'My adhkar';

  @override
  String get fortressOwnNotice => 'Text you added yourself';

  @override
  String get fortressOwnWriter => 'Writer';

  @override
  String get fortressOwnSharedNotice =>
      'Personal text, added by the person sharing it.';

  @override
  String get fortressOwnAdd => 'Add a dhikr';

  @override
  String get fortressOwnEdit => 'Edit dhikr';

  @override
  String get fortressOwnDelete => 'Delete dhikr';

  @override
  String get fortressOwnMoveUp => 'Move up';

  @override
  String get fortressOwnMoveDown => 'Move down';

  @override
  String get fortressOwnDeleted => 'Dhikr deleted';

  @override
  String get fortressOwnEditorHint =>
      'It appears in My adhkar, marked as text you added yourself.';

  @override
  String get fortressOwnTextField => 'Text';

  @override
  String get fortressOwnTextHint => 'Write or paste the dhikr here';

  @override
  String get fortressOwnSourceField => 'Source (optional)';

  @override
  String get fortressOwnSourceHint => 'For example, the book and hadith number';

  @override
  String get fortressOwnNoteField => 'Your note';

  @override
  String get fortressOwnNoteHint => 'An optional note to yourself';

  @override
  String get fortressOwnDiscardTitle => 'Discard what you wrote?';

  @override
  String get fortressOwnDiscardBody => 'Your changes are not saved yet.';

  @override
  String get fortressOwnKeepEditing => 'Keep editing';

  @override
  String get fortressOwnDiscard => 'Discard';

  @override
  String get fortressOwnSaveFailed => 'Could not save your adhkar. Try again.';

  @override
  String get fortressOwnLoadFailed => 'Could not load your adhkar';

  @override
  String get fortressOwnEmptyTitle => 'You have not added any adhkar yet';

  @override
  String get fortressOwnEmptyHint =>
      'Add one to read it, count it and find it in search with the others.';

  @override
  String get fortressUndo => 'Undo';

  @override
  String get fortressTasbih => 'Tasbih';

  @override
  String get fortressTasbihChoose => 'Choose a phrase';

  @override
  String get fortressTasbihChange => 'Change phrase';

  @override
  String get fortressTasbihWrite => 'Write a new phrase';

  @override
  String get fortressTasbihTarget => 'Target';

  @override
  String get fortressTasbihOther => 'Other';

  @override
  String get fortressTasbihNoTarget => 'None';

  @override
  String get fortressTasbihReset => 'Reset count';

  @override
  String get fortressTasbihResetDone => 'Count reset';

  @override
  String get fortressTasbihSinceReset => 'This count';

  @override
  String get fortressTasbihToday => 'Today';

  @override
  String get fortressTasbihTotal => 'All time';

  @override
  String get fortressTasbihHint =>
      'Click the counter, or press Space or Enter, to count · Backspace to undo';

  @override
  String get fortressTasbihSaveFailed => 'Could not save the count. Try again.';

  @override
  String get fortressTasbihLoadFailed => 'Could not load the tasbih';

  @override
  String get backupSectionTasbih => 'Tasbih counts';

  @override
  String fortressTasbihRounds(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString rounds finished',
      one: '1 round finished',
      zero: 'No round finished yet',
    );
    return '$_temp0';
  }

  @override
  String fortressTasbihTotalOf(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'All time: $countString';
  }
}
