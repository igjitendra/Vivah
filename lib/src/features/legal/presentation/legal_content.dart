import '../../../core/localization/app_localizations.dart';

/// Official Publisher & Support constants aligned with Play Store & vyavahaar.procsctools.in.
class LegalPublisherInfo {
  LegalPublisherInfo._();

  static const String companyName = 'procsctools';
  static const String developerName = 'Jitendra Kumar';
  static const String packageId = 'com.procsctools.vyavahaar';
  static const String supportEmail = 'jitendraeditiz@gmail.com';
  static const String supportPhoneDisplay = '+91 6387617678';
  static const String supportPhoneTel = '+916387617678';
  static const String websiteUrl = 'https://vyavahaar.procsctools.in';
  static const String privacyUrl = 'https://vyavahaar.procsctools.in/privacy.html';
  static const String termsUrl = 'https://vyavahaar.procsctools.in/terms.html';
  static const String disclaimerUrl = 'https://vyavahaar.procsctools.in/disclaimer.html';
  static const String contactUrl = 'https://vyavahaar.procsctools.in/contact.html';
  static const String tutorialsUrl = 'https://vyavahaar.procsctools.in/tutorials.html';
  static const String githubIssuesUrl = 'https://github.com/igjitendra/Vivah/issues';
  static const String effectiveDate = 'December 12, 2026';
}

enum LegalDocKind {
  privacy('privacy'),
  terms('terms'),
  disclaimer('disclaimer'),
  permissions('permissions');

  final String routeSlug;
  const LegalDocKind(this.routeSlug);

  static LegalDocKind fromSlug(String? slug) {
    return LegalDocKind.values.firstWhere(
      (k) => k.routeSlug == slug,
      orElse: () => LegalDocKind.privacy,
    );
  }
}

class LegalSectionItem {
  final String title;
  final String body;
  final List<String> bullets;

  const LegalSectionItem({
    required this.title,
    required this.body,
    this.bullets = const [],
  });
}

class PermissionAuditRow {
  final String permission;
  final String purpose;
  final String cloudSharing;

  const PermissionAuditRow({
    required this.permission,
    required this.purpose,
    required this.cloudSharing,
  });
}

class FaqEntryItem {
  final String question;
  final String answer;

  const FaqEntryItem({required this.question, required this.answer});
}

class LegalDocumentContent {
  final String title;
  final String badge;
  final String summary;
  final String webUrl;
  final List<LegalSectionItem> sections;
  final List<PermissionAuditRow> permissionRows;

  const LegalDocumentContent({
    required this.title,
    required this.badge,
    required this.summary,
    required this.webUrl,
    required this.sections,
    this.permissionRows = const [],
  });

  static LegalDocumentContent build(LegalDocKind kind, AppLocalizations l10n) {
    switch (kind) {
      case LegalDocKind.privacy:
        return LegalDocumentContent(
          title: l10n.privacyPolicyTitle,
          badge: l10n.tr('100% Offline • Zero Tracking', '100% ऑफ़लाइन • कोई ट्रैकिंग नहीं', '100% آف لائن • صفر ٹریکنگ'),
          summary: l10n.tr(
            'Vyavahaar ($kAppPackage) stores all ledger entries, relatives, wedding budgets, photos, and backups exclusively on your device.',
            'व्यवहार ($kAppPackage) आपकी बही एंट्री, रिश्तेदार, शादी बजट, फ़ोटो और बैकअप केवल आपके फ़ोन में ही सुरक्षित रखता है।',
            'ویوہار ($kAppPackage) آپ کی تمام بہی اندراجات، رشتہ دار، بجٹ، تصاویر اور بیک اپ صرف آپ کے آلے پر محفوظ رکھتا ہے۔',
          ),
          webUrl: LegalPublisherInfo.privacyUrl,
          permissionRows: buildPermissionAuditRows(l10n),
          sections: [
            LegalSectionItem(
              title: l10n.tr('1. Offline-First & Zero Collection', '1. ऑफ़लाइन-फर्स्ट और शून्य डेटा संग्रह', '1. آف لائن اور صفر ڈیٹا جمع کاری'),
              body: l10n.tr(
                'Developed by Jitendra Kumar at procsctools (vyavahaar.procsctools.in). We do not run remote servers, accounts, analytics SDKs, or cloud storage for your family ledger.',
                'निर्माता: जितेंद्र कुमार (vyavahaar.procsctools.in)। हम आपका कोई भी व्यक्तिगत बही डेटा, नाम, नंबर या लेन-देन किसी सर्वर पर अपलोड या साझा नहीं करते।',
                'ڈویلپر: جتیندر کمار (vyavahaar.procsctools.in)۔ ہم آپ کا کوئی ذاتی بہی ڈیٹا یا رابطے کسی سرور پر اپ لوڈ یا شیئر نہیں کرتے۔',
              ),
              bullets: [
                l10n.tr(
                  'Google Play Data Safety: 0% personal or financial data collected or shared with third parties.',
                  'Google Play Data Safety: 0% व्यक्तिगत या वित्तीय डेटा संग्रह व 0% थर्ड-पार्टी शेयरिंग।',
                  'Google Play Data Safety: 0% ذاتی یا مالی ڈیٹا جمع اور 0% تھرڈ پارٹی شیئرنگ۔',
                ),
                l10n.tr(
                  'On-device AES-256-GCM + PBKDF2 (600,000 iterations) encrypted backups protect user-exported .zip files.',
                  'यूज़र द्वारा बनाए गए एन्क्रिप्टेड .zip बैकअप डिवाइस पर ही AES-256-GCM + PBKDF2 (600k) से लॉक होते हैं।',
                  'انکرپٹڈ .zip بیک اپ آلے پر ہی AES-256-GCM + PBKDF2 (600k) سے محفوظ ہوتے ہیں۔',
                ),
                l10n.tr(
                  'App Lock (PIN / OS BiometricPrompt) stays inside local Android Keystore / secure storage.',
                  'ऐप लॉक (PIN व फ़िंगरप्रिंट) केवल लोकल Android Keystore में सुरक्षित रहता है।',
                  'ایپ لاک (PIN اور بایومیٹرک) صرف مقامی محفوظ اسٹوریج میں رہتا ہے۔',
                ),
              ],
            ),
            LegalSectionItem(
              title: l10n.tr('2. Children & DPDP Act 2023 Rights', '2. बच्चों की सुरक्षा व डेटा हटाने का अधिकार', '2. بچوں کی حفاظت اور ڈیٹا حذف کرنے کا حق'),
              body: l10n.tr(
                'Vyavahaar is a household ledger utility intended for adults and families. It does not knowingly collect data from children under 18. You may export or permanently erase all local records anytime via Help & Support or by uninstalling.',
                'व्यवहार केवल परिवार के बही-खाते का टूल है और 18 वर्ष से कम उम्र के बच्चों का डेटा एकत्र नहीं करता। आप Help & Support से कभी भी अपना पूरा लोकल डेटा एक्सपोर्ट या स्थायी रूप से मिटा सकते हैं।',
                'ویوہار صرف خاندانی کھاتہ ٹول ہے اور بچوں کا ڈیٹا جمع نہیں کرتا۔ آپ کسی بھی وقت اپنا تمام مقامی ڈیٹا برآمد یا مستقل طور پر حذف کر سکتے ہیں۔',
              ),
            ),
            LegalSectionItem(
              title: l10n.tr('3. Zero Subscription Disclosure', '3. कोई सब्सक्रिप्शन नहीं', '3. کوئی سبسکرپشن نہیں'),
              body: l10n.tr(
                'This release is 100% free with zero subscriptions and zero ads. If optional Google AdMob ads are added in a future version to keep it free, proper Play Data Safety and user consent prompts will appear first, and AdMob will never access your ledger.',
                'वर्तमान ऐप में कोई सब्सक्रिप्शन या विज्ञापन नहीं है। भविष्य में यदि मुफ्त सेवा हेतु AdMob जोड़ा जाता है तो सहमति (Consent) लेकर ही दिखाया जाएगा और आपका बही डेटा कभी साझा नहीं होगा।',
                'فی الحال ایپ میں کوئی سبسکرپشن یا اشتہار نہیں ہے۔ اگر مستقبل میں اشتہارات شامل ہوں تو صارف کی اجازت اور الگ رازداری تحفظ کے ساتھ ہوں گے۔',
              ),
            ),
            LegalSectionItem(
              title: l10n.tr('4. Publisher & Grievance Contact', '4. प्रकाशक व शिकायत संपर्क', '4. ناشر اور رابطہ'),
              body:
                  '${LegalPublisherInfo.companyName} (${LegalPublisherInfo.developerName})\n'
                  'Email: ${LegalPublisherInfo.supportEmail}\n'
                  'Phone: ${LegalPublisherInfo.supportPhoneDisplay}\n'
                  'Web: ${LegalPublisherInfo.websiteUrl}\n'
                  'Effective: ${LegalPublisherInfo.effectiveDate}',
            ),
          ],
        );

      case LegalDocKind.terms:
        return LegalDocumentContent(
          title: l10n.termsConditionsTitle,
          badge: l10n.tr('MIT Source • Local Ownership', 'MIT लाइसेंस • आपका डेटा', 'MIT لائسنس • مقامی ملکیت'),
          summary: l10n.tr(
            'Simple, transparent terms governing use of Vyavahaar and your complete responsibility for local backups.',
            'व्यवहार ऐप के उपयोग की सरल शर्तें और आपके लोकल बैकअप की जिम्मेदारी का विवरण।',
            'ویوہار ایپ کے استعمال کی واضح شرائط اور آپ کے بیک اپ کی ذمہ داری۔',
          ),
          webUrl: LegalPublisherInfo.termsUrl,
          sections: [
            LegalSectionItem(
              title: l10n.tr('1. Acceptance & License', '1. स्वीकृति व लाइसेंस', '1. قبولیت اور لائسنس'),
              body: l10n.tr(
                'By installing or using Vyavahaar (com.procsctools.vyavahaar), you agree to these Terms. All personal ledger records created by you remain 100% yours.',
                'Vyavahaar ऐप का उपयोग करके आप इन शर्तों से सहमत होते हैं। ऐप में दर्ज आपका पूरा बही डेटा 100% आपका है।',
                'Vyavahaar استعمال کر کے آپ ان شرائط سے اتفاق کرتے ہیں۔ آپ کا درج کردہ تمام ڈیٹا 100% آپ کی ملکیت ہے۔',
              ),
            ),
            LegalSectionItem(
              title: l10n.tr('2. Backup & Password Responsibility', '2. बैकअप व पासवर्ड की जिम्मेदारी', '2. بیک اپ اور پاس ورڈ کی ذمہ داری'),
              body: l10n.tr(
                'Because Vyavahaar stores everything strictly offline on your phone without any cloud account, procsctools cannot reset forgotten PINs or decrypt encrypted .zip backups if you lose the password.',
                'क्योंकि आपका डेटा किसी सर्वर पर नहीं जाता, इसलिए पासवर्ड भूल जाने या बैकअप न लेने पर डेटा रिकवर करना संभव नहीं होगा। कृपया नियमित PDF/CSV व एन्क्रिप्टेड बैकअप सुरक्षित रखें।',
                'چونکہ تمام ڈیٹا آف لائن رہتا ہے، اگر آپ بیک اپ پاس ورڈ بھول جائیں یا فون فارمیٹ کر دیں تو procsctools ڈیٹا بحال نہیں کر سکتا۔',
              ),
            ),
            LegalSectionItem(
              title: l10n.tr('3. Lawful Personal Use & Warranty', '3. उचित उपयोग व वारंटी सीमा', '3. جائز استعمال اور وارنٹی'),
              body: l10n.tr(
                'Use Vyavahaar strictly for lawful family, wedding, and cultural ledger management. The software is provided "AS IS" under Indian law without warranty against hardware failure or accidental deletion.',
                'इस ऐप का उपयोग केवल वैध पारिवारिक व सामाजिक बही-खाते के लिए करें। मोबाइल खराबी या बिना बैकअप डेटा मिटने पर डेवलपर जिम्मेदार नहीं होगा।',
                'ایپ صرف جائز خاندانی اور سماجی حساب کتاب کے لیے استعمال کریں۔ سافٹ ویئر "جیسا ہے" کی بنیاد پر فراہم کیا گیا ہے۔',
              ),
            ),
            LegalSectionItem(
              title: l10n.tr('4. Governing Law', '4. अधिकार क्षेत्र व संपर्क', '4. قانون اور رابطہ'),
              body:
                  'Governed by the laws of India. Legal notices: ${LegalPublisherInfo.supportEmail} | ${LegalPublisherInfo.supportPhoneDisplay}',
            ),
          ],
        );

      case LegalDocKind.disclaimer:
        return LegalDocumentContent(
          title: l10n.disclaimerTitle,
          badge: l10n.tr('Personal Diary Utility', 'केवल पारिवारिक डायरी', 'صرف ذاتی ڈائری'),
          summary: l10n.tr(
            'Vyavahaar is a personal cultural Shagun & ceremony planner — NOT a bank, UPI wallet, or accounting/tax authority.',
            'व्यवहार केवल पारिवारिक शगुन व कार्यक्रम डायरी है — यह कोई बैंक, UPI पेमेंट ऐप या टैक्स सलाहकार नहीं है।',
            'ویوہار صرف ایک خاندانی شگون و تقریب ڈائری ہے — یہ کوئی بینک، UPI ایپ یا ٹیکس سروس نہیں ہے۔',
          ),
          webUrl: LegalPublisherInfo.disclaimerUrl,
          sections: [
            LegalSectionItem(
              title: l10n.tr('1. Not a Payment / Banking Service', '1. कोई बैंकिंग या UPI पेमेंट ऐप नहीं', '1. بینک یا UPI ایپ نہیں'),
              body: l10n.tr(
                'No real money, UPI, bank transfer, or lending occurs inside Vyavahaar. Cash, gift, vendor balance, and arrangement amounts are personal notebook logs entered by you.',
                'इस ऐप के भीतर कोई वास्तविक पैसा, UPI लेन-देन या बैंक ट्रांसफर नहीं होता। सभी राशि, उधार/बाकी व टेंट/बजट खर्च केवल आपकी व्यक्तिगत नोटबुक एंट्री हैं।',
                'اس ایپ میں کوئی اصل رقم یا UPI ٹرانسفر نہیں ہوتا۔ تمام اندراجات صرف آپ کی ذاتی ڈائری کا ریکارڈ ہیں۔',
              ),
            ),
            LegalSectionItem(
              title: l10n.tr('2. Gift & Metal Value Estimates', '2. उपहार व सोना/चाँदी अनुमान', '2. تحفے اور سونے چاندی کا تخمینہ'),
              body: l10n.tr(
                'Gold/silver weights and estimated gift values are user-supplied reference notes only and not certified market appraisals.',
                'सोने/चाँदी या उपहार की अनुमानित कीमत केवल आपकी याददाश्त के लिए है, यह कोई प्रमाणित मूल्यांकन नहीं है।',
                'تحفوں یا سونے چاندی کی تخمینی قیمت صرف آپ کے ریکارڈ کے لیے ہے، کوئی سرکاری تخمینہ نہیں۔',
              ),
            ),
            LegalSectionItem(
              title: l10n.tr('3. Thermal Printers & Local Wi-Fi Sync', '3. थर्मल प्रिंटर व वाई-फाई सिंक', '3. تھرمل پرنٹر اور وائی فائی سنک'),
              body: l10n.tr(
                'Receipt printing uses your paired third-party Bluetooth ESC/POS printer, and Live Sync uses your local Wi-Fi/hotspot router. Always verify printed receipts and synced totals during ceremonies.',
                'प्रिंटिंग आपके Bluetooth थर्मल प्रिंटर और लाइव सिंक आपके लोकल Wi-Fi/Hotspot पर निर्भर करता है। बड़े कार्यक्रम में रसीद व जोड़ की जांच स्वयं जरूर करें।',
                'پرنٹنگ آپ کے بلوٹوتھ پرنٹر اور لائیو سنک مقامی وائی فائی پر منحصر ہے۔ تقریب کے دوران رسیدوں کی تصدیق خود کریں۔',
              ),
            ),
          ],
        );

      case LegalDocKind.permissions:
        return LegalDocumentContent(
          title: l10n.permissionsSafetyTitle,
          badge: l10n.tr('Play Store Least-Privilege Audit', 'न्यूनतम व सुरक्षित अनुमतियाँ', 'کم از کم محفوظ اجازتیں'),
          summary: l10n.tr(
            'Vyavahaar requests only optional, feature-specific permissions — zero Location GPS, zero All-Files Access, zero Call Placement, zero Analytics.',
            'व्यवहार केवल ज़रूरी फीचर्स के लिए ही अनुमतियाँ माँगता है — कोई GPS लोकेशन, ऑल-फ़ाइल एक्सेस या ऑटो-कॉल अनुमति नहीं ली जाती।',
            'ویوہار صرف ضروری فیچرز کی اجازت مانگتا ہے — کوئی لوکیشن GPS، آل فائلز رسائی یا آٹو کال اجازت نہیں۔',
          ),
          webUrl: LegalPublisherInfo.privacyUrl,
          permissionRows: buildPermissionAuditRows(l10n),
          sections: [
            LegalSectionItem(
              title: l10n.tr('Permissions Explicitly NOT Used', 'ये संवेदनशील अनुमतियाँ नहीं ली जातीं', 'یہ حساس اجازتیں استعمال نہیں ہوتیں'),
              body: l10n.tr(
                'To pass Google Play Families/Privacy standards cleanly, none of these restricted permissions exist in AndroidManifest:',
                'Google Play सुरक्षा नियमों के अनुसार ऐप में नीचे दी गई कोई भी संवेदनशील अनुमति नहीं है:',
                'Google Play کی پالیسی کے مطابق ایپ میں یہ کوئی حساس اجازت شامل نہیں:',
              ),
              bullets: [
                l10n.tr('No MANAGE_EXTERNAL_STORAGE (uses system FilePicker & Share)', 'MANAGE_EXTERNAL_STORAGE नहीं (केवल सुरक्षित सिस्टम फाइल पिकर)'),
                l10n.tr('No CALL_PHONE or WRITE_CONTACTS (uses read-only import & OS Dialer)', 'CALL_PHONE व WRITE_CONTACTS नहीं (सिर्फ डायलर व रीड-ओनली संपर्क)'),
                l10n.tr('No ACCESS_FINE_LOCATION / Background Location / RECORD_AUDIO', 'कोई GPS लोकेशन या बैकग्राउंड माइक्रोफ़ोन रिकॉर्डिंग नहीं'),
              ],
            ),
          ],
        );
    }
  }

  static List<PermissionAuditRow> buildPermissionAuditRows(AppLocalizations l10n) {
    return [
      PermissionAuditRow(
        permission: 'CAMERA',
        purpose: l10n.tr(
          'Scan Event/Family QR codes or snap a bill receipt photo.',
          'इवेंट/परिवार QR कोड स्कैन करने व बिल की फ़ोटो खींचने के लिए।',
          'QR کوڈ اسکین کرنے اور بل کی تصویر لینے کے لیے۔',
        ),
        cloudSharing: l10n.tr('On-device only • Never uploaded', 'केवल फ़ोन पर • कोई अपलोड नहीं', 'صرف آلے پر • کوئی اپ لوڈ نہیں'),
      ),
      PermissionAuditRow(
        permission: 'READ_CONTACTS',
        purpose: l10n.tr(
          'Optional read-only import of relatives into Vyavahaar; tapping Call opens your OS Dialer.',
          'फ़ोनबुक से रिश्तेदारों का नाम/नंबर चुनने के लिए (केवल पढ़ने हेतु)।',
          'فون بک سے رشتہ داروں کا ڈیٹا درآمد کرنے کے لیے (صرف پڑھنا)۔',
        ),
        cloudSharing: l10n.tr('Never leaves device', 'फ़ोन से बाहर नहीं जाता', 'آلے سے باہر نہیں جاتا'),
      ),
      PermissionAuditRow(
        permission: 'BLUETOOTH_CONNECT / SCAN (neverForLocation)',
        purpose: l10n.tr(
          'Connect to 58mm/80mm ESC/POS Bluetooth thermal receipt printers without GPS.',
          '58mm/80mm ब्लूटूथ थर्मल प्रिंटर से रसीद छापने हेतु (बिना लोकेशन)।',
          'تھرمل پرنٹر سے رسید پرنٹ کرنے کے لیے (بغیر لوکیشن)۔',
        ),
        cloudSharing: l10n.tr('Direct local Bluetooth', 'सीधा लोकल ब्लूटूथ', 'براہِ راست مقامی بلوٹوتھ'),
      ),
      PermissionAuditRow(
        permission: 'INTERNET / ACCESS_WIFI_STATE',
        purpose: l10n.tr(
          'Local Wi-Fi / Hotspot Peer Live Sync & PC Browser Counter Desk only (zero cloud traffic).',
          'केवल लोकल Wi-Fi / Hotspot लाइव सिंक और कंप्यूटर काउंटर डेस्क के लिए।',
          'صرف مقامی وائی فائی لائیو سنک اور پی سی ڈیسک کے لیے۔',
        ),
        cloudSharing: l10n.tr('Local LAN IP only', 'केवल लोकल नेटवर्क', 'صرف مقامی نیٹ ورک'),
      ),
      PermissionAuditRow(
        permission: 'POST_NOTIFICATIONS / RECEIVE_BOOT_COMPLETED',
        purpose: l10n.tr(
          'Local event reminders & live countdown cards scheduled on your phone.',
          'कार्यक्रम याद दिलाने व लाइव काउंटडाउन नोटिफ़िकेशन दिखाने के लिए।',
          'تقریب یاد دہانی اور لائیو کاؤنٹ ڈاؤن دکھانے کے لیے۔',
        ),
        cloudSharing: l10n.tr('Local AlarmManager only', 'केवल लोकल अलार्म', 'صرف مقامی الارم'),
      ),
      PermissionAuditRow(
        permission: 'USE_BIOMETRIC',
        purpose: l10n.tr(
          'Optional fingerprint / screen-lock protection via Android BiometricPrompt.',
          'फ़िंगरप्रिंट या डिवाइस लॉक से व्यवहार बही सुरक्षित रखने हेतु।',
          'فنگر پرنٹ سے ایپ لاک کھولنے کے لیے۔',
        ),
        cloudSharing: l10n.tr('Handled locally by OS', 'Android OS द्वारा लोकल', 'مقامی طور پر OS کے ذریعے'),
      ),
    ];
  }

  static List<FaqEntryItem> buildFaqs(AppLocalizations l10n) {
    return [
      FaqEntryItem(
        question: l10n.tr(
          'Why are Received (Mila) and Given (Diya) shown separately?',
          'मिला (Received) और दिया (Diya) अलग-अलग क्यों दिखता है?',
          'ملا اور دیا الگ الگ کیوں دکھائے جاتے ہیں؟',
        ),
        answer: l10n.tr(
          'Traditional Indian Vyavahaar is a social record, not commercial banking debt. Keeping Mila and Diya separate preserves full cultural accuracy for future return Shagun.',
          'पारंपरिक व्यवहार उधारी नहीं बल्कि सामाजिक रिश्तेदारी का हिसाब है। इसलिए मिला और दिया हमेशा अलग दिखते हैं ताकि भविष्य में सही वापसी शगुन देखा जा सके।',
          'روایتی ویوہار سماجی رشتوں کا ریکارڈ ہے، بینک قرض نہیں۔ اسی لیے ملا اور دیا ہمیشہ الگ رہتے ہیں۔',
        ),
      ),
      FaqEntryItem(
        question: l10n.tr(
          'How do I manage Wedding Kharch, Advance & Pending Vendor Dues?',
          'शादी का बजट, खर्चा, एडवांस व बकाया (टेंट, निमंत्रण, गाड़ी) कैसे देखें?',
          'شادی کا بجٹ، ایڈوانس اور باقی رقم کیسے منظم کریں؟',
        ),
        answer: l10n.tr(
          'Open Budget & Kharch from Home or More tab, pick your ceremony, add categories like Tent, Invitation, or Transport with Total Cost & Advance Paid — Remaining Due updates live.',
          'होम या अधिक टैब से "बजट व खर्च" खोलें। टेंट, निमंत्रण व ट्रांसपोर्ट जैसे खर्च में कुल बिल और एडवांस दर्ज करें — बकाया राशि अपने आप दिखेगी और रिमाइंडर सेट कर सकेंगे।',
          'بجٹ و خرچ سیکشن میں ٹینٹ، دعوت نامہ یا ٹرانسپورٹ کا کل بل اور ایڈوانس درج کریں، باقی رقم خودکار نظر آئے گی۔',
        ),
      ),
      FaqEntryItem(
        question: l10n.tr(
          'How do I organize Relatives by Road / Route (e.g. Unnao to Hardoi Road)?',
          'रिश्तेदारों को सड़क/रूट (उदा. उन्नाव-हरदोई रोड) के अनुसार क्रम में कैसे लगाएँ?',
          'رشتہ داروں کو روڈ/روٹ کے لحاظ سے ترتیب کیسے دیں؟',
        ),
        answer: l10n.tr(
          'Go to People -> Organize tab -> New Route. Add relatives and use Up/Down arrows to set exact travel stops, tick off delivered cards, and share a printable Route PDF.',
          'लोग -> फ़ोल्डर (Organize) टैब -> नया रूट बनाएँ। रिश्तेदारों को जोड़कर ऊपर/नीचे तीर से स्टॉप क्रम तय करें, कार्ड बँटने पर टिक लगाएँ व रूट PDF निकालें।',
          'لوگ -> ترتیب ٹیب -> نیا روٹ بنائیں۔ رشتہ دار شامل کر کے اوپر/نیچے سے ترتیب طے کریں اور PDF نکالیں۔',
        ),
      ),
      FaqEntryItem(
        question: l10n.tr(
          'How do I move data to a new phone safely?',
          'नए फ़ोन में पूरा डेटा और फ़ोटो कैसे ट्रांसफ़र करें?',
          'نئے فون میں ڈیٹا اور تصاویر کیسے منتقل کریں؟',
        ),
        answer: l10n.tr(
          'Tap Backup on Home or Settings -> Encrypted Backup (.zip). Save or share that .zip file with your password, then use Restore on the new phone. You can also sync over Wi-Fi via Live Sync.',
          'होम या सेटिंग्स से "बैकअप" -> "पासवर्ड बैकअप (.zip)" बनाएँ और नए फ़ोन में Restore करें। या दोनों फ़ोनों को एक Wi-Fi/Hotspot पर Live Sync से जोड़ें।',
          'ہوم یا سیٹنگز سے انکرپٹڈ .zip بیک اپ بنا کر نئے فون میں بحال کریں، یا لائیو سنک استعمال کریں۔',
        ),
      ),
      FaqEntryItem(
        question: l10n.tr(
          'What happens if I forget my Encrypted Backup password?',
          'अगर एन्क्रिप्टेड बैकअप का पासवर्ड भूल जाएँ तो क्या होगा?',
          'اگر انکرپٹڈ بیک اپ کا پاس ورڈ بھول جائیں تو کیا ہوگا؟',
        ),
        answer: l10n.tr(
          'Backups use zero-knowledge AES-256-GCM encryption on your device, so nobody (including procsctools) can open them without your password. Always keep a password hint safe.',
          'सुरक्षा के लिए बैकअप केवल आपके डिवाइस पर AES-256-GCM से लॉक होता है। बिना पासवर्ड इसे डेवलपर भी नहीं खोल सकता, इसलिए पासवर्ड सुरक्षित लिखकर रखें।',
          'بیک اپ AES-256-GCM سے مقامی طور پر لاک ہوتا ہے، پاس ورڈ کے بغیر کوئی نہیں کھول سکتا۔',
        ),
      ),
    ];
  }
}

const String kAppPackage = LegalPublisherInfo.packageId;
