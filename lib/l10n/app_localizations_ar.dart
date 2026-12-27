// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get hadithLookupPrompt => 'اكتب حرفين على الأقل للبحث عن اقتراحات.';

  @override
  String get hadithLookupFailed => 'تعذّر تحميل الاقتراحات. حاول مرة أخرى.';

  @override
  String get hadithRecentsLoadFailed =>
      'تعذّر تحميل عمليات البحث الأخيرة. حاول مرة أخرى.';

  @override
  String get hadithRecentsUpdateFailed =>
      'تعذّر تحديث عمليات البحث الأخيرة. حاول مرة أخرى.';

  @override
  String get quranSearchPrompt => 'اكتب حرفين على الأقل للبحث في القرآن.';

  @override
  String get sharePageLoadFailed => 'تعذّر تحميل هذه الصفحة. حاول مرة أخرى.';

  @override
  String get shareImageExportFailed => 'تعذّر تصدير الصورة. حاول مرة أخرى.';

  @override
  String get reflectionsLoadFailed => 'تعذّر تحميل خواطرك. حاول مرة أخرى.';

  @override
  String get reflectionDeleteFailed => 'تعذّر حذف هذه الخاطرة. حاول مرة أخرى.';

  @override
  String get appStartupFailed => 'تعذّر بدء توّاق. حاول مرة أخرى.';

  @override
  String get prayerAnalyticsLoadFailed =>
      'تعذّر تحميل إحصاءات الصلاة. حاول مرة أخرى.';

  @override
  String get prayerHistoryStartupFailed =>
      'تعذّر تجهيز سجل الصلاة. حاول مرة أخرى.';

  @override
  String get studySelectionHint =>
      'اختر آية من المصحف لعرض تفسيرها وترجمتها وكتابة تدبّرك.';

  @override
  String get studySelectionLoadFailed =>
      'تعذّر تحميل الآية المحددة. حاول مرة أخرى.';

  @override
  String get close => 'إغلاق';

  @override
  String get globalPlaybackChooseMoshaf => 'اختر تلاوة';

  @override
  String get globalPlaybackChooseReciter => 'اختر القارئ';

  @override
  String get globalPlaybackChooseSurah => 'اختر السورة';

  @override
  String get globalPlaybackReplay => 'إعادة التشغيل';

  @override
  String get a11yExpandSidebar => 'توسيع الشريط الجانبي';

  @override
  String get a11yNavigationUnavailable => 'غير متاح';

  @override
  String get a11yOpenLocationSettings => 'فتح إعدادات الموقع';

  @override
  String a11ySettingsDecreaseIqamah(String prayer) {
    return 'تقليل دقائق إقامة $prayer';
  }

  @override
  String a11ySettingsIncreaseIqamah(String prayer) {
    return 'زيادة دقائق إقامة $prayer';
  }

  @override
  String a11ySettingsResetIqamah(String prayer) {
    return 'إعادة إقامة $prayer إلى الافتراضي';
  }

  @override
  String get a11ySwitchToDarkTheme => 'التبديل إلى الوضع الداكن';

  @override
  String get a11ySwitchToLightTheme => 'التبديل إلى الوضع الفاتح';

  @override
  String get a11yWindowClose => 'إغلاق النافذة';

  @override
  String get a11yWindowMaximize => 'تكبير النافذة';

  @override
  String get a11yWindowMinimize => 'تصغير النافذة';

  @override
  String get a11yWindowRestore => 'استعادة النافذة';

  @override
  String get about => 'عن التطبيق';

  @override
  String get addReflection => 'أضف خاطرة...';

  @override
  String get adhan => 'الأذان';

  @override
  String get adhanAdjustments => 'تعديلات الأذان (بالدقائق)';

  @override
  String get adhanAlertPositionCenter => 'الوسط';

  @override
  String get adhanAlertPositionLabel => 'موضع التنبيه داخل التطبيق';

  @override
  String get adhanAlertPositionTopEnd => 'أعلى اليمين';

  @override
  String get adhanAlertPositionTopStart => 'أعلى اليسار';

  @override
  String adhanAlertTitle(String prayer) {
    return 'الأذان — $prayer';
  }

  @override
  String adhanHoursAgo(int hours) {
    final intl.NumberFormat hoursNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String hoursString = hoursNumberFormat.format(hours);

    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'قبل $hoursString ساعة',
      many: 'قبل $hoursString ساعة',
      few: 'قبل $hoursString ساعات',
      two: 'قبل ساعتين',
      one: 'قبل ساعة',
      zero: 'الآن',
    );
    return '$_temp0';
  }

  @override
  String adhanMinsAgo(int mins) {
    final intl.NumberFormat minsNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String minsString = minsNumberFormat.format(mins);

    String _temp0 = intl.Intl.pluralLogic(
      mins,
      locale: localeName,
      other: 'قبل $minsString دقيقة',
      many: 'قبل $minsString دقيقة',
      few: 'قبل $minsString دقائق',
      two: 'قبل دقيقتين',
      one: 'قبل دقيقة',
      zero: 'الآن',
    );
    return '$_temp0';
  }

  @override
  String get adhanMuezzinAbedAlbasaei => 'عبد الباسط عبد الصمد';

  @override
  String get adhanMuezzinAhmadNufais => 'أحمد النفيس';

  @override
  String get adhanMuezzinGhaziAlSaadoni => 'غازي السعدوني';

  @override
  String get adhanMuezzinHamadDeghreri => 'حمد دغريري';

  @override
  String get adhanMuezzinHamdanAlMalki => 'حمدان المالكي';

  @override
  String get adhanMuezzinIbrahimAlArkani => 'إبراهيم الأركاني';

  @override
  String get adhanMuezzinMajedAlHamathani => 'ماجد الحماثني';

  @override
  String get adhanMuezzinMakkah => 'مكة المكرمة';

  @override
  String get adhanMuezzinMansoorAlZahrani => 'منصور الزهراني';

  @override
  String get adhanMuezzinMisharyAlafasi => 'مشاري العفاسي';

  @override
  String get adhanMuezzinMohammadAlMenshawy => 'محمد المنشاوي';

  @override
  String get adhanMuezzinMohammadRefat => 'محمد رفعت';

  @override
  String get adhanMuezzinNasserAlQatami => 'ناصر القطامي';

  @override
  String get adhanMuezzinSuhaibKhatba => 'صهيب خطاب';

  @override
  String get adhanOsNotificationBody => 'حان وقت الصلاة.';

  @override
  String adhanPlayingTitle(String prayer) {
    return 'الأذان — $prayer';
  }

  @override
  String get adhanSectionSubtitle =>
      'اختر أصوات الأذان والإقامة وطريقة ظهور تنبيهات أوقات الصلاة. وتحدد قائمة التنبيه في صفحة الصلاة ما إذا كان كل تنبيه صامتًا أو بصوت أو بإشعار.';

  @override
  String get adhanSectionTitle => 'تنبيهات الصلاة';

  @override
  String get adhanShowAlertLabel => 'إظهار التنبيه داخل التطبيق';

  @override
  String get adhanShowOsNotificationLabel => 'إظهار إشعار النظام';

  @override
  String get adhanSoundLabel => 'صوت الأذان';

  @override
  String get adhanStop => 'إيقاف';

  @override
  String get adhanVolumeLabel => 'مستوى صوت التنبيهات (الأذان والإقامة)';

  @override
  String get advancedSettingsTitle => 'إعدادات متقدمة';

  @override
  String get appearance => 'المظهر';

  @override
  String get appName => 'تَوَّاق';

  @override
  String get appTextSize => 'حجم نص التطبيق';

  @override
  String get appTextSizeCompact => 'مضغوط';

  @override
  String get appTextSizeExtraLarge => 'كبير جداً';

  @override
  String get appTextSizeLarge => 'كبير';

  @override
  String get appTextSizeNormal => 'افتراضي';

  @override
  String get appTextSizeShortExtraLarge => 'أكبر';

  @override
  String get appTextSizeSubtitle => 'يتحكم في القوائم والعناوين ونص الواجهة.';

  @override
  String get arabic => 'العربية';

  @override
  String get asr => 'العصر';

  @override
  String get autoLocationDisabled => 'انقر لتفعيل الموقع التلقائي';

  @override
  String get autoLocationEnabled => 'يُحدَّث الموقع تلقائيًا';

  @override
  String get autoLocationMapOverlay =>
      'يُحدَّث الموقع تلقائيًا. أوقف المفتاح أعلاه لاختيار موقع على الخريطة.';

  @override
  String get autoSelectOrMap => 'تحديد تلقائي أو بالخريطة';

  @override
  String get ayahBookmark => 'إشارة مرجعية';

  @override
  String ayahCopied(String reference) {
    return 'تم نسخ $reference';
  }

  @override
  String get ayahActions => 'إجراءات الآية';

  @override
  String get ayahCopy => 'نسخ';

  @override
  String get ayahLabel => 'الآية';

  @override
  String get ayahShare => 'مشاركة';

  @override
  String get back => 'رجوع';

  @override
  String get basicParametersTitle => 'إعدادات أساسية';

  @override
  String get bestStreak => 'أفضل إنجاز';

  @override
  String get blue => 'أزرق';

  @override
  String get bookmarks => 'المحفوظات';

  @override
  String get calculationMethod => 'طريقة الحساب';

  @override
  String get cancel => 'إلغاء';

  @override
  String get changingTimezone => 'تغيير المنطقة الزمنية';

  @override
  String get chooseCalculationMethod => 'اختر طريقة الحساب';

  @override
  String get chooseLocation => 'اختر الموقع';

  @override
  String get collapse => 'طي';

  @override
  String get collapsePanel => 'طي اللوحة';

  @override
  String get colorTheme => 'لوحة الألوان';

  @override
  String get colorThemeSubtitle => 'اختر لوحة ألوان.';

  @override
  String get completed => 'مكتملة';

  @override
  String get completionStatus => 'حالة الإكمال';

  @override
  String get coordinates => 'الإحداثيات الجغرافية';

  @override
  String get currentPrayer => 'الصلاة الحالية';

  @override
  String get currentEvent => 'الوقت الحالي';

  @override
  String get currentStreak => 'الإنجاز الحالي';

  @override
  String get prayerTimeRemaining => 'الوقت المتبقي';

  @override
  String get prayerTimeSinceStart => 'منذ بداية الصلاة';

  @override
  String get eventTimeSinceStart => 'منذ بدايته';

  @override
  String get eventTimeRemaining => 'الوقت المتبقي';

  @override
  String get customParametersCollapsedHint =>
      'انقر لتكوين إعدادات الحساب المخصصة';

  @override
  String get customParametersLabel => 'إعدادات مخصصة';

  @override
  String get customParametersTitle => 'إعدادات مخصصة';

  @override
  String get daily => 'يومي';

  @override
  String get dark => 'داكن';

  @override
  String get decimalPlaceholder => '٠٫٠';

  @override
  String get defaultLocation => 'الموقع الافتراضي';

  @override
  String get defaultSurahName => 'الفاتحة';

  @override
  String get deleteReflection => 'حذف الخاطرة';

  @override
  String get deleteReflectionConfirm =>
      'حذف هذه الخاطرة؟ لا يمكن التراجع عن ذلك.';

  @override
  String get desktopForceMacStyleWindowControls =>
      'استخدام أزرار نافذة بنمط macOS';

  @override
  String get desktopLaunchAtLogin => 'البدء عند تسجيل الدخول';

  @override
  String get desktopLaunchAtLoginHint =>
      'تم تفعيل البدء مخفياً في الشريط أيضاً حتى تعمل تنبيهات الأذان بعد تسجيل الدخول.';

  @override
  String get desktopLaunchToTray => 'البدء مخفياً في الشريط';

  @override
  String get desktopMinimizeToTray => 'الإخفاء في الشريط عند التصغير';

  @override
  String get desktopMinimizeToTrayOnClose =>
      'الإخفاء في الشريط عند إغلاق النافذة';

  @override
  String get desktopSectionSubtitle =>
      'شريط النظام وسلوك النافذة والبدء التلقائي على سطح المكتب.';

  @override
  String get desktopSectionTitle => 'سطح المكتب';

  @override
  String get detectTimezone => 'اكتشاف المنطقة الزمنية';

  @override
  String get detectTimezoneNotImplemented =>
      'اكتشاف المنطقة الزمنية غير متاح هنا.';

  @override
  String get deviceLocationNotImplemented =>
      'استخدام موقع الجهاز غير متاح هنا.';

  @override
  String get dhuhr => 'الظهر';

  @override
  String get done => 'تم';

  @override
  String get dragTheMapTip => 'اسحب الخريطة لتحديد مؤشر الموقع';

  @override
  String get dubai => 'دبي';

  @override
  String get editsSavedDescription => 'حُفظت تغييراتك بنجاح.';

  @override
  String get editsSavedTitle => 'حُفظت التعديلات';

  @override
  String get egyptian => 'الهيئة العامة المصرية للمساحة';

  @override
  String get english => 'الإنجليزية';

  @override
  String get englishLanguage => 'الإنجليزية';

  @override
  String get errorLoadingTafsir => 'تعذّر تحميل التفسير';

  @override
  String get errorLoadingTranslation => 'تعذّر تحميل الترجمة';

  @override
  String get errorNotFoundPage =>
      'لم نتمكن من الوصول إلى هذه الصفحة. تحقق من الرابط ثم أعد المحاولة.';

  @override
  String errorOccurredWhile(String whileError) {
    return 'حدث خطأ أثناء $whileError';
  }

  @override
  String get errorUpdatingLocationDescription =>
      'حُدثت الإحداثيات بنجاح، ولكن لم نتمكن من جلب اسم موقعك. لن يؤثر ذلك على عمل التطبيق.';

  @override
  String get errorUpdatingLocationTitle => 'حدث خطأ أثناء تحديث الموقع';

  @override
  String get expandPanel => 'توسيع اللوحة';

  @override
  String get fajr => 'الفجر';

  @override
  String get fajrAngleLabel => 'زاوية الفجر (°)';

  @override
  String get footnote => 'الحاشية';

  @override
  String get fortressBenefit => 'الفائدة';

  @override
  String get fortressShareDetailsFailed =>
      'تعذّر تحميل تفاصيل الدراسة المحددة. أعد المحاولة، أو ألغِ تحديدها لمشاركة الذكر.';

  @override
  String get fortressShare => 'مشاركة الدعاء';

  @override
  String get fortressRepetition => 'عدد التكرار';

  @override
  String get fortressBrowseWeakHadith => 'الأحاديث الضعيفة والموضوعة';

  @override
  String get fortressCompleted => 'انتهى';

  @override
  String get fortressDhikrCopied => 'تم نسخ الذكر';

  @override
  String get fortressEmptyFavoritesHint =>
      'اضغط على أيقونة الإشارة المرجعية بجانب أي قسم لإضافته هنا';

  @override
  String get fortressEmptyFavoritesTitle => 'لا توجد أقسام مفضلة بعد';

  @override
  String get fortressEmptySearchHint => 'جرّب كلمات بحث مختلفة';

  @override
  String get fortressEmptySearchTitle => 'لا توجد نتائج للبحث';

  @override
  String get fortressFakeHadithGuide => 'دليل الأحاديث الضعيفة والموضوعة';

  @override
  String get fortressFakeHadithIntro =>
      'قائمة مرجعية من تطبيق حصن المسلم للأحاديث التي يُحذّر منها العلماء.';

  @override
  String get fortressFavorites => 'المفضلة';

  @override
  String get fortressFilterAuthenticity => 'تصفية حسب الحكم';

  @override
  String get fortressFilterChaptersHint => 'البحث عن باب';

  @override
  String get fortressFinish => 'إنهاء';

  @override
  String get fortressHideDetails => 'إخفاء التفاصيل';

  @override
  String get fortressLoadError => 'تعذّر تحميل الأذكار';

  @override
  String fortressMoreFavoriteChapters(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'إضافةً إلى $countString أبواب أخرى…',
      one: 'إضافةً إلى باب آخر…',
    );
    return '$_temp0';
  }

  @override
  String get fortressNoAdhkarInChapter => 'لا توجد أذكار في هذا الباب';

  @override
  String get fortressNoFavoriteChapters =>
      'لا توجد أبواب مفضلة بعد. اضغط علامة الحفظ بجانب أي باب ليظهر هنا.';

  @override
  String get fortressNoRecommendations => 'لا توجد توصيات متاحة حالياً';

  @override
  String get fortressNoSearchResults => 'لم يُعثر على نتائج';

  @override
  String get fortressPrevious => 'السابق';

  @override
  String get fortressReadingHint =>
      'انقر على الذكر للعد · اسحب أفقياً للتنقل · مسافة للعد';

  @override
  String get fortressReadLong => 'قراءة مطولة';

  @override
  String get fortressReadMedium => 'قراءة متوسط';

  @override
  String get fortressReadShort => 'قراءة قصيرة';

  @override
  String get fortressRecommendedNow => 'موصى به الآن';

  @override
  String get fortressRelatedHadith => 'حديث مرتبط';

  @override
  String fortressRemainingCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'متبقي: $countString',
      many: 'متبقي: $countString',
      few: 'متبقي: $countString',
      two: 'متبقيان: ٢',
      one: 'متبقي: ١',
      zero: 'لا يتبقى شيء',
    );
    return '$_temp0';
  }

  @override
  String get fortressRetry => 'إعادة المحاولة';

  @override
  String get fortressSearchContents => 'الأذكار';

  @override
  String get fortressSearchHint => 'البحث في جميع الأذكار';

  @override
  String get fortressSearchLabel => 'البحث في جميع الأذكار';

  @override
  String get fortressSearchOpen => 'البحث في الأذكار';

  @override
  String get fortressSearchTitles => 'الأبواب';

  @override
  String get fortressSharh => 'الشرح';

  @override
  String get fortressShowDetails => 'عرض التفاصيل';

  @override
  String get fortressShowLess => 'عرض أقل';

  @override
  String get fortressShowMore => 'عرض المزيد';

  @override
  String get fortressShowSharh => 'عرض الشرح';

  @override
  String get fortressShowSource => 'عرض المصدر';

  @override
  String get fortressSourceReference => 'المصدر';

  @override
  String get fortressStartReading => 'بدء القراءة';

  @override
  String fortressSupplicationCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString ذكر',
      many: '$countString ذكراً',
      few: '$countString أذكار',
      two: 'ذكران',
      one: 'ذكر واحد',
      zero: 'لا أذكار',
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
      other: '$countString ذكر في هذا القسم',
      many: '$countString ذكراً في هذا القسم',
      few: '$countString أذكار في هذا القسم',
      two: 'ذكران في هذا القسم',
      one: 'ذكر واحد في هذا القسم',
      zero: 'لا أذكار في هذا القسم',
    );
    return '$_temp0';
  }

  @override
  String get fortressVirtue => 'الفضل';

  @override
  String get fortressWeakHadithWarning => 'تنبيه: هذا الذكر ضعيف أو موضوع';

  @override
  String get fortressWelcomeSubtitle =>
      'تصفّح الأبواب من القائمة، أو ابدأ من التوصيات حسب وقتك أو المفضلة.';

  @override
  String get fortressWelcomeTitle => 'اختر باباً وابدأ الذكر';

  @override
  String get gettingLocation => 'الحصول على الموقع';

  @override
  String get goToPrayerPage => 'انتقل إلى صفحة الصلاة';

  @override
  String get graphicalAnalysis => 'الرسوم البيانية';

  @override
  String get green => 'أخضر';

  @override
  String get hadith => 'الأحاديث';

  @override
  String get hadithActiveFilters => 'مرشّحات البحث النشطة';

  @override
  String get hadithAlternateHadithSahih => 'حديث صحيح بديل';

  @override
  String get hadithBackToSearch => 'العودة للبحث';

  @override
  String get hadithBooks => 'الكتب';

  @override
  String get hadithClearAllFilters => 'مسح جميع المرشّحات';

  @override
  String get hadithClearAllRecents => 'مسح الكل';

  @override
  String get hadithCopyFailed => 'تعذر نسخ النص. حاول مرة أخرى.';

  @override
  String get hadithCopied => 'تم نسخ الحديث';

  @override
  String get hadithInauthenticCopied => 'تم نسخ النص مع حكمه';

  @override
  String get hadithDegreeAll => 'جميع الدرجات';

  @override
  String get hadithDegreeAuthenticChain =>
      'أحاديث حكم المحدثون على أسانيدها بالصحة، ونحو ذلك';

  @override
  String get hadithDegreeAuthenticHadith =>
      'أحاديث حكم المحدثون عليها بالصحة، ونحو ذلك';

  @override
  String get hadithDegrees => 'الدرجات';

  @override
  String get hadithDegreeWeakChain =>
      'أحاديث حكم المحدثون على أسانيدها بالضعف، ونحو ذلك';

  @override
  String get hadithDegreeWeakHadith =>
      'أحاديث حكم المحدثون عليها بالضعف، ونحو ذلك';

  @override
  String get hadithDetailsTab => 'التفاصيل';

  @override
  String hadithFieldLabel(String label) {
    return '$label:';
  }

  @override
  String get hadithFilterTab => 'التصفية';

  @override
  String hadithShareDetailsFailed(String sections) {
    return 'تعذر تحميل: $sections. أعد المحاولة أو ألغِ تضمين القسم المحدد لتصدير الصورة.';
  }

  @override
  String get hadithShareJudgmentRequired =>
      'يبقى الحكم ظاهرًا في الصورة، إلا إذا ميّزته الدرر بلون القبول.';

  @override
  String get hadithGradeExplanation => 'شرح الحكم';

  @override
  String get hadithMuhaddith => 'المحدث';

  @override
  String get hadithMoreActions => 'إجراءات الحديث الإضافية';

  @override
  String get hadithNarrator => 'الراوي';

  @override
  String get hadithNarrators => 'الرواة';

  @override
  String get hadithNoDetailsSelected => 'اختر حديثًا من النتائج لعرض التفاصيل';

  @override
  String get hadithOpenFilters => 'التصفية';

  @override
  String get hadithRecentSearches => 'عمليات البحث الأخيرة';

  @override
  String get hadithResetFilters => 'إعادة ضبط الفلاتر';

  @override
  String hadithResultsOnPage(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString نتيجة في هذه الصفحة',
      many: '$countString نتيجة في هذه الصفحة',
      few: '$countString نتائج في هذه الصفحة',
      two: 'نتيجتان في هذه الصفحة',
      one: 'نتيجة واحدة في هذه الصفحة',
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
      other: '$countString نتيجة',
      many: '$countString نتيجة',
      few: '$countString نتائج',
      two: 'نتيجتان',
      one: 'نتيجة واحدة',
      zero: 'لا نتائج',
    );
    return '$_temp0';
  }

  @override
  String hadithResultIdentity(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'النتيجة $numberString';
  }

  @override
  String get hadithScholars => 'المحدث';

  @override
  String get hadithScope => 'نطاق البحث';

  @override
  String get hadithSearchAction => 'بحث';

  @override
  String get hadithSearchHint => 'ابحث في الدرر السنية...';

  @override
  String get hadithSearchMethod => 'طريقة البحث';

  @override
  String get hadithSearchMethodAllWords => 'جميع الكلمات';

  @override
  String get hadithSearchMethodAnyWord => 'أي كلمة';

  @override
  String get hadithSearchMethodExactMatch => 'بحث مطابق';

  @override
  String get hadithSharh => 'الشرح';

  @override
  String get hadithShare => 'مشاركة الحديث';

  @override
  String get hadithNumberOrPage => 'الرقم أو الصفحة';

  @override
  String get hadithSimilarHadith => 'أحاديث مشابهة';

  @override
  String get hadithSource => 'المصدر';

  @override
  String hadithSourceCitation(String book, String reference) {
    return '$book ($reference)';
  }

  @override
  String get hadithSpecialist => 'أحاديث لها تخريج';

  @override
  String get hadithSpecialistHint =>
      'إرجاع الأحاديث التي تتضمّن التخريج في بياناتها فقط';

  @override
  String get hadithTakhrij => 'التخريج';

  @override
  String get hadithTypeToSearch => 'اكتب للبحث...';

  @override
  String get hadithUsulHadith => 'أصول الحديث';

  @override
  String get highLatitudeRule_middleOfTheNight => 'منتصف الليل';

  @override
  String get highLatitudeRule_seventhOfTheNight => 'سبع الليل';

  @override
  String get highLatitudeRule_twilightAngle => 'زاوية الشفق';

  @override
  String get highLatitudeRuleLabel => 'قاعدة خطوط العرض العالية';

  @override
  String hizbLabel(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'الحزب $numberString';
  }

  @override
  String get integerPlaceholder => '٠';

  @override
  String get invalidCoordinatesDescription =>
      'يرجى إدخال قيم صحيحة لخط العرض وخط الطول.';

  @override
  String get invalidCoordinatesTitle => 'إحداثيات غير صالحة';

  @override
  String get invalidParametersDescription =>
      'راجع القيم المدخلة. يجب أن تكون زاويتا الفجر والعشاء أكبر من ٠ ولا تتجاوزا ٣٠ درجة، وألا تكون مدة العشاء سالبة.';

  @override
  String get invalidParametersTitle => 'إعدادات غير صالحة';

  @override
  String get iqamah => 'الإقامة';

  @override
  String get iqamahAdjustment => 'ضبط الإقامة';

  @override
  String get iqamahAfterAdhan => 'الإقامة (دقائق بعد الأذان)';

  @override
  String iqamahAlertTitle(String prayer) {
    return 'الإقامة — $prayer';
  }

  @override
  String get iqamahMuezzinMadinah => 'المدينة المنورة';

  @override
  String get iqamahMuezzinYasserAlDossari => 'ياسر الدوسري';

  @override
  String get iqamahOsNotificationBody => 'حان وقت الإقامة.';

  @override
  String iqamahPlayingTitle(String prayer) {
    return 'الإقامة — $prayer';
  }

  @override
  String get iqamahSavedDescription => 'حُفظت تعديلات الإقامة بنجاح.';

  @override
  String iqamahSavedForPrayer(String prayer) {
    return 'حُفظ ضبط الإقامة لصلاة $prayer.';
  }

  @override
  String get iqamahSavedTitle => 'حُفظت إعدادات الإقامة';

  @override
  String get iqamahSoundLabel => 'صوت الإقامة';

  @override
  String iqamahSubtitleMessage(int iqamahMins) {
    final intl.NumberFormat iqamahMinsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String iqamahMinsString = iqamahMinsNumberFormat.format(iqamahMins);

    String _temp0 = intl.Intl.pluralLogic(
      iqamahMins,
      locale: localeName,
      other: '+$iqamahMinsString دقيقة',
      many: '+$iqamahMinsString دقيقة',
      few: '+$iqamahMinsString دقائق',
      two: '+ دقيقتين',
      one: '+ دقيقة',
      zero: 'الآن',
    );
    return '$_temp0';
  }

  @override
  String get isha => 'العشاء';

  @override
  String get ishaAngleLabel => 'زاوية العشاء (°)';

  @override
  String get ishaIntervalLabel => 'فاصل العشاء (دقيقة)';

  @override
  String get islamicTheme => 'المخطوطة';

  @override
  String get jamaah => 'جماعة';

  @override
  String get jamaahRate => 'نسبة الجماعة';

  @override
  String get jumuah => 'الجمعة';

  @override
  String juzLabel(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'الجزء $numberString';
  }

  @override
  String get karachi => 'جامعة العلوم الإسلامية، كراتشي';

  @override
  String get keyboardShortcutsCategorySubtitle =>
      'متاحة عند استخدام التطبيق على سطح المكتب.';

  @override
  String get keyboardShortcutsSectionSubtitle =>
      'قائمة مرجعية للاختصارات المتاحة على سطح المكتب. تعمل الاختصارات في كل الشاشات بما فيها هذه. لا يمكن تخصيصها.';

  @override
  String get keyboardShortcutsSectionTitle => 'اختصارات لوحة المفاتيح';

  @override
  String get keyboardShortcutsTabTitle => 'الاختصارات';

  @override
  String get kuwait => 'الكويت';

  @override
  String get languageLabel => 'اللغة';

  @override
  String get lastThirdOfTheNight => 'الثلث الأخير من الليل';

  @override
  String get late => 'متأخر';

  @override
  String get lateRate => 'نسبة التأخير';

  @override
  String get latitude => 'خط العرض';

  @override
  String get light => 'فاتح';

  @override
  String get loading => 'جارٍ التحميل...';

  @override
  String get loadingAnalytics => 'جارٍ تحميل التحليلات';

  @override
  String get loadingLocationSettings => 'جارٍ تحميل إعدادات الموقع';

  @override
  String get loadingSchedule => 'جارٍ تحميل الجدول';

  @override
  String get locationCoordinatesLookupFailed =>
      'تعذّر تحديد المنطقة الزمنية من الإحداثيات.';

  @override
  String get placeSearchFailed =>
      'تعذّر البحث عن الأماكن. تحقق من اتصالك وحاول مجددًا.';

  @override
  String get locationPermissionDenied => 'تم رفض إذن الموقع.';

  @override
  String get locationPermissionDeniedForever =>
      'إذن الموقع مرفوض بشكل دائم. فعّله من إعدادات النظام.';

  @override
  String get locationSectionSubtitle =>
      'حدد موقعك الجغرافي والمنطقة الزمنية لأوقات صلاة دقيقة.';

  @override
  String get locationSectionTitle => 'الموقع';

  @override
  String get locationServicesDisabled => 'خدمات الموقع معطّلة.';

  @override
  String get lockToPreventEdits => 'اقفل لمنع التعديل';

  @override
  String get logPrayerStatus => 'سجّل الصلاة';

  @override
  String get longitude => 'خط الطول';

  @override
  String get madhab_hanafi => 'حنفي';

  @override
  String get madhab_shafi => 'شافعي';

  @override
  String get madhabLabel => 'المذهب';

  @override
  String get maghrib => 'المغرب';

  @override
  String get maghribAngleLabel => 'زاوية المغرب (°)';

  @override
  String get mediaSessionAppName => 'تَوَّاق';

  @override
  String mediaSessionAudioBy(String source) {
    return 'صوت بواسطة $source';
  }

  @override
  String get menuAddBookmark => 'إضافة إشارة مرجعية';

  @override
  String get menuAddFavorite => 'إضافة إلى المفضلة';

  @override
  String get menuCopyText => 'نسخ النص';

  @override
  String get menuOpen => 'فتح';

  @override
  String get menuRemoveBookmark => 'إزالة الإشارة المرجعية';

  @override
  String get menuRemoveFavorite => 'إزالة من المفضلة';

  @override
  String get midnight => 'منتصف الليل';

  @override
  String get minute => 'دقيقة';

  @override
  String get missed => 'فائتة';

  @override
  String get missedRate => 'نسبة الفوائت';

  @override
  String get monthly => 'شهري';

  @override
  String get moonsightingCommittee => 'لجنة رؤية الهلال';

  @override
  String get morocco => 'المغرب';

  @override
  String get muslimFortress => 'حصن المسلم';

  @override
  String get muslimWorldLeague => 'رابطة العالم الإسلامي';

  @override
  String get sage => 'المريمية';

  @override
  String get neutral => 'محايد';

  @override
  String get omarchy => 'أومارتشي';

  @override
  String get next => 'التالي';

  @override
  String get nextPrayer => 'الصلاة القادمة';

  @override
  String get nextEvent => 'الوقت القادم';

  @override
  String get noDataAvailable => 'لا توجد بيانات';

  @override
  String get prayerAnalyticsPeriodLast7Days => 'آخر ٧ أيام';

  @override
  String get prayerAnalyticsPeriodLast30Days => 'آخر ٣٠ يومًا';

  @override
  String get prayerAnalyticsPeriodLast365Days => 'آخر ٣٦٥ يومًا';

  @override
  String get prayerAnalyticsNoRecords => 'لا توجد سجلات للصلاة في هذه الفترة';

  @override
  String get prayerAnalyticsNoRecordsHint =>
      'سجّل حالة صلاة في جدول اليوم لتظهر هنا.';

  @override
  String get noReflectionsMatchSearch => 'لا توجد خواطر تطابق بحثك';

  @override
  String get noReflectionsYet =>
      'لا خواطر بعد. حدّد آية واكتب خاطرة لتظهر هنا.';

  @override
  String get noResults => 'لا توجد نتائج.';

  @override
  String get noResultsFound => 'لا توجد نتائج';

  @override
  String get northAmerica => 'أمريكا الشمالية (ISNA)';

  @override
  String get noTafsirAvailable => 'لا يوجد تفسير متاح لهذه الآية';

  @override
  String noteTimeDaysAgo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منذ $countString يوماً',
      few: 'منذ $countString أيام',
      two: 'منذ يومين',
      one: 'منذ يوم',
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
      other: 'منذ $countString شهراً',
      few: 'منذ $countString أشهر',
      two: 'منذ شهرين',
      one: 'الشهر الماضي',
    );
    return '$_temp0';
  }

  @override
  String get noteTimeToday => 'اليوم';

  @override
  String noteTimeWeeksAgo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'منذ $countString أسبوعاً',
      few: 'منذ $countString أسابيع',
      two: 'منذ أسبوعين',
      one: 'منذ أسبوع',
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
      other: 'منذ $countString عاماً',
      few: 'منذ $countString أعوام',
      two: 'منذ عامين',
      one: 'العام الماضي',
    );
    return '$_temp0';
  }

  @override
  String get noteTimeYesterday => 'أمس';

  @override
  String get noTranslationAvailable => 'لا توجد ترجمة متاحة لهذه الآية';

  @override
  String get nowActive => 'نشط الآن';

  @override
  String get onboardingFinishAction => 'ابدأ';

  @override
  String get onboardingFinishPreviewUnavailable =>
      'حدّد موقعك لمعاينة مواقيت اليوم.';

  @override
  String get onboardingFinishSubtitle =>
      'مواقيت صلاتك جاهزة. يمكنك تعديل أي إعداد لاحقًا من الإعدادات.';

  @override
  String get onboardingFinishTitle => 'كل شيء جاهز';

  @override
  String get onboardingLanguageArabic => 'العربية';

  @override
  String get onboardingLanguageEnglish => 'English';

  @override
  String get onboardingLanguageStepHint =>
      'اختر اللغة التي تفضّلها للقوائم والعناوين.';

  @override
  String get onboardingLocationTipSubtitle =>
      'نستخدم مدينتك فقط لحساب مواقيت الصلاة بدقة. يُخزَّن موقعك على هذا الجهاز.';

  @override
  String get onboardingOpenSetupAction => 'فتح الإعداد';

  @override
  String get onboardingRerunSubtitle =>
      'أعد خطوات اللغة والموقع ومواقيت الصلاة والتنبيهات.';

  @override
  String get onboardingRerunTitle => 'إعادة الإعداد';

  @override
  String get onboardingSetUpLater => 'الإعداد لاحقًا';

  @override
  String get onboardingStepFinish => 'جاهز للبدء';

  @override
  String onboardingStepFinishSubtitle(String appName) {
    return 'راجع جدول اليوم وابدأ استخدام $appName.';
  }

  @override
  String get onboardingStepIqamah => 'فواصل الإقامة';

  @override
  String get onboardingStepIqamahSubtitle =>
      'الدقائق بعد الأذان حتى الإقامة لكل صلاة.';

  @override
  String get onboardingStepLanguage => 'اللغة';

  @override
  String get onboardingStepLanguageSubtitle => 'اختر كيف تريد استخدام التطبيق.';

  @override
  String get onboardingStepLocation => 'موقعك';

  @override
  String get onboardingStepLocationSubtitle =>
      'حدّد مدينتك لتطابق مواقيت الصلاة مكانك.';

  @override
  String get onboardingStepNotifications => 'التنبيهات';

  @override
  String get onboardingStepNotificationsSubtitle =>
      'اختر صوت الأذان وكيفية ظهور التنبيهات.';

  @override
  String get onboardingStepPrayerTimes => 'مواقيت الصلاة';

  @override
  String get onboardingStepPrayerTimesSubtitle => 'طريقة الحساب وتنسيق الوقت.';

  @override
  String get onboardingStepTheme => 'المظهر';

  @override
  String get onboardingStepThemeSubtitle => 'لوحة الألوان وحجم نص الواجهة.';

  @override
  String get onboardingStepWelcome => 'مرحبًا';

  @override
  String onboardingStepWelcomeSubtitle(String appName) {
    return 'إعداد سريع لتخصيص $appName لك.';
  }

  @override
  String get onboardingWelcomeSubtitle =>
      'سنساعدك على ضبط مواقيت الصلاة والتنبيهات والمظهر في خطوات موجّهة.';

  @override
  String get onboardingWelcomeTipSubtitle =>
      'يمكنك مراجعة أي من هذه الخيارات لاحقًا من الإعدادات.';

  @override
  String onboardingWelcomeTitle(String appName) {
    return 'مرحبًا بك في $appName';
  }

  @override
  String get onTime => 'في وقتها';

  @override
  String get onTimePrayersLast30Days => 'الصلاة المنتظمة (لآخر ٣٠ يومًا)';

  @override
  String get onTimePrayersLast365Days => 'الصلاة المنتظمة (لآخر ٣٦٥ يومًا)';

  @override
  String get onTimePrayersLast7Days => 'الصلاة المنتظمة (لآخر ٧ أيام)';

  @override
  String get onTimePrayersToday => 'الصلاة المنتظمة (اليوم)';

  @override
  String get onTimeRate => 'نسبة الانتظام';

  @override
  String get openFolder => 'فتح المجلد';

  @override
  String get openFolderFailed => 'تعذر فتح المجلد';

  @override
  String get optionalHint => 'اختياري';

  @override
  String get or => 'أو';

  @override
  String get orange => 'برتقالي';

  @override
  String get other => 'أخرى';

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

    return 'صفحة $pageString • الجزء $juzString';
  }

  @override
  String pageLabel(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'صفحة $pageString';
  }

  @override
  String get pageNotFound => 'الصفحة غير موجودة';

  @override
  String get pageNotFoundDescription =>
      'هذه الصفحة غير موجودة. يرجى العودة إلى الصفحة الرئيسية.';

  @override
  String get parametersSavedDescription => 'حُفظت إعداداتك المخصصة بنجاح.';

  @override
  String get parametersSavedTitle => 'حُفظت الإعدادات';

  @override
  String get performanceIndicator => 'مؤشر الأداء';

  @override
  String get placeholdersHint =>
      'يمكن ضبط المذهب والخيارات الأخرى لاحقًا. هذه المدخلات مؤقتة.';

  @override
  String get playerAnalytics => 'إحصاءات الصلاة';

  @override
  String get pleaseSelectMethod => 'يرجى اختيار طريقة الحساب.';

  @override
  String get prayer => 'الصلاة';

  @override
  String get prayerAlertDismiss => 'إغلاق';

  @override
  String get prayerLocationRequiredAction => 'فتح إعدادات الموقع';

  @override
  String get prayerLocationRequiredSubtitle =>
      'تحتاج أوقات الصلاة إلى إحداثيات موقعك. افتح إعدادات الموقع لاختيار مدينة على الخريطة أو إدخال الإحداثيات يدويًا.';

  @override
  String get prayerLocationRequiredTitle => 'حدّد موقعك';

  @override
  String get prayerMethodRequiredSubtitle =>
      'لا تتضمن الطريقة المحفوظة زاويتي الفجر والعشاء، لذلك يتعذر حساب أوقات الصلاة. افتح إعدادات الصلاة واختر طريقة.';

  @override
  String get prayerMethodRequiredTitle => 'اختر طريقة الحساب';

  @override
  String get prayerSettingsSubtitle => 'إعدادات الصلاة ومواقيتها ومتابعتها.';

  @override
  String get prayerSettingsTitle => 'إعدادات الصلاة';

  @override
  String get prayerTimeAdjustmentsTitle => 'تعديلات مواقيت الصلاة (بالدقائق)';

  @override
  String get prayerTimes => 'مواقيت الصلاة';

  @override
  String get prayerTrackerSubtitle =>
      'تتبع صلواتك وحافظ على انتظامك، انقر على صلاة لتسجيلها كمكتملة.';

  @override
  String get prayerTrackerTitle => 'متابعة الصلاة';

  @override
  String get prepareForPrayer => 'تجهز للصلاة.';

  @override
  String get previewFailed => 'تعذر تشغيل المعاينة. حاول مرة أخرى.';

  @override
  String get previewListen => 'معاينة';

  @override
  String get qatar => 'قطر';

  @override
  String get quran => 'القرآن الكريم';

  @override
  String quranAyahSearchPreviewTruncated(String preview) {
    return '$preview...';
  }

  @override
  String get quranDoublePageWidthFallback =>
      'العرض غير كافٍ لصفحتين — يُعرض صفحة واحدة.';

  @override
  String get quranLayoutDoublePage => 'صفحتان';

  @override
  String get quranLayoutStudyMode => 'وضع الدراسة';

  @override
  String get quranStudyDismissSelection => 'إلغاء تحديد الآية';

  @override
  String get quranNoMatchingReciters => 'لا يوجد قراء مطابقون';

  @override
  String get quranPlayAyah => 'تشغيل هذه الآية';

  @override
  String get quranPlayRange => 'تشغيل مقطع…';

  @override
  String get quranPlaySelection => 'تشغيل المحدد';

  @override
  String get quranPlaySurah => 'تشغيل هذه السورة';

  @override
  String get quranRangeChooseSyncedReciter => 'اختر قارئًا متزامنًا';

  @override
  String get quranRangeFirstAyah => 'الآية الأولى';

  @override
  String get quranRangeFrom => 'من — السورة والآية';

  @override
  String get quranRangeFromAyah => 'من — الآية';

  @override
  String get quranRangeFromShort => 'من';

  @override
  String get quranRangeFromSurah => 'من — السورة';

  @override
  String get quranRangeHizbBoundsNotFound => 'تعذّر تحميل حدود الحزب';

  @override
  String get quranRangeHizbNotFound => 'تعذّر تحديد الحزب لهذه الآية';

  @override
  String get quranRangeJuzBoundsNotFound => 'تعذّر تحميل حدود الجزء';

  @override
  String get quranRangeJuzNotFound => 'تعذّر تحديد الجزء لهذه الآية';

  @override
  String get quranRangeLastAyah => 'الآية الأخيرة';

  @override
  String get quranRangeModeLabel => 'نهاية التشغيل';

  @override
  String get quranRangePlay => 'تشغيل المدى';

  @override
  String get quranRangePresetAyah => 'هذه الآية';

  @override
  String get quranRangePresetContinueFromHere => 'من هنا فصاعدًا';

  @override
  String get quranRangePresetCustom => 'مخصص';

  @override
  String get quranRangePresetFailed => 'تعذّر تطبيق هذا الاختيار للمدى';

  @override
  String get quranRangePresetHizb => 'هذا الحزب';

  @override
  String get quranRangePresetJuz => 'هذا الجزء';

  @override
  String get quranRangePresetSurah => 'هذه السورة';

  @override
  String quranRangeRepeatChip(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '×$countString';
  }

  @override
  String get quranRangeRepeatEachAyah => 'كرّر كل آية';

  @override
  String get quranRangeRepeatOnce => 'مرة واحدة';

  @override
  String get quranRangeRepeatSelection => 'كرّر المدى';

  @override
  String quranRangeRepeatTimes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString مرات';
  }

  @override
  String get quranRangeRepeatTwice => 'مرتان';

  @override
  String get quranRangeRequiresTimedReciter =>
      'اختر قارئًا متزامنًا لتشغيل مدى الآيات هذا';

  @override
  String get quranRangeSuggestedHint =>
      'اقتراح من موضع قراءتك الحالي. يُحفظ المدى عند تشغيله.';

  @override
  String get quranRangeTitle => 'المدى والتكرار';

  @override
  String get quranRangeTo => 'إلى — السورة والآية';

  @override
  String get quranRangeToAyah => 'إلى — الآية';

  @override
  String get quranRangeToShort => 'إلى';

  @override
  String get quranRangeToSurah => 'إلى — السورة';

  @override
  String get quranRecitationApply => 'تطبيق';

  @override
  String get quranRecitationAutoScroll => 'متابعة التلاوة';

  @override
  String get quranRecitationAutoScrollDesc =>
      'يُحرّك صفحة المصحف تلقائيًا لتتبّع موضع التلاوة.';

  @override
  String get quranRecitationCancel => 'إلغاء';

  @override
  String get quranRecitationClosePlayer => 'إغلاق المشغّل';

  @override
  String get quranRecitationComingSoon => 'تشغيل التلاوة قريباً';

  @override
  String get quranRecitationDownloading => 'جارٍ التخزين…';

  @override
  String get quranRecitationInitializationFailed =>
      'تعذّر تحميل التلاوة المحفوظة';

  @override
  String get quranRecitationRetryInitialization => 'إعادة المحاولة';

  @override
  String get quranRecitationEnded => 'انتهى';

  @override
  String get quranRecitationGoToQuran => 'الانتقال إلى القرآن';

  @override
  String get quranRecitationHighlight => 'تظليل الآية';

  @override
  String get quranRecitationHighlightAutoDisabled =>
      'تم إيقاف التظليل والتمرير التلقائي لهذه الرواية';

  @override
  String get quranRecitationHighlightAutoEnabled =>
      'تم تفعيل التظليل والتمرير التلقائي لهذه الرواية';

  @override
  String get quranRecitationHighlightDesc =>
      'يُظلّل الآية الجاري تشغيلها في المصحف.';

  @override
  String get quranRecitationHighlightNonHafsWarning =>
      'قد لا يكون تظليل الآيات دقيقاً لهذه الرواية.';

  @override
  String get quranRecitationNext => 'التالي';

  @override
  String get quranRecitationNextAyah => 'الآية التالية';

  @override
  String get quranRecitationNextSurah => 'السورة التالية';

  @override
  String get quranRecitationNoTiming =>
      'تشغيل الآيات منفردة غير متاح لهذا القارئ';

  @override
  String get quranRecitationOfflineAutoSave => 'الحفظ أثناء الاستماع';

  @override
  String get quranRecitationOfflineAutoSaveOffHint =>
      'يمكنك الاستماع عبر الإنترنت. استخدم «حفظ دون اتصال» للسورة الحالية.';

  @override
  String get quranRecitationOfflineAutoSaveOnHint =>
      'تُحفظ التلاوات تلقائيًا أثناء الاستماع.';

  @override
  String get quranRecitationOfflineDelete => 'حذف التلاوة';

  @override
  String quranRecitationOfflineDeleteConfirm(int count, String size) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستُحذف $countString تلاوة ($size).',
      many: 'ستُحذف $countString تلاوة ($size).',
      few: 'ستُحذف $countString تلاوات ($size).',
      two: 'ستُحذف تلاوتان ($size).',
      one: 'ستُحذف تلاوة واحدة ($size).',
    );
    return '$_temp0 يمكنك الاستماع إليها عبر الإنترنت في أي وقت.';
  }

  @override
  String quranRecitationOfflineDeleteFailed(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعذر حذف $countString تلاوة. ستبقى محددة لإعادة المحاولة.',
      few: 'تعذر حذف $countString تلاوات. ستبقى محددة لإعادة المحاولة.',
      two: 'تعذر حذف تلاوتين. ستبقيان محددتين لإعادة المحاولة.',
      one: 'تعذر حذف تلاوة واحدة. ستبقى محددة لإعادة المحاولة.',
    );
    return '$_temp0';
  }

  @override
  String get quranRecitationOfflineDeleteSelected => 'حذف المحدد';

  @override
  String get quranRecitationOfflineDeleteTitle => 'الحذف من هذا الجهاز؟';

  @override
  String get quranRecitationOfflineEmpty =>
      'لا توجد تلاوات محفوظة بعد. عند تفعيل الحفظ تبقى كل سورة تشغّلها على هذا الجهاز وتعمل دون إنترنت.';

  @override
  String quranRecitationOfflineFileCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString ملف',
      many: '$countString ملفًا',
      few: '$countString ملفات',
      two: 'ملفان',
      one: 'ملف واحد',
      zero: 'لا ملفات',
    );
    return '$_temp0';
  }

  @override
  String get quranRecitationOfflineFiles => 'التلاوات المحفوظة';

  @override
  String get quranRecitationOfflineInFolder => 'في هذا المجلد';

  @override
  String get quranRecitationOfflineOpenFolder => 'فتح المجلد';

  @override
  String get quranRecitationOfflinePlaybackStops =>
      'سيتوقف التشغيل قبل إزالة الملف.';

  @override
  String get quranRecitationOfflineReciter => 'القارئ';

  @override
  String get quranRecitationOfflineRiwayah => 'الرواية';

  @override
  String get quranRecitationOfflineSelectAll => 'تحديد الكل';

  @override
  String quranRecitationOfflineSelected(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString محدد';
  }

  @override
  String get quranRecitationOfflineSize => 'الحجم';

  @override
  String get quranRecitationOfflineStorageUsed => 'التخزين المستخدم';

  @override
  String get quranRecitationOfflineSurah => 'السورة';

  @override
  String get quranRecitationOfflineSubtitle => 'التلاوات المحفوظة';

  @override
  String get quranRecitationOpenPlayer => 'فتح المشغّل';

  @override
  String get quranRecitationPause => 'إيقاف مؤقت';

  @override
  String get quranRecitationPlay => 'تشغيل';

  @override
  String quranRecitationPlaybackFailed(String error) {
    return 'فشل التشغيل: $error';
  }

  @override
  String get quranRecitationPrevious => 'السابق';

  @override
  String get quranRecitationPreviousAyah => 'الآية السابقة';

  @override
  String get quranRecitationPreviousSurah => 'السورة السابقة';

  @override
  String get quranRecitationRangeRepeat => 'المدى والتكرار';

  @override
  String quranRecitationPlaysRemaining(int remaining) {
    final intl.NumberFormat remainingNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String remainingString = remainingNumberFormat.format(remaining);

    String _temp0 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '$remainingString تشغيلات متبقية',
      two: 'تشغيلان متبقيان',
      one: 'تشغيل واحد متبقٍ',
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

    return '$currentString من $totalString';
  }

  @override
  String get quranRecitationRepeatScopeEachAyah => 'تكرار كل آية';

  @override
  String get quranRecitationRepeatScopeSelection => 'تكرار المدى كاملًا';

  @override
  String get quranRecitationSeekBarLabel => 'موضع التلاوة';

  @override
  String get quranRecitationSavedOffline => 'محفوظ دون اتصال';

  @override
  String get quranRecitationSaveOffline => 'حفظ دون اتصال';

  @override
  String get quranRecitationSavingOffline => 'جارٍ الحفظ…';

  @override
  String quranRecitationSelectionLoopProgress(int current, int total) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'تكرار $currentString من $totalString';
  }

  @override
  String quranRecitationSleepAfter(String minutes) {
    return 'بعد $minutes دقيقة';
  }

  @override
  String get quranRecitationSleepEndOfAyah => 'نهاية الآية الحالية';

  @override
  String get quranRecitationSleepEndOfRange => 'نهاية المدى';

  @override
  String get quranRecitationSleepEndOfSurah => 'نهاية السورة';

  @override
  String get quranRecitationSleepOff => 'إيقاف';

  @override
  String get quranRecitationSleepTimer => 'مؤقّت النوم';

  @override
  String get quranRecitationStop => 'إيقاف';

  @override
  String get quranRecitationSwitchReciter => 'تبديل القارئ';

  @override
  String get quranRecitationUnavailable => 'لا يوجد قارئ متاح للتشغيل';

  @override
  String get quranRecitationVolume => 'مستوى الصوت';

  @override
  String get quranReciterFilterDownloaded => 'المحفوظة';

  @override
  String get quranReciterFilters => 'تصفية';

  @override
  String quranReciterRiwayahCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString روايات';
  }

  @override
  String get quranReciterRiwayahTitle => 'القارئ والرواية';

  @override
  String quranReciterRiwayahUpgraded(String riwayah) {
    return 'هذه الرواية لا تدعم تتبع الآيات. تم التبديل إلى $riwayah.';
  }

  @override
  String get quranReciterSearchHint => 'ابحث عن قارئ…';

  @override
  String get quranReciterStyleMujawwad => 'مجوّد';

  @override
  String get quranReciterStyleMurattal => 'مرتل';

  @override
  String get quranReciterSurahOnly => 'تشغيل السورة فقط';

  @override
  String get quranReciterTimed => 'متزامن';

  @override
  String get quranSelectReciter => 'اختر القارئ';

  @override
  String quranSurahLabel(String surah) {
    return 'سورة $surah';
  }

  @override
  String get quranTextSize => 'حجم نص القرآن';

  @override
  String get quranTextSizeIndependentNote =>
      'حجم قراءة القرآن مستقل عن تحجيم التطبيق والنظام.';

  @override
  String get quranTextSizePreview => 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';

  @override
  String get quranTextSizePreviewLabel => 'معاينة';

  @override
  String quranTranslationQuoted(String translation) {
    return '\"$translation\"';
  }

  @override
  String get quranZoomFillWidth => 'ملء';

  @override
  String get quranZoomFillWidthHint =>
      'بعد الملاءمة قد تحتاج الصفحة إلى التمرير عمودياً لتكبير أكبر.';

  @override
  String get quranZoomFitPage => 'ملاءمة';

  @override
  String quranZoomPercent(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return '$percentString٪';
  }

  @override
  String get quranZoomReset => 'إعادة إلى الملاءمة';

  @override
  String get red => 'أحمر';

  @override
  String get reflectionPlaceholder => 'اكتب خاطرتك حول هذه الآية...';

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
      other: '$surahCountString سورة',
      many: '$surahCountString سورة',
      few: '$surahCountString سور',
      two: 'سورتين',
      one: 'سورة واحدة',
    );
    String _temp1 = intl.Intl.pluralLogic(
      surahCount,
      locale: localeName,
      other: '$surahCountString سورة',
      many: '$surahCountString سورة',
      few: '$surahCountString سور',
      two: 'سورتين',
      one: 'سورة واحدة',
    );
    String _temp2 = intl.Intl.pluralLogic(
      surahCount,
      locale: localeName,
      other: '$surahCountString سورة',
      many: '$surahCountString سورة',
      few: '$surahCountString سور',
      two: 'سورتين',
      one: 'سورة واحدة',
    );
    String _temp3 = intl.Intl.pluralLogic(
      surahCount,
      locale: localeName,
      other: '$surahCountString سورة',
      many: '$surahCountString سورة',
      few: '$surahCountString سور',
      two: 'سورتين',
      one: 'سورة واحدة',
    );
    String _temp4 = intl.Intl.pluralLogic(
      surahCount,
      locale: localeName,
      other: '$surahCountString سورة',
      many: '$surahCountString سورة',
      few: '$surahCountString سور',
      two: 'سورتين',
      one: 'سورة واحدة',
    );
    String _temp5 = intl.Intl.pluralLogic(
      noteCount,
      locale: localeName,
      other: '$noteCountString خاطرة في $_temp0',
      many: '$noteCountString خاطرة في $_temp1',
      few: '$noteCountString خواطر في $_temp2',
      two: 'خاطرتان في $_temp3',
      one: 'خاطرة واحدة في $_temp4',
      zero: 'لا خواطر',
    );
    return '$_temp5';
  }

  @override
  String get remembrance => 'الأذكار';

  @override
  String get resetCompleteDescription =>
      'أُعيدت الإعدادات إلى القيم الافتراضية.';

  @override
  String get resetCompleteTitle => 'أُعيد ضبط الإعدادات';

  @override
  String get resetToDefaults => 'إعادة الضبط للوضع الافتراضي';

  @override
  String get rose => 'وردي';

  @override
  String get save => 'حفظ';

  @override
  String get saveParameters => 'حفظ الإعدادات';

  @override
  String scheduleAlertEventAdhan(String prayer) {
    return 'أذان $prayer';
  }

  @override
  String scheduleAlertEventIqamah(String prayer) {
    return 'إقامة $prayer';
  }

  @override
  String scheduleAlertEventSunnah(String prayer) {
    return '$prayer';
  }

  @override
  String get scheduleAlertIqamahSound => 'صوت';

  @override
  String get scheduleAlertIqamahSoundHint => 'تشغيل التنبيه عند حلول الوقت';

  @override
  String get scheduleAlertNotify => 'تنبيه';

  @override
  String get scheduleAlertNotifyHint => 'إشعار بدون صوت';

  @override
  String get scheduleAlertOff => 'صامت';

  @override
  String get scheduleAlertOffHint => 'بدون تنبيه لهذا الوقت';

  @override
  String scheduleAlertPickerTitle(String event) {
    return 'تنبيه $event';
  }

  @override
  String get scheduleAlertSound => 'أذان';

  @override
  String get scheduleAlertSoundHint => 'تشغيل الأذان عند حلول الوقت';

  @override
  String get scrollMoreHint => 'المزيد بالأسفل';

  @override
  String get searchForMore => 'ابحث للمزيد من الخيارات';

  @override
  String get searchingPlace => 'البحث عن موقع';

  @override
  String get searchPlaceAction => 'بحث';

  @override
  String get searchPlaceLabel => 'البحث عن موقع';

  @override
  String get searchPlaceQueryHint => 'مدينة أو منطقة أو عنوان';

  @override
  String get searchQuran => 'ابحث في القرآن...';

  @override
  String get searchYourReflections => 'ابحث في خواطرك';

  @override
  String get selectAyahToSeeContent => 'اختر آية لعرض المحتوى.';

  @override
  String get selectVerseToAddReflection => 'يرجى اختيار آية لإضافة خاطرة';

  @override
  String get settings => 'الإعدادات';

  @override
  String get setupPrayerSettingsSubtitle =>
      'سنرشدك عبر خطوات سريعة. يمكنك تغيير هذه لاحقًا من الإعدادات.';

  @override
  String get setupPrayerSettingsTitle => 'لنضبط إعدادات الصلاة';

  @override
  String get setupPreferences => 'لنقم بضبط تفضيلاتك.';

  @override
  String get shareAppName => 'اسم التطبيق';

  @override
  String get shareAttributionPrefix => 'بإستخدام';

  @override
  String get shareBasmalah => 'البسملة';

  @override
  String shareByApp(String appName) {
    return 'بإستخدام $appName';
  }

  @override
  String get shareClipboardInstallHint =>
      'ثبّت wl-clipboard (Wayland) أو xclip (X11) لنسخ الصور';

  @override
  String get shareCopyImage => 'نسخ الصورة';

  @override
  String get shareCouldNotCreateImage => 'تعذر إنشاء الصورة';

  @override
  String shareExportFailed(String error) {
    return 'فشل التصدير: $error';
  }

  @override
  String shareFailedToLoadPage(String error) {
    return 'فشل تحميل الصفحة: $error';
  }

  @override
  String get shareImageCopied => 'تم نسخ الصورة إلى الحافظة';

  @override
  String shareImageCopyFailed(String error) {
    return 'تعذر نسخ الصورة: $error';
  }

  @override
  String get shareImageSavedTitle => 'تم حفظ الصورة';

  @override
  String get shareIncludeInImage => 'تضمين في الصورة';

  @override
  String get sharePreserveLineBreaks => 'فواصل أسطر المصحف';

  @override
  String get sharePreview => 'معاينة';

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

    return 'النطاق في الصفحة $pageString';
  }

  @override
  String shareRangeSingleDescription(String reference, String verseCount) {
    return '$reference ($verseCount)';
  }

  @override
  String get shareSaveImage => 'حفظ الصورة';

  @override
  String get shareSurahHeader => 'رأس السورة';

  @override
  String shareVerseCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString آية',
      many: '$countString آية',
      few: '$countString آيات',
      two: 'آيتان',
      one: 'آية واحدة',
    );
    return '$_temp0';
  }

  @override
  String get shareVerses => 'مشاركة الآيات';

  @override
  String get shortcutCategoryFortress => 'حصن المسلم';

  @override
  String get shortcutCategoryGlobal => 'عام';

  @override
  String get shortcutCategoryHadith => 'الأحاديث';

  @override
  String get shortcutCategoryQuran => 'القرآن';

  @override
  String get shortcutFocusSearchDescription =>
      'فتح أو التركيز على حقل البحث في القرآن والحديث وحصن المسلم.';

  @override
  String get shortcutFocusSearchLabel => 'التركيز على البحث';

  @override
  String get shortcutFocusSearchUnavailable => 'البحث غير متاح في هذه الشاشة.';

  @override
  String get shortcutFortressCountDescription =>
      'تقليل عداد التكرار أثناء القراءة المركّزة.';

  @override
  String get shortcutFortressCountLabel => 'عدّ الذكر';

  @override
  String get shortcutFortressThikrNextDescription =>
      'الانتقال إلى الذكر التالي أثناء القراءة المركّزة.';

  @override
  String get shortcutFortressThikrNextLabel => 'الذكر التالي';

  @override
  String get shortcutFortressThikrPrevDescription =>
      'العودة إلى الذكر السابق أثناء القراءة المركّزة.';

  @override
  String get shortcutFortressThikrPrevLabel => 'الذكر السابق';

  @override
  String get shortcutHadithResultNextDescription =>
      'اختيار الحديث التالي في قائمة النتائج.';

  @override
  String get shortcutHadithResultNextLabel => 'الحديث التالي';

  @override
  String get shortcutHadithResultPrevDescription =>
      'اختيار الحديث السابق في قائمة النتائج.';

  @override
  String get shortcutHadithResultPrevLabel => 'الحديث السابق';

  @override
  String get shortcutOpenSettingsDescription => 'الانتقال إلى شاشة الإعدادات.';

  @override
  String get shortcutOpenSettingsLabel => 'فتح الإعدادات';

  @override
  String get shortcutQuranAyahNextDescription =>
      'اختيار الآية التالية في وضع الدراسة.';

  @override
  String get shortcutQuranAyahNextLabel => 'الآية التالية';

  @override
  String get shortcutQuranAyahPrevDescription =>
      'اختيار الآية السابقة في وضع الدراسة.';

  @override
  String get shortcutQuranAyahPrevLabel => 'الآية السابقة';

  @override
  String get shortcutQuranPageNextDescription =>
      'الانتقال إلى صفحة المصحف التالية (اتجاه القراءة).';

  @override
  String get shortcutQuranPageNextLabel => 'الصفحة التالية';

  @override
  String get shortcutQuranPageNextSpaceDescription =>
      'الانتقال إلى صفحة المصحف التالية.';

  @override
  String get shortcutQuranPageNextSpaceLabel => 'الصفحة التالية (مسافة)';

  @override
  String get shortcutQuranPagePrevDescription =>
      'العودة إلى صفحة المصحف السابقة.';

  @override
  String get shortcutQuranPagePrevLabel => 'الصفحة السابقة';

  @override
  String get shortcutQuranZoomInDescription =>
      'تكبير صفحة المصحف (يعمل أيضاً Ctrl/⌘ مع التمرير). التمرير العمودي فقط عند الحاجة.';

  @override
  String get shortcutQuranZoomInLabel => 'تكبير';

  @override
  String get shortcutQuranZoomOutDescription => 'تصغير صفحة المصحف.';

  @override
  String get shortcutQuranZoomOutLabel => 'تصغير';

  @override
  String get shortcutQuranZoomResetDescription =>
      'إعادة تكبير المصحف إلى حجم النص المحفوظ.';

  @override
  String get shortcutQuranZoomResetLabel => 'إعادة التكبير';

  @override
  String get shortcutToggleLocaleDescription =>
      'التبديل بين الإنجليزية والعربية.';

  @override
  String get shortcutToggleLocaleLabel => 'تبديل اللغة';

  @override
  String get shortcutToggleThemeDescription =>
      'التبديل بين الوضع الفاتح والداكن.';

  @override
  String get shortcutToggleThemeLabel => 'تبديل المظهر';

  @override
  String get signedExampleHint => '20 أو -10';

  @override
  String get singapore => 'سنغافورة';

  @override
  String get skip => 'تخطي';

  @override
  String get slate => 'رمادي';

  @override
  String get sourceLabel => 'المصدر:';

  @override
  String get status => 'الحالة';

  @override
  String get stone => 'حجر';

  @override
  String streakInDays(int streak) {
    final intl.NumberFormat streakNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String streakString = streakNumberFormat.format(streak);

    String _temp0 = intl.Intl.pluralLogic(
      streak,
      locale: localeName,
      other: '$streakString يومًا',
      many: '$streakString يومًا',
      few: '$streakString أيام',
      two: 'يومان',
      one: 'يوم واحد',
      zero: '٠ أيام',
    );
    return '$_temp0';
  }

  @override
  String get studyMode => 'وضع الدراسة';

  @override
  String get studyTabCurrentAyah => 'الآية الحالية';

  @override
  String get studyTabMyReflections => 'خواطري';

  @override
  String sunnahAlertTitle(String prayer) {
    return '$prayer';
  }

  @override
  String get sunnahOsNotificationBody => 'حان وقت صلاة السنة.';

  @override
  String get sunnahTimes => 'أوقات السنن';

  @override
  String get sunrise => 'الشروق';

  @override
  String surahAyahInfo(String surahName, int ayahNumber) {
    final intl.NumberFormat ayahNumberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String ayahNumberString = ayahNumberNumberFormat.format(ayahNumber);

    return '$surahName • الآية $ayahNumberString';
  }

  @override
  String surahNameDefault(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'سورة $numberString';
  }

  @override
  String get tafsir => 'التفسير';

  @override
  String get tehran => 'طهران';

  @override
  String get timeSectionSubtitle => 'إعداد طريقة الحساب وتنسيق الوقت والإقامة.';

  @override
  String get timeSectionTitle => 'مواقيت الصلاة';

  @override
  String get timezone => 'المنطقة الزمنية';

  @override
  String get todayAchievement => 'صلوات اليوم';

  @override
  String get todaysSchedule => 'جدول اليوم';

  @override
  String get toggleArabic => 'بدّل اللغة';

  @override
  String get total => 'الإجمالي';

  @override
  String get translation => 'الترجمة';

  @override
  String get trayHideApp => 'إخفاء تَوَّاق';

  @override
  String trayNextPrayerStatus(String prayer, String time, String remaining) {
    return 'التالي: $prayer · $time · بعد $remaining';
  }

  @override
  String get trayQuit => 'إنهاء';

  @override
  String get trayShowApp => 'إظهار تَوَّاق';

  @override
  String get trayStopAdhan => 'إيقاف الأذان';

  @override
  String get tryDifferentSearchTerm => 'جرب مصطلح بحث مختلف';

  @override
  String get turkiye => 'تركيا (ديانت)';

  @override
  String get typographySectionSubtitle =>
      'اضبط حجم نص الواجهة وحجم قراءة القرآن بشكل منفصل.';

  @override
  String get typographySectionTitle => 'النص والتحجيم';

  @override
  String get ummAlQura => 'جامعة أم القرى';

  @override
  String get unavailableShort => '—';

  @override
  String get unknownLocation => 'موقع غير معروف';

  @override
  String get unlockToEditCoordinates => 'افتح القفل لتعديل الإحداثيات';

  @override
  String get use24HourFormat => 'استخدام نظام ٢٤ ساعة';

  @override
  String get useDeviceLocation => 'استخدام موقع الجهاز';

  @override
  String get useMyLocation => 'استخدم موقعي الحالي';

  @override
  String get useSystemTimezone => 'استخدام المنطقة الزمنية للنظام';

  @override
  String get violet => 'بنفسجي';

  @override
  String get weekly => 'أسبوعي';

  @override
  String get welcomeToApp => 'مرحبًا بك في التطبيق!';

  @override
  String get yearly => 'سنوي';

  @override
  String get yellow => 'أصفر';

  @override
  String get zinc => 'الخارصين';

  @override
  String get onboardingSaveFailed =>
      'تعذّر حفظ الإعداد. خياراتك ما زالت هنا؛ حاول مرة أخرى.';

  @override
  String get saving => 'جارٍ الحفظ…';

  @override
  String onboardingStepCount(int current, int total) {
    final intl.NumberFormat currentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String currentString = currentNumberFormat.format(current);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'الخطوة $currentString من $totalString';
  }

  @override
  String get themeModeLabel => 'وضع المظهر';

  @override
  String get systemThemeLabel => 'النظام';

  @override
  String get notesSavePending => 'تغييرات غير محفوظة';

  @override
  String get notesSaveSucceeded => 'تم الحفظ';

  @override
  String get notesSaveFailed => 'تعذّر حفظ التأمل. حاول مرة أخرى.';

  @override
  String get quranNavigation => 'المزيد من أدوات القرآن';

  @override
  String get backToReading => 'العودة إلى القراءة';

  @override
  String get retryAction => 'إعادة المحاولة';

  @override
  String get desktopAutostartRegistrationHint =>
      'يسجّل توّاق للتشغيل التلقائي عبر XDG. يجب أن تدعم جلسة سطح المكتب تشغيل هذه التسجيلات؛ قد لا تفعل جلسات Hyprland المباشرة ذلك. التسجيل لا يؤكّد التشغيل عند الدخول.';

  @override
  String get fortressBackToCatalog => 'العودة إلى الأبواب';

  @override
  String get advancedLocationOptions => 'خيارات الموقع المتقدمة';

  @override
  String get deviceLocationUnavailable =>
      'موقع الجهاز غير متاح. اختر مدينة أو أدخل الإحداثيات، أو أعد فحص الخدمة.';

  @override
  String get deviceLocationTimedOut =>
      'انتهت مهلة تحديد الموقع. حاول مجددًا أو اختر مدينة.';

  @override
  String get checkingDeviceLocation => 'جارٍ فحص خدمة موقع الجهاز…';

  @override
  String get quranRecitationDurationUnknown => 'المدة غير متاحة';

  @override
  String get hadithRequestFailed =>
      'تعذر تحميل الحديث. تحقق من الاتصال ثم حاول مرة أخرى.';

  @override
  String get hadithBookmarkFailed =>
      'تعذر حفظ العلامة المرجعية. حاول مرة أخرى.';

  @override
  String get hadithClearRecentsConfirm => 'مسح جميع عمليات البحث الأخيرة؟';

  @override
  String get quitSaveFailed =>
      'تعذر حفظ التأمل. لا يزال تواق مفتوحًا، والمسودة محفوظة في المحرر.';

  @override
  String get quitRetry => 'الحفظ والخروج مجددًا';

  @override
  String get clearSearchAction => 'مسح البحث';

  @override
  String get quranUnifiedSearchHint => 'سورة، جزء، حزب، صفحة، أو آية…';

  @override
  String get quranUnifiedSearchHelp =>
      'ابحث بالاسم أو بنص القرآن. جرّب «جزء ٣» أو «حزب ٧» أو «صفحة ٥٠» أو «٢:٢٥٥».';

  @override
  String get quranSearchSurahs => 'السور';

  @override
  String get quranSearchJuzs => 'الأجزاء';

  @override
  String get quranSearchHizbs => 'الأحزاب';

  @override
  String get quranSearchPages => 'الصفحات';

  @override
  String get quranSearchAyahs => 'الآيات';

  @override
  String get quranSearchFailed => 'تعذّر تحميل البحث. حاول مجددًا.';

  @override
  String get hadithGrade => 'حكم المصدر';

  @override
  String get hadithRelatedSource => 'أصل مجموعة الروايات';

  @override
  String get hadithExplanationHeader => 'رواية صفحة الشرح';

  @override
  String get hadithExplanationCitation => 'الرواية الواردة في الشرح';

  @override
  String get hadithSearchRecords => 'روايات الحديث';

  @override
  String get hadithSearchProse => 'نصوص الشروح';

  @override
  String get hadithProseFiltersHint =>
      'تُحفظ مرشحات الروايات ولا تُطبق على البحث في نصوص الشروح.';

  @override
  String get hadithTypeMarfoo => 'الأحاديث المرفوعة';

  @override
  String get hadithTypeQudsi => 'الأحاديث القدسية';

  @override
  String get hadithTypeCompanionAthar => 'آثار الصحابة';

  @override
  String get hadithTypeWithExplanation => 'روايات لها شرح';

  @override
  String get hadithTopics => 'الموضوعات';

  @override
  String get hadithStudyDesk => 'مكتب دراسة الحديث';

  @override
  String get hadithStudyDeskHint =>
      'ابحث في الأحاديث، واطّلع على مصادرها وشروحها.';

  @override
  String get hadithScholarRuling => 'حكم المحدث';

  @override
  String get hadithAsbab => 'أسباب الورود';

  @override
  String get hadithUnavailable => 'لا يشير المصدر إلى توفر هذا المحتوى.';

  @override
  String get hadithNoRemoteId =>
      'لا يتوفر معرّف مصدر لهذا الحديث المحفوظ، ولا يمكن فتح تفاصيله عن بُعد.';

  @override
  String get hadithAdvanced => 'البحث المتقدم';

  @override
  String get hadithExclude => 'الكلمات أو العبارات المستبعدة';

  @override
  String get hadithOptionalPhrase => 'عبارة اختيارية';

  @override
  String get hadithDegreeOrder => 'الترتيب حسب درجة المصدر';

  @override
  String get hadithTopicSearch => 'ابحث في الموضوعات';

  @override
  String get hadithCloseReader => 'إغلاق القارئ';

  @override
  String get hadithInvalidSearch =>
      'استخدم ٥٠٠ حرف كحد أقصى لكل حقل بحث، وأربع عبارات اختيارية.';

  @override
  String get hadithUnreadableSaved =>
      'تعذّر قراءة هذا العنصر المحفوظ. بياناته الأصلية محفوظة.';

  @override
  String get shortcutHadithFiltersLabel => 'إظهار أو إخفاء مرشحات الحديث';

  @override
  String get shortcutHadithFiltersDescription =>
      'إظهار عمود المرشحات أو فتحها في النافذة المصغرة.';

  @override
  String get shortcutHadithSearchLabel => 'التركيز على بحث الحديث';

  @override
  String get shortcutHadithSearchDescription =>
      'التركيز على حقل البحث في الحديث.';

  @override
  String get hadithSearchInterrupted =>
      'توقف البحث عند تغيير المجموعة. أعد المحاولة لإكماله.';

  @override
  String get hadithSourceUnreadable =>
      'تعذّرت قراءة استجابة المصدر. أعد المحاولة أو جرّب بحثًا آخر.';

  @override
  String get hadithRequestTimedOut => 'انتهت مهلة طلب المصدر. حاول مرة أخرى.';

  @override
  String get hadithSourceRateLimited =>
      'تحدّ الدرر من الطلبات حاليًا. حاول لاحقًا.';

  @override
  String get hadithSourceServerFailed =>
      'لم تتمكن الدرر من إكمال الطلب. حاول لاحقًا.';

  @override
  String get hadithSourceRefused =>
      'رفضت الدرر الطلب. حاول لاحقًا، أو افتح موقع الدرر في المتصفح.';

  @override
  String get hadithInauthentic => 'أحاديث لا تصح';

  @override
  String get hadithInauthenticHint =>
      'أحاديث منتشرة ذكرت الدرر السنية أنها لا تصح، مع حكم كل منها.';

  @override
  String get hadithInauthenticRuling => 'حكم الدرر السنية';

  @override
  String get hadithInauthenticHasAlternative => 'يوجد في الدرر حديث صحيح بديل';

  @override
  String get hadithInauthenticAlternatives => 'البديل الصحيح';

  @override
  String get hadithOpenOnDorar => 'فتح في موقع الدرر';

  @override
  String get hadithReferences => 'المراجع';

  @override
  String get hadithReferencesSearch => 'ابحث بالعنوان أو الاسم';

  @override
  String get hadithEditions => 'كتب الحديث';

  @override
  String get hadithEditionsHint =>
      'الطبعات التي تشير إليها أرقام الصفحات والأحاديث في الدرر السنية.';

  @override
  String get hadithExplanationSources => 'كتب الشروح';

  @override
  String get hadithExplanationSourcesHint =>
      'الكتب التي أخذت منها شروح الدرر السنية.';

  @override
  String get hadithReferenceScholars => 'المحدثون';

  @override
  String get hadithScholarBiographiesHint =>
      'تراجم مختصرة للمحدثين الذين تنقل الدرر السنية أحكامهم.';

  @override
  String get hadithBookAuthor => 'المؤلف';

  @override
  String get hadithBookEditor => 'المحقق';

  @override
  String get hadithBookPublisher => 'الناشر';

  @override
  String get hadithBookEdition => 'الطبعة';

  @override
  String get hadithBookYear => 'سنة الطبع';

  @override
  String get hadithRichContentUnavailable =>
      'النص المحفوظ متاح، لكن تعذّر استعادة المحتوى المنسق من المصدر.';

  @override
  String get hadithTargetRecords => 'حديث';

  @override
  String get hadithTargetProse => 'شرح';

  @override
  String get hadithSearchMethodHelp =>
      'جميع الكلمات: تحتوي الرواية كل كلمات البحث. أي كلمة: تحتوي واحدة على الأقل. العبارة نفسها: الكلمات بالترتيب الذي كتبته.';

  @override
  String get hadithScopeHelp =>
      '«لها شرح» يبحث في متن الروايات التي لها شرح. للبحث داخل الشرح، اختر «الشروح» من حقل البحث.';

  @override
  String get hadithDegreesHelp =>
      'هذه أحكام المحدثين في الدرر. الحكم على الإسناد يختلف عن الحكم على الحديث.';

  @override
  String get hadithExcludeHelp =>
      'اكتب الكلمات أو العبارات التي لا تريدها في النتائج.';

  @override
  String get hadithAddPhrase => 'إضافة عبارة بحث';

  @override
  String get hadithRemovePhrase => 'حذف العبارة';

  @override
  String get hadithUpdating => 'جار تحديث النتائج…';

  @override
  String get hadithDorarOrder => 'ترتيب الدرر';

  @override
  String get hadithDegreeOrderHelp =>
      'يرتب النتائج بحسب درجة المصدر كما تعرضها الدرر.';

  @override
  String get hadithSpecialistHelp =>
      'يعرض روايات تتضمن معلومات التخريج في وضع الدرر المتخصص.';

  @override
  String get hadithSimilarExplanation => 'شرح حديث مشابه';

  @override
  String get fortressExitFocus => 'الخروج من القراءة';

  @override
  String fortressCountProgress(int completed, int target) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat targetNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String targetString = targetNumberFormat.format(target);

    return '$completedString من $targetString';
  }

  @override
  String get fortressStudyPaused => 'قراءة التفاصيل · العد متوقف';

  @override
  String get fortressReachedEnd => 'وصلت إلى نهاية الباب';

  @override
  String fortressChapterProgress(int completed, int total) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'أتممت $completedString من $totalString أذكار';
  }

  @override
  String get fortressContinueUnfinished => 'إكمال الأذكار المتبقية';

  @override
  String get fortressReadAgain => 'القراءة من جديد';

  @override
  String get fortressReturnChapter => 'العودة إلى الباب';

  @override
  String get fortressUndoCount => 'التراجع عن آخر عدّة';

  @override
  String get fortressExpandDetails => 'توسيع التفاصيل';

  @override
  String get fortressRestoreDetails => 'استعادة اللوحة';

  @override
  String get fortressShareChapter => 'مشاركة الباب';

  @override
  String get fortressShareThisDhikr => 'هذا الذكر';

  @override
  String get fortressEntireChapter => 'الباب كاملًا';

  @override
  String get fortressReadingEdition => 'نسخة القراءة';

  @override
  String get fortressStudyEdition => 'نسخة الدراسة';

  @override
  String get fortressBooklet => 'كتيّب الأذكار';

  @override
  String get fortressSavePages => 'حفظ جميع الصفحات';

  @override
  String get fortressSavePdf => 'حفظ PDF';

  @override
  String get fortressCopyText => 'نسخ النص كاملًا';

  @override
  String fortressExportSummary(int pages, String format) {
    final intl.NumberFormat pagesNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pagesString = pagesNumberFormat.format(pages);

    return '$pagesString صفحة · $format';
  }

  @override
  String get fortressPreparingPdf => 'جارٍ تجهيز ملف PDF…';

  @override
  String get fortressExportTextSize => 'حجم النص';

  @override
  String fortressPagePosition(int page, int total) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'الصفحة $pageString من $totalString';
  }

  @override
  String get fortressContinued => 'يتبع';

  @override
  String get fortressExportCancelled => 'أُلغي التصدير';

  @override
  String get fortressExportFailed =>
      'تعذّر إنشاء الكتيّب. أعد المحاولة أو أزل التفاصيل غير المتاحة.';

  @override
  String get fortressExportReady => 'حُفظ الكتيّب';

  @override
  String get fortressPdfVisualNote =>
      'يحفظ PDF هذه الصفحات كصور. استخدم نسخ النص كاملًا للحصول على النص.';

  @override
  String get fortressPreparingPages => 'جارٍ إعداد الصفحات…';

  @override
  String get fortressDragBooklet => 'اسحب جميع الصفحات إلى تطبيق آخر';

  @override
  String get fortressImages => 'صور';

  @override
  String get fortressExportFormat => 'الصيغة';

  @override
  String get fortressExportScope => 'المحتوى';

  @override
  String get fortressExportEdition => 'النسخة';

  @override
  String get fortressFocusInputHint =>
      'انقر على العداد أو مساحة القراءة · مسافة / Enter للعد · ← / ↓ التالي · → / ↑ السابق · Esc للخروج';

  @override
  String get shortcutFortressUndoLabel => 'التراجع عن العد';

  @override
  String get shortcutFortressUndoDescription =>
      'التراجع عن آخر تكرار في وضع القراءة';

  @override
  String fortressItemPosition(int item, int total) {
    final intl.NumberFormat itemNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String itemString = itemNumberFormat.format(item);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'الذكر $itemString من $totalString';
  }

  @override
  String fortressItemIdentity(int item) {
    return 'الذكر $item';
  }

  @override
  String fortressExportDetailFailed(int item, String field) {
    final intl.NumberFormat itemNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String itemString = itemNumberFormat.format(item);

    return 'تعذّر تحميل $field للذكر $itemString. أعد المحاولة أو ألغِ اختيار هذا الحقل لاستبعاده.';
  }

  @override
  String get deviceTimezoneUnavailable =>
      'تعذّر تحديد المنطقة الزمنية للجهاز. أعد المحاولة أو اختر منطقة زمنية يدويًا.';

  @override
  String get alertPositionPreview => 'معاينة التنبيه';

  @override
  String get alertPositionPreviewDisabled =>
      'فعّل التنبيهات داخل التطبيق لاستخدام هذا الموضع.';

  @override
  String get hadithSavedEmptyTitle => 'لا توجد أحاديث محفوظة بعد';

  @override
  String get hadithSavedEmptyHint =>
      'استخدم زر الحفظ في الحديث للاحتفاظ به هنا.';

  @override
  String get hadithBrowseAction => 'تصفّح الأحاديث';

  @override
  String get hadithSearchEmptyHint => 'جرّب عبارة أخرى أو عدّل خيارات البحث.';

  @override
  String get hadithEditSearchAction => 'تعديل البحث';

  @override
  String get notificationsSummaryEnabled => 'مفعّل';

  @override
  String get notificationsSummaryDisabled => 'متوقف';

  @override
  String durationHoursMinutes(String hours, String minutes) {
    return '$hours س $minutes د';
  }

  @override
  String durationMinutesShort(String minutes) {
    return '$minutes د';
  }

  @override
  String durationIn(String duration) {
    return 'بعد $duration';
  }

  @override
  String nextPrayerInline(String prayer) {
    return 'التالية: $prayer';
  }

  @override
  String get listenToQuran => 'استمع إلى القرآن';

  @override
  String prayersLogged(String count, String total) {
    return 'سُجّل $count من $total';
  }

  @override
  String get clearPrayerStatus => 'إزالة التسجيل';

  @override
  String get switchToArabic => 'التبديل إلى العربية';

  @override
  String get switchToEnglish => 'التبديل إلى الإنجليزية';

  @override
  String get playerIdleTitle => 'استمع وأنت تقرأ';

  @override
  String get playerIdleBody =>
      'اختر قارئًا، ثم شغّل سورة أو نطاقًا من الآيات، وستتابع الصفحة التلاوة.';

  @override
  String get hadithFilterAny => 'الكل';

  @override
  String get edit => 'تعديل';

  @override
  String get quranRecitationOfflineAutoSaveHint =>
      'تبقى كل سورة تشغّلها على هذا الجهاز للاستماع دون إنترنت.';

  @override
  String get quranRecitationOfflineStorage => 'المحفوظ على هذا الجهاز';

  @override
  String get stepDecrease => 'إنقاص';

  @override
  String get stepIncrease => 'زيادة';

  @override
  String trayNewVersion(String version) {
    return 'تنزيل توّاق $version';
  }

  @override
  String get editionLibraryTitle => 'التفاسير والترجمات';

  @override
  String get editionMoreTafsirs => 'المزيد من التفاسير';

  @override
  String get editionMoreTranslations => 'المزيد من الترجمات';

  @override
  String get editionTafsirsTab => 'التفاسير';

  @override
  String get editionTranslationsTab => 'الترجمات';

  @override
  String get editionSearchTafsirs => 'ابحث باسم الكتاب أو المؤلف';

  @override
  String get editionSearchTranslations => 'ابحث باللغة أو المترجم';

  @override
  String get editionNoMatches => 'لا يوجد كتاب يطابق بحثك';

  @override
  String get tafsirCategoryBrief => 'تفاسير مختصرة';

  @override
  String get tafsirCategoryNarrated => 'التفسير بالمأثور';

  @override
  String get tafsirCategoryComprehensive => 'تفاسير موسعة';

  @override
  String get tafsirCategorySciences => 'الغريب والإعراب وأسباب النزول';

  @override
  String get editionPublisherKingFahd => 'مجمع الملك فهد';

  @override
  String get editionPublisherTafsirCenter => 'مركز تفسير';

  @override
  String get editionPublisherQuranpedia => 'الموسوعة القرآنية';

  @override
  String editionVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String editionAuthorDied(String author, int year) {
    return '$author (ت $year هـ)';
  }

  @override
  String get editionDownload => 'تنزيل';

  @override
  String editionDownloadSize(String size) {
    return 'تنزيل ($size)';
  }

  @override
  String editionDownloading(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return 'جارٍ التنزيل $percentString٪';
  }

  @override
  String get editionPreparing => 'جارٍ التجهيز';

  @override
  String get editionUse => 'استخدام';

  @override
  String get editionInUse => 'مستخدم';

  @override
  String get editionUpdate => 'تحديث';

  @override
  String get editionCheckUpdates => 'البحث عن تحديثات';

  @override
  String editionUpdatesFound(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يتوفر $countString تحديث',
      many: 'يتوفر $countString تحديثًا',
      few: 'تتوفر $countString تحديثات',
      two: 'يتوفر تحديثان',
      one: 'يتوفر تحديث واحد',
      zero: 'كل الكتب محدّثة',
    );
    return '$_temp0';
  }

  @override
  String get editionDelete => 'حذف التنزيل';

  @override
  String get editionDeleteFailed => 'تعذر حذف الملف';

  @override
  String editionDeleteConfirm(String name) {
    return 'هل تريد حذف $name من هذا الجهاز؟ يمكنك تنزيله مرة أخرى.';
  }

  @override
  String editionDeleteUpdateConfirm(String name) {
    return 'هل تريد حذف التحديث المنزّل من $name؟ ستُستخدم النسخة المرفقة مع التطبيق.';
  }

  @override
  String editionNotDownloaded(String name) {
    return '$name غير موجود على هذا الجهاز. نزّله مرة واحدة واقرأه دون إنترنت.';
  }

  @override
  String get editionFailedOffline =>
      'تعذر الوصول إلى الناشر. تحقق من اتصالك بالإنترنت ثم حاول مرة أخرى.';

  @override
  String get editionFailedUnavailable =>
      'لم يوفّر موقع الناشر الملف. حاول لاحقًا.';

  @override
  String get editionFailedWithdrawn => 'لم يعد الناشر يوفّر هذا الكتاب.';

  @override
  String get editionFailedDamaged =>
      'وصل الملف تالفًا فلم يُثبَّت. حاول مرة أخرى.';

  @override
  String get editionFailedStorage =>
      'تعذر حفظ الملف. تأكد من وجود مساحة فارغة على القرص.';

  @override
  String get editionWithdrawnNote => 'سحب الناشر هذا الكتاب. نرجو حذف نسختك.';

  @override
  String tafsirCoversAyat(int first, int last) {
    final intl.NumberFormat firstNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String firstString = firstNumberFormat.format(first);
    final intl.NumberFormat lastNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String lastString = lastNumberFormat.format(last);

    return 'الآيات $firstString إلى $lastString';
  }

  @override
  String tafsirPrintedPlace(int volume, int page) {
    return 'ج $volume، ص $page';
  }

  @override
  String tafsirPrintedPage(int page) {
    return 'ص $page';
  }

  @override
  String get tafsirFootnotes => 'الحواشي';

  @override
  String get tafsirContinueReading => 'متابعة القراءة';

  @override
  String get tafsirOpenReader => 'فتح في صفحة كاملة';

  @override
  String get tafsirCompare => 'مقارنة بتفسير آخر';

  @override
  String get tafsirCompareClose => 'إغلاق المقارنة';

  @override
  String get prayerCalendarOpen => 'التقويم';

  @override
  String get prayerCalendarTitle => 'تقويم مواقيت الصلاة';

  @override
  String get prayerCalendarByGregorian => 'أشهر ميلادية';

  @override
  String get prayerCalendarByHijri => 'أشهر هجرية';

  @override
  String get prayerCalendarPagingLabel => 'التنقل حسب';

  @override
  String get prayerCalendarPreviousMonth => 'الشهر السابق';

  @override
  String get prayerCalendarNextMonth => 'الشهر التالي';

  @override
  String get prayerCalendarToday => 'اليوم';

  @override
  String get prayerCalendarChooseMonth => 'اختيار الشهر والسنة';

  @override
  String get prayerCalendarYear => 'السنة';

  @override
  String get prayerCalendarPreviousYear => 'السنة السابقة';

  @override
  String get prayerCalendarNextYear => 'السنة التالية';

  @override
  String prayerCalendarYearRange(String first, String last) {
    return 'أدخل سنة من $first إلى $last.';
  }

  @override
  String get prayerCalendarGregorianDate => 'التاريخ';

  @override
  String get prayerCalendarHijriDate => 'الهجري';

  @override
  String prayerCalendarHijriYear(String year) {
    return '$year هـ';
  }

  @override
  String get prayerCalendarWeekday => 'اليوم';

  @override
  String get prayerCalendarNotes => 'ملاحظات';

  @override
  String get prayerCalendarFastLength => 'مدة الصيام';

  @override
  String get prayerCalendarFastLengthHint => 'من الفجر إلى المغرب';

  @override
  String prayerCalendarHours(String hours) {
    return '$hours س';
  }

  @override
  String prayerCalendarHoursMinutes(String hours, String minutes) {
    return '$hours س $minutes د';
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
      other: '$hoursString ساعة',
      few: '$hoursString ساعات',
      two: 'ساعتان',
      one: 'ساعة',
    );
    String _temp1 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'و$minutesString دقيقة',
      few: 'و$minutesString دقائق',
      two: 'ودقيقتان',
      one: 'ودقيقة',
      zero: '',
    );
    return '$_temp0 $_temp1';
  }

  @override
  String get prayerCalendarNightSection => 'الليلة التالية';

  @override
  String get prayerCalendarMiddleOfNight => 'منتصف الليل';

  @override
  String get prayerCalendarLastThird => 'بداية الثلث الأخير';

  @override
  String prayerCalendarIqamahAt(String time) {
    return 'الإقامة $time';
  }

  @override
  String get prayerCalendarEstimated => 'تقديري';

  @override
  String get prayerCalendarEstimatedHint =>
      'علامة ≈ تعني وقتًا تقديريًا. عند خط العرض هذا لا تبلغ الشمس في ذلك اليوم الزاوية التي تتطلبها طريقة الحساب.';

  @override
  String get prayerCalendarNoTimes => 'لا مواقيت لهذا اليوم';

  @override
  String get prayerCalendarNoTimesHint =>
      'عند خط العرض هذا لا يتوفر شروق أو غروب يمكن الحساب به حول هذا اليوم. اتبع مسجدك المحلي.';

  @override
  String get prayerNoLiveTimes => 'المتابعة المباشرة متوقفة اليوم';

  @override
  String get prayerNoLiveTimesHint =>
      'لم تتوفر مواقيت لليلة الماضية، فلا يستطيع تَوَّاق متابعة هذا اليوم ولا رفع الأذان فيه. تجد مواقيت اليوم في التقويم.';

  @override
  String get prayerCalendarHijriSource =>
      'التواريخ الهجرية وفق تقويم أم القرى.';

  @override
  String prayerCalendarHijriSourceAdjusted(String days) {
    return 'التواريخ الهجرية وفق تقويم أم القرى، والتعديل: $days.';
  }

  @override
  String get prayerCalendarLoading => 'جارٍ تحميل تقويم مواقيت الصلاة';

  @override
  String get prayerCalendarLoadFailed => 'تعذّر حساب مواقيت الصلاة لهذا الشهر.';

  @override
  String get prayerCalendarExport => 'تصدير';

  @override
  String get prayerCalendarCopyText => 'نسخ كنص';

  @override
  String get prayerCalendarExportCsv => 'جدول بيانات (CSV)';

  @override
  String get prayerCalendarExportIcs => 'ملف تقويم (ICS)';

  @override
  String get prayerCalendarExportPdf => 'صفحة للطباعة (PDF)';

  @override
  String get prayerCalendarCopied => 'تم نسخ الشهر';

  @override
  String get prayerCalendarCopyFailed => 'تعذّر نسخ الشهر. حاول مرة أخرى.';

  @override
  String get prayerCalendarSaved => 'تم حفظ التقويم';

  @override
  String get prayerCalendarExportFailed => 'تعذّر حفظ الملف. حاول مرة أخرى.';

  @override
  String get prayerCalendarOccasionRamadan => 'رمضان';

  @override
  String get prayerCalendarOccasionEidAlFitr => 'عيد الفطر';

  @override
  String get prayerCalendarOccasionTasua => 'تاسوعاء';

  @override
  String get prayerCalendarOccasionAshura => 'عاشوراء';

  @override
  String get prayerCalendarOccasionArafah => 'يوم عرفة';

  @override
  String get prayerCalendarOccasionEidAlAdha => 'عيد الأضحى';

  @override
  String get prayerCalendarOccasionTashriq => 'من أيام التشريق';

  @override
  String get prayerCalendarOccasionWhiteDays => 'من الأيام البيض';

  @override
  String get hijriAdjustmentTitle => 'تعديل التاريخ الهجري';

  @override
  String get hijriAdjustmentSubtitle =>
      'يعتمد التطبيق تقويم أم القرى. عدّل التاريخ إذا اختلفت رؤية الهلال في بلدك.';

  @override
  String hijriAdjustmentValue(String value) {
    String _temp0 = intl.Intl.selectLogic(value, {
      'minus2': 'متأخر يومين',
      'minus1': 'متأخر يومًا',
      'plus1': 'متقدم يومًا',
      'plus2': 'متقدم يومين',
      'other': 'بلا تعديل',
    });
    return '$_temp0';
  }

  @override
  String hijriAdjustmentToday(String date) {
    return 'اليوم: $date';
  }

  @override
  String get hijriAdjustmentDecrease => 'إرجاع التاريخ الهجري يومًا';

  @override
  String get hijriAdjustmentIncrease => 'تقديم التاريخ الهجري يومًا';

  @override
  String get hijriAdjustmentIshaNote =>
      'في طريقة أم القرى يتبع تأخير العشاء في رمضان هذا التاريخ أيضًا.';

  @override
  String get qiblaOpen => 'القبلة';

  @override
  String get qiblaTitle => 'اتجاه القبلة';

  @override
  String qiblaDegrees(String degrees) {
    return '$degrees°';
  }

  @override
  String get qiblaFromTrueNorth => 'من الشمال الحقيقي باتجاه عقارب الساعة';

  @override
  String qiblaDistance(String distance) {
    return '$distance كم إلى الكعبة';
  }

  @override
  String get qiblaTrueNorthTitle => 'هذه ليست بوصلة مغناطيسية';

  @override
  String get qiblaTrueNorthNote =>
      'يُقاس الاتجاه من الشمال الحقيقي، أي اتجاه القطب الشمالي على الخريطة. أما البوصلة المغناطيسية فتشير إلى الشمال المغناطيسي، وقد يختلف عنه بعدة درجات في مكانك.';

  @override
  String get qiblaSunTitle => 'اعرفها بالشمس اليوم';

  @override
  String get qiblaSunTowards => 'تكون الشمس في اتجاه القبلة. استقبل الشمس.';

  @override
  String get qiblaSunOpposite =>
      'تكون الشمس عكس اتجاه القبلة تمامًا. اجعلها خلفك فيشير ظلك إلى القبلة.';

  @override
  String get qiblaSunNone => 'لا تكون الشمس على خط القبلة في نهار هذا اليوم.';

  @override
  String get qiblaSunSafety => 'لا تنظر إلى الشمس مباشرة. استعن بظل جسم قائم.';

  @override
  String get qiblaAtKaaba => 'أنت عند الكعبة';

  @override
  String get qiblaAtKaabaHint =>
      'موقعك المحفوظ أقرب إلى الكعبة من أن يفيد معه اتجاه.';

  @override
  String qiblaDialLabel(String degrees, String direction) {
    return 'قرص القبلة. الشمال في الأعلى. القبلة عند $degrees درجة، $direction.';
  }

  @override
  String get qiblaNorth => 'شمال';

  @override
  String get qiblaNorthEast => 'شمال شرق';

  @override
  String get qiblaEast => 'شرق';

  @override
  String get qiblaSouthEast => 'جنوب شرق';

  @override
  String get qiblaSouth => 'جنوب';

  @override
  String get qiblaSouthWest => 'جنوب غرب';

  @override
  String get qiblaWest => 'غرب';

  @override
  String get qiblaNorthWest => 'شمال غرب';

  @override
  String get qiblaNorthShort => 'ش';

  @override
  String get qiblaEastShort => 'ق';

  @override
  String get qiblaSouthShort => 'ج';

  @override
  String get qiblaWestShort => 'غ';

  @override
  String get editionOnThisComputer => 'على هذا الجهاز';

  @override
  String hadithBukhari(String number) {
    return 'صحيح البخاري $number';
  }

  @override
  String hadithMuslim(String number) {
    return 'صحيح مسلم $number';
  }

  @override
  String hadithAbuDawud(String number) {
    return 'سنن أبي داود $number، صححه الألباني';
  }

  @override
  String get quranBookmarkLibraryTitle => 'العلامات والختمة';

  @override
  String get quranBookmarkTab => 'العلامات';

  @override
  String get quranBookmarkAdd => 'إضافة علامة';

  @override
  String get quranBookmarkRemove => 'إزالة العلامة';

  @override
  String get quranBookmarkPageAdd => 'إضافة علامة لهذه الصفحة';

  @override
  String get quranBookmarkPageRemove => 'إزالة علامة هذه الصفحة';

  @override
  String quranBookmarkPageHasAyat(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString آية معلَّمة في هذه الصفحة',
      many: '$countString آية معلَّمة في هذه الصفحة',
      few: '$countString آيات معلَّمة في هذه الصفحة',
      two: 'آيتان معلَّمتان في هذه الصفحة',
      one: 'آية معلَّمة في هذه الصفحة',
      zero: '٠ آية معلَّمة في هذه الصفحة',
    );
    return '$_temp0';
  }

  @override
  String quranBookmarkAdded(String place) {
    return 'أُضيفت علامة: $place';
  }

  @override
  String quranBookmarkRemoved(String place) {
    return 'أُزيلت العلامة: $place';
  }

  @override
  String get quranBookmarkUndo => 'تراجع';

  @override
  String get quranBookmarkEdit => 'الوصف واللون';

  @override
  String get quranBookmarkLabelField => 'الوصف (اختياري)';

  @override
  String get quranBookmarkLabelHint => 'مثال: موضع حفظي';

  @override
  String get quranBookmarkColorField => 'اللون';

  @override
  String get quranBookmarkColorAccent => 'لون المظهر';

  @override
  String get quranBookmarkColorGreen => 'أخضر';

  @override
  String get quranBookmarkColorBlue => 'أزرق';

  @override
  String get quranBookmarkColorRose => 'وردي';

  @override
  String get quranBookmarkOrderMushaf => 'ترتيب المصحف';

  @override
  String get quranBookmarkOrderNewest => 'الأحدث أولًا';

  @override
  String quranBookmarkCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString علامة',
      many: '$countString علامة',
      few: '$countString علامات',
      two: 'علامتان',
      one: 'علامة واحدة',
      zero: '٠ علامة',
    );
    return '$_temp0';
  }

  @override
  String get quranBookmarkEmptyTitle => 'لا توجد علامات بعد';

  @override
  String quranBookmarkEmptyHint(String shortcut) {
    return 'حدِّد آية واضغط $shortcut لإضافة علامة عليها. وإذا لم تحدِّد آية فالعلامة للصفحة.';
  }

  @override
  String get quranBookmarkOpen => 'فتح';

  @override
  String get quranBookmarkLoadFailed => 'تعذّر تحميل علاماتك.';

  @override
  String get quranBookmarkSaveFailed => 'تعذّر حفظ العلامة. لم يتغيّر شيء.';

  @override
  String get quranBookmarkOpenFailed => 'تعذّر فتح هذا الموضع.';

  @override
  String get quranBookmarkShortcutLabel => 'إضافة علامة أو إزالتها';

  @override
  String get quranBookmarkShortcutDescription =>
      'علامة على الآية المحدَّدة، أو على الصفحة إن لم تُحدَّد آية';

  @override
  String get quranBookmarkLibraryShortcutLabel => 'العلامات والختمة';

  @override
  String get quranBookmarkLibraryShortcutDescription =>
      'فتح علاماتك وخطة ختمتك';

  @override
  String get khatmahTab => 'الختمة';

  @override
  String get khatmahSetupTitle => 'خطة ختمة جديدة';

  @override
  String get khatmahSetupHint =>
      'اختر موضع البداية ومقدار القراءة. فتح الصفحة لا يُحسب قراءة، فأنت من يؤكّد كل ورد.';

  @override
  String get khatmahStartFrom => 'البداية';

  @override
  String get khatmahStartBeginning => 'أول المصحف';

  @override
  String get khatmahStartJuz => 'جزء';

  @override
  String get khatmahStartSurah => 'سورة';

  @override
  String khatmahStartCurrentPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'صفحة $pageString';
  }

  @override
  String get khatmahPace => 'المقدار';

  @override
  String khatmahPaceDays(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString يومًا',
      many: '$countString يومًا',
      few: '$countString أيام',
      two: 'يومان',
      one: 'يوم واحد',
      zero: '٠ يومًا',
    );
    return '$_temp0';
  }

  @override
  String get khatmahPaceJuz => 'جزء كل يوم';

  @override
  String get khatmahPaceCustomDays => 'مدة أخرى';

  @override
  String get khatmahPaceCustomPages => 'صفحات كل يوم';

  @override
  String get khatmahDaysField => 'أيام الختمة';

  @override
  String get khatmahPagesField => 'صفحات اليوم';

  @override
  String get khatmahFewer => 'أقل';

  @override
  String get khatmahMore => 'أكثر';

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

    return 'الصفحات من $fromString إلى $toString';
  }

  @override
  String khatmahSinglePage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'الصفحة $pageString';
  }

  @override
  String khatmahSurahRange(String first, String last) {
    return '$first إلى $last';
  }

  @override
  String khatmahSummaryDaily(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString صفحة كل يوم',
      many: '$countString صفحة كل يوم',
      few: '$countString صفحات كل يوم',
      two: 'صفحتان كل يوم',
      one: 'صفحة كل يوم',
      zero: '٠ صفحة كل يوم',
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

    return 'من $fromString إلى $toString صفحة كل يوم';
  }

  @override
  String khatmahSummaryFinish(String days, String date) {
    return '$days، وتنتهي في $date';
  }

  @override
  String get khatmahStart => 'ابدأ الختمة';

  @override
  String get khatmahToday => 'ورد اليوم';

  @override
  String get khatmahTodayDone => 'أتممتَ ورد اليوم';

  @override
  String get khatmahNothingDue => 'لا ورد عليك اليوم';

  @override
  String khatmahNextPortion(String pages) {
    return 'التالي: $pages';
  }

  @override
  String get khatmahMarkToday => 'قرأتُ ورد اليوم';

  @override
  String get khatmahMarkNext => 'قرأتُ الورد التالي';

  @override
  String khatmahMarkThroughPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'قرأتُ حتى الصفحة $pageString';
  }

  @override
  String khatmahOpenPage(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'فتح الصفحة $pageString';
  }

  @override
  String get khatmahUndoMark => 'التراجع عن آخر تأكيد';

  @override
  String khatmahProgress(int read, int total) {
    final intl.NumberFormat readNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String readString = readNumberFormat.format(read);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'قرأتَ $readString من $totalString صفحة';
  }

  @override
  String khatmahDaysLeft(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقي $countString يومًا',
      many: 'بقي $countString يومًا',
      few: 'بقيت $countString أيام',
      two: 'بقي يومان',
      one: 'بقي يوم واحد',
      zero: '٠ يومًا',
    );
    return '$_temp0';
  }

  @override
  String get khatmahFinishDate => 'تاريخ الختم';

  @override
  String get khatmahStatus => 'الحالة';

  @override
  String get khatmahTimeLeft => 'المدة الباقية';

  @override
  String get khatmahOnTrack => 'ملتزم بالموعد';

  @override
  String khatmahBehind(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'متأخّر بـ$countString صفحة',
      many: 'متأخّر بـ$countString صفحة',
      few: 'متأخّر بـ$countString صفحات',
      two: 'متأخّر بصفحتين',
      one: 'متأخّر بصفحة واحدة',
      zero: '٠ صفحة',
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
      other: 'متقدّم بـ$countString صفحة',
      many: 'متقدّم بـ$countString صفحة',
      few: 'متقدّم بـ$countString صفحات',
      two: 'متقدّم بصفحتين',
      one: 'متقدّم بصفحة واحدة',
      zero: '٠ صفحة',
    );
    return '$_temp0';
  }

  @override
  String get khatmahDatePassed =>
      'مضى تاريخ الختم الأول. تقرأ الآن وردًا واحدًا من الخطة كل يوم حتى النهاية.';

  @override
  String get khatmahMissedTitle => 'إذا فاتك يوم';

  @override
  String get khatmahKeepDate => 'تثبيت تاريخ الختم';

  @override
  String get khatmahKeepDateHint =>
      'توزَّع الصفحات الباقية على الأيام الباقية.';

  @override
  String get khatmahKeepPortion => 'تثبيت ورد اليوم';

  @override
  String get khatmahKeepPortionHint => 'يتأخّر تاريخ الختم.';

  @override
  String get khatmahRestart => 'البدء من جديد';

  @override
  String get khatmahRestartTitle => 'أتبدأ هذه الختمة من جديد؟';

  @override
  String khatmahRestartBody(int page) {
    final intl.NumberFormat pageNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String pageString = pageNumberFormat.format(page);

    return 'تبدأ الخطة اليوم من الصفحة $pageString، ويُمحى ما أكّدتَه من القراءة.';
  }

  @override
  String get khatmahRestarted => 'بدأت الختمة من جديد اليوم';

  @override
  String get khatmahDelete => 'حذف الخطة';

  @override
  String get khatmahDeleteTitle => 'أتحذف هذه الخطة؟';

  @override
  String get khatmahDeleteBody =>
      'تُحذف الخطة وما أكّدتَه من القراءة. وتبقى الختمات المكتملة.';

  @override
  String get khatmahDeleted => 'حُذفت خطة الختمة';

  @override
  String get khatmahAllRead => 'قرأتَ كل صفحات هذه الخطة';

  @override
  String get khatmahAllReadHint => 'أنهِ الختمة لتُحفظ في قائمتك وتبدأ غيرها.';

  @override
  String get khatmahFinish => 'إنهاء الختمة';

  @override
  String get khatmahFinished => 'اكتملت الختمة وحُفظت';

  @override
  String khatmahCompletedCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString ختمة مكتملة',
      many: '$countString ختمة مكتملة',
      few: '$countString ختمات مكتملة',
      two: 'ختمتان مكتملتان',
      one: 'ختمة مكتملة واحدة',
      zero: '٠ ختمة مكتملة',
    );
    return '$_temp0';
  }

  @override
  String khatmahCompletedOn(String date) {
    return 'اكتملت في $date';
  }

  @override
  String get khatmahRemoveCompleted => 'إزالة من القائمة';

  @override
  String get khatmahRemoved => 'أُزيلت الختمة';

  @override
  String get khatmahLoadFailed => 'تعذّر تحميل ختمتك.';

  @override
  String get khatmahSaveFailed => 'تعذّر حفظ التغيير. لم يتغيّر شيء.';

  @override
  String get backupTabTitle => 'النسخ الاحتياطي';

  @override
  String get backupSectionTitle => 'النسخ الاحتياطي والاستعادة';

  @override
  String get backupSectionSubtitle =>
      'احفظ نسخة من بياناتك في ملف واحد، أو انقلها إلى جهاز آخر.';

  @override
  String get backupPrivacyTitle => 'يحتوي الملف على موقعك وخواطرك الشخصية';

  @override
  String get backupPrivacyBody =>
      'الملف غير مشفّر، ويمكن لكل من يفتحه أن يقرأها.';

  @override
  String get backupIncludes => 'محتوى الملف';

  @override
  String get backupExcludes =>
      'ليس في الملف: التلاوات المنزّلة، وعمليات البحث الأخيرة في الأحاديث، وإعداد الفتح عند تسجيل الدخول.';

  @override
  String get backupCreate => 'حفظ نسخة احتياطية';

  @override
  String get backupCreating => 'جارٍ الحفظ…';

  @override
  String get backupRestore => 'الاستعادة من ملف';

  @override
  String get backupFileType => 'نسخة تواق الاحتياطية';

  @override
  String get backupSaved => 'حُفظت النسخة الاحتياطية';

  @override
  String get backupSaveFailed =>
      'تعذّر حفظ النسخة الاحتياطية. اختر مكانًا آخر وحاول مجددًا.';

  @override
  String get backupPickerFailed => 'تعذّر فتح نافذة اختيار الملفات.';

  @override
  String get backupSafetyCopies => 'فتح نسخ الأمان';

  @override
  String get backupReviewTitle => 'أتستعيد هذه النسخة؟';

  @override
  String backupMadeOn(String date, String version) {
    return 'أُنشئت في $date بتواق $version';
  }

  @override
  String get backupSectionSettings => 'الإعدادات والموقع';

  @override
  String get backupSectionPrayerHistory => 'سجل الصلوات';

  @override
  String get backupSectionQuranNotes => 'خواطر القرآن';

  @override
  String get backupSectionQuranBookmarks => 'علامات القرآن';

  @override
  String get backupSectionKhatmahs => 'خطط الختمة';

  @override
  String get backupSectionHadithFavorites => 'الأحاديث المحفوظة';

  @override
  String get backupSectionFortressFavorites => 'أبواب الحصن المفضلة';

  @override
  String get backupMerge => 'دمج';

  @override
  String get backupMergeHint =>
      'يضيف ما ينقص هذا الجهاز ولا يحذف منه شيئًا. وتبقى إعداداته وختمته الجارية كما هي.';

  @override
  String get backupReplace => 'استبدال';

  @override
  String get backupReplaceHint =>
      'يجعل بيانات هذا الجهاز مطابقة للملف، ويُحذف منه كل ما ليس في الملف.';

  @override
  String get backupColumnFile => 'في الملف';

  @override
  String get backupColumnHere => 'هنا الآن';

  @override
  String get backupColumnAfter => 'بعد الاستعادة';

  @override
  String get backupSettingsKept => 'تبقى';

  @override
  String get backupSettingsReplaced => 'تُستبدل';

  @override
  String get backupSafetyNote => 'تُحفظ أولًا نسخة أمان من بيانات هذا الجهاز.';

  @override
  String get backupApplyMerge => 'دمج النسخة';

  @override
  String get backupApplyReplace => 'استبدال بياناتي';

  @override
  String get backupApplying => 'جارٍ الاستعادة. أبقِ تواق مفتوحًا.';

  @override
  String get backupRestored => 'استُعيدت بياناتك';

  @override
  String get backupRestoredHint => 'بياناتك السابقة محفوظة في نسخ الأمان.';

  @override
  String get backupProblemTitle => 'لم يُستعَد هذا الملف';

  @override
  String get backupProblemForeign => 'هذا الملف ليس نسخة احتياطية من تواق.';

  @override
  String get backupProblemNewer =>
      'أُنشئت هذه النسخة بإصدار أحدث من تواق. حدِّث تواق ثم حاول مجددًا.';

  @override
  String get backupProblemDamaged => 'النسخة تالفة أو عُدِّلت خارج تواق.';

  @override
  String get backupProblemUnreadable =>
      'تعذّر فتح الملف. تأكّد من وجوده ومن صلاحية قراءته.';

  @override
  String get backupProblemUnchanged => 'لم يتغيّر شيء على هذا الجهاز.';

  @override
  String get backupRestoreRolledBack =>
      'تعثّرت الاستعادة قبل أن تكتمل، فأُعيدت بياناتك كما كانت.';

  @override
  String get backupRestoreInterrupted =>
      'تعثّرت الاستعادة ولم يمكن التراجع عنها بعد. أغلق تواق وافتحه من جديد لإعادة بياناتك.';

  @override
  String get reminderSectionTitle => 'التذكيرات';

  @override
  String get reminderSectionSubtitle =>
      'إشعارات بلا صوت ما دام توّاق يعمل. كلها متوقفة حتى تفعّلها. وكتم تنبيهات الصلاة يكتمها أيضًا.';

  @override
  String get reminderBeforeAdhan => 'قبل الأذان';

  @override
  String get reminderOff => 'متوقف';

  @override
  String reminderMinutesBefore(int count, String minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبله بـ $minutes دقيقة',
      few: 'قبله بـ $minutes دقائق',
    );
    return '$_temp0';
  }

  @override
  String reminderBeforeAdhanTitle(int count, String prayer, String minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقي على $prayer $minutes دقيقة',
      few: 'بقي على $prayer $minutes دقائق',
      two: 'بقيت على $prayer دقيقتان',
      one: 'بقيت على $prayer دقيقة',
    );
    return '$_temp0';
  }

  @override
  String get reminderMorningAdhkar => 'أذكار الصباح';

  @override
  String reminderMorningAdhkarHint(String minutes) {
    return 'بعد الفجر بـ $minutes دقيقة';
  }

  @override
  String get reminderEveningAdhkar => 'أذكار المساء';

  @override
  String reminderEveningAdhkarHint(String minutes) {
    return 'بعد العصر بـ $minutes دقيقة';
  }

  @override
  String get reminderKahf => 'سورة الكهف يوم الجمعة';

  @override
  String reminderKahfHint(String minutes, String number) {
    return 'بعد الشروق بـ $minutes دقيقة. اختلف العلماء في حديثها: صححه الألباني (صحيح الجامع $number)، ورجّح غيره وقفه على الصحابي.';
  }

  @override
  String get reminderOpen => 'فتح';

  @override
  String get reminderFastingGroup => 'أيام الصيام، في الليلة التي قبلها';

  @override
  String get reminderFastMondayThursday => 'الاثنين والخميس';

  @override
  String get reminderFastWhiteDays => 'الأيام البيض: ١٣ و١٤ و١٥ من كل شهر هجري';

  @override
  String get reminderFastAshuraDays => 'تاسوعاء وعاشوراء: ٩ و١٠ محرم';

  @override
  String get reminderFastingTitle => 'غدًا يوم صيام تطوع';

  @override
  String get reminderFastMonday => 'الاثنين';

  @override
  String get reminderFastThursday => 'الخميس';

  @override
  String get reminderFastWhiteDay => 'من الأيام البيض';

  @override
  String get reminderFastTasua => 'تاسوعاء';

  @override
  String get reminderFastAshura => 'عاشوراء';

  @override
  String get reminderFastArafah => 'يوم عرفة';

  @override
  String get fortressBookHisn => 'حصن المسلم';

  @override
  String get fortressBookIbnUthaymeen => 'الأذكار التي تقال صباحًا ومساءً';

  @override
  String get fortressBookDua => 'الدعاء من الكتاب والسنة';

  @override
  String get fortressBookRuqyah => 'الرقية الشرعية';

  @override
  String get fortressAuthorQahtani => 'سعيد بن علي بن وهف القحطاني';

  @override
  String get fortressAuthorIbnUthaymeen => 'محمد بن صالح العثيمين';

  @override
  String get fortressAuthorJuraisi => 'خالد الجريسي';

  @override
  String get fortressRuqyahLeftOut => 'دون دعاءين حكم عليهما المصدر بالضعف';

  @override
  String get fortressHisnTab => 'الحصن';

  @override
  String get fortressCollections => 'المجموعات';

  @override
  String get fortressNoReference => 'لا يذكر الكتاب مصدرًا لهذا الذكر.';

  @override
  String fortressGrading(String grading) {
    return 'الحكم: $grading';
  }

  @override
  String get fortressOwnAdhkar => 'أذكاري';

  @override
  String get fortressOwnNotice => 'نص أضفته بنفسك';

  @override
  String get fortressOwnWriter => 'الكاتب';

  @override
  String get fortressOwnSharedNotice => 'نص شخصي أضافه من يشاركه.';

  @override
  String get fortressOwnAdd => 'إضافة ذكر';

  @override
  String get fortressOwnEdit => 'تعديل الذكر';

  @override
  String get fortressOwnDelete => 'حذف الذكر';

  @override
  String get fortressOwnMoveUp => 'نقل إلى أعلى';

  @override
  String get fortressOwnMoveDown => 'نقل إلى أسفل';

  @override
  String get fortressOwnDeleted => 'حُذف الذكر';

  @override
  String get fortressOwnEditorHint =>
      'يظهر في «أذكاري» على أنه نص أضفته بنفسك.';

  @override
  String get fortressOwnTextField => 'نص الذكر';

  @override
  String get fortressOwnTextHint => 'اكتب الذكر أو ألصقه هنا';

  @override
  String get fortressOwnSourceField => 'المصدر (اختياري)';

  @override
  String get fortressOwnSourceHint => 'الكتاب ورقم الحديث مثلًا';

  @override
  String get fortressOwnNoteField => 'ملاحظتك';

  @override
  String get fortressOwnNoteHint => 'ملاحظة اختيارية لك';

  @override
  String get fortressOwnDiscardTitle => 'تجاهل ما كتبته؟';

  @override
  String get fortressOwnDiscardBody => 'لم تحفظ التغييرات بعد.';

  @override
  String get fortressOwnKeepEditing => 'متابعة الكتابة';

  @override
  String get fortressOwnDiscard => 'تجاهل';

  @override
  String get fortressOwnSaveFailed => 'تعذّر حفظ أذكارك. حاول مرة أخرى.';

  @override
  String get fortressOwnLoadFailed => 'تعذّر تحميل أذكارك';

  @override
  String get fortressOwnEmptyTitle => 'لم تضف أذكارًا بعد';

  @override
  String get fortressOwnEmptyHint =>
      'أضف ذكرًا لتقرأه وتعدّه وتبحث عنه مع بقية الأذكار.';

  @override
  String get fortressUndo => 'تراجع';

  @override
  String get fortressTasbih => 'المسبحة';

  @override
  String get fortressTasbihChoose => 'اختر ما تسبّح به';

  @override
  String get fortressTasbihChange => 'تغيير الذكر';

  @override
  String get fortressTasbihWrite => 'كتابة ذكر جديد';

  @override
  String get fortressTasbihTarget => 'الهدف';

  @override
  String get fortressTasbihOther => 'عدد آخر';

  @override
  String get fortressTasbihNoTarget => 'بلا هدف';

  @override
  String get fortressTasbihReset => 'البدء من الصفر';

  @override
  String get fortressTasbihResetDone => 'بدأ العد من الصفر';

  @override
  String get fortressTasbihSinceReset => 'هذا العد';

  @override
  String get fortressTasbihToday => 'اليوم';

  @override
  String get fortressTasbihTotal => 'المجموع';

  @override
  String get fortressTasbihHint =>
      'انقر على العداد أو اضغط مسافة أو Enter للعد · Backspace للتراجع';

  @override
  String get fortressTasbihSaveFailed => 'تعذّر حفظ العد. حاول مرة أخرى.';

  @override
  String get fortressTasbihLoadFailed => 'تعذّر تحميل المسبحة';

  @override
  String get backupSectionTasbih => 'عدّ المسبحة';

  @override
  String fortressTasbihRounds(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اكتملت $countString دورة',
      few: 'اكتملت $countString دورات',
      two: 'اكتملت دورتان',
      one: 'اكتملت دورة واحدة',
      zero: 'لم تكتمل دورة بعد',
    );
    return '$_temp0';
  }

  @override
  String fortressTasbihTotalOf(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'المجموع: $countString';
  }
}
