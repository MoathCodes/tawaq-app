<p align="center">
  <img src="assets/images/app_icon.png" alt="أيقونة تَوَّاق" width="128" height="128" />
</p>

# تَوَّاق

<div dir="rtl">

تطبيق مكتبي إسلامي يجمع أوقات الصلاة، والمصحف، والبحث في الحديث، وأذكار حصن المسلم في مساحة هادئة وسهلة الاستخدام.

**تَوَّاق** — مِن تاقَ يَتوقُ؛ شِدّةُ الشوقِ والنُّزوعِ إلى الشيء.

> تَوَّاق في مرحلة تجريبية. قد تتغير بعض التفاصيل قبل الإصدار المستقر.

[English](README.en.md) · [التنزيلات التجريبية](https://github.com/MoathCodes/tawaq-app/releases) · [الإبلاغ عن مشكلة](https://github.com/MoathCodes/tawaq-app/issues)

## ما الذي يقدمه؟

- **الصلاة:** مواقيت حسب موقعك ومنهجية الحساب التي تختارها، مع التنبيهات، والإقامة، وسجل الإنجاز والتحليلات.
- **القرآن:** مصحف المدينة، والبحث، والترجمات، والتفاسير، والملاحظات، والتلاوات.
- **الحديث:** بحث وتصفية وتفاصيل للأحاديث من الدرر السنية، مع المفضلة وعمليات البحث الأخيرة على جهازك.
- **حصن المسلم:** الأذكار والأدعية مع الشروح والتخريج والبحث والقراءة المركزة.

## لقطات من التطبيق

<p align="center">
  <img src="docs/images/readme/prayer-ar-light.webp" alt="واجهة أوقات الصلاة العربية في السمة الفاتحة" width="48%" />
  <img src="docs/images/readme/quran-study-ar-light.webp" alt="وضع دراسة القرآن العربي في السمة الفاتحة" width="48%" />
</p>
<p align="center">
  <img src="docs/images/readme/hadith-ar-light.webp" alt="البحث في الحديث باللغة العربية في السمة الفاتحة" width="48%" />
  <img src="docs/images/readme/recitation-player-ar-dark.webp" alt="مشغل التلاوة العربي في السمة الداكنة" width="48%" />
</p>
<p align="center">
  <img src="docs/images/readme/prayer-analytics-en-dark.webp" alt="Prayer analytics in the dark theme" width="48%" />
  <img src="docs/images/readme/fortress-en-dark.webp" alt="Muslim Fortress reading view in the dark theme" width="48%" />
</p>
<p align="center">
  <img src="docs/images/readme/settings-en-dark.webp" alt="Application settings in the dark theme" width="48%" />
</p>

## العمل دون اتصال

تَوَّاق مصمم ليكون مفيدًا دون اتصال. تعمل أوقات الصلاة وقراءة القرآن وحصن المسلم والبيانات المحفوظة على جهازك. يتصل بحث الحديث والتلاوات المتاحة عبر الإنترنت بجهات المحتوى عند استخدامك لهذه الميزات فقط.

ليس لتَوَّاق خادم خاص به ولا حسابات ولا تتبّع. هذه كل الجهات التي يتصل بها، ومتى:

| الجهة | متى | ما الذي يصلها |
| --- | --- | --- |
| [OpenStreetMap](https://wiki.osmfoundation.org/wiki/Privacy_Policy) | عند البحث عن مكان، أو فتح خيارات الموقع المتقدمة، أو بدء تشغيل توّاق أو العودة إليه وموقع الجهاز مفعّل | نص البحث، أو موقعك مقرّبًا إلى نحو كيلومتر واحد لمعرفة اسم مدينتك، أو الجزء الذي تعرضه من الخريطة |
| [الدرر السنية](https://dorar.net/) | عند البحث عن حديث أو فتح شرحه | نص البحث وعوامل التصفية |
| [MP3Quran](https://www.mp3quran.net/) | عند فتح قائمة القراء أو تشغيل تلاوة أو تنزيلها | القارئ والسورة |
| [GitHub](https://github.com/MoathCodes/tawaq-app) | عند بدء تشغيل توّاق، ثم مرة كل يوم | طلب لمعرفة رقم أحدث إصدار |
| Shorebird | عند بدء تشغيل الإصدارات المستقرة | إصدار التطبيق ونوع الجهاز ومعرّف عشوائي للتثبيت، للبحث عن التحديثات الصغيرة |

تظهر حقول الإحداثيات بجانب الخريطة في خيارات الموقع المتقدمة، لذلك تحمّل الخريطة أيضًا المنطقة المحيطة بالإحداثيات التي تكتبها.

## التنزيل والتثبيت

تتوفر النسخ التجريبية لأجهزة macOS وWindows ولينكس. حمّل الملف المناسب من [صفحة الإصدارات](https://github.com/MoathCodes/tawaq-app/releases). بعض النسخ التجريبية تقتصر على Windows، وتعرض صفحة كل إصدار الملفات المتوفرة فيه فقط.

| النظام | الملف المتاح |
| --- | --- |
| macOS | DMG وZIP للمثبّت، لمعالجات Apple Silicon وIntel |
| Windows | مثبّت EXE |
| لينكس | حزم DEB وRPM وArch، وZIP محمول لـ x64 |

بما أن الإصدارات التجريبية غير موقعة، قد يعرض نظام التشغيل تحذيرًا عند أول تشغيل. على macOS انقل التطبيق إلى Applications ثم افتحه مرة واحدة. إذا منعه النظام، فافتح إعدادات النظام ثم «الخصوصية والأمن» (Privacy & Security) واختر Open Anyway. على Windows راجع تحذير SmartScreen قبل متابعة التثبيت.

في توزيعات لينكس الأخرى، فك ضغط ملف ZIP ثم شغّل `./install.sh`. يثبّت المثبّت تبعيات النظام المطلوبة عند الحاجة. تحتاج كل حزم لينكس إلى glibc 2.38 أو أحدث: Ubuntu 24.04 أو Debian 13 أو Fedora 39 أو ما بعدها.

### التثبيت السريع

يمكن لمستخدمي macOS ولينكس تثبيت أحدث إصدار مستقر بهذا الأمر، أو أحدث نسخة تجريبية ما دام لا يوجد إصدار مستقر:

```bash
curl -fsSL https://raw.githubusercontent.com/MoathCodes/tawaq-app/2d8d6dcc7e86ef4ef6da949238ce0567ff03ed08/website/public/install.sh | bash
```

هذا المثبّت مثبّت إلى [نسخة منشورة من شفرة المستودع](https://github.com/MoathCodes/tawaq-app/blob/2d8d6dcc7e86ef4ef6da949238ce0567ff03ed08/website/public/install.sh)، ويتحقق من SHA-256 الخاص بملف الإصدار قبل تشغيله. على macOS يثبّت تَوَّاق في `~/Applications` ويزيل علامة الحجر من نسخة تَوَّاق فقط، حتى لا تحتاج إلى خطوات Finder الإضافية. على لينكس يثبّته في `~/.local/opt/tawaq` ويطلب كلمة المرور مرة واحدة فقط إن أثبت فحص المكتبات أن التوزيعة تفتقد مكتبة مطلوبة.

تفضل تثبيتًا قابلًا للمراجعة؟ حمّل ZIP المناسب من صفحة الإصدارات، وفك ضغطه ثم شغّل `./install.sh`. يدعم المثبّت `--uninstall`، ويستبدل التثبيت السابق من دون حذف بياناتك.

## للمطورين

تحتاج إلى [FVM](https://fvm.app/documentation/getting-started/installation). بعد استنساخ المستودع، هيّئ الوحدات الفرعية ثم ثبّت نسخة Flutter المحددة وشغّل توليد الشفرة:

```bash
git clone https://github.com/MoathCodes/tawaq-app.git
cd tawaq-app
git submodule update --init -- packages/adhan_dart packages/dorar_hadith
fvm install
fvm exec bash tool/codegen.sh
```

للتشغيل والتحقق اليومي:

```bash
fvm flutter run
fvm flutter analyze
fvm flutter test
```

اقرأ [دليل المساهمة](CONTRIBUTING.md) و[دليل التعرّف على قاعدة الشفرة](docs/codebase-onboarding/README.md) قبل البدء.

راجع [قرار التوزيع](docs/adr/0001-user-local-installers.md) لتفاصيل نهج المثبّت وFlatpak.

## المساهمة

نرحب بالإصلاحات والتحسينات والتوثيق. اتبع [دليل المساهمة](CONTRIBUTING.md)، وافتح مشكلة قبل العمل الكبير حتى نتفق على النطاق.

## الشكر والمصادر

يبنى تَوَّاق على برمجيات ومحتوى من جهات عديدة. نشكر:

- [adhan_dart](https://github.com/prayer-timetable/adhan_dart) لحساب مواقيت الصلاة.
- [الدرر السنية](https://dorar.net/) و[dorar_hadith](https://github.com/MoathCodes/dorar_hadith) لبحث الحديث ومراجعه.
- [MP3Quran](https://www.mp3quran.net/) لبيانات القراء والتلاوات المتاحة عبر الإنترنت.
- [HisnElmoslem_App](https://github.com/muslimpack/HisnElmoslem_App) لمحتوى حصن المسلم المضمّن.
- [مجمع الملك فهد لطباعة المصحف الشريف](https://qurancomplex.gov.sa/) لخطوط QCF4 المستخدمة في عرض المصحف. هذه الخطوط ليست مشمولة برخصة MIT.
- [Athan-MP3](https://github.com/abodehq/Athan-MP3) للتسجيلات المضمّنة للأذان.
- IBM Plex Sans Arabic وعائلات Noto المستخدمة في الواجهة، وفق تراخيص SIL Open Font License المضمّنة معها.

تظل تراخيص وشروط المصادر والوسائط المضمّنة سارية على كل أصل منها.

## الترخيص

كود تَوَّاق ووثائقه مرخّصان بموجب [MIT](LICENSE). الأصول والبرمجيات التابعة لجهات أخرى، ومنها خطوط QCF4، تخضع لشروطها الخاصة.

</div>
