import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @hadithLookupPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type at least two characters to search suggestions.'**
  String get hadithLookupPrompt;

  /// No description provided for @hadithLookupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load suggestions. Try again.'**
  String get hadithLookupFailed;

  /// No description provided for @hadithRecentsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load recent searches. Try again.'**
  String get hadithRecentsLoadFailed;

  /// No description provided for @hadithRecentsUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update recent searches. Try again.'**
  String get hadithRecentsUpdateFailed;

  /// No description provided for @quranSearchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Type at least two characters to search the Quran.'**
  String get quranSearchPrompt;

  /// No description provided for @sharePageLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load this page. Try again.'**
  String get sharePageLoadFailed;

  /// No description provided for @shareImageExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export the image. Try again.'**
  String get shareImageExportFailed;

  /// No description provided for @reflectionsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your reflections. Try again.'**
  String get reflectionsLoadFailed;

  /// No description provided for @reflectionDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete this reflection. Try again.'**
  String get reflectionDeleteFailed;

  /// No description provided for @appStartupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start Tawaq. Try again.'**
  String get appStartupFailed;

  /// No description provided for @prayerAnalyticsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load prayer analytics. Try again.'**
  String get prayerAnalyticsLoadFailed;

  /// No description provided for @prayerHistoryStartupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare prayer history. Try again.'**
  String get prayerHistoryStartupFailed;

  /// No description provided for @studySelectionHint.
  ///
  /// In en, this message translates to:
  /// **'Select an ayah in the Mushaf to open its tafsir, translation, and your reflection.'**
  String get studySelectionHint;

  /// No description provided for @studySelectionLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the selected ayah. Try again.'**
  String get studySelectionLoadFailed;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @globalPlaybackChooseMoshaf.
  ///
  /// In en, this message translates to:
  /// **'Choose a recitation'**
  String get globalPlaybackChooseMoshaf;

  /// No description provided for @globalPlaybackChooseReciter.
  ///
  /// In en, this message translates to:
  /// **'Choose a reciter'**
  String get globalPlaybackChooseReciter;

  /// No description provided for @globalPlaybackChooseSurah.
  ///
  /// In en, this message translates to:
  /// **'Choose a surah'**
  String get globalPlaybackChooseSurah;

  /// No description provided for @globalPlaybackReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get globalPlaybackReplay;

  /// No description provided for @a11yExpandSidebar.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get a11yExpandSidebar;

  /// No description provided for @a11yNavigationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get a11yNavigationUnavailable;

  /// No description provided for @a11yOpenLocationSettings.
  ///
  /// In en, this message translates to:
  /// **'Open location settings'**
  String get a11yOpenLocationSettings;

  /// No description provided for @a11ySettingsDecreaseIqamah.
  ///
  /// In en, this message translates to:
  /// **'Decrease {prayer} iqamah minutes'**
  String a11ySettingsDecreaseIqamah(String prayer);

  /// No description provided for @a11ySettingsIncreaseIqamah.
  ///
  /// In en, this message translates to:
  /// **'Increase {prayer} iqamah minutes'**
  String a11ySettingsIncreaseIqamah(String prayer);

  /// No description provided for @a11ySettingsResetIqamah.
  ///
  /// In en, this message translates to:
  /// **'Reset {prayer} iqamah to default'**
  String a11ySettingsResetIqamah(String prayer);

  /// No description provided for @a11ySwitchToDarkTheme.
  ///
  /// In en, this message translates to:
  /// **'Switch to dark theme'**
  String get a11ySwitchToDarkTheme;

  /// No description provided for @a11ySwitchToLightTheme.
  ///
  /// In en, this message translates to:
  /// **'Switch to light theme'**
  String get a11ySwitchToLightTheme;

  /// No description provided for @a11yWindowClose.
  ///
  /// In en, this message translates to:
  /// **'Close window'**
  String get a11yWindowClose;

  /// No description provided for @a11yWindowMaximize.
  ///
  /// In en, this message translates to:
  /// **'Maximize window'**
  String get a11yWindowMaximize;

  /// No description provided for @a11yWindowMinimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize window'**
  String get a11yWindowMinimize;

  /// No description provided for @a11yWindowRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore window'**
  String get a11yWindowRestore;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @addReflection.
  ///
  /// In en, this message translates to:
  /// **'Add a reflection...'**
  String get addReflection;

  /// No description provided for @adhan.
  ///
  /// In en, this message translates to:
  /// **'Adhan'**
  String get adhan;

  /// No description provided for @adhanAdjustments.
  ///
  /// In en, this message translates to:
  /// **'Adhan adjustments (minutes)'**
  String get adhanAdjustments;

  /// No description provided for @adhanAlertPositionCenter.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get adhanAlertPositionCenter;

  /// No description provided for @adhanAlertPositionLabel.
  ///
  /// In en, this message translates to:
  /// **'In-app alert position'**
  String get adhanAlertPositionLabel;

  /// No description provided for @adhanAlertPositionTopEnd.
  ///
  /// In en, this message translates to:
  /// **'Top right'**
  String get adhanAlertPositionTopEnd;

  /// No description provided for @adhanAlertPositionTopStart.
  ///
  /// In en, this message translates to:
  /// **'Top left'**
  String get adhanAlertPositionTopStart;

  /// No description provided for @adhanAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'Adhan — {prayer}'**
  String adhanAlertTitle(String prayer);

  /// No description provided for @adhanHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour ago} other{{hours} hours ago}}'**
  String adhanHoursAgo(int hours);

  /// No description provided for @adhanMinsAgo.
  ///
  /// In en, this message translates to:
  /// **'{mins, plural, =0{just now} =1{1 minute ago} other{{mins} minutes ago}}'**
  String adhanMinsAgo(int mins);

  /// No description provided for @adhanMuezzinAbedAlbasaei.
  ///
  /// In en, this message translates to:
  /// **'Abed Al-Basaei'**
  String get adhanMuezzinAbedAlbasaei;

  /// No description provided for @adhanMuezzinAhmadNufais.
  ///
  /// In en, this message translates to:
  /// **'Ahmad Nufais'**
  String get adhanMuezzinAhmadNufais;

  /// No description provided for @adhanMuezzinGhaziAlSaadoni.
  ///
  /// In en, this message translates to:
  /// **'Ghazi Al-Saadoni'**
  String get adhanMuezzinGhaziAlSaadoni;

  /// No description provided for @adhanMuezzinHamadDeghreri.
  ///
  /// In en, this message translates to:
  /// **'Hamad Deghreri'**
  String get adhanMuezzinHamadDeghreri;

  /// No description provided for @adhanMuezzinHamdanAlMalki.
  ///
  /// In en, this message translates to:
  /// **'Hamdan Al-Malki'**
  String get adhanMuezzinHamdanAlMalki;

  /// No description provided for @adhanMuezzinIbrahimAlArkani.
  ///
  /// In en, this message translates to:
  /// **'Ibrahim Al-Arkani'**
  String get adhanMuezzinIbrahimAlArkani;

  /// No description provided for @adhanMuezzinMajedAlHamathani.
  ///
  /// In en, this message translates to:
  /// **'Majed Al-Hamathani'**
  String get adhanMuezzinMajedAlHamathani;

  /// No description provided for @adhanMuezzinMakkah.
  ///
  /// In en, this message translates to:
  /// **'Makkah'**
  String get adhanMuezzinMakkah;

  /// No description provided for @adhanMuezzinMansoorAlZahrani.
  ///
  /// In en, this message translates to:
  /// **'Mansoor Az-Zahrani'**
  String get adhanMuezzinMansoorAlZahrani;

  /// No description provided for @adhanMuezzinMisharyAlafasi.
  ///
  /// In en, this message translates to:
  /// **'Mishary Alafasi'**
  String get adhanMuezzinMisharyAlafasi;

  /// No description provided for @adhanMuezzinMohammadAlMenshawy.
  ///
  /// In en, this message translates to:
  /// **'Mohammad Al-Menshawy'**
  String get adhanMuezzinMohammadAlMenshawy;

  /// No description provided for @adhanMuezzinMohammadRefat.
  ///
  /// In en, this message translates to:
  /// **'Mohammad Refat'**
  String get adhanMuezzinMohammadRefat;

  /// No description provided for @adhanMuezzinNasserAlQatami.
  ///
  /// In en, this message translates to:
  /// **'Nasser Al-Qatami'**
  String get adhanMuezzinNasserAlQatami;

  /// No description provided for @adhanMuezzinSuhaibKhatba.
  ///
  /// In en, this message translates to:
  /// **'Suhaib Khatba'**
  String get adhanMuezzinSuhaibKhatba;

  /// No description provided for @adhanOsNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'It\'s time to pray.'**
  String get adhanOsNotificationBody;

  /// No description provided for @adhanPlayingTitle.
  ///
  /// In en, this message translates to:
  /// **'Adhan — {prayer}'**
  String adhanPlayingTitle(String prayer);

  /// No description provided for @adhanSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose adhan and iqamah sounds and how prayer-time alerts appear. The alert menu on the Prayer page decides whether each event is silent, plays sound, or shows a notification.'**
  String get adhanSectionSubtitle;

  /// No description provided for @adhanSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer alerts'**
  String get adhanSectionTitle;

  /// No description provided for @adhanShowAlertLabel.
  ///
  /// In en, this message translates to:
  /// **'Show in-app alert'**
  String get adhanShowAlertLabel;

  /// No description provided for @adhanShowOsNotificationLabel.
  ///
  /// In en, this message translates to:
  /// **'Show OS notification'**
  String get adhanShowOsNotificationLabel;

  /// No description provided for @adhanSoundLabel.
  ///
  /// In en, this message translates to:
  /// **'Adhan sound'**
  String get adhanSoundLabel;

  /// No description provided for @adhanStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get adhanStop;

  /// No description provided for @adhanVolumeLabel.
  ///
  /// In en, this message translates to:
  /// **'Alert volume (adhan and iqamah)'**
  String get adhanVolumeLabel;

  /// No description provided for @advancedSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Advanced settings'**
  String get advancedSettingsTitle;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Tawaq'**
  String get appName;

  /// No description provided for @appTextSize.
  ///
  /// In en, this message translates to:
  /// **'App text size'**
  String get appTextSize;

  /// No description provided for @appTextSizeCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get appTextSizeCompact;

  /// No description provided for @appTextSizeExtraLarge.
  ///
  /// In en, this message translates to:
  /// **'Extra large'**
  String get appTextSizeExtraLarge;

  /// No description provided for @appTextSizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get appTextSizeLarge;

  /// No description provided for @appTextSizeNormal.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get appTextSizeNormal;

  /// No description provided for @appTextSizeShortExtraLarge.
  ///
  /// In en, this message translates to:
  /// **'XL'**
  String get appTextSizeShortExtraLarge;

  /// No description provided for @appTextSizeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Controls menus, labels, and other interface text.'**
  String get appTextSizeSubtitle;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get arabic;

  /// No description provided for @asr.
  ///
  /// In en, this message translates to:
  /// **'Asr'**
  String get asr;

  /// No description provided for @autoLocationDisabled.
  ///
  /// In en, this message translates to:
  /// **'Tap to enable automatic location'**
  String get autoLocationDisabled;

  /// No description provided for @autoLocationEnabled.
  ///
  /// In en, this message translates to:
  /// **'Location updates automatically'**
  String get autoLocationEnabled;

  /// No description provided for @autoLocationMapOverlay.
  ///
  /// In en, this message translates to:
  /// **'Location is updated automatically. Turn off the switch above to pick a location on the map.'**
  String get autoLocationMapOverlay;

  /// No description provided for @autoSelectOrMap.
  ///
  /// In en, this message translates to:
  /// **'Auto select or map'**
  String get autoSelectOrMap;

  /// No description provided for @ayahBookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get ayahBookmark;

  /// No description provided for @ayahCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied {reference}'**
  String ayahCopied(String reference);

  /// No description provided for @ayahActions.
  ///
  /// In en, this message translates to:
  /// **'Ayah actions'**
  String get ayahActions;

  /// No description provided for @ayahCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get ayahCopy;

  /// No description provided for @ayahLabel.
  ///
  /// In en, this message translates to:
  /// **'Ayah'**
  String get ayahLabel;

  /// No description provided for @ayahShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get ayahShare;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @basicParametersTitle.
  ///
  /// In en, this message translates to:
  /// **'Basic parameters'**
  String get basicParametersTitle;

  /// No description provided for @bestStreak.
  ///
  /// In en, this message translates to:
  /// **'Best streak'**
  String get bestStreak;

  /// No description provided for @blue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get blue;

  /// No description provided for @bookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// No description provided for @calculationMethod.
  ///
  /// In en, this message translates to:
  /// **'Calculation method'**
  String get calculationMethod;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @changingTimezone.
  ///
  /// In en, this message translates to:
  /// **'Changing timezone'**
  String get changingTimezone;

  /// No description provided for @chooseCalculationMethod.
  ///
  /// In en, this message translates to:
  /// **'Choose your calculation method'**
  String get chooseCalculationMethod;

  /// No description provided for @chooseLocation.
  ///
  /// In en, this message translates to:
  /// **'Choose location'**
  String get chooseLocation;

  /// No description provided for @collapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get collapse;

  /// No description provided for @collapsePanel.
  ///
  /// In en, this message translates to:
  /// **'Collapse panel'**
  String get collapsePanel;

  /// No description provided for @colorTheme.
  ///
  /// In en, this message translates to:
  /// **'Color palette'**
  String get colorTheme;

  /// No description provided for @colorThemeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a color palette.'**
  String get colorThemeSubtitle;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @completionStatus.
  ///
  /// In en, this message translates to:
  /// **'Completion status'**
  String get completionStatus;

  /// No description provided for @coordinates.
  ///
  /// In en, this message translates to:
  /// **'Coordinates'**
  String get coordinates;

  /// No description provided for @currentPrayer.
  ///
  /// In en, this message translates to:
  /// **'Current prayer'**
  String get currentPrayer;

  /// No description provided for @currentEvent.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get currentEvent;

  /// No description provided for @currentStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get currentStreak;

  /// No description provided for @prayerTimeRemaining.
  ///
  /// In en, this message translates to:
  /// **'Time remaining'**
  String get prayerTimeRemaining;

  /// No description provided for @prayerTimeSinceStart.
  ///
  /// In en, this message translates to:
  /// **'Since prayer began'**
  String get prayerTimeSinceStart;

  /// No description provided for @eventTimeSinceStart.
  ///
  /// In en, this message translates to:
  /// **'Since it began'**
  String get eventTimeSinceStart;

  /// No description provided for @eventTimeRemaining.
  ///
  /// In en, this message translates to:
  /// **'Time remaining'**
  String get eventTimeRemaining;

  /// No description provided for @customParametersCollapsedHint.
  ///
  /// In en, this message translates to:
  /// **'Tap to configure custom calculation parameters'**
  String get customParametersCollapsedHint;

  /// No description provided for @customParametersLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom parameters'**
  String get customParametersLabel;

  /// No description provided for @customParametersTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom parameters'**
  String get customParametersTitle;

  /// No description provided for @daily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @decimalPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'0.0'**
  String get decimalPlaceholder;

  /// No description provided for @defaultLocation.
  ///
  /// In en, this message translates to:
  /// **'Default location'**
  String get defaultLocation;

  /// No description provided for @defaultSurahName.
  ///
  /// In en, this message translates to:
  /// **'Al-Fatihah'**
  String get defaultSurahName;

  /// No description provided for @deleteReflection.
  ///
  /// In en, this message translates to:
  /// **'Delete reflection'**
  String get deleteReflection;

  /// No description provided for @deleteReflectionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this reflection? This cannot be undone.'**
  String get deleteReflectionConfirm;

  /// No description provided for @desktopForceMacStyleWindowControls.
  ///
  /// In en, this message translates to:
  /// **'Use macOS-style window controls'**
  String get desktopForceMacStyleWindowControls;

  /// No description provided for @desktopLaunchAtLogin.
  ///
  /// In en, this message translates to:
  /// **'Start at login'**
  String get desktopLaunchAtLogin;

  /// No description provided for @desktopLaunchAtLoginHint.
  ///
  /// In en, this message translates to:
  /// **'Start hidden in tray was also enabled so adhan alerts work after login.'**
  String get desktopLaunchAtLoginHint;

  /// No description provided for @desktopLaunchToTray.
  ///
  /// In en, this message translates to:
  /// **'Start hidden in tray'**
  String get desktopLaunchToTray;

  /// No description provided for @desktopMinimizeToTray.
  ///
  /// In en, this message translates to:
  /// **'Hide to tray when minimizing'**
  String get desktopMinimizeToTray;

  /// No description provided for @desktopMinimizeToTrayOnClose.
  ///
  /// In en, this message translates to:
  /// **'Hide to tray when closing the window'**
  String get desktopMinimizeToTrayOnClose;

  /// No description provided for @desktopSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'System tray, window behaviour, and startup on desktop.'**
  String get desktopSectionSubtitle;

  /// No description provided for @desktopSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Desktop'**
  String get desktopSectionTitle;

  /// No description provided for @detectTimezone.
  ///
  /// In en, this message translates to:
  /// **'Detect timezone'**
  String get detectTimezone;

  /// No description provided for @detectTimezoneNotImplemented.
  ///
  /// In en, this message translates to:
  /// **'Timezone detection is not implemented here.'**
  String get detectTimezoneNotImplemented;

  /// No description provided for @deviceLocationNotImplemented.
  ///
  /// In en, this message translates to:
  /// **'Using device location is not implemented here.'**
  String get deviceLocationNotImplemented;

  /// No description provided for @dhuhr.
  ///
  /// In en, this message translates to:
  /// **'Dhuhr'**
  String get dhuhr;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @dragTheMapTip.
  ///
  /// In en, this message translates to:
  /// **'Drag the map to position the pin'**
  String get dragTheMapTip;

  /// No description provided for @dubai.
  ///
  /// In en, this message translates to:
  /// **'Dubai'**
  String get dubai;

  /// No description provided for @editsSavedDescription.
  ///
  /// In en, this message translates to:
  /// **'Your changes have been saved successfully.'**
  String get editsSavedDescription;

  /// No description provided for @editsSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Edits were saved'**
  String get editsSavedTitle;

  /// No description provided for @egyptian.
  ///
  /// In en, this message translates to:
  /// **'Egyptian General Authority of Survey'**
  String get egyptian;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @englishLanguage.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get englishLanguage;

  /// No description provided for @errorLoadingTafsir.
  ///
  /// In en, this message translates to:
  /// **'Error loading tafsir'**
  String get errorLoadingTafsir;

  /// No description provided for @errorLoadingTranslation.
  ///
  /// In en, this message translates to:
  /// **'Error loading translation'**
  String get errorLoadingTranslation;

  /// No description provided for @errorNotFoundPage.
  ///
  /// In en, this message translates to:
  /// **'we couldn\'t find this page please make sure you entered the correct url.'**
  String get errorNotFoundPage;

  /// No description provided for @errorOccurredWhile.
  ///
  /// In en, this message translates to:
  /// **'Error occurred while {whileError}'**
  String errorOccurredWhile(String whileError);

  /// No description provided for @errorUpdatingLocationDescription.
  ///
  /// In en, this message translates to:
  /// **'Your coordinates were updated successfully, but we couldn\'t get your location name. This won\'t affect the app\'s functionality.'**
  String get errorUpdatingLocationDescription;

  /// No description provided for @errorUpdatingLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Error occurred while updating location'**
  String get errorUpdatingLocationTitle;

  /// No description provided for @expandPanel.
  ///
  /// In en, this message translates to:
  /// **'Expand panel'**
  String get expandPanel;

  /// No description provided for @fajr.
  ///
  /// In en, this message translates to:
  /// **'Fajr'**
  String get fajr;

  /// No description provided for @fajrAngleLabel.
  ///
  /// In en, this message translates to:
  /// **'Fajr angle (°)'**
  String get fajrAngleLabel;

  /// No description provided for @footnote.
  ///
  /// In en, this message translates to:
  /// **'Footnote'**
  String get footnote;

  /// No description provided for @fortressBenefit.
  ///
  /// In en, this message translates to:
  /// **'Benefit'**
  String get fortressBenefit;

  /// No description provided for @fortressShareDetailsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the selected study details. Retry, or deselect them to share the thikr.'**
  String get fortressShareDetailsFailed;

  /// No description provided for @fortressShare.
  ///
  /// In en, this message translates to:
  /// **'Share dua'**
  String get fortressShare;

  /// No description provided for @fortressRepetition.
  ///
  /// In en, this message translates to:
  /// **'Repetition count'**
  String get fortressRepetition;

  /// No description provided for @fortressBrowseWeakHadith.
  ///
  /// In en, this message translates to:
  /// **'Weak & fabricated hadiths'**
  String get fortressBrowseWeakHadith;

  /// No description provided for @fortressCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get fortressCompleted;

  /// No description provided for @fortressDhikrCopied.
  ///
  /// In en, this message translates to:
  /// **'Dhikr copied'**
  String get fortressDhikrCopied;

  /// No description provided for @fortressEmptyFavoritesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the bookmark icon next to any section to add it here'**
  String get fortressEmptyFavoritesHint;

  /// No description provided for @fortressEmptyFavoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'No favorite sections yet'**
  String get fortressEmptyFavoritesTitle;

  /// No description provided for @fortressEmptySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Try different search terms'**
  String get fortressEmptySearchHint;

  /// No description provided for @fortressEmptySearchTitle.
  ///
  /// In en, this message translates to:
  /// **'No search results'**
  String get fortressEmptySearchTitle;

  /// No description provided for @fortressFakeHadithGuide.
  ///
  /// In en, this message translates to:
  /// **'Weak & fabricated hadith guide'**
  String get fortressFakeHadithGuide;

  /// No description provided for @fortressFakeHadithIntro.
  ///
  /// In en, this message translates to:
  /// **'Reference list from Hisn al-Muslim of hadiths scholars warn against.'**
  String get fortressFakeHadithIntro;

  /// No description provided for @fortressFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get fortressFavorites;

  /// No description provided for @fortressFilterAuthenticity.
  ///
  /// In en, this message translates to:
  /// **'Filter by grading'**
  String get fortressFilterAuthenticity;

  /// No description provided for @fortressFilterChaptersHint.
  ///
  /// In en, this message translates to:
  /// **'Find a chapter'**
  String get fortressFilterChaptersHint;

  /// No description provided for @fortressFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get fortressFinish;

  /// No description provided for @fortressHideDetails.
  ///
  /// In en, this message translates to:
  /// **'Hide details'**
  String get fortressHideDetails;

  /// No description provided for @fortressLoadError.
  ///
  /// In en, this message translates to:
  /// **'Failed to load adhkar'**
  String get fortressLoadError;

  /// No description provided for @fortressMoreFavoriteChapters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {Plus 1 more chapter…} other {Plus {count} more chapters…}}'**
  String fortressMoreFavoriteChapters(int count);

  /// No description provided for @fortressNoAdhkarInChapter.
  ///
  /// In en, this message translates to:
  /// **'No adhkar in this chapter'**
  String get fortressNoAdhkarInChapter;

  /// No description provided for @fortressNoFavoriteChapters.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet. The bookmark beside a chapter adds it here.'**
  String get fortressNoFavoriteChapters;

  /// No description provided for @fortressNoRecommendations.
  ///
  /// In en, this message translates to:
  /// **'No recommendations available right now'**
  String get fortressNoRecommendations;

  /// No description provided for @fortressNoSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get fortressNoSearchResults;

  /// No description provided for @fortressPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get fortressPrevious;

  /// No description provided for @fortressReadingHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the dhikr to count · Swipe horizontally to navigate · Space to count'**
  String get fortressReadingHint;

  /// No description provided for @fortressReadLong.
  ///
  /// In en, this message translates to:
  /// **'Long reading'**
  String get fortressReadLong;

  /// No description provided for @fortressReadMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium reading'**
  String get fortressReadMedium;

  /// No description provided for @fortressReadShort.
  ///
  /// In en, this message translates to:
  /// **'Short reading'**
  String get fortressReadShort;

  /// No description provided for @fortressRecommendedNow.
  ///
  /// In en, this message translates to:
  /// **'Recommended now'**
  String get fortressRecommendedNow;

  /// No description provided for @fortressRelatedHadith.
  ///
  /// In en, this message translates to:
  /// **'Related hadith'**
  String get fortressRelatedHadith;

  /// No description provided for @fortressRemainingCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0 {None remaining} =1 {1 remaining} other {{count} remaining}}'**
  String fortressRemainingCount(int count);

  /// No description provided for @fortressRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get fortressRetry;

  /// No description provided for @fortressSearchContents.
  ///
  /// In en, this message translates to:
  /// **'Adhkar'**
  String get fortressSearchContents;

  /// No description provided for @fortressSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search all adhkar'**
  String get fortressSearchHint;

  /// No description provided for @fortressSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Search all adhkar'**
  String get fortressSearchLabel;

  /// No description provided for @fortressSearchOpen.
  ///
  /// In en, this message translates to:
  /// **'Search adhkar'**
  String get fortressSearchOpen;

  /// No description provided for @fortressSearchTitles.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get fortressSearchTitles;

  /// No description provided for @fortressSharh.
  ///
  /// In en, this message translates to:
  /// **'Explanation'**
  String get fortressSharh;

  /// No description provided for @fortressShowDetails.
  ///
  /// In en, this message translates to:
  /// **'Show details'**
  String get fortressShowDetails;

  /// No description provided for @fortressShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get fortressShowLess;

  /// No description provided for @fortressShowMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get fortressShowMore;

  /// No description provided for @fortressShowSharh.
  ///
  /// In en, this message translates to:
  /// **'Show explanation'**
  String get fortressShowSharh;

  /// No description provided for @fortressShowSource.
  ///
  /// In en, this message translates to:
  /// **'Show source'**
  String get fortressShowSource;

  /// No description provided for @fortressSourceReference.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get fortressSourceReference;

  /// No description provided for @fortressStartReading.
  ///
  /// In en, this message translates to:
  /// **'Start reading'**
  String get fortressStartReading;

  /// No description provided for @fortressSupplicationCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 dhikr} other {{count} adhkar}}'**
  String fortressSupplicationCount(int count);

  /// No description provided for @fortressSupplicationsInSection.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 dhikr in this section} other {{count} adhkar in this section}}'**
  String fortressSupplicationsInSection(int count);

  /// No description provided for @fortressVirtue.
  ///
  /// In en, this message translates to:
  /// **'Virtue'**
  String get fortressVirtue;

  /// No description provided for @fortressWeakHadithWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning: this dhikr is weak or fabricated'**
  String get fortressWeakHadithWarning;

  /// No description provided for @fortressWelcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Browse chapters from the list, or start from recommendations for your time or favorites.'**
  String get fortressWelcomeSubtitle;

  /// No description provided for @fortressWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a chapter and begin dhikr'**
  String get fortressWelcomeTitle;

  /// No description provided for @gettingLocation.
  ///
  /// In en, this message translates to:
  /// **'Getting location'**
  String get gettingLocation;

  /// No description provided for @goToPrayerPage.
  ///
  /// In en, this message translates to:
  /// **'Go to Prayer Page'**
  String get goToPrayerPage;

  /// No description provided for @graphicalAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Graphical analysis'**
  String get graphicalAnalysis;

  /// No description provided for @green.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get green;

  /// No description provided for @hadith.
  ///
  /// In en, this message translates to:
  /// **'Hadith'**
  String get hadith;

  /// No description provided for @hadithActiveFilters.
  ///
  /// In en, this message translates to:
  /// **'Active filters'**
  String get hadithActiveFilters;

  /// No description provided for @hadithAlternateHadithSahih.
  ///
  /// In en, this message translates to:
  /// **'Alternate authentic Hadith'**
  String get hadithAlternateHadithSahih;

  /// No description provided for @hadithBackToSearch.
  ///
  /// In en, this message translates to:
  /// **'Back to search'**
  String get hadithBackToSearch;

  /// No description provided for @hadithBooks.
  ///
  /// In en, this message translates to:
  /// **'Books'**
  String get hadithBooks;

  /// No description provided for @hadithClearAllFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear all filters'**
  String get hadithClearAllFilters;

  /// No description provided for @hadithClearAllRecents.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get hadithClearAllRecents;

  /// No description provided for @hadithCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy the text. Try again.'**
  String get hadithCopyFailed;

  /// No description provided for @hadithCopied.
  ///
  /// In en, this message translates to:
  /// **'Hadith copied'**
  String get hadithCopied;

  /// No description provided for @hadithInauthenticCopied.
  ///
  /// In en, this message translates to:
  /// **'Text copied with its ruling'**
  String get hadithInauthenticCopied;

  /// No description provided for @hadithDegreeAll.
  ///
  /// In en, this message translates to:
  /// **'All degrees'**
  String get hadithDegreeAll;

  /// No description provided for @hadithDegreeAuthenticChain.
  ///
  /// In en, this message translates to:
  /// **'Chains scholars ruled authentic'**
  String get hadithDegreeAuthenticChain;

  /// No description provided for @hadithDegreeAuthenticHadith.
  ///
  /// In en, this message translates to:
  /// **'Hadiths scholars ruled authentic'**
  String get hadithDegreeAuthenticHadith;

  /// No description provided for @hadithDegrees.
  ///
  /// In en, this message translates to:
  /// **'Degrees'**
  String get hadithDegrees;

  /// No description provided for @hadithDegreeWeakChain.
  ///
  /// In en, this message translates to:
  /// **'Chains scholars ruled weak'**
  String get hadithDegreeWeakChain;

  /// No description provided for @hadithDegreeWeakHadith.
  ///
  /// In en, this message translates to:
  /// **'Hadiths scholars ruled weak'**
  String get hadithDegreeWeakHadith;

  /// No description provided for @hadithDetailsTab.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get hadithDetailsTab;

  /// No description provided for @hadithFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'{label}:'**
  String hadithFieldLabel(String label);

  /// No description provided for @hadithFilterTab.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get hadithFilterTab;

  /// No description provided for @hadithShareDetailsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load: {sections}. Retry or turn off the selected detail to export the image.'**
  String hadithShareDetailsFailed(String sections);

  /// No description provided for @hadithShareJudgmentRequired.
  ///
  /// In en, this message translates to:
  /// **'The ruling stays on the image unless Dorar highlights it as acceptable.'**
  String get hadithShareJudgmentRequired;

  /// No description provided for @hadithGradeExplanation.
  ///
  /// In en, this message translates to:
  /// **'Grade explanation'**
  String get hadithGradeExplanation;

  /// No description provided for @hadithMuhaddith.
  ///
  /// In en, this message translates to:
  /// **'Muhaddith'**
  String get hadithMuhaddith;

  /// No description provided for @hadithMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More hadith actions'**
  String get hadithMoreActions;

  /// No description provided for @hadithNarrator.
  ///
  /// In en, this message translates to:
  /// **'Narrator'**
  String get hadithNarrator;

  /// No description provided for @hadithNarrators.
  ///
  /// In en, this message translates to:
  /// **'Narrators'**
  String get hadithNarrators;

  /// No description provided for @hadithNoDetailsSelected.
  ///
  /// In en, this message translates to:
  /// **'Select a hadith from results to view details'**
  String get hadithNoDetailsSelected;

  /// No description provided for @hadithOpenFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get hadithOpenFilters;

  /// No description provided for @hadithRecentSearches.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get hadithRecentSearches;

  /// No description provided for @hadithResetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get hadithResetFilters;

  /// No description provided for @hadithResultsOnPage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 result on this page} other {{count} results on this page}}'**
  String hadithResultsOnPage(int count);

  /// No description provided for @hadithResultsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0 {No results} =1 {1 result} other {{count} results}}'**
  String hadithResultsCount(int count);

  /// No description provided for @hadithResultIdentity.
  ///
  /// In en, this message translates to:
  /// **'Result {number}'**
  String hadithResultIdentity(int number);

  /// No description provided for @hadithScholars.
  ///
  /// In en, this message translates to:
  /// **'Scholars'**
  String get hadithScholars;

  /// No description provided for @hadithScope.
  ///
  /// In en, this message translates to:
  /// **'Scope'**
  String get hadithScope;

  /// No description provided for @hadithSearchAction.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get hadithSearchAction;

  /// No description provided for @hadithSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search hadith...'**
  String get hadithSearchHint;

  /// No description provided for @hadithSearchMethod.
  ///
  /// In en, this message translates to:
  /// **'Search method'**
  String get hadithSearchMethod;

  /// No description provided for @hadithSearchMethodAllWords.
  ///
  /// In en, this message translates to:
  /// **'All words'**
  String get hadithSearchMethodAllWords;

  /// No description provided for @hadithSearchMethodAnyWord.
  ///
  /// In en, this message translates to:
  /// **'Any word'**
  String get hadithSearchMethodAnyWord;

  /// No description provided for @hadithSearchMethodExactMatch.
  ///
  /// In en, this message translates to:
  /// **'Exact match'**
  String get hadithSearchMethodExactMatch;

  /// No description provided for @hadithSharh.
  ///
  /// In en, this message translates to:
  /// **'Explanation'**
  String get hadithSharh;

  /// No description provided for @hadithShare.
  ///
  /// In en, this message translates to:
  /// **'Share hadith'**
  String get hadithShare;

  /// No description provided for @hadithNumberOrPage.
  ///
  /// In en, this message translates to:
  /// **'Number or page'**
  String get hadithNumberOrPage;

  /// No description provided for @hadithSimilarHadith.
  ///
  /// In en, this message translates to:
  /// **'Similar Hadith'**
  String get hadithSimilarHadith;

  /// No description provided for @hadithSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get hadithSource;

  /// No description provided for @hadithSourceCitation.
  ///
  /// In en, this message translates to:
  /// **'{book} ({reference})'**
  String hadithSourceCitation(String book, String reference);

  /// Filter toggle for Dorar's specialist tab: limits results to hadiths that include takhrij in their metadata (Dorar UI label: متخصص).
  ///
  /// In en, this message translates to:
  /// **'With takhrij'**
  String get hadithSpecialist;

  /// Explains that enabling this filter limits results to hadiths with takhrij populated in result metadata.
  ///
  /// In en, this message translates to:
  /// **'Only return hadiths that include takhrij in their metadata'**
  String get hadithSpecialistHint;

  /// No description provided for @hadithTakhrij.
  ///
  /// In en, this message translates to:
  /// **'Takhrij'**
  String get hadithTakhrij;

  /// No description provided for @hadithTypeToSearch.
  ///
  /// In en, this message translates to:
  /// **'Type to search...'**
  String get hadithTypeToSearch;

  /// No description provided for @hadithUsulHadith.
  ///
  /// In en, this message translates to:
  /// **'Usul al-Hadith'**
  String get hadithUsulHadith;

  /// No description provided for @highLatitudeRule_middleOfTheNight.
  ///
  /// In en, this message translates to:
  /// **'Middle of the Night'**
  String get highLatitudeRule_middleOfTheNight;

  /// No description provided for @highLatitudeRule_seventhOfTheNight.
  ///
  /// In en, this message translates to:
  /// **'Seventh of the Night'**
  String get highLatitudeRule_seventhOfTheNight;

  /// No description provided for @highLatitudeRule_twilightAngle.
  ///
  /// In en, this message translates to:
  /// **'Twilight angle'**
  String get highLatitudeRule_twilightAngle;

  /// No description provided for @highLatitudeRuleLabel.
  ///
  /// In en, this message translates to:
  /// **'High latitude rule'**
  String get highLatitudeRuleLabel;

  /// No description provided for @hizbLabel.
  ///
  /// In en, this message translates to:
  /// **'Hizb {number}'**
  String hizbLabel(int number);

  /// No description provided for @integerPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'0'**
  String get integerPlaceholder;

  /// No description provided for @invalidCoordinatesDescription.
  ///
  /// In en, this message translates to:
  /// **'Please enter valid latitude and longitude values.'**
  String get invalidCoordinatesDescription;

  /// No description provided for @invalidCoordinatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Invalid coordinates'**
  String get invalidCoordinatesTitle;

  /// No description provided for @invalidParametersDescription.
  ///
  /// In en, this message translates to:
  /// **'Check your values. The Fajr and Isha angles must be above 0 and at most 30 degrees, and the Isha interval cannot be negative.'**
  String get invalidParametersDescription;

  /// No description provided for @invalidParametersTitle.
  ///
  /// In en, this message translates to:
  /// **'Invalid parameters'**
  String get invalidParametersTitle;

  /// No description provided for @iqamah.
  ///
  /// In en, this message translates to:
  /// **'Iqamah'**
  String get iqamah;

  /// No description provided for @iqamahAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Iqamah adjustment'**
  String get iqamahAdjustment;

  /// No description provided for @iqamahAfterAdhan.
  ///
  /// In en, this message translates to:
  /// **'Iqamah (minutes after adhan)'**
  String get iqamahAfterAdhan;

  /// No description provided for @iqamahAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'Iqamah — {prayer}'**
  String iqamahAlertTitle(String prayer);

  /// No description provided for @iqamahMuezzinMadinah.
  ///
  /// In en, this message translates to:
  /// **'Madinah'**
  String get iqamahMuezzinMadinah;

  /// No description provided for @iqamahMuezzinYasserAlDossari.
  ///
  /// In en, this message translates to:
  /// **'Yasser Al-Dossari'**
  String get iqamahMuezzinYasserAlDossari;

  /// No description provided for @iqamahOsNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Iqamah time has arrived.'**
  String get iqamahOsNotificationBody;

  /// No description provided for @iqamahPlayingTitle.
  ///
  /// In en, this message translates to:
  /// **'Iqamah — {prayer}'**
  String iqamahPlayingTitle(String prayer);

  /// No description provided for @iqamahSavedDescription.
  ///
  /// In en, this message translates to:
  /// **'Your iqamah adjustments have been saved successfully.'**
  String get iqamahSavedDescription;

  /// No description provided for @iqamahSavedForPrayer.
  ///
  /// In en, this message translates to:
  /// **'Saved iqamah adjustment for {prayer}.'**
  String iqamahSavedForPrayer(String prayer);

  /// No description provided for @iqamahSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Iqamah adjustments saved'**
  String get iqamahSavedTitle;

  /// No description provided for @iqamahSoundLabel.
  ///
  /// In en, this message translates to:
  /// **'Iqamah sound'**
  String get iqamahSoundLabel;

  /// No description provided for @iqamahSubtitleMessage.
  ///
  /// In en, this message translates to:
  /// **'+{iqamahMins} minutes'**
  String iqamahSubtitleMessage(int iqamahMins);

  /// No description provided for @isha.
  ///
  /// In en, this message translates to:
  /// **'Isha'**
  String get isha;

  /// No description provided for @ishaAngleLabel.
  ///
  /// In en, this message translates to:
  /// **'Isha angle (°)'**
  String get ishaAngleLabel;

  /// No description provided for @ishaIntervalLabel.
  ///
  /// In en, this message translates to:
  /// **'Isha interval (min)'**
  String get ishaIntervalLabel;

  /// No description provided for @islamicTheme.
  ///
  /// In en, this message translates to:
  /// **'Manuscript'**
  String get islamicTheme;

  /// No description provided for @jamaah.
  ///
  /// In en, this message translates to:
  /// **'Jamaah'**
  String get jamaah;

  /// No description provided for @jamaahRate.
  ///
  /// In en, this message translates to:
  /// **'Jamaah rate'**
  String get jamaahRate;

  /// No description provided for @jumuah.
  ///
  /// In en, this message translates to:
  /// **'Jumuah'**
  String get jumuah;

  /// No description provided for @juzLabel.
  ///
  /// In en, this message translates to:
  /// **'Juz {number}'**
  String juzLabel(int number);

  /// No description provided for @karachi.
  ///
  /// In en, this message translates to:
  /// **'University of Islamic Sciences, Karachi'**
  String get karachi;

  /// No description provided for @keyboardShortcutsCategorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Available when using the app on desktop.'**
  String get keyboardShortcutsCategorySubtitle;

  /// No description provided for @keyboardShortcutsSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reference list of keyboard shortcuts available on desktop. Shortcuts work app-wide from any screen, including this one. They cannot be customized.'**
  String get keyboardShortcutsSectionSubtitle;

  /// No description provided for @keyboardShortcutsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get keyboardShortcutsSectionTitle;

  /// No description provided for @keyboardShortcutsTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts'**
  String get keyboardShortcutsTabTitle;

  /// No description provided for @kuwait.
  ///
  /// In en, this message translates to:
  /// **'Kuwait'**
  String get kuwait;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @lastThirdOfTheNight.
  ///
  /// In en, this message translates to:
  /// **'Last third of the night'**
  String get lastThirdOfTheNight;

  /// No description provided for @late.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get late;

  /// No description provided for @lateRate.
  ///
  /// In en, this message translates to:
  /// **'Late rate'**
  String get lateRate;

  /// No description provided for @latitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get latitude;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @loadingAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Loading analytics'**
  String get loadingAnalytics;

  /// No description provided for @loadingLocationSettings.
  ///
  /// In en, this message translates to:
  /// **'Loading location settings'**
  String get loadingLocationSettings;

  /// No description provided for @loadingSchedule.
  ///
  /// In en, this message translates to:
  /// **'Loading schedule'**
  String get loadingSchedule;

  /// No description provided for @locationCoordinatesLookupFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not determine timezone from coordinates.'**
  String get locationCoordinatesLookupFailed;

  /// No description provided for @placeSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not search for places. Check your connection and try again.'**
  String get placeSearchFailed;

  /// No description provided for @locationPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission was denied.'**
  String get locationPermissionDenied;

  /// No description provided for @locationPermissionDeniedForever.
  ///
  /// In en, this message translates to:
  /// **'Location permission is permanently denied. Enable it in system settings.'**
  String get locationPermissionDeniedForever;

  /// No description provided for @locationSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set your geographical location and timezone for accurate prayer times.'**
  String get locationSectionSubtitle;

  /// No description provided for @locationSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get locationSectionTitle;

  /// No description provided for @locationServicesDisabled.
  ///
  /// In en, this message translates to:
  /// **'Location services are disabled.'**
  String get locationServicesDisabled;

  /// No description provided for @lockToPreventEdits.
  ///
  /// In en, this message translates to:
  /// **'Lock to prevent edits'**
  String get lockToPreventEdits;

  /// No description provided for @logPrayerStatus.
  ///
  /// In en, this message translates to:
  /// **'Log this prayer'**
  String get logPrayerStatus;

  /// No description provided for @longitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get longitude;

  /// No description provided for @madhab_hanafi.
  ///
  /// In en, this message translates to:
  /// **'Hanafi'**
  String get madhab_hanafi;

  /// No description provided for @madhab_shafi.
  ///
  /// In en, this message translates to:
  /// **'Shafi'**
  String get madhab_shafi;

  /// No description provided for @madhabLabel.
  ///
  /// In en, this message translates to:
  /// **'Madhab'**
  String get madhabLabel;

  /// No description provided for @maghrib.
  ///
  /// In en, this message translates to:
  /// **'Maghrib'**
  String get maghrib;

  /// No description provided for @maghribAngleLabel.
  ///
  /// In en, this message translates to:
  /// **'Maghrib angle (°)'**
  String get maghribAngleLabel;

  /// No description provided for @mediaSessionAppName.
  ///
  /// In en, this message translates to:
  /// **'Tawaq'**
  String get mediaSessionAppName;

  /// No description provided for @mediaSessionAudioBy.
  ///
  /// In en, this message translates to:
  /// **'Audio by {source}'**
  String mediaSessionAudioBy(String source);

  /// No description provided for @menuAddBookmark.
  ///
  /// In en, this message translates to:
  /// **'Add bookmark'**
  String get menuAddBookmark;

  /// No description provided for @menuAddFavorite.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get menuAddFavorite;

  /// No description provided for @menuCopyText.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get menuCopyText;

  /// No description provided for @menuOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get menuOpen;

  /// No description provided for @menuRemoveBookmark.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get menuRemoveBookmark;

  /// No description provided for @menuRemoveFavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get menuRemoveFavorite;

  /// No description provided for @midnight.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get midnight;

  /// No description provided for @minute.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get minute;

  /// No description provided for @missed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get missed;

  /// No description provided for @missedRate.
  ///
  /// In en, this message translates to:
  /// **'Missed rate'**
  String get missedRate;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// No description provided for @moonsightingCommittee.
  ///
  /// In en, this message translates to:
  /// **'Moonsighting Committee'**
  String get moonsightingCommittee;

  /// No description provided for @morocco.
  ///
  /// In en, this message translates to:
  /// **'Morocco'**
  String get morocco;

  /// No description provided for @muslimFortress.
  ///
  /// In en, this message translates to:
  /// **'Muslim Fortress'**
  String get muslimFortress;

  /// No description provided for @muslimWorldLeague.
  ///
  /// In en, this message translates to:
  /// **'Muslim World League'**
  String get muslimWorldLeague;

  /// Sage color palette inspired by the Turning ta icon
  ///
  /// In en, this message translates to:
  /// **'Sage'**
  String get sage;

  /// No description provided for @neutral.
  ///
  /// In en, this message translates to:
  /// **'Neutral'**
  String get neutral;

  /// No description provided for @omarchy.
  ///
  /// In en, this message translates to:
  /// **'Omarchy'**
  String get omarchy;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @nextPrayer.
  ///
  /// In en, this message translates to:
  /// **'Next prayer'**
  String get nextPrayer;

  /// No description provided for @nextEvent.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get nextEvent;

  /// No description provided for @noDataAvailable.
  ///
  /// In en, this message translates to:
  /// **'No data available'**
  String get noDataAvailable;

  /// No description provided for @prayerAnalyticsPeriodLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get prayerAnalyticsPeriodLast7Days;

  /// No description provided for @prayerAnalyticsPeriodLast30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get prayerAnalyticsPeriodLast30Days;

  /// No description provided for @prayerAnalyticsPeriodLast365Days.
  ///
  /// In en, this message translates to:
  /// **'Last 365 days'**
  String get prayerAnalyticsPeriodLast365Days;

  /// No description provided for @prayerAnalyticsNoRecords.
  ///
  /// In en, this message translates to:
  /// **'No prayer records for this period'**
  String get prayerAnalyticsNoRecords;

  /// No description provided for @prayerAnalyticsNoRecordsHint.
  ///
  /// In en, this message translates to:
  /// **'Record a prayer status in today’s schedule to see it here.'**
  String get prayerAnalyticsNoRecordsHint;

  /// No description provided for @noReflectionsMatchSearch.
  ///
  /// In en, this message translates to:
  /// **'No reflections match your search'**
  String get noReflectionsMatchSearch;

  /// No description provided for @noReflectionsYet.
  ///
  /// In en, this message translates to:
  /// **'No reflections yet. Select an ayah and write one to see it here.'**
  String get noReflectionsYet;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results found.'**
  String get noResults;

  /// No description provided for @noResultsFound.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get noResultsFound;

  /// No description provided for @northAmerica.
  ///
  /// In en, this message translates to:
  /// **'North America (ISNA)'**
  String get northAmerica;

  /// No description provided for @noTafsirAvailable.
  ///
  /// In en, this message translates to:
  /// **'No tafsir available for this ayah'**
  String get noTafsirAvailable;

  /// No description provided for @noteTimeDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{a day ago} other{{count} days ago}}'**
  String noteTimeDaysAgo(int count);

  /// No description provided for @noteTimeMonthsAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{last month} other{{count} months ago}}'**
  String noteTimeMonthsAgo(int count);

  /// No description provided for @noteTimeToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get noteTimeToday;

  /// No description provided for @noteTimeWeeksAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{a week ago} other{{count} weeks ago}}'**
  String noteTimeWeeksAgo(int count);

  /// No description provided for @noteTimeYearsAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{a year ago} other{{count} years ago}}'**
  String noteTimeYearsAgo(int count);

  /// No description provided for @noteTimeYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get noteTimeYesterday;

  /// No description provided for @noTranslationAvailable.
  ///
  /// In en, this message translates to:
  /// **'No translation available for this ayah'**
  String get noTranslationAvailable;

  /// No description provided for @nowActive.
  ///
  /// In en, this message translates to:
  /// **'Now active'**
  String get nowActive;

  /// No description provided for @onboardingFinishAction.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingFinishAction;

  /// No description provided for @onboardingFinishPreviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Set your location to preview today\'s prayer times.'**
  String get onboardingFinishPreviewUnavailable;

  /// No description provided for @onboardingFinishSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your prayer times are ready. You can adjust any setting later from Settings.'**
  String get onboardingFinishSubtitle;

  /// No description provided for @onboardingFinishTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re all set'**
  String get onboardingFinishTitle;

  /// No description provided for @onboardingLanguageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get onboardingLanguageArabic;

  /// No description provided for @onboardingLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get onboardingLanguageEnglish;

  /// No description provided for @onboardingLanguageStepHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the language you prefer for menus and labels.'**
  String get onboardingLanguageStepHint;

  /// No description provided for @onboardingLocationTipSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We use your city only to calculate accurate prayer times. Your location is stored on this device.'**
  String get onboardingLocationTipSubtitle;

  /// No description provided for @onboardingOpenSetupAction.
  ///
  /// In en, this message translates to:
  /// **'Open setup'**
  String get onboardingOpenSetupAction;

  /// No description provided for @onboardingRerunSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Walk through language, location, prayer times, and notifications again.'**
  String get onboardingRerunSubtitle;

  /// No description provided for @onboardingRerunTitle.
  ///
  /// In en, this message translates to:
  /// **'Run setup again'**
  String get onboardingRerunTitle;

  /// No description provided for @onboardingSetUpLater.
  ///
  /// In en, this message translates to:
  /// **'Set up later'**
  String get onboardingSetUpLater;

  /// No description provided for @onboardingStepFinish.
  ///
  /// In en, this message translates to:
  /// **'Ready to go'**
  String get onboardingStepFinish;

  /// No description provided for @onboardingStepFinishSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review today\'s schedule and start using {appName}.'**
  String onboardingStepFinishSubtitle(String appName);

  /// No description provided for @onboardingStepIqamah.
  ///
  /// In en, this message translates to:
  /// **'Iqamah offsets'**
  String get onboardingStepIqamah;

  /// No description provided for @onboardingStepIqamahSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Minutes after adhan until iqamah for each prayer.'**
  String get onboardingStepIqamahSubtitle;

  /// No description provided for @onboardingStepLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get onboardingStepLanguage;

  /// No description provided for @onboardingStepLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick how you\'d like to use the app.'**
  String get onboardingStepLanguageSubtitle;

  /// No description provided for @onboardingStepLocation.
  ///
  /// In en, this message translates to:
  /// **'Your location'**
  String get onboardingStepLocation;

  /// No description provided for @onboardingStepLocationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Set your city so prayer times match where you are.'**
  String get onboardingStepLocationSubtitle;

  /// No description provided for @onboardingStepNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get onboardingStepNotifications;

  /// No description provided for @onboardingStepNotificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose adhan sounds and how alerts appear.'**
  String get onboardingStepNotificationsSubtitle;

  /// No description provided for @onboardingStepPrayerTimes.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get onboardingStepPrayerTimes;

  /// No description provided for @onboardingStepPrayerTimesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Calculation method and time format.'**
  String get onboardingStepPrayerTimesSubtitle;

  /// No description provided for @onboardingStepTheme.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get onboardingStepTheme;

  /// No description provided for @onboardingStepThemeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Theme palette and interface text size.'**
  String get onboardingStepThemeSubtitle;

  /// No description provided for @onboardingStepWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get onboardingStepWelcome;

  /// No description provided for @onboardingStepWelcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A quick setup to personalize {appName} for you.'**
  String onboardingStepWelcomeSubtitle(String appName);

  /// No description provided for @onboardingWelcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll help you set up prayer times, notifications, and appearance in a few guided steps.'**
  String get onboardingWelcomeSubtitle;

  /// No description provided for @onboardingWelcomeTipSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You can revisit any of these choices later in Settings.'**
  String get onboardingWelcomeTipSubtitle;

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to {appName}'**
  String onboardingWelcomeTitle(String appName);

  /// No description provided for @onTime.
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get onTime;

  /// No description provided for @onTimePrayersLast30Days.
  ///
  /// In en, this message translates to:
  /// **'On time prayers (last 30 days)'**
  String get onTimePrayersLast30Days;

  /// No description provided for @onTimePrayersLast365Days.
  ///
  /// In en, this message translates to:
  /// **'On time prayers (last 365 days)'**
  String get onTimePrayersLast365Days;

  /// No description provided for @onTimePrayersLast7Days.
  ///
  /// In en, this message translates to:
  /// **'On time prayers (last 7 days)'**
  String get onTimePrayersLast7Days;

  /// No description provided for @onTimePrayersToday.
  ///
  /// In en, this message translates to:
  /// **'On time prayers (today)'**
  String get onTimePrayersToday;

  /// No description provided for @onTimeRate.
  ///
  /// In en, this message translates to:
  /// **'On time rate'**
  String get onTimeRate;

  /// No description provided for @openFolder.
  ///
  /// In en, this message translates to:
  /// **'Open folder'**
  String get openFolder;

  /// No description provided for @openFolderFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open folder'**
  String get openFolderFailed;

  /// No description provided for @optionalHint.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optionalHint;

  /// No description provided for @or.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get or;

  /// No description provided for @orange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get orange;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @pageJuzInfo.
  ///
  /// In en, this message translates to:
  /// **'Page {page} • Juz {juz}'**
  String pageJuzInfo(int page, int juz);

  /// No description provided for @pageLabel.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String pageLabel(int page);

  /// No description provided for @pageNotFound.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get pageNotFound;

  /// No description provided for @pageNotFoundDescription.
  ///
  /// In en, this message translates to:
  /// **'This page doesn\'t exist. Please go back to the home page.'**
  String get pageNotFoundDescription;

  /// No description provided for @parametersSavedDescription.
  ///
  /// In en, this message translates to:
  /// **'Your custom parameters have been saved successfully.'**
  String get parametersSavedDescription;

  /// No description provided for @parametersSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Parameters saved'**
  String get parametersSavedTitle;

  /// No description provided for @performanceIndicator.
  ///
  /// In en, this message translates to:
  /// **'Performance Indicator'**
  String get performanceIndicator;

  /// No description provided for @placeholdersHint.
  ///
  /// In en, this message translates to:
  /// **'Madhab and other options can be configured later. These inputs are placeholders.'**
  String get placeholdersHint;

  /// No description provided for @playerAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Prayer analytics'**
  String get playerAnalytics;

  /// No description provided for @pleaseSelectMethod.
  ///
  /// In en, this message translates to:
  /// **'Please select a calculation method.'**
  String get pleaseSelectMethod;

  /// No description provided for @prayer.
  ///
  /// In en, this message translates to:
  /// **'Prayer'**
  String get prayer;

  /// No description provided for @prayerAlertDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get prayerAlertDismiss;

  /// No description provided for @prayerLocationRequiredAction.
  ///
  /// In en, this message translates to:
  /// **'Open location settings'**
  String get prayerLocationRequiredAction;

  /// No description provided for @prayerLocationRequiredSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times need your coordinates. Open location settings to pick a city on the map or enter them manually.'**
  String get prayerLocationRequiredSubtitle;

  /// No description provided for @prayerLocationRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Set your location'**
  String get prayerLocationRequiredTitle;

  /// No description provided for @prayerMethodRequiredSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The saved method has no Fajr and Isha angles, so prayer times cannot be calculated. Open the prayer settings and pick a method.'**
  String get prayerMethodRequiredSubtitle;

  /// No description provided for @prayerMethodRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a calculation method'**
  String get prayerMethodRequiredTitle;

  /// No description provided for @prayerSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Settings for prayer times, tracking, and related configurations.'**
  String get prayerSettingsSubtitle;

  /// No description provided for @prayerSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer settings'**
  String get prayerSettingsTitle;

  /// No description provided for @prayerTimeAdjustmentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer time adjustments (minutes)'**
  String get prayerTimeAdjustmentsTitle;

  /// No description provided for @prayerTimes.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get prayerTimes;

  /// No description provided for @prayerTrackerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track your prayers and stay consistent, click on a prayer to mark it as completed.'**
  String get prayerTrackerSubtitle;

  /// No description provided for @prayerTrackerTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer tracker'**
  String get prayerTrackerTitle;

  /// No description provided for @prepareForPrayer.
  ///
  /// In en, this message translates to:
  /// **'Prepare yourself for the prayer.'**
  String get prepareForPrayer;

  /// No description provided for @previewFailed.
  ///
  /// In en, this message translates to:
  /// **'The preview could not play. Try again.'**
  String get previewFailed;

  /// No description provided for @previewListen.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get previewListen;

  /// No description provided for @qatar.
  ///
  /// In en, this message translates to:
  /// **'Qatar'**
  String get qatar;

  /// No description provided for @quran.
  ///
  /// In en, this message translates to:
  /// **'Holy Quran'**
  String get quran;

  /// No description provided for @quranAyahSearchPreviewTruncated.
  ///
  /// In en, this message translates to:
  /// **'{preview}...'**
  String quranAyahSearchPreviewTruncated(String preview);

  /// No description provided for @quranDoublePageWidthFallback.
  ///
  /// In en, this message translates to:
  /// **'Not enough width for a two-page spread — showing one page.'**
  String get quranDoublePageWidthFallback;

  /// No description provided for @quranLayoutDoublePage.
  ///
  /// In en, this message translates to:
  /// **'Double page'**
  String get quranLayoutDoublePage;

  /// No description provided for @quranLayoutStudyMode.
  ///
  /// In en, this message translates to:
  /// **'Study mode'**
  String get quranLayoutStudyMode;

  /// No description provided for @quranStudyDismissSelection.
  ///
  /// In en, this message translates to:
  /// **'Dismiss ayah selection'**
  String get quranStudyDismissSelection;

  /// No description provided for @quranNoMatchingReciters.
  ///
  /// In en, this message translates to:
  /// **'No matching reciters'**
  String get quranNoMatchingReciters;

  /// No description provided for @quranPlayAyah.
  ///
  /// In en, this message translates to:
  /// **'Play this ayah'**
  String get quranPlayAyah;

  /// No description provided for @quranPlayRange.
  ///
  /// In en, this message translates to:
  /// **'Play a range…'**
  String get quranPlayRange;

  /// No description provided for @quranPlaySelection.
  ///
  /// In en, this message translates to:
  /// **'Play selection'**
  String get quranPlaySelection;

  /// No description provided for @quranPlaySurah.
  ///
  /// In en, this message translates to:
  /// **'Play this surah'**
  String get quranPlaySurah;

  /// No description provided for @quranRangeChooseSyncedReciter.
  ///
  /// In en, this message translates to:
  /// **'Choose synced reciter'**
  String get quranRangeChooseSyncedReciter;

  /// No description provided for @quranRangeFirstAyah.
  ///
  /// In en, this message translates to:
  /// **'First ayah'**
  String get quranRangeFirstAyah;

  /// No description provided for @quranRangeFrom.
  ///
  /// In en, this message translates to:
  /// **'From — surah & ayah'**
  String get quranRangeFrom;

  /// No description provided for @quranRangeFromAyah.
  ///
  /// In en, this message translates to:
  /// **'From — ayah'**
  String get quranRangeFromAyah;

  /// No description provided for @quranRangeFromShort.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get quranRangeFromShort;

  /// No description provided for @quranRangeFromSurah.
  ///
  /// In en, this message translates to:
  /// **'From — surah'**
  String get quranRangeFromSurah;

  /// No description provided for @quranRangeHizbBoundsNotFound.
  ///
  /// In en, this message translates to:
  /// **'Could not load hizb boundaries'**
  String get quranRangeHizbBoundsNotFound;

  /// No description provided for @quranRangeHizbNotFound.
  ///
  /// In en, this message translates to:
  /// **'Could not find the hizb for this ayah'**
  String get quranRangeHizbNotFound;

  /// No description provided for @quranRangeJuzBoundsNotFound.
  ///
  /// In en, this message translates to:
  /// **'Could not load juz boundaries'**
  String get quranRangeJuzBoundsNotFound;

  /// No description provided for @quranRangeJuzNotFound.
  ///
  /// In en, this message translates to:
  /// **'Could not find the juz for this ayah'**
  String get quranRangeJuzNotFound;

  /// No description provided for @quranRangeLastAyah.
  ///
  /// In en, this message translates to:
  /// **'Last ayah'**
  String get quranRangeLastAyah;

  /// No description provided for @quranRangeModeLabel.
  ///
  /// In en, this message translates to:
  /// **'End behavior'**
  String get quranRangeModeLabel;

  /// No description provided for @quranRangePlay.
  ///
  /// In en, this message translates to:
  /// **'Play range'**
  String get quranRangePlay;

  /// No description provided for @quranRangePresetAyah.
  ///
  /// In en, this message translates to:
  /// **'This ayah'**
  String get quranRangePresetAyah;

  /// No description provided for @quranRangePresetContinueFromHere.
  ///
  /// In en, this message translates to:
  /// **'From here on'**
  String get quranRangePresetContinueFromHere;

  /// No description provided for @quranRangePresetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get quranRangePresetCustom;

  /// No description provided for @quranRangePresetFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not apply this range preset'**
  String get quranRangePresetFailed;

  /// No description provided for @quranRangePresetHizb.
  ///
  /// In en, this message translates to:
  /// **'This hizb'**
  String get quranRangePresetHizb;

  /// No description provided for @quranRangePresetJuz.
  ///
  /// In en, this message translates to:
  /// **'This juz'**
  String get quranRangePresetJuz;

  /// No description provided for @quranRangePresetSurah.
  ///
  /// In en, this message translates to:
  /// **'This surah'**
  String get quranRangePresetSurah;

  /// No description provided for @quranRangeRepeatChip.
  ///
  /// In en, this message translates to:
  /// **'×{count}'**
  String quranRangeRepeatChip(int count);

  /// No description provided for @quranRangeRepeatEachAyah.
  ///
  /// In en, this message translates to:
  /// **'Repeat each ayah'**
  String get quranRangeRepeatEachAyah;

  /// No description provided for @quranRangeRepeatOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get quranRangeRepeatOnce;

  /// No description provided for @quranRangeRepeatSelection.
  ///
  /// In en, this message translates to:
  /// **'Repeat range'**
  String get quranRangeRepeatSelection;

  /// No description provided for @quranRangeRepeatTimes.
  ///
  /// In en, this message translates to:
  /// **'{count} times'**
  String quranRangeRepeatTimes(int count);

  /// No description provided for @quranRangeRepeatTwice.
  ///
  /// In en, this message translates to:
  /// **'Twice'**
  String get quranRangeRepeatTwice;

  /// No description provided for @quranRangeRequiresTimedReciter.
  ///
  /// In en, this message translates to:
  /// **'Select a synced reciter to play this ayah range'**
  String get quranRangeRequiresTimedReciter;

  /// No description provided for @quranRangeSuggestedHint.
  ///
  /// In en, this message translates to:
  /// **'Suggested from where you are reading. Playing it keeps it as your range.'**
  String get quranRangeSuggestedHint;

  /// No description provided for @quranRangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Range & repeat'**
  String get quranRangeTitle;

  /// No description provided for @quranRangeTo.
  ///
  /// In en, this message translates to:
  /// **'To — surah & ayah'**
  String get quranRangeTo;

  /// No description provided for @quranRangeToAyah.
  ///
  /// In en, this message translates to:
  /// **'To — ayah'**
  String get quranRangeToAyah;

  /// No description provided for @quranRangeToShort.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get quranRangeToShort;

  /// No description provided for @quranRangeToSurah.
  ///
  /// In en, this message translates to:
  /// **'To — surah'**
  String get quranRangeToSurah;

  /// No description provided for @quranRecitationApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get quranRecitationApply;

  /// No description provided for @quranRecitationAutoScroll.
  ///
  /// In en, this message translates to:
  /// **'Auto-scroll'**
  String get quranRecitationAutoScroll;

  /// No description provided for @quranRecitationAutoScrollDesc.
  ///
  /// In en, this message translates to:
  /// **'Automatically scroll the mushaf page to follow the recitation position.'**
  String get quranRecitationAutoScrollDesc;

  /// No description provided for @quranRecitationCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get quranRecitationCancel;

  /// No description provided for @quranRecitationClosePlayer.
  ///
  /// In en, this message translates to:
  /// **'Close player'**
  String get quranRecitationClosePlayer;

  /// No description provided for @quranRecitationComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Recitation playback coming soon'**
  String get quranRecitationComingSoon;

  /// No description provided for @quranRecitationDownloading.
  ///
  /// In en, this message translates to:
  /// **'Caching…'**
  String get quranRecitationDownloading;

  /// No description provided for @quranRecitationInitializationFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the saved recitation'**
  String get quranRecitationInitializationFailed;

  /// No description provided for @quranRecitationRetryInitialization.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get quranRecitationRetryInitialization;

  /// No description provided for @quranRecitationEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get quranRecitationEnded;

  /// No description provided for @quranRecitationGoToQuran.
  ///
  /// In en, this message translates to:
  /// **'Go to Quran'**
  String get quranRecitationGoToQuran;

  /// No description provided for @quranRecitationHighlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight ayah'**
  String get quranRecitationHighlight;

  /// No description provided for @quranRecitationHighlightAutoDisabled.
  ///
  /// In en, this message translates to:
  /// **'Highlight and auto-scroll disabled for this riwayah'**
  String get quranRecitationHighlightAutoDisabled;

  /// No description provided for @quranRecitationHighlightAutoEnabled.
  ///
  /// In en, this message translates to:
  /// **'Highlight and auto-scroll enabled for this riwayah'**
  String get quranRecitationHighlightAutoEnabled;

  /// No description provided for @quranRecitationHighlightDesc.
  ///
  /// In en, this message translates to:
  /// **'Highlight the currently playing ayah in the mushaf.'**
  String get quranRecitationHighlightDesc;

  /// No description provided for @quranRecitationHighlightNonHafsWarning.
  ///
  /// In en, this message translates to:
  /// **'Ayah highlighting may be inaccurate for this riwayah.'**
  String get quranRecitationHighlightNonHafsWarning;

  /// No description provided for @quranRecitationNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get quranRecitationNext;

  /// No description provided for @quranRecitationNextAyah.
  ///
  /// In en, this message translates to:
  /// **'Next ayah'**
  String get quranRecitationNextAyah;

  /// No description provided for @quranRecitationNextSurah.
  ///
  /// In en, this message translates to:
  /// **'Next surah'**
  String get quranRecitationNextSurah;

  /// No description provided for @quranRecitationNoTiming.
  ///
  /// In en, this message translates to:
  /// **'Per-ayah playback isn\'t available for this reciter'**
  String get quranRecitationNoTiming;

  /// No description provided for @quranRecitationOfflineAutoSave.
  ///
  /// In en, this message translates to:
  /// **'Save while listening'**
  String get quranRecitationOfflineAutoSave;

  /// No description provided for @quranRecitationOfflineAutoSaveOffHint.
  ///
  /// In en, this message translates to:
  /// **'Listening still works online. Use Save for offline for the current surah.'**
  String get quranRecitationOfflineAutoSaveOffHint;

  /// No description provided for @quranRecitationOfflineAutoSaveOnHint.
  ///
  /// In en, this message translates to:
  /// **'Recitations are saved automatically while you listen.'**
  String get quranRecitationOfflineAutoSaveOnHint;

  /// No description provided for @quranRecitationOfflineDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete download'**
  String get quranRecitationOfflineDelete;

  /// No description provided for @quranRecitationOfflineDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 recitation ({size}) will be deleted.} other{{count} recitations ({size}) will be deleted.}} You can listen again online at any time.'**
  String quranRecitationOfflineDeleteConfirm(int count, String size);

  /// No description provided for @quranRecitationOfflineDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 recitation could not be deleted. It stays selected so you can try again.} other{{count} recitations could not be deleted. They stay selected so you can try again.}}'**
  String quranRecitationOfflineDeleteFailed(int count);

  /// No description provided for @quranRecitationOfflineDeleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete selected'**
  String get quranRecitationOfflineDeleteSelected;

  /// No description provided for @quranRecitationOfflineDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete from this computer?'**
  String get quranRecitationOfflineDeleteTitle;

  /// No description provided for @quranRecitationOfflineEmpty.
  ///
  /// In en, this message translates to:
  /// **'No recitations saved yet. With saving on, each surah you play stays on this computer and plays without internet.'**
  String get quranRecitationOfflineEmpty;

  /// No description provided for @quranRecitationOfflineFileCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No files} =1{1 file} other{{count} files}}'**
  String quranRecitationOfflineFileCount(int count);

  /// No description provided for @quranRecitationOfflineFiles.
  ///
  /// In en, this message translates to:
  /// **'Offline files'**
  String get quranRecitationOfflineFiles;

  /// No description provided for @quranRecitationOfflineInFolder.
  ///
  /// In en, this message translates to:
  /// **'In this folder'**
  String get quranRecitationOfflineInFolder;

  /// No description provided for @quranRecitationOfflineOpenFolder.
  ///
  /// In en, this message translates to:
  /// **'Open folder'**
  String get quranRecitationOfflineOpenFolder;

  /// No description provided for @quranRecitationOfflinePlaybackStops.
  ///
  /// In en, this message translates to:
  /// **'Playback will stop before the file is removed.'**
  String get quranRecitationOfflinePlaybackStops;

  /// No description provided for @quranRecitationOfflineReciter.
  ///
  /// In en, this message translates to:
  /// **'Reciter'**
  String get quranRecitationOfflineReciter;

  /// No description provided for @quranRecitationOfflineRiwayah.
  ///
  /// In en, this message translates to:
  /// **'Riwayah'**
  String get quranRecitationOfflineRiwayah;

  /// No description provided for @quranRecitationOfflineSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get quranRecitationOfflineSelectAll;

  /// No description provided for @quranRecitationOfflineSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String quranRecitationOfflineSelected(int count);

  /// No description provided for @quranRecitationOfflineSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get quranRecitationOfflineSize;

  /// No description provided for @quranRecitationOfflineStorageUsed.
  ///
  /// In en, this message translates to:
  /// **'Storage used'**
  String get quranRecitationOfflineStorageUsed;

  /// No description provided for @quranRecitationOfflineSurah.
  ///
  /// In en, this message translates to:
  /// **'Surah'**
  String get quranRecitationOfflineSurah;

  /// No description provided for @quranRecitationOfflineSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Saved recitations'**
  String get quranRecitationOfflineSubtitle;

  /// No description provided for @quranRecitationOpenPlayer.
  ///
  /// In en, this message translates to:
  /// **'Open player'**
  String get quranRecitationOpenPlayer;

  /// No description provided for @quranRecitationPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get quranRecitationPause;

  /// No description provided for @quranRecitationPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get quranRecitationPlay;

  /// No description provided for @quranRecitationPlaybackFailed.
  ///
  /// In en, this message translates to:
  /// **'Playback failed: {error}'**
  String quranRecitationPlaybackFailed(String error);

  /// No description provided for @quranRecitationPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get quranRecitationPrevious;

  /// No description provided for @quranRecitationPreviousAyah.
  ///
  /// In en, this message translates to:
  /// **'Previous ayah'**
  String get quranRecitationPreviousAyah;

  /// No description provided for @quranRecitationPreviousSurah.
  ///
  /// In en, this message translates to:
  /// **'Previous surah'**
  String get quranRecitationPreviousSurah;

  /// No description provided for @quranRecitationRangeRepeat.
  ///
  /// In en, this message translates to:
  /// **'Range & repeat'**
  String get quranRecitationRangeRepeat;

  /// No description provided for @quranRecitationPlaysRemaining.
  ///
  /// In en, this message translates to:
  /// **'{remaining, plural, =1{1 play remaining} other{{remaining} plays remaining}}'**
  String quranRecitationPlaysRemaining(int remaining);

  /// No description provided for @quranRecitationRepeatProgress.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String quranRecitationRepeatProgress(int current, int total);

  /// No description provided for @quranRecitationRepeatScopeEachAyah.
  ///
  /// In en, this message translates to:
  /// **'Repeat each ayah'**
  String get quranRecitationRepeatScopeEachAyah;

  /// No description provided for @quranRecitationRepeatScopeSelection.
  ///
  /// In en, this message translates to:
  /// **'Repeat whole range'**
  String get quranRecitationRepeatScopeSelection;

  /// No description provided for @quranRecitationSeekBarLabel.
  ///
  /// In en, this message translates to:
  /// **'Recitation position'**
  String get quranRecitationSeekBarLabel;

  /// No description provided for @quranRecitationSavedOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved offline'**
  String get quranRecitationSavedOffline;

  /// No description provided for @quranRecitationSaveOffline.
  ///
  /// In en, this message translates to:
  /// **'Save for offline'**
  String get quranRecitationSaveOffline;

  /// No description provided for @quranRecitationSavingOffline.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get quranRecitationSavingOffline;

  /// No description provided for @quranRecitationSelectionLoopProgress.
  ///
  /// In en, this message translates to:
  /// **'Loop {current} of {total}'**
  String quranRecitationSelectionLoopProgress(int current, int total);

  /// No description provided for @quranRecitationSleepAfter.
  ///
  /// In en, this message translates to:
  /// **'After {minutes} minutes'**
  String quranRecitationSleepAfter(String minutes);

  /// No description provided for @quranRecitationSleepEndOfAyah.
  ///
  /// In en, this message translates to:
  /// **'End of current ayah'**
  String get quranRecitationSleepEndOfAyah;

  /// No description provided for @quranRecitationSleepEndOfRange.
  ///
  /// In en, this message translates to:
  /// **'End of range'**
  String get quranRecitationSleepEndOfRange;

  /// No description provided for @quranRecitationSleepEndOfSurah.
  ///
  /// In en, this message translates to:
  /// **'End of surah'**
  String get quranRecitationSleepEndOfSurah;

  /// No description provided for @quranRecitationSleepOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get quranRecitationSleepOff;

  /// No description provided for @quranRecitationSleepTimer.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get quranRecitationSleepTimer;

  /// No description provided for @quranRecitationStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get quranRecitationStop;

  /// No description provided for @quranRecitationSwitchReciter.
  ///
  /// In en, this message translates to:
  /// **'Switch reciter'**
  String get quranRecitationSwitchReciter;

  /// No description provided for @quranRecitationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No reciter is available for playback'**
  String get quranRecitationUnavailable;

  /// No description provided for @quranRecitationVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get quranRecitationVolume;

  /// No description provided for @quranReciterFilterDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get quranReciterFilterDownloaded;

  /// No description provided for @quranReciterFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get quranReciterFilters;

  /// No description provided for @quranReciterRiwayahCount.
  ///
  /// In en, this message translates to:
  /// **'{count} riwayat'**
  String quranReciterRiwayahCount(int count);

  /// No description provided for @quranReciterRiwayahTitle.
  ///
  /// In en, this message translates to:
  /// **'Reciter & riwayah'**
  String get quranReciterRiwayahTitle;

  /// Shown when the selected riwayah lacks timing and is auto-upgraded
  ///
  /// In en, this message translates to:
  /// **'This riwayah doesn\'t support ayah sync. Switched to {riwayah}.'**
  String quranReciterRiwayahUpgraded(String riwayah);

  /// No description provided for @quranReciterSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for a reciter…'**
  String get quranReciterSearchHint;

  /// No description provided for @quranReciterStyleMujawwad.
  ///
  /// In en, this message translates to:
  /// **'Mujawwad'**
  String get quranReciterStyleMujawwad;

  /// No description provided for @quranReciterStyleMurattal.
  ///
  /// In en, this message translates to:
  /// **'Murattal'**
  String get quranReciterStyleMurattal;

  /// No description provided for @quranReciterSurahOnly.
  ///
  /// In en, this message translates to:
  /// **'Surah playback only'**
  String get quranReciterSurahOnly;

  /// No description provided for @quranReciterTimed.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get quranReciterTimed;

  /// No description provided for @quranSelectReciter.
  ///
  /// In en, this message translates to:
  /// **'Select reciter'**
  String get quranSelectReciter;

  /// No description provided for @quranSurahLabel.
  ///
  /// In en, this message translates to:
  /// **'Surah {surah}'**
  String quranSurahLabel(String surah);

  /// No description provided for @quranTextSize.
  ///
  /// In en, this message translates to:
  /// **'Quran text size'**
  String get quranTextSize;

  /// No description provided for @quranTextSizeIndependentNote.
  ///
  /// In en, this message translates to:
  /// **'Quran reading size is independent of app and system text scaling.'**
  String get quranTextSizeIndependentNote;

  /// No description provided for @quranTextSizePreview.
  ///
  /// In en, this message translates to:
  /// **'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ'**
  String get quranTextSizePreview;

  /// No description provided for @quranTextSizePreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get quranTextSizePreviewLabel;

  /// No description provided for @quranTranslationQuoted.
  ///
  /// In en, this message translates to:
  /// **'\"{translation}\"'**
  String quranTranslationQuoted(String translation);

  /// No description provided for @quranZoomFillWidth.
  ///
  /// In en, this message translates to:
  /// **'Fill'**
  String get quranZoomFillWidth;

  /// No description provided for @quranZoomFillWidthHint.
  ///
  /// In en, this message translates to:
  /// **'Past Fit, the page may scroll vertically for larger text.'**
  String get quranZoomFillWidthHint;

  /// No description provided for @quranZoomFitPage.
  ///
  /// In en, this message translates to:
  /// **'Fit'**
  String get quranZoomFitPage;

  /// No description provided for @quranZoomPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String quranZoomPercent(int percent);

  /// No description provided for @quranZoomReset.
  ///
  /// In en, this message translates to:
  /// **'Reset to Fit'**
  String get quranZoomReset;

  /// No description provided for @red.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get red;

  /// No description provided for @reflectionPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Write your reflection about this verse...'**
  String get reflectionPlaceholder;

  /// No description provided for @reflectionsSummary.
  ///
  /// In en, this message translates to:
  /// **'{noteCount, plural, =0{No reflections} =1{1 reflection in {surahCount, plural, =1{1 surah} other{{surahCount} surahs}}} other{{noteCount} reflections in {surahCount, plural, =1{1 surah} other{{surahCount} surahs}}}}'**
  String reflectionsSummary(int noteCount, int surahCount);

  /// No description provided for @remembrance.
  ///
  /// In en, this message translates to:
  /// **'Remembrance'**
  String get remembrance;

  /// No description provided for @resetCompleteDescription.
  ///
  /// In en, this message translates to:
  /// **'Parameters have been reset to default values.'**
  String get resetCompleteDescription;

  /// No description provided for @resetCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset complete'**
  String get resetCompleteTitle;

  /// No description provided for @resetToDefaults.
  ///
  /// In en, this message translates to:
  /// **'Reset to Defaults'**
  String get resetToDefaults;

  /// No description provided for @rose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get rose;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saveParameters.
  ///
  /// In en, this message translates to:
  /// **'Save parameters'**
  String get saveParameters;

  /// No description provided for @scheduleAlertEventAdhan.
  ///
  /// In en, this message translates to:
  /// **'{prayer} adhan'**
  String scheduleAlertEventAdhan(String prayer);

  /// No description provided for @scheduleAlertEventIqamah.
  ///
  /// In en, this message translates to:
  /// **'{prayer} iqamah'**
  String scheduleAlertEventIqamah(String prayer);

  /// No description provided for @scheduleAlertEventSunnah.
  ///
  /// In en, this message translates to:
  /// **'{prayer}'**
  String scheduleAlertEventSunnah(String prayer);

  /// No description provided for @scheduleAlertIqamahSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get scheduleAlertIqamahSound;

  /// No description provided for @scheduleAlertIqamahSoundHint.
  ///
  /// In en, this message translates to:
  /// **'Play alert when the time arrives'**
  String get scheduleAlertIqamahSoundHint;

  /// No description provided for @scheduleAlertNotify.
  ///
  /// In en, this message translates to:
  /// **'Notify'**
  String get scheduleAlertNotify;

  /// No description provided for @scheduleAlertNotifyHint.
  ///
  /// In en, this message translates to:
  /// **'Show a notification without sound'**
  String get scheduleAlertNotifyHint;

  /// No description provided for @scheduleAlertOff.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get scheduleAlertOff;

  /// No description provided for @scheduleAlertOffHint.
  ///
  /// In en, this message translates to:
  /// **'No alert for this time'**
  String get scheduleAlertOffHint;

  /// No description provided for @scheduleAlertPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Alert for {event}'**
  String scheduleAlertPickerTitle(String event);

  /// No description provided for @scheduleAlertSound.
  ///
  /// In en, this message translates to:
  /// **'Adhan'**
  String get scheduleAlertSound;

  /// No description provided for @scheduleAlertSoundHint.
  ///
  /// In en, this message translates to:
  /// **'Play adhan when the time arrives'**
  String get scheduleAlertSoundHint;

  /// No description provided for @scrollMoreHint.
  ///
  /// In en, this message translates to:
  /// **'More below'**
  String get scrollMoreHint;

  /// No description provided for @searchForMore.
  ///
  /// In en, this message translates to:
  /// **'Search for more options'**
  String get searchForMore;

  /// No description provided for @searchingPlace.
  ///
  /// In en, this message translates to:
  /// **'Searching for a place'**
  String get searchingPlace;

  /// No description provided for @searchPlaceAction.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchPlaceAction;

  /// No description provided for @searchPlaceLabel.
  ///
  /// In en, this message translates to:
  /// **'Search for a place'**
  String get searchPlaceLabel;

  /// No description provided for @searchPlaceQueryHint.
  ///
  /// In en, this message translates to:
  /// **'City, region, or address'**
  String get searchPlaceQueryHint;

  /// No description provided for @searchQuran.
  ///
  /// In en, this message translates to:
  /// **'Search Quran...'**
  String get searchQuran;

  /// No description provided for @searchYourReflections.
  ///
  /// In en, this message translates to:
  /// **'Search your reflections'**
  String get searchYourReflections;

  /// No description provided for @selectAyahToSeeContent.
  ///
  /// In en, this message translates to:
  /// **'Select an ayah to see the content.'**
  String get selectAyahToSeeContent;

  /// No description provided for @selectVerseToAddReflection.
  ///
  /// In en, this message translates to:
  /// **'Please select a verse to add a reflection'**
  String get selectVerseToAddReflection;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @setupPrayerSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll guide you through a few quick steps. You can change these later in Settings.'**
  String get setupPrayerSettingsSubtitle;

  /// No description provided for @setupPrayerSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Let\'s set up your prayer settings.'**
  String get setupPrayerSettingsTitle;

  /// No description provided for @setupPreferences.
  ///
  /// In en, this message translates to:
  /// **'Let\'s set up your preferences.'**
  String get setupPreferences;

  /// No description provided for @shareAppName.
  ///
  /// In en, this message translates to:
  /// **'App name'**
  String get shareAppName;

  /// No description provided for @shareAttributionPrefix.
  ///
  /// In en, this message translates to:
  /// **'Using'**
  String get shareAttributionPrefix;

  /// No description provided for @shareBasmalah.
  ///
  /// In en, this message translates to:
  /// **'Basmalah'**
  String get shareBasmalah;

  /// No description provided for @shareByApp.
  ///
  /// In en, this message translates to:
  /// **'Using {appName}'**
  String shareByApp(String appName);

  /// No description provided for @shareClipboardInstallHint.
  ///
  /// In en, this message translates to:
  /// **'Install wl-clipboard (Wayland) or xclip (X11) to copy images'**
  String get shareClipboardInstallHint;

  /// No description provided for @shareCopyImage.
  ///
  /// In en, this message translates to:
  /// **'Copy image'**
  String get shareCopyImage;

  /// No description provided for @shareCouldNotCreateImage.
  ///
  /// In en, this message translates to:
  /// **'Could not create image'**
  String get shareCouldNotCreateImage;

  /// No description provided for @shareExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {error}'**
  String shareExportFailed(String error);

  /// No description provided for @shareFailedToLoadPage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load page: {error}'**
  String shareFailedToLoadPage(String error);

  /// No description provided for @shareImageCopied.
  ///
  /// In en, this message translates to:
  /// **'Image copied to clipboard'**
  String get shareImageCopied;

  /// No description provided for @shareImageCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy image: {error}'**
  String shareImageCopyFailed(String error);

  /// No description provided for @shareImageSavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Image saved'**
  String get shareImageSavedTitle;

  /// No description provided for @shareIncludeInImage.
  ///
  /// In en, this message translates to:
  /// **'Include in image'**
  String get shareIncludeInImage;

  /// No description provided for @sharePreserveLineBreaks.
  ///
  /// In en, this message translates to:
  /// **'Mushaf line breaks'**
  String get sharePreserveLineBreaks;

  /// No description provided for @sharePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get sharePreview;

  /// No description provided for @shareRangeDescription.
  ///
  /// In en, this message translates to:
  /// **'{startReference} – {endReference} ({verseCount})'**
  String shareRangeDescription(
    String startReference,
    String endReference,
    String verseCount,
  );

  /// No description provided for @shareRangeOnPage.
  ///
  /// In en, this message translates to:
  /// **'Range on page {page}'**
  String shareRangeOnPage(int page);

  /// No description provided for @shareRangeSingleDescription.
  ///
  /// In en, this message translates to:
  /// **'{reference} ({verseCount})'**
  String shareRangeSingleDescription(String reference, String verseCount);

  /// No description provided for @shareSaveImage.
  ///
  /// In en, this message translates to:
  /// **'Save image'**
  String get shareSaveImage;

  /// No description provided for @shareSurahHeader.
  ///
  /// In en, this message translates to:
  /// **'Surah header'**
  String get shareSurahHeader;

  /// No description provided for @shareVerseCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 verse} other{{count} verses}}'**
  String shareVerseCount(int count);

  /// No description provided for @shareVerses.
  ///
  /// In en, this message translates to:
  /// **'Share verses'**
  String get shareVerses;

  /// No description provided for @shortcutCategoryFortress.
  ///
  /// In en, this message translates to:
  /// **'Muslim Fortress'**
  String get shortcutCategoryFortress;

  /// No description provided for @shortcutCategoryGlobal.
  ///
  /// In en, this message translates to:
  /// **'Global'**
  String get shortcutCategoryGlobal;

  /// No description provided for @shortcutCategoryHadith.
  ///
  /// In en, this message translates to:
  /// **'Hadith'**
  String get shortcutCategoryHadith;

  /// No description provided for @shortcutCategoryQuran.
  ///
  /// In en, this message translates to:
  /// **'Quran'**
  String get shortcutCategoryQuran;

  /// No description provided for @shortcutFocusSearchDescription.
  ///
  /// In en, this message translates to:
  /// **'Open or focus the search field on Quran, Hadith, and Muslim Fortress.'**
  String get shortcutFocusSearchDescription;

  /// No description provided for @shortcutFocusSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Focus search'**
  String get shortcutFocusSearchLabel;

  /// No description provided for @shortcutFocusSearchUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Search is not available on this screen.'**
  String get shortcutFocusSearchUnavailable;

  /// No description provided for @shortcutFortressCountDescription.
  ///
  /// In en, this message translates to:
  /// **'Decrement the repeat counter during focus reading.'**
  String get shortcutFortressCountDescription;

  /// No description provided for @shortcutFortressCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Count thikr'**
  String get shortcutFortressCountLabel;

  /// No description provided for @shortcutFortressThikrNextDescription.
  ///
  /// In en, this message translates to:
  /// **'Go to the next thikr during focus reading.'**
  String get shortcutFortressThikrNextDescription;

  /// No description provided for @shortcutFortressThikrNextLabel.
  ///
  /// In en, this message translates to:
  /// **'Next thikr'**
  String get shortcutFortressThikrNextLabel;

  /// No description provided for @shortcutFortressThikrPrevDescription.
  ///
  /// In en, this message translates to:
  /// **'Go to the previous thikr during focus reading.'**
  String get shortcutFortressThikrPrevDescription;

  /// No description provided for @shortcutFortressThikrPrevLabel.
  ///
  /// In en, this message translates to:
  /// **'Previous thikr'**
  String get shortcutFortressThikrPrevLabel;

  /// No description provided for @shortcutHadithResultNextDescription.
  ///
  /// In en, this message translates to:
  /// **'Select the next hadith in the results list.'**
  String get shortcutHadithResultNextDescription;

  /// No description provided for @shortcutHadithResultNextLabel.
  ///
  /// In en, this message translates to:
  /// **'Next hadith'**
  String get shortcutHadithResultNextLabel;

  /// No description provided for @shortcutHadithResultPrevDescription.
  ///
  /// In en, this message translates to:
  /// **'Select the previous hadith in the results list.'**
  String get shortcutHadithResultPrevDescription;

  /// No description provided for @shortcutHadithResultPrevLabel.
  ///
  /// In en, this message translates to:
  /// **'Previous hadith'**
  String get shortcutHadithResultPrevLabel;

  /// No description provided for @shortcutOpenSettingsDescription.
  ///
  /// In en, this message translates to:
  /// **'Go to the settings screen.'**
  String get shortcutOpenSettingsDescription;

  /// No description provided for @shortcutOpenSettingsLabel.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get shortcutOpenSettingsLabel;

  /// No description provided for @shortcutQuranAyahNextDescription.
  ///
  /// In en, this message translates to:
  /// **'Select the next ayah in study mode.'**
  String get shortcutQuranAyahNextDescription;

  /// No description provided for @shortcutQuranAyahNextLabel.
  ///
  /// In en, this message translates to:
  /// **'Next ayah'**
  String get shortcutQuranAyahNextLabel;

  /// No description provided for @shortcutQuranAyahPrevDescription.
  ///
  /// In en, this message translates to:
  /// **'Select the previous ayah in study mode.'**
  String get shortcutQuranAyahPrevDescription;

  /// No description provided for @shortcutQuranAyahPrevLabel.
  ///
  /// In en, this message translates to:
  /// **'Previous ayah'**
  String get shortcutQuranAyahPrevLabel;

  /// No description provided for @shortcutQuranPageNextDescription.
  ///
  /// In en, this message translates to:
  /// **'Go to the next mushaf page (RTL reading direction).'**
  String get shortcutQuranPageNextDescription;

  /// No description provided for @shortcutQuranPageNextLabel.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get shortcutQuranPageNextLabel;

  /// No description provided for @shortcutQuranPageNextSpaceDescription.
  ///
  /// In en, this message translates to:
  /// **'Advance to the next mushaf page.'**
  String get shortcutQuranPageNextSpaceDescription;

  /// No description provided for @shortcutQuranPageNextSpaceLabel.
  ///
  /// In en, this message translates to:
  /// **'Next page (Space)'**
  String get shortcutQuranPageNextSpaceLabel;

  /// No description provided for @shortcutQuranPagePrevDescription.
  ///
  /// In en, this message translates to:
  /// **'Go to the previous mushaf page.'**
  String get shortcutQuranPagePrevDescription;

  /// No description provided for @shortcutQuranPagePrevLabel.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get shortcutQuranPagePrevLabel;

  /// No description provided for @shortcutQuranZoomInDescription.
  ///
  /// In en, this message translates to:
  /// **'Zoom the mushaf page larger (Ctrl/⌘ + scroll also works). Vertical scroll only when needed.'**
  String get shortcutQuranZoomInDescription;

  /// No description provided for @shortcutQuranZoomInLabel.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get shortcutQuranZoomInLabel;

  /// No description provided for @shortcutQuranZoomOutDescription.
  ///
  /// In en, this message translates to:
  /// **'Zoom the mushaf page smaller.'**
  String get shortcutQuranZoomOutDescription;

  /// No description provided for @shortcutQuranZoomOutLabel.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get shortcutQuranZoomOutLabel;

  /// No description provided for @shortcutQuranZoomResetDescription.
  ///
  /// In en, this message translates to:
  /// **'Reset mushaf zoom to the saved text-size preference.'**
  String get shortcutQuranZoomResetDescription;

  /// No description provided for @shortcutQuranZoomResetLabel.
  ///
  /// In en, this message translates to:
  /// **'Reset zoom'**
  String get shortcutQuranZoomResetLabel;

  /// No description provided for @shortcutToggleLocaleDescription.
  ///
  /// In en, this message translates to:
  /// **'Switch between English and Arabic.'**
  String get shortcutToggleLocaleDescription;

  /// No description provided for @shortcutToggleLocaleLabel.
  ///
  /// In en, this message translates to:
  /// **'Toggle language'**
  String get shortcutToggleLocaleLabel;

  /// No description provided for @shortcutToggleThemeDescription.
  ///
  /// In en, this message translates to:
  /// **'Switch between light and dark mode.'**
  String get shortcutToggleThemeDescription;

  /// No description provided for @shortcutToggleThemeLabel.
  ///
  /// In en, this message translates to:
  /// **'Toggle theme'**
  String get shortcutToggleThemeLabel;

  /// No description provided for @signedExampleHint.
  ///
  /// In en, this message translates to:
  /// **'20 or -10'**
  String get signedExampleHint;

  /// No description provided for @singapore.
  ///
  /// In en, this message translates to:
  /// **'Singapore'**
  String get singapore;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @slate.
  ///
  /// In en, this message translates to:
  /// **'Slate'**
  String get slate;

  /// No description provided for @sourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source:'**
  String get sourceLabel;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @stone.
  ///
  /// In en, this message translates to:
  /// **'Stone'**
  String get stone;

  /// No description provided for @streakInDays.
  ///
  /// In en, this message translates to:
  /// **'{streak, plural, one{1 day} other{{streak} days}}'**
  String streakInDays(int streak);

  /// No description provided for @studyMode.
  ///
  /// In en, this message translates to:
  /// **'Study mode'**
  String get studyMode;

  /// No description provided for @studyTabCurrentAyah.
  ///
  /// In en, this message translates to:
  /// **'Current ayah'**
  String get studyTabCurrentAyah;

  /// No description provided for @studyTabMyReflections.
  ///
  /// In en, this message translates to:
  /// **'My reflections'**
  String get studyTabMyReflections;

  /// No description provided for @sunnahAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'{prayer}'**
  String sunnahAlertTitle(String prayer);

  /// No description provided for @sunnahOsNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Sunnah prayer time has arrived.'**
  String get sunnahOsNotificationBody;

  /// No description provided for @sunnahTimes.
  ///
  /// In en, this message translates to:
  /// **'Sunnah times'**
  String get sunnahTimes;

  /// No description provided for @sunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get sunrise;

  /// No description provided for @surahAyahInfo.
  ///
  /// In en, this message translates to:
  /// **'{surahName} • Ayah {ayahNumber}'**
  String surahAyahInfo(String surahName, int ayahNumber);

  /// No description provided for @surahNameDefault.
  ///
  /// In en, this message translates to:
  /// **'Surah {number}'**
  String surahNameDefault(int number);

  /// No description provided for @tafsir.
  ///
  /// In en, this message translates to:
  /// **'Tafsir'**
  String get tafsir;

  /// No description provided for @tehran.
  ///
  /// In en, this message translates to:
  /// **'Tehran'**
  String get tehran;

  /// No description provided for @timeSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Configure calculation method, time format, and Iqamah settings.'**
  String get timeSectionSubtitle;

  /// No description provided for @timeSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times'**
  String get timeSectionTitle;

  /// No description provided for @timezone.
  ///
  /// In en, this message translates to:
  /// **'Timezone'**
  String get timezone;

  /// No description provided for @todayAchievement.
  ///
  /// In en, this message translates to:
  /// **'Today’s prayers'**
  String get todayAchievement;

  /// No description provided for @todaysSchedule.
  ///
  /// In en, this message translates to:
  /// **'Today’s schedule'**
  String get todaysSchedule;

  /// No description provided for @toggleArabic.
  ///
  /// In en, this message translates to:
  /// **'Toggle Arabic'**
  String get toggleArabic;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @translation.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get translation;

  /// No description provided for @trayHideApp.
  ///
  /// In en, this message translates to:
  /// **'Hide Tawaq'**
  String get trayHideApp;

  /// No description provided for @trayNextPrayerStatus.
  ///
  /// In en, this message translates to:
  /// **'Next: {prayer} · {time} · in {remaining}'**
  String trayNextPrayerStatus(String prayer, String time, String remaining);

  /// No description provided for @trayQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get trayQuit;

  /// No description provided for @trayShowApp.
  ///
  /// In en, this message translates to:
  /// **'Show Tawaq'**
  String get trayShowApp;

  /// No description provided for @trayStopAdhan.
  ///
  /// In en, this message translates to:
  /// **'Stop adhan'**
  String get trayStopAdhan;

  /// No description provided for @tryDifferentSearchTerm.
  ///
  /// In en, this message translates to:
  /// **'Try a different search term'**
  String get tryDifferentSearchTerm;

  /// No description provided for @turkiye.
  ///
  /// In en, this message translates to:
  /// **'Turkey (Diyanet)'**
  String get turkiye;

  /// No description provided for @typographySectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Adjust UI text size and Quran reading size separately.'**
  String get typographySectionSubtitle;

  /// No description provided for @typographySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Text & scaling'**
  String get typographySectionTitle;

  /// No description provided for @ummAlQura.
  ///
  /// In en, this message translates to:
  /// **'Umm Al-Qura University'**
  String get ummAlQura;

  /// No description provided for @unavailableShort.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get unavailableShort;

  /// No description provided for @unknownLocation.
  ///
  /// In en, this message translates to:
  /// **'Unknown location'**
  String get unknownLocation;

  /// No description provided for @unlockToEditCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Unlock to edit coordinates'**
  String get unlockToEditCoordinates;

  /// No description provided for @use24HourFormat.
  ///
  /// In en, this message translates to:
  /// **'Use 24-hour format'**
  String get use24HourFormat;

  /// No description provided for @useDeviceLocation.
  ///
  /// In en, this message translates to:
  /// **'Use device location'**
  String get useDeviceLocation;

  /// No description provided for @useMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get useMyLocation;

  /// No description provided for @useSystemTimezone.
  ///
  /// In en, this message translates to:
  /// **'Use system timezone'**
  String get useSystemTimezone;

  /// No description provided for @violet.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get violet;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// No description provided for @welcomeToApp.
  ///
  /// In en, this message translates to:
  /// **'Welcome to the app!'**
  String get welcomeToApp;

  /// No description provided for @yearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get yearly;

  /// No description provided for @yellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get yellow;

  /// No description provided for @zinc.
  ///
  /// In en, this message translates to:
  /// **'Zinc'**
  String get zinc;

  /// No description provided for @onboardingSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save setup. Your choices are still here; try again.'**
  String get onboardingSaveFailed;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get saving;

  /// No description provided for @onboardingStepCount.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String onboardingStepCount(int current, int total);

  /// No description provided for @themeModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme mode'**
  String get themeModeLabel;

  /// No description provided for @systemThemeLabel.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get systemThemeLabel;

  /// No description provided for @notesSavePending.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get notesSavePending;

  /// No description provided for @notesSaveSucceeded.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get notesSaveSucceeded;

  /// No description provided for @notesSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save reflection. Try again.'**
  String get notesSaveFailed;

  /// No description provided for @quranNavigation.
  ///
  /// In en, this message translates to:
  /// **'More Quran controls'**
  String get quranNavigation;

  /// No description provided for @backToReading.
  ///
  /// In en, this message translates to:
  /// **'Back to reading'**
  String get backToReading;

  /// No description provided for @retryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryAction;

  /// No description provided for @desktopAutostartRegistrationHint.
  ///
  /// In en, this message translates to:
  /// **'Registers Tawaq for XDG autostart. Your desktop session must run an autostart consumer. Direct Hyprland sessions may not; registration does not confirm startup at login.'**
  String get desktopAutostartRegistrationHint;

  /// No description provided for @fortressBackToCatalog.
  ///
  /// In en, this message translates to:
  /// **'Back to chapters'**
  String get fortressBackToCatalog;

  /// No description provided for @advancedLocationOptions.
  ///
  /// In en, this message translates to:
  /// **'Advanced location options'**
  String get advancedLocationOptions;

  /// No description provided for @deviceLocationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Device location is unavailable. Choose a city or enter coordinates, or retry the service check.'**
  String get deviceLocationUnavailable;

  /// No description provided for @deviceLocationTimedOut.
  ///
  /// In en, this message translates to:
  /// **'Device location timed out. Try again or choose a city.'**
  String get deviceLocationTimedOut;

  /// No description provided for @checkingDeviceLocation.
  ///
  /// In en, this message translates to:
  /// **'Checking device location…'**
  String get checkingDeviceLocation;

  /// No description provided for @quranRecitationDurationUnknown.
  ///
  /// In en, this message translates to:
  /// **'Duration unavailable'**
  String get quranRecitationDurationUnknown;

  /// No description provided for @hadithRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load hadith. Check your connection and try again.'**
  String get hadithRequestFailed;

  /// No description provided for @hadithBookmarkFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the bookmark. Try again.'**
  String get hadithBookmarkFailed;

  /// No description provided for @hadithClearRecentsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear all recent searches?'**
  String get hadithClearRecentsConfirm;

  /// No description provided for @quitSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Your reflection could not be saved. Tawaq is still open; your draft is retained.'**
  String get quitSaveFailed;

  /// No description provided for @quitRetry.
  ///
  /// In en, this message translates to:
  /// **'Save and quit again'**
  String get quitRetry;

  /// No description provided for @clearSearchAction.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearchAction;

  /// No description provided for @quranUnifiedSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Surah, juz, hizb, page, or ayah…'**
  String get quranUnifiedSearchHint;

  /// No description provided for @quranUnifiedSearchHelp.
  ///
  /// In en, this message translates to:
  /// **'Search a name or Quran text. Try “juz 3”, “hizb 7”, “page 50”, or “2:255”.'**
  String get quranUnifiedSearchHelp;

  /// No description provided for @quranSearchSurahs.
  ///
  /// In en, this message translates to:
  /// **'Surahs'**
  String get quranSearchSurahs;

  /// No description provided for @quranSearchJuzs.
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get quranSearchJuzs;

  /// No description provided for @quranSearchHizbs.
  ///
  /// In en, this message translates to:
  /// **'Hizb'**
  String get quranSearchHizbs;

  /// No description provided for @quranSearchPages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get quranSearchPages;

  /// No description provided for @quranSearchAyahs.
  ///
  /// In en, this message translates to:
  /// **'Ayahs'**
  String get quranSearchAyahs;

  /// No description provided for @quranSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'Search could not load. Try again.'**
  String get quranSearchFailed;

  /// No description provided for @hadithGrade.
  ///
  /// In en, this message translates to:
  /// **'Source ruling'**
  String get hadithGrade;

  /// No description provided for @hadithRelatedSource.
  ///
  /// In en, this message translates to:
  /// **'Related collection source'**
  String get hadithRelatedSource;

  /// No description provided for @hadithExplanationHeader.
  ///
  /// In en, this message translates to:
  /// **'Explanation page narration'**
  String get hadithExplanationHeader;

  /// No description provided for @hadithExplanationCitation.
  ///
  /// In en, this message translates to:
  /// **'Narration cited in the explanation'**
  String get hadithExplanationCitation;

  /// No description provided for @hadithSearchRecords.
  ///
  /// In en, this message translates to:
  /// **'Hadith records'**
  String get hadithSearchRecords;

  /// No description provided for @hadithSearchProse.
  ///
  /// In en, this message translates to:
  /// **'Explanation prose'**
  String get hadithSearchProse;

  /// No description provided for @hadithProseFiltersHint.
  ///
  /// In en, this message translates to:
  /// **'Record filters are retained and apply only to Hadith records.'**
  String get hadithProseFiltersHint;

  /// No description provided for @hadithTypeMarfoo.
  ///
  /// In en, this message translates to:
  /// **'Marfoo hadiths'**
  String get hadithTypeMarfoo;

  /// No description provided for @hadithTypeQudsi.
  ///
  /// In en, this message translates to:
  /// **'Qudsi hadiths'**
  String get hadithTypeQudsi;

  /// No description provided for @hadithTypeCompanionAthar.
  ///
  /// In en, this message translates to:
  /// **'Companion narrations'**
  String get hadithTypeCompanionAthar;

  /// No description provided for @hadithTypeWithExplanation.
  ///
  /// In en, this message translates to:
  /// **'Records with an explanation'**
  String get hadithTypeWithExplanation;

  /// No description provided for @hadithTopics.
  ///
  /// In en, this message translates to:
  /// **'Topics'**
  String get hadithTopics;

  /// No description provided for @hadithStudyDesk.
  ///
  /// In en, this message translates to:
  /// **'Hadith study desk'**
  String get hadithStudyDesk;

  /// No description provided for @hadithStudyDeskHint.
  ///
  /// In en, this message translates to:
  /// **'Search narrations, inspect their sources, and read their explanations.'**
  String get hadithStudyDeskHint;

  /// No description provided for @hadithScholarRuling.
  ///
  /// In en, this message translates to:
  /// **'Scholar’s ruling'**
  String get hadithScholarRuling;

  /// No description provided for @hadithAsbab.
  ///
  /// In en, this message translates to:
  /// **'Circumstances'**
  String get hadithAsbab;

  /// No description provided for @hadithUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The source does not advertise this content.'**
  String get hadithUnavailable;

  /// No description provided for @hadithNoRemoteId.
  ///
  /// In en, this message translates to:
  /// **'This saved record has no source identifier. Remote details cannot be opened.'**
  String get hadithNoRemoteId;

  /// No description provided for @hadithAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced search'**
  String get hadithAdvanced;

  /// No description provided for @hadithExclude.
  ///
  /// In en, this message translates to:
  /// **'Excluded words or phrases'**
  String get hadithExclude;

  /// No description provided for @hadithOptionalPhrase.
  ///
  /// In en, this message translates to:
  /// **'Optional phrase'**
  String get hadithOptionalPhrase;

  /// No description provided for @hadithDegreeOrder.
  ///
  /// In en, this message translates to:
  /// **'Order by source degree'**
  String get hadithDegreeOrder;

  /// No description provided for @hadithTopicSearch.
  ///
  /// In en, this message translates to:
  /// **'Search topics'**
  String get hadithTopicSearch;

  /// No description provided for @hadithCloseReader.
  ///
  /// In en, this message translates to:
  /// **'Close reader'**
  String get hadithCloseReader;

  /// No description provided for @hadithInvalidSearch.
  ///
  /// In en, this message translates to:
  /// **'Use at most 500 characters per search field and four optional phrases.'**
  String get hadithInvalidSearch;

  /// No description provided for @hadithUnreadableSaved.
  ///
  /// In en, this message translates to:
  /// **'This saved entry cannot be read. Its original data is retained.'**
  String get hadithUnreadableSaved;

  /// No description provided for @shortcutHadithFiltersLabel.
  ///
  /// In en, this message translates to:
  /// **'Toggle Hadith filters'**
  String get shortcutHadithFiltersLabel;

  /// No description provided for @shortcutHadithFiltersDescription.
  ///
  /// In en, this message translates to:
  /// **'Show the filter column or open compact filters.'**
  String get shortcutHadithFiltersDescription;

  /// No description provided for @shortcutHadithSearchLabel.
  ///
  /// In en, this message translates to:
  /// **'Focus Hadith search'**
  String get shortcutHadithSearchLabel;

  /// No description provided for @shortcutHadithSearchDescription.
  ///
  /// In en, this message translates to:
  /// **'Focus the Hadith search field.'**
  String get shortcutHadithSearchDescription;

  /// No description provided for @hadithSearchInterrupted.
  ///
  /// In en, this message translates to:
  /// **'The search was stopped when you changed collection. Retry to finish it.'**
  String get hadithSearchInterrupted;

  /// No description provided for @hadithSourceUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The source response could not be read. Retry or try a different query.'**
  String get hadithSourceUnreadable;

  /// No description provided for @hadithRequestTimedOut.
  ///
  /// In en, this message translates to:
  /// **'The source request timed out. Try again.'**
  String get hadithRequestTimedOut;

  /// No description provided for @hadithSourceRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Dorar is limiting requests. Try again later.'**
  String get hadithSourceRateLimited;

  /// No description provided for @hadithSourceServerFailed.
  ///
  /// In en, this message translates to:
  /// **'Dorar could not complete the request. Try again later.'**
  String get hadithSourceServerFailed;

  /// No description provided for @hadithSourceRefused.
  ///
  /// In en, this message translates to:
  /// **'Dorar refused the request. Try again later, or open Dorar in your browser.'**
  String get hadithSourceRefused;

  /// No description provided for @hadithInauthentic.
  ///
  /// In en, this message translates to:
  /// **'Not authentic'**
  String get hadithInauthentic;

  /// No description provided for @hadithInauthenticHint.
  ///
  /// In en, this message translates to:
  /// **'Widespread sayings that Dorar lists as not authentic, with the ruling on each.'**
  String get hadithInauthenticHint;

  /// No description provided for @hadithInauthenticRuling.
  ///
  /// In en, this message translates to:
  /// **'Dorar’s ruling'**
  String get hadithInauthenticRuling;

  /// No description provided for @hadithInauthenticHasAlternative.
  ///
  /// In en, this message translates to:
  /// **'Dorar gives an authentic hadith instead'**
  String get hadithInauthenticHasAlternative;

  /// No description provided for @hadithInauthenticAlternatives.
  ///
  /// In en, this message translates to:
  /// **'The authentic hadith instead'**
  String get hadithInauthenticAlternatives;

  /// No description provided for @hadithOpenOnDorar.
  ///
  /// In en, this message translates to:
  /// **'Open on Dorar'**
  String get hadithOpenOnDorar;

  /// No description provided for @hadithReferences.
  ///
  /// In en, this message translates to:
  /// **'References'**
  String get hadithReferences;

  /// No description provided for @hadithReferencesSearch.
  ///
  /// In en, this message translates to:
  /// **'Search by title or name'**
  String get hadithReferencesSearch;

  /// No description provided for @hadithEditions.
  ///
  /// In en, this message translates to:
  /// **'Hadith books'**
  String get hadithEditions;

  /// No description provided for @hadithEditionsHint.
  ///
  /// In en, this message translates to:
  /// **'The printed editions that Dorar’s page and hadith numbers refer to.'**
  String get hadithEditionsHint;

  /// No description provided for @hadithExplanationSources.
  ///
  /// In en, this message translates to:
  /// **'Explanation books'**
  String get hadithExplanationSources;

  /// No description provided for @hadithExplanationSourcesHint.
  ///
  /// In en, this message translates to:
  /// **'The books Dorar’s explanations are drawn from.'**
  String get hadithExplanationSourcesHint;

  /// No description provided for @hadithReferenceScholars.
  ///
  /// In en, this message translates to:
  /// **'Scholars'**
  String get hadithReferenceScholars;

  /// No description provided for @hadithScholarBiographiesHint.
  ///
  /// In en, this message translates to:
  /// **'Short biographies of the scholars whose rulings Dorar cites.'**
  String get hadithScholarBiographiesHint;

  /// No description provided for @hadithBookAuthor.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get hadithBookAuthor;

  /// No description provided for @hadithBookEditor.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get hadithBookEditor;

  /// No description provided for @hadithBookPublisher.
  ///
  /// In en, this message translates to:
  /// **'Publisher'**
  String get hadithBookPublisher;

  /// No description provided for @hadithBookEdition.
  ///
  /// In en, this message translates to:
  /// **'Edition'**
  String get hadithBookEdition;

  /// No description provided for @hadithBookYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get hadithBookYear;

  /// No description provided for @hadithRichContentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Saved text is available; its rich source content could not be recovered.'**
  String get hadithRichContentUnavailable;

  /// No description provided for @hadithTargetRecords.
  ///
  /// In en, this message translates to:
  /// **'Hadith'**
  String get hadithTargetRecords;

  /// No description provided for @hadithTargetProse.
  ///
  /// In en, this message translates to:
  /// **'Explanations'**
  String get hadithTargetProse;

  /// No description provided for @hadithSearchMethodHelp.
  ///
  /// In en, this message translates to:
  /// **'All words: the narration contains every search word. Any word: it contains at least one. Exact phrase: words appear in the order you entered.'**
  String get hadithSearchMethodHelp;

  /// No description provided for @hadithScopeHelp.
  ///
  /// In en, this message translates to:
  /// **'With explanation searches narration text for records with explanations. To search explanation text, choose Explanations in the search field.'**
  String get hadithScopeHelp;

  /// No description provided for @hadithDegreesHelp.
  ///
  /// In en, this message translates to:
  /// **'These are scholars’ judgments on Dorar. A judgment on the chain differs from a judgment on the hadith.'**
  String get hadithDegreesHelp;

  /// No description provided for @hadithExcludeHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter words or phrases you do not want in the results.'**
  String get hadithExcludeHelp;

  /// No description provided for @hadithAddPhrase.
  ///
  /// In en, this message translates to:
  /// **'Add search phrase'**
  String get hadithAddPhrase;

  /// No description provided for @hadithRemovePhrase.
  ///
  /// In en, this message translates to:
  /// **'Remove phrase'**
  String get hadithRemovePhrase;

  /// No description provided for @hadithUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating results…'**
  String get hadithUpdating;

  /// No description provided for @hadithDorarOrder.
  ///
  /// In en, this message translates to:
  /// **'Dorar order'**
  String get hadithDorarOrder;

  /// No description provided for @hadithDegreeOrderHelp.
  ///
  /// In en, this message translates to:
  /// **'Orders results by source degree as presented by Dorar.'**
  String get hadithDegreeOrderHelp;

  /// No description provided for @hadithSpecialistHelp.
  ///
  /// In en, this message translates to:
  /// **'Shows narrations with takhrij information using Dorar’s specialist mode.'**
  String get hadithSpecialistHelp;

  /// No description provided for @hadithSimilarExplanation.
  ///
  /// In en, this message translates to:
  /// **'Explanation of a similar hadith'**
  String get hadithSimilarExplanation;

  /// No description provided for @fortressExitFocus.
  ///
  /// In en, this message translates to:
  /// **'Exit reading'**
  String get fortressExitFocus;

  /// No description provided for @fortressCountProgress.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {target}'**
  String fortressCountProgress(int completed, int target);

  /// No description provided for @fortressStudyPaused.
  ///
  /// In en, this message translates to:
  /// **'Reading details · counting paused'**
  String get fortressStudyPaused;

  /// No description provided for @fortressReachedEnd.
  ///
  /// In en, this message translates to:
  /// **'Reached the end'**
  String get fortressReachedEnd;

  /// No description provided for @fortressChapterProgress.
  ///
  /// In en, this message translates to:
  /// **'{completed} of {total} adhkar completed'**
  String fortressChapterProgress(int completed, int total);

  /// No description provided for @fortressContinueUnfinished.
  ///
  /// In en, this message translates to:
  /// **'Continue unfinished'**
  String get fortressContinueUnfinished;

  /// No description provided for @fortressReadAgain.
  ///
  /// In en, this message translates to:
  /// **'Read again'**
  String get fortressReadAgain;

  /// No description provided for @fortressReturnChapter.
  ///
  /// In en, this message translates to:
  /// **'Return to chapter'**
  String get fortressReturnChapter;

  /// No description provided for @fortressUndoCount.
  ///
  /// In en, this message translates to:
  /// **'Undo last count'**
  String get fortressUndoCount;

  /// No description provided for @fortressExpandDetails.
  ///
  /// In en, this message translates to:
  /// **'Expand details'**
  String get fortressExpandDetails;

  /// No description provided for @fortressRestoreDetails.
  ///
  /// In en, this message translates to:
  /// **'Restore panel'**
  String get fortressRestoreDetails;

  /// No description provided for @fortressShareChapter.
  ///
  /// In en, this message translates to:
  /// **'Share chapter'**
  String get fortressShareChapter;

  /// No description provided for @fortressShareThisDhikr.
  ///
  /// In en, this message translates to:
  /// **'This dhikr'**
  String get fortressShareThisDhikr;

  /// No description provided for @fortressEntireChapter.
  ///
  /// In en, this message translates to:
  /// **'Entire chapter'**
  String get fortressEntireChapter;

  /// No description provided for @fortressReadingEdition.
  ///
  /// In en, this message translates to:
  /// **'Reading edition'**
  String get fortressReadingEdition;

  /// No description provided for @fortressStudyEdition.
  ///
  /// In en, this message translates to:
  /// **'Study edition'**
  String get fortressStudyEdition;

  /// No description provided for @fortressBooklet.
  ///
  /// In en, this message translates to:
  /// **'Chapter booklet'**
  String get fortressBooklet;

  /// No description provided for @fortressSavePages.
  ///
  /// In en, this message translates to:
  /// **'Save all pages'**
  String get fortressSavePages;

  /// No description provided for @fortressSavePdf.
  ///
  /// In en, this message translates to:
  /// **'Save PDF'**
  String get fortressSavePdf;

  /// No description provided for @fortressCopyText.
  ///
  /// In en, this message translates to:
  /// **'Copy complete text'**
  String get fortressCopyText;

  /// No description provided for @fortressExportSummary.
  ///
  /// In en, this message translates to:
  /// **'{pages} pages · {format}'**
  String fortressExportSummary(int pages, String format);

  /// No description provided for @fortressPreparingPdf.
  ///
  /// In en, this message translates to:
  /// **'Preparing PDF…'**
  String get fortressPreparingPdf;

  /// No description provided for @fortressExportTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get fortressExportTextSize;

  /// No description provided for @fortressPagePosition.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total}'**
  String fortressPagePosition(int page, int total);

  /// No description provided for @fortressContinued.
  ///
  /// In en, this message translates to:
  /// **'Continued'**
  String get fortressContinued;

  /// No description provided for @fortressExportCancelled.
  ///
  /// In en, this message translates to:
  /// **'Export cancelled'**
  String get fortressExportCancelled;

  /// No description provided for @fortressExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the booklet. Retry or remove unavailable details.'**
  String get fortressExportFailed;

  /// No description provided for @fortressExportReady.
  ///
  /// In en, this message translates to:
  /// **'Booklet saved'**
  String get fortressExportReady;

  /// No description provided for @fortressPdfVisualNote.
  ///
  /// In en, this message translates to:
  /// **'PDF preserves these pages as images. Use Copy complete text for text.'**
  String get fortressPdfVisualNote;

  /// No description provided for @fortressPreparingPages.
  ///
  /// In en, this message translates to:
  /// **'Preparing pages…'**
  String get fortressPreparingPages;

  /// No description provided for @fortressDragBooklet.
  ///
  /// In en, this message translates to:
  /// **'Drag all pages to another app'**
  String get fortressDragBooklet;

  /// No description provided for @fortressImages.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get fortressImages;

  /// No description provided for @fortressExportFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get fortressExportFormat;

  /// No description provided for @fortressExportScope.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get fortressExportScope;

  /// No description provided for @fortressExportEdition.
  ///
  /// In en, this message translates to:
  /// **'Edition'**
  String get fortressExportEdition;

  /// No description provided for @fortressFocusInputHint.
  ///
  /// In en, this message translates to:
  /// **'Click the counter or reading space · Space / Enter to count · ← / ↓ next · → / ↑ previous · Esc to exit'**
  String get fortressFocusInputHint;

  /// No description provided for @shortcutFortressUndoLabel.
  ///
  /// In en, this message translates to:
  /// **'Undo count'**
  String get shortcutFortressUndoLabel;

  /// No description provided for @shortcutFortressUndoDescription.
  ///
  /// In en, this message translates to:
  /// **'Undo the last repetition in focus reading'**
  String get shortcutFortressUndoDescription;

  /// No description provided for @fortressItemPosition.
  ///
  /// In en, this message translates to:
  /// **'Item {item} of {total}'**
  String fortressItemPosition(int item, int total);

  /// No description provided for @fortressItemIdentity.
  ///
  /// In en, this message translates to:
  /// **'Item {item}'**
  String fortressItemIdentity(int item);

  /// No description provided for @fortressExportDetailFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load {field} for item {item}. Retry, or deselect this field to omit it.'**
  String fortressExportDetailFailed(int item, String field);

  /// No description provided for @deviceTimezoneUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Device timezone could not be detected. Retry or choose a timezone manually.'**
  String get deviceTimezoneUnavailable;

  /// No description provided for @alertPositionPreview.
  ///
  /// In en, this message translates to:
  /// **'Alert preview'**
  String get alertPositionPreview;

  /// No description provided for @alertPositionPreviewDisabled.
  ///
  /// In en, this message translates to:
  /// **'Enable in-app alerts to use this position.'**
  String get alertPositionPreviewDisabled;

  /// No description provided for @hadithSavedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved hadith yet'**
  String get hadithSavedEmptyTitle;

  /// No description provided for @hadithSavedEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Use the bookmark button on a hadith to keep it here.'**
  String get hadithSavedEmptyHint;

  /// No description provided for @hadithBrowseAction.
  ///
  /// In en, this message translates to:
  /// **'Browse hadith'**
  String get hadithBrowseAction;

  /// No description provided for @hadithSearchEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Try another phrase or adjust your search filters.'**
  String get hadithSearchEmptyHint;

  /// No description provided for @hadithEditSearchAction.
  ///
  /// In en, this message translates to:
  /// **'Edit search'**
  String get hadithEditSearchAction;

  /// No description provided for @notificationsSummaryEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get notificationsSummaryEnabled;

  /// No description provided for @notificationsSummaryDisabled.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get notificationsSummaryDisabled;

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String durationHoursMinutes(String hours, String minutes);

  /// No description provided for @durationMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String durationMinutesShort(String minutes);

  /// No description provided for @durationIn.
  ///
  /// In en, this message translates to:
  /// **'in {duration}'**
  String durationIn(String duration);

  /// No description provided for @nextPrayerInline.
  ///
  /// In en, this message translates to:
  /// **'Next: {prayer}'**
  String nextPrayerInline(String prayer);

  /// No description provided for @listenToQuran.
  ///
  /// In en, this message translates to:
  /// **'Listen to the Quran'**
  String get listenToQuran;

  /// No description provided for @prayersLogged.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} logged'**
  String prayersLogged(String count, String total);

  /// No description provided for @clearPrayerStatus.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearPrayerStatus;

  /// No description provided for @switchToArabic.
  ///
  /// In en, this message translates to:
  /// **'Switch to Arabic'**
  String get switchToArabic;

  /// No description provided for @switchToEnglish.
  ///
  /// In en, this message translates to:
  /// **'Switch to English'**
  String get switchToEnglish;

  /// No description provided for @playerIdleTitle.
  ///
  /// In en, this message translates to:
  /// **'Listen while you read'**
  String get playerIdleTitle;

  /// No description provided for @playerIdleBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a reciter, then play a surah or any range of ayahs. The page follows along.'**
  String get playerIdleBody;

  /// No description provided for @hadithFilterAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get hadithFilterAny;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @quranRecitationOfflineAutoSaveHint.
  ///
  /// In en, this message translates to:
  /// **'Each surah you play stays on this computer for listening without internet.'**
  String get quranRecitationOfflineAutoSaveHint;

  /// No description provided for @quranRecitationOfflineStorage.
  ///
  /// In en, this message translates to:
  /// **'Saved on this computer'**
  String get quranRecitationOfflineStorage;

  /// No description provided for @stepDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get stepDecrease;

  /// No description provided for @stepIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get stepIncrease;

  /// No description provided for @trayNewVersion.
  ///
  /// In en, this message translates to:
  /// **'Get Tawaq {version}'**
  String trayNewVersion(String version);

  /// No description provided for @editionLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Tafsirs and translations'**
  String get editionLibraryTitle;

  /// No description provided for @editionMoreTafsirs.
  ///
  /// In en, this message translates to:
  /// **'More tafsirs'**
  String get editionMoreTafsirs;

  /// No description provided for @editionMoreTranslations.
  ///
  /// In en, this message translates to:
  /// **'More translations'**
  String get editionMoreTranslations;

  /// No description provided for @editionTafsirsTab.
  ///
  /// In en, this message translates to:
  /// **'Tafsirs'**
  String get editionTafsirsTab;

  /// No description provided for @editionTranslationsTab.
  ///
  /// In en, this message translates to:
  /// **'Translations'**
  String get editionTranslationsTab;

  /// No description provided for @editionSearchTafsirs.
  ///
  /// In en, this message translates to:
  /// **'Search by book or author'**
  String get editionSearchTafsirs;

  /// No description provided for @editionSearchTranslations.
  ///
  /// In en, this message translates to:
  /// **'Search by language or translator'**
  String get editionSearchTranslations;

  /// No description provided for @editionNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No book matches your search'**
  String get editionNoMatches;

  /// No description provided for @tafsirCategoryBrief.
  ///
  /// In en, this message translates to:
  /// **'Brief'**
  String get tafsirCategoryBrief;

  /// No description provided for @tafsirCategoryNarrated.
  ///
  /// In en, this message translates to:
  /// **'By narration'**
  String get tafsirCategoryNarrated;

  /// No description provided for @tafsirCategoryComprehensive.
  ///
  /// In en, this message translates to:
  /// **'Comprehensive'**
  String get tafsirCategoryComprehensive;

  /// No description provided for @tafsirCategorySciences.
  ///
  /// In en, this message translates to:
  /// **'Words, grammar and occasions of revelation'**
  String get tafsirCategorySciences;

  /// No description provided for @editionPublisherKingFahd.
  ///
  /// In en, this message translates to:
  /// **'King Fahd Quran Complex'**
  String get editionPublisherKingFahd;

  /// No description provided for @editionPublisherTafsirCenter.
  ///
  /// In en, this message translates to:
  /// **'Tafsir Center'**
  String get editionPublisherTafsirCenter;

  /// No description provided for @editionPublisherQuranpedia.
  ///
  /// In en, this message translates to:
  /// **'Quranpedia'**
  String get editionPublisherQuranpedia;

  /// No description provided for @editionVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String editionVersion(String version);

  /// No description provided for @editionAuthorDied.
  ///
  /// In en, this message translates to:
  /// **'{author} (d. {year} AH)'**
  String editionAuthorDied(String author, int year);

  /// No description provided for @editionDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get editionDownload;

  /// No description provided for @editionDownloadSize.
  ///
  /// In en, this message translates to:
  /// **'Download ({size})'**
  String editionDownloadSize(String size);

  /// No description provided for @editionDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading {percent}%'**
  String editionDownloading(int percent);

  /// No description provided for @editionPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get editionPreparing;

  /// No description provided for @editionUse.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get editionUse;

  /// No description provided for @editionInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get editionInUse;

  /// No description provided for @editionUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get editionUpdate;

  /// No description provided for @editionCheckUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get editionCheckUpdates;

  /// No description provided for @editionUpdatesFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Everything is up to date} =1{1 update available} other{{count} updates available}}'**
  String editionUpdatesFound(int count);

  /// No description provided for @editionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete download'**
  String get editionDelete;

  /// No description provided for @editionDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be deleted'**
  String get editionDeleteFailed;

  /// No description provided for @editionDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {name} from this computer? You can download it again.'**
  String editionDeleteConfirm(String name);

  /// No description provided for @editionDeleteUpdateConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete the downloaded update of {name}? The version that came with the app will be used.'**
  String editionDeleteUpdateConfirm(String name);

  /// No description provided for @editionNotDownloaded.
  ///
  /// In en, this message translates to:
  /// **'{name} is not on this computer yet. Download it once and read it without internet.'**
  String editionNotDownloaded(String name);

  /// No description provided for @editionFailedOffline.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the publisher. Check your internet connection and try again.'**
  String get editionFailedOffline;

  /// No description provided for @editionFailedUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The publisher\'s site did not provide the file. Try again later.'**
  String get editionFailedUnavailable;

  /// No description provided for @editionFailedWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'The publisher no longer offers this book.'**
  String get editionFailedWithdrawn;

  /// No description provided for @editionFailedDamaged.
  ///
  /// In en, this message translates to:
  /// **'The file arrived damaged, so it was not installed. Try again.'**
  String get editionFailedDamaged;

  /// No description provided for @editionFailedStorage.
  ///
  /// In en, this message translates to:
  /// **'The file could not be saved. Check that the disk has free space.'**
  String get editionFailedStorage;

  /// No description provided for @editionWithdrawnNote.
  ///
  /// In en, this message translates to:
  /// **'The publisher has taken this book down. Please delete your copy.'**
  String get editionWithdrawnNote;

  /// No description provided for @tafsirCoversAyat.
  ///
  /// In en, this message translates to:
  /// **'Ayat {first} to {last}'**
  String tafsirCoversAyat(int first, int last);

  /// No description provided for @tafsirPrintedPlace.
  ///
  /// In en, this message translates to:
  /// **'Vol. {volume}, p. {page}'**
  String tafsirPrintedPlace(int volume, int page);

  /// No description provided for @tafsirPrintedPage.
  ///
  /// In en, this message translates to:
  /// **'p. {page}'**
  String tafsirPrintedPage(int page);

  /// No description provided for @tafsirFootnotes.
  ///
  /// In en, this message translates to:
  /// **'Footnotes'**
  String get tafsirFootnotes;

  /// No description provided for @tafsirContinueReading.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get tafsirContinueReading;

  /// No description provided for @tafsirOpenReader.
  ///
  /// In en, this message translates to:
  /// **'Open in full view'**
  String get tafsirOpenReader;

  /// No description provided for @tafsirCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare with another tafsir'**
  String get tafsirCompare;

  /// No description provided for @tafsirCompareClose.
  ///
  /// In en, this message translates to:
  /// **'Close comparison'**
  String get tafsirCompareClose;

  /// No description provided for @prayerCalendarOpen.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get prayerCalendarOpen;

  /// No description provided for @prayerCalendarTitle.
  ///
  /// In en, this message translates to:
  /// **'Prayer times calendar'**
  String get prayerCalendarTitle;

  /// No description provided for @prayerCalendarByGregorian.
  ///
  /// In en, this message translates to:
  /// **'Gregorian months'**
  String get prayerCalendarByGregorian;

  /// No description provided for @prayerCalendarByHijri.
  ///
  /// In en, this message translates to:
  /// **'Hijri months'**
  String get prayerCalendarByHijri;

  /// No description provided for @prayerCalendarPagingLabel.
  ///
  /// In en, this message translates to:
  /// **'Turn pages by'**
  String get prayerCalendarPagingLabel;

  /// No description provided for @prayerCalendarPreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get prayerCalendarPreviousMonth;

  /// No description provided for @prayerCalendarNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get prayerCalendarNextMonth;

  /// No description provided for @prayerCalendarToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get prayerCalendarToday;

  /// No description provided for @prayerCalendarChooseMonth.
  ///
  /// In en, this message translates to:
  /// **'Choose month and year'**
  String get prayerCalendarChooseMonth;

  /// No description provided for @prayerCalendarYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get prayerCalendarYear;

  /// No description provided for @prayerCalendarPreviousYear.
  ///
  /// In en, this message translates to:
  /// **'Previous year'**
  String get prayerCalendarPreviousYear;

  /// No description provided for @prayerCalendarNextYear.
  ///
  /// In en, this message translates to:
  /// **'Next year'**
  String get prayerCalendarNextYear;

  /// No description provided for @prayerCalendarYearRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a year from {first} to {last}.'**
  String prayerCalendarYearRange(String first, String last);

  /// No description provided for @prayerCalendarGregorianDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get prayerCalendarGregorianDate;

  /// No description provided for @prayerCalendarHijriDate.
  ///
  /// In en, this message translates to:
  /// **'Hijri'**
  String get prayerCalendarHijriDate;

  /// No description provided for @prayerCalendarHijriYear.
  ///
  /// In en, this message translates to:
  /// **'{year} AH'**
  String prayerCalendarHijriYear(String year);

  /// No description provided for @prayerCalendarWeekday.
  ///
  /// In en, this message translates to:
  /// **'Weekday'**
  String get prayerCalendarWeekday;

  /// No description provided for @prayerCalendarNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get prayerCalendarNotes;

  /// No description provided for @prayerCalendarFastLength.
  ///
  /// In en, this message translates to:
  /// **'Length of the fast'**
  String get prayerCalendarFastLength;

  /// No description provided for @prayerCalendarFastLengthHint.
  ///
  /// In en, this message translates to:
  /// **'From Fajr to Maghrib'**
  String get prayerCalendarFastLengthHint;

  /// No description provided for @prayerCalendarHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String prayerCalendarHours(String hours);

  /// No description provided for @prayerCalendarHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String prayerCalendarHoursMinutes(String hours, String minutes);

  /// No description provided for @prayerCalendarHoursMinutesSpoken.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{1 hour} other{{hours} hours}} {minutes, plural, =0{} =1{1 minute} other{{minutes} minutes}}'**
  String prayerCalendarHoursMinutesSpoken(int hours, int minutes);

  /// No description provided for @prayerCalendarNightSection.
  ///
  /// In en, this message translates to:
  /// **'The night that follows'**
  String get prayerCalendarNightSection;

  /// No description provided for @prayerCalendarMiddleOfNight.
  ///
  /// In en, this message translates to:
  /// **'Middle of the night'**
  String get prayerCalendarMiddleOfNight;

  /// No description provided for @prayerCalendarLastThird.
  ///
  /// In en, this message translates to:
  /// **'Last third begins'**
  String get prayerCalendarLastThird;

  /// No description provided for @prayerCalendarIqamahAt.
  ///
  /// In en, this message translates to:
  /// **'Iqamah {time}'**
  String prayerCalendarIqamahAt(String time);

  /// No description provided for @prayerCalendarEstimated.
  ///
  /// In en, this message translates to:
  /// **'Estimated'**
  String get prayerCalendarEstimated;

  /// No description provided for @prayerCalendarEstimatedHint.
  ///
  /// In en, this message translates to:
  /// **'≈ marks an estimated time. At this latitude the sun does not reach the angle the calculation method needs on that day.'**
  String get prayerCalendarEstimatedHint;

  /// No description provided for @prayerCalendarNoTimes.
  ///
  /// In en, this message translates to:
  /// **'No times for this day'**
  String get prayerCalendarNoTimes;

  /// No description provided for @prayerCalendarNoTimesHint.
  ///
  /// In en, this message translates to:
  /// **'At this latitude the sun gives no usable sunrise or sunset around this day. Follow your local mosque.'**
  String get prayerCalendarNoTimesHint;

  /// No description provided for @prayerNoLiveTimes.
  ///
  /// In en, this message translates to:
  /// **'Live times are paused today'**
  String get prayerNoLiveTimes;

  /// No description provided for @prayerNoLiveTimesHint.
  ///
  /// In en, this message translates to:
  /// **'The sun gave no usable times last night, so Tawaq cannot follow this day or sound the adhan. Today\'s times are in the calendar.'**
  String get prayerNoLiveTimesHint;

  /// No description provided for @prayerCalendarHijriSource.
  ///
  /// In en, this message translates to:
  /// **'Hijri dates follow the Umm al-Qura calendar.'**
  String get prayerCalendarHijriSource;

  /// No description provided for @prayerCalendarHijriSourceAdjusted.
  ///
  /// In en, this message translates to:
  /// **'Hijri dates follow the Umm al-Qura calendar, set {days}.'**
  String prayerCalendarHijriSourceAdjusted(String days);

  /// No description provided for @prayerCalendarLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the prayer times calendar'**
  String get prayerCalendarLoading;

  /// No description provided for @prayerCalendarLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not work out the prayer times for this month.'**
  String get prayerCalendarLoadFailed;

  /// No description provided for @prayerCalendarExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get prayerCalendarExport;

  /// No description provided for @prayerCalendarCopyText.
  ///
  /// In en, this message translates to:
  /// **'Copy as text'**
  String get prayerCalendarCopyText;

  /// No description provided for @prayerCalendarExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Spreadsheet (CSV)'**
  String get prayerCalendarExportCsv;

  /// No description provided for @prayerCalendarExportIcs.
  ///
  /// In en, this message translates to:
  /// **'Calendar file (ICS)'**
  String get prayerCalendarExportIcs;

  /// No description provided for @prayerCalendarExportPdf.
  ///
  /// In en, this message translates to:
  /// **'Printable page (PDF)'**
  String get prayerCalendarExportPdf;

  /// No description provided for @prayerCalendarCopied.
  ///
  /// In en, this message translates to:
  /// **'Month copied'**
  String get prayerCalendarCopied;

  /// No description provided for @prayerCalendarCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy the month. Try again.'**
  String get prayerCalendarCopyFailed;

  /// No description provided for @prayerCalendarSaved.
  ///
  /// In en, this message translates to:
  /// **'Calendar saved'**
  String get prayerCalendarSaved;

  /// No description provided for @prayerCalendarExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the file. Try again.'**
  String get prayerCalendarExportFailed;

  /// No description provided for @prayerCalendarOccasionRamadan.
  ///
  /// In en, this message translates to:
  /// **'Ramadan'**
  String get prayerCalendarOccasionRamadan;

  /// No description provided for @prayerCalendarOccasionEidAlFitr.
  ///
  /// In en, this message translates to:
  /// **'Eid al-Fitr'**
  String get prayerCalendarOccasionEidAlFitr;

  /// No description provided for @prayerCalendarOccasionTasua.
  ///
  /// In en, this message translates to:
  /// **'9 Muharram (Tasua)'**
  String get prayerCalendarOccasionTasua;

  /// No description provided for @prayerCalendarOccasionAshura.
  ///
  /// In en, this message translates to:
  /// **'Ashura'**
  String get prayerCalendarOccasionAshura;

  /// No description provided for @prayerCalendarOccasionArafah.
  ///
  /// In en, this message translates to:
  /// **'Day of Arafah'**
  String get prayerCalendarOccasionArafah;

  /// No description provided for @prayerCalendarOccasionEidAlAdha.
  ///
  /// In en, this message translates to:
  /// **'Eid al-Adha'**
  String get prayerCalendarOccasionEidAlAdha;

  /// No description provided for @prayerCalendarOccasionTashriq.
  ///
  /// In en, this message translates to:
  /// **'Day of Tashriq'**
  String get prayerCalendarOccasionTashriq;

  /// No description provided for @prayerCalendarOccasionWhiteDays.
  ///
  /// In en, this message translates to:
  /// **'White day'**
  String get prayerCalendarOccasionWhiteDays;

  /// No description provided for @hijriAdjustmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Hijri date adjustment'**
  String get hijriAdjustmentTitle;

  /// No description provided for @hijriAdjustmentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The app follows the Umm al-Qura calendar. Move the date if your local moon sighting differs.'**
  String get hijriAdjustmentSubtitle;

  /// No description provided for @hijriAdjustmentValue.
  ///
  /// In en, this message translates to:
  /// **'{value, select, minus2{2 days behind} minus1{1 day behind} plus1{1 day ahead} plus2{2 days ahead} other{No change}}'**
  String hijriAdjustmentValue(String value);

  /// No description provided for @hijriAdjustmentToday.
  ///
  /// In en, this message translates to:
  /// **'Today: {date}'**
  String hijriAdjustmentToday(String date);

  /// No description provided for @hijriAdjustmentDecrease.
  ///
  /// In en, this message translates to:
  /// **'Move the Hijri date back one day'**
  String get hijriAdjustmentDecrease;

  /// No description provided for @hijriAdjustmentIncrease.
  ///
  /// In en, this message translates to:
  /// **'Move the Hijri date forward one day'**
  String get hijriAdjustmentIncrease;

  /// No description provided for @hijriAdjustmentIshaNote.
  ///
  /// In en, this message translates to:
  /// **'With the Umm al-Qura method, the later Ramadan Isha follows this date too.'**
  String get hijriAdjustmentIshaNote;

  /// No description provided for @qiblaOpen.
  ///
  /// In en, this message translates to:
  /// **'Qibla'**
  String get qiblaOpen;

  /// No description provided for @qiblaTitle.
  ///
  /// In en, this message translates to:
  /// **'Qibla direction'**
  String get qiblaTitle;

  /// No description provided for @qiblaDegrees.
  ///
  /// In en, this message translates to:
  /// **'{degrees}°'**
  String qiblaDegrees(String degrees);

  /// No description provided for @qiblaFromTrueNorth.
  ///
  /// In en, this message translates to:
  /// **'clockwise from true north'**
  String get qiblaFromTrueNorth;

  /// No description provided for @qiblaDistance.
  ///
  /// In en, this message translates to:
  /// **'{distance} km to the Kaaba'**
  String qiblaDistance(String distance);

  /// No description provided for @qiblaTrueNorthTitle.
  ///
  /// In en, this message translates to:
  /// **'This is not a magnetic compass'**
  String get qiblaTrueNorthTitle;

  /// No description provided for @qiblaTrueNorthNote.
  ///
  /// In en, this message translates to:
  /// **'The bearing is measured from true north, the direction of the North Pole on a map. A magnetic compass points to magnetic north, which can differ by several degrees where you are.'**
  String get qiblaTrueNorthNote;

  /// No description provided for @qiblaSunTitle.
  ///
  /// In en, this message translates to:
  /// **'Find it with the sun today'**
  String get qiblaSunTitle;

  /// No description provided for @qiblaSunTowards.
  ///
  /// In en, this message translates to:
  /// **'The sun is in the direction of the Qibla. Face the sun.'**
  String get qiblaSunTowards;

  /// No description provided for @qiblaSunOpposite.
  ///
  /// In en, this message translates to:
  /// **'The sun is directly opposite the Qibla. Turn your back to it and your shadow points to the Qibla.'**
  String get qiblaSunOpposite;

  /// No description provided for @qiblaSunNone.
  ///
  /// In en, this message translates to:
  /// **'The sun does not line up with the Qibla in daylight today.'**
  String get qiblaSunNone;

  /// No description provided for @qiblaSunSafety.
  ///
  /// In en, this message translates to:
  /// **'Never look straight at the sun. Use the shadow of an upright object.'**
  String get qiblaSunSafety;

  /// No description provided for @qiblaAtKaaba.
  ///
  /// In en, this message translates to:
  /// **'You are at the Kaaba'**
  String get qiblaAtKaaba;

  /// No description provided for @qiblaAtKaabaHint.
  ///
  /// In en, this message translates to:
  /// **'Your saved location is too close to the Kaaba for a bearing to help.'**
  String get qiblaAtKaabaHint;

  /// No description provided for @qiblaDialLabel.
  ///
  /// In en, this message translates to:
  /// **'Qibla dial. North is at the top. The Qibla is {degrees} degrees, {direction}.'**
  String qiblaDialLabel(String degrees, String direction);

  /// No description provided for @qiblaNorth.
  ///
  /// In en, this message translates to:
  /// **'north'**
  String get qiblaNorth;

  /// No description provided for @qiblaNorthEast.
  ///
  /// In en, this message translates to:
  /// **'north-east'**
  String get qiblaNorthEast;

  /// No description provided for @qiblaEast.
  ///
  /// In en, this message translates to:
  /// **'east'**
  String get qiblaEast;

  /// No description provided for @qiblaSouthEast.
  ///
  /// In en, this message translates to:
  /// **'south-east'**
  String get qiblaSouthEast;

  /// No description provided for @qiblaSouth.
  ///
  /// In en, this message translates to:
  /// **'south'**
  String get qiblaSouth;

  /// No description provided for @qiblaSouthWest.
  ///
  /// In en, this message translates to:
  /// **'south-west'**
  String get qiblaSouthWest;

  /// No description provided for @qiblaWest.
  ///
  /// In en, this message translates to:
  /// **'west'**
  String get qiblaWest;

  /// No description provided for @qiblaNorthWest.
  ///
  /// In en, this message translates to:
  /// **'north-west'**
  String get qiblaNorthWest;

  /// No description provided for @qiblaNorthShort.
  ///
  /// In en, this message translates to:
  /// **'N'**
  String get qiblaNorthShort;

  /// No description provided for @qiblaEastShort.
  ///
  /// In en, this message translates to:
  /// **'E'**
  String get qiblaEastShort;

  /// No description provided for @qiblaSouthShort.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get qiblaSouthShort;

  /// No description provided for @qiblaWestShort.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get qiblaWestShort;

  /// No description provided for @editionOnThisComputer.
  ///
  /// In en, this message translates to:
  /// **'On this computer'**
  String get editionOnThisComputer;

  /// No description provided for @hadithBukhari.
  ///
  /// In en, this message translates to:
  /// **'Sahih al-Bukhari {number}'**
  String hadithBukhari(String number);

  /// No description provided for @hadithMuslim.
  ///
  /// In en, this message translates to:
  /// **'Sahih Muslim {number}'**
  String hadithMuslim(String number);

  /// No description provided for @hadithAbuDawud.
  ///
  /// In en, this message translates to:
  /// **'Sunan Abi Dawud {number}, graded sahih by al-Albani'**
  String hadithAbuDawud(String number);

  /// No description provided for @quranBookmarkLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks and khatmah'**
  String get quranBookmarkLibraryTitle;

  /// No description provided for @quranBookmarkTab.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get quranBookmarkTab;

  /// No description provided for @quranBookmarkAdd.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get quranBookmarkAdd;

  /// No description provided for @quranBookmarkRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get quranBookmarkRemove;

  /// No description provided for @quranBookmarkPageAdd.
  ///
  /// In en, this message translates to:
  /// **'Bookmark this page'**
  String get quranBookmarkPageAdd;

  /// No description provided for @quranBookmarkPageRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove this page\'s bookmark'**
  String get quranBookmarkPageRemove;

  /// No description provided for @quranBookmarkPageHasAyat.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 bookmarked ayah on this page} other{{count} bookmarked ayat on this page}}'**
  String quranBookmarkPageHasAyat(int count);

  /// No description provided for @quranBookmarkAdded.
  ///
  /// In en, this message translates to:
  /// **'Bookmarked: {place}'**
  String quranBookmarkAdded(String place);

  /// No description provided for @quranBookmarkRemoved.
  ///
  /// In en, this message translates to:
  /// **'Bookmark removed: {place}'**
  String quranBookmarkRemoved(String place);

  /// No description provided for @quranBookmarkUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get quranBookmarkUndo;

  /// No description provided for @quranBookmarkEdit.
  ///
  /// In en, this message translates to:
  /// **'Label and color'**
  String get quranBookmarkEdit;

  /// No description provided for @quranBookmarkLabelField.
  ///
  /// In en, this message translates to:
  /// **'Label (optional)'**
  String get quranBookmarkLabelField;

  /// No description provided for @quranBookmarkLabelHint.
  ///
  /// In en, this message translates to:
  /// **'For example: my memorization'**
  String get quranBookmarkLabelHint;

  /// No description provided for @quranBookmarkColorField.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get quranBookmarkColorField;

  /// No description provided for @quranBookmarkColorAccent.
  ///
  /// In en, this message translates to:
  /// **'Theme color'**
  String get quranBookmarkColorAccent;

  /// No description provided for @quranBookmarkColorGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get quranBookmarkColorGreen;

  /// No description provided for @quranBookmarkColorBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get quranBookmarkColorBlue;

  /// No description provided for @quranBookmarkColorRose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get quranBookmarkColorRose;

  /// No description provided for @quranBookmarkOrderMushaf.
  ///
  /// In en, this message translates to:
  /// **'Mushaf order'**
  String get quranBookmarkOrderMushaf;

  /// No description provided for @quranBookmarkOrderNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get quranBookmarkOrderNewest;

  /// No description provided for @quranBookmarkCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 bookmark} other{{count} bookmarks}}'**
  String quranBookmarkCount(int count);

  /// No description provided for @quranBookmarkEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet'**
  String get quranBookmarkEmptyTitle;

  /// No description provided for @quranBookmarkEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Select an ayah and press {shortcut} to bookmark it. With no ayah selected, {shortcut} bookmarks the page.'**
  String quranBookmarkEmptyHint(String shortcut);

  /// No description provided for @quranBookmarkOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get quranBookmarkOpen;

  /// No description provided for @quranBookmarkLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Your bookmarks could not be loaded.'**
  String get quranBookmarkLoadFailed;

  /// No description provided for @quranBookmarkSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The bookmark could not be saved. Nothing changed.'**
  String get quranBookmarkSaveFailed;

  /// No description provided for @quranBookmarkOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'This place could not be opened.'**
  String get quranBookmarkOpenFailed;

  /// No description provided for @quranBookmarkShortcutLabel.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get quranBookmarkShortcutLabel;

  /// No description provided for @quranBookmarkShortcutDescription.
  ///
  /// In en, this message translates to:
  /// **'Bookmark the selected ayah, or the page when no ayah is selected'**
  String get quranBookmarkShortcutDescription;

  /// No description provided for @quranBookmarkLibraryShortcutLabel.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks and khatmah'**
  String get quranBookmarkLibraryShortcutLabel;

  /// No description provided for @quranBookmarkLibraryShortcutDescription.
  ///
  /// In en, this message translates to:
  /// **'Open your bookmarks and khatmah plan'**
  String get quranBookmarkLibraryShortcutDescription;

  /// No description provided for @khatmahTab.
  ///
  /// In en, this message translates to:
  /// **'Khatmah'**
  String get khatmahTab;

  /// No description provided for @khatmahSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan a khatmah'**
  String get khatmahSetupTitle;

  /// No description provided for @khatmahSetupHint.
  ///
  /// In en, this message translates to:
  /// **'Choose where to start and how much to read. Opening a page never counts as reading it. You confirm each portion.'**
  String get khatmahSetupHint;

  /// No description provided for @khatmahStartFrom.
  ///
  /// In en, this message translates to:
  /// **'Start from'**
  String get khatmahStartFrom;

  /// No description provided for @khatmahStartBeginning.
  ///
  /// In en, this message translates to:
  /// **'Beginning'**
  String get khatmahStartBeginning;

  /// No description provided for @khatmahStartJuz.
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get khatmahStartJuz;

  /// No description provided for @khatmahStartSurah.
  ///
  /// In en, this message translates to:
  /// **'Surah'**
  String get khatmahStartSurah;

  /// No description provided for @khatmahStartCurrentPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String khatmahStartCurrentPage(int page);

  /// No description provided for @khatmahPace.
  ///
  /// In en, this message translates to:
  /// **'Pace'**
  String get khatmahPace;

  /// No description provided for @khatmahPaceDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day} other{{count} days}}'**
  String khatmahPaceDays(int count);

  /// No description provided for @khatmahPaceJuz.
  ///
  /// In en, this message translates to:
  /// **'A juz a day'**
  String get khatmahPaceJuz;

  /// No description provided for @khatmahPaceCustomDays.
  ///
  /// In en, this message translates to:
  /// **'Other length'**
  String get khatmahPaceCustomDays;

  /// No description provided for @khatmahPaceCustomPages.
  ///
  /// In en, this message translates to:
  /// **'Pages a day'**
  String get khatmahPaceCustomPages;

  /// No description provided for @khatmahDaysField.
  ///
  /// In en, this message translates to:
  /// **'Days to finish'**
  String get khatmahDaysField;

  /// No description provided for @khatmahPagesField.
  ///
  /// In en, this message translates to:
  /// **'Pages a day'**
  String get khatmahPagesField;

  /// No description provided for @khatmahFewer.
  ///
  /// In en, this message translates to:
  /// **'Fewer'**
  String get khatmahFewer;

  /// No description provided for @khatmahMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get khatmahMore;

  /// No description provided for @khatmahPageRange.
  ///
  /// In en, this message translates to:
  /// **'Pages {from} to {to}'**
  String khatmahPageRange(int from, int to);

  /// No description provided for @khatmahSinglePage.
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String khatmahSinglePage(int page);

  /// No description provided for @khatmahSurahRange.
  ///
  /// In en, this message translates to:
  /// **'{first} to {last}'**
  String khatmahSurahRange(String first, String last);

  /// No description provided for @khatmahSummaryDaily.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 page a day} other{{count} pages a day}}'**
  String khatmahSummaryDaily(int count);

  /// No description provided for @khatmahSummaryDailyRange.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to} pages a day'**
  String khatmahSummaryDailyRange(int from, int to);

  /// No description provided for @khatmahSummaryFinish.
  ///
  /// In en, this message translates to:
  /// **'{days}, finishing {date}'**
  String khatmahSummaryFinish(String days, String date);

  /// No description provided for @khatmahStart.
  ///
  /// In en, this message translates to:
  /// **'Start khatmah'**
  String get khatmahStart;

  /// No description provided for @khatmahToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s portion'**
  String get khatmahToday;

  /// No description provided for @khatmahTodayDone.
  ///
  /// In en, this message translates to:
  /// **'Today\'s portion is read'**
  String get khatmahTodayDone;

  /// No description provided for @khatmahNothingDue.
  ///
  /// In en, this message translates to:
  /// **'Nothing is due today'**
  String get khatmahNothingDue;

  /// No description provided for @khatmahNextPortion.
  ///
  /// In en, this message translates to:
  /// **'Next: {pages}'**
  String khatmahNextPortion(String pages);

  /// No description provided for @khatmahMarkToday.
  ///
  /// In en, this message translates to:
  /// **'Mark today\'s portion read'**
  String get khatmahMarkToday;

  /// No description provided for @khatmahMarkNext.
  ///
  /// In en, this message translates to:
  /// **'Mark the next portion read'**
  String get khatmahMarkNext;

  /// No description provided for @khatmahMarkThroughPage.
  ///
  /// In en, this message translates to:
  /// **'I read through page {page}'**
  String khatmahMarkThroughPage(int page);

  /// No description provided for @khatmahOpenPage.
  ///
  /// In en, this message translates to:
  /// **'Open page {page}'**
  String khatmahOpenPage(int page);

  /// No description provided for @khatmahUndoMark.
  ///
  /// In en, this message translates to:
  /// **'Undo last mark'**
  String get khatmahUndoMark;

  /// No description provided for @khatmahProgress.
  ///
  /// In en, this message translates to:
  /// **'{read} of {total} pages read'**
  String khatmahProgress(int read, int total);

  /// No description provided for @khatmahDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 day left} other{{count} days left}}'**
  String khatmahDaysLeft(int count);

  /// No description provided for @khatmahFinishDate.
  ///
  /// In en, this message translates to:
  /// **'Finish date'**
  String get khatmahFinishDate;

  /// No description provided for @khatmahStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get khatmahStatus;

  /// No description provided for @khatmahTimeLeft.
  ///
  /// In en, this message translates to:
  /// **'Time left'**
  String get khatmahTimeLeft;

  /// No description provided for @khatmahOnTrack.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get khatmahOnTrack;

  /// No description provided for @khatmahBehind.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 page behind} other{{count} pages behind}}'**
  String khatmahBehind(int count);

  /// No description provided for @khatmahAhead.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 page ahead} other{{count} pages ahead}}'**
  String khatmahAhead(int count);

  /// No description provided for @khatmahDatePassed.
  ///
  /// In en, this message translates to:
  /// **'The first finish date has passed. You now read one planned portion a day until the end.'**
  String get khatmahDatePassed;

  /// No description provided for @khatmahMissedTitle.
  ///
  /// In en, this message translates to:
  /// **'If you miss a day'**
  String get khatmahMissedTitle;

  /// No description provided for @khatmahKeepDate.
  ///
  /// In en, this message translates to:
  /// **'Keep the finish date'**
  String get khatmahKeepDate;

  /// No description provided for @khatmahKeepDateHint.
  ///
  /// In en, this message translates to:
  /// **'Unread pages are spread over the days left.'**
  String get khatmahKeepDateHint;

  /// No description provided for @khatmahKeepPortion.
  ///
  /// In en, this message translates to:
  /// **'Keep the daily portion'**
  String get khatmahKeepPortion;

  /// No description provided for @khatmahKeepPortionHint.
  ///
  /// In en, this message translates to:
  /// **'The finish date moves later.'**
  String get khatmahKeepPortionHint;

  /// No description provided for @khatmahRestart.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get khatmahRestart;

  /// No description provided for @khatmahRestartTitle.
  ///
  /// In en, this message translates to:
  /// **'Start this khatmah again?'**
  String get khatmahRestartTitle;

  /// No description provided for @khatmahRestartBody.
  ///
  /// In en, this message translates to:
  /// **'The plan starts today from page {page}. Your progress so far is cleared.'**
  String khatmahRestartBody(int page);

  /// No description provided for @khatmahRestarted.
  ///
  /// In en, this message translates to:
  /// **'The khatmah starts again today'**
  String get khatmahRestarted;

  /// No description provided for @khatmahDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete plan'**
  String get khatmahDelete;

  /// No description provided for @khatmahDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this plan?'**
  String get khatmahDeleteTitle;

  /// No description provided for @khatmahDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The plan and its progress are removed. Finished khatmahs stay.'**
  String get khatmahDeleteBody;

  /// No description provided for @khatmahDeleted.
  ///
  /// In en, this message translates to:
  /// **'Khatmah plan deleted'**
  String get khatmahDeleted;

  /// No description provided for @khatmahAllRead.
  ///
  /// In en, this message translates to:
  /// **'Every page of this plan is read'**
  String get khatmahAllRead;

  /// No description provided for @khatmahAllReadHint.
  ///
  /// In en, this message translates to:
  /// **'Finish it to keep it in your list and start another.'**
  String get khatmahAllReadHint;

  /// No description provided for @khatmahFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish khatmah'**
  String get khatmahFinish;

  /// No description provided for @khatmahFinished.
  ///
  /// In en, this message translates to:
  /// **'Khatmah finished and saved'**
  String get khatmahFinished;

  /// No description provided for @khatmahCompletedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 finished khatmah} other{{count} finished khatmahs}}'**
  String khatmahCompletedCount(int count);

  /// No description provided for @khatmahCompletedOn.
  ///
  /// In en, this message translates to:
  /// **'Finished {date}'**
  String khatmahCompletedOn(String date);

  /// No description provided for @khatmahRemoveCompleted.
  ///
  /// In en, this message translates to:
  /// **'Remove from the list'**
  String get khatmahRemoveCompleted;

  /// No description provided for @khatmahRemoved.
  ///
  /// In en, this message translates to:
  /// **'Khatmah removed'**
  String get khatmahRemoved;

  /// No description provided for @khatmahLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Your khatmah could not be loaded.'**
  String get khatmahLoadFailed;

  /// No description provided for @khatmahSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'This change could not be saved. Nothing changed.'**
  String get khatmahSaveFailed;

  /// No description provided for @backupTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupTabTitle;

  /// No description provided for @backupSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup and restore'**
  String get backupSectionTitle;

  /// No description provided for @backupSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Keep a copy of your own data in one file, or move it to another computer.'**
  String get backupSectionSubtitle;

  /// No description provided for @backupPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'The file holds your location and personal notes'**
  String get backupPrivacyTitle;

  /// No description provided for @backupPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'It is not encrypted. Anyone who opens it can read them.'**
  String get backupPrivacyBody;

  /// No description provided for @backupIncludes.
  ///
  /// In en, this message translates to:
  /// **'In the file'**
  String get backupIncludes;

  /// No description provided for @backupExcludes.
  ///
  /// In en, this message translates to:
  /// **'Not in the file: downloaded recitations, recent hadith searches, and the setting to open at login.'**
  String get backupExcludes;

  /// No description provided for @backupCreate.
  ///
  /// In en, this message translates to:
  /// **'Save a backup'**
  String get backupCreate;

  /// No description provided for @backupCreating.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get backupCreating;

  /// No description provided for @backupRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from a file'**
  String get backupRestore;

  /// No description provided for @backupFileType.
  ///
  /// In en, this message translates to:
  /// **'Tawaq backup'**
  String get backupFileType;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupSaved;

  /// No description provided for @backupSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be saved. Choose another place and try again.'**
  String get backupSaveFailed;

  /// No description provided for @backupPickerFailed.
  ///
  /// In en, this message translates to:
  /// **'The file window could not be opened.'**
  String get backupPickerFailed;

  /// No description provided for @backupSafetyCopies.
  ///
  /// In en, this message translates to:
  /// **'Open safety copies'**
  String get backupSafetyCopies;

  /// No description provided for @backupReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get backupReviewTitle;

  /// No description provided for @backupMadeOn.
  ///
  /// In en, this message translates to:
  /// **'Made on {date} by Tawaq {version}'**
  String backupMadeOn(String date, String version);

  /// No description provided for @backupSectionSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings and location'**
  String get backupSectionSettings;

  /// No description provided for @backupSectionPrayerHistory.
  ///
  /// In en, this message translates to:
  /// **'Prayer history'**
  String get backupSectionPrayerHistory;

  /// No description provided for @backupSectionQuranNotes.
  ///
  /// In en, this message translates to:
  /// **'Quran reflections'**
  String get backupSectionQuranNotes;

  /// No description provided for @backupSectionQuranBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Quran bookmarks'**
  String get backupSectionQuranBookmarks;

  /// No description provided for @backupSectionKhatmahs.
  ///
  /// In en, this message translates to:
  /// **'Khatmah plans'**
  String get backupSectionKhatmahs;

  /// No description provided for @backupSectionHadithFavorites.
  ///
  /// In en, this message translates to:
  /// **'Saved hadiths'**
  String get backupSectionHadithFavorites;

  /// No description provided for @backupSectionFortressFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorite Fortress chapters'**
  String get backupSectionFortressFavorites;

  /// No description provided for @backupMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get backupMerge;

  /// No description provided for @backupMergeHint.
  ///
  /// In en, this message translates to:
  /// **'Adds what this computer is missing. Nothing here is removed. Settings and an active khatmah here stay as they are.'**
  String get backupMergeHint;

  /// No description provided for @backupReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get backupReplace;

  /// No description provided for @backupReplaceHint.
  ///
  /// In en, this message translates to:
  /// **'Makes this computer match the file. Anything that is not in the file is removed.'**
  String get backupReplaceHint;

  /// No description provided for @backupColumnFile.
  ///
  /// In en, this message translates to:
  /// **'In the file'**
  String get backupColumnFile;

  /// No description provided for @backupColumnHere.
  ///
  /// In en, this message translates to:
  /// **'Here now'**
  String get backupColumnHere;

  /// No description provided for @backupColumnAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get backupColumnAfter;

  /// No description provided for @backupSettingsKept.
  ///
  /// In en, this message translates to:
  /// **'Kept'**
  String get backupSettingsKept;

  /// No description provided for @backupSettingsReplaced.
  ///
  /// In en, this message translates to:
  /// **'Replaced'**
  String get backupSettingsReplaced;

  /// No description provided for @backupSafetyNote.
  ///
  /// In en, this message translates to:
  /// **'A safety copy of this computer\'s data is saved first.'**
  String get backupSafetyNote;

  /// No description provided for @backupApplyMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge backup'**
  String get backupApplyMerge;

  /// No description provided for @backupApplyReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace my data'**
  String get backupApplyReplace;

  /// No description provided for @backupApplying.
  ///
  /// In en, this message translates to:
  /// **'Restoring. Keep Tawaq open.'**
  String get backupApplying;

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Your data is restored'**
  String get backupRestored;

  /// No description provided for @backupRestoredHint.
  ///
  /// In en, this message translates to:
  /// **'The data from before is in your safety copies.'**
  String get backupRestoredHint;

  /// No description provided for @backupProblemTitle.
  ///
  /// In en, this message translates to:
  /// **'This file was not restored'**
  String get backupProblemTitle;

  /// No description provided for @backupProblemForeign.
  ///
  /// In en, this message translates to:
  /// **'This is not a Tawaq backup.'**
  String get backupProblemForeign;

  /// No description provided for @backupProblemNewer.
  ///
  /// In en, this message translates to:
  /// **'A newer version of Tawaq made this backup. Update Tawaq, then try again.'**
  String get backupProblemNewer;

  /// No description provided for @backupProblemDamaged.
  ///
  /// In en, this message translates to:
  /// **'The backup is damaged or was changed outside Tawaq.'**
  String get backupProblemDamaged;

  /// No description provided for @backupProblemUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The file could not be opened. Check that it still exists and that you may read it.'**
  String get backupProblemUnreadable;

  /// No description provided for @backupProblemUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this computer changed.'**
  String get backupProblemUnchanged;

  /// No description provided for @backupRestoreRolledBack.
  ///
  /// In en, this message translates to:
  /// **'The restore failed partway. Your data was put back as it was.'**
  String get backupRestoreRolledBack;

  /// No description provided for @backupRestoreInterrupted.
  ///
  /// In en, this message translates to:
  /// **'The restore failed and could not be undone yet. Close and reopen Tawaq to put your data back.'**
  String get backupRestoreInterrupted;

  /// No description provided for @reminderSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminderSectionTitle;

  /// No description provided for @reminderSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Silent notifications while Tawaq is running. All start off. Muting prayer alerts mutes these too.'**
  String get reminderSectionSubtitle;

  /// No description provided for @reminderBeforeAdhan.
  ///
  /// In en, this message translates to:
  /// **'Before the adhan'**
  String get reminderBeforeAdhan;

  /// No description provided for @reminderOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get reminderOff;

  /// No description provided for @reminderMinutesBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other {{minutes} minutes before}}'**
  String reminderMinutesBefore(int count, String minutes);

  /// No description provided for @reminderBeforeAdhanTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {{prayer} in 1 minute} other {{prayer} in {minutes} minutes}}'**
  String reminderBeforeAdhanTitle(int count, String prayer, String minutes);

  /// No description provided for @reminderMorningAdhkar.
  ///
  /// In en, this message translates to:
  /// **'Morning adhkar'**
  String get reminderMorningAdhkar;

  /// No description provided for @reminderMorningAdhkarHint.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes after Fajr'**
  String reminderMorningAdhkarHint(String minutes);

  /// No description provided for @reminderEveningAdhkar.
  ///
  /// In en, this message translates to:
  /// **'Evening adhkar'**
  String get reminderEveningAdhkar;

  /// No description provided for @reminderEveningAdhkarHint.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes after Asr'**
  String reminderEveningAdhkarHint(String minutes);

  /// No description provided for @reminderKahf.
  ///
  /// In en, this message translates to:
  /// **'Surat al-Kahf on Friday'**
  String get reminderKahf;

  /// No description provided for @reminderKahfHint.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes after sunrise. Scholars differ on its hadith: al-Albani graded it sahih (Sahih al-Jami\' {number}), and others held it to be the words of the Companion.'**
  String reminderKahfHint(String minutes, String number);

  /// No description provided for @reminderOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get reminderOpen;

  /// No description provided for @reminderFastingGroup.
  ///
  /// In en, this message translates to:
  /// **'Fasting days, the evening before'**
  String get reminderFastingGroup;

  /// No description provided for @reminderFastMondayThursday.
  ///
  /// In en, this message translates to:
  /// **'Mondays and Thursdays'**
  String get reminderFastMondayThursday;

  /// No description provided for @reminderFastWhiteDays.
  ///
  /// In en, this message translates to:
  /// **'The white days: 13, 14 and 15 of each Hijri month'**
  String get reminderFastWhiteDays;

  /// No description provided for @reminderFastAshuraDays.
  ///
  /// In en, this message translates to:
  /// **'Tasu\'a and Ashura: 9 and 10 Muharram'**
  String get reminderFastAshuraDays;

  /// No description provided for @reminderFastingTitle.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow is a day for voluntary fasting'**
  String get reminderFastingTitle;

  /// No description provided for @reminderFastMonday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get reminderFastMonday;

  /// No description provided for @reminderFastThursday.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get reminderFastThursday;

  /// No description provided for @reminderFastWhiteDay.
  ///
  /// In en, this message translates to:
  /// **'A white day'**
  String get reminderFastWhiteDay;

  /// No description provided for @reminderFastTasua.
  ///
  /// In en, this message translates to:
  /// **'Tasu\'a'**
  String get reminderFastTasua;

  /// No description provided for @reminderFastAshura.
  ///
  /// In en, this message translates to:
  /// **'Ashura'**
  String get reminderFastAshura;

  /// No description provided for @reminderFastArafah.
  ///
  /// In en, this message translates to:
  /// **'The day of Arafah'**
  String get reminderFastArafah;

  /// No description provided for @fortressBookHisn.
  ///
  /// In en, this message translates to:
  /// **'Hisn al-Muslim'**
  String get fortressBookHisn;

  /// No description provided for @fortressBookIbnUthaymeen.
  ///
  /// In en, this message translates to:
  /// **'Adhkar said in the morning and evening'**
  String get fortressBookIbnUthaymeen;

  /// No description provided for @fortressBookDua.
  ///
  /// In en, this message translates to:
  /// **'Dua from the Quran and Sunnah'**
  String get fortressBookDua;

  /// No description provided for @fortressBookRuqyah.
  ///
  /// In en, this message translates to:
  /// **'Ruqyah'**
  String get fortressBookRuqyah;

  /// No description provided for @fortressAuthorQahtani.
  ///
  /// In en, this message translates to:
  /// **'Sa’id ibn Ali ibn Wahf al-Qahtani'**
  String get fortressAuthorQahtani;

  /// No description provided for @fortressAuthorIbnUthaymeen.
  ///
  /// In en, this message translates to:
  /// **'Muhammad ibn Salih al-Uthaymeen'**
  String get fortressAuthorIbnUthaymeen;

  /// No description provided for @fortressAuthorJuraisi.
  ///
  /// In en, this message translates to:
  /// **'Khalid al-Juraisi'**
  String get fortressAuthorJuraisi;

  /// No description provided for @fortressRuqyahLeftOut.
  ///
  /// In en, this message translates to:
  /// **'Without two duas its source grades weak'**
  String get fortressRuqyahLeftOut;

  /// No description provided for @fortressHisnTab.
  ///
  /// In en, this message translates to:
  /// **'Hisn'**
  String get fortressHisnTab;

  /// No description provided for @fortressCollections.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get fortressCollections;

  /// No description provided for @fortressNoReference.
  ///
  /// In en, this message translates to:
  /// **'The book gives no source for this item.'**
  String get fortressNoReference;

  /// No description provided for @fortressGrading.
  ///
  /// In en, this message translates to:
  /// **'Grading: {grading}'**
  String fortressGrading(String grading);

  /// No description provided for @fortressOwnAdhkar.
  ///
  /// In en, this message translates to:
  /// **'My adhkar'**
  String get fortressOwnAdhkar;

  /// No description provided for @fortressOwnNotice.
  ///
  /// In en, this message translates to:
  /// **'Text you added yourself'**
  String get fortressOwnNotice;

  /// No description provided for @fortressOwnWriter.
  ///
  /// In en, this message translates to:
  /// **'Writer'**
  String get fortressOwnWriter;

  /// No description provided for @fortressOwnSharedNotice.
  ///
  /// In en, this message translates to:
  /// **'Personal text, added by the person sharing it.'**
  String get fortressOwnSharedNotice;

  /// No description provided for @fortressOwnAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a dhikr'**
  String get fortressOwnAdd;

  /// No description provided for @fortressOwnEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit dhikr'**
  String get fortressOwnEdit;

  /// No description provided for @fortressOwnDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete dhikr'**
  String get fortressOwnDelete;

  /// No description provided for @fortressOwnMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get fortressOwnMoveUp;

  /// No description provided for @fortressOwnMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get fortressOwnMoveDown;

  /// No description provided for @fortressOwnDeleted.
  ///
  /// In en, this message translates to:
  /// **'Dhikr deleted'**
  String get fortressOwnDeleted;

  /// No description provided for @fortressOwnEditorHint.
  ///
  /// In en, this message translates to:
  /// **'It appears in My adhkar, marked as text you added yourself.'**
  String get fortressOwnEditorHint;

  /// No description provided for @fortressOwnTextField.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get fortressOwnTextField;

  /// No description provided for @fortressOwnTextHint.
  ///
  /// In en, this message translates to:
  /// **'Write or paste the dhikr here'**
  String get fortressOwnTextHint;

  /// No description provided for @fortressOwnSourceField.
  ///
  /// In en, this message translates to:
  /// **'Source (optional)'**
  String get fortressOwnSourceField;

  /// No description provided for @fortressOwnSourceHint.
  ///
  /// In en, this message translates to:
  /// **'For example, the book and hadith number'**
  String get fortressOwnSourceHint;

  /// No description provided for @fortressOwnNoteField.
  ///
  /// In en, this message translates to:
  /// **'Your note'**
  String get fortressOwnNoteField;

  /// No description provided for @fortressOwnNoteHint.
  ///
  /// In en, this message translates to:
  /// **'An optional note to yourself'**
  String get fortressOwnNoteHint;

  /// No description provided for @fortressOwnDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard what you wrote?'**
  String get fortressOwnDiscardTitle;

  /// No description provided for @fortressOwnDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'Your changes are not saved yet.'**
  String get fortressOwnDiscardBody;

  /// No description provided for @fortressOwnKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get fortressOwnKeepEditing;

  /// No description provided for @fortressOwnDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get fortressOwnDiscard;

  /// No description provided for @fortressOwnSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save your adhkar. Try again.'**
  String get fortressOwnSaveFailed;

  /// No description provided for @fortressOwnLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your adhkar'**
  String get fortressOwnLoadFailed;

  /// No description provided for @fortressOwnEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'You have not added any adhkar yet'**
  String get fortressOwnEmptyTitle;

  /// No description provided for @fortressOwnEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add one to read it, count it and find it in search with the others.'**
  String get fortressOwnEmptyHint;

  /// No description provided for @fortressUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get fortressUndo;

  /// No description provided for @fortressTasbih.
  ///
  /// In en, this message translates to:
  /// **'Tasbih'**
  String get fortressTasbih;

  /// No description provided for @fortressTasbihChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a phrase'**
  String get fortressTasbihChoose;

  /// No description provided for @fortressTasbihChange.
  ///
  /// In en, this message translates to:
  /// **'Change phrase'**
  String get fortressTasbihChange;

  /// No description provided for @fortressTasbihWrite.
  ///
  /// In en, this message translates to:
  /// **'Write a new phrase'**
  String get fortressTasbihWrite;

  /// No description provided for @fortressTasbihTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get fortressTasbihTarget;

  /// No description provided for @fortressTasbihOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get fortressTasbihOther;

  /// No description provided for @fortressTasbihNoTarget.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get fortressTasbihNoTarget;

  /// No description provided for @fortressTasbihReset.
  ///
  /// In en, this message translates to:
  /// **'Reset count'**
  String get fortressTasbihReset;

  /// No description provided for @fortressTasbihResetDone.
  ///
  /// In en, this message translates to:
  /// **'Count reset'**
  String get fortressTasbihResetDone;

  /// No description provided for @fortressTasbihSinceReset.
  ///
  /// In en, this message translates to:
  /// **'This count'**
  String get fortressTasbihSinceReset;

  /// No description provided for @fortressTasbihToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get fortressTasbihToday;

  /// No description provided for @fortressTasbihTotal.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get fortressTasbihTotal;

  /// No description provided for @fortressTasbihHint.
  ///
  /// In en, this message translates to:
  /// **'Click the counter, or press Space or Enter, to count · Backspace to undo'**
  String get fortressTasbihHint;

  /// No description provided for @fortressTasbihSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the count. Try again.'**
  String get fortressTasbihSaveFailed;

  /// No description provided for @fortressTasbihLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the tasbih'**
  String get fortressTasbihLoadFailed;

  /// No description provided for @backupSectionTasbih.
  ///
  /// In en, this message translates to:
  /// **'Tasbih counts'**
  String get backupSectionTasbih;

  /// No description provided for @fortressTasbihRounds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0 {No round finished yet} =1 {1 round finished} other {{count} rounds finished}}'**
  String fortressTasbihRounds(int count);

  /// No description provided for @fortressTasbihTotalOf.
  ///
  /// In en, this message translates to:
  /// **'All time: {count}'**
  String fortressTasbihTotalOf(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
