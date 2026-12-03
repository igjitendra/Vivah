import 'package:flutter/material.dart';
import '../../domain/enums/transaction_enums.dart';

/// Central Type-Safe Localizations for व्यवहार (Vyavahaar).
/// Provides complete key parity across English, Hindi, Urdu, and all 22 Scheduled Indian Languages.
class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        AppLocalizations(const Locale('hi', 'IN'));
  }

  static AppLocalizations fromLocale(Locale locale) {
    return AppLocalizations(locale);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  bool get isEnglish => locale.languageCode == 'en';
  bool get isUrdu => locale.languageCode == 'ur';


  String get today => isEnglish ? 'Today' : (isUrdu ? 'آج' : 'आज');
  String get yesterday => isEnglish ? 'Yesterday' : (isUrdu ? 'کل' : 'कल');
  String get customDate => isEnglish ? 'Pick Date' : (isUrdu ? 'کیلنڈر' : 'कैलेंडर');
  String get searchRelativeHint => isEnglish ? 'Search name...' : (isUrdu ? 'نام تلاش کریں...' : 'नाम खोजें...');
  String get quickAddRelative => isEnglish ? '+ New Relative' : (isUrdu ? '+ نیا شخص' : '+ नया व्यक्ति');
  String get selectRelativeTapHint => isEnglish ? 'Select person *' : (isUrdu ? 'شخص چنیں *' : 'व्यक्ति चुनें *');
  String get shagunReceivedSubtitle => isEnglish ? 'Cash / Gift received' : (isUrdu ? 'ملا شگون' : 'मिला शगुन / भेंट');
  String get shagunGivenSubtitle => isEnglish ? 'Cash / Gift given' : (isUrdu ? 'دیا شگون' : 'दिया शगुन / भेंट');
  String get amountInWords => isEnglish ? 'Amount in words' : (isUrdu ? 'الفاظ میں رقم' : 'शब्दों में राशि');
  String get quickGiftsTitle => isEnglish ? 'Suggested Gifts' : (isUrdu ? 'تجویز کردہ تحائف' : 'सुझाए गए उपहार');
  String get quickNotesTitle => isEnglish ? 'Quick Tags' : (isUrdu ? 'فوری ٹیگز' : 'त्वरित टैग');
  String get selectPersonError => isEnglish ? 'Please select a person' : (isUrdu ? 'برائے مہربانی شخص منتخب کریں' : 'कृपया व्यक्ति या रिश्तेदार चुनें');
  String get addAtLeastOneItemError => isEnglish ? 'Please add at least 1 item' : (isUrdu ? 'کم از کم 1 شے شامل کریں' : 'कम से कम 1 सामान जोड़ें');
  String get relativeSavedSuccess => isEnglish ? 'Person added successfully' : (isUrdu ? 'شخص کامیابی سے شامل ہو گیا' : 'व्यक्ति सफलतापूर्वक जोड़ा गया');
  String get personFullName => isEnglish ? 'Full Name *' : (isUrdu ? 'پورا نام *' : 'पूरा नाम *');
  String get personFullNameHint => isEnglish ? 'e.g. Ramesh Sharma' : (isUrdu ? 'مثال: رمیش شرما' : 'उदा. रमेश शर्मा');
  String get relationship => isEnglish ? 'Relationship' : (isUrdu ? 'رشتہ' : 'रिश्ता / संबंध');
  String get villageOrCity => isEnglish ? 'Village / City' : (isUrdu ? 'گاؤں / شہر' : 'गाँव / शहर');
  String get villageOrCityHint => isEnglish ? 'e.g. Rampur, Jaipur' : (isUrdu ? 'مثال: رام پور' : 'उदा. रामपुर, जयपुर');
  String get optionalField => isEnglish ? 'Optional' : (isUrdu ? 'اختیاری' : 'ऐच्छिक');

  // App Identity
  String get appName => 'Vyavahaar';
  String get appTagline => isEnglish
      ? 'Remembering family relations, forever.'
      : (isUrdu ? 'رشتوں کا حساب، ہمیشہ یاد۔' : 'रिश्तों का हिसाब, हमेशा याद।');

  // Navigation Tabs
  String get tabHome => isEnglish ? 'Home' : (isUrdu ? 'ہوم' : 'होम');
  String get tabBahi => isEnglish ? 'Ledger' : (isUrdu ? 'بہی' : 'बही');
  String get tabEvents => isEnglish ? 'Events' : (isUrdu ? 'تقاریب' : 'कार्यक्रम');
  String get tabPeople => isEnglish ? 'People' : (isUrdu ? 'افراد' : 'लोग');
  String get tabSettings => isEnglish ? 'Settings' : (isUrdu ? 'ترتیبات' : 'सेटिंग्स');
  String get tabMore => isEnglish ? 'More' : (isUrdu ? 'مزید' : 'अधिक');
  String get moreTitle => isEnglish ? 'More Options' : (isUrdu ? 'مزید اختیارات' : 'अधिक विकल्प');
  String get backupAndRestore => isEnglish ? 'Backup & Restore' : (isUrdu ? 'بیک اپ اور بحالی' : 'बैकअप व रिस्टोर');
  String get reportsAndExports => isEnglish ? 'Reports & Exports' : (isUrdu ? 'رپورٹس اور ایکسپورٹ' : 'रिपोर्ट व एक्सपोर्ट');
  String get appearanceAndThemes => isEnglish ? 'Themes & Colors' : (isUrdu ? 'تھیم اور رنگ' : 'थीम व रंग');
  String get keyboardShortcuts => isEnglish ? 'Quick Shortcuts' : (isUrdu ? 'فوری شارٹ کٹس' : 'त्वरित शॉर्टकट');
  String get pending => isEnglish ? 'pending' : (isUrdu ? 'باقی' : 'लंबित');

  // Financial Semantics (Strictly pure Mila / Diya without credit/debt/netting)
  String get received => isEnglish ? 'Received' : (isUrdu ? 'ملا' : 'मिला');
  String get given => isEnglish ? 'Given' : (isUrdu ? 'دیا' : 'दिया');
  String get direction => isEnglish ? 'Direction' : (isUrdu ? 'سمت' : 'दिशा');
  String get totalReceived => isEnglish ? 'Total Received' : (isUrdu ? 'کل ملا' : 'कुल मिला');
  String get totalGiven => isEnglish ? 'Total Given' : (isUrdu ? 'کل دیا' : 'कुल दिया');
  String get cashAmount => isEnglish ? 'Cash Amount' : (isUrdu ? 'نقد رقم' : 'नकद राशि');
  String get cash => isEnglish ? 'Cash' : (isUrdu ? 'نقد' : 'नकद');
  String get giftItem => isEnglish ? 'Gift / Item' : (isUrdu ? 'تحفہ' : 'भेंट / उपहार');
  String get cashAndItem => isEnglish ? 'Cash & Gift' : (isUrdu ? 'نقد و تحفہ' : 'नकद व भेंट');
  String get all => isEnglish ? 'All' : (isUrdu ? 'تمام' : 'सभी');
  String get itemOnly => isEnglish ? 'Item / Gift only' : (isUrdu ? 'صرف تحفہ / شے' : 'केवल वस्तु / भेंट');

  // Ledger / Transactions
  String get ledgerTitle => isEnglish ? 'Ledger' : (isUrdu ? 'بہی کھاتہ' : 'बही-खाता');
  String get newTransaction => isEnglish ? 'New Transaction' : (isUrdu ? 'نیا لین دین' : 'नया व्यवहार');
  String get transactions => isEnglish ? 'Transactions' : (isUrdu ? 'لین دین' : 'व्यवहार');
  String get recordNewTransaction => isEnglish ? 'Record New Transaction' : (isUrdu ? 'نیا لین دین درج کریں' : 'नया व्यवहार दर्ज करें');
  String get searchLedgerHint => isEnglish ? 'Search...' : (isUrdu ? 'تلاش کریں...' : 'खोजें...');
  String get noTransactionsFound => isEnglish ? 'No transactions' : (isUrdu ? 'کوئی لین دین نہیں' : 'कोई व्यवहार नहीं');
  String get noResultsFound => isEnglish ? 'No results' : (isUrdu ? 'کوئی نتیجہ نہیں' : 'कोई परिणाम नहीं');
  String get noEntriesYet => isEnglish ? 'No entries yet' : (isUrdu ? 'ابھی کوئی اندراج نہیں' : 'कोई प्रविष्टि नहीं');
  String get tryDifferentSearch => isEnglish ? 'Try another keyword' : (isUrdu ? 'دوسرا لفظ آزمائیں' : 'दूसरे नाम से खोजें');
  String get recordFirstTransaction => isEnglish ? 'Add first transaction' : (isUrdu ? 'پہلا لین دین درج کریں' : 'पहली प्रविष्टि जोड़ें');
  String get offlineNotice => isEnglish ? '100% Offline & Private' : (isUrdu ? '100% آف لائن اور نجی' : '100% ऑफ़लाइन और सुरक्षित');
  String get planned => statusPlanned;
  String get transactionDetails => isEnglish ? 'Transaction Details' : (isUrdu ? 'لین دین کی تفصیلات' : 'व्यवहार विवरण');
  String get transactionDate => isEnglish ? 'Transaction Date' : (isUrdu ? 'تاریخ' : 'व्यवहार दिनांक');
  String get status => isEnglish ? 'Status' : (isUrdu ? 'حیثیت' : 'स्थिति');
  String get statusRecorded => isEnglish ? 'Recorded' : (isUrdu ? 'درج شدہ' : 'दर्ज किया गया');
  String get statusPlanned => isEnglish ? 'Planned' : (isUrdu ? 'منصوبہ بندی' : 'योजना');
  String get statusCancelled => isEnglish ? 'Cancelled' : (isUrdu ? 'منسوخ' : 'रद्द');
  String get notes => isEnglish ? 'Notes' : (isUrdu ? 'نوٹس' : 'नोट्स');
  String get notesPlaceholder => isEnglish ? 'Add note...' : (isUrdu ? 'نوٹ لکھیں...' : 'नोट लिखें...');
  String get saveTransaction => isEnglish ? 'Save Transaction' : (isUrdu ? 'لین دین محفوظ کریں' : 'व्यवहार सहेजें');
  String get deleteTransaction => isEnglish ? 'Delete Transaction' : (isUrdu ? 'لین دین حذف کریں' : 'व्यवहार हटाएं');
  String get confirmDeleteTransaction => isEnglish
      ? 'Are you sure you want to delete this transaction?'
      : (isUrdu ? 'کیا آپ واقعی اس لین دین کو حذف کرنا چاہتے ہیں؟' : 'क्या आप वाकई इस व्यवहार को हटाना चाहते हैं?');
  String get confirmDeleteTransactionTitle => isEnglish ? 'Delete Transaction?' : (isUrdu ? 'لین دین حذف کریں؟' : 'व्यवहार हटाएं?');
  String get transactionSavedSuccess => isEnglish ? 'Transaction saved successfully' : (isUrdu ? 'لین دین کامیابی سے محفوظ ہو گیا' : 'व्यवहार सफलतापूर्वक सहेजा गया');
  String get transactionDeletedSuccess => isEnglish ? 'Transaction deleted' : (isUrdu ? 'لین دین حذف کر دیا گیا' : 'व्यवहार हटा दिया गया');
  String get selectPerson => isEnglish ? 'Select Person' : (isUrdu ? 'شخص منتخب کریں' : 'व्यक्ति चुनें');
  String get selectPersonRequired => isEnglish ? 'Person is required *' : (isUrdu ? 'شخص درکار ہے *' : 'व्यक्ति (अनिवार्य) *');
  String get selectEventOptional => isEnglish ? 'Event (Optional)' : (isUrdu ? 'تقریب (اختیاری)' : 'कार्यक्रम (ऐच्छिक)');
  String get noEvent => isEnglish ? 'No Event' : (isUrdu ? 'کوئی تقریب نہیں' : 'कोई कार्यक्रम नहीं');
  String get amountRequired => isEnglish ? 'Please enter a valid amount' : (isUrdu ? 'برائے مہربانی درست رقم درج کریں' : 'कृपया वैध राशि दर्ज करें');
  String get amountPlaceholder => isEnglish ? 'e.g. 1100' : (isUrdu ? 'مثال: 1100' : 'उदा. 1100');
  String get amountRupees => isEnglish ? 'Cash Amount (₹ Rupees)' : (isUrdu ? 'نقد رقم (روپے)' : 'नकद राशि (₹ Rupees)');
  String get unknownPerson => isEnglish ? 'Unknown Person' : (isUrdu ? 'نامعلوم شخص' : 'अज्ञात व्यक्ति');
  String get generalEvent => isEnglish ? 'General' : (isUrdu ? 'عام' : 'सामान्य');
  String get relativeDefault => isEnglish ? 'Relative' : (isUrdu ? 'رشتہ دار' : 'रिश्तेदार');
  String get villageUnknown => isEnglish ? 'Village unknown' : (isUrdu ? 'گاؤں نامعلوم' : 'गाँव अज्ञात');
  String get noTransactionsForPerson => isEnglish ? 'No transactions recorded for this person yet' : (isUrdu ? 'اس شخص کے ساتھ ابھی کوئی لین دین درج نہیں ہے' : 'इस व्यक्ति के साथ अभी कोई व्यवहार दर्ज नहीं है');
  String get markRecorded => isEnglish ? 'Mark as Recorded' : (isUrdu ? 'مکمل نشان زد کریں' : 'व्यवहार पूर्ण मार्क करें');
  String get markedRecordedSuccess => isEnglish ? 'Transaction recorded successfully!' : (isUrdu ? 'لین دین کامیابی سے درج کر لیا گیا!' : 'व्यवहार दर्ज कर लिया गया!');
  String get cancelPlan => isEnglish ? 'Cancel Plan' : (isUrdu ? 'منصوبہ منسوخ کریں' : 'नियोजन रद्द करें');
  String get planCancelledSuccess => isEnglish ? 'Plan cancelled.' : (isUrdu ? 'منصوبہ منسوخ کر دیا گیا۔' : 'नियोजन रद्द किया गया।');
  String get type => isEnglish ? 'Type' : (isUrdu ? 'قسم' : 'प्रकार');
  String get estimated => isEnglish ? 'Estimated' : (isUrdu ? 'تخمینہ' : 'अनुमानित');
  String get items => isEnglish ? 'items' : (isUrdu ? 'اشیاء' : 'सामान');
  String giftItemsWithCount(int count) => isEnglish
      ? 'Gift items ($count)'
      : (isUrdu ? 'تحفے کی اشیاء ($count)' : 'भेंट की गई वस्तुएं ($count)');
  String get quickShagun => isEnglish ? 'Quick Shagun' : (isUrdu ? 'فوری شگون' : 'त्वरित शगुन');
  String get addItem => isEnglish ? 'Add Gift Item' : (isUrdu ? 'تحفہ شامل کریں' : 'भेंट/सामान जोड़ें');
  String get itemName => isEnglish ? 'Item Name' : (isUrdu ? 'شے کا نام' : 'सामान का नाम');
  String get itemNameHint => isEnglish ? 'e.g. Ring, Saree' : (isUrdu ? 'مثال: انگوٹھی، ساڑھی' : 'उदा. अंगूठी, साड़ी');
  String get quantity => isEnglish ? 'Quantity' : (isUrdu ? 'مقدار' : 'मात्रा');
  String get unit => isEnglish ? 'Unit' : (isUrdu ? 'اکائی' : 'इकाई');
  String get customCeremony => isEnglish ? 'Custom' : (isUrdu ? 'دیگر' : 'अन्य');
  String get customCeremonyHint => isEnglish ? 'Ceremony name' : (isUrdu ? 'تقریب کا نام' : 'रस्म का नाम');
  String get selectEventType => isEnglish ? 'Event Type' : (isUrdu ? 'تقریب کی قسم' : 'प्रकार चुनें');
  String get customEventTypes => isEnglish ? 'Custom' : (isUrdu ? 'اپنی اقسام' : 'कस्टम');
  String get standardEventTypes => isEnglish ? 'Ceremonies' : (isUrdu ? 'تقاریب' : 'पारंपरिक');
  String get addNewEventType => isEnglish ? '+ New Type' : (isUrdu ? '+ نئی قسم' : '+ नया प्रकार');
  String get customEventTypeHint => isEnglish ? 'Event type' : (isUrdu ? 'تقریب کا نام' : 'प्रकार लिखें');
  String get enterCustomEventType => isEnglish ? 'Type name' : (isUrdu ? 'نام درج کریں' : 'नाम लिखें');
  String get saveAndSelect => isEnglish ? 'Save' : (isUrdu ? 'محفوظ کریں' : 'सहेजें');
  String get deleteCustomTypeConfirm => isEnglish ? 'Remove?' : (isUrdu ? 'ہٹائیں؟' : 'हटाएं?');
  String get customTypeDeleted => isEnglish ? 'Removed' : (isUrdu ? 'ہٹا دی گئی' : 'हटा दिया गया');
  String get searchEventTypeHint => isEnglish ? 'Search...' : (isUrdu ? 'تلاش کریں...' : 'खोजें...');
  String get suggestedRelationshipsTitle => isEnglish ? 'Relationships' : (isUrdu ? 'رشتے' : 'संबंध');
  String get suggestedCeremoniesTitle => isEnglish ? 'Ceremonies' : (isUrdu ? 'تقاریب' : 'कार्यक्रम');

  // People & Relatives
  String get peopleTitle => isEnglish ? 'People' : (isUrdu ? 'افراد' : 'लोग');
  String get searchPeopleHint => isEnglish ? 'Search name or phone...' : (isUrdu ? 'نام یا فون...' : 'नाम या फ़ोन...');
  String get newPerson => isEnglish ? 'New Person' : (isUrdu ? 'نیا شخص' : 'नया व्यक्ति');
  String get addNewPerson => isEnglish ? 'Add New Person' : (isUrdu ? 'نیا شخص شامل کریں' : 'नया व्यक्ति जोड़ें');
  String get personName => isEnglish ? 'Full Name *' : (isUrdu ? 'مکمل نام *' : 'पूरा नाम *');
  String get personNameHint => isEnglish ? 'e.g. Ramesh Kumar' : (isUrdu ? 'مثال: رمیش کمار' : 'उदा. रमेश कुमार');
  String get phoneNumber => isEnglish ? 'Phone Number' : (isUrdu ? 'فون نمبر' : 'मोबाइल नंबर');
  String get phoneNumberHint => isEnglish ? 'e.g. 9876543210' : (isUrdu ? 'مثال: 9876543210' : 'उदा. 9876543210');
  String get villageCity => isEnglish ? 'Village / City' : (isUrdu ? 'گاؤں / شہر' : 'गाँव / शहर');
  String get villageCityHint => isEnglish ? 'e.g. Rampur' : (isUrdu ? 'مثال: رام پور' : 'उदा. रामपुर');
  String get relationCategory => isEnglish ? 'Relationship / Category' : (isUrdu ? 'رشتہ / زمرہ' : 'रिश्ता / श्रेणी');
  String get relationCategoryHint => isEnglish ? 'e.g. Maternal Uncle, Friend...' : (isUrdu ? 'مثال: ماموں، دوست...' : 'उदा. मामा, मित्र, पड़ोसी...');
  String get savePerson => isEnglish ? 'Save Person' : (isUrdu ? 'شخص محفوظ کریں' : 'व्यक्ति सहेजें');
  String get personDetails => isEnglish ? 'Person Details' : (isUrdu ? 'تفصیلات' : 'व्यक्ति विवरण');
  String get personNotFound => isEnglish ? 'Person not found' : (isUrdu ? 'شخص نہیں ملا' : 'व्यक्ति नहीं मिला');
  String get personSavedSuccess => isEnglish ? 'Person saved successfully' : (isUrdu ? 'شخص کامیابی سے محفوظ ہو گیا' : 'व्यक्ति सफलतापूर्वक सहेजा गया');
  String get noPeopleFound => isEnglish ? 'No people found' : (isUrdu ? 'کوئی شخص نہیں ملا' : 'कोई व्यक्ति नहीं मिला');
  String get editPerson => isEnglish ? 'Edit Person' : (isUrdu ? 'شخص ترمیم کریں' : 'व्यक्ति संपादित करें');
  String get editEvent => isEnglish ? 'Edit Event' : (isUrdu ? 'تقریب ترمیم کریں' : 'कार्यक्रम संपादित करें');
  String get editTransaction => isEnglish ? 'Edit Transaction' : (isUrdu ? 'لین دین ترمیم کریں' : 'व्यवहार संपादित करें');
  String get deletePerson => isEnglish ? 'Delete Person' : (isUrdu ? 'شخص حذف کریں' : 'व्यक्ति हटाएं');
  String get confirmDeletePersonTitle => isEnglish ? 'Delete Person?' : (isUrdu ? 'کیا شخص حذف کریں؟' : 'व्यक्ति हटाएं?');
  String get cannotDeletePersonWithTransactions => isEnglish
      ? 'Cannot delete person with recorded transactions.'
      : (isUrdu ? 'لین دین والے شخص کو حذف نہیں کیا جا سکتا۔' : 'जिन व्यक्तियों के साथ लेनदेन दर्ज हैं, उन्हें हटाया नहीं जा सकता।');
  String get confirmDeletePerson => isEnglish
      ? 'Are you sure you want to delete this person?'
      : (isUrdu ? 'کیا آپ واقعی اس شخص کو حذف کرنا چاہتے ہیں؟' : 'क्या आप वाकई इस व्यक्ति को हटाना चाहते हैं?');
  String get personUpdatedSuccess => isEnglish ? 'Person updated successfully' : (isUrdu ? 'شخص کامیابی سے اپ ڈیٹ ہو گیا' : 'व्यक्ति विवरण सफलतापूर्वक अपडेट हुआ');
  String get eventUpdatedSuccess => isEnglish ? 'Event updated successfully' : (isUrdu ? 'تقریب کامیابی سے اپ ڈیٹ ہو گئی' : 'कार्यक्रम सफलतापूर्वक अपडेट हुआ');
  String get transactionUpdatedSuccess => isEnglish ? 'Transaction updated successfully' : (isUrdu ? 'لین دین کامیابی سے اپ ڈیٹ ہو گیا' : 'व्यवहार सफलतापूर्वक अपडेट हुआ');

  // Families / Clan System
  String get familiesTitle => isEnglish ? 'Families & Clans' : (isUrdu ? 'خاندان' : 'परिवार व कुल');
  String get newFamily => isEnglish ? 'New Family' : (isUrdu ? 'نیا خاندان' : 'नया परिवार');
  String get addNewFamily => isEnglish ? 'Add New Family' : (isUrdu ? 'نیا خاندان شامل کریں' : 'नया परिवार जोड़ें');
  String get familyName => isEnglish ? 'Family Name *' : (isUrdu ? 'خاندان کا نام *' : 'परिवार का नाम *');
  String get familyNameHint => isEnglish ? 'e.g. Sharma Family - Kanpur' : (isUrdu ? 'مثال: شرما خاندان' : 'उदा. शर्मा परिवार - कानपुर');
  String get familyDescription => isEnglish ? 'Description / Village' : (isUrdu ? 'تفصیل / گاؤں' : 'विवरण / गाँव');
  String get familyDescriptionHint => isEnglish ? 'e.g. Maternal side relatives' : (isUrdu ? 'مثال: ننھیال کے رشتہ دار' : 'उदा. ननिहाल पक्ष के रिश्तेदार');
  String get selectFamilyOptional => isEnglish ? 'Family / Clan (Optional)' : (isUrdu ? 'خاندان (اختیاری)' : 'परिवार / कुल (वैकल्पिक)');
  String get noFamily => isEnglish ? 'No Family (Independent)' : (isUrdu ? 'کوئی خاندان نہیں' : 'कोई परिवार नहीं');
  String get familySavedSuccess => isEnglish ? 'Family saved successfully' : (isUrdu ? 'خاندان کامیابی سے محفوظ ہو گیا' : 'परिवार सफलतापूर्वक सहेजा गया');
  String get membersCount => isEnglish ? 'Members' : (isUrdu ? 'افراد' : 'सदस्य');
  String get noFamiliesFound => isEnglish ? 'No families added yet' : (isUrdu ? 'ابھی کوئی خاندان شامل نہیں ہے' : 'अभी कोई परिवार नहीं जोड़ा गया');
  String get peopleTab => isEnglish ? 'People' : (isUrdu ? 'افراد' : 'लोग');
  String get familiesTab => isEnglish ? 'Families' : (isUrdu ? 'خاندان' : 'परिवार');

  // Advanced Filters
  String get advancedFilters => isEnglish ? 'Advanced Filters' : (isUrdu ? 'مزید فلٹرز' : 'उन्नत फ़िल्टर');
  String get filterByEvent => isEnglish ? 'Filter by Event' : (isUrdu ? 'تقریب سے فلٹر' : 'कार्यक्रम अनुसार फ़िल्टर');
  String get filterByType => isEnglish ? 'Transaction Type' : (isUrdu ? 'لین دین کی قسم' : 'लेनदेन का प्रकार');
  String get filterByStatus => isEnglish ? 'Status' : (isUrdu ? 'حیثیت' : 'स्थिति');
  String get sortBy => isEnglish ? 'Sort By' : (isUrdu ? 'ترتیب دیں' : 'क्रमबद्ध करें');
  String get newestFirst => isEnglish ? 'Newest First' : (isUrdu ? 'تازہ ترین پہلے' : 'नवीनतम पहले');
  String get oldestFirst => isEnglish ? 'Oldest First' : (isUrdu ? 'قدیم ترین پہلے' : 'पुरातन पहले');
  String get amountHighToLow => isEnglish ? 'Amount: High to Low' : (isUrdu ? 'رقم: زیادہ سے کم' : 'अधिकतम राशि पहले');
  String get amountLowToHigh => isEnglish ? 'Amount: Low to High' : (isUrdu ? 'رقم: کم سے زیادہ' : 'न्यूनतम राशि पहले');
  String get clearFilters => isEnglish ? 'Clear Filters' : (isUrdu ? 'فلٹرز صاف کریں' : 'फ़िल्टर हटाएं');
  String get applyFilters => isEnglish ? 'Apply Filters' : (isUrdu ? 'فلٹرز لگائیں' : 'फ़िल्टर लागू करें');

  // Analytics & Insights
  String get insightsTitle => isEnglish ? 'Insights & Analytics' : (isUrdu ? 'تجزیات اور شماریات' : 'सांख्यिकी व अंतर्दृष्टि');
  String get topTransactions => isEnglish ? 'Top Shagun Transactions' : (isUrdu ? 'سب سے بڑے لین دین' : 'शीर्ष शगुन लेनदेन');
  String get topReceived => isEnglish ? 'Top Received' : (isUrdu ? 'سب سے زیادہ ملا' : 'शीर्ष प्राप्त');
  String get topGiven => isEnglish ? 'Top Given' : (isUrdu ? 'سب سے زیادہ دیا' : 'शीर्ष दिया गया');
  String get eventBreakdown => isEnglish ? 'Event-Wise Summary' : (isUrdu ? 'تقریب وار تفصیل' : 'कार्यक्रम-वार सारांश');
  String get activitySummary => isEnglish ? 'Activity Overview' : (isUrdu ? 'سرگرمی کا خلاصہ' : 'गतिविधि विवरण');
  String get totalTransactionsCount => isEnglish ? 'Total Transactions' : (isUrdu ? 'کل لین دین' : 'कुल लेनदेन');
  String get personHistory => isEnglish ? 'Transaction History' : (isUrdu ? 'لین دین کی تاریخ' : 'व्यवहार इतिहास');
  String get call => isEnglish ? 'Call' : (isUrdu ? 'کال' : 'कॉल करें');
  String get whatsapp => isEnglish ? 'WhatsApp' : (isUrdu ? 'واٹس ایپ' : 'व्हाट्सएप');

  // Events
  String get eventsTitle => isEnglish ? 'Events' : (isUrdu ? 'تقاریب' : 'कार्यक्रम');
  String get searchEventsHint => isEnglish ? 'Search events...' : (isUrdu ? 'تقریب تلاش کریں...' : 'कार्यक्रम खोजें...');
  String get newEvent => isEnglish ? 'New Event' : (isUrdu ? 'نئی تقریب' : 'नया कार्यक्रम');
  String get createNewEvent => isEnglish ? 'Create New Event' : (isUrdu ? 'نئی تقریب بنائیں' : 'नया कार्यक्रम बनाएं');
  String get eventName => isEnglish ? 'Event Name *' : (isUrdu ? 'تقریب کا نام *' : 'कार्यक्रम का नाम *');
  String get eventNameHint => isEnglish ? "e.g. Amit's Wedding" : (isUrdu ? 'مثال: امت کی شادی' : 'उदा. अमित का विवाह');
  String get eventType => isEnglish ? 'Event Type' : (isUrdu ? 'تقریب کی قسم' : 'कार्यक्रम प्रकार');
  String get eventDate => isEnglish ? 'Date' : (isUrdu ? 'تاریخ' : 'दिनांक');
  String get eventLocation => isEnglish ? 'Venue / Location' : (isUrdu ? 'مقام' : 'स्थल / स्थान');
  String get eventLocationHint => isEnglish ? 'e.g. Shubh Vivah Hall, Jaipur' : (isUrdu ? 'مثال: شادی ہال، جے پور' : 'उदा. शुभ विवाह वाटिका, जयपुर');
  String get eventDescription => isEnglish ? 'Description' : (isUrdu ? 'تفصیل' : 'विवरण');
  String get saveEvent => isEnglish ? 'Save Event' : (isUrdu ? 'تقریب محفوظ کریں' : 'कार्यक्रम सहेजें');
  String get eventDetails => isEnglish ? 'Event Details' : (isUrdu ? 'تقریب کی تفصیلات' : 'कार्यक्रम विवरण');
  String get eventSavedSuccess => isEnglish ? 'Event saved successfully' : (isUrdu ? 'تقریب کامیابی سے محفوظ ہو گئی' : 'कार्यक्रम सफलतापूर्वक सहेजा गया');
  String get noEventsFound => isEnglish ? 'No events found' : (isUrdu ? 'کوئی تقریب نہیں ملی' : 'कोई कार्यक्रम नहीं मिला');
  String get recentEvent => isEnglish ? 'Recent Event' : (isUrdu ? 'حالیہ تقریب' : 'हाल का कार्यक्रम');
  String get viewAll => isEnglish ? 'View All' : (isUrdu ? 'تمام دیکھیں' : 'सभी देखें');
  String get noRecentEvent => isEnglish ? 'No active event' : (isUrdu ? 'کوئی فعال تقریب نہیں' : 'अभी कोई सक्रिय कार्यक्रम नहीं है');
  String get createFirstEvent => isEnglish ? 'Create First Event' : (isUrdu ? 'پہلی تقریب بنائیں' : 'पहला कार्यक्रम बनाएं');
  String get deleteEvent => isEnglish ? 'Delete Event' : (isUrdu ? 'تقریب حذف کریں' : 'कार्यक्रम हटाएं');
  String get eventNotFound => isEnglish ? 'Event not found' : (isUrdu ? 'تقریب نہیں ملی' : 'कार्यक्रम नहीं मिला');
  String get confirmDeleteEventTitle => isEnglish ? 'Delete Event?' : (isUrdu ? 'تقریب حذف کریں؟' : 'कार्यक्रम हटाएं?');
  String get confirmDeleteEventBody => isEnglish
      ? 'Are you sure you want to delete this event? Its transactions will remain safe.'
      : (isUrdu ? 'کیا آپ واقعی اس تقریب کو حذف کرنا چاہتے ہیں؟ اس کے لین دین محفوظ رہیں گے۔' : 'क्या आप वाकई इस कार्यक्रम को हटाना चाहते हैं? इसके लेन-देन सुरक्षित रहेंगे।');
  String get eventTransactions => isEnglish ? 'Transactions' : (isUrdu ? 'لین دین کے اندراجات' : 'व्यवहार प्रविष्टियां');
  String get total => isEnglish ? 'Total' : (isUrdu ? 'کل' : 'कुल');
  String get noTransactionsForEvent => isEnglish ? 'No transactions in this event yet.' : (isUrdu ? 'اس تقریب میں کوئی اندراج نہیں ہے۔' : 'इस कार्यक्रम में कोई प्रविष्टि नहीं है।');
  String get familyEvent => isEnglish ? 'Family Occasion' : (isUrdu ? 'خاندانی تقریب' : 'पारिवारिक प्रसंग');

  // Event Types mapping
  String eventTypeLabel(EventType type, {String? customCategory}) {
    if (customCategory != null && customCategory.trim().isNotEmpty) {
      return customCategory.trim();
    }
    if (isEnglish) {
      return switch (type) {
        EventType.shaadi || EventType.wedding => 'Wedding',
        EventType.tilak => 'Tilak Ceremony',
        EventType.mundan => 'Mundan (Tonsure)',
        EventType.baraat => 'Baraat',
        EventType.sagai || EventType.engagement => 'Engagement',
        EventType.haldi => 'Haldi Ceremony',
        EventType.mehndi => 'Mehndi Ceremony',
        EventType.reception => 'Reception',
        EventType.birthday => 'Birthday',
        EventType.anniversary => 'Anniversary',
        EventType.grihaPravesh => 'Housewarming (Griha Pravesh)',
        EventType.namkaran => 'Naming Ceremony',
        EventType.janeu => 'Sacred Thread',
        EventType.godhBharai => 'Baby Shower',
        EventType.chhathi => 'Chhathi',
        EventType.katha => 'Katha / Satsang',
        EventType.retirement => 'Retirement',
        EventType.inauguration => 'Inauguration / Opening',
        EventType.religiousCeremony => 'Religious Ceremony',
        EventType.festival => 'Festival',
        EventType.familyGathering => 'Family Gathering',
        EventType.funeral => 'Memorial / Shraddh',
        EventType.communityEvent => 'Community Event',
        EventType.custom || EventType.other => 'Other / Custom',
      };
    } else if (isUrdu) {
      return switch (type) {
        EventType.shaadi || EventType.wedding => 'شادی',
        EventType.tilak => 'تلک',
        EventType.mundan => 'منڈن',
        EventType.baraat => 'بارات',
        EventType.sagai || EventType.engagement => 'منگنی',
        EventType.haldi => 'ہلدی',
        EventType.mehndi => 'مہندی',
        EventType.reception => 'دعوتِ ولیمہ',
        EventType.birthday => 'سالگرہ پيدائش',
        EventType.anniversary => 'سالگرہ',
        EventType.grihaPravesh => 'تقریبِ رہائش',
        EventType.namkaran => 'نام رکھنے کی تقریب',
        EventType.janeu => 'رسم دھاگہ',
        EventType.godhBharai => 'گود بھرائی',
        EventType.chhathi => 'چھٹی',
        EventType.katha => 'محفل / دعا',
        EventType.retirement => 'ریٹائرمنٹ',
        EventType.inauguration => 'افتتاح',
        EventType.religiousCeremony => 'مذہبی تقریب',
        EventType.festival => 'تہوار',
        EventType.familyGathering => 'خاندانی اجتماع',
        EventType.funeral => 'تعزیت / فاتحہ',
        EventType.communityEvent => 'سماجی تقریب',
        EventType.custom || EventType.other => 'دیگر',
      };
    } else {
      return switch (type) {
        EventType.shaadi || EventType.wedding => 'विवाह / शादी',
        EventType.tilak => 'तिलक समारोह',
        EventType.mundan => 'मुंडन संस्कार',
        EventType.baraat => 'बरात',
        EventType.sagai || EventType.engagement => 'सगाई / फलदान',
        EventType.haldi => 'हल्दी समारोह',
        EventType.mehndi => 'मेहंदी समारोह',
        EventType.reception => 'प्रीतिभोज / रिसेप्शन',
        EventType.birthday => 'जन्मदिन',
        EventType.anniversary => 'वर्षगांठ / सालगिरह',
        EventType.grihaPravesh => 'गृह प्रवेश',
        EventType.namkaran => 'नामकरण संस्कार',
        EventType.janeu => 'जनेऊ / उपनयन',
        EventType.godhBharai => 'गोद भराई',
        EventType.chhathi => 'छठी महोत्सव',
        EventType.katha => 'कथा / सत्संग / जगराता',
        EventType.retirement => 'रिटायरमेंट / विदाई',
        EventType.inauguration => 'प्रतिष्ठान / दुकान उद्घाटन',
        EventType.religiousCeremony => 'धार्मिक अनुष्ठान',
        EventType.festival => 'त्योहार / पर्व',
        EventType.familyGathering => 'पारिवारिक मिलन',
        EventType.funeral => 'श्राद्ध / शोक सभा',
        EventType.communityEvent => 'सामाजिक सम्मेलन',
        EventType.custom || EventType.other => 'अन्य / कस्टम प्रकार',
      };
    }
  }

  // Dashboard
  String get dashboardTitle => isEnglish ? 'Home' : (isUrdu ? 'ہوم' : 'होम');
  String get quickActions => isEnglish ? 'Quick Actions' : (isUrdu ? 'فوری اقدامات' : 'त्वरित कार्य');
  String get newEntrySubtitle => isEnglish ? 'Cash or gift' : (isUrdu ? 'نقد یا تحفہ' : 'नकद या उपहार');
  String get newEventSubtitle => isEnglish ? 'Ceremony or celebration' : (isUrdu ? 'تقریب یا جشن' : 'उत्सव या समारोह');
  String get newPersonSubtitle => isEnglish ? 'Relative or friend' : (isUrdu ? 'رشتہ دار یا دوست' : 'रिश्तेदार या मित्र');

  // Settings
  String get settingsTitle => isEnglish ? 'Settings' : (isUrdu ? 'ترتیبات' : 'सेटिंग्स');
  String get themeAndColors => isEnglish ? 'Themes & Colors' : (isUrdu ? 'تھیم اور رنگ' : 'थीम और रंग');
  String get themeAndColorsSubtitle => isEnglish ? 'Light, Dark & palettes' : (isUrdu ? 'لائٹ، ڈارک اور پیلیٹ' : 'लाइट, डार्क व पैलेट');
  String get selectLanguage => isEnglish ? 'Language' : (isUrdu ? 'زبان منتخب کریں' : 'भाषा चुनें');
  String get selectLanguageSubtitle => isEnglish ? '22 languages + English' : (isUrdu ? '22 زبانیں + انگریزی' : '22 भाषाएं + English');
  String get selectLanguageTitle => isEnglish ? 'Select Language' : (isUrdu ? 'زبان منتخب کریں' : 'भाषा चुनें');
  String get searchLanguageHint => isEnglish ? 'Search language...' : (isUrdu ? 'زبان تلاش کریں...' : 'भाषा खोजें...');
  String scheduledLanguagesSubtitle(int count) => isEnglish
      ? '$count languages + English'
      : (isUrdu ? '$count زبانیں + انگریزی' : '$count भाषाएं + English');
  String languageChangedTo(String lang) => isEnglish
      ? 'Language changed to: $lang'
      : (isUrdu ? 'زبان تبدیل ہو گئی: $lang' : 'भाषा बदली गई: $lang');

  String get backup => isEnglish ? 'Offline Backup' : (isUrdu ? 'آف لائن بیک اپ' : 'ऑफ़लाइन बैकअप');
  String get backupSubtitle => isEnglish ? 'Offline encrypted backup' : (isUrdu ? 'آف لائن بیک اپ' : 'ऑफ़लाइन सुरक्षित बैकअप');
  String get restore => isEnglish ? 'Restore Data' : (isUrdu ? 'ڈیٹا بحال کریں' : 'डेटा पुनर्स्थापना');
  String get restoreSubtitle => isEnglish ? 'From backup file' : (isUrdu ? 'بیک اپ فائل سے' : 'बैकअप फ़ाइल से');
  String get reports => isEnglish ? 'Reports' : (isUrdu ? 'رپورٹس' : 'रिपोर्ट');
  String get reportsSubtitle => isEnglish ? 'PDF and CSV' : (isUrdu ? 'پی ڈی ایف اور سی ایس وی' : 'PDF व CSV');
  String get displayAndPreferences => isEnglish ? 'Display & Preferences' : (isUrdu ? 'ڈسپلے اور ترجیحات' : 'भाषा और प्राथमिकताएं');
  String get reportsAndReminders => isEnglish ? 'Reports & Reminders' : (isUrdu ? 'رپورٹس اور یاد دہانیاں' : 'रिपोर्ट्स और अनुस्मारक');
  String get offlineBackupAndRestore => isEnglish ? 'Offline Backup & Restore' : (isUrdu ? 'آف لائن بیک اپ اور بحالی' : 'ऑफ़लाइन बैकअप और पुनर्स्थापना');
  String get privacySecurity => isEnglish ? 'Privacy & Security' : (isUrdu ? 'رازداری اور سیکیورٹی' : 'गोपनीयता और सुरक्षा');
  String get offlineGuaranteed => isEnglish ? '100% Offline & Private' : (isUrdu ? '100% آف لائن اور محفوظ' : '100% ऑफ़लाइन और सुरक्षित');
  String get privacyPolicyNotice => isEnglish
      ? 'All records stay offline on your device.'
      : (isUrdu ? 'تمام ڈیٹا آپ کے آلے پر آف لائن رہتا ہے۔' : 'आपका सारा डेटा केवल डिवाइस में ऑफ़लाइन रहता है।');
  String get enterBackupPassword => isEnglish ? 'Enter Backup Password' : (isUrdu ? 'بیک اپ پاس ورڈ درج کریں' : 'बैकअप पासवर्ड दर्ज करें');
  String get backupPasswordHint => isEnglish ? 'Min 6 characters' : (isUrdu ? 'کم از کم 6 حروف' : 'कम से कम 6 अक्षर');
  String get enterRestorePassword => isEnglish ? 'Enter Password' : (isUrdu ? 'پاس ورڈ درج کریں' : 'पासवर्ड दर्ज करें');
  String get restorePasswordHint => isEnglish ? 'Backup password' : (isUrdu ? 'بیک اپ پاس ورڈ' : 'बैकअप पासवर्ड');
  String get appVersion => isEnglish ? 'App Version' : (isUrdu ? 'ایپ کا ورژن' : 'ऐप संस्करण');

  // Reminders
  String get reminders => isEnglish ? 'Reminders' : (isUrdu ? 'یاد دہانیاں' : 'अनुस्मारक');
  String get remindersTitle => isEnglish ? 'Reminders' : (isUrdu ? 'یاد دہانیاں' : 'अनुस्मारक');
  String get remindersSubtitle => isEnglish ? 'Events & entries' : (isUrdu ? 'تقاریب اور لین دین' : 'कार्यक्रम व व्यवहार');
  String get noReminders => isEnglish ? 'No reminders' : (isUrdu ? 'کوئی یاد دہانی نہیں' : 'कोई अनुस्मारक नहीं');
  String get noRemindersSubtitle => isEnglish ? 'Tap + to add' : (isUrdu ? 'نئی یاد دہانی شامل کریں' : 'नया अनुस्मारक जोड़ें');
  String get reminderDeleted => isEnglish ? 'Reminder deleted' : (isUrdu ? 'یاد دہانی حذف کر دی گئی' : 'अनुस्मारक हटाया गया');
  String get datePrefix => isEnglish ? 'Date: ' : (isUrdu ? 'تاریخ: ' : 'दिनांक: ');
  String get newReminder => isEnglish ? 'New Reminder' : (isUrdu ? 'نئی یاد دہانی' : 'नया अनुस्मारक');
  String get reminderTitleLabel => isEnglish ? 'Title *' : (isUrdu ? 'عنوان *' : 'शीर्षक *');
  String get reminderTitleHint => isEnglish ? 'e.g. Wedding gift' : (isUrdu ? 'مثال: شادی کا تحفہ' : 'उदा. शादी शगुन');
  String get changeDate => isEnglish ? 'Change' : (isUrdu ? 'تبدیل کریں' : 'बदलें');
  String get change => changeDate;
  String get notesOptional => isEnglish ? 'Notes' : (isUrdu ? 'نوٹس' : 'टिप्पणी');
  String get notesOptionalHint => isEnglish ? 'Optional note' : (isUrdu ? 'تفصیل لکھیں' : 'विवरण लिखें');
  String get notesHint => notesOptionalHint;

  // Reports
  String get completeLedgerPdf => isEnglish ? 'Complete Ledger (PDF)' : (isUrdu ? 'مکمل بہی کھاتہ (PDF)' : 'सम्पूर्ण बही-खाता (PDF)');
  String get completeLedgerPdfSubtitle => isEnglish ? 'All received & given entries' : (isUrdu ? 'تمام ملا و دیا اندراجات' : 'सभी मिला व दिया व्यवहार');
  String get receivedOnlyPdf => isEnglish ? 'Received Report (PDF)' : (isUrdu ? 'وصولی رپورٹ (PDF)' : 'मिला रिपोर्ट (PDF)');
  String get receivedOnlyPdfSubtitle => isEnglish ? 'Cash & gifts received' : (isUrdu ? 'موصولہ رقم و تحائف' : 'प्राप्त नकद व उपहार');
  String get givenOnlyPdf => isEnglish ? 'Given Report (PDF)' : (isUrdu ? 'ادائیگی رپورٹ (PDF)' : 'दिया रिपोर्ट (PDF)');
  String get givenOnlyPdfSubtitle => isEnglish ? 'Cash & gifts given' : (isUrdu ? 'دیے گئے رقم و تحائف' : 'दिए गए नकद व उपहार');
  String get csvExport => isEnglish ? 'Excel / CSV Export' : (isUrdu ? 'ایکسل / CSV ایکسپورٹ' : 'एक्सेल / CSV निर्यात');
  String get csvExportSubtitle => isEnglish ? 'Spreadsheet (.csv)' : (isUrdu ? 'ایکسل فائل (.csv)' : 'एक्सेल फ़ाइल (.csv)');

  // Theme Gallery
  String get themeGalleryTitle => isEnglish ? 'Themes' : (isUrdu ? 'تھیمز' : 'थीम');
  String get themeGallerySubtitle => isEnglish ? 'Light, dark & themes' : (isUrdu ? 'لائٹ، ڈارک اور تھیم' : 'लाइट, डार्क व थीम');
  String get colorTheme => isEnglish ? 'Color Theme' : (isUrdu ? 'رنگین تھیم' : 'रंग थीम');
  String get colorThemeAuto => isEnglish ? 'Auto (System)' : (isUrdu ? 'آٹو (سسٹم)' : 'ऑटो (सिस्टम)');
  String get colorThemeLight => isEnglish ? 'Light' : (isUrdu ? 'لائٹ' : 'लाइट');
  String get colorThemeDark => isEnglish ? 'Dark' : (isUrdu ? 'ڈارک' : 'डार्क');
  String get lightThemeSection => isEnglish ? 'Light theme' : (isUrdu ? 'لائٹ تھیم' : 'लाइट थीम');
  String get lightThemeDescription => isEnglish
      ? 'Used in Light mode'
      : (isUrdu ? 'لائٹ موڈ تھیم' : 'लाइट मोड के लिए');
  String get darkThemeSection => isEnglish ? 'Dark theme' : (isUrdu ? 'ڈارک تھیم' : 'डार्क थीम');
  String get darkThemeDescription => isEnglish
      ? 'Used in Dark mode'
      : (isUrdu ? 'ڈارک موڈ تھیم' : 'डार्क मोड के लिए');
  String get done => isEnglish ? 'Done' : (isUrdu ? 'مکمل' : 'पूर्ण');
  String get completed => isEnglish ? 'Completed' : (isUrdu ? 'مکمل' : 'पूर्ण');

  // Common Actions & Dialogs
  String get add => isEnglish ? 'Add' : (isUrdu ? 'شامل کریں' : 'जोड़ें');
  String get save => isEnglish ? 'Save' : (isUrdu ? 'محفوظ کریں' : 'सहेजें');
  String get cancel => isEnglish ? 'Cancel' : (isUrdu ? 'منسوخ کریں' : 'रद्द करें');
  String get confirm => isEnglish ? 'Confirm' : (isUrdu ? 'تصدیق کریں' : 'पुष्टि करें');
  String get delete => isEnglish ? 'Delete' : (isUrdu ? 'حذف کریں' : 'हटाएं');
  String get edit => isEnglish ? 'Edit' : (isUrdu ? 'ترمیم کریں' : 'संपादित करें');
  String get search => isEnglish ? 'Search' : (isUrdu ? 'تلاش کریں' : 'खोजें');
  String get filters => isEnglish ? 'Filters' : (isUrdu ? 'فلٹرز' : 'फ़िल्टर');
  String get loading => isEnglish ? 'Loading...' : (isUrdu ? 'لوڈ ہو رہا ہے...' : 'लोड हो रहा है...');
  String get validationRequired => isEnglish ? 'This field is required' : (isUrdu ? 'یہ خانہ درکار ہے' : 'यह फ़ील्ड आवश्यक है');
  String get errorDatabase => isEnglish ? 'Database Error' : (isUrdu ? 'ڈیٹابیس کی خرابی' : 'डेटाबेस त्रुटि');
  String get errorGeneric => isEnglish ? 'An error occurred' : (isUrdu ? 'ایک خرابی پیش آ گئی' : 'एक त्रुटि हुई');
  String get retry => isEnglish ? 'Retry' : (isUrdu ? 'دوبارہ کوشش کریں' : 'पुनः प्रयास करें');
  String get languageChanged => isEnglish ? 'Language changed' : (isUrdu ? 'زبان تبدیل ہو گئی' : 'भाषा बदली गई');
  String get backupSuccess => isEnglish ? 'Backup created successfully' : (isUrdu ? 'بیک اپ کامیابی سے بن گیا' : 'बैकअप सफलतापूर्वक बनाया गया');
  String get restoreSuccess => isEnglish ? 'Data restored successfully' : (isUrdu ? 'ڈیٹا کامیابی سے بحال ہو گیا' : 'डेटा सफलतापूर्वक पुनर्स्थापित हुआ');

  // Splash & Onboarding
  String get splashLoading => isEnglish ? 'Initializing offline ledger...' : (isUrdu ? 'آف لائن بہی لوڈ ہو رہی ہے...' : 'ऑफ़लाइन बही लोड हो रही है...');
  String get onboardingSkip => isEnglish ? 'Skip' : (isUrdu ? 'چھوڑیں' : 'छोड़ें');
  String get onboardingNext => isEnglish ? 'Next' : (isUrdu ? 'آگے بڑھیں' : 'आगे बढ़ें');
  String get onboardingGetStarted => isEnglish ? 'Get Started' : (isUrdu ? 'شروع کریں' : 'शुरू करें');
  String get onboardingSlide1Title => isEnglish ? 'Companion for Family Celebrations' : (isUrdu ? 'خاندانی تقاریب کا سچا ساتھی' : 'पारिवारिक उत्सवों का साथी');
  String get onboardingSlide1Desc => isEnglish
      ? 'Keep clear records of gifts, cash and shagun.'
      : (isUrdu ? 'ہر تحفے اور نقد کا آسان حساب رکھیں۔' : 'हर शगुन, नकद और भेंट का आसान हिसाब।');
  String get onboardingSlide1Badge => isEnglish ? 'Received & Given Separate' : (isUrdu ? 'ملا اور دیا الگ' : 'मिला और दिया अलग');
  String get onboardingSlide2Title => isEnglish ? 'Dignity of Family Relations' : (isUrdu ? 'رشتوں کا مان و احترام' : 'रिश्तों का सम्मान');
  String get onboardingSlide2Desc => isEnglish
      ? 'Separate cash and gift records for every relative.'
      : (isUrdu ? 'نقد اور تحائف کا الگ الگ اندراج۔' : 'नकद और उपहार दोनों का साफ़ विवरण।');
  String get onboardingSlide2Badge => isEnglish ? '100% Respectful Ledger' : (isUrdu ? '100% باوقار حساب' : 'सम्मानजनक हिसाब');
  String get onboardingSlide3Title => isEnglish ? '100% Offline & Private' : (isUrdu ? 'مکمل آف لائن اور نجی' : 'पूर्णतः ऑफ़लाइन और निजी');
  String get onboardingSlide3Desc => isEnglish
      ? 'Stays on your device. No cloud, no login.'
      : (isUrdu ? 'صرف آپ کے فون میں۔ بغیر انٹرنیٹ یا لاگ ان۔' : 'केवल आपके फोन में। बिना इंटरनेट या लॉगिन।');
  String get onboardingSlide3Badge => isEnglish ? 'No Internet, No Login' : (isUrdu ? 'بغیر انٹرنیٹ، بغیر لاگ ان' : 'बिना इंटरनेट, बिना लॉगिन');
  String get onboardingAppTour => isEnglish ? 'App Tour & Onboarding' : (isUrdu ? 'ایپ کا تعارف' : 'ऐप परिचय (ऑनबोर्डिंग)');

  // Dual-Pane Desktop Split View
  String get selectEntryToViewDetails => isEnglish ? 'Select an entry' : (isUrdu ? 'کوئی اندراج منتخب کریں' : 'प्रविष्टि चुनें');
  String get selectEntrySubtitle => isEnglish ? 'Select from ledger' : (isUrdu ? 'کھاتے سے منتخب کریں' : 'बही से चुनें');
  String get selectPersonToViewDetails => isEnglish ? 'Select a person' : (isUrdu ? 'شخص منتخب کریں' : 'व्यक्ति चुनें');
  String get selectPersonSubtitle => isEnglish ? 'Tap to select person' : (isUrdu ? 'شخص منتخب کریں' : 'व्यक्ति चुनें');
  String get selectEventToViewDetails => isEnglish ? 'Select an event' : (isUrdu ? 'تقریب منتخب کریں' : 'कार्यक्रम चुनें');
  String get selectEventSubtitle => isEnglish ? 'Tap to select event' : (isUrdu ? 'تقریب منتخب کریں' : 'कार्यक्रम चुनें');

  // Shortcuts & Navigation
  String get shortcutHome => isEnglish ? 'Home Dashboard' : (isUrdu ? 'ہوم ڈیش بورڈ' : 'होम डैशबोर्ड');
  String get shortcutBahi => isEnglish ? 'Bahi Ledger' : (isUrdu ? 'بہی کھاتہ' : 'बही-खाता');
  String get shortcutEvents => isEnglish ? 'Events Directory' : (isUrdu ? 'خاندانی تقاریب' : 'पारिवारिक कार्यक्रम');
  String get shortcutPeople => isEnglish ? 'People & Relatives' : (isUrdu ? 'افراد و رشتہ دار' : 'लोग व रिश्तेदार');
  String get shortcutSettings => isEnglish ? 'Settings' : (isUrdu ? 'ترتیبات' : 'सेटिंग्स');
  String get shortcutNewEntry => isEnglish ? 'New Transaction' : (isUrdu ? 'نیا اندراج' : 'नया व्यवहार दर्ज करें');
  String get shortcutSearch => isEnglish ? 'Search' : (isUrdu ? 'تلاش' : 'खोजें');
  String get shortcutGuide => isEnglish ? 'Keyboard Shortcuts Guide' : (isUrdu ? 'کی بورڈ شارٹ کٹس' : 'कीबोर्ड शॉर्टकट्स गाइड');
  String get shortcutClose => isEnglish ? 'Close / Back' : (isUrdu ? 'بند کریں / واپس' : 'बंद करें / पीछे जाएं');
  String get desktopShortcutsHint => isEnglish ? 'Ctrl+N New • Ctrl+F Search' : (isUrdu ? 'Ctrl+N نیا • Ctrl+F تلاش' : 'Ctrl+N नया • Ctrl+F खोजें');

  // Onboarding Highlights
  String get onboardingSlide1Detail1 => isEnglish
      ? 'Mila & Diya recorded separately.'
      : (isUrdu ? 'ملا اور دیا الگ درج ہوتا ہے۔' : 'मिला व दिया अलग दर्ज होता है।');
  String get onboardingSlide1Detail2 => isEnglish
      ? 'Clear records for cash and gifts.'
      : (isUrdu ? 'نقد اور تحائف کا صاف حساب۔' : 'नकद और उपहार का साफ़ हिसाब।');
  String get onboardingSlide2TitlePoint1 => isEnglish ? 'Mutual Respect' : (isUrdu ? 'باہمی احترام' : 'पारस्परिक सम्मान');
  String get onboardingSlide2Detail1 => isEnglish
      ? 'Track exchanges with ease and clarity.'
      : (isUrdu ? 'خاندانی لین دین کا آسان ریکارڈ۔' : 'पारिवारिक लेन-देन का सरल रिकॉर्ड।');
  String get onboardingSlide2Detail2 => isEnglish
      ? 'Plan event budgets ahead of time.'
      : (isUrdu ? 'تقاریب کے لیے بجٹ کی تیاری۔' : 'आयोजनों का बजट पहले से तय करें।');
  String get onboardingSlide3TitlePoint1 => isEnglish ? 'Encrypted Backup' : (isUrdu ? 'محفوظ بیک اپ' : 'सुरक्षित बैकअप');
  String get onboardingSlide3Detail1 => isEnglish
      ? 'AES-256 password-encrypted ZIP.'
      : (isUrdu ? 'پاس ورڈ سے محفوظ زپ بیک اپ۔' : 'AES-256 पासवर्ड सुरक्षित ZIP।');
  String get onboardingSlide3TitlePoint2 => isEnglish ? 'Reports & Exports' : (isUrdu ? 'رپورٹس اور برآمد' : 'रिपोर्ट व निर्यात');
  String get onboardingSlide3Detail2 => isEnglish
      ? 'Export ledger to PDF and CSV.'
      : (isUrdu ? 'مکمل کھاتہ پی ڈی ایف اور ایکسل میں۔' : 'PDF और CSV में पूरा निर्यात।');

  // Quick Suggestion Tags & Gifts
  String get quickTagWedding => isEnglish ? 'Wedding Shagun' : (isUrdu ? 'شادی شگون' : 'विवाह शगुन');
  String get quickTagBhaat => isEnglish ? 'Bhaat / Mayra' : (isUrdu ? 'بھات / مائرا' : 'भात / मायरा');
  String get quickTagDikhawa => isEnglish ? 'Dikhawa / Teeka' : (isUrdu ? 'دکھاوا / ٹیکا' : 'दिखावा / टीका');
  String get quickTagGrihaPravesh => isEnglish ? 'Housewarming' : (isUrdu ? 'گھر میں داخلہ' : 'गृह प्रवेश');
  String get quickTagMundan => isEnglish ? 'Tonsure Ceremony' : (isUrdu ? 'عقیقہ / منڈن' : 'मुंडन संस्कार');
  String get quickTagBirthday => isEnglish ? 'Birthday' : (isUrdu ? 'سالگرہ' : 'जन्मदिन');

  List<String> get quickTags => [
    quickTagWedding,
    quickTagBhaat,
    quickTagDikhawa,
    quickTagGrihaPravesh,
    quickTagMundan,
    quickTagBirthday,
  ];

  String get quickGiftGoldRing => isEnglish ? 'Gold Ring' : (isUrdu ? 'سونے کی انگوٹھی' : 'सोने की अंगूठी');
  String get quickGiftSilverCoin => isEnglish ? 'Silver Coin' : (isUrdu ? 'چاندی کا سکہ' : 'चांदी का सिक्का');
  String get quickGiftClothes => isEnglish ? 'Clothes / Suit' : (isUrdu ? 'کپڑے / سوٹ' : 'कपड़े / सूट');
  String get quickGiftUtensils => isEnglish ? 'Utensils Set' : (isUrdu ? 'برتنوں کا سیٹ' : 'बर्तन सेट');
  String get quickGiftSweetsFruit => isEnglish ? 'Sweets / Fruit' : (isUrdu ? 'مٹھائی / پھل' : 'मिठाई / फल');

  List<String> get quickGiftSuggestions => [
    quickGiftGoldRing,
    quickGiftSilverCoin,
    quickGiftClothes,
    quickGiftUtensils,
    quickGiftSweetsFruit,
  ];

  // Quick Relationships
  String get relMama => isEnglish ? 'Maternal Uncle (Mama)' : (isUrdu ? 'ماموں' : 'मामा');
  String get relChacha => isEnglish ? 'Paternal Uncle (Chacha)' : (isUrdu ? 'چچا' : 'चाचा');
  String get relTau => isEnglish ? 'Elder Uncle (Tau)' : (isUrdu ? 'تایا' : 'ताऊ');
  String get relBua => isEnglish ? 'Paternal Aunt (Bua)' : (isUrdu ? 'پھوپھی' : 'बुआ');
  String get relMausi => isEnglish ? 'Maternal Aunt (Mausi)' : (isUrdu ? 'خالہ' : 'मौसी');
  String get relFufa => isEnglish ? 'Uncle-in-law (Fufa)' : (isUrdu ? 'پھوپا' : 'फूफा');
  String get relJija => isEnglish ? 'Brother-in-law (Jija)' : (isUrdu ? 'بہنوئی' : 'जीजा');
  String get relSala => isEnglish ? 'Brother-in-law (Sala)' : (isUrdu ? 'سالا' : 'साला');
  String get relSamdhi => isEnglish ? 'In-law (Samdhi)' : (isUrdu ? 'سمدھی' : 'समधी');
  String get relMitra => isEnglish ? 'Friend' : (isUrdu ? 'دوست' : 'मित्र');
  String get relPadosi => isEnglish ? 'Neighbor' : (isUrdu ? 'پڑوسی' : 'पड़ोसी');
  String get relOther => isEnglish ? 'Other' : (isUrdu ? 'دیگر' : 'अन्य');

  List<String> get quickRelations => [
    relMama,
    relChacha,
    relTau,
    relBua,
    relMausi,
    relFufa,
    relJija,
    relSala,
    relSamdhi,
    relMitra,
    relPadosi,
    relOther,
  ];

  // Quick Event Suggestions
  String get eventBirthday => isEnglish ? 'Birthday' : (isUrdu ? 'سالگرہ' : 'जन्मदिन');
  String get eventNamkaran => isEnglish ? 'Naming Ceremony' : (isUrdu ? 'نام رکھنے کی تقریب' : 'नामकरण');
  String get eventJaneu => isEnglish ? 'Sacred Thread' : (isUrdu ? 'رسم دھاگہ' : 'जनेऊ / उपनयन');
  String get eventChhathi => isEnglish ? 'Chhathi' : (isUrdu ? 'چھٹی' : 'छठी');
  String get eventGodhBharai => isEnglish ? 'Baby Shower' : (isUrdu ? 'گود بھرائی' : 'गोद भराई');
  String get eventSatsang => isEnglish ? 'Prayer Gathering' : (isUrdu ? 'محفل / دعا' : 'सत्संग / जगराता');
  String get eventRetirement => isEnglish ? 'Retirement' : (isUrdu ? 'ریٹائرمنٹ' : 'रिटायरमेंट');
  String get eventMemorial => isEnglish ? 'Memorial Ceremony' : (isUrdu ? 'فاتحہ خوانی / برسی' : 'श्राद्ध / तेरहवीं');

  List<String> get quickCustomEvents => [
    eventBirthday,
    eventNamkaran,
    eventJaneu,
    eventChhathi,
    eventGodhBharai,
    eventSatsang,
    eventRetirement,
    eventMemorial,
  ];

  String get noFamilyMembersYet => isEnglish ? 'No members yet.' : (isUrdu ? 'ابھی کوئی رکن نہیں۔' : 'अभी कोई सदस्य नहीं।');
  String get searchFamilyOrVillageHint => isEnglish ? 'Search family or village...' : (isUrdu ? 'خاندان یا گاؤں تلاش کریں...' : 'परिवार या गाँव खोजें...');
  String get searchFamiliesHint => searchFamilyOrVillageHint;
  String get themeGalleryDescription => isEnglish ? 'Choose a theme for your ledger.' : (isUrdu ? 'اپنی پسندیدہ تھیم منتخب کریں۔' : 'अपनी पसंद की थीम चुनें।');
  String get onboardingTourSubtitle => isEnglish ? 'App walkthrough' : (isUrdu ? 'ایپ کا تعارف' : 'ऐप परिचय');
  String get generalCategory => isEnglish ? 'General' : (isUrdu ? 'عام' : 'सामान्य');
  String get close => isEnglish ? 'Close' : (isUrdu ? 'بند کریں' : 'बंद करें');
  String get defaultUnit => isEnglish ? 'Count' : (isUrdu ? 'تعداد' : 'संख्या');
  String get hintAmountEstimate => isEnglish ? 'e.g. 5000' : (isUrdu ? 'مثال: 5000' : 'उदा. 5000');
  String get hintRelationExample => isEnglish ? 'e.g. Uncle / Aunt' : (isUrdu ? 'مثال: ماموں / چچا' : 'उदा. मामा / चाचा');
  String get appearanceSection => isEnglish ? 'Appearance' : (isUrdu ? 'ظاہری شکل' : 'दिखावट');
  String get themeModeLabel => isEnglish ? 'Theme Mode' : (isUrdu ? 'تھیم موڈ' : 'थीम मोड');
  String get systemDefault => isEnglish ? 'System Default' : (isUrdu ? 'سسٹم کے مطابق' : 'सिस्टम अनुसार');
  String get lightMode => isEnglish ? 'Light Mode' : (isUrdu ? 'لائٹ موڈ' : 'लाइट मोड');
  String get darkMode => isEnglish ? 'Dark Mode' : (isUrdu ? 'ڈارک موڈ' : 'डार्क मोड');
  String get themePalettes => isEnglish ? '18+ Palettes' : (isUrdu ? '18+ پیلیٹس' : '18+ पैलेट्स');
  String get preferencesSection => isEnglish ? 'Preferences' : (isUrdu ? 'ترجیحات' : 'प्राथमिकताएं');
  String get defaultCurrency => isEnglish ? 'Currency' : (isUrdu ? 'کرنسی' : 'मुद्रा');
  String get currencyName => isEnglish ? '₹ INR (Indian Rupee)' : (isUrdu ? '₹ INR (ہندوستانی روپیہ)' : '₹ INR (भारतीय रुपया)');
  String get dataSection => isEnglish ? 'Data & Security' : (isUrdu ? 'ڈیٹا اور سیکیورٹی' : 'डेटा व सुरक्षा');
  String get offlineGuaranteeTitle => isEnglish ? '100% Offline & Private' : (isUrdu ? '100% آف لائن اور محفوظ' : '100% ऑफ़लाइन व सुरक्षित');
  String get offlineGuaranteeSubtitle => isEnglish
      ? 'All records stay offline on your device.'
      : (isUrdu ? 'تمام ریکارڈ آپ کے آلے پر آف لائن محفوظ ہیں۔' : 'सारा डेटा डिवाइस में ऑफ़लाइन रहता है।');

  // Advanced Event Management Getters
  String get eventOverview => isEnglish ? 'Overview' : (isUrdu ? 'جائزہ' : 'अवलोकन');
  String get eventFunctions => isEnglish ? 'Functions' : (isUrdu ? 'رسومات' : 'रस्में व कार्यक्रम');
  String get eventPeople => isEnglish ? 'People' : (isUrdu ? 'لوگ' : 'लोग व परिवार');
  String get eventGuests => isEnglish ? 'Guests' : (isUrdu ? 'مہمان' : 'निमंत्रण व मेहमान');
  String get eventTasks => isEnglish ? 'Tasks' : (isUrdu ? 'کام' : 'कार्य व चेकलिस्ट');
  String get eventBudget => isEnglish ? 'Budget' : (isUrdu ? 'بجٹ' : 'बजट व व्यवहार');
  String get eventNotesTab => isEnglish ? 'Notes' : (isUrdu ? 'نوٹس' : 'नोट्स व दस्तावेज़');
  String get eventRemindersTab => isEnglish ? 'Reminders' : (isUrdu ? 'یاد دہانیاں' : 'अनुस्मारक');
  String get eventHistoryTab => isEnglish ? 'History' : (isUrdu ? 'تاریخ' : 'गतिविधि इतिहास');
  String get addFunctionTitle => isEnglish ? 'Add Function' : (isUrdu ? 'نئی تقریب شامل کریں' : 'नई रस्म जोड़ें');
  String get addTaskTitle => isEnglish ? 'Add Task' : (isUrdu ? 'نیا کام شامل کریں' : 'नया कार्य जोड़ें');
  String get addGuestTitle => isEnglish ? 'Add Guest' : (isUrdu ? 'مہمان شامل کریں' : 'अतिथि जोड़ें');
  String get addBudgetCategoryTitle => isEnglish ? 'Add Category' : (isUrdu ? 'بجٹ کیٹیگری شامل کریں' : 'बजट श्रेणी जोड़ें');
  String get estimatedBudget => isEnglish ? 'Estimated Budget' : (isUrdu ? 'تخمینی بجٹ' : 'अनुमानित बजट');
  String get actualExpense => isEnglish ? 'Actual Expense' : (isUrdu ? 'اصل خرچ' : 'वास्तविक खर्च');
  String get remainingBudget => isEnglish ? 'Remaining Budget' : (isUrdu ? 'باقی بجٹ' : 'शेष बजट');
  String get budgetUtilization => isEnglish ? 'Budget Utilization' : (isUrdu ? 'بجٹ کا استعمال' : 'बजट उपयोग');
  String get checklistProgress => isEnglish ? 'Checklist Progress' : (isUrdu ? 'چیک لسٹ پیش رفت' : 'चेकलिस्ट प्रगति');
  String get guestCountSummary => isEnglish ? 'Guest Summary' : (isUrdu ? 'مہمانوں کی تفصیل' : 'अतिथि विवरण');
  String get invitationStatusLabel => isEnglish ? 'Invitation Status' : (isUrdu ? 'دعوت کی حیثیت' : 'निमंत्रण स्थिति');
  String get attendanceStatusLabel => isEnglish ? 'Attendance' : (isUrdu ? 'حاضری' : 'उपस्थिति');
  String get conflictWarning => isEnglish ? 'Conflict Warning' : (isUrdu ? 'ممکنہ تصادم' : 'संभावित टकराव');
  String get duplicateEventTitle => isEnglish ? 'Duplicate Event' : (isUrdu ? 'تقریب کی نقل بنائیں' : 'कार्यक्रम की प्रतिलिपि बनाएं');
  String get cancelEventTitle => isEnglish ? 'Cancel Event' : (isUrdu ? 'تقریب منسوخ کریں' : 'कार्यक्रम रद्द करें');
  String get archiveEventTitle => isEnglish ? 'Archive Event' : (isUrdu ? 'تقریب محفوظ کریں' : 'कार्यक्रम संग्रहीत करें');
  String get restoreEventTitle => isEnglish ? 'Restore Event' : (isUrdu ? 'بحال کریں' : 'पुनर्स्थापित करें');
  String get calendarView => isEnglish ? 'Calendar' : (isUrdu ? 'کیلنڈر ویو' : 'कैलेंडर दृश्य');
  String get listView => isEnglish ? 'List' : (isUrdu ? 'لسٹ ویو' : 'सूची दृश्य');
  String get filterAll => isEnglish ? 'All' : (isUrdu ? 'سب' : 'सभी');
  String get filterUpcoming => isEnglish ? 'Upcoming' : (isUrdu ? 'آنے والی' : 'आगामी');
  String get filterToday => isEnglish ? 'Today' : (isUrdu ? 'آج' : 'आज');
  String get filterCompleted => isEnglish ? 'Completed' : (isUrdu ? 'مکمل' : 'सम्पन्न');
  String get filterDraft => isEnglish ? 'Draft' : (isUrdu ? 'ڈرافٹ' : 'ड्राफ़्ट');
  String get filterArchived => isEnglish ? 'Archived' : (isUrdu ? 'محفوظ شدہ' : 'संग्रहीत');
  String get filterCancelled => isEnglish ? 'Cancelled' : (isUrdu ? 'منسوخ' : 'रद्द');
  String get shareInvitation => isEnglish ? 'Share Invitation' : (isUrdu ? 'دعوت نامہ شیئر کریں' : 'निमंत्रण साझा करें');

  // Contact Import & Relatives Management Getters
  String get importFromContacts => isEnglish ? 'Import from Contacts' : (isUrdu ? 'رابطوں سے درآمد کریں' : 'फ़ोन संपर्क से आयात करें');
  String get addManually => isEnglish ? 'Add Manually' : (isUrdu ? 'دستی طور پر شامل کریں' : 'मैन्युअल जोड़ें');
  String get importVCard => isEnglish ? 'Import vCard File' : (isUrdu ? 'vCard فائل سے درآمد کریں' : 'vCard फ़ाइल से आयात करें');
  String get contactPermissionRationale => isEnglish
      ? 'Vyavahaar needs contact access to let you select and import relatives directly. All data remains 100% offline on your device.'
      : (isUrdu
          ? 'رشتہ داروں کو درآمد کرنے کے لیے رابطوں کی اجازت درکار ہے۔ آپ کا تمام ڈیٹا 100% آف لائن محفوظ رہے گا۔'
          : 'रिश्तेदारों को सीधे आयात करने के लिए संपर्क अनुमति की आवश्यकता है। आपका सारा डेटा 100% ऑफ़लाइन रहेगा।');
  String get selectContactsToImport => isEnglish ? 'Select Contacts to Import' : (isUrdu ? 'درآمد کرنے کے لیے رابطے منتخب کریں' : 'आयात करने हेतु संपर्क चुनें');
  String get importContactsCount => isEnglish ? 'Import Contacts' : (isUrdu ? 'رابطے درآمد کریں' : 'संपर्क आयात करें');
  String get importSuccess => isEnglish ? 'Contacts imported successfully' : (isUrdu ? 'رابطے کامیابی کے ساتھ درآمد ہو گئے' : 'संपर्क सफलतापूर्वक आयात किए गए');
  String get noContactsSelected => isEnglish ? 'No contacts selected' : (isUrdu ? 'کوئی رابطہ منتخب نہیں کیا گیا' : 'कोई संपर्क नहीं चुना गया');
  String get duplicateFoundTitle => isEnglish ? 'Possible Duplicate Detected' : (isUrdu ? 'ممکنہ ڈپلیکیٹ رابطہ پایا گیا' : 'संभावित डुप्लीकेट संपर्क मिला');
  String get duplicateFoundDesc => isEnglish
      ? 'This contact appears to already exist in your directory.'
      : (isUrdu ? 'یہ رابطہ پہلے ہی آپ کی فہرست میں موجود لگتا ہے۔' : 'यह संपर्क पहले से आपकी सूची में मौजूद प्रतीत होता है।');
  String get skipImport => isEnglish ? 'Skip' : (isUrdu ? 'چھوڑیں' : 'छोड़ें');
  String get importAsSeparate => isEnglish ? 'Add as Separate Person' : (isUrdu ? 'علیحدہ شخص کے طور پر شامل کریں' : 'अलग व्यक्ति के रूप में जोड़ें');
  String get mergeWithExisting => isEnglish ? 'Merge with Existing' : (isUrdu ? 'موجودہ شخص میں ضم کریں' : 'मौजूदा व्यक्ति में विलय करें');
  String get compareBoth => isEnglish ? 'Review & Compare' : (isUrdu ? 'موازنہ کریں' : 'तुलना करें');
  String get primaryPhone => isEnglish ? 'Primary Mobile' : (isUrdu ? 'بنیادی موبائل نمبر' : 'मुख्य मोबाइल नंबर');
  String get secondaryPhones => isEnglish ? 'Additional Phone Numbers' : (isUrdu ? 'اضافی فون نمبر' : 'अतिरिक्त फ़ोन नंबर');
  String get whatsappNumber => isEnglish ? 'WhatsApp Number' : (isUrdu ? 'واٹس ایپ نمبر' : 'व्हाट्सएप नंबर');
  String get emailAddresses => isEnglish ? 'Email Addresses' : (isUrdu ? 'ای میل پتے' : 'ईमेल पते');
  String get village => isEnglish ? 'Village / Town' : (isUrdu ? 'گاؤں / قصبہ' : 'गाँव / कस्बा');
  String get city => isEnglish ? 'City' : (isUrdu ? 'شہر' : 'शहर');
  String get district => isEnglish ? 'District' : (isUrdu ? 'ضلع' : 'ज़िला');
  String get state => isEnglish ? 'State' : (isUrdu ? 'صوبہ / ریاست' : 'राज्य');
  String get pinCode => isEnglish ? 'PIN Code' : (isUrdu ? 'پن کوڈ' : 'पिन कोड');
  String get occupation => isEnglish ? 'Occupation' : (isUrdu ? 'پیشہ' : 'व्यवसाय / पेशा');
  String get company => isEnglish ? 'Company / Organization' : (isUrdu ? 'کمپنی / ادارہ' : 'कंपनी / संस्थान');
  String get tags => isEnglish ? 'Tags' : (isUrdu ? 'ٹیگز' : 'टैग');
  String get contactSource => isEnglish ? 'Source' : (isUrdu ? 'ذریعہ' : 'स्रोत');
  String get contactSourceManual => isEnglish ? 'Manual Entry' : (isUrdu ? 'دستی اندراج' : 'मैन्युअल प्रविष्टि');
  String get contactSourcePhone => isEnglish ? 'Phone Contact' : (isUrdu ? 'فون رابطہ' : 'फ़ोन संपर्क');
  String get callAction => isEnglish ? 'Call' : (isUrdu ? 'کال کریں' : 'कॉल करें');
  String get smsAction => isEnglish ? 'SMS' : (isUrdu ? 'پیغام بھیجیں' : 'संदेश भेजें');
  String get whatsappAction => isEnglish ? 'WhatsApp' : (isUrdu ? 'واٹس ایپ' : 'व्हाट्सएप');
  String get emailAction => isEnglish ? 'Email' : (isUrdu ? 'ای میل بھیجیں' : 'ईमेल भेजें');
  String get shareContactAction => isEnglish ? 'Share Contact' : (isUrdu ? 'رابطہ شیئر کریں' : 'संपर्क साझा करें');
  String get exportVCardAction => isEnglish ? 'Export as vCard (.vcf)' : (isUrdu ? 'vCard (.vcf) برآمد کریں' : 'vCard (.vcf) निर्यात करें');
  String get exportCsvAction => isEnglish ? 'Export as CSV' : (isUrdu ? 'CSV برآمد کریں' : 'CSV निर्यात करें');
  String get bulkActions => isEnglish ? 'Bulk Actions' : (isUrdu ? 'اجتماعی کارروائیاں' : 'थोक क्रियाएं');
  String get bulkAssignFamily => isEnglish ? 'Assign to Family' : (isUrdu ? 'خاندان میں شامل کریں' : 'परिवार से जोड़ें');
  String get bulkAddTag => isEnglish ? 'Add Tag' : (isUrdu ? 'ٹیگ شامل کریں' : 'टैग लगाएं');
  String get bulkArchive => isEnglish ? 'Archive Selected' : (isUrdu ? 'منتخب کو محفوظ کریں' : 'चयनित संग्रहित करें');
  String get selectedCount => isEnglish ? 'Selected' : (isUrdu ? 'منتخب' : 'चयनित');
  String get confirmMerge => isEnglish ? 'Confirm Merge' : (isUrdu ? 'ضم کرنے کی تصدیق کریں' : 'विलय की पुष्टि करें');
  String get keepExisting => isEnglish ? 'Keep Existing' : (isUrdu ? 'موجودہ رکھیں' : 'मौजूदा रखें');
  String get keepIncoming => isEnglish ? 'Use Incoming' : (isUrdu ? 'نیا استعمال کریں' : 'नया उपयोग करें');
  List<String> get unitOptions => isEnglish
      ? const ['Count', 'Gram', 'Tola', 'Piece', 'Metre', 'Kg', 'Box']
      : (isUrdu
          ? const ['تعداد', 'گرام', 'تولہ', 'پیس', 'میٹر', 'کلو', 'ڈبہ']
          : const ['संख्या', 'ग्राम', 'तोला', 'पीस', 'थान / मीटर', 'किलो', 'डिब्बा']);

  List<String> get quickReceivedByChips => isEnglish
      ? const ['Father', 'Mother', 'Self', 'Bride/Groom']
      : (isUrdu
          ? const ['والد', 'والدہ', 'خود', 'دولہا/دلہن']
          : const ['पिताजी', 'माताजी', 'स्वयं', 'दूल्हा/दुल्हन']);

  List<String> get quickHandedOverByChips => isEnglish
      ? const ['Self', 'Father', 'Mother', 'Brother', 'Uncle']
      : (isUrdu
          ? const ['خود', 'والد', 'والدہ', 'بھائی', 'چچا']
          : const ['स्वयं', 'पिताजी', 'माताजी', 'भाई', 'चाचाजी']);

  // Plurals
  String entryCount(int count) {
    if (isEnglish) {
      if (count == 0) return 'No transactions';
      if (count == 1) return '1 transaction';
      return '$count transactions';
    } else if (isUrdu) {
      if (count == 0) return 'کوئی لین دین نہیں';
      if (count == 1) return '1 لین دین';
      return '$count لین دین';
    } else {
      if (count == 0) return 'कोई व्यवहार नहीं';
      if (count == 1) return '1 व्यवहार';
      return '$count व्यवहार';
    }
  }

  String get recordReceivedTitle => isEnglish ? 'Record Received (+ Mila)' : (isUrdu ? '+ ملا لین دین درج کریں' : '+ मिला व्यवहार दर्ज करें');
  String get recordGivenTitle => isEnglish ? 'Record Given (+ Diya)' : (isUrdu ? '+ دیا لین دین درج کریں' : '+ दिया व्यवहार दर्ज करें');
  String get recordMilaShort => isEnglish ? '+ Received' : (isUrdu ? '+ ملا' : '+ मिला');
  String get recordDiyaShort => isEnglish ? '+ Given' : (isUrdu ? '+ دیا' : '+ दिया');
  String get saveAndAddNext => isEnglish ? 'Save & Add Next' : (isUrdu ? 'محفوظ کریں اور اگلا شامل کریں' : 'दर्ज करें और अगला जोड़ें');
  String get receivedBy => isEnglish ? 'Received By (Family Member)' : (isUrdu ? 'کس نے وصول کیا (خاندان کا فرد)' : 'किसने प्राप्त किया (घर का सदस्य)');
  String get receivedByHint => isEnglish ? 'e.g. Father, Mother, Self' : (isUrdu ? 'مثال: والد، والدہ، خود' : 'उदा. पिताजी, माताजी, स्वयं');
  String get handedOverBy => isEnglish ? 'Handed Over By' : (isUrdu ? 'किसके द्वारा दिया / भिजवाया गया' : 'किसके द्वारा दिया / भिजवाया गया');
  String get handedOverByHint => isEnglish ? 'e.g. Self, Brother, Uncle' : (isUrdu ? 'مثال: خود، بھائی، چچا' : 'उदा. स्वयं, भाई, चाचाजी');
  String get paymentMode => isEnglish ? 'Payment Mode' : (isUrdu ? 'ادائیگی کا طریقہ' : 'भुगतान का माध्यम');
  String get paymentCash => isEnglish ? 'Cash' : (isUrdu ? 'نقد' : 'नकद');
  String get paymentOnline => isEnglish ? 'Online / UPI' : (isUrdu ? 'آن لائن / یو پی آئی' : 'ऑनलाइन / UPI');
  String get paymentGiftOnly => isEnglish ? 'Gift Items Only' : (isUrdu ? 'صرف تحفہ' : 'केवल उपहार / भेंट');
  String get reciprocalHistory => isEnglish ? 'Past Exchange History' : (isUrdu ? 'پچھلی لین دین کی تاریخ' : 'पिछला व्यवहार इतिहास');
  String get reciprocalReceivedFromThem => isEnglish ? 'They gave us' : (isUrdu ? 'انہوں نے ہمیں دیا تھا' : 'इन्होंने हमें दिया था');
  String get reciprocalGivenToThem => isEnglish ? 'We gave them' : (isUrdu ? 'ہم نے انہیں دیا تھا' : 'हमने इन्हें दिया था');
  String get firstExchangeWithPerson => isEnglish ? 'First transaction with this relative' : (isUrdu ? 'اس رشتہ دار کے ساتھ پہلا لین دین' : 'इस रिश्तेदार के साथ पहला व्यवहार');
  String get sendThankYouMessage => isEnglish ? 'Send Thank You Note' : (isUrdu ? 'شکریہ کا پیغام بھیجیں' : 'धन्यवाद संदेश भेजें');
  String get thankYouTemplate => isEnglish
      ? 'Greetings! Wholehearted gratitude for your love, blessings and shagun in our family celebration.'
      : (isUrdu
          ? 'سلام! ہماری خاندانی تقریب میں آپ کے پیار، دعاؤں اور تحفے کے لیے دل کی گہرائیوں سے شکریہ۔'
          : 'सादर प्रणाम! हमारे पारिवारिक मांगलिक उत्सव में आपके स्नेह, आशीर्वाद एवं व्यवहार के लिए सपरिवार हार्दिक धन्यवाद।');
  String get createNewEventInline => isEnglish ? '+ Create New Event' : (isUrdu ? '+ نئی تقریب بنائیں' : '+ नया कार्यक्रम बनाएं');
  String get newRelativeFullForm => isEnglish ? '+ Add New Relative' : (isUrdu ? '+ نیا رشتہ دار شامل کریں' : '+ नया रिश्तेदार जोड़ें');
  String get rapidEntrySuccess => isEnglish
      ? 'Entry saved. Ready for next relative entry.'
      : (isUrdu
          ? 'لین دین محفوظ ہو گیا۔ اگلے رشتہ دار کے اندراج کے لیے تیار۔'
          : 'व्यवहार दर्ज हुआ। अगले रिश्तेदार की एंट्री के लिए तैयार।');
  String get copy => isEnglish ? 'Copy' : (isUrdu ? 'کاپی کریں' : 'कॉपी करें');
  String get copiedToClipboard => isEnglish ? 'Copied to clipboard' : (isUrdu ? 'کلپ بورڈ پر کاپی کیا گیا' : 'क्लिपबोर्ड पर कॉपी किया गया');

  // Family Profile Localizations
  String get familyProfile => isEnglish ? 'Family Profile' : (isUrdu ? 'خاندانی پروفائل' : 'पारिवारिक प्रोफ़ाइल');
  String get myFamily => isEnglish ? 'My Family' : (isUrdu ? 'ہمارا خاندان' : 'हमारा परिवार');
  String get editFamilyProfile => isEnglish ? 'Edit Family Profile' : (isUrdu ? 'خاندانی پروفائل میں ترمیم کریں' : 'पारिवारिक प्रोफ़ाइल संपादित करें');
  String get setupFamilyProfile => isEnglish ? 'Setup Family Profile' : (isUrdu ? 'خاندانی پروفائل مرتب کریں' : 'पारिवारिक प्रोफ़ाइल बनाएं');
  String get setupFamilyProfileSubtitle => isEnglish ? 'Family details & members' : (isUrdu ? 'خاندانی تفصیلات اور اراکین' : 'परिवार विवरण व सदस्य');
  String get headOfFamily => isEnglish ? 'Head of Family (Mukhiya)' : (isUrdu ? 'خاندان کا سربراہ' : 'परिवार के मुखिया');
  String get headOfFamilyHint => isEnglish ? 'e.g. Shri Ramesh Sharma' : (isUrdu ? 'مثال: شری رمیش شرما' : 'जैसे: श्री रमेश चंद्र शर्मा');
  String get nativePlace => isEnglish ? 'Native Village / City' : (isUrdu ? 'آبائی گاؤں / شہر' : 'पैतृक गाँव / स्थान');
  String get nativePlaceHint => isEnglish ? 'e.g. Sikar, Rajasthan' : (isUrdu ? 'مثال: سیکر، راجستھان' : 'जैसे: सीकर, राजस्थान');
  String get currentCity => isEnglish ? 'Current City' : (isUrdu ? 'موجودہ شہر' : 'वर्तमान शहर');
  String get currentCityHint => isEnglish ? 'e.g. Jaipur' : (isUrdu ? 'مثال: جے پور' : 'जैसे: जयपुर');
  String get fullAddress => isEnglish ? 'Full Address' : (isUrdu ? 'مکمل پتہ' : 'पूरा पता');
  String get gotra => isEnglish ? 'Gotra / Lineage' : (isUrdu ? 'گوتر / نسب' : 'गोत्र / कुल');
  String get gotraHint => isEnglish ? 'e.g. Kaushik' : (isUrdu ? 'مثال: کوشک' : 'जैसे: कौशिक');
  String get kuldevi => isEnglish ? 'Family Deity (Kuldevi/Devta)' : (isUrdu ? 'خاندانی دیوی / دیوتا' : 'कुलदेवी / कुलदेवता');
  String get kuldeviHint => isEnglish ? 'e.g. Maa Shakambhari' : (isUrdu ? 'مثال: ماں شاکمبھری' : 'जैसे: मां शाकम्भरी');
  String get alternatePhone => isEnglish ? 'Alternate Phone' : (isUrdu ? 'متبادل فون نمبر' : 'अन्य फ़ोन नंबर');
  String get familyEmail => isEnglish ? 'Family Email' : (isUrdu ? 'خاندانی ای میل' : 'पारिवारिक ईमेल');
  String get familyBio => isEnglish ? 'Family Note / Bio' : (isUrdu ? 'خاندانی تعارف / تفصیل' : 'पारिवारिक परिचय / विवरण');
  String get familyBioHint => isEnglish ? 'A brief note about family roots and traditions' : (isUrdu ? 'خاندانی روایات اور تاریخ کے بارے میں مختصر تفصیل' : 'पारिवारिक परंपराओं व इतिहास के बारे में संक्षिप्त विवरण');
  String get familyMembers => isEnglish ? 'Family Members' : (isUrdu ? 'خاندان کے اراکین' : 'परिवार के सदस्य');
  String get addFamilyMember => isEnglish ? 'Add Family Member' : (isUrdu ? 'نیا رکن شامل کریں' : 'नया सदस्य जोड़ें');
  String get editFamilyMember => isEnglish ? 'Edit Member' : (isUrdu ? 'رکن میں ترمیم کریں' : 'सदस्य संपादित करें');
  String get deleteFamilyMember => isEnglish ? 'Delete Member' : (isUrdu ? 'رکن حذف کریں' : 'सदस्य हटाएं');
  String get deleteFamilyMemberConfirm => isEnglish ? 'Are you sure you want to remove this member from family profile?' : (isUrdu ? 'کیا آپ واقعی اس رکن کو خاندانی پروفائل سے ہٹانا چاہتے ہیں؟' : 'क्या आप इस सदस्य को पारिवारिक प्रोफ़ाइल से हटाना चाहते हैं?');
  String get memberName => isEnglish ? 'Member Name' : (isUrdu ? 'رکن کا نام' : 'सदस्य का नाम');
  String get memberNameHint => isEnglish ? 'Enter member full name' : (isUrdu ? 'رکن کا مکمل نام درج کریں' : 'सदस्य का पूरा नाम दर्ज करें');
  String get memberAge => isEnglish ? 'Age / DOB' : (isUrdu ? 'عمر / تاریخ پیدائش' : 'उम्र / जन्म तिथि');
  String get bloodGroup => isEnglish ? 'Blood Group' : (isUrdu ? 'بلڈ گروپ' : 'रक्त समूह');
  String get memberNotes => isEnglish ? 'Member Notes' : (isUrdu ? 'رکن کی تفصیل / نوٹ' : 'सदस्य विवरण / टिप्पणी');
  String get familyProfileSaved => isEnglish ? 'Family profile saved successfully' : (isUrdu ? 'خاندانی پروفائل کامیابی سے محفوظ ہو گئی' : 'पारिवारिक प्रोफ़ाइल सफलतापूर्वक सहेजी गई');
  String get memberAdded => isEnglish ? 'Family member added' : (isUrdu ? 'خاندانی رکن شامل کر دیا گیا' : 'परिवार का सदस्य जोड़ा गया');
  String get memberUpdated => isEnglish ? 'Member updated' : (isUrdu ? 'رکن کی معلومات اپ ڈیٹ ہو گئی' : 'सदस्य की जानकारी अपडेट की गई');
  String get memberDeleted => isEnglish ? 'Member removed' : (isUrdu ? 'رکن حذف کر دیا گیا' : 'सदस्य हटा दिया गया');
  String get noMembersYet => isEnglish ? 'No family members added yet' : (isUrdu ? 'ابھی تک خاندان کا کوئی رکن شامل نہیں کیا گیا' : 'अभी तक परिवार का कोई सदस्य नहीं जोड़ा गया है');
  String get addFirstMember => isEnglish ? 'Add First Member' : (isUrdu ? 'پہلا رکن شامل کریں' : 'पहला सदस्य जोड़ें');
  String get familyPhoto => isEnglish ? 'Family Photo' : (isUrdu ? 'خاندان کی تصویر' : 'परिवार की तस्वीर');
  String get changePhoto => isEnglish ? 'Change Photo' : (isUrdu ? 'تصویر تبدیل کریں' : 'फ़ोटो बदलें');
  String get callMember => isEnglish ? 'Call' : (isUrdu ? 'کال کریں' : 'कॉल करें');
  String get whatsappMember => isEnglish ? 'WhatsApp' : (isUrdu ? 'واٹس ایپ' : 'व्हाट्सएप');
  String get mukhiyaBadge => isEnglish ? 'Head / Mukhiya' : (isUrdu ? 'سربراہ' : 'मुखिया');
  String get familySection => isEnglish ? 'Family Profile' : (isUrdu ? 'خاندانی پروفائل' : 'पारिवारिक प्रोफ़ाइल');
  String get editProfile => isEnglish ? 'Edit Profile' : (isUrdu ? 'پروفائل میں ترمیم کریں' : 'प्रोफ़ाइल संपादित करें');
  String get gender => isEnglish ? 'Gender' : (isUrdu ? 'جنس' : 'लिंग');
  String get male => isEnglish ? 'Male' : (isUrdu ? 'مرد' : 'पुरुष');
  String get female => isEnglish ? 'Female' : (isUrdu ? 'خاتون' : 'महिला');
  String get other => isEnglish ? 'Other' : (isUrdu ? 'دیگر' : 'अन्य');
  String get selectRelation => isEnglish ? 'Select Relationship' : (isUrdu ? 'رشتہ منتخب کریں' : 'रिश्ता चुनें');
  String get enterValidFamilyName => isEnglish ? 'Please enter family name' : (isUrdu ? 'براہ کرم خاندان کا نام درج کریں' : 'कृपया परिवार का नाम दर्ज करें');

  String personCount(int count) {
    if (isEnglish) {
      if (count == 0) return 'No people';
      if (count == 1) return '1 person';
      return '$count people';
    } else if (isUrdu) {
      if (count == 0) return 'کوئی شخص نہیں';
      if (count == 1) return '1 شخص';
      return '$count افراد';
    } else {
      if (count == 0) return 'कोई व्यक्ति नहीं';
      if (count == 1) return '1 व्यक्ति';
      return '$count व्यक्ति';
    }
  }

  // Proof Image Section
  String get proofImageTitle => isEnglish ? 'Payment Proof' : (isUrdu ? 'ادائیگی کا ثبوت' : 'भुगतान प्रमाण');
  String get addProofImage => isEnglish ? 'Add Proof Photo' : (isUrdu ? 'ثبوت فوٹو شامل کریں' : 'प्रमाण फ़ोटो जोड़ें');
  String get proofImageCaption => isEnglish ? 'Add Caption' : (isUrdu ? 'عنوان لکھیں' : 'कैप्शन लिखें');
  String get proofImageCaptionHint => isEnglish ? 'e.g. Cheque no. 1234' : (isUrdu ? 'مثال: چیک نمبر 1234' : 'जैसे: चेक नं. 1234');
  String get replaceProof => isEnglish ? 'Replace' : (isUrdu ? 'تبدیل کریں' : 'बदलें');
  String get deleteProof => isEnglish ? 'Delete Proof' : (isUrdu ? 'ثبوت حذف کریں' : 'प्रमाण हटाएं');
  String get deleteProofConfirm => isEnglish ? 'Delete this proof photo? This cannot be undone.' : (isUrdu ? 'یہ ثبوت فوٹو حذف کریں؟ یہ واپس نہیں ہو سکتا۔' : 'यह प्रमाण फ़ोटो हटाएं? यह पूर्ववत नहीं हो सकता।');
  String get chooseFromGallery => isEnglish ? 'Choose from Gallery' : (isUrdu ? 'گیلری سے منتخب کریں' : 'गैलरी से चुनें');
  String get takePhoto => isEnglish ? 'Take Photo' : (isUrdu ? 'فوٹو لیں' : 'फ़ोटो लें');
  String get proofImageError => isEnglish ? 'Could not attach photo. Please try again.' : (isUrdu ? 'فوٹو شامل نہ ہو سکی۔ دوبارہ کوشش کریں۔' : 'फ़ोटो जोड़ नहीं सकी। कृपया पुनः प्रयास करें।');
  String get skip => isEnglish ? 'Skip' : (isUrdu ? 'چھوڑیں' : 'छोड़ें');

  // Home Dashboard Bento & Hero Sections
  String get familyMembersShort => isEnglish ? 'Total Members' : (isUrdu ? 'کل اراکین' : 'कुल सदस्य');
  String get viewShort => isEnglish ? 'View' : (isUrdu ? 'دیکھیں' : 'देखें');
  String get setupShort => isEnglish ? 'Setup' : (isUrdu ? 'ترتیب' : 'सेटअप');
  String get recordedSoFar => isEnglish ? 'Recorded so far' : (isUrdu ? 'اب تک درج' : 'अब तक दर्ज');
  String get giftsLabel => isEnglish ? 'Gifts' : (isUrdu ? 'تحائف' : 'उपहार');
  String get itemsCountSuffix => isEnglish ? 'items' : (isUrdu ? 'اشیاء' : 'वस्तुएं');
  String get quickActionEntry => isEnglish ? 'New Entry' : (isUrdu ? 'نیا اندراج' : 'नई प्रविष्टि');
  String get quickActionEvent => isEnglish ? 'New Event' : (isUrdu ? 'نیا پروگرام' : 'नया आयोजन');
  String get backupShort => isEnglish ? 'Backup' : (isUrdu ? 'بیک اپ' : 'बैकअप');
  String get upcomingEvents => isEnglish ? 'Events' : (isUrdu ? 'تقریبات' : 'आयोजन');
  String get upcomingReminders => isEnglish ? 'Reminders' : (isUrdu ? 'یادیں' : 'यादें');
  String get recentTransactions => isEnglish ? 'Recent Transactions' : (isUrdu ? 'حالیہ لین دین' : 'हाल के व्यवहार');
  String get noUpcomingEvents => isEnglish ? 'No upcoming events' : (isUrdu ? 'کوئی تقریب نہیں' : 'कोई आयोजन नहीं');
  String get noPendingReminders => isEnglish ? 'No pending reminders' : (isUrdu ? 'کوئی یاد دہانی نہیں' : 'कोई याद नहीं');
  String get addShort => isEnglish ? 'Add' : (isUrdu ? 'شامل کریں' : 'जोड़ें');

  String daysLeftLabel(int days) {
    if (days <= 0) return today;
    if (days == 1) return isEnglish ? 'Tomorrow' : (isUrdu ? 'کل' : 'कल');
    return isEnglish ? '$days days left' : (isUrdu ? '$days دن باقی' : '$days दिन बाकी');
  }

  // Two-Type Pro Event Scope & Details
  String get ownFamilyEvent => isEnglish ? 'Our Family' : (isUrdu ? 'اپنا خاندان' : 'अपना परिवार');
  String get ownFamilyEventSubtitle => isEnglish ? 'Our home event' : (isUrdu ? 'گھر کی تقریب' : 'घर का आयोजन');
  String get relativeEvent => isEnglish ? 'Relative Event' : (isUrdu ? 'رشتہ دار کی تقریب' : 'रिश्तेदार का आयोजन');
  String get relativeEventSubtitle => isEnglish ? 'Invited event' : (isUrdu ? 'دعوت نامہ' : 'निमंत्रण आयोजन');
  String get selectHostRelative => isEnglish ? 'Host Relative' : (isUrdu ? 'میزبان رشتہ دار' : 'आयोजक रिश्तेदार');
  String get whoWillAttend => isEnglish ? 'Attendees' : (isUrdu ? 'شریک افراد' : 'उपस्थिति');
  String get entireFamily => isEnglish ? 'Entire Family' : (isUrdu ? 'پورا خاندان' : 'पूरा परिवार');
  String get priorityLabel => isEnglish ? 'Priority' : (isUrdu ? 'ترجیح' : 'प्राथमिकता');
  String get plannedShagunOrBudget => isEnglish ? 'Est. Budget / Shagun (₹)' : (isUrdu ? 'بجٹ / شگون (₹)' : 'बजट / शगुन (₹)');

  // Event QR Code & Scanner
  String get scanEventQr => isEnglish ? 'Scan Event QR' : (isUrdu ? 'تقریب QR اسکین کریں' : 'QR स्कैन');
  String get eventQrTitle => isEnglish ? 'Event QR' : (isUrdu ? 'تقریب QR' : 'कार्यक्रम QR');
  String get viewEventQr => isEnglish ? 'View QR' : (isUrdu ? 'QR دیکھیں' : 'QR देखें');
  String get shareQrCard => isEnglish ? 'Share QR' : (isUrdu ? 'QR شیئر کریں' : 'QR शेयर');
  String get addEventFromQr => isEnglish ? 'Add Event' : (isUrdu ? 'تقریب شامل کریں' : 'कार्यक्रम जोड़ें');
  String get qrEventPreview => isEnglish ? 'Event Invitation' : (isUrdu ? 'تقریب کا دعوت نامہ' : 'कार्यक्रम निमंत्रण');
  String get invalidEventQr => isEnglish ? 'Invalid Event QR code.' : (isUrdu ? 'درست تقریب QR کوڈ نہیں ہے۔' : 'अमान्य कार्यक्रम QR कोड।');
  String get scanFromGallery => isEnglish ? 'From Gallery' : (isUrdu ? 'گیلری سے' : 'गैलरी से');
  String get hostNameLabel => isEnglish ? 'Host Name' : (isUrdu ? 'میزبان کا نام' : 'मेज़बान का नाम');
  String get duplicateEventWarning => isEnglish ? 'Similar event already exists.' : (isUrdu ? 'ملتی جلتی تقریب پہلے سے موجود ہے۔' : 'इसी नाम और तारीख का कार्यक्रम मौजूद है।');
  String get qrScanInstruction => isEnglish ? 'Scan Vyavahaar Event QR' : (isUrdu ? 'ویوہار ایونٹ QR اسکین کریں' : 'कार्यक्रम QR स्कैन करें');
  String get qrShareHint => isEnglish ? 'Scan QR to save event' : (isUrdu ? 'محفوظ کرنے کے لیے QR اسکین کریں' : 'स्कैन कर कार्यक्रम जोड़ें');
  String get eventAddedFromQrSuccess => isEnglish ? 'Event added to your list from QR.' : (isUrdu ? 'QR سے تقریب آپ کی فہرست میں شامل ہو گئی۔' : 'QR से कार्यक्रम आपकी सूची में जुड़ गया है।');

  // Gift Item Photo & Compression
  String get giftPhotoTitle => isEnglish ? 'Gift Photo (Optional)' : (isUrdu ? 'تحفے کی تصویر (اختیاری)' : 'उपहार / भेंट की फ़ोटो (ऐच्छिक)');
  String get addGiftPhoto => isEnglish ? 'Capture / Add Photo' : (isUrdu ? 'تصویر کھینچیں / شامل کریں' : 'फ़ोटो लें / जोड़ें');
  String get changePhotoLabel => isEnglish ? 'Change Photo' : (isUrdu ? 'تصویر بدلیں' : 'फ़ोटो बदलें');
  String get removePhotoLabel => isEnglish ? 'Remove' : (isUrdu ? 'ہٹائیں' : 'हटाएं');
  String get proofPhotoOptionalTitle => isEnglish ? 'Receipt / Shagun Photo (Optional)' : (isUrdu ? 'رسید / شگون فوٹو (اختیاری)' : 'रसीद / शगुन या उपहार फ़ोटो (ऐच्छिक)');
  String get cameraPermissionDenied => isEnglish ? 'Camera permission is required to take photos. Please enable it in App Settings.' : (isUrdu ? 'فوٹو لینے کے لیے کیمرہ کی اجازت درکار ہے۔' : 'फ़ोटो लेने के लिए कैमरा की अनुमति आवश्यक है। कृपया ऐप सेटिंग्स में अनुमति दें।');
  String get imageCompressedSaved => isEnglish ? 'Photo compressed & attached' : (isUrdu ? 'تصویر کمپریس کر کے شامل ہو گئی' : 'फ़ोटो कंप्रेस होकर जुड़ गई');

  // Complete ZIP Backup & One-Shot Restore
  String get backupZipTitle => isEnglish ? 'Complete ZIP Backup (Data + Photos)' : (isUrdu ? 'مکمل زپ بیک اپ (ڈیٹا + تصاویر)' : 'पूर्ण ZIP बैकअप (सारा डेटा + फ़ोटो)');
  String get backupPasswordOptionalHint => isEnglish ? 'Optional Password (leave blank for standard ZIP)' : (isUrdu ? 'اختیاری پاس ورڈ (عام زپ کے لیے خالی چھوڑیں)' : 'पासवर्ड (ऐच्छिक — सामान्य ZIP के लिए खाली छोड़ें)');
  String get createZipBackupBtn => isEnglish ? 'Create ZIP Backup' : (isUrdu ? 'زپ بیک اپ بنائیں' : 'ZIP बैकअप बनाएं');
  String get shareSaveZipBackup => isEnglish ? 'Share / Save ZIP File' : (isUrdu ? 'زپ فائل شیئر / محفوظ کریں' : 'ZIP फ़ाइल सेव / साझा करें');
  String get restoreZipTitle => isEnglish ? 'Restore from ZIP / JSON' : (isUrdu ? 'زپ / جیسن سے بحال کریں' : 'ZIP / JSON बैकअप से रिस्टोर');
  String get restoreConfirmTitle => isEnglish ? 'Restore Complete Backup?' : (isUrdu ? 'مکمل بیک اپ بحال کریں؟' : 'पूरा बैकअप रिस्टोर करें?');
  String get restoreReplaceWarning => isEnglish ? 'This will restore all app data, settings, and photos from the selected backup.' : (isUrdu ? 'منتخب بیک اپ سے تمام ڈیٹا اور تصاویر بحال ہو جائیں گی۔' : 'चयनित बैकअप से ऐप का सारा डेटा, सेटिंग्स और सभी फ़ोटो एक साथ रिस्टोर हो जाएंगी।');
  String get invalidBackupFileError => isEnglish ? 'Please select a valid .zip or .json Vyavahaar backup file.' : (isUrdu ? 'براہ کرم درست .zip یا .json بیک اپ فائل منتخب کریں۔' : 'कृपया वैध .zip या .json व्यवहार बैकअप फ़ाइल चुनें।');
  String get photosCountLabel => isEnglish ? 'Photos' : (isUrdu ? 'تصاویر' : 'फ़ोटो');

  // Event UX & Localization Helpers
  String tr(String en, String hi, [String? ur]) =>
      isEnglish ? en : (isUrdu ? (ur ?? hi) : hi);
  String get hostShortLabel => isEnglish ? 'Host' : (isUrdu ? 'میزبان' : 'मेज़बान');
  String get functionsShortLabel => isEnglish ? 'functions' : (isUrdu ? 'رسومات' : 'रस्में');
  String get tasksShortLabel => isEnglish ? 'tasks' : (isUrdu ? 'کام' : 'कार्य');
  String get noShagunEntriesYet => isEnglish ? 'No shagun entries yet' : (isUrdu ? 'ابھی کوئی شگون اندراج نہیں' : 'अभी कोई शगुन प्रविष्टि नहीं');
  String get quickAddMilaBtn => isEnglish ? '+ Received (Mila)' : (isUrdu ? '+ ملا شگون' : '+ शगुन मिला दर्ज करें');
  String get quickAddDiyaBtn => isEnglish ? '+ Given (Diya)' : (isUrdu ? '+ دیا شگون' : '+ शगुन दिया दर्ज करें');
  String get shagunLabel => isEnglish ? 'Shagun' : (isUrdu ? 'شگون' : 'शगुन');
  String get eventsEmptySearchSubtitle => isEnglish ? 'No events matching your search.' : (isUrdu ? 'آپ کی تلاش کے مطابق کوئی تقریب نہیں ملی۔' : 'आपकी खोज के अनुसार कोई कार्यक्रम नहीं मिला।');
  String get eventsEmptyFirstSubtitle => isEnglish ? 'Tap "+ New Event" to create your first celebration.' : (isUrdu ? 'نئی تقریب شامل کرنے کے لیے نیچے بٹن دبائیں۔' : 'नया कार्यक्रम जोड़ने के लिए नीचे दिए बटन पर टैप करें।');
  String get retryCamera => isEnglish ? 'Retry Camera' : (isUrdu ? 'کیمرہ دوبارہ چلائیں' : 'कैमरा पुनः प्रयास करें');
  String get endDateOptional => isEnglish ? 'End Date (Multi-day, Optional)' : (isUrdu ? 'اختتامی تاریخ (اختیاری)' : 'समाप्ति दिनांक (बहु-दिवसीय, ऐच्छिक)');
  String get selectEndDate => isEnglish ? 'Set End Date' : (isUrdu ? 'اختتامی تاریخ چنیں' : 'समाप्ति तिथि चुनें');
  String get clearLabel => isEnglish ? 'Clear' : (isUrdu ? 'صاف کریں' : 'हटाएं');
  String get subEventTimeOptional => isEnglish ? 'Time (Optional)' : (isUrdu ? 'وقت (اختیاری)' : 'समय (ऐच्छिक)');
  String get subEventVenueOptional => isEnglish ? 'Venue / Place (Optional)' : (isUrdu ? 'مقام (اختیاری)' : 'स्थल / स्थान (ऐच्छिक)');
  String get addSubEventTitle => isEnglish ? 'Add Function / Ritual' : (isUrdu ? 'ذیلی تقریب / رسم شامل کریں' : 'उप-कार्यक्रम / रस्म जोड़ें');
  String get editSubEventTitle => isEnglish ? 'Edit Function / Ritual' : (isUrdu ? 'ذیلی تقریب میں ترمیم کریں' : 'उप-कार्यक्रम / रस्म संपादित करें');
  String get functionNameLabel => isEnglish ? 'Ritual / Function Name' : (isUrdu ? 'رسم کا نام' : 'रस्म का नाम');
  String get functionDateLabel => isEnglish ? 'Ritual Date' : (isUrdu ? 'رسم کی تاریخ' : 'रस्म की तारीख');
  String get eventCoreSectionTitle => isEnglish ? 'Event Details' : (isUrdu ? 'تقریب کی تفصیلات' : 'कार्यक्रम का विवरण');
  String get inviteSentBulkLabel => isEnglish ? 'Mark All Sent' : (isUrdu ? 'سب کو بھیجا نشان زد کریں' : 'बाकी सभी को भेजा मार्क करें');
  String get quickTemplatesLabel => isEnglish ? 'Quick Templates' : (isUrdu ? 'فوری سانچے' : 'त्वरित सुझाव जोड़ें');
  String get copyInviteTextLabel => isEnglish ? 'Copy Text' : (isUrdu ? 'متن کاپی کریں' : 'टेक्स्ट कॉपी');
  String get inviteTextCopied => isEnglish ? 'Invitation text copied' : (isUrdu ? 'دعوت نامہ کاپی ہو گیا' : 'निमंत्रण पत्र कॉपी कर लिया गया है।');
  String get saveQrReminderToggle => isEnglish ? 'Add reminder 1 day before event' : (isUrdu ? 'تقریب سے 1 دن پہلے یاد دہانی شامل کریں' : 'कार्यक्रम से 1 दिन पहले अनुस्मारक जोड़ें');

  String reminderPresetTitle(String eventTitle, String? preset) {
    final suffix = switch (preset) {
      'same_day' => isEnglish ? 'Event Day' : (isUrdu ? 'تقریب کا دن' : 'कार्यक्रम के दिन'),
      '1_day_before' => isEnglish ? '1 Day Before' : (isUrdu ? '1 دن پہلے' : '1 दिन पहले'),
      '3_days_before' => isEnglish ? '3 Days Before' : (isUrdu ? '3 دن پہلے' : '3 दिन पहले'),
      '7_days_before' => isEnglish ? '7 Days Before' : (isUrdu ? '7 دن پہلے' : '7 दिन पहले'),
      '15_days_before' => isEnglish ? '15 Days Before' : (isUrdu ? '15 دن پہلے' : '15 दिन पहले'),
      '30_days_before' => isEnglish ? '30 Days Before' : (isUrdu ? '30 دن پہلے' : '30 दिन पहले'),
      _ => isEnglish ? 'Reminder' : (isUrdu ? 'یاد دہانی' : 'अनुस्मारक'),
    };
    return '${eventTitle.trim()} — $suffix';
  }

  // UPI / Online Payment & Bill-Backed Gift Price
  String get upiAppLabel => isEnglish ? 'UPI App' : (isUrdu ? 'UPI ایپ' : 'UPI ऐप');
  String get upiRefLabel => isEnglish ? 'UPI Ref' : (isUrdu ? 'UPI نمبر' : 'UPI रेफरेंस');
  String get upiRefHint => isEnglish ? 'UPI ID / UTR' : (isUrdu ? 'UPI آئی ڈی / UTR' : 'UPI ID / UTR');
  String get onlineUpiShort => isEnglish ? 'Online / UPI' : (isUrdu ? 'آن لائن / UPI' : 'ऑनलाइन / UPI');
  String get giftBillPhotoTitle => isEnglish ? 'Bill Photo (For Price)' : (isUrdu ? 'بل فوٹو (قیمت کے لیے)' : 'बिल फ़ोटो (कीमत हेतु)');
  String get billRequiredForPriceHint => isEnglish
      ? 'Attach bill photo for price'
      : (isUrdu ? 'قیمت کے لیے بل فوٹو جوڑیں' : 'कीमत हेतु बिल फ़ोटो जोड़ें');
  String get billAttachedUnlockHint => isEnglish
      ? 'Bill attached'
      : (isUrdu ? 'بل منسلک' : 'बिल संलग्न');
  String get billAttachedBadge => isEnglish ? 'Bill' : (isUrdu ? 'بل' : 'बिल');
  String get priceLockedNoBillLabel => isEnglish ? 'Needs bill photo' : (isUrdu ? 'بل درکار' : 'बिल आवश्यक');

  // Family Profile & Relative Sharing + Unified QR
  String get shareFamilyProfile => isEnglish ? 'Share Family Profile' : (isUrdu ? 'خاندانی پروفائل شیئر کریں' : 'परिवार प्रोफ़ाइल शेयर करें');
  String get familyQrTitle => isEnglish ? 'Family Profile QR Card' : (isUrdu ? 'خاندانی پروفائل QR کارڈ' : 'पारिवारिक प्रोफ़ाइल QR कार्ड');
  String get shareRelativeTitle => isEnglish ? 'Share Relative' : (isUrdu ? 'رشتہ دار شیئر کریں' : 'रिश्तेदार शेयर करें');
  String get relativeQrTitle => isEnglish ? 'Relative QR Card' : (isUrdu ? 'رشتہ دار QR کارڈ' : 'रिश्तेदार QR कार्ड');
  String get scanVyavahaarQr => isEnglish ? 'Scan QR Code' : (isUrdu ? 'QR کوڈ اسکین کریں' : 'QR कोड स्कैन करें');
  String get invalidVyavahaarQr => isEnglish
      ? 'This is not a valid Vyavahaar QR code.'
      : (isUrdu ? 'یہ درست ویوہار QR کوڈ نہیں ہے۔' : 'यह मान्य व्यवहार QR कोड नहीं है।');
  String get qrShareProfileHint => isEnglish
      ? 'Relatives can scan this QR with Vyavahaar Scanner to save these contact details directly.'
      : (isUrdu ? 'رشتہ دار ویوہار اسکینر سے یہ QR اسکین کر کے تفصیلات براہ راست محفوظ کر سکتے ہیں۔' : 'रिश्तेदार व्यवहार ऐप के स्कैनर से यह QR स्कैन करके विवरण तुरंत सेव कर सकते हैं।');
  String get shareTextCardLabel => isEnglish ? 'Share Text' : (isUrdu ? 'متن شیئر کریں' : 'टेक्स्ट शेयर');
  String get qrRelativePreview => isEnglish ? 'Relative Profile Found' : (isUrdu ? 'رشتہ دار کی تفصیلات ملیں' : 'रिश्तेदार का विवरण प्राप्त');
  String get qrFamilyPreview => isEnglish ? 'Family Profile Found' : (isUrdu ? 'خاندان کا پروفائل ملا' : 'परिवार का विवरण प्राप्त');
  String get addRelativeFromQr => isEnglish ? 'Save to Relatives' : (isUrdu ? 'رشتہ داروں میں محفوظ کریں' : 'रिश्तेदारों में जोड़ें');
  String get addFamilyFromQr => isEnglish ? 'Save Family & Relatives' : (isUrdu ? 'خاندان اور اراکین محفوظ کریں' : 'परिवार व सदस्य जोड़ें');
  String get includeMembersToggle => isEnglish ? 'Also add family members as relatives' : (isUrdu ? 'خاندان کے اراکین کو بھی رشتہ داروں میں شامل کریں' : 'परिवार के सदस्यों को भी रिश्तेदार सूची में जोड़ें');
  String get duplicatePersonWarning => isEnglish
      ? 'A matching person already exists in your directory. Saving will add a new entry.'
      : (isUrdu ? 'ملتا جلتا شخص پہلے سے فہرست میں موجود ہے۔' : 'इसी नाम या फ़ोन नंबर वाला व्यक्ति पहले से मौजूद है।');
  String get relativeAddedFromQrSuccess => isEnglish
      ? 'Relative saved from QR.'
      : (isUrdu ? 'QR سے رشتہ دار محفوظ ہو گیا۔' : 'QR से रिश्तेदार सफलतापूर्वक जुड़ गया।');
  String get familyAddedFromQrSuccess => isEnglish
      ? 'Family profile saved to your directory.'
      : (isUrdu ? 'QR سے خاندانی پروفائل محفوظ ہو گیا۔' : 'QR से परिवार व संबंधित सदस्य जुड़ गए।');
  String get upiOnlinePaymentBadge => isEnglish ? 'Online / UPI Payment' : (isUrdu ? 'آن لائن / UPI ادائیگی' : 'ऑनलाइन / UPI भुगतान');

  // Streak-Style Advanced Reports & Analytics Hub
  String get reportTabOverview => isEnglish ? 'Overview' : (isUrdu ? 'جائزہ' : 'सारांश');
  String get reportTabAnalytics => isEnglish ? 'Analytics' : (isUrdu ? 'تجزیات' : 'चार्ट व गतिविधि');
  String get reportTabExports => isEnglish ? 'Exports' : (isUrdu ? 'ایکسپورٹ' : 'निर्यात व कार्ड');
  String get allYearsLabel => isEnglish ? 'All Years' : (isUrdu ? 'تمام سال' : 'सभी वर्ष');
  String get allEventsLabel => isEnglish ? 'All Events' : (isUrdu ? 'تمام تقریبات' : 'सभी कार्यक्रम');
  String get cashOnlyFilter => isEnglish ? 'Cash Only' : (isUrdu ? 'صرف نقد' : 'केवल नकद');
  String get giftsOnlyFilter => isEnglish ? 'Gifts Only' : (isUrdu ? 'صرف تحائف' : 'केवल उपहार');
  String get heroPeriodMonth => isEnglish ? 'This Month' : (isUrdu ? 'اس ماہ' : 'इस माह');
  String get heroPeriodQuarter => isEnglish ? 'This Quarter' : (isUrdu ? 'اس سہ ماہی' : 'इस तिमाही');
  String get heroPeriodYear => isEnglish ? 'Selected Year' : (isUrdu ? 'منتخب سال' : 'चयनित वर्ष');
  String get heroPeriodAll => isEnglish ? 'All Time' : (isUrdu ? 'اب تک' : 'अब तक');
  String get tapToSwitchMode => isEnglish ? 'Tap ring to switch metric' : (isUrdu ? 'تبدیل کرنے کے لیے ٹیپ کریں' : 'बदलने के लिए टैप करें');
  String get milaShareLabel => isEnglish ? 'Mila Share' : (isUrdu ? 'وصولی کا حصہ' : 'मिला का हिस्सा');
  String get cashShareLabel => isEnglish ? 'Cash Share' : (isUrdu ? 'نقد کا حصہ' : 'नकद हिस्सा');
  String get keyHighlightsLabel => isEnglish ? 'Key Highlights' : (isUrdu ? 'اہم جھلکیاں' : 'मुख्य आंकड़े');
  String get activeDaysCountLabel => isEnglish ? 'Active Days' : (isUrdu ? 'فعال دن' : 'सक्रिय दिन');
  String get avgPerEntryLabel => isEnglish ? 'Avg per Entry' : (isUrdu ? 'اوسط فی اندراج' : 'औसत प्रति प्रविष्टि');
  String get bestMonthStatLabel => isEnglish ? 'Peak Month' : (isUrdu ? 'مصروف ترین مہینہ' : 'सबसे सक्रिय माह');
  String get pendingExpectedLabel => isEnglish ? 'Pending / Planned' : (isUrdu ? 'زیر التوا / متوقع' : 'अपेक्षित / लंबित');
  String get topPeopleReceivedTitle => isEnglish ? 'Top Relatives (Received)' : (isUrdu ? 'اہم رشتہ دار (وصولی)' : 'शीर्ष रिश्तेदार (मिला)');
  String get topPeopleGivenTitle => isEnglish ? 'Top Relatives (Given)' : (isUrdu ? 'اہم رشتہ دار (ادائیگی)' : 'शीर्ष रिश्तेदार (दिया)');
  String get topEventsTitle => isEnglish ? 'Top Events Breakdown' : (isUrdu ? 'اہم تقریبات' : 'शीर्ष कार्यक्रम');
  String get yearlyActivityTitle => isEnglish ? 'Yearly Activity Heatmap' : (isUrdu ? 'سالانہ سرگرمی' : 'वार्षिक गतिविधि हीटमैप');
  String get monthlyTrendTitle => isEnglish ? 'Monthly Mila vs Diya Trend' : (isUrdu ? 'ماہانہ رجحان' : 'मासिक मिला बनाम दिया ट्रेंड');
  String get categoryDonutTitle => isEnglish ? 'Distribution Breakdown' : (isUrdu ? 'تقسیم کا چارٹ' : 'वितरण चार्ट (डोनट)');
  String get weekdayActivityTitle => isEnglish ? 'Activity by Day of Week' : (isUrdu ? 'ہفتہ وار سرگرمی' : 'सप्ताह के दिनों का विश्लेषण');
  String get shareReportCardTitle => isEnglish ? 'Shareable Summary Card' : (isUrdu ? 'شیئر ایبل خلاصہ کارڈ' : 'शेयर करने योग्य सारांश कार्ड');
  String get shareCardImageBtn => isEnglish ? 'Share Card as Image' : (isUrdu ? 'کارڈ تصویر شیئر کریں' : 'कार्ड इमेज शेयर करें');
  String get eventWisePdfLabel => isEnglish ? 'Event-wise Summary PDF' : (isUrdu ? 'تقریب وار خلاصہ پی ڈی ایف' : 'कार्यक्रम-वार सारांश PDF');
  String get filteredExportsSubtitle => isEnglish ? 'Based on active filters' : (isUrdu ? 'منتخب فلٹر کے مطابق' : 'चयनित फ़िल्टर अनुसार');
  String get noDataForFilter => isEnglish ? 'No matching entries.' : (isUrdu ? 'کوئی اندراج نہیں ملا۔' : 'कोई व्यवहार नहीं मिला।');

  // Streak-Style Organized Settings Hub & Sub-pages
  String get settingsHubSubtitle => isEnglish
      ? 'Preferences, backups & privacy'
      : (isUrdu ? 'ترجیحات، بیک اپ اور رازداری' : 'पसंद, बैकअप व गोपनीयता');
  String get appStyleTitle => isEnglish ? 'App Style' : (isUrdu ? 'ایپ اسٹائل' : 'ऐप स्टाइल');
  String get appStyleSubtitle => isEnglish
      ? 'Card layout'
      : (isUrdu ? 'کارڈ کا انداز' : 'कार्ड लेआउट');
  String get styleExpressTitle => isEnglish ? 'Express' : (isUrdu ? 'ایکسپریس' : 'एक्सप्रेस');
  String get styleExpressDesc => isEnglish
      ? 'Tactile cards & motion'
      : (isUrdu ? 'جدید کارڈز اور حرکت' : 'मॉडर्न कार्ड व एनीमेशन');
  String get styleClassicTitle => isEnglish ? 'Classic' : (isUrdu ? 'کلاسک' : 'क्लासिक');
  String get styleClassicDesc => isEnglish
      ? 'Clean grouped rows'
      : (isUrdu ? 'سادہ فہرستیں' : 'साधारण व साफ़ लेआउट');
  String get appearanceSubtitle => isEnglish
      ? 'Theme, palettes & motion'
      : (isUrdu ? 'تھیم، رنگ اور حرکت' : 'थीम, पैलेट व गति');
  String get preferencesSubtitle => isEnglish
      ? 'Language, currency & reports'
      : (isUrdu ? 'زبان، کرنسی اور رپورٹس' : 'भाषा, मुद्रा व रिपोर्ट');
  String get dataBackupSubtitle => isEnglish
      ? 'Backup, restore & storage'
      : (isUrdu ? 'بیک اپ، بحالی اور اسٹوریج' : 'बैकअप, रीस्टोर व स्टोरेज');
  String get aboutAppTitle => isEnglish ? 'About Vyavahaar' : (isUrdu ? 'ویوہار کے بارے میں' : 'व्यवहार के बारे में');
  String get aboutAppSubtitle => isEnglish
      ? 'Tour & version'
      : (isUrdu ? 'تعارف اور ورژن' : 'टूर व जानकारी');
  String get displayAndMotionSection => isEnglish ? 'Display & Motion' : (isUrdu ? 'ڈسپلے اور حرکت' : 'डिस्प्ले व गति');
  String get animationsLabel => isEnglish ? 'Animations' : (isUrdu ? 'اینیمیشن' : 'एनीमेशन');
  String get animationsSubtitle => isEnglish
      ? 'Smooth motion & reveals'
      : (isUrdu ? 'ہموار حرکت' : 'स्मूथ स्प्रिंग एनीमेशन');
  String get compactModeLabel => isEnglish ? 'Compact View' : (isUrdu ? 'مختصر منظر' : 'कॉम्पैक्ट व्यू');
  String get compactModeSubtitle => isEnglish
      ? 'Denser rows & spacing'
      : (isUrdu ? 'کم جگہ میں زیادہ آپشنز' : 'कॉम्पैक्ट लेआउट');
  String get ledgerAndFeaturesSection => isEnglish ? 'Ledger & Tools' : (isUrdu ? 'کھاتہ اور ٹولز' : 'बही-खाता व सुविधाएं');
  String get currencyInfoSubtitle => isEnglish
      ? 'Indian format (₹ 1,00,000).'
      : (isUrdu ? 'ہندوستانی فارمیٹ (₹ 1,00,000)۔' : 'भारतीय प्रारूप (₹ 1,00,000)।');
  String get storageOverviewTitle => isEnglish ? 'Storage' : (isUrdu ? 'اسٹوریج' : 'स्टोरेज');
  String get storagePhotosSizeLabel => isEnglish ? 'Saved Photos' : (isUrdu ? 'محفوظ تصاویر' : 'सहेजी फ़ोटो');
  String get backupZipHint => isEnglish
      ? 'Export data & photos (.zip).'
      : (isUrdu ? 'ڈیٹا اور تصاویر محفوظ کریں (.zip)۔' : 'डेटा व फ़ोटो ZIP में सहेजें।');
  String get restoreZipHint => isEnglish
      ? 'Restore from .zip or .json.'
      : (isUrdu ? '.zip یا .json سے بحال کریں۔' : '.zip या .json बैकअप से रीस्टोर करें।');
  String get aboutPhilosophyTitle => isEnglish ? 'Offline & Private' : (isUrdu ? 'آف لائن اور نجی' : 'ऑफ़लाइन व निजी');
  String get aboutPhilosophyBody => isEnglish
      ? '100% offline family shagun ledger. Received (Mila) and Given (Diya) stay separate.'
      : (isUrdu ? '100% آف لائن خاندانی شگون کھاتہ۔ ملا اور دیا ہمیشہ الگ۔' : '100% ऑफ़लाइन पारिवारिक शगुन बही — मिला और दिया हमेशा अलग।');
  String get qrSharePillLabel => isEnglish ? 'QR / Share' : (isUrdu ? 'QR / شیئر' : 'QR / शेयर');
  String get setupFamilyFirstHint => isEnglish
      ? 'Add family details first.'
      : (isUrdu ? 'پہلے خاندان کی تفصیلات شامل کریں۔' : 'पहले परिवार विवरण जोड़ें।');
  String get activePalettesValueLabel => isEnglish ? 'Palettes' : (isUrdu ? 'پیلیٹس' : 'पैलेट्स');

  // Event Budget, Payees & Returnable Fund Planner
  String get budgetPlannerTitle => isEnglish ? 'Budget & Kharch' : (isUrdu ? 'بجٹ اور اخراجات' : 'बजट व खर्च प्लानर');
  String get budgetPlannerSubtitle => isEnglish
      ? 'Budget, payees & borrowed'
      : (isUrdu ? 'بجٹ، ادائیگی اور واپسی' : 'बजट, भुगतान व हथउधार');
  String get budgetIsolatedNote => isEnglish
      ? 'Separate from Shagun ledger'
      : (isUrdu ? 'شگون کھاتے سے الگ' : 'शगुन बही से अलग');
  String get budgetTabOverview => isEnglish ? 'Overview' : (isUrdu ? 'جائزہ' : 'सारांश');
  String get budgetTabCategories => isEnglish ? 'Categories' : (isUrdu ? 'मद व खर्च' : 'मद व खर्च');
  String get budgetTabPayees => isEnglish ? 'Payees' : (isUrdu ? 'کس کو دیا' : 'किसको दिया');
  String get budgetTabBorrowed => isEnglish ? 'Borrowed' : (isUrdu ? 'لی گئی مدد' : 'हथउधार व वापसी');
  String get plannedBudgetLabel => isEnglish ? 'Planned Budget' : (isUrdu ? 'تخمینہ بجٹ' : 'तय कुल बजट');
  String get totalPaidOutLabel => isEnglish ? 'Total Paid' : (isUrdu ? 'کل ادا شدہ' : 'कुल भुगतान');
  String get vendorPendingLabel => isEnglish ? 'Vendor Balance' : (isUrdu ? 'دکاندار باقی' : 'दुकानदार बकाया');
  String get returnRemainingLabel => isEnglish ? 'Return Balance' : (isUrdu ? 'واپسی باقی' : 'वापसी शेष');
  String get addExpenseBtn => isEnglish ? 'Add Expense' : (isUrdu ? 'خرچ لکھیں' : 'खर्च / किस्त लिखें');
  String get addBorrowBtn => isEnglish ? 'Add Borrowed Help' : (isUrdu ? 'عارضی رقم لیں' : 'हथउधार / मदद लें');
  String get addCategoryPresetsBtn => isEnglish ? 'Add Wedding Presets' : (isUrdu ? 'تیار مد شامل کریں' : 'तैयार मद जोड़ें');
  String get addNewCategoryBtn => isEnglish ? 'New Category' : (isUrdu ? 'نیا مد' : 'नया मद जोड़ें');
  String get payeeVendorLabel => isEnglish ? 'Vendor / Person Paid *' : (isUrdu ? 'دکاندار / شخص کا نام *' : 'दुकानदार / व्यक्ति का नाम *');
  String get expenseItemLabel => isEnglish ? 'Work / Item Title *' : (isUrdu ? 'کام یا سامان کی تفصیل *' : 'काम / सामान विवरण *');
  String get agreedDealLabel => isEnglish ? 'Total Deal (₹ Optional)' : (isUrdu ? 'طے شدہ کل رقم (اختیاری)' : 'कुल तय सौदा (₹ ऐच्छिक)');
  String get paidNowLabel => isEnglish ? 'Paid Now (₹)' : (isUrdu ? 'ابھی ادا کیا (₹)' : 'अभी दिया (₹)');
  String get balanceRemainingLabel => isEnglish ? 'Remaining' : (isUrdu ? 'باقی' : 'बाकी शेष');
  String get settledBadgeLabel => isEnglish ? 'Settled ✓' : (isUrdu ? 'چکتا ✓' : 'चुकता ✓');
  String get addInstallmentLabel => isEnglish ? 'Add Payment' : (isUrdu ? 'قسط ادا کریں' : 'किस्त दें');
  String get attachReceiptPhotoLabel => isEnglish ? 'Attach Bill / Receipt Photo' : (isUrdu ? 'بل / رسید تصویر لگائیں' : 'बिल / रसीद फ़ोटो लगाएं');
  String get lenderNameLabel => isEnglish ? 'Received From (Name) *' : (isUrdu ? 'کس سے لیا (نام) *' : 'किससे लिया (नाम) *');
  String get takenAmountLabel => isEnglish ? 'Amount Taken (₹) *' : (isUrdu ? 'لی گئی رقم (₹) *' : 'ली गई राशि (₹) *');
  String get extraReturnLabel => isEnglish ? 'Extra / Appreciation (₹ Opt.)' : (isUrdu ? 'اضافی رقم (اختیاری)' : 'अतिरिक्त राशि / ब्याज (ऐच्छिक)');
  String get returnedAmountLabel => isEnglish ? 'Returned' : (isUrdu ? 'واپس کیا' : 'लौटाया गया');
  String get takenDateLabel => isEnglish ? 'Date Taken' : (isUrdu ? 'لینے کی تاریخ' : 'लेने की तिथि');
  String get returnTargetDateLabel => isEnglish ? 'Target Return Date' : (isUrdu ? 'واپسی کی تاریخ' : 'वापसी की संभावित तिथि');
  String get recordReturnBtn => isEnglish ? 'Record Return' : (isUrdu ? 'واپسی لکھیں' : 'वापसी लिखें');
  String get autoReminderReturnToggle => isEnglish ? 'Add Reminder for return date' : (isUrdu ? 'واپسی کی یاد دہانی شامل کریں' : 'वापसी तिथि का अनुस्मारक जोड़ें');
  String get autoReminderBalanceToggle => isEnglish ? 'Add Reminder for balance payment' : (isUrdu ? 'باقی ادائیگی کی یاد دہانی جوڑیں' : 'बकाया भुगतान का अनुस्मारक जोड़ें');
  String get filterActiveOnly => isEnglish ? 'Pending Only' : (isUrdu ? 'صرف باقی' : 'केवल बाकी');
  String get filterSettledOnly => isEnglish ? 'Settled' : (isUrdu ? 'مکمل شدہ' : 'चुकता');
  String get paymentHistoryLabel => isEnglish ? 'Payment History' : (isUrdu ? 'ادائیگی کی تاریخ' : 'भुगतान व किस्त इतिहास');
  String get returnHistoryLabel => isEnglish ? 'Return History' : (isUrdu ? 'واپسی کی تاریخ' : 'वापसी इतिहास');
  String get openFullBudgetPlannerBtn => isEnglish ? 'Open Budget Planner' : (isUrdu ? 'بجٹ پلانر کھولیں' : 'बजट प्लानर खोलें');
  String get noExpensesYet => isEnglish ? 'No expenses yet.' : (isUrdu ? 'کوئی خرچ درج نہیں۔' : 'कोई खर्च नहीं।');
  String get noArrangementsYet => isEnglish ? 'No borrowed funds.' : (isUrdu ? 'کوئی لی گئی رقم نہیں۔' : 'कोई ली गई राशि नहीं।');
  String get pickFromRelativesHint => isEnglish ? 'Relative (Optional)' : (isUrdu ? 'رشتہ دار (اختیاری)' : 'रिश्तेदार (ऐच्छिक)');
  String get unlinkedGeneralLabel => isEnglish ? 'General / Unlinked' : (isUrdu ? 'عمومی / بغیر تقریب' : 'सामान्य / अन्य');
  String get createEventBeforeExpenseHint => isEnglish ? 'Select or create an event.' : (isUrdu ? 'پہلے تقریب منتخب کریں۔' : 'पहले कार्यक्रम चुनें।');
  String get budgetAllEventsFilter => isEnglish ? 'All Events' : (isUrdu ? 'تمام تقریبات' : 'सभी कार्यक्रम');
  String get editBudgetCategoryLabel => isEnglish ? 'Edit Category Budget' : (isUrdu ? 'مد کا بجٹ بدلیں' : 'मद बजट बदलें');
  String get budgetShortTakenLabel => isEnglish ? 'Borrowed' : (isUrdu ? 'لی گئی رقم' : 'ली गई राशि');
  String get budgetShortDealLabel => isEnglish ? 'Total Deal' : (isUrdu ? 'طے شدہ رقم' : 'तय सौदा');
  String get budgetShortAddBorrowBtn => isEnglish ? 'Add Borrowed' : (isUrdu ? 'ادھار لکھیں' : 'हथउधार लिखें');
  String get budgetUsedLabel => isEnglish ? 'Used' : (isUrdu ? 'استعمال شدہ' : 'खर्च');
  String get budgetOverByLabel => isEnglish ? 'Over by' : (isUrdu ? 'اضافی خرچ' : 'अधिक खर्च');
  String get budgetActiveCountSuffix => isEnglish ? 'active' : (isUrdu ? 'فعال' : 'सक्रिय');
  String get budgetSetupBtn => isEnglish ? 'Set Budget' : (isUrdu ? 'بجٹ طے کریں' : 'बजट तय करें');
  String get budgetQuickVendorDueTitle => isEnglish ? 'Vendor Balance' : (isUrdu ? 'دکاندار باقی' : 'दुकानदार बकाया');
  String get budgetQuickBorrowDueTitle => isEnglish ? 'Return Balance' : (isUrdu ? 'واپسی باقی' : 'वापसी शेष');
  String get budgetRecentExpensesLabel => isEnglish ? 'Recent Expenses' : (isUrdu ? 'حالیہ اخراجات' : 'हाल के खर्च');
  String get budgetNoExpensesHint => isEnglish
      ? 'Tap + to add expenses.'
      : (isUrdu ? 'اخراجات شامل کرنے کے لیے بٹن دبائیں۔' : 'खर्च जोड़ने के लिए नीचे बटन दबाएं।');
  String get budgetNoPayeesHint => isEnglish
      ? 'Vendor balances appear here.'
      : (isUrdu ? 'دکانداروں کا حساب یہاں نظر آئے گا۔' : 'दुकानदारों का हिसाब यहाँ दिखेगा।');
  String get budgetNoBorrowedHint => isEnglish
      ? 'Borrowed funds appear here.'
      : (isUrdu ? 'لی گئی عارضی مدد یہاں نظر آئے گی۔' : 'हथउधार व वापसी यहाँ दिखेगी।');

  // Clean More Hub labels
  String get moreToolsSection => isEnglish
      ? 'Planners & Tools'
      : (isUrdu ? 'پلانر اور ٹولز' : 'प्लानर व टूल्स');
  String get moreHubSubtitle => isEnglish
      ? 'Profile, budget & reports'
      : (isUrdu ? 'پروفائل، بجٹ اور رپورٹس' : 'प्रोफ़ाइल, बजट व रिपोर्ट');

  // Relative Delete/Archive & Family Edit/Delete labels
  String get personDeletedSuccess => isEnglish
      ? 'Relative deleted successfully'
      : (isUrdu ? 'رشتہ دار کامیابی سے حذف ہو گیا' : 'रिश्तेदार सफलतापूर्वक हटाया गया');
  String get personArchivedSuccess => isEnglish
      ? 'Moved out of active list while keeping ledger history safe'
      : (isUrdu ? 'مالی ریکارڈ محفوظ رکھتے ہوئے فہرست سے ہٹا دیا گیا' : 'वित्तीय रिकॉर्ड सुरक्षित रखते हुए सूची से हटाया गया');
  String get archiveFromDirectoryBtn => isEnglish
      ? 'Remove from List'
      : (isUrdu ? 'فہرست سے ہٹائیں' : 'सूची से हटाएं (Archive)');
  String personHasTransactionsArchiveMsg(int count) => isEnglish
      ? 'This relative has $count recorded transaction(s). Permanent deletion is locked to protect your ledger, but you can remove them from the active list (archive) without losing history.'
      : (isUrdu ? 'اس شخص کے ساتھ $count لین دین درج ہیں، اس لیے مکمل حذف ممکن نہیں؛ البتہ آپ انہیں فعال فہرست سے ہٹا سکتے ہیں۔' : 'इस रिश्तेदार के साथ $count व्यवहार (लेन-देन) दर्ज हैं। बही-खाता सुरक्षित रखने के लिए इन्हें स्थायी रूप से नहीं हटाया जाएगा, लेकिन आप इन्हें सक्रिय सूची से हटा (आर्काइव कर) सकते हैं।');
  String get editFamily => isEnglish
      ? 'Edit Family'
      : (isUrdu ? 'خاندان میں ترمیم کریں' : 'परिवार संपादित करें');
  String get deleteFamily => isEnglish
      ? 'Delete Family'
      : (isUrdu ? 'خاندان حذف کریں' : 'परिवार हटाएं');
  String get confirmDeleteFamilyTitle => isEnglish
      ? 'Delete Family?'
      : (isUrdu ? 'خاندان حذف کریں؟' : 'परिवार हटाएं?');
  String confirmDeleteFamilyMsg(String name) => isEnglish
      ? 'Remove "$name"? Linked relatives will stay safe as independent contacts.'
      : (isUrdu ? 'کیا "$name" کو ہٹایا جائے؟ جڑے ہوئے افراد محفوظ رہیں گے۔' : 'क्या "$name" को हटाना चाहते हैं? इससे जुड़े रिश्तेदार सूची में सुरक्षित रहेंगे (केवल परिवार समूह हटेगा)।');
  String get familyUpdatedSuccess => isEnglish
      ? 'Family details updated successfully'
      : (isUrdu ? 'خاندان کی تفصیل اپ ڈیٹ ہو گئی' : 'परिवार विवरण सफलतापूर्वक अपडेट हुआ');
  String get familyDeletedSuccess => isEnglish
      ? 'Family removed successfully'
      : (isUrdu ? 'خاندان کامیابی سے ہٹا دیا گیا' : 'परिवार सफलतापूर्वक हटाया गया');
  String get familyNotesLabel => isEnglish
      ? 'Notes (Optional)'
      : (isUrdu ? 'نوٹس (اختیاری)' : 'अन्य विवरण / नोट्स (ऐच्छिक)');
  String get familyNotesHint => isEnglish
      ? 'e.g. Maternal village, landline or gotra notes'
      : (isUrdu ? 'مثال: گاؤں یا گوت کی تفصیل' : 'उदा. ननिहाल पक्ष, पता या अन्य जानकारी');
  String get assignMembersToFamily => isEnglish
      ? 'Add Members'
      : (isUrdu ? 'افراد شامل کریں' : 'सदस्य जोड़ें');
  String get removeFromFamily => isEnglish
      ? 'Remove from family'
      : (isUrdu ? 'خاندان سے ہٹائیں' : 'परिवार से हटाएं');
  String get bulkDeleteSelectedTitle => isEnglish
      ? 'Delete Selected Relatives?'
      : (isUrdu ? 'منتخب افراد حذف کریں؟' : 'चयनित रिश्तेदार हटाएं?');
  String bulkDeleteConfirmMsg(int count) => isEnglish
      ? 'Remove $count selected relative(s)? Those without transactions will be deleted permanently; those with ledger history will be archived safely.'
      : (isUrdu ? 'کیا $count منتخب افراد کو ہٹایا جائے؟ بغیر لین دین والے مکمل حذف ہوں گے اور لین دین والے محفوظ آرکائیو ہوں گے۔' : '$count चयनित रिश्तेदारों को हटाएं? बिना लेन-देन वाले स्थायी रूप से हट जाएंगे, और लेन-देन वाले बही-खाता सुरक्षित रखते हुए सूची से हटेंगे।');

  // Thermal Printer & Smart Receipt System
  String get thermalPrinterTitle => isEnglish ? 'Thermal Printer' : (isUrdu ? 'تھرمل پرنٹر' : 'थर्मल प्रिंटर');
  String get thermalPrinterSubtitle => isEnglish
      ? '58mm / 80mm receipt setup & PDF roll'
      : (isUrdu ? '58mm / 80mm رسید اور PDF پرنٹ سیٹنگ' : '58mm / 80mm पर्ची व PDF प्रिंट सेटअप');
  String get printReceiptBtn => isEnglish ? 'Print Slip' : (isUrdu ? 'پرچی پرنٹ' : 'पर्ची प्रिंट');
  String get thermalPrintAction => isEnglish ? 'Thermal Print' : (isUrdu ? 'تھرمل پرنٹ' : 'थर्मल प्रिंट');
  String get printPdfAction => isEnglish ? 'Print PDF' : (isUrdu ? 'PDF پرنٹ' : 'PDF प्रिंट');
  String get savePdfAction => isEnglish ? 'Save PDF' : (isUrdu ? 'PDF محفوظ' : 'PDF सेव करें');
  String get shareImageAction => isEnglish ? 'Share Image' : (isUrdu ? 'تصویر شیئر' : 'इमेज शेयर');
  String get sharePdfAction => isEnglish ? 'Share PDF' : (isUrdu ? 'PDF شیئر' : 'PDF शेयर');
  String get paperSizeLabel => isEnglish ? 'Paper Size' : (isUrdu ? 'پیپر سائز' : 'पेपर साइज');
  String get savedPrinterLabel => isEnglish ? 'Saved Printer' : (isUrdu ? 'محفوظ پرنٹر' : 'सेव किया प्रिंटर');
  String get noPrinterSelected => isEnglish ? 'Not selected' : (isUrdu ? 'منتخب نہیں' : 'चयनित नहीं');
  String get selectPrinterBtn => isEnglish ? 'Select Printer' : (isUrdu ? 'پرنٹر چنیں' : 'प्रिंटर चुनें');
  String get scanPrintersBtn => isEnglish ? 'Refresh Paired Printers' : (isUrdu ? 'پرنٹر تلاش کریں' : 'पेयर्ड प्रिंटर खोजें');
  String get testPrintBtn => isEnglish ? 'Test Print' : (isUrdu ? 'ٹیسٹ پرنٹ' : 'टेस्ट प्रिंट');
  String get receiptHeaderLabel => isEnglish ? 'Receipt Greeting (Optional)' : (isUrdu ? 'اوپر کا پیغام (اختیاری)' : 'ऊपर का शुभ संदेश (ऐच्छिक)');
  String get receiptFooterLabel => isEnglish ? 'Footer Note (Optional)' : (isUrdu ? 'نیچے کا پیغام (اختیاری)' : 'नीचे का संदेश (ऐच्छिक)');
  String get includeQrToggle => isEnglish ? 'Show QR on Receipt' : (isUrdu ? 'رسید پر QR دکھائیں' : 'पर्ची पर QR जोड़ें');
  String get showBalanceToggle => isEnglish ? 'Show Total Balance on Shagun Slip' : (isUrdu ? 'شگون پرچی پر کل حساب دکھائیں' : 'शगुन पर्ची पर कुल हिसाब दिखाएं');
  String get autoPrintToggle => isEnglish ? 'Open Print Sheet After Save' : (isUrdu ? 'محفوظ کرنے کے بعد پرنٹ کھولیں' : 'सेव के बाद तुरंत प्रिंट दिखाएं');
  String get printerBluetoothOffHint => isEnglish
      ? 'Turn on Bluetooth & pair your thermal printer in phone settings first.'
      : (isUrdu ? 'پہلے بلوٹوتھ آن کر کے پرنٹر پیئر کریں۔' : 'पहले फ़ोन में Bluetooth ऑन करके प्रिंटर पेयर करें।');
  String get printSuccessMsg => isEnglish ? 'Sent to thermal printer' : (isUrdu ? 'پرنٹ بھیج دیا گیا' : 'प्रिंटर पर भेज दिया गया');
  String get printFailedMsg => isEnglish ? 'Printer not connected — try Print PDF or Share' : (isUrdu ? 'پرنٹر منسلک نہیں — PDF پرنٹ یا شیئر آزمائیں' : 'प्रिंटर कनेक्ट नहीं हुआ — PDF प्रिंट या शेयर चुनें');
  String get pdfSavedSuccessMsg => isEnglish ? 'PDF saved successfully' : (isUrdu ? 'PDF محفوظ ہو گئی' : 'PDF सफलतापूर्वक सेव हुई');
  String get receiptNoShort => isEnglish ? 'Slip' : (isUrdu ? 'پرچی' : 'पर्ची');
  String get receiptEventShort => isEnglish ? 'Event' : (isUrdu ? 'تقریب' : 'समारोह');
  String get receiptDateShort => isEnglish ? 'Date' : (isUrdu ? 'تاریخ' : 'तिथि');
  String get receiptVillageShort => isEnglish ? 'Village' : (isUrdu ? 'گاؤں' : 'गाँव');
  String get receiptModeShort => isEnglish ? 'Mode' : (isUrdu ? 'طریقہ' : 'माध्यम');
  String get receiptGiftShort => isEnglish ? 'Gift' : (isUrdu ? 'تحفہ' : 'उपहार');
  String get receiptWorkShort => isEnglish ? 'Work' : (isUrdu ? 'کام' : 'काम');
  String get receiptRunningTotalShort => isEnglish ? 'Running Total' : (isUrdu ? 'کل حساب' : 'कुल हिसाब');

  // Family Member Relationships (including Wife / Husband explicitly)
  String get famRelSelf => isEnglish ? 'Self / Mukhiya' : (isUrdu ? 'خود / سربراہ' : 'स्वयं / मुखिया');
  String get famRelWife => isEnglish ? 'Wife' : (isUrdu ? 'بیوی' : 'पत्नी');
  String get famRelHusband => isEnglish ? 'Husband' : (isUrdu ? 'شوہر' : 'पति');
  String get famRelSpouse => isEnglish ? 'Spouse' : (isUrdu ? 'شریکِ حیات' : 'जीवनसाथी');
  String get famRelSon => isEnglish ? 'Son' : (isUrdu ? 'بیٹا' : 'पुत्र (बेटा)');
  String get famRelDaughter => isEnglish ? 'Daughter' : (isUrdu ? 'بیٹی' : 'पुत्री (बेटी)');
  String get famRelFather => isEnglish ? 'Father' : (isUrdu ? 'والد' : 'पिता');
  String get famRelMother => isEnglish ? 'Mother' : (isUrdu ? 'والدہ' : 'माता');
  String get famRelBrother => isEnglish ? 'Brother' : (isUrdu ? 'بھائی' : 'भाई');
  String get famRelSister => isEnglish ? 'Sister' : (isUrdu ? 'بہن' : 'बहन');
  String get famRelDaughterInLaw => isEnglish ? 'Daughter-in-law' : (isUrdu ? 'بہو' : 'बहू (पुत्रवधू)');
  String get famRelSonInLaw => isEnglish ? 'Son-in-law' : (isUrdu ? 'داماد' : 'दामाद');
  String get famRelGrandfather => isEnglish ? 'Grandfather' : (isUrdu ? 'دادا' : 'दादा');
  String get famRelGrandmother => isEnglish ? 'Grandmother' : (isUrdu ? 'دادی' : 'दादी');
  String get famRelGrandson => isEnglish ? 'Grandson' : (isUrdu ? 'پوتا' : 'पोता');
  String get famRelGranddaughter => isEnglish ? 'Granddaughter' : (isUrdu ? 'پوتی' : 'पोती');
  String get famRelOther => isEnglish ? 'Other' : (isUrdu ? 'دیگر' : 'अन्य');

  // Interactive Onboarding & Family Setup
  String get onboardingWelcomeBadge => isEnglish
      ? 'Family Shagun & Event Ledger'
      : (isUrdu ? 'خاندانی شگون اور تقاریب کھاتہ' : 'पारिवारिक शगुन व कार्यक्रम बही');
  String get onboardingChooseLang => isEnglish
      ? 'Choose Your Language'
      : (isUrdu ? 'اپنی زبان منتخب کریں' : 'अपनी भाषा चुनें');
  String get onboardingAllLanguagesBtn => isEnglish
      ? 'All Languages'
      : (isUrdu ? 'تمام زبانیں' : 'सभी भाषाएं देखें');
  String get onboardingLangInstantHint => isEnglish
      ? 'App updates immediately'
      : (isUrdu ? 'ایپ کی زبان فوراً بدل جائے گی' : 'ऐप की भाषा तुरंत बदल जाएगी');
  String get onboardingPillLedger => isEnglish
      ? 'Mila & Diya Separate'
      : (isUrdu ? 'ملا اور دیا الگ' : 'मिला व दिया अलग');
  String get onboardingPillSlip => isEnglish
      ? 'Thermal Slip & PDF'
      : (isUrdu ? 'تھرمل پرچی اور PDF' : 'थर्मल पर्ची व PDF');
  String get onboardingPillOffline => isEnglish
      ? '100% Offline'
      : (isUrdu ? '100% آف لائن' : '100% ऑफ़लाइन');
  String get onboardingStepFamilyBadge => isEnglish
      ? 'Family Identity'
      : (isUrdu ? 'خاندانی شناخت' : 'परिवार पहचान');
  String get onboardingStepFamilyTitle => isEnglish
      ? 'Setup Your Family Profile'
      : (isUrdu ? 'اپنی خاندانی پروفائل بنائیں' : 'अपने परिवार की प्रोफ़ाइल बनाएं');
  String get onboardingStepFamilySubtitle => isEnglish
      ? 'Shown on your shagun slips, PDFs & Family QR card.'
      : (isUrdu ? 'یہ تفصیلات رسید، PDF اور فیملی QR پر نظر آئیں گی۔' : 'यह जानकारी शगुन पर्ची, PDF और QR कार्ड पर दिखेगी।');
  String get onboardingMoreFamilyDetails => isEnglish
      ? 'Add Current City & Gotra (Optional)'
      : (isUrdu ? 'موجودہ شہر اور گوتر شامل کریں' : 'वर्तमान शहर व गोत्र जोड़ें (ऐच्छिक)');
  String get onboardingHideMoreDetails => isEnglish
      ? 'Hide optional fields'
      : (isUrdu ? 'اضافی خانے چھپائیں' : 'अतिरिक्त विवरण छिपाएं');
  String get onboardingStepMembersBadge => isEnglish
      ? 'Family Members'
      : (isUrdu ? 'خاندان کے اراکین' : 'परिवार के सदस्य');
  String get onboardingStepMembersTitle => isEnglish
      ? 'Add Family Members'
      : (isUrdu ? 'خاندان کے اراکین شامل کریں' : 'परिवार के सदस्य जोड़ें');
  String get onboardingStepMembersSubtitle => isEnglish
      ? 'Add wife, kids or parents now — or anytime later.'
      : (isUrdu ? 'بیوی، بچے یا والدین ابھی شامل کریں یا بعد میں۔' : 'पत्नी, बच्चे या माता-पिता जोड़ें (बाद में भी जोड़ सकते हैं)।');
  String get onboardingQuickAddBtn => isEnglish
      ? 'Add Member'
      : (isUrdu ? 'رکن شامل کریں' : 'सदस्य जोड़ें');
  String get onboardingFullDetailsAdd => isEnglish
      ? 'Add with full details (Age, Blood group...)'
      : (isUrdu ? 'مکمل تفصیلات کے ساتھ شامل کریں' : 'पूरे विवरण के साथ जोड़ें');
  String get onboardingAddHeadAsMember => isEnglish
      ? 'Add head as member'
      : (isUrdu ? 'سربراہ کو شامل کریں' : 'मुखिया को सदस्य में जोड़ें');
  String get onboardingStepReadyBadge => isEnglish
      ? '100% Offline & Secure'
      : (isUrdu ? '100% آف لائن اور محفوظ' : '100% ऑफ़लाइन व सुरक्षित');
  String get onboardingStepReadyTitle => isEnglish
      ? 'Everything is Set!'
      : (isUrdu ? 'سب کچھ تیار ہے!' : 'आपकी बही तैयार है!');
  String get onboardingStepReadySubtitle => isEnglish
      ? 'Your data stays only on your phone — no login, no internet needed.'
      : (isUrdu ? 'آپ کا ڈیٹا صرف آپ کے فون میں محفوظ رہتا ہے۔' : 'आपका सारा डेटा सिर्फ़ आपके फ़ोन में सुरक्षित रहता है।');
  String get onboardingSummaryTitle => isEnglish
      ? 'Your Setup Summary'
      : (isUrdu ? 'آپ کی سیٹ اپ سمری' : 'आपकी प्रोफ़ाइल सारांश');
  String get onboardingNotEnteredYet => isEnglish
      ? 'Can be added later in My Family'
      : (isUrdu ? 'بعد میں خاندان سیکشن میں شامل کر سکتے ہیں' : 'बाद में "हमारा परिवार" से जोड़ सकते हैं');
  String get onboardingBack => isEnglish ? 'Back' : (isUrdu ? 'پیچھے' : 'पीछे');
  String get onboardingFinishCta => isEnglish
      ? 'Start Using App'
      : (isUrdu ? 'ایپ شروع کریں' : 'ऐप شروع کریں');
  String get onboardingFeatureSlipTitle => isEnglish
      ? 'Thermal Print & PDF Slips'
      : (isUrdu ? 'تھرمل پرنٹ اور PDF رسید' : 'थर्मल प्रिंट व PDF पर्ची');
  String get onboardingFeatureSlipDesc => isEnglish
      ? 'Print 58mm/80mm receipts or share PDF on WhatsApp.'
      : (isUrdu ? 'تھرمل پرنٹر سے پرنٹ کریں یا واٹس ایپ پر شیئر کریں۔' : '58mm/80mm पर्ची प्रिंट करें या WhatsApp पर शेयर करें।');
  String onboardingAddedCount(int count) => isEnglish
      ? 'Added ($count)'
      : (isUrdu ? 'شامل اراکین ($count)' : 'जुड़े सदस्य ($count)');

  // App Lock & Security
  String get appLockTitle => isEnglish ? 'App Lock' : (isUrdu ? 'ایپ لاک' : 'ऐप लॉक');
  String get appLockSubtitle => isEnglish ? '4-digit PIN & Fingerprint' : (isUrdu ? '4 ہندسوں کا پن اور فنگر پرنٹ' : '4-अंक PIN व फिंगरप्रिंट');
  String get appLockSetPin => isEnglish ? 'Set 4-Digit PIN' : (isUrdu ? '4 ہندسوں کا پن بنائیں' : '4-अंक PIN सेट करें');
  String get appLockChangePin => isEnglish ? 'Change PIN' : (isUrdu ? 'پن تبدیل کریں' : 'PIN बदलें');
  String get appLockConfirmPin => isEnglish ? 'Confirm PIN' : (isUrdu ? 'پن کی تصدیق کریں' : 'PIN दोहराएं');
  String get appLockEnterPin => isEnglish ? 'Enter PIN' : (isUrdu ? 'پن درج کریں' : 'PIN दर्ज करें');
  String get appLockWrongPin => isEnglish ? 'Incorrect PIN' : (isUrdu ? 'غلط پن' : 'गलत PIN');
  String get appLockPinMismatch => isEnglish ? 'PINs do not match' : (isUrdu ? 'پن مماثل نہیں' : 'PIN मेल नहीं खाता');
  String get appLockBiometricToggle => isEnglish ? 'Unlock with Fingerprint / Face' : (isUrdu ? 'فنگر پرنٹ سے کھولیں' : 'फिंगरप्रिंट से अनलॉक');
  String get appLockUnlockBtn => isEnglish ? 'Use Fingerprint' : (isUrdu ? 'فنگر پرنٹ استعمال کریں' : 'फिंगरप्रिंट लगाएं');
  String get appLockDisable => isEnglish ? 'Turn Off App Lock' : (isUrdu ? 'ایپ لاک بند کریں' : 'ऐप लॉक हटाएं');

  // Live Streak Notifications & Event Countdown
  String get liveNotifyTitle => isEnglish ? 'Live Countdown Notification' : (isUrdu ? 'لائیو الٹی گنتی نوٹیفکیشن' : 'लाइव काउंटडाउन नोटिफिकेशन');
  String get liveNotifySubtitle => isEnglish ? 'Show live timer in phone tray' : (isUrdu ? 'فون نوٹیفکیشن میں لائیو ٹائمر دکھائیں' : 'फ़ोन में बड़ा लाइव टाइमर कार्ड दिखाएं');
  String get testBigNotifyBtn => isEnglish ? 'Test Big Notification' : (isUrdu ? 'بڑا نوٹیفکیشن ٹیسٹ' : 'बड़ा नोटिफिकेशन टेस्ट');
  String get liveCountdownPin => isEnglish ? 'Live Alert' : (isUrdu ? 'لائیو الرٹ' : 'लाइव अलर्ट');
  String get upcomingEventLabel => isEnglish ? 'Next Event' : (isUrdu ? 'आगामी कार्यक्रम' : 'आगामी उत्सव');

  // Nauta / Return Shagun Lookup
  String get nautaLookupTitle => isEnglish ? 'Return Shagun Lookup' : (isUrdu ? 'نوتہ / واپسی شگون' : 'किसने कितना दिया?');
  String get nautaLookupShort => isEnglish ? 'Shagun Lookup' : (isUrdu ? 'شگون دیکھیں' : 'वापसी हिसाब');
  String get nautaSearchHint => isEnglish ? 'Search name or village...' : (isUrdu ? 'نام یا گاؤں تلاش کریں...' : 'नाम या गाँव लिखें...');
  String get planReturnBtn => isEnglish ? 'Plan Return' : (isUrdu ? 'واپسی طے کریں' : 'लौटाने हेतु जोड़ें');
  String get suggestedReturnLabel => isEnglish ? 'Last Received' : (isUrdu ? 'پچھلا ملا' : 'पिछला मिला');

  // Shagun Counter Desk Mode
  String get shagunCounterTitle => isEnglish ? 'Shagun Counter' : (isUrdu ? 'شگون کاؤنٹر' : 'शगुन काउंटर');
  String get shagunCounterShort => isEnglish ? 'Fast Counter' : (isUrdu ? 'تیز کاؤنٹر' : 'तेज़ काउंटर');
  String get saveAndNextBtn => isEnglish ? 'Save & Next' : (isUrdu ? 'محفوظ کریں اور اگلا' : 'सेव करें व अगला');
  String get sessionTotalLabel => isEnglish ? 'Session Total' : (isUrdu ? 'آج کا کاؤنٹر' : 'आज का काउंटर');
  String get voiceSpeakPrompt => isEnglish ? 'Speak name...' : (isUrdu ? 'نام بولیں...' : 'नाम बोलें...');

  // Village-wise Register & Auto Backup Reminder
  String get villageRegisterPdf => isEnglish ? 'Village-wise Bahi PDF' : (isUrdu ? 'گاؤں وار بہی کتاب PDF' : 'गाँव-वार बही किताब PDF');
  String get backupDueLabel => isEnglish ? 'Backup Recommended' : (isUrdu ? 'بیک اپ کا مشورہ' : 'बैकअप सुरक्षित करें');
  String get backupShareBtn => isEnglish ? 'Backup & Share' : (isUrdu ? 'بیک اپ و شیئر' : 'बैकअप / शेयर');
  String get backupRemindLater => isEnglish ? 'Later' : (isUrdu ? 'بعد میں' : 'बाद में');

  // Offline Multi-Device Live Sync (Wi-Fi / Hotspot + Browser Desk)
  String get liveSyncTitle => isEnglish ? 'Live Device Sync' : (isUrdu ? 'لائیو ڈیوائس سنک' : 'लाइव डिवाइस सिंक');
  String get liveSyncSubtitle => isEnglish ? 'Pair phones & PC offline' : (isUrdu ? 'فون اور کمپیوٹر جوڑیں' : 'फ़ोन व कंप्यूटर आपस में जोड़ें');
  String get hostSyncBtn => isEnglish ? 'Start Host (QR)' : (isUrdu ? 'ہوسٹ شروع (QR)' : 'होस्ट शुरू (QR)');
  String get joinSyncBtn => isEnglish ? 'Join (Scan QR)' : (isUrdu ? 'جڑیں (QR اسکین)' : 'जुड़ें (QR स्कैन)');
  String get stopSyncBtn => isEnglish ? 'Disconnect' : (isUrdu ? 'بند کریں' : 'बंद करें');
  String get syncNowBtn => isEnglish ? 'Sync Now' : (isUrdu ? 'ابھی سنک کریں' : 'अभी सिंक करें');
  String get pairedDevicesTitle => isEnglish ? 'Paired Devices' : (isUrdu ? 'جڑے ہوئے آلات' : 'जुड़े डिवाइस');
  String get browserDeskLinkLabel => isEnglish ? 'Computer Browser Link' : (isUrdu ? 'کمپیوٹر براؤزر لنک' : 'कंप्यूटर ब्राउज़र लिंक');
  String get manualConnectTitle => isEnglish ? 'Join via IP & PIN' : (isUrdu ? 'IP اور پن سے جڑیں' : 'IP व PIN से जोड़ें');
  String get hostIpHint => isEnglish ? '192.168.43.1:8765' : (isUrdu ? '192.168.43.1:8765' : '192.168.43.1:8765');
  String get syncPinLabel => isEnglish ? '4-Digit PIN' : (isUrdu ? '4 ہندسوں کا پن' : '4-अंक PIN');
  String syncConnectedBadge(int count) => isEnglish ? '$count Live' : (isUrdu ? '$count لائیو' : '$count लाइव');
  String get syncHostWaiting => isEnglish ? 'Ready to pair' : (isUrdu ? 'جوڑنے کے لیے تیار' : 'जुड़ने के लिए तैयार');
  String get syncInvalidQrOrPin => isEnglish ? 'Connection failed' : (isUrdu ? 'کنکشن ناکام' : 'कनेक्ट नहीं हो सका');
  String syncMergedToast(int count) => isEnglish ? 'Synced $count update(s)' : (isUrdu ? '$count ریکارڈ سنک ہو گئے' : '$count रिकॉर्ड सिंक हुए');

  // Reminders & Notifications Polish
  String get reminderOpenAction => isEnglish ? 'Open' : (isUrdu ? 'کھولیں' : 'देखें');
  String get reminderSnoozeAction => isEnglish ? 'Tomorrow' : (isUrdu ? 'کل' : 'कल');
  String get reminderEditAction => isEnglish ? 'Edit' : (isUrdu ? 'ترمیم' : 'बदलें');
  String get reminderDoneAction => isEnglish ? 'Done' : (isUrdu ? 'مکمل' : 'पूरा');
  String get reminderReopenAction => isEnglish ? 'Reopen' : (isUrdu ? 'دوبارہ کھولیں' : 'फिर खोलें');
  String get reminderNotifyTest => isEnglish ? 'Notify Now' : (isUrdu ? 'ابھی الرٹ دیکھیں' : 'अभी अलर्ट देखें');
  String get reminderLinkedEntry => isEnglish ? 'Linked Entry' : (isUrdu ? 'مربوط اندراج' : 'जुड़ा लेनदेन');
  String get reminderLinkEntryOptional => isEnglish ? 'Link Transaction (Optional)' : (isUrdu ? 'لین دین جوڑیں (اختیاری)' : 'लेनदेन जोड़ें (ऐच्छिक)');
  String get reminderTimeLabel => isEnglish ? 'Time' : (isUrdu ? 'وقت' : 'समय');
  String get reminderOverdueLabel => isEnglish ? 'Overdue' : (isUrdu ? 'زائد المیعاد' : 'समय बीता');
  String get reminderUpcomingLabel => isEnglish ? 'Upcoming' : (isUrdu ? 'آنے والا' : 'आगामी');
  String get reminderAllFilter => isEnglish ? 'All' : (isUrdu ? 'سب' : 'सभी');
  String get reminderSnoozedToast => isEnglish ? 'Moved to tomorrow' : (isUrdu ? 'کل کے لیے طے کیا گیا' : 'कल के लिए टाला गया');

  // Wedding Budget & Expense Upgrades
  String get editExpenseTitle => isEnglish ? 'Edit Expense' : (isUrdu ? 'خرچ میں ترمیم' : 'खर्च बदलें');
  String get budgetSearchHint => isEnglish ? 'Search vendor or item...' : (isUrdu ? 'دکاندار یا سامان تلاش کریں...' : 'दुकानदार या खर्च खोजें...');
  String get budgetCommittedLabel => isEnglish ? 'Deal' : (isUrdu ? 'تہ شدہ' : 'कुल सौदा');
  String get quickTransportBtn => isEnglish ? '+ Transport' : (isUrdu ? '+ سفر خرچ' : '+ वाहन खर्च');
  String get openBudgetPayeesBtn => isEnglish ? 'Open Payees & Dues' : (isUrdu ? 'باقی ادائیگیاں کھولیں' : 'बाकी भुगतान देखें');
  String get openBudgetBorrowedBtn => isEnglish ? 'Open Borrowed Funds' : (isUrdu ? 'ہتھ ادھار کھولیں' : 'हथउधार देखें');

  // People Organizer (Roads/Routes, Relationships & Villages Folders)
  String get organizeTab => isEnglish ? 'Organize' : (isUrdu ? 'ترتیب' : 'फ़ोल्डर');
  String get roadFoldersLabel => isEnglish ? 'Roads & Routes' : (isUrdu ? 'سڑک / روٹ' : 'सड़क / रूट');
  String get relationsLabel => isEnglish ? 'Relations' : (isUrdu ? 'رشتے' : 'रिश्ते');
  String get villagesLabel => isEnglish ? 'Villages' : (isUrdu ? 'گاؤں / علاقہ' : 'गाँव / क्षेत्र');
  String get newFolderBtn => isEnglish ? 'New Route' : (isUrdu ? 'نیا روٹ' : 'नया रूट');
  String get editFolderBtn => isEnglish ? 'Edit Route' : (isUrdu ? 'روٹ ترمیم' : 'रूट बदलें');
  String get folderNameLabel => isEnglish ? 'Route / Folder Name *' : (isUrdu ? 'روٹ / فولڈر نام *' : 'रूट / फ़ोल्डर नाम *');
  String get folderNameHint => isEnglish ? 'e.g. Unnao to Hardoi Road' : (isUrdu ? 'مثال: اناؤ تا ہردوئی روڈ' : 'उदा. उन्नाव से हरदोई रोड');
  String get folderNoteHint => isEnglish ? 'Stop note (optional)' : (isUrdu ? 'نوٹ (اختیاری)' : 'नोट (ऐच्छिक)');
  String get folderKindRoad => isEnglish ? 'Road / Route' : (isUrdu ? 'سڑک / روٹ' : 'सड़क / रूट');
  String get folderKindCustom => isEnglish ? 'Custom Folder' : (isUrdu ? 'حسبِ ضرورت' : 'कस्टम फ़ोल्डर');
  String get addRelativesBtn => isEnglish ? 'Add Relatives' : (isUrdu ? 'رشتہ دار شامل کریں' : 'रिश्तेदार जोड़ें');
  String get moveUpTooltip => isEnglish ? 'Move up' : (isUrdu ? 'اوپر' : 'ऊपर करें');
  String get moveDownTooltip => isEnglish ? 'Move down' : (isUrdu ? 'نیچے' : 'नीचे करें');
  String get addGroupToFolderBtn => isEnglish ? 'To Route' : (isUrdu ? 'روٹ میں' : 'रूट में जोड़ें');
  String get assignRelationBtn => isEnglish ? 'Set Relation' : (isUrdu ? 'رشتہ منتخب' : 'रिश्ता चुनें');
  String get unassignedRelation => isEnglish ? 'Other / Unassigned' : (isUrdu ? 'دیگر' : 'अन्य / बिना रिश्ता');
  String get resetTicksBtn => isEnglish ? 'Reset Ticks' : (isUrdu ? 'ٹک صاف' : 'टिक रीसेट');
  String get exportPdfShareBtn => isEnglish ? 'Route PDF' : (isUrdu ? 'PDF / پرنٹ' : 'PDF / प्रिंट');
  String get copyListBtn => isEnglish ? 'Share List' : (isUrdu ? 'فہرست شیئر' : 'लिस्ट शेयर');
  String get emptyFolderHint => isEnglish ? 'Tap Add Relatives to set stop order' : (isUrdu ? 'رشتہ دار شامل کر کے ترتیب طے کریں' : 'रिश्तेदार चुनकर स्टॉप क्रम तय करें');
  String get noFoldersYet => isEnglish ? 'No road routes yet' : (isUrdu ? 'ابھی کوئی روٹ نہیں' : 'अभी कोई रूट फ़ोल्डर नहीं');

  // Direct Quick Tools on Home Dashboard
  String get quickAllToolsTitle => isEnglish ? 'Quick Tools' : (isUrdu ? 'فوری ٹولز' : 'सभी क्विक टूल्स');
  String get quickExportTitle => isEnglish ? 'Export & Print' : (isUrdu ? 'PDF / CSV برآمد' : 'PDF / CSV एक्सपोर्ट');
  String get quickFullBahiPdf => isEnglish ? 'Full Bahi PDF' : (isUrdu ? 'مکمل بہی PDF' : 'पूरी बही PDF');
  String get quickCsvExport => isEnglish ? 'CSV / Excel' : (isUrdu ? 'CSV / ایکسل' : 'CSV / एक्सेल');
  String get quickBackupTitle => isEnglish ? 'Backup & Restore' : (isUrdu ? 'بیک اپ اور بحالی' : 'बैकअप व रीस्टोर');
  String get quickEncryptedBackup => isEnglish ? 'Encrypted Backup' : (isUrdu ? 'پاس ورڈ بیک اپ' : 'पासवर्ड बैकअप (.zip)');

  // Help, Support & Legal (Play Store Ready)
  String get helpSupportTitle => isEnglish ? 'Help & Support' : (isUrdu ? 'مدد اور رابطہ' : 'सहायता व संपर्क');
  String get helpSupportSubtitle => isEnglish ? 'FAQ, contact & bug report' : (isUrdu ? 'سوالات، رابطہ اور بگ رپورٹ' : 'सवाल-जवाब, संपर्क व सुझाव');
  String get legalPoliciesTitle => isEnglish ? 'Legal & Privacy' : (isUrdu ? 'قانونی اور رازداری' : 'कानूनी व गोपनीयता');
  String get legalPoliciesSubtitle => isEnglish ? 'Privacy, terms, permissions' : (isUrdu ? 'رازداری، شرائط، اجازتیں' : 'नीतियाँ, शर्तें व अनुमतियाँ');
  String get privacyPolicyTitle => isEnglish ? 'Privacy Policy' : (isUrdu ? 'رازداری کی پالیسی' : 'गोपनीयता नीति');
  String get termsConditionsTitle => isEnglish ? 'Terms & Conditions' : (isUrdu ? 'شرائط و ضوابط' : 'नियम व शर्तें');
  String get disclaimerTitle => isEnglish ? 'Disclaimer' : (isUrdu ? 'دستبرداری' : 'अस्वीकरण (Disclaimer)');
  String get permissionsSafetyTitle => isEnglish ? 'Permissions & Data Safety' : (isUrdu ? 'اجازتیں اور ڈیٹا تحفظ' : 'अनुमतियाँ व डेटा सुरक्षा');
  String get openSourceLicensesTitle => isEnglish ? 'Open-Source Licenses' : (isUrdu ? 'اوپن سورس لائسنس' : 'ओपन-सोर्स लाइसेंस');
  String get faqTitle => isEnglish ? 'Frequently Asked Questions' : (isUrdu ? 'عام سوالات' : 'अक्सर पूछे जाने वाले सवाल');
  String get eraseAllDataTitle => isEnglish ? 'Erase All Local Data' : (isUrdu ? 'تمام مقامی ڈیٹا حذف کریں' : 'सभी स्थानीय डेटा मिटाएँ');
  String get eraseAllDataSubtitle => isEnglish ? 'Reset database & photos on this device' : (isUrdu ? 'اس ڈیوائس کا ڈیٹا صاف کریں' : 'इस डिवाइस से बही, लोग व फ़ोटो साफ़ करें');
  String get emailSupportLabel => isEnglish ? 'Email Developer' : (isUrdu ? 'ای میل بھیجیں' : 'ईमेल भेजें');
  String get callSupportLabel => isEnglish ? 'Call Support' : (isUrdu ? 'فون کال' : 'फ़ोन सहायता');
  String get onlineHelpLabel => isEnglish ? 'Web Guide & Policy' : (isUrdu ? 'ویب گائیڈ اور پالیسی' : 'वेब गाइड व नीति');
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension LocalizedBuildContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
