// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get commonTryAgain => 'फिर से कोशिश करें';

  @override
  String get commonClose => 'बंद करें';

  @override
  String get commonUndo => 'वापस लें';

  @override
  String get commonToday => 'आज';

  @override
  String get commonKeepEditing => 'बदलाव जारी रखें';

  @override
  String get commonListSeparator => ', ';

  @override
  String get homeRowsLabel => 'आज के ख़र्च, प्लेटफ़ॉर्म के क्रम में';

  @override
  String get homeNothingYet => 'आज अभी तक कुछ ख़र्च नहीं हुआ।';

  @override
  String get homeInAll => 'कुल';

  @override
  String homeRowSemantics(String title, String time, String amount) {
    return '$title, $time, $amount. खोलें';
  }

  @override
  String homeEarlierTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'आज पहले के $count ख़र्च',
    );
    return '$_temp0';
  }

  @override
  String homeEarlierFrom(String time) {
    return '$time से';
  }

  @override
  String homeEarlierSemantics(int count, String sum) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'आज पहले के $count ख़र्च, कुल $sum. सूची खोलें',
    );
    return '$_temp0';
  }

  @override
  String homeEarlierSheetTitle(int count, String sum) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'आज पहले के $count ख़र्च, कुल $sum',
    );
    return '$_temp0';
  }

  @override
  String get homeNoticeText => 'बिल लोड नहीं हो सके।';

  @override
  String get homeBillsMissingHere =>
      'बिल लोड नहीं हो सके, इसलिए सिर्फ़ बाद में चुकाने वाले खाते दिख रहे हैं।';

  @override
  String get homeNotLinkedTitle => 'बिल जुड़े नहीं हैं';

  @override
  String get homeNoticeAlert =>
      'बिल लोड नहीं हो सके, इसलिए वे शामिल नहीं हैं। आज की रक़म ज़्यादा हो सकती है।';

  @override
  String get homeHowWorkedOut => 'यह कैसे निकाला गया';

  @override
  String get homeUnavailable => 'उपलब्ध नहीं';

  @override
  String get homeSameAsYesterday => 'कल जितना ही।';

  @override
  String homeUpFromYesterday(String amount) {
    return 'कल से $amount ज़्यादा।';
  }

  @override
  String homeDownFromYesterday(String amount) {
    return 'कल से $amount कम।';
  }

  @override
  String homeClosedUnder(String day, String amount) {
    return '$day $amount कम पर बंद हुआ।';
  }

  @override
  String homeClosedOver(String day, String amount) {
    return '$day $amount ज़्यादा पर बंद हुआ।';
  }

  @override
  String get homeComingUpTitle => 'आगे आने वाले';

  @override
  String get homeSetAside => 'अलग रखा गया';

  @override
  String get homeSettleUpWord => 'चुकता करें';

  @override
  String get homeOwed => 'बकाया';

  @override
  String get homeAnyTime => 'बाद में चुकाएँ, कभी भी';

  @override
  String get homeTabOverdueSub =>
      'चुकता करने का दिन निकल गया। पहले ही गिना जा चुका है: ख़रीदारी के समय ही रक़म आपके बजट से निकल गई थी';

  @override
  String get homeNotSetAside => 'अलग नहीं रखा गया';

  @override
  String get homeOverdue => 'देर हो चुकी';

  @override
  String get homeDueToday => 'आज देना है';

  @override
  String get homeOpenBill => 'बिल खोलें';

  @override
  String get homeOpenTab => 'खाता खोलें';

  @override
  String get homeOverdueSub =>
      'देर हो चुकी। अब भी अलग रखा है, इसलिए आज की रक़म में इसका ध्यान रखा गया है';

  @override
  String get homeDueTodaySub =>
      'आज देना है। अलग रखा है, इसलिए आज की रक़म में इसका ध्यान रखा गया है';

  @override
  String homeComingUpCount(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$date तक $count',
    );
    return '$_temp0';
  }

  @override
  String homeNothingDue(String date) {
    return '$date तक कुछ देना नहीं है।';
  }

  @override
  String homeSpentAmount(String amount) {
    return '$amount ख़र्च हुए';
  }

  @override
  String get homeSpentTodayTitle => 'आज का ख़र्च';

  @override
  String get homeNothingYetShort => 'अभी कुछ नहीं';

  @override
  String homeInDays(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$date, $count दिन में',
    );
    return '$_temp0';
  }

  @override
  String homeTomorrowOn(String date) {
    return '$date, कल';
  }

  @override
  String homeDaysAgo(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$date, $count दिन पहले',
    );
    return '$_temp0';
  }

  @override
  String homeOpenDetails(String state) {
    return '$state. विवरण खोलें';
  }

  @override
  String get homeRecordAgainTitle => 'फिर से दर्ज करें';

  @override
  String homeRecordAgainFailed(String title) {
    return '$title दर्ज नहीं हो सका। फिर से कोशिश करें।';
  }

  @override
  String homeRecordedSpoken(int count) {
    return 'दर्ज हो गया। आज $count';
  }

  @override
  String homeRecordedToday(int count) {
    return 'आज $count';
  }

  @override
  String homeRecordAgainSemantics(String title, String amount) {
    return '$title, $amount, अभी दर्ज करें';
  }

  @override
  String homeRecordAgainSemanticsTab(String title, String amount, String tab) {
    return '$title, $amount, $tab खाते पर, अभी दर्ज करें';
  }

  @override
  String homeAlreadyRecorded(int count) {
    return 'आज पहले ही $count बार दर्ज हुआ';
  }

  @override
  String get homeTomorrowAbout => 'कल और उसके बाद हर दिन, लगभग';

  @override
  String get homeTomorrowIfNothingMore => 'अगर आज और कुछ ख़र्च न हो';

  @override
  String homeTomorrowWithMore(String step) {
    return 'आज $step ज़्यादा ख़र्च करने पर';
  }

  @override
  String homeBudgetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बजट',
    );
    return '$_temp0';
  }

  @override
  String homeTitleBarSemantics(String name) {
    return '$name बजट। बजट बदलें';
  }

  @override
  String homeTitleBarSemanticsMany(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name बजट, $count में से एक। बजट बदलें',
    );
    return '$_temp0';
  }

  @override
  String homeMoreBy(int count, String date, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$date तक $count और: $names',
    );
    return '$_temp0';
  }

  @override
  String get homeEditExpense => 'ख़र्च बदलें';

  @override
  String get homePaidNow => 'अभी चुकाया';

  @override
  String get homePaidNowSub => 'आज के ख़र्च का हिस्सा';

  @override
  String get homeOnTabSub =>
      'पहले ही गिना जा चुका है: ख़रीदते समय यह आज की रक़म से निकल गया था';

  @override
  String get homeBillSub =>
      'आने वाला बिल। अलग रखा है, इसलिए आज की रक़म में इसका ध्यान रखा गया है';

  @override
  String get homeTabSub =>
      'पहले ही गिना जा चुका है: ख़रीदारी के समय ही रक़म आपके बजट से निकल गई थी';

  @override
  String get homeNotLinkedSub =>
      'किसी बजट से नहीं जुड़ा, इसलिए अलग नहीं रखा गया। इसे चुकाने पर रक़म उस दिन के ख़र्च से जाएगी';

  @override
  String get homeLinkBills => 'बिल जोड़ें';

  @override
  String homeLinkBill(String bill, String budget) {
    return '$bill को $budget से जोड़ें';
  }

  @override
  String homeLinkEffectStays(String amount) {
    return 'जोड़ने से यह अलग रखा जाएगा। आज की रक़म $amount ही रहेगी।';
  }

  @override
  String homeLinkEffectMoves(String before, String after) {
    return 'जोड़ने से यह अलग रखा जाएगा। आज की रक़म $before → $after।';
  }

  @override
  String homeLinkEffectSpoken(String before, String after) {
    return 'जोड़ने से यह अलग रखा जाएगा। आज की रक़म $before से $after हो जाएगी।';
  }

  @override
  String homeBillLinked(String bill, String amount, String budget) {
    return '$bill $amount $budget से जुड़ गया';
  }

  @override
  String homeBillUnlinked(String bill) {
    return '$bill अलग कर दिया गया';
  }

  @override
  String get homeLinkFailed => 'बिल जोड़ा नहीं जा सका। फिर से कोशिश करें।';

  @override
  String homeExpenseWhen(String time) {
    return 'आज, $time';
  }

  @override
  String homeOnTab(String tab) {
    return 'बाद में चुकाएँ, $tab';
  }

  @override
  String homeSettleUp(String tab) {
    return '$tab चुकता करें';
  }

  @override
  String homeMarkPaid(String amount) {
    return '$amount चुकाया मानें';
  }

  @override
  String get homePaid => 'चुकाया';

  @override
  String get homeChangeAmountOrDate => 'रक़म या तारीख़ बदलें';

  @override
  String get homeChangeAmount => 'रक़म बदलें';

  @override
  String get homeNotLinkedOverdueSub =>
      'देर हो चुकी। किसी बजट से नहीं जुड़ा, इसलिए अलग नहीं रखा गया। इसे चुकाने पर रक़म उस दिन के ख़र्च से जाएगी';

  @override
  String get homePaidOn => 'चुकाने की तारीख़';

  @override
  String homePaidOnDueDay(String date) {
    return '$date, देय दिन';
  }

  @override
  String get homePaidToday => 'आज चुकाया';

  @override
  String homePaidOnDate(String date) {
    return '$date को चुकाया';
  }

  @override
  String homeFromBudgetSetAside(String when, String budget) {
    return '$when, $budget से, जहाँ यह अलग रखा है।';
  }

  @override
  String homeTodayStays(String amount) {
    return 'आज की रक़म $amount ही रहेगी।';
  }

  @override
  String homeTodayBecomesWas(String amount, String was) {
    return 'आज की रक़म $amount हो जाएगी, पहले $was थी।';
  }

  @override
  String get homeDraftToday => 'आज चुकाने पर यह आज की रक़म से जाएगा।';

  @override
  String homeDatedEffect(int count, String date, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$date को चुकाने पर यह उस दिन का ख़र्च गिना जाएगा और बचे $count दिनों में बँटेगा: आज की रक़म $amount हो जाएगी।',
    );
    return '$_temp0';
  }

  @override
  String homePaidSub(String when, String amount, String budget) {
    return '$when, $budget से $amount';
  }

  @override
  String homeBillPaid(String title, String amount) {
    return '$title चुकाया, $amount।';
  }

  @override
  String homeBillPaidDated(String title, String amount, String date) {
    return '$title चुकाया, $amount, तारीख़ $date।';
  }

  @override
  String homeSettleEffect(String amount) {
    return 'आज पूरे $amount चुकाए जाएँगे। आज की रक़म नहीं बदलेगी।';
  }

  @override
  String get homeSettledSub => 'आज चुकता, कुछ बकाया नहीं';

  @override
  String get homeSettled => 'चुकता';

  @override
  String get homePayFailed => 'दर्ज नहीं हो सका। फिर से कोशिश करें।';

  @override
  String homeForecastFree(String margin, String date, String average) {
    return 'रोज़ औसतन $average ख़र्च करते रहें तो $date को लगभग $margin बचेंगे।';
  }

  @override
  String homeForecastShort(String margin, String date, String average) {
    return 'रोज़ औसतन $average ख़र्च करते रहें तो $date को लगभग $margin कम पड़ेंगे।';
  }

  @override
  String get homeWorkingNote =>
      'आज की रक़म आधी रात तक तय है। आज का ख़र्च \"आज बचे\" और कल की रक़म को बदलता है।';

  @override
  String get homeSpentSoFar => 'अब तक ख़र्च';

  @override
  String get homeLeftInBudget => 'इस बजट में बचे';

  @override
  String get homeBills => 'बिल';

  @override
  String get homeKeptAside => 'अलग रखा';

  @override
  String get homeSavingsGoal => 'बचत का लक्ष्य';

  @override
  String get homeFreeToSpend => 'ख़र्च के लिए खुला';

  @override
  String get homeFreeToSpendNoBills => 'ख़र्च के लिए खुला, बिल शामिल नहीं';

  @override
  String get homeSpentTodayBack =>
      'आज का ख़र्च (वापस जोड़ा, ताकि आज की रक़म तय रहे)';

  @override
  String get homeTodaysSafe => 'आज का सुरक्षित ख़र्च';

  @override
  String homeBudgetLine(String name) {
    return '$name बजट';
  }

  @override
  String homeBillLine(String title, String date) {
    return '$title, $date को देय';
  }

  @override
  String homeDaysDivisor(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन बचे, आज समेत',
    );
    return '$_temp0';
  }

  @override
  String homeDaysInPeriod(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन, पहले दिन से',
    );
    return '$_temp0';
  }

  @override
  String get homeFirstDaysSafe => 'पहले दिन का सुरक्षित ख़र्च';

  @override
  String homeDaysValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन',
    );
    return '$_temp0';
  }

  @override
  String get homeLoadFailedTitle => 'आज का पेज लोड नहीं हो सका';

  @override
  String get homeLoadFailedMessage =>
      'आपके बजट और ख़र्च अब भी इसी फ़ोन पर हैं। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get homeHideDetails => 'विवरण छिपाएँ';

  @override
  String get homeShowDetails => 'विवरण दिखाएँ';

  @override
  String homeSafeToday(String amount) {
    return 'आज $amount सुरक्षित';
  }

  @override
  String homeMakeActive(String name) {
    return '$name को चालू करें';
  }

  @override
  String get homeOpenBudget => 'बजट खोलें';

  @override
  String get todayUnavailableTitle => 'अभी हिसाब नहीं लग सकता';

  @override
  String get todayUnavailableTryingAgain => 'फिर से कोशिश हो रही है…';

  @override
  String get todayUnavailableWhy =>
      'इस बजट के आँकड़े पढ़े नहीं जा सके, इसलिए आज की कोई रक़म नहीं है। आप जो ख़र्च जोड़ेंगे, वे फिर भी सेव होंगे।';

  @override
  String todayUnavailableWhyNamed(String owner, String name) {
    return '$name के आँकड़े पढ़े नहीं जा सके, इसलिए आज की कोई रक़म नहीं है। आप जो ख़र्च जोड़ेंगे, वे फिर भी सेव होंगे।';
  }

  @override
  String todayUnavailableTriedAt(String time) {
    return '$time पर फिर कोशिश की। अब भी हिसाब नहीं लग सका।';
  }

  @override
  String get statusOnTrack => 'सही राह पर';

  @override
  String get statusSpendCarefully => 'सँभलकर ख़र्च करें';

  @override
  String get statusOverToday => 'आज की रक़म से ज़्यादा';

  @override
  String get statusAtRisk => 'जोखिम में';

  @override
  String get statusOvercommitted => 'ज़रूरत से ज़्यादा वादे';

  @override
  String get statusOverBudget => 'बजट से ज़्यादा';

  @override
  String get statusNotStarted => 'शुरू नहीं हुआ';

  @override
  String get statusEnded => 'ख़त्म';

  @override
  String get statusOverOnLastDay =>
      'आज अवधि का आख़िरी दिन है, इसलिए ज़्यादा ख़र्च को बाँटने के लिए आगे कोई दिन नहीं है।';

  @override
  String get lineToday => 'आज';

  @override
  String lineFixedLine(String symbol) {
    return '$symbol में आज का सुरक्षित ख़र्च, आधी रात तक तय';
  }

  @override
  String get lineLeftToday => 'आज के लिए बचे';

  @override
  String get lineOverToday => 'आज की रक़म से ज़्यादा';

  @override
  String get lineClosedLead => 'बंद हुआ,';

  @override
  String get lineClosedTail => 'कम पर';

  @override
  String get lineClosedOverTail => 'ज़्यादा पर';

  @override
  String lineThenDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'फिर $count दिन',
    );
    return '$_temp0';
  }

  @override
  String get lineLastDay => 'आख़िरी दिन';

  @override
  String get lineMarkDay => '1 निशान = 1 दिन';

  @override
  String get lineMarkWeek => '1 निशान = 1 हफ़्ता';

  @override
  String get lineBillsUnavailableTitle => 'बिल उपलब्ध नहीं';

  @override
  String get lineBillsUnavailableSub => 'रक़म ज़्यादा हो सकती है';

  @override
  String get lineAllOffTomorrow => 'पूरा कल की रक़म से कटेगा।';

  @override
  String lineAllOffTomorrowLeaving(String next) {
    return 'पूरा कल की रक़म से कटेगा, लगभग $next बचेंगे।';
  }

  @override
  String lineStripShared(int count, String each) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'अगले $count दिनों में बँटेगा: हर दिन लगभग $each कम।',
    );
    return '$_temp0';
  }

  @override
  String lineStripSharedTomorrow(int count, String each, String next) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'अगले $count दिनों में बँटेगा: हर दिन लगभग $each कम, कल लगभग $next।',
    );
    return '$_temp0';
  }

  @override
  String lineShareSentence(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ज़्यादा ख़र्च अगले $count दिनों में बँटेगा।',
    );
    return '$_temp0';
  }

  @override
  String lineShareSentenceTomorrow(int count, String next) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ज़्यादा ख़र्च अगले $count दिनों में बँटेगा, इसलिए कल लगभग $next।',
    );
    return '$_temp0';
  }

  @override
  String get lineStopEnd => 'अंत';

  @override
  String lineStopNotSetAside(String date) {
    return '$date, अलग नहीं रखा';
  }

  @override
  String lineStopTab(String owner, String name) {
    return '$name का खाता';
  }

  @override
  String lineSheetEnd(String date) {
    return '$date, अवधि का अंत';
  }

  @override
  String lineOfAmount(String amount) {
    return '$amount में से';
  }

  @override
  String get addNeedsBudgetTitle => 'ख़र्च किसी बजट में सेव होते हैं';

  @override
  String get addNeedsBudget =>
      'इसी से Monivo इन्हें आज के सुरक्षित ख़र्च से घटाता है। पहले आज वाले पेज पर एक बजट बनाएँ: आपके पास कितने पैसे हैं और अगली तनख़्वाह कब आएगी।';

  @override
  String get addSetUpOnToday => 'आज वाले पेज पर बनाएँ';

  @override
  String get addTitle => 'नया ख़र्च';

  @override
  String get addDescriptionLabel => 'विवरण';

  @override
  String get addOptional => '(वैकल्पिक)';

  @override
  String get addNoteLabel => 'यह किस पर था?';

  @override
  String get addClearDescription => 'विवरण मिटाएँ';

  @override
  String get addDescriptionCleared => 'विवरण मिटा दिया';

  @override
  String get addUsedBefore => 'पहले इस्तेमाल किए';

  @override
  String get addUsedBeforeEmpty =>
      'जो विवरण आप अक्सर लिखते हैं, वे यहाँ दिखेंगे।';

  @override
  String get addLoadingUsedBefore => 'पहले इस्तेमाल किए विवरण लोड हो रहे हैं';

  @override
  String addSuggestion(String text, String category) {
    return '$text, $category';
  }

  @override
  String addSuggestionsShown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'पहले इस्तेमाल किए $count, बॉक्स के नीचे',
    );
    return '$_temp0';
  }

  @override
  String addAsLastTime(String category) {
    return '$category, पिछली बार की तरह';
  }

  @override
  String addClearedWords(String category) {
    return '$category हटाया: शब्द बदल गए';
  }

  @override
  String addClearedWithDescription(String category) {
    return '$category विवरण के साथ हटाया';
  }

  @override
  String addUsually(String text, String category) {
    return '$text आमतौर पर $category होता है।';
  }

  @override
  String addSwitchTo(String category) {
    return '$category चुनें';
  }

  @override
  String addCharacterLimit(int max) {
    return 'यही $max अक्षरों की सीमा है';
  }

  @override
  String addCharactersLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count अक्षर बचे',
    );
    return '$_temp0';
  }

  @override
  String get addTapToChangeAmount => 'रक़म बदलने के लिए टैप करें';

  @override
  String get addCategories => 'श्रेणी, सबसे ज़्यादा इस्तेमाल वाली पहले';

  @override
  String get addMore => 'और';

  @override
  String get addAllCategories => 'सभी श्रेणियाँ';

  @override
  String get addPaid => 'चुकाया';

  @override
  String get addPaidNow => 'अभी';

  @override
  String get addPaidLater => 'बाद में चुकाएँ';

  @override
  String get addMoreDetails => 'और विवरण';

  @override
  String get addPreviewLabel => 'यह ख़र्च क्या बदलता है';

  @override
  String get addTomorrow => 'कल';

  @override
  String get addYesterday => 'बीता कल';

  @override
  String get addSpokenToday => 'आज';

  @override
  String get addSpokenYesterday => 'बीता कल';

  @override
  String addDateChipLabel(String day) {
    return 'तारीख़: $day। तारीख़ बदलें';
  }

  @override
  String get addAmountEmpty => 'रक़म, ख़ाली';

  @override
  String addAmountSpoken(String amount) {
    return 'रक़म $amount';
  }

  @override
  String addSave(String amount) {
    return '$amount जोड़ें';
  }

  @override
  String get addExpense => 'ख़र्च जोड़ें';

  @override
  String addWas(String amount) {
    return 'पहले $amount';
  }

  @override
  String addWasOver(String amount) {
    return 'पहले $amount ज़्यादा';
  }

  @override
  String addAbout(String amount) {
    return 'लगभग $amount';
  }

  @override
  String get addPastToday => 'आज की रक़म से आगे।';

  @override
  String get addThisExpense => 'यह ख़र्च';

  @override
  String get addBackUnder => 'फिर से आज की रक़म के भीतर।';

  @override
  String addSpokenWords(String figure, String words) {
    return '$figure $words।';
  }

  @override
  String addSpokenWordsWas(String figure, String words, String was) {
    return '$figure $words, $was।';
  }

  @override
  String addSpokenTomorrow(String amount) {
    return 'कल, लगभग $amount';
  }

  @override
  String addAdded(String amount) {
    return '$amount जोड़ा गया';
  }

  @override
  String addAddedTitled(String title, String amount) {
    return '$title $amount जोड़ा गया';
  }

  @override
  String get addThenLeftToday => '। आज के लिए बचे ';

  @override
  String addDeleted(String amount) {
    return '$amount हटाया गया';
  }

  @override
  String addDeletedTitled(String title, String amount) {
    return '$title $amount हटाया गया';
  }

  @override
  String addDeletedTwo(String first, String second) {
    return '$first और $second हटाए गए';
  }

  @override
  String addDeletedTwoTotal(String first, String second, String total) {
    return '$first और $second $total हटाए गए';
  }

  @override
  String addDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ख़र्च हटाए गए',
    );
    return '$_temp0';
  }

  @override
  String addDeletedCountTotal(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ख़र्च हटाए गए, $total',
    );
    return '$_temp0';
  }

  @override
  String addBackCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ख़र्च वापस आ गए',
    );
    return '$_temp0';
  }

  @override
  String addBack(String amount) {
    return '$amount वापस आ गया';
  }

  @override
  String addBackTitled(String title, String amount) {
    return '$title $amount वापस आ गया';
  }

  @override
  String addMoved(String amount, String to) {
    return '$amount $to में ले जाया गया';
  }

  @override
  String addMovedTitled(String title, String amount, String to) {
    return '$title $amount $to में ले जाया गया';
  }

  @override
  String get addSavesToLead => '';

  @override
  String addSavesToTail(String dates) {
    return ' में, $dates';
  }

  @override
  String addSavesToSpoken(String budget, String dates) {
    return '$budget में सेव होगा, $dates';
  }

  @override
  String get addChangeBudget => 'दूसरा बजट चुनें';

  @override
  String get addBudgetSheetTitle => 'किस बजट में सेव करें?';

  @override
  String get addBudgetSheetSub =>
      'हर बजट का हिसाब अलग होता है। ये आज चल रहे हैं।';

  @override
  String addEndedOn(String budget, String date) {
    return 'आपका $budget बजट $date को ख़त्म हुआ';
  }

  @override
  String get addStartNewPeriod => 'बजट की नई अवधि शुरू करें';

  @override
  String addToDayIn(String budget) {
    return '$budget के किसी दिन में जोड़ें';
  }

  @override
  String addStartsOn(String budget, String date) {
    return '$budget $date को शुरू होगा';
  }

  @override
  String addStartToday(String budget) {
    return '$budget आज शुरू करें';
  }

  @override
  String addAddInstead(String budget) {
    return 'इसके बजाय $budget में जोड़ें';
  }

  @override
  String get addAddElsewhere => 'इसके बजाय किसी दूसरे बजट में जोड़ें';

  @override
  String addWhereShouldGo(String amount) {
    return '$amount कहाँ जाएँ?';
  }

  @override
  String addAboutADay(String daily, String date) {
    return '$date तक, रोज़ लगभग $daily';
  }

  @override
  String get addDateHelp => 'ख़र्च की तारीख़';

  @override
  String get addChooseTab => 'इस ख़रीदारी के लिए एक खाता चुनें।';

  @override
  String get addDiscardTitle => 'यह ख़र्च छोड़ दें?';

  @override
  String get addDiscardMessage => 'आपने जो भरा है, वह सेव नहीं हुआ है।';

  @override
  String get addDiscard => 'छोड़ दें';

  @override
  String get addLoadFailedTitle => 'लोड नहीं हो सका';

  @override
  String get addLoadFailedMessage =>
      'आपका बजट और श्रेणियाँ अब भी इसी फ़ोन पर हैं। फिर से कोशिश करें।';

  @override
  String get addLoadingCategories => 'श्रेणियाँ लोड हो रही हैं';

  @override
  String get addOnePoint => 'सिर्फ़ एक दशमलव बिंदु';

  @override
  String get addDigitsOnly => 'सिर्फ़ अंक';

  @override
  String addWholeDigitsAtMost(int count) {
    return 'ज़्यादा से ज़्यादा $count अंक';
  }

  @override
  String addDecimalsAtMost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'दशमलव के बाद ज़्यादा से ज़्यादा $count अंक',
    );
    return '$_temp0';
  }

  @override
  String get settingsTitle => 'सेटिंग्स';

  @override
  String get settingsPrivacyTitle => 'इस फ़ोन पर क्या रहता है';

  @override
  String get settingsPrivacyWhat =>
      'आपके बजट, ख़र्च, बिल और सेटिंग्स सिर्फ़ इसी फ़ोन पर रहते हैं, और सब कुछ बिना इंटरनेट के चलता है।';

  @override
  String get settingsPrivacyNotes =>
      '• किसी खाते की ज़रूरत नहीं\n• कोई निजी या पैसों से जुड़ा डेटा न इकट्ठा होता है, न कहीं भेजा जाता है\n• ऐप दो तरह के नेटवर्क अनुरोध करता है, और किसी में भी आपका डेटा नहीं जाता: हर बार खुलने पर, और \"अपडेट देखें\" पर टैप करने पर, यह GitHub से सबसे नया वर्ज़न पूछता है; मुद्रा कन्वर्टर Frankfurter से विनिमय दरें लाता है';

  @override
  String get settingsCurrencyScope =>
      'नए बजट और बाद में चुकाने वाले खातों के लिए डिफ़ॉल्ट';

  @override
  String get settingsCurrencyTitle => 'मुद्रा';

  @override
  String get settingsOpenExpenseFailed =>
      'यह ख़र्च खुल नहीं सका। फिर से कोशिश करें।';

  @override
  String get settingsMoveExpenseFailed =>
      'यह ख़र्च दूसरी जगह नहीं ले जाया जा सका। फिर से कोशिश करें।';

  @override
  String get settingsImportTitle => 'यह डेटा फ़ाइल इम्पोर्ट करें?';

  @override
  String get settingsImportMessage =>
      'इसके रिकॉर्ड आपके रिकॉर्ड में जुड़ जाएँगे। जहाँ दोनों में एक ही रिकॉर्ड हो, वहाँ नया वाला रखा जाएगा।';

  @override
  String get settingsImport => 'इम्पोर्ट करें';

  @override
  String get settingsLoadFailedTitle => 'सेटिंग्स लोड नहीं हो सकीं';

  @override
  String get settingsLoadFailedMessage =>
      'आपकी सेटिंग्स अब भी इसी फ़ोन पर हैं। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get settingsYourData => 'आपका डेटा';

  @override
  String get settingsCheckRecords => 'टूटे जुड़ाव के लिए रिकॉर्ड जाँचें';

  @override
  String get settingsBackUp => 'बैकअप लें';

  @override
  String get settingsNeverBackedUp => 'कभी बैकअप नहीं लिया';

  @override
  String settingsLastBackedUp(String when) {
    return 'आख़िरी बैकअप $when';
  }

  @override
  String get settingsBackUpSub => 'सब कुछ, एक फ़ाइल में जो आपके पास रहे';

  @override
  String get settingsExport => 'सारा डेटा एक्सपोर्ट करें';

  @override
  String get settingsExportSub => 'स्प्रेडशीट (CSV) या डेटा फ़ाइल (JSON)';

  @override
  String get settingsImportOrRestore => 'इम्पोर्ट या रीस्टोर करें';

  @override
  String get settingsImportOrRestoreSub =>
      'किसी फ़ाइल से डेटा जोड़ें, या बैकअप रीस्टोर करें';

  @override
  String get settingsReminders => 'रिमाइंडर';

  @override
  String get settingsRemindersToggle => 'सुबह और शाम के रिमाइंडर';

  @override
  String get settingsRemindersSub => 'आज का सुरक्षित ख़र्च, फिर दिन पर एक नज़र';

  @override
  String get settingsMorning => 'सुबह';

  @override
  String get settingsMorningSub => 'हर चालू बजट का आज का सुरक्षित ख़र्च';

  @override
  String get settingsEvening => 'शाम';

  @override
  String get settingsEveningSub => 'दिन देखने की एक याद';

  @override
  String get settingsLookAndFeel => 'रूप-रंग';

  @override
  String get settingsThemeAndPalette => 'थीम और रंग';

  @override
  String settingsThemeValue(String theme, String palette) {
    return '$theme, $palette';
  }

  @override
  String get settingsThemeSystem => 'सिस्टम';

  @override
  String get settingsThemeLight => 'हल्की';

  @override
  String get settingsThemeDark => 'गहरी';

  @override
  String get settingsVibration => 'वाइब्रेशन';

  @override
  String get settingsVibrationSub =>
      'चुनने, सेव करने या सूची के आख़िर तक पहुँचने पर हल्की थपक';

  @override
  String get settingsLanguage => 'भाषा';

  @override
  String get settingsLanguageSystem => 'सिस्टम';

  @override
  String get settingsLanguageSystemSub => 'इस फ़ोन की भाषा';

  @override
  String get settingsLanguageSheetSub =>
      'रक़म और तारीख़ों के अंक वैसे ही रहेंगे।';

  @override
  String settingsLanguageChosen(String language) {
    return '$language, चुनी गई';
  }

  @override
  String get settingsMoney => 'पैसे';

  @override
  String get settingsCurrencyRow => 'नए बजट की मुद्रा';

  @override
  String get settingsCurrencyRowSub => 'और बाद में चुकाने वाले नए खाते';

  @override
  String get settingsCategories => 'श्रेणियाँ';

  @override
  String get settingsCategoriesSub =>
      'अपनी जोड़ें, नाम बदलें या संग्रह में रखें';

  @override
  String get settingsPrivacy => 'निजता';

  @override
  String get settingsPrivacyRowSub =>
      'सब कुछ। आपका कोई डेटा कहीं नहीं भेजा जाता।';

  @override
  String get settingsTools => 'टूल';

  @override
  String settingsConvertLastUsed(String name) {
    return 'पिछली बार: $name';
  }

  @override
  String get settingsConvertSub => 'कोई भी मुद्रा, दिन की संदर्भ दर पर';

  @override
  String get settingsWidget => 'होम स्क्रीन विजेट';

  @override
  String get settingsWidgetAdded => 'आपकी होम स्क्रीन पर';

  @override
  String get settingsWidgetNotAdded => 'नहीं जोड़ा';

  @override
  String get settingsWidgetSub => 'Monivo खोले बिना आज की रक़म';

  @override
  String get settingsWidgetStepsTitle => 'विजेट जोड़ें';

  @override
  String get settingsWidgetSteps =>
      'होम स्क्रीन को दबाकर रखें, विजेट जोड़ें (iPhone: +) पर टैप करें, Monivo ढूँढें।';

  @override
  String get settingsAbout => 'ऐप के बारे में';

  @override
  String get settingsCheckUpdates => 'अपडेट देखें';

  @override
  String get settingsNoReleasePage => 'इस अपडेट का कोई रिलीज़ पेज नहीं है।';

  @override
  String get settingsReleasePageFailed =>
      'रिलीज़ पेज खुल नहीं सका। फिर से कोशिश करें।';

  @override
  String settingsUpdateOut(String version) {
    return '$version आ गया है। अपने-आप कुछ इंस्टॉल नहीं होगा।';
  }

  @override
  String get settingsCheckingUpdates => 'अपडेट देखे जा रहे हैं…';

  @override
  String get settingsUpToDate => 'नया वर्ज़न है';

  @override
  String get settingsCheckFailed => 'अपडेट नहीं देखे जा सके';

  @override
  String settingsGetVersion(String version) {
    return '$version पाएँ';
  }

  @override
  String get settingsLicenses => 'ओपन सोर्स लाइसेंस';

  @override
  String get settingsAuthenticating => 'पहचान जाँची जा रही है...';

  @override
  String get settingsAppLock => 'ऐप लॉक';

  @override
  String get settingsAppLockNoLock =>
      'फ़िंगरप्रिंट, चेहरा या स्क्रीन लॉक। इस फ़ोन पर अभी कोई सेट नहीं है।';

  @override
  String settingsAppLockSub(int seconds) {
    return 'फ़िंगरप्रिंट, चेहरा या स्क्रीन लॉक। ऐप से हटने के $seconds सेकंड बाद लॉक होगा।';
  }

  @override
  String get commonCancel => 'रद्द करें';

  @override
  String get commonDelete => 'मिटाएँ';

  @override
  String get commonDiscard => 'छोड़ दें';

  @override
  String get commonRetry => 'फिर कोशिश करें';

  @override
  String get commonDone => 'हो गया';

  @override
  String get commonYesterday => 'कल';

  @override
  String get commonTomorrow => 'कल';

  @override
  String get commonPaid => 'चुकाया गया';

  @override
  String get commonBudget => 'बजट';

  @override
  String get commonCategory => 'श्रेणी';

  @override
  String get commonCategories => 'श्रेणियाँ';

  @override
  String get commonBills => 'बिल';

  @override
  String get commonAmount => 'रक़म';

  @override
  String get commonDate => 'तारीख़';

  @override
  String get commonNote => 'नोट';

  @override
  String get commonDescription => 'विवरण';

  @override
  String get commonSpending => 'ख़र्च';

  @override
  String get commonSettings => 'सेटिंग्स';

  @override
  String get commonPlan => 'योजना';

  @override
  String get commonReports => 'रिपोर्ट';

  @override
  String get commonChange => 'बदलें';

  @override
  String get commonNotNow => 'अभी नहीं';

  @override
  String get commonContinue => 'आगे बढ़ें';

  @override
  String get commonApply => 'लागू करें';

  @override
  String get commonOk => 'ठीक है';

  @override
  String get commonEdit => 'बदलें';

  @override
  String get commonSave => 'सहेजें';

  @override
  String get commonAdd => 'जोड़ें';

  @override
  String get commonRemove => 'हटाएँ';

  @override
  String get commonClear => 'साफ़ करें';

  @override
  String get commonConfirm => 'पुष्टि करें';

  @override
  String get commonLater => 'बाद में';

  @override
  String get commonKeep => 'रखें';

  @override
  String get billCategoryRent => 'किराया';

  @override
  String get billCategoryUtilities => 'यूटिलिटी';

  @override
  String get billCategoryElectricity => 'बिजली';

  @override
  String get billCategoryWater => 'पानी';

  @override
  String get billCategoryInternet => 'इंटरनेट';

  @override
  String get billCategoryPhone => 'फ़ोन';

  @override
  String get billCategoryEmi => 'EMI';

  @override
  String get billCategoryInsurance => 'बीमा';

  @override
  String get billCategorySubscription => 'सब्सक्रिप्शन';

  @override
  String get billCategoryEducation => 'पढ़ाई';

  @override
  String get billCategoryHealthcare => 'इलाज';

  @override
  String get billCategoryGovernment => 'सरकारी';

  @override
  String get billCategoryCreditCard => 'क्रेडिट कार्ड';

  @override
  String get billCategoryOther => 'अन्य';

  @override
  String get repeatOneTime => 'एक बार';

  @override
  String get repeatWeekly => 'हर हफ़्ते';

  @override
  String get repeatMonthly => 'हर महीने';

  @override
  String get repeatYearly => 'हर साल';

  @override
  String get billsFilterAll => 'सभी';

  @override
  String get billsFilterOverdue => 'देर हो चुकी';

  @override
  String get billsFilterDueSoon => 'जल्द देने हैं';

  @override
  String get billsFilterLater => 'बाद में';

  @override
  String get billsFilterPaid => 'चुकाए गए';

  @override
  String get billsFilterRecurring => 'दोहराने वाले';

  @override
  String get billsFilterNotLinked => 'नहीं जुड़े';

  @override
  String get billStatusPaid => 'चुकाया';

  @override
  String get billStatusOverdue => 'देर हो चुकी';

  @override
  String get billStatusDueToday => 'आज देना है';

  @override
  String get billStatusUpcoming => 'आने वाला';

  @override
  String get billDueDateRequired => 'देय तारीख़ चुनें।';

  @override
  String get billIntervalTooSmall => 'दोहराने का अंतराल कम से कम 1 होना चाहिए';

  @override
  String get billReminderOffsetNegative =>
      'रिमाइंडर के दिन शून्य से कम नहीं हो सकते';

  @override
  String get billNotFound => 'बिल नहीं मिला';

  @override
  String get billIdEmpty => 'बिल की आईडी ख़ाली नहीं हो सकती';

  @override
  String get billBudgetNotFound => 'बजट नहीं मिला';

  @override
  String get billAlreadyPaid => 'यह बिल पहले ही चुकाया जा चुका है';

  @override
  String get billAmountAboveZero => 'शून्य से ज़्यादा रक़म डालें';

  @override
  String get billPaymentAfterToday =>
      'भुगतान की तारीख़ आज के बाद की नहीं हो सकती';

  @override
  String billNoRunningBudgetIn(String currency) {
    return '$currency में कोई चालू बजट नहीं है जिसमें यह भुगतान दर्ज हो';
  }

  @override
  String billExpenseNote(String title) {
    return 'बिल: $title';
  }

  @override
  String get billReminderChannelName => 'बिल रिमाइंडर';

  @override
  String get billReminderChannelDescription =>
      'आने वाले और देर हो चुके बिलों के रिमाइंडर';

  @override
  String get billMarkPaid => 'चुकाया मानें';

  @override
  String get billReminderDueTodayTitle => 'बिल आज देना है';

  @override
  String billReminderDueTodayBody(String title, String amount) {
    return 'आपका $title बिल, $amount, आज देना है।';
  }

  @override
  String get billReminderDueTomorrowTitle => 'बिल कल देना है';

  @override
  String billReminderDueTomorrowBody(String title, String amount) {
    return '$title बिल, $amount, कल देना है।';
  }

  @override
  String get billReminderUpcomingTitle => 'आने वाला बिल';

  @override
  String billReminderUpcomingBody(int count, String title, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$title बिल, $amount, $count दिन में देना है।',
    );
    return '$_temp0';
  }

  @override
  String get billAdded => 'बिल जोड़ा गया';

  @override
  String get billUpdated => 'बिल अपडेट हुआ';

  @override
  String get billDeleted => 'बिल हटाया गया';

  @override
  String get billMarkedPaid => 'बिल को चुकाया हुआ माना गया';

  @override
  String get billMarkedUnpaid => 'बिल को बिना चुकाया माना गया';

  @override
  String get billSaveFailed => 'बिल सेव नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get billSaveChangesFailed =>
      'आपके बदलाव सेव नहीं हो सके। फिर से कोशिश करें।';

  @override
  String get billDeleteFailed => 'बिल हटाया नहीं जा सका। फिर से कोशिश करें।';

  @override
  String get billMarkPaidFailed =>
      'बिल को चुकाया हुआ नहीं माना जा सका। फिर से कोशिश करें।';

  @override
  String get billPayFailed => 'बिल चुकाया नहीं जा सका। फिर से कोशिश करें।';

  @override
  String get billMarkUnpaidFailed =>
      'बिल को बिना चुकाया नहीं माना जा सका। फिर से कोशिश करें।';

  @override
  String get billUndoFailed => 'इसे वापस नहीं लिया जा सका। फिर से कोशिश करें।';

  @override
  String get billsLoadFailedRetry =>
      'आपके बिल लोड नहीं हो सके। फिर से कोशिश करें।';

  @override
  String get billOpenFailed => 'यह बिल खुल नहीं सका। फिर से कोशिश करें।';

  @override
  String billAddedStaysUnpaid(String amount, String budget, String title) {
    return '$amount $budget में जोड़ा गया। $title बिना चुकाया रहेगा।';
  }

  @override
  String billMarkedPaidExpenseAdded(String budget) {
    return 'चुकाया माना गया। ख़र्च $budget में जोड़ा गया।';
  }

  @override
  String billAmountAddedHead(String title, String amount) {
    return '$title $amount जोड़ा गया। ';
  }

  @override
  String billPaidHead(String title, String amount) {
    return '$title चुकाया, $amount। ';
  }

  @override
  String billPaidNoticeWords(String words) {
    return '$words।';
  }

  @override
  String billIsBack(String title) {
    return '$title वापस आ गया';
  }

  @override
  String get billPaymentUndone => 'भुगतान वापस लिया गया';

  @override
  String get billDeletedSinceReminder => 'यह बिल हटा दिया गया था।';

  @override
  String get categoryNameEmpty => 'नाम ख़ाली नहीं हो सकता';

  @override
  String categoryNameTooLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'नाम $count अक्षरों या उससे कम का होना चाहिए',
    );
    return '$_temp0';
  }

  @override
  String get categoryChooseIcon => 'आइकन चुनें';

  @override
  String get categoryUnknownIcon => 'अनजान आइकन';

  @override
  String get categoryChooseColour => 'रंग चुनें';

  @override
  String get categoryColourFormat => 'रंग #RRGGBB रूप में होना चाहिए';

  @override
  String get categoryNotFound => 'श्रेणी नहीं मिली';

  @override
  String get categoryBuiltInNoDelete =>
      'पहले से बनी श्रेणियाँ संग्रह में रखी जा सकती हैं, पर हटाई नहीं जा सकतीं';

  @override
  String get categoryNameTaken => 'इस नाम की श्रेणी पहले से है';

  @override
  String get categoryKeepOne => 'कम से कम एक श्रेणी उपलब्ध रखें';

  @override
  String categoryAddedNamed(String name) {
    return '\"$name\" जोड़ी गई';
  }

  @override
  String categoryUpdatedNamed(String name) {
    return '\"$name\" अपडेट हुई';
  }

  @override
  String categoryArchivedQuoted(String name) {
    return '\"$name\" संग्रह में रखी गई';
  }

  @override
  String categoryUnarchived(String name) {
    return '$name संग्रह से वापस आई';
  }

  @override
  String categoryArchived(String name) {
    return '$name संग्रह में रखी गई';
  }

  @override
  String get categoryDeleted => 'श्रेणी हटाई गई';

  @override
  String get categorySaveFailed => 'श्रेणी सेव नहीं हो सकी। फिर से कोशिश करें।';

  @override
  String get categoryChangeFailed =>
      'श्रेणी बदली नहीं जा सकी। फिर से कोशिश करें।';

  @override
  String get categoryDeleteFailed =>
      'श्रेणी हटाई नहीं जा सकी। फिर से कोशिश करें।';

  @override
  String get categoriesLoadFailedRetry =>
      'आपकी श्रेणियाँ लोड नहीं हो सकीं। फिर से कोशिश करें।';

  @override
  String get billNotLinked => 'नहीं जुड़ा';

  @override
  String get billPickerHelper => 'चुकाए जाने तक इस बजट से अलग रखा जाएगा';

  @override
  String billBudgetArchived(String name) {
    return '$name · संग्रह में';
  }

  @override
  String billBudgetEnded(String name) {
    return '$name · ख़त्म';
  }

  @override
  String billsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बिल',
    );
    return '$_temp0';
  }

  @override
  String billsAmountUnpaid(String amount) {
    return '$amount बिना चुकाए';
  }

  @override
  String billsAmountPaid(String amount) {
    return '$amount चुकाए';
  }

  @override
  String billPaidDate(String date) {
    return '$date को चुकाया';
  }

  @override
  String get billPaidToday => 'आज चुकाया';

  @override
  String billDaysOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन की देरी',
    );
    return '$_temp0';
  }

  @override
  String get billDueTomorrow => 'कल देना है';

  @override
  String billDueInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन में देना है',
    );
    return '$_temp0';
  }

  @override
  String billDueInWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count हफ़्ते में देना है',
    );
    return '$_temp0';
  }

  @override
  String billDueOn(String date) {
    return '$date को देना है';
  }

  @override
  String get billRowSetAside => 'अलग रखा';

  @override
  String get billRowNotLinked => 'नहीं जुड़ा';

  @override
  String get billRowLinked => 'जुड़ा';

  @override
  String get billRowNotSetAside => 'अलग नहीं रखा';

  @override
  String billOverdueSince(String day) {
    return '$day से देर हो चुकी';
  }

  @override
  String billTodayDay(String day) {
    return 'आज, $day';
  }

  @override
  String billTomorrowDay(String day) {
    return 'कल, $day';
  }

  @override
  String billDayInDays(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$day, $count दिन में',
    );
    return '$_temp0';
  }

  @override
  String billRowSpoken(String title, String amount, String when) {
    return '$title, $amount, $when। बिल खोलें';
  }

  @override
  String billRowSpokenWord(
    String title,
    String amount,
    String when,
    String word,
  ) {
    return '$title, $amount, $when, $word। बिल खोलें';
  }

  @override
  String billMarkPaidSpoken(String title, String amount) {
    return 'चुकाया मानें: $title, $amount';
  }

  @override
  String get billMarkPaidTitle => 'चुकाया हुआ मानें?';

  @override
  String billMarkPaidRepeats(String title, String repeat) {
    String _temp0 = intl.Intl.selectLogic(repeat, {
      'weekly': 'अगले हफ़्ते',
      'monthly': 'अगले महीने',
      'yearly': 'अगले साल',
      'other': 'अगली बार',
    });
    return '\"$title\" चुकाया हुआ माना जाएगा और इसकी देय तारीख़ $_temp0 पर चली जाएगी।';
  }

  @override
  String billMarkPaidOnce(String title) {
    return '\"$title\" चुकाया हुआ माना जाएगा।';
  }

  @override
  String billDueMovesNext(String repeat) {
    String _temp0 = intl.Intl.selectLogic(repeat, {
      'weekly': 'अगले हफ़्ते',
      'monthly': 'अगले महीने',
      'yearly': 'अगले साल',
      'other': 'अगली बार',
    });
    return 'इसकी देय तारीख़ $_temp0 पर चली जाएगी।';
  }

  @override
  String billPaidOutsideTitle(String name) {
    return '$name के बाहर चुकाया?';
  }

  @override
  String billPaidOutsideMessage(String title, String amount, String name) {
    return '$title ख़र्च के रूप में दर्ज नहीं होगा। इसे तभी चुनें जब $amount $name से न आए हों।';
  }

  @override
  String billPaidOutsideFallback(String amount) {
    return 'ख़र्च के लिए खुली रक़म $amount बढ़ेगी और आज की रक़म भी उसके साथ बढ़ेगी।';
  }

  @override
  String get billFreeToSpend => 'ख़र्च के लिए खुला';

  @override
  String get billTodaysAmount => 'आज की रक़म';

  @override
  String get billNextDue => 'अगली देय तारीख़';

  @override
  String billNextDueOn(String day) {
    return 'अगली देय तारीख़ $day';
  }

  @override
  String billFactUnchanged(String label, String value) {
    return '$label: $value, कोई बदलाव नहीं';
  }

  @override
  String billFactFromTo(String label, String from, String to) {
    return '$label: $from से $to';
  }

  @override
  String get billMarkUnpaidTitle => 'बिना चुकाया मानें?';

  @override
  String get billMarkUnpaid => 'बिना चुकाया मानें';

  @override
  String billUnpaidUnknown(String title) {
    return '\"$title\" फिर से बिना चुकाया हो जाएगा। चुकाया मानते समय दर्ज हुआ कोई भी ख़र्च हटा दिया जाएगा।';
  }

  @override
  String billUnpaidKeeps(String title) {
    return '\"$title\" फिर से बिना चुकाया हो जाएगा। इसके लिए पहले से दर्ज ख़र्च बने रहेंगे।';
  }

  @override
  String billUnpaidOne(String title, String note, String amount, String date) {
    return '\"$title\" फिर से बिना चुकाया हो जाएगा और इसके लिए दर्ज ख़र्च \"$note\" ($amount, $date) हटा दिया जाएगा।';
  }

  @override
  String billUnpaidMany(int count, String title, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '\"$title\" फिर से बिना चुकाया हो जाएगा और इसके लिए दर्ज $count ख़र्च ($amount) हटा दिए जाएँगे।',
    );
    return '$_temp0';
  }

  @override
  String get billTitle => 'बिल';

  @override
  String get billEditTooltip => 'बिल बदलें';

  @override
  String get billBackToBillsTooltip => 'बिलों पर वापस';

  @override
  String get billBudgetGone => 'ऐसा बजट जो अब नहीं है';

  @override
  String get billBudgetUnnamed => 'एक बजट';

  @override
  String get billDeleteTitle => 'यह बिल हटाएँ?';

  @override
  String billDeleteMessage(String title) {
    return '\"$title\" और इसके तय रिमाइंडर हटा दिए जाएँगे। आपके दर्ज किए ख़र्च बने रहेंगे।';
  }

  @override
  String get billUpdatedShort => 'अपडेट हुआ';

  @override
  String get billFinishFailed => 'यह पूरा नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get billOpenFailedTitle => 'यह बिल खुल नहीं सका';

  @override
  String get billOpenFailedMessage =>
      'यह अब भी इसी फ़ोन पर है। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get billMayBeDeleted => 'शायद इसे हटा दिया गया है।';

  @override
  String get billBackToBills => 'बिलों पर वापस जाएँ';

  @override
  String get billEffectNoExpense => 'चुकाया माना गया, कोई ख़र्च दर्ज नहीं हुआ';

  @override
  String billEffectToday(String figure, String words) {
    return 'आज की रक़म से गया: $figure $words';
  }

  @override
  String billEffectFromSetAside(String budget) {
    return '$budget में अलग रखी रक़म से';
  }

  @override
  String billEffectFromSetAsideStays(String budget, String amount) {
    return '$budget में अलग रखी रक़म से। आज की रक़म $amount ही रहेगी।';
  }

  @override
  String billEffectRecordedIn(String budget) {
    return '$budget में दर्ज हुआ';
  }

  @override
  String billThenDate(String date) {
    return 'फिर $date';
  }

  @override
  String get billThenWords => 'इसे चुकाने पर अगला दिखेगा';

  @override
  String get repeatOneTimeWord => 'एक बार';

  @override
  String get repeatWeeklyWord => 'हर हफ़्ते';

  @override
  String get repeatMonthlyWord => 'हर महीने';

  @override
  String get repeatYearlyWord => 'हर साल';

  @override
  String repeatEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'हर $count हफ़्ते',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'हर $count महीने',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'हर $count साल',
    );
    return '$_temp0';
  }

  @override
  String billDetailsSub(String category, String repeats) {
    return '$category, $repeats';
  }

  @override
  String billDetailsSubFrom(String category, String repeats, String budget) {
    return '$category, $repeats, $budget से';
  }

  @override
  String get billNotLinkedNotSetAside => 'नहीं जुड़ा, इसलिए अलग नहीं रखा';

  @override
  String billDueAfterBudgetEnds(String budget) {
    return '$budget ख़त्म होने के बाद देना है, इसलिए अभी अलग नहीं रखा';
  }

  @override
  String get billNotSetAside => 'अलग नहीं रखा';

  @override
  String get billLineLabel => 'भुगतान और अगली देय तारीख़';

  @override
  String get billHistoryFailed => 'भुगतान का इतिहास लोड नहीं हो सका।';

  @override
  String billSetAsideUntilPaid(String budget) {
    return 'चुकाए जाने तक $budget से अलग रखा';
  }

  @override
  String get billNothingMoreDue => 'आगे कुछ देना नहीं है';

  @override
  String get billOneTimeBill => 'एक बार का बिल';

  @override
  String get billPaidFrom => 'किस बजट से';

  @override
  String get billDueTime => 'देय समय';

  @override
  String get billTheDefault => 'डिफ़ॉल्ट';

  @override
  String get billReminder => 'रिमाइंडर';

  @override
  String get billOff => 'बंद';

  @override
  String get billOnDueDate => 'देय तारीख़ पर';

  @override
  String billDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन पहले',
    );
    return '$_temp0';
  }

  @override
  String get billDeleteBill => 'बिल हटाएँ';

  @override
  String billAddedOn(String date) {
    return '$date को जोड़ा गया';
  }

  @override
  String billDueDayToday(String day) {
    return '$day को देना है, आज';
  }

  @override
  String billDueDayTomorrow(String day) {
    return '$day को देना है, कल';
  }

  @override
  String billDueDayInDays(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$day को देना है, $count दिन में',
    );
    return '$_temp0';
  }

  @override
  String get billPaidOutsideThisBudget => 'इस बजट के बाहर चुकाया';

  @override
  String get billMarkPaidNoExpense => 'बिना ख़र्च के चुकाया मानें';

  @override
  String billEarlierPayments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पिछले भुगतान',
    );
    return '$_temp0';
  }

  @override
  String billSinceDate(String date) {
    return '$date से';
  }

  @override
  String billPayNoBudgetReason(String currency) {
    return '$currency में कोई चालू बजट इसे ख़र्च के रूप में दर्ज नहीं कर सकता, इसलिए इसे बिना ख़र्च के चुकाया माना जाएगा।';
  }

  @override
  String billPayTodayLeft(String amount) {
    return '$amount बचे';
  }

  @override
  String billPayTodayOver(String amount) {
    return '$amount ज़्यादा';
  }

  @override
  String get billPaidOnHelp => 'चुकाने की तारीख़';

  @override
  String billPayNoBudgetCovers(String currency, String day) {
    return '$currency का कोई बजट $day को शामिल नहीं करता। कोई दूसरा दिन चुनें।';
  }

  @override
  String get billPayEnterAmount => 'चुकाई गई रक़म डालें।';

  @override
  String get billPayTooLarge => 'यह रक़म बहुत बड़ी है।';

  @override
  String get billPayRecordFailed =>
      'इसे दर्ज नहीं किया जा सका। फिर से कोशिश करें।';

  @override
  String get billPayAddExpenseTitle => 'ख़र्च जोड़ें';

  @override
  String billPayTitle(String title) {
    return '$title चुकाएँ';
  }

  @override
  String billPayRecordsAsExpense(String amount) {
    return '$amount ख़र्च के रूप में दर्ज होगा';
  }

  @override
  String billStaysUnpaid(String title) {
    return '$title बिना चुकाया रहेगा।';
  }

  @override
  String billStaysUnpaidSetAside(String title) {
    return '$title बिना चुकाया और अलग रखा रहेगा।';
  }

  @override
  String billStaysUnpaidOverdue(String title) {
    return '$title बिना चुकाया रहेगा और देर बनी रहेगी।';
  }

  @override
  String billPayInstead(String title) {
    return 'इसके बजाय $title चुकाएँ';
  }

  @override
  String billPaysOverdueSince(String title, String day) {
    return '$title चुकाता है, $day से देर हो चुकी';
  }

  @override
  String billPaysDue(String title, String day) {
    return '$title चुकाता है, $day को देय';
  }

  @override
  String billSetAsideIn(String budget, String amount) {
    return '$budget में अलग रखा · $amount';
  }

  @override
  String get billNotLinkedToBudget =>
      'किसी बजट से नहीं जुड़ा, इसलिए अलग नहीं रखा';

  @override
  String billLinkedNotSetAside(String budget) {
    return '$budget से जुड़ा, पर वहाँ अलग नहीं रखा';
  }

  @override
  String get billRecordPlainInstead =>
      'इसके बजाय सामान्य ख़र्च के रूप में दर्ज करें';

  @override
  String billThenPlainSpending(String amount, String stays) {
    return 'तब $amount सामान्य ख़र्च होगा; $stays';
  }

  @override
  String billThenOutOfToday(String amount, String today, String stays) {
    return 'तब $amount आज की रक़म से जाएगा ($today); $stays';
  }

  @override
  String get billFromPlain => 'सामान्य ख़र्च के रूप में';

  @override
  String get billFromWhereSetAside => 'जहाँ यह अलग रखा है';

  @override
  String get billFromNotLinked => 'नहीं जुड़ा, इसलिए अलग नहीं रखा';

  @override
  String get billFromNotSetAsideThere => 'वहाँ अलग नहीं रखा';

  @override
  String get billFrom => 'किससे';

  @override
  String get billChangeBudget => 'बजट बदलें';

  @override
  String billNoteSetAsideSame(String budget, String today) {
    return '$budget में अलग रखी रक़म से चुकाया, इसलिए आज की रक़म $today ही रहेगी।';
  }

  @override
  String billNoteMore(
    String amount,
    String budget,
    String extra,
    String today,
    String was,
  ) {
    return 'पूरे $amount $budget से जाएँगे। सिर्फ़ अतिरिक्त $extra आज की रक़म घटाएगा: $today, पहले $was थी।';
  }

  @override
  String billNoteLess(
    String amount,
    String budget,
    String spare,
    String today,
    String was,
  ) {
    return 'पूरे $amount $budget से जाएँगे। जो $spare ज़रूरत से बचे, वे आज की रक़म बढ़ाएँगे: $today, पहले $was थी।';
  }

  @override
  String billNotePastDay(String day, String budget, String today) {
    return '$day को चुकाया, इसलिए यह $budget के ख़र्च में गिना जाएगा, आज के ख़र्च में नहीं: आज की रक़म $today है।';
  }

  @override
  String billEffectUnchangedTail(String words) {
    return '$words, कोई बदलाव नहीं: यह अलग रखा था';
  }

  @override
  String billEffectMore(String amount) {
    return 'अलग रखी रक़म से $amount ज़्यादा · ';
  }

  @override
  String billEffectLess(String amount) {
    return 'अलग रखी रक़म से $amount कम · ';
  }

  @override
  String billEffectWhyPlain(String words) {
    return '$words: सामान्य ख़र्च';
  }

  @override
  String billEffectWhyNotLinked(String words, String title) {
    return '$words: $title जुड़ा नहीं है';
  }

  @override
  String billEffectWhyNotSetAside(String words, String budget) {
    return '$words: $budget में अलग नहीं रखा';
  }

  @override
  String billPayAddAmount(String amount) {
    return '$amount जोड़ें';
  }

  @override
  String billPayMarkPaidAmount(String amount) {
    return '$amount चुकाया मानें';
  }

  @override
  String billPayAmountChange(String amount) {
    return '$amount। रक़म बदलें';
  }

  @override
  String get billPayTapToChange => 'बदलने के लिए टैप करें';

  @override
  String billPreviewSpokenUnchanged(String figure, String words) {
    return 'यह भुगतान क्या बदलता है: $figure $words, कोई बदलाव नहीं।';
  }

  @override
  String billPreviewSpokenWas(String figure, String words, String was) {
    return 'यह भुगतान क्या बदलता है: $figure $words, $was।';
  }

  @override
  String billPreviewSpokenTomorrow(String about) {
    return 'कल, $about।';
  }

  @override
  String get billUnchanged => 'कोई बदलाव नहीं';

  @override
  String get billThisPayment => 'यह भुगतान';

  @override
  String get billNoteFromTodayPlain =>
      'यह सामान्य ख़र्च है, इसलिए किसी भी ख़र्च की तरह आज की रक़म से जाएगा।';

  @override
  String billNoteFromTodayNotLinked(String title) {
    return '$title जुड़ा नहीं है, इसलिए किसी भी ख़र्च की तरह आज की रक़म से जाएगा।';
  }

  @override
  String billNoteFromTodayNotSetAside(String budget) {
    return '$budget ने इसे अलग नहीं रखा, इसलिए किसी भी ख़र्च की तरह आज की रक़म से जाएगा।';
  }

  @override
  String get billPayFrom => 'किस बजट से चुकाएँ';

  @override
  String get billPayFromSetAside =>
      'जहाँ यह अलग रखा है। आज की रक़म तभी बदलेगी जब आपने अलग रक़म चुकाई हो।';

  @override
  String billPayFromNotSetAside(String budget) {
    return 'वहाँ अलग नहीं रखा, इसलिए यह $budget का ख़र्च गिना जाएगा।';
  }

  @override
  String get billsInfoTitle => 'बिल और रिमाइंडर';

  @override
  String get billsInfoWhat =>
      'वे भुगतान जिन्हें आप याद रखना चाहते हैं, जैसे किराया, यूटिलिटी या सब्सक्रिप्शन। बिल को किसी बजट से जोड़ें, तो चुकाए जाने तक उसकी रक़म उस बजट से अलग रखी जाती है।';

  @override
  String get billsInfoHow =>
      'बिल आपके चालू बजट के हिसाब से इस क्रम में दिखते हैं कि वे कब देने हैं:\nउसके ख़त्म होने तक: बिना चुकाए बिल जो उसके आख़िरी दिन या उससे पहले देने हैं, देर वाले सबसे पहले। शीर्षक के नीचे की पंक्ति हर मुद्रा में जोड़ती है कि कितना अलग रखा है और कितना नहीं।\nउसके बाद: बिना चुकाए बिल जो उसके ख़त्म होने के बाद देने हैं। बजट सिर्फ़ अपनी तारीख़ों में देय रक़म अलग रखता है, इसलिए ये अभी अलग नहीं रखे गए।\nचुकाए गए: जिन बिलों को चुकाया माना गया।\n\nहर बिल शब्दों में बताता है कि वह अलग रखा है, जुड़ा है या नहीं जुड़ा।';

  @override
  String get billsInfoNotes =>
      '• आज देय बिल देर वाला नहीं है; अगले दिन से वह देर वाला होता है\n• अगले 7 दिनों में देय बिलों और देर वाले बिलों पर \"चुकाया मानें\" दिखता है। बिल चुकाने पर वह ख़र्च की तरह दर्ज होता है, जैसे ख़र्च जोड़ना: जिस बजट ने उसे अलग रखा उससे चुकाने पर आज की रक़म वैसी ही रहती है, जब तक आपने अलग रक़म न चुकाई हो\n• दोहराने वाले बिल को चुकाया मानने पर उसकी देय तारीख़ अगली बारी पर चली जाती है\n• बिल को चुकाया मानने या हटाने के ठीक बाद \"वापस लें\" उसे पहले जैसा कर देता है और भुगतान से दर्ज ख़र्च हटा देता है\n• रिमाइंडर हर बिल के लिए वैकल्पिक हैं: देय तारीख़ पर या कुछ तय दिन पहले एक सूचना। आपके फ़ोन पर सूचनाओं की अनुमति होनी चाहिए';

  @override
  String get billsLoadFailedTitle => 'आपके बिल लोड नहीं हो सके';

  @override
  String get billsLoadFailedMessage =>
      'आपके बिल अब भी इसी फ़ोन पर हैं। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get billsEmptyTitle => 'अभी कोई बिल नहीं';

  @override
  String get billsEmptyMessage =>
      'किराया, यूटिलिटी, सब्सक्रिप्शन और दूसरे भुगतान जोड़ें। नए बिल आपके चालू बजट से जुड़ते हैं, इसलिए आज की रक़म निकालने से पहले वे अलग रख दिए जाते हैं।';

  @override
  String get billsNewBill => 'नया बिल';

  @override
  String get billsAddBill => 'बिल जोड़ें';

  @override
  String get billsAddBillTooltip => 'नया बिल जोड़ें';

  @override
  String get billsNoMatchTitle => 'कोई मिलता-जुलता बिल नहीं';

  @override
  String billsNoMatchMessage(String query) {
    return '\"$query\" से कुछ मेल नहीं खाता।';
  }

  @override
  String get billsClearSearch => 'खोज साफ़ करें';

  @override
  String get billsSearch => 'बिल खोजें';

  @override
  String get billsCloseSearch => 'खोज बंद करें';

  @override
  String billsSearchCount(int total, int shown, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से $shown बिल “$query” से मेल खाते हैं',
    );
    return '$_temp0';
  }

  @override
  String billsSearchCountSplit(
    int total,
    int shown,
    String query,
    int toPay,
    int paid,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other:
          '$total में से $shown बिल “$query” से मेल खाते हैं: $toPay चुकाने हैं, $paid चुकाए जा चुके',
    );
    return '$_temp0';
  }

  @override
  String get billsSectionUnpaid => 'बिना चुकाए';

  @override
  String billsDueBy(String date) {
    return '$date तक देने हैं';
  }

  @override
  String billsAfterBudget(String budget) {
    return '$budget के बाद';
  }

  @override
  String billsAfterLinked(String date) {
    return 'जुड़े हैं, पर $date के बाद देने हैं, इसलिए अभी अलग नहीं रखे।';
  }

  @override
  String billsAfterNotLinked(String date) {
    return '$date के बाद देने हैं, इसलिए अभी अलग नहीं रखे।';
  }

  @override
  String billsPaidIn(String budget) {
    return '$budget में चुकाए';
  }

  @override
  String get billsPaidBefore => 'पहले चुकाए';

  @override
  String billsOfItOverdue(String amount) {
    return 'इसमें से $amount देर से';
  }

  @override
  String get billsShowFewer => 'कम दिखाएँ';

  @override
  String billsShowAllPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count चुकाए हुए दिखाएँ',
    );
    return '$_temp0';
  }

  @override
  String billNextDueSentence(String day) {
    return 'अगली देय तारीख़ $day।';
  }

  @override
  String billWhenFrom(String when, String budget) {
    return '$when · $budget से';
  }

  @override
  String get billsLoading => 'बिल लोड हो रहे हैं';

  @override
  String get billDiscardChangesTitle => 'बदलाव छोड़ दें?';

  @override
  String get billDiscardTitle => 'यह बिल छोड़ दें?';

  @override
  String get billChangesNotSaved => 'आपके बदलाव सेव नहीं हुए हैं।';

  @override
  String get billEntryNotSaved => 'आपने जो डाला वह सेव नहीं हुआ है।';

  @override
  String billAmountInCurrency(String currency, String budget) {
    return 'रक़म $currency में है, जो $budget की मुद्रा है';
  }

  @override
  String billChangeCurrencyTitle(String currency) {
    return 'इस बिल की मुद्रा $currency करें?';
  }

  @override
  String billChangeCurrencyEmpty(String currency) {
    return 'बिल सिर्फ़ अपनी ही मुद्रा वाले बजट से अलग रखा जाता है। रक़म $currency में डालें।';
  }

  @override
  String billChangeCurrencyAmount(String amount, String currency) {
    return 'रक़म $amount का मतलब $currency $amount होगा। ग़लत हो तो रक़म बदलें।';
  }

  @override
  String billChangeTo(String currency) {
    return '$currency करें';
  }

  @override
  String get billIntervalHint => 'कितनी बार दोहराना है, 1 या ज़्यादा डालें।';

  @override
  String get billDueDate => 'देय तारीख़';

  @override
  String get billSaved => 'सेव हो गया';

  @override
  String get billNameLabel => 'बिल का नाम';

  @override
  String get billNameHint => 'किराया, इंटरनेट…';

  @override
  String get billCurrencySubtitle => 'इस बिल की मुद्रा';

  @override
  String get billMoreOptions => 'रिमाइंडर, श्रेणी और नोट';

  @override
  String get billSaveChanges => 'बदलाव सेव करें';

  @override
  String get billCommonBillsLabel => 'आम बिल: नाम और श्रेणी भर देते हैं';

  @override
  String get billDue => 'देय';

  @override
  String get billPickDate => 'तारीख़ चुनें';

  @override
  String get billRepeats => 'दोहराना';

  @override
  String get repeatOnce => 'एक बार';

  @override
  String get billPickDueToSeeNext =>
      'अगली तारीख़ें देखने के लिए देय तारीख़ चुनें।';

  @override
  String get billPickDue => 'देय तारीख़ चुनें।';

  @override
  String billOnceOn(String date) {
    return 'एक बार, $date को।';
  }

  @override
  String billEveryWeekday(String weekday) {
    return 'हर $weekday';
  }

  @override
  String billOnTheDayOfMonth(String ordinal, String day) {
    return 'हर महीने की $day तारीख़ को';
  }

  @override
  String billEveryDayMonth(String date) {
    return 'हर साल $date';
  }

  @override
  String billRepeatHint(
    String lead,
    String first,
    String second,
    String third,
  ) {
    return '$lead: $first, फिर $second, $third।';
  }

  @override
  String get billSetAsideFromLabel => 'किस बजट से अलग रखें';

  @override
  String get billLoadingBudgets => 'बजट लोड हो रहे हैं';

  @override
  String get billBudgetsLoadFailed => 'आपके बजट लोड नहीं हो सके।';

  @override
  String get billBudgetsLoadFailedKeeps =>
      'आपके बजट लोड नहीं हो सके। बिल का बजट वही रहेगा।';

  @override
  String get billNoBudgetToLink => 'जोड़ने के लिए कोई बजट नहीं';

  @override
  String get billNoBudgetToLinkMessage =>
      'कोई बजट चालू या आने वाला नहीं है। आप यह बिल बाद में जोड़ सकते हैं।';

  @override
  String billBudgetsEndOn(int count, String names, String date, String who) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names $date को ख़त्म होते हैं, $who के देय होने से पहले।',
      one: '$names $date को ख़त्म होता है, $who के देय होने से पहले।',
    );
    return '$_temp0';
  }

  @override
  String billBudgetsEnd(int count, String names, String who) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names $who के देय होने से पहले ख़त्म होते हैं।',
      one: '$names $who के देय होने से पहले ख़त्म होता है।',
    );
    return '$_temp0';
  }

  @override
  String get billTheBill => 'बिल';

  @override
  String billNamesAnd(String rest, String last) {
    return '$rest और $last';
  }

  @override
  String billCurrencyMismatch(String budget, String currency) {
    return '$budget $currency में है, इसलिए यह बिल तब तक अलग नहीं रखा जाएगा जब तक यह $currency में न हो।';
  }

  @override
  String get billEffectEmpty =>
      'यह बिल आज की रक़म पर क्या असर डालता है, देखने के लिए रक़म और देय तारीख़ डालें।';

  @override
  String get billNotSetAsideYet => 'अभी अलग नहीं रखा।';

  @override
  String billAfterEndCantHold(String due, String budget, String end) {
    return '$due, $budget के $end को ख़त्म होने के बाद है, इसलिए $budget इसे रोककर नहीं रख सकता।';
  }

  @override
  String billTodayStays(String amount) {
    return 'आज की रक़म $amount ही रहेगी।';
  }

  @override
  String billSetAsideFromLead(String budget) {
    return '$budget से अलग रखा जाएगा।';
  }

  @override
  String billHeldFromStart(String amount, String date, String budget) {
    return '$amount $date से रोककर रखा जाएगा, जब $budget शुरू होगा। आज की रक़म नहीं बदलेगी।';
  }

  @override
  String billHeldUntilPaid(String amount) {
    return 'चुकाए जाने तक $amount रोककर रखा जाएगा।';
  }

  @override
  String billHeldPerDay(int count, String amount, String perDay) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'चुकाए जाने तक $amount रोककर रखा जाएगा, बचे $count दिनों में $perDay रोज़।',
    );
    return '$_temp0';
  }

  @override
  String billNoBudgetCoversYet(String due, String title) {
    return 'अभी कोई बजट $due को शामिल नहीं करता। जब आप बजट की अगली अवधि शुरू करें, तो $title को उससे जोड़ें।';
  }

  @override
  String billNoBudgetCoversYetIt(String due) {
    return 'अभी कोई बजट $due को शामिल नहीं करता। जब आप बजट की अगली अवधि शुरू करें, तो इसे उससे जोड़ें।';
  }

  @override
  String get billNoLongerSetAside => 'अब अलग नहीं रखा।';

  @override
  String get billNotSetAsideDot => 'अलग नहीं रखा।';

  @override
  String billStopsHolding(String budget, String amount) {
    return '$budget अब $amount रोककर नहीं रखेगा।';
  }

  @override
  String billNotHeldAnywhere(String amount) {
    return '$amount किसी बजट से रोककर नहीं रखा गया, इसलिए यह उस दिन की रक़म से जाएगा जिस दिन आप चुकाएँगे।';
  }

  @override
  String get billOverToday => 'आज ज़्यादा';

  @override
  String get billLeftToday => 'आज के लिए बचे';

  @override
  String billAbout(String amount) {
    return 'लगभग $amount';
  }

  @override
  String billEffectBecomes(String label, String was, String now) {
    return '$label, $was, अब $now';
  }

  @override
  String get billNoReminder => 'कोई रिमाइंडर नहीं';

  @override
  String billReminderAt(String when, String time) {
    return 'रिमाइंडर $when, $time बजे';
  }

  @override
  String get billReminderTimePassed => 'रिमाइंडर का समय निकल गया';

  @override
  String billDayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String get billCategoryFromName => 'नाम से श्रेणी';

  @override
  String get billRemindMe => 'मुझे याद दिलाएँ';

  @override
  String get billDefault => 'डिफ़ॉल्ट';

  @override
  String get billNoteHint => 'खाता नंबर, कंपनी, कुछ भी काम का';

  @override
  String repeatUnitWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'हफ़्ते',
    );
    return '$_temp0';
  }

  @override
  String repeatUnitMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'महीने',
    );
    return '$_temp0';
  }

  @override
  String repeatUnitYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'साल',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryWeeksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'हर $count हफ़्ते',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryMonthsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'हर $count महीने',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryYearsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'हर $count साल',
    );
    return '$_temp0';
  }

  @override
  String get billTheDayBefore => 'एक दिन पहले';

  @override
  String get billOneWeekBefore => '1 हफ़्ता पहले';

  @override
  String get billOnTheDay => 'उसी दिन';

  @override
  String get billRepeatsEvery => 'हर';

  @override
  String billRepeatEveryLabel(String unit) {
    return 'हर … $unit दोहराएँ';
  }

  @override
  String get billReminderPassed =>
      'इस रिमाइंडर का समय निकल गया है, इसलिए यह नहीं भेजा जाएगा।';

  @override
  String get categoriesInfoWhat =>
      'हर ख़र्च की एक श्रेणी होती है। जोड़ने वाली शीट और ख़र्च में \"श्रेणी के हिसाब से\" इन्हीं का इस्तेमाल करते हैं।';

  @override
  String get categoriesInfoHow =>
      'पहले से बनी श्रेणियाँ ऐप के साथ आती हैं: आप इनका नाम या आइकन बदल सकते हैं, पर इन्हें हटा नहीं सकते। आपकी जोड़ी श्रेणी तब तक हटाई जा सकती है जब तक कोई ख़र्च उसका इस्तेमाल न करे।';

  @override
  String get categoriesInfoNotes =>
      '• संग्रह में रखने से श्रेणी जोड़ते समय छिप जाती है। उसके ख़र्च उसी में रहते हैं और ख़र्च में गिने जाते हैं\n• संग्रह में रखी श्रेणी कभी भी वापस ला सकते हैं\n• कम से कम एक श्रेणी हमेशा उपलब्ध रहती है';

  @override
  String categoryDeleteTitle(String name) {
    return '$name हटाएँ?';
  }

  @override
  String get categoryDeleteMessage =>
      'कोई ख़र्च इसका इस्तेमाल नहीं करता। यह वापस नहीं लिया जा सकता।';

  @override
  String get categoryDeleteDiscards => 'आपके बिना सेव किए बदलाव भी चले जाएँगे।';

  @override
  String get categoriesLoading => 'श्रेणियाँ लोड हो रही हैं';

  @override
  String get categoriesLoadFailedTitle => 'आपकी श्रेणियाँ लोड नहीं हो सकीं';

  @override
  String get categoriesLoadFailedMessage =>
      'वे अब भी इसी फ़ोन पर हैं। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get categoriesNew => 'नई श्रेणी';

  @override
  String get categoriesAvailable => 'उपलब्ध';

  @override
  String get categoriesArchived => 'संग्रह में';

  @override
  String get categoriesArchivedNote =>
      'जोड़ते समय छिपी रहती हैं। पुराने ख़र्च इन्हीं में रहते हैं।';

  @override
  String categoryUnarchiveNamed(String name) {
    return '$name संग्रह से वापस लाएँ';
  }

  @override
  String get categoryUnarchive => 'वापस लाएँ';

  @override
  String get categoryIconPreview => 'खर्च में यह ऐसा दिखेगा';

  @override
  String get categoryIconYourCategory => 'आपकी कैटेगरी';

  @override
  String categoryIconChosen(String icon) {
    return '$icon चुना गया। बदलने के लिए कोई दूसरा चुनें।';
  }

  @override
  String get categoryIconLetterHint =>
      'जब तक आप आइकन नहीं चुनते, पहला अक्षर दिखता है।';

  @override
  String get categoryIconTypeHint =>
      'नाम लिखें, उससे मेल खाते आइकन पहले आएँगे।';

  @override
  String get categoryIconFind => 'आइकन खोजें';

  @override
  String get categoryIconClearFind => 'खोज साफ़ करें';

  @override
  String categoryIconFits(String name) {
    return '“$name” से मेल खाते';
  }

  @override
  String categoryIconFound(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$total में से $count',
    );
    return '$_temp0';
  }

  @override
  String categoryIconNoneFound(String query) {
    return '“$query” के लिए कोई आइकन नहीं';
  }

  @override
  String get categoryIconKindTravel => 'आना-जाना';

  @override
  String get categoryIconKindFood => 'खाना-पीना';

  @override
  String get categoryIconKindHome => 'घर और बिल';

  @override
  String get categoryIconKindShopping => 'ख़रीदारी और घूमना-फिरना';

  @override
  String get categoryIconKindHealth => 'सेहत और देखभाल';

  @override
  String get categoryIconKindMoney => 'पैसा, काम और पढ़ाई';

  @override
  String get categoryIconRoute => 'यात्रा';

  @override
  String get categoryIconAutoRickshaw => 'ऑटो रिक्शा';

  @override
  String get categoryIconHealth => 'सेहत';

  @override
  String categoryIconAdded(String name) {
    return '$name जोड़ दी गई। अब यह नए ख़र्च की कैटेगरी में है।';
  }

  @override
  String get categoryDiscardChangesTitle => 'बदलाव छोड़ दें?';

  @override
  String get categoryDiscardTitle => 'यह श्रेणी छोड़ दें?';

  @override
  String get categoryChangesNotSaved => 'आपके बदलाव सेव नहीं हुए हैं।';

  @override
  String get categoryEntryNotSaved => 'आपने जो डाला वह सेव नहीं हुआ है।';

  @override
  String categoryArchiveUnderOldNameIcon(String name) {
    return '$name अपने पुराने नाम और आइकन के साथ संग्रह में रखी जाएगी।';
  }

  @override
  String categoryArchiveUnderOldName(String name) {
    return '$name अपने पुराने नाम के साथ संग्रह में रखी जाएगी।';
  }

  @override
  String categoryArchiveUnderOldIcon(String name) {
    return '$name अपने पुराने आइकन के साथ संग्रह में रखी जाएगी।';
  }

  @override
  String get categoryArchiveWithoutSaving => 'बिना सेव किए संग्रह में रखें?';

  @override
  String get categoryArchive => 'संग्रह में रखें';

  @override
  String categoryCanDelete(String name) {
    return 'कोई ख़र्च $name का इस्तेमाल नहीं करता, इसलिए इसे हटाया जा सकता है।';
  }

  @override
  String categoryBuiltInArchive(String name) {
    return 'पहले से बनी श्रेणियाँ हटाई नहीं जा सकतीं। संग्रह में रखने से $name जोड़ते समय छिप जाएगी; उसके ख़र्च उसी में रहेंगे।';
  }

  @override
  String categoryUsedArchive(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$name में $count ख़र्च हैं, इसलिए इसे हटाया नहीं जा सकता। संग्रह में रखने से यह जोड़ते समय छिप जाएगी; इसके ख़र्च इसी में रहेंगे।',
    );
    return '$_temp0';
  }

  @override
  String categoryDeleteNamed(String name) {
    return '$name हटाएँ';
  }

  @override
  String categoryArchiveNamed(String name) {
    return '$name संग्रह में रखें';
  }

  @override
  String get categoryEdit => 'श्रेणी बदलें';

  @override
  String get categoryName => 'नाम';

  @override
  String get categoryEditNameAndIcon => 'नाम और आइकन बदलें';

  @override
  String categoryNameOf(String name) {
    return '$name का नाम';
  }

  @override
  String get categoryIcon => 'आइकन';

  @override
  String get categorySaveChanges => 'बदलाव सेव करें';

  @override
  String get categoryAdd => 'श्रेणी जोड़ें';

  @override
  String get categoryNotUsedYet => 'अभी इस्तेमाल नहीं हुई';

  @override
  String categoryUsedBy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ख़र्चों में इस्तेमाल',
      one: '$count ख़र्च में इस्तेमाल',
    );
    return '$_temp0';
  }

  @override
  String get categoryCustomSpoken => 'अपनी बनाई';

  @override
  String get categoryCustomBadge => 'अपनी';

  @override
  String categoryInUse(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '\"$name\" $count ख़र्चों में इस्तेमाल हुई है। इसके बजाय इसे संग्रह में रखें।',
    );
    return '$_temp0';
  }

  @override
  String get planTabPayLater => 'बाद में चुकाएँ';

  @override
  String planActiveRange(String start, String end) {
    return 'सक्रिय बजट, $start से $end तक';
  }

  @override
  String planBudgetAmount(String amount) {
    return '$amount का बजट';
  }

  @override
  String planRecorded(
    String title,
    String amount,
    String spent,
    String free,
    String daily,
  ) {
    return '$title $amount दर्ज हुआ। अब ख़र्च $spent है और ख़र्च के लिए खुला $free। आज की रक़म $daily ही रहेगी।';
  }

  @override
  String planRecordedNoTitle(
    String amount,
    String spent,
    String free,
    String daily,
  ) {
    return '$amount दर्ज हुआ। अब ख़र्च $spent है और ख़र्च के लिए खुला $free। आज की रक़म $daily ही रहेगी।';
  }

  @override
  String planRecordedShort(
    String title,
    String amount,
    String spent,
    String short,
    String daily,
  ) {
    return '$title $amount दर्ज हुआ। अब ख़र्च $spent है और ख़र्च के लिए खुली रक़म में $short कम है। आज की रक़म $daily ही रहेगी।';
  }

  @override
  String planRecordedShortNoTitle(
    String amount,
    String spent,
    String short,
    String daily,
  ) {
    return '$amount दर्ज हुआ। अब ख़र्च $spent है और ख़र्च के लिए खुली रक़म में $short कम है। आज की रक़म $daily ही रहेगी।';
  }

  @override
  String planLeftInBudget(String amount) {
    return 'इस बजट में $amount बचे';
  }

  @override
  String planOverBudget(String amount) {
    return 'इस बजट से $amount ज़्यादा';
  }

  @override
  String get planSpent => 'ख़र्च हुआ';

  @override
  String get planBillsDue => 'देय बिल';

  @override
  String get planKeptAside => 'अलग रखा';

  @override
  String get planSavingsGoal => 'बचत का लक्ष्य';

  @override
  String get planFreeToSpend => 'ख़र्च के लिए खुला';

  @override
  String get planFreeToSpendNoBills => 'ख़र्च के लिए खुला, बिल शामिल नहीं';

  @override
  String get planUnavailable => 'उपलब्ध नहीं';

  @override
  String get planNone => 'कोई नहीं';

  @override
  String get planNotSet => 'तय नहीं';

  @override
  String get planUnavailableLower => 'उपलब्ध नहीं';

  @override
  String get planNoneLower => 'कोई नहीं';

  @override
  String get planNotSetLower => 'तय नहीं';

  @override
  String planShort(String amount) {
    return '$amount कम';
  }

  @override
  String planTrackLabel(
    String budget,
    String spent,
    String bills,
    String kept,
    String savings,
    String free,
  ) {
    return '$budget में से: ख़र्च $spent, देय बिल $bills, अलग रखा $kept, बचत का लक्ष्य $savings, ख़र्च के लिए खुला $free';
  }

  @override
  String planTrackLabelNoBills(
    String budget,
    String spent,
    String bills,
    String kept,
    String savings,
    String free,
  ) {
    return '$budget में से: ख़र्च $spent, देय बिल $bills, अलग रखा $kept, बचत का लक्ष्य $savings, ख़र्च के लिए खुला, बिल शामिल नहीं, $free';
  }

  @override
  String get planHowWorkedOut => 'यह कैसे निकाला गया';

  @override
  String get planFreeToSpendADay => 'रोज़ ख़र्च के लिए खुला';

  @override
  String get planNotActiveTitle => 'आपका सक्रिय बजट नहीं';

  @override
  String planNotActive(String active, String name) {
    return 'आज और ख़र्च $active को दिखाते हैं। उसे वहाँ देखने और उसमें ख़र्च जोड़ने के लिए $name को सक्रिय बनाएँ।';
  }

  @override
  String planNotActiveNoActive(String name) {
    return 'आज और ख़र्च सक्रिय बजट को दिखाते हैं। उसे वहाँ देखने और उसमें ख़र्च जोड़ने के लिए $name को सक्रिय बनाएँ।';
  }

  @override
  String planDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन बचे, आज समेत',
    );
    return '$_temp0';
  }

  @override
  String get planEditBudget => 'बजट बदलें';

  @override
  String get planStartNewPeriod => 'बजट की नई अवधि शुरू करें';

  @override
  String get planPaidEarly => 'पैसे जल्दी मिल गए? बजट की नई अवधि शुरू करें';

  @override
  String get planOtherBudgets => 'दूसरे बजट';

  @override
  String get planAllBudgets => 'सभी बजट';

  @override
  String get planNoOtherBudgets => 'कोई दूसरा बजट न चल रहा है, न आने वाला है।';

  @override
  String planOtherAmount(String amount) {
    return '$amount, अलग से निकाला गया';
  }

  @override
  String get planADay => 'रोज़';

  @override
  String planAmountADay(String amount) {
    return '$amount रोज़';
  }

  @override
  String planOwedOnTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' $count खातों पर बकाया',
    );
    return '$_temp0';
  }

  @override
  String planMonthMeta(String month, String added, String paid) {
    return '$month में आपने $added जोड़े और $paid चुकाए। कुछ भी बाक़ी नहीं है।';
  }

  @override
  String planMonthMetaOverdue(
    String month,
    String added,
    String paid,
    String overdue,
  ) {
    return '$month में आपने $added जोड़े और $paid चुकाए। $overdue की देर हो चुकी है।';
  }

  @override
  String get planTabsLabel => 'खाते';

  @override
  String get planAlreadyCountedWhenBought => 'ख़रीदते समय ही गिना गया';

  @override
  String planTabKind(String category, String rhythm) {
    return '$category, चुकता $rhythm';
  }

  @override
  String get planTabFoodDining => 'खाना-पीना';

  @override
  String get planTabGroceries => 'किराना';

  @override
  String get planTabShopping => 'ख़रीदारी';

  @override
  String get planTabPersonal => 'निजी';

  @override
  String get planTabOther => 'अन्य';

  @override
  String get planRhythmWhenAsked => 'माँगे जाने पर';

  @override
  String get planRhythmEveryDay => 'हर दिन';

  @override
  String planRhythmEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'हर $count दिन में',
    );
    return '$_temp0';
  }

  @override
  String get planRhythmMonthly => 'हर महीने';

  @override
  String get planRhythmManual => 'आपके चुने दिन';

  @override
  String planBranchLabel(String name) {
    return '$name: तारीख़ के क्रम में बकाया, चुकता करने के दिन तक';
  }

  @override
  String planFromBefore(String month) {
    return '$month से पहले का';
  }

  @override
  String get planOwedAtStart => 'अवधि शुरू होते समय बकाया';

  @override
  String planPurchaseSub(String day, String category) {
    return '$day, $category';
  }

  @override
  String planNoPurchases(String month) {
    return '$month में कोई ख़रीदारी नहीं';
  }

  @override
  String get planNothingAdded => 'इस अवधि में कुछ नहीं जोड़ा';

  @override
  String get planSettleUp => 'चुकता करें';

  @override
  String planSettleUpFor(String tab) {
    return '$tab चुकता करें';
  }

  @override
  String planSettleUpAmount(String amount) {
    return '$amount चुकता करें';
  }

  @override
  String planSettleUpForAmount(String tab, String amount) {
    return '$tab चुकता करें, $amount';
  }

  @override
  String planSettledNotice(String tab, String amount) {
    return '$tab चुकता हुआ, $amount।';
  }

  @override
  String get planPaidOff => 'चुका दिया';

  @override
  String planSettleToday(String day) {
    return '$day, आज';
  }

  @override
  String planSettleTomorrow(String day) {
    return '$day, कल';
  }

  @override
  String planSettleInDays(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$day, $count दिन में',
    );
    return '$_temp0';
  }

  @override
  String planOverdue(String amount) {
    return '$amount की देर हो चुकी है।';
  }

  @override
  String get planNoDay => 'बकाया, चुकता करने का कोई दिन नहीं';

  @override
  String get planPayWhenAsked => 'माँगे जाने पर चुकाएँ';

  @override
  String get planSetDate => 'चुकता करने की अगली तारीख़ तय करें';

  @override
  String get planInCredit => 'आपका पैसा बाक़ी है';

  @override
  String get planPaidAhead => 'पहले से चुकाया';

  @override
  String get planSettled => 'चुकता';

  @override
  String get planNothingOwed => 'कुछ बकाया नहीं';

  @override
  String get planNewTab => 'नया खाता';

  @override
  String get budgetStillOnDevice =>
      'यह अब भी इसी फ़ोन पर है। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String budgetFailedTryAgain(String message) {
    return '$message फिर से कोशिश करें।';
  }

  @override
  String budgetNowActive(String name) {
    return '$name अब आपका सक्रिय बजट है';
  }

  @override
  String get budgetActivateFailed => 'यह बजट सक्रिय नहीं हो सका।';

  @override
  String budgetArchiveBillsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'इससे चुकाए जाने वाले $count बिना चुकाए बिल तब तक अलग नहीं रखे जाएँगे, जब तक आप उन्हें किसी दूसरे बजट से नहीं जोड़ते।',
      one:
          'इससे चुकाया जाने वाला $count बिना चुकाया बिल तब तक अलग नहीं रखा जाएगा, जब तक आप उसे किसी दूसरे बजट से नहीं जोड़ते।',
    );
    return '$_temp0';
  }

  @override
  String get budgetArchiveTitle => 'यह बजट संग्रह में रखें?';

  @override
  String budgetArchiveMessage(String name) {
    return '\"$name\" संग्रह में रखा जाएगा; इसके ख़र्च बने रहेंगे।';
  }

  @override
  String get budgetArchive => 'संग्रह में रखें';

  @override
  String get budgetUnarchive => 'संग्रह से निकालें';

  @override
  String get budgetArchived => 'बजट संग्रह में रखा गया';

  @override
  String budgetArchivedSwitched(String name) {
    return 'बजट संग्रह में रखा गया। अब $name सक्रिय है।';
  }

  @override
  String get budgetArchiveFailed => 'बजट संग्रह में नहीं रखा जा सका।';

  @override
  String budgetUnarchived(String name) {
    return '$name संग्रह से निकाला गया';
  }

  @override
  String get budgetUnarchiveFailed => 'बजट संग्रह से नहीं निकाला जा सका।';

  @override
  String budgetCopyName(String name) {
    return '$name (कॉपी)';
  }

  @override
  String budgetCreatedNamed(String name) {
    return '\"$name\" बन गया';
  }

  @override
  String get budgetDuplicateFailed => 'बजट की कॉपी नहीं बन सकी।';

  @override
  String budgetDeleteTabsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'बाद में चुकाने वाले खातों की $count ख़रीदारियाँ उनके खातों से हट जाएँगी; उन पर चुकाई रक़म दूसरी ख़रीदारियों में जाएगी या जमा रहेगी।',
      one:
          'बाद में चुकाने वाले खाते की $count ख़रीदारी उसके खाते से हट जाएगी; उस पर चुकाई रक़म दूसरी ख़रीदारियों में जाएगी या जमा रहेगी।',
    );
    return '$_temp0';
  }

  @override
  String budgetDeleteBillsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'इससे चुकाए जाने वाले $count बिल अब किसी बजट से नहीं जुड़े रहेंगे।',
      one: 'इससे चुकाया जाने वाला $count बिल अब किसी बजट से नहीं जुड़ा रहेगा।',
    );
    return '$_temp0';
  }

  @override
  String get budgetDeleteNoNext =>
      'जब तक आप नया बजट नहीं बनाते, होम पर कोई बजट नहीं होगा।';

  @override
  String budgetDeleteSwitchTo(String name) {
    return 'होम \"$name\" पर चला जाएगा।';
  }

  @override
  String get budgetDeleted => 'बजट मिटाया गया';

  @override
  String budgetDeletedSwitched(String name) {
    return 'बजट मिटाया गया। अब $name सक्रिय है।';
  }

  @override
  String get budgetDeleteFailed => 'बजट मिटाया नहीं जा सका।';

  @override
  String get budgetMoreActions => 'और विकल्प';

  @override
  String get budgetDuplicate => 'कॉपी बनाएँ';

  @override
  String get budgetReferenceTitle => 'रात का खाना';

  @override
  String get budgetMakeActiveSpoken => 'इसे सक्रिय बजट बनाएँ';

  @override
  String get budgetAddExpense => 'ख़र्च जोड़ें';

  @override
  String get budgetLoadFailedTitle => 'यह बजट लोड नहीं हो सका';

  @override
  String get budgetNotFound => 'बजट नहीं मिला';

  @override
  String get budgetNotFoundMessage => 'हो सकता है इसे मिटा दिया गया हो।';

  @override
  String get budgetBackToBudgets => 'बजट पर वापस जाएँ';

  @override
  String get budgetArchiveActiveTitle => 'अपना सक्रिय बजट संग्रह में रखें?';

  @override
  String budgetArchiveActiveMessage(String name) {
    return '\"$name\" संग्रह में रखा जाएगा; इसके ख़र्च बने रहेंगे। जब तक आप दूसरा बजट नहीं चुनते, आज और ख़र्च इसी को दिखाते रहेंगे, और संग्रह में रखे बजट के लिए आज पर आज का सुरक्षित ख़र्च नहीं दिखता।';
  }

  @override
  String budgetArchiveAndSwitch(String name) {
    return 'संग्रह में रखें और $name पर जाएँ';
  }

  @override
  String get budgetDuplicateTitle => 'बजट की कॉपी बनाएँ';

  @override
  String get budgetDuplicateNameLabel => 'नए बजट का नाम';

  @override
  String budgetDuplicateSameDates(String dates) {
    return 'वही तारीख़ें: $dates। इसके ख़त्म होने के बाद आगे बढ़ने के लिए, इसके बजाय «बजट की नई अवधि शुरू करें» इस्तेमाल करें।';
  }

  @override
  String get budgetStartTodayInstead => 'इसके बजाय आज ही शुरू करें';

  @override
  String budgetUnderAtClose(String amount) {
    return 'बंद होते समय $amount कम';
  }

  @override
  String budgetOverAtClose(String amount) {
    return 'बंद होते समय $amount ज़्यादा';
  }

  @override
  String get budgetAverageADay => 'रोज़ का औसत';

  @override
  String get budgetNotLinked => 'जुड़े नहीं';

  @override
  String get budgetTodaysSafe => 'आज का सुरक्षित ख़र्च';

  @override
  String budgetRan(String dates) {
    return '$dates चला।';
  }

  @override
  String budgetStartsIn(String when, String range) {
    return '$when शुरू होगा। $range चलेगा।';
  }

  @override
  String budgetOverIts(String days) {
    return 'अपने $days में';
  }

  @override
  String budgetNextWithSetAsides(
    String next,
    String amount,
    String owner,
    String name,
  ) {
    return '$next: $amount, $name की अलग रखी रक़मों और बिना चुकाए बिलों के साथ।';
  }

  @override
  String budgetNextWithBills(
    String next,
    String amount,
    String owner,
    String name,
  ) {
    return '$next: $amount, $name के बिना चुकाए बिलों के साथ।';
  }

  @override
  String get budgetStartsTodayUnless =>
      'आज शुरू होगा, जब तक आप कोई दूसरा दिन न चुनें।';

  @override
  String get budgetYouPickStart => 'यह कब शुरू हो, आप चुनें।';

  @override
  String budgetFreeFrom(String amount, String date) {
    return '$date से $amount ख़र्च के लिए खुले';
  }

  @override
  String budgetTodayFollows(String name, String day) {
    return '$day से आज $name को दिखाएगा।';
  }

  @override
  String budgetStartsOn(String name, String day) {
    return '$name $day को शुरू होगा।';
  }

  @override
  String budgetStaysUntilEnds(String active, String name, String day) {
    return '$active ख़त्म होने तक सक्रिय रहेगा। $day से आज $name को दिखाएगा।';
  }

  @override
  String budgetStaysActive(String active) {
    return '$active आपका सक्रिय बजट बना रहेगा।';
  }

  @override
  String budgetBillOnDate(String title, String date) {
    return '$title $date';
  }

  @override
  String budgetNotLinkedSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बिल, अलग नहीं रखे',
    );
    return '$_temp0';
  }

  @override
  String budgetFirstDaySub(String date) {
    return '$date को, अगर तब तक कुछ न बदले';
  }

  @override
  String budgetClosedTrackOver(
    String budget,
    String spent,
    String left,
    String name,
  ) {
    return '$budget में से: ख़र्च $spent, फिर $name बंद होते समय $left ज़्यादा';
  }

  @override
  String budgetClosedTrackLeft(
    String budget,
    String spent,
    String left,
    String name,
  ) {
    return '$budget में से: ख़र्च $spent, फिर $name बंद होते समय $left बचे';
  }

  @override
  String budgetNotStartedTrack(
    String budget,
    String date,
    String bills,
    String kept,
    String savings,
    String free,
  ) {
    return '$budget में से, $date से: देय बिल $bills, अलग रखा $kept, बचत का लक्ष्य $savings, फिर $free ख़र्च के लिए खुले, टूटी रेखा में क्योंकि यह अभी शुरू नहीं हुआ';
  }

  @override
  String get budgetForecastNotRunning => 'बजट चलने पर अनुमान शुरू होगा।';

  @override
  String budgetStartsDay(String date) {
    return '$date से शुरू';
  }

  @override
  String budgetEndedDay(String date) {
    return '$date को ख़त्म हुआ';
  }

  @override
  String get budgetArchivedLabel => 'संग्रह में';

  @override
  String get budgetCantWorkOut => 'निकाला नहीं जा सकता';

  @override
  String get budgetSomeCant => 'कुछ आँकड़े निकाले नहीं जा सकते';

  @override
  String get budgetTryingAgain => 'फिर से कोशिश हो रही है…';

  @override
  String budgetTriedAt(String time) {
    return '$time पर फिर कोशिश की। अब भी निकाला नहीं जा सकता।';
  }

  @override
  String budgetCantWorkOutWhy(String owner, String name) {
    return 'देय बिल, ख़र्च के लिए खुला और आज का सुरक्षित ख़र्च निकालने के लिए $name के आँकड़े चाहिए, और वे पढ़े नहीं जा सके। बाक़ी वही है जो दर्ज हुआ था।';
  }

  @override
  String budgetRanFromTo(String start, String end) {
    return '$start से $end तक चला';
  }

  @override
  String budgetRunsFromTo(String start, String end) {
    return '$start से $end तक चलेगा';
  }

  @override
  String budgetFromTo(String start, String end) {
    return '$start से $end तक';
  }

  @override
  String budgetExpenseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ख़र्च',
    );
    return '$_temp0';
  }

  @override
  String get budgetNothingSetAside => 'इससे कुछ भी अलग नहीं रखा जाता।';

  @override
  String budgetExpensesKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इसके $count ख़र्च बने रहते हैं और इससे कुछ भी अलग नहीं रखा जाता।',
    );
    return '$_temp0';
  }

  @override
  String get budgetUnarchiveToRecord =>
      'फिर से ख़र्च दर्ज करने के लिए इसे संग्रह से निकालें।';

  @override
  String get budgetReportsKeepsIt => 'रिपोर्ट इसे पिछले बजट में रखती है।';

  @override
  String budgetUnarchiveName(String name) {
    return '$name संग्रह से निकालें';
  }

  @override
  String budgetSeeInReports(String name) {
    return '$name रिपोर्ट में देखें';
  }

  @override
  String budgetTrackOver(String budget, String spent, String left) {
    return '$budget में से: ख़र्च $spent, फिर $left ज़्यादा';
  }

  @override
  String budgetTrackLeft(String budget, String spent, String left) {
    return '$budget में से: ख़र्च $spent, फिर $left बचे';
  }

  @override
  String budgetUnknownTrack(
    String budget,
    String spent,
    String kept,
    String savings,
  ) {
    return '$budget में से: ख़र्च $spent, अलग रखा $kept, बचत का लक्ष्य $savings। देय बिल और ख़र्च के लिए खुला निकाला नहीं जा सकता';
  }

  @override
  String get budgetFormNewTitle => 'नया बजट';

  @override
  String get budgetFormNextTitle => 'अगली अवधि';

  @override
  String get budgetFormName => 'नाम';

  @override
  String get budgetFormNameHint => 'जैसे निजी, यात्रा, शादी';

  @override
  String get budgetFormTotal => 'कुल रक़म';

  @override
  String get budgetFormDaily => 'रोज़ की रक़म';

  @override
  String get budgetFormByDay => 'रोज़ की रक़म से निकालें';

  @override
  String get budgetFormByTotal => 'इसके बजाय कुल रक़म डालें';

  @override
  String get budgetFormSavedAsTotal => 'बजट की रक़म के रूप में सेव होगी';

  @override
  String get budgetFormDates => 'तारीख़ें';

  @override
  String get budgetFormStarts => 'शुरू';

  @override
  String get budgetFormEnds => 'ख़त्म';

  @override
  String get budgetFormTo => 'से';

  @override
  String get budgetFormSetAsideHint =>
      'दोनों वैकल्पिक। ये पहले अलग रखे जाते हैं, इसलिए रोज़ की रक़म में नहीं आते।';

  @override
  String get budgetFormLook => 'रूप और नोट';

  @override
  String get budgetFormLookHint =>
      'वैकल्पिक। सूचियों में बजट पहचानने में मदद करता है।';

  @override
  String get budgetFormNotes => 'नोट';

  @override
  String get budgetFormNotesHint => 'इस बजट के बारे में याद रखने लायक कुछ भी';

  @override
  String get budgetFormCreate => 'बजट बनाएँ';

  @override
  String get budgetFormSave => 'बदलाव सेव करें';

  @override
  String budgetFormDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन, पहला और आख़िरी शामिल',
      one: '$count दिन',
    );
    return '$_temp0';
  }

  @override
  String budgetFormDaysLike(String days, String name) {
    return '$days, $name जितने';
  }

  @override
  String budgetFormRestartedSame(int count, String name, String passed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'आज से, $name जितना लंबा: $count दिन। इसकी अगली तारीख़ें, $passed, बीत चुकी हैं।',
    );
    return '$_temp0';
  }

  @override
  String budgetFormRestartedMonth(String name, String passed) {
    return 'आज से, एक महीना, $name की तरह। इसकी अगली तारीख़ें, $passed, बीत चुकी हैं।';
  }

  @override
  String budgetFormCopiedFrom(String name) {
    return '$name से कॉपी किया: रक़म, मुद्रा, अलग रखी रक़में और रूप। तारीख़ें इसके ख़त्म होने के बाद से चलती हैं।';
  }

  @override
  String budgetFormCopiedFromToday(String name) {
    return '$name से कॉपी किया: रक़म, मुद्रा, अलग रखी रक़में और रूप। तारीख़ें आज से शुरू होती हैं।';
  }

  @override
  String budgetFormIconName(String name) {
    return '$name आइकन';
  }

  @override
  String budgetFormColourName(String name) {
    return '$name रंग';
  }

  @override
  String get budgetFormANote => 'एक नोट';

  @override
  String get budgetFormLookNothing => 'कोई आइकन, रंग या नोट नहीं';

  @override
  String budgetFormSameAs(String name, String what) {
    return '$name जैसा: $what';
  }

  @override
  String get budgetFormRegionLabel => 'यह बजट क्या देता है';

  @override
  String get budgetFormKickerAfter => 'सेव करने के बाद आज का सुरक्षित ख़र्च';

  @override
  String get budgetFormKickerFirstDay => 'इसके पहले दिन का सुरक्षित ख़र्च';

  @override
  String get budgetFormTodayWord => 'आज';

  @override
  String budgetFormFigureToday(String amount) {
    return 'आज $amount';
  }

  @override
  String get budgetFormLeftToday => 'आज बचे';

  @override
  String budgetFormAbout(String amount) {
    return 'लगभग $amount';
  }

  @override
  String budgetFormWas(String amount) {
    return 'पहले $amount';
  }

  @override
  String get budgetFormWaitAmount =>
      'यह बजट रोज़ कितना देता है, देखने के लिए रक़म डालें।';

  @override
  String get budgetFormWaitDates =>
      'इसे देखने के लिए शुरू के बाद की कोई आख़िरी तारीख़ चुनें।';

  @override
  String get budgetFormWaitCurrency => 'मुद्रा सेव हो सकने पर दिखेगा।';

  @override
  String get budgetFormCantWorkOut =>
      'इस बजट का आज का सुरक्षित ख़र्च अभी निकाला नहीं जा सकता।';

  @override
  String get budgetFormBillsUnavailable =>
      'बिल पढ़े नहीं जा सके, इसलिए यहाँ अभी कोई अलग नहीं रखा गया।';

  @override
  String budgetFormFreeOver(String amount, String days) {
    return '$days में $amount ख़र्च के लिए खुले';
  }

  @override
  String budgetFormDraftTrack(String track, String days) {
    return '$track, $days में, हर दिन एक निशान';
  }

  @override
  String get budgetFormArchived =>
      'संग्रह में है, इसलिए इसका आज का सुरक्षित ख़र्च नहीं है। फिर से ख़र्च दर्ज करने के लिए इसे संग्रह से निकालें।';

  @override
  String budgetFormEnded(String date) {
    return '$date को ख़त्म हुआ, इसलिए इसका आज का सुरक्षित ख़र्च नहीं है।';
  }

  @override
  String budgetFormNotLinkedOne(String bill, String date) {
    return '$bill, $date को देय, किसी बजट में अलग नहीं रखा गया। अगर यह बजट इसे चुकाएगा, तो इसे योजना → बिल में जोड़ें।';
  }

  @override
  String budgetFormNotLinkedMany(String bills) {
    return '$bills इसकी तारीख़ों में आते हैं। अभी कोई बजट इन्हें अलग नहीं रखता, इसलिए ये इस रक़म से नहीं घटाए जाते।';
  }

  @override
  String get budgetFormStartsTodayActive =>
      'आज शुरू होता है, इसलिए यह आपका सक्रिय बजट बनेगा।';

  @override
  String get budgetFormRunsTodayActive =>
      'आज चल रहा है, इसलिए यह आपका सक्रिय बजट बनेगा।';

  @override
  String get budgetFormNoneRunsActive =>
      'आज कोई बजट नहीं चल रहा, इसलिए यह आपका सक्रिय बजट बनेगा।';

  @override
  String budgetFormStaysForNow(String day, String active) {
    return '$day को शुरू होगा, इसलिए अभी $active ही आपका सक्रिय बजट रहेगा।';
  }

  @override
  String budgetFormStaysThisBudget(String day, String active) {
    return '$day को शुरू होगा, इसलिए $active ही आपका सक्रिय बजट रहेगा। तब आप इस बजट को सक्रिय बना सकते हैं।';
  }

  @override
  String budgetFormStaysMakeActive(String day, String active, String name) {
    return '$day को शुरू होगा, इसलिए $active ही आपका सक्रिय बजट रहेगा। तब आप $name को सक्रिय बना सकते हैं।';
  }

  @override
  String get budgetFormCurrencyLocked => 'मुद्रा नहीं बदल सकती';

  @override
  String get budgetFormRelabelTitle => 'ख़र्चों की रक़म वही रहेगी';

  @override
  String get budgetFormBillsLeftOut => 'कुछ बिल छूट गए';

  @override
  String get budgetFormNotTodayTitle => 'यह बजट आज नहीं चलेगा';

  @override
  String get budgetFormNotTodayBody =>
      'यह आपका सक्रिय बजट है, इसलिए जब तक आज कोई बजट नहीं चलता, होम पर आज का सुरक्षित ख़र्च नहीं दिखेगा।';

  @override
  String get budgetFormExcludedBody =>
      'ये इसी बजट में रहेंगे, पर ख़र्च हुआ, इस बजट में बचे या आज के सुरक्षित ख़र्च में नहीं गिने जाएँगे।';

  @override
  String budgetFormDateSpoken(String label, String date) {
    return '$label $date। बदलें';
  }

  @override
  String budgetFormDateSpokenError(String label, String date, String error) {
    return '$label $date। $error बदलें';
  }

  @override
  String get budgetFormDiscardChanges => 'बदलाव छोड़ दें?';

  @override
  String get budgetFormDiscardNew => 'यह बजट छोड़ दें?';

  @override
  String get budgetFormChangesNotSaved => 'आपके बदलाव सेव नहीं हुए हैं।';

  @override
  String get budgetFormEntryNotSaved => 'आपने जो डाला, वह सेव नहीं हुआ है।';

  @override
  String budgetFormRelabelAll(String currency) {
    return 'इस बजट के ख़र्चों की रक़म वही रहेगी और $currency में गिनी जाएगी। कुछ भी बदला नहीं जाता।';
  }

  @override
  String budgetFormRelabel(int count, String currency) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'इस बजट के $count ख़र्चों की रक़म वही रहेगी और $currency में गिनी जाएगी। कुछ भी बदला नहीं जाता।',
    );
    return '$_temp0';
  }

  @override
  String budgetFormChangeCurrencyTitle(String currency) {
    return 'मुद्रा बदलकर $currency करें?';
  }

  @override
  String budgetFormChangeCurrencyMessage(
    String relabel,
    String example,
    String after,
    String from,
    String currency,
  ) {
    return '$relabel $example का ख़र्च $after दिखेगा। इन रक़मों को $from में रखने के लिए, इसके बजाय $currency में नया बजट शुरू करें।';
  }

  @override
  String get budgetFormChangeCurrency => 'मुद्रा बदलें';

  @override
  String budgetFormKeepCurrency(String currency) {
    return '$currency रखें';
  }

  @override
  String budgetFormSumDaily(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount रोज़ × $count दिन',
    );
    return '$_temp0';
  }

  @override
  String budgetFormSumKept(String amount) {
    return '$amount अलग रखे';
  }

  @override
  String budgetFormSumSavings(String amount) {
    return '$amount बचत';
  }

  @override
  String budgetFormOutsideDates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ख़र्च इन तारीख़ों से बाहर हैं',
    );
    return '$_temp0';
  }

  @override
  String budgetFormSetAsideAll(String total, String of) {
    return 'ये दोनों मिलकर $of में से $total अलग रखते हैं, इसलिए ख़र्च के लिए कुछ नहीं बचेगा।';
  }

  @override
  String budgetFormBillsOtherCurrency(int count, String codes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count जुड़े बिल $codes में हैं और जब तक आप उन्हें अपडेट नहीं करते, गिने नहीं जाएँगे।',
      one:
          '$count जुड़ा बिल $codes में है और जब तक आप उसे अपडेट नहीं करते, गिना नहीं जाएगा।',
    );
    return '$_temp0';
  }

  @override
  String get budgetFormStartDateHelp => 'बजट शुरू होने की तारीख़';

  @override
  String get budgetFormEndDateHelp => 'बजट ख़त्म होने की तारीख़';

  @override
  String budgetFormKeepCurrencyToSave(String currency) {
    return 'सेव करने के लिए यह बजट $currency में ही रखें।';
  }

  @override
  String get budgetFormCreatedActive => 'बजट बना और सक्रिय हुआ';

  @override
  String get budgetFormUpdated => 'बजट अपडेट हुआ';

  @override
  String get budgetFormCreated => 'बजट बन गया';

  @override
  String get budgetFormSaveFailed =>
      'आपके बदलाव सेव नहीं हो सके। फिर से कोशिश करें।';

  @override
  String get budgetFormCreateFailed => 'बजट नहीं बन सका। फिर से कोशिश करें।';

  @override
  String budgetFormActivateFailed(String name) {
    return '$name सक्रिय नहीं हो सका। उसकी जानकारी से फिर कोशिश करें।';
  }

  @override
  String get budgetFormOpenFailed => 'यह बजट खुल नहीं सका';

  @override
  String get budgetFormStartBudget => 'बजट शुरू करें';

  @override
  String budgetFormStartNamed(String name) {
    return '$name शुरू करें';
  }

  @override
  String get budgetFormCurrencySheet => 'इस बजट की मुद्रा';

  @override
  String get budgetFormNothingFree => 'ख़र्च के लिए कुछ नहीं बचा';

  @override
  String get budgetNewChangeAmount => 'रक़म या अलग रखी रक़में बदलें';

  @override
  String get budgetNewBillsSetAside => 'अलग रखे बिल';

  @override
  String get budgetNewUnavailable =>
      'नई अवधि निकाली नहीं जा सकी। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String budgetNewAskStarts(String name, String date) {
    return '$name $date को शुरू होगा। नई अवधि कब शुरू हो?';
  }

  @override
  String budgetNewAskEnded(String name, String date) {
    return '$name $date को ख़त्म हुआ। नई अवधि कब शुरू हो?';
  }

  @override
  String budgetNewAskRuns(String name, String date) {
    return '$name $date तक चलेगा। नई अवधि कब शुरू हो?';
  }

  @override
  String budgetNewAfter(String name, String date) {
    return '$name के बाद, $date';
  }

  @override
  String budgetNewToday(String date) {
    return 'आज, $date';
  }

  @override
  String budgetNewFromDayAfter(String date, String name) {
    return '$date से, $name के अगले दिन से';
  }

  @override
  String budgetNewAsPlanned(String date) {
    return '$date को, जैसा तय था';
  }

  @override
  String budgetNewKeepsLast(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name के आख़िरी $count दिन उसी में रहेंगे।',
      one: '$name का आख़िरी दिन उसी में रहेगा।',
    );
    return '$_temp0';
  }

  @override
  String budgetNewEndsEarly(String name, String date, String next) {
    return '$name $date को ख़त्म होगा। आज आप जो भी जोड़ेंगे, वह $next में जाएगा।';
  }

  @override
  String budgetNewEndsEarlyLeft(
    String name,
    String date,
    String left,
    String next,
  ) {
    return '$name $date को $left बचाकर ख़त्म होगा। आज आप जो भी जोड़ेंगे, वह $next में जाएगा।';
  }

  @override
  String budgetNewEndsEarlyOver(
    String name,
    String date,
    String left,
    String next,
  ) {
    return '$name $date को $left ज़्यादा पर ख़त्म होगा। आज आप जो भी जोड़ेंगे, वह $next में जाएगा।';
  }

  @override
  String budgetNewCoversSince(String name) {
    return 'इसमें $name ख़त्म होने के बाद के दिन आते हैं।';
  }

  @override
  String budgetNewRuns(String start, String end) {
    return 'यह $start – $end चलेगा।';
  }

  @override
  String budgetNewNothingChanges(String date) {
    return 'कुछ नहीं बदलता। यह $date को शुरू होगा।';
  }

  @override
  String budgetNewDayAfterEnded(String name) {
    return '$name ख़त्म होने के अगले दिन।';
  }

  @override
  String budgetNewSetUpFor(String name, String date) {
    return '$date के लिए $name तैयार करें';
  }

  @override
  String budgetNewStartToday(String name) {
    return '$name आज शुरू करें';
  }

  @override
  String budgetNewKeep(String date) {
    return '$date ही रखें';
  }

  @override
  String budgetNewMonthAfter(String name) {
    return '$name के बाद का महीना';
  }

  @override
  String budgetNewSameSetAsides(String name) {
    return '$name जैसी ही अलग रखी रक़में';
  }

  @override
  String budgetNewSameAs(String name) {
    return '$name जैसा ही';
  }

  @override
  String budgetNewSpan(String start, String end) {
    return '$start – $end';
  }

  @override
  String budgetNewOnDay(String date) {
    return '$date को';
  }

  @override
  String budgetNewFigureSpoken(String label, String figure, String when) {
    return '$label $figure $when';
  }

  @override
  String budgetNewSetUp(String name, String date) {
    return '$name $date के लिए तैयार है।';
  }

  @override
  String get budgetTargetAboveZero => 'शून्य से ज़्यादा रक़म डालें।';

  @override
  String budgetTargetBelowMax(String max) {
    return 'बजट की रक़म $max से कम होनी चाहिए।';
  }

  @override
  String get budgetTargetZeroOrMore => 'शून्य या उससे ज़्यादा रक़म डालें।';

  @override
  String budgetTargetNotAboveBudget(String amount) {
    return 'बजट की रक़म, $amount, से ज़्यादा नहीं हो सकता।';
  }

  @override
  String get budgetTargetSaved => 'आज का सुरक्षित ख़र्च अपडेट हुआ।';

  @override
  String budgetTargetSavedToday(String today) {
    return 'आज का सुरक्षित ख़र्च अपडेट हुआ। आज $today।';
  }

  @override
  String budgetTargetSavedTomorrow(String today, String tomorrow) {
    return 'आज का सुरक्षित ख़र्च अपडेट हुआ। आज $today, कल से लगभग $tomorrow।';
  }

  @override
  String get budgetTargetNoChange => 'कोई बदलाव नहीं';

  @override
  String budgetTargetUpADay(String amount) {
    return '+$amount रोज़';
  }

  @override
  String budgetTargetDownADay(String amount) {
    return '−$amount रोज़';
  }

  @override
  String budgetTargetMoreFromTomorrow(String amount) {
    return 'कल से रोज़ $amount ज़्यादा';
  }

  @override
  String budgetTargetLessFromTomorrow(String amount) {
    return 'कल से रोज़ $amount कम';
  }

  @override
  String get budgetTargetSavingsHelp =>
      'वह पैसा जो आप आख़िर में बचा हुआ चाहते हैं';

  @override
  String get budgetTargetKeptHelp =>
      'इस बजट का वह पैसा जिसे आप गिनना नहीं चाहते';

  @override
  String get budgetTargetAmount => 'बजट की रक़म';

  @override
  String budgetTargetWas(String amount) {
    return 'पहले $amount';
  }

  @override
  String get budgetTargetEndDate => 'आख़िरी तारीख़';

  @override
  String budgetTargetEndWas(String date, String was) {
    return '$date, पहले $was';
  }

  @override
  String budgetTargetEndMoreDays(String date) {
    return '$date · ज़्यादा दिन, आज की रक़म कम';
  }

  @override
  String get budgetTargetSaveFailed => 'बदलाव सेव नहीं हो सका';

  @override
  String get budgetTargetNumbersKept =>
      'आपके आँकड़े अब भी यहीं हैं। फिर से कोशिश करें।';

  @override
  String get budgetTargetApplying => 'लागू हो रहा है…';

  @override
  String get budgetTargetTitle => 'आज का सुरक्षित ख़र्च बदलें';

  @override
  String get budgetTargetOverBudgetTail => ', बजट से ज़्यादा';

  @override
  String budgetTargetRowSame(String label, String amount) {
    return '$label: $amount, बिना बदलाव';
  }

  @override
  String budgetTargetRowChange(String label, String from, String to) {
    return '$label: $from से $to';
  }

  @override
  String budgetTargetRowChangeOver(String label, String from, String to) {
    return '$label: $from से $to, बजट से ज़्यादा';
  }

  @override
  String get budgetTargetFromTomorrow => 'कल से';

  @override
  String get budgetTargetADay => 'रोज़';

  @override
  String get budgetIconPersonal => 'निजी';

  @override
  String get budgetIconFamily => 'परिवार';

  @override
  String get budgetIconVacation => 'छुट्टी';

  @override
  String get budgetIconWedding => 'शादी';

  @override
  String get budgetIconBusiness => 'कारोबार';

  @override
  String get budgetIconTravel => 'यात्रा';

  @override
  String get budgetIconHome => 'घर';

  @override
  String get budgetColourPlum => 'आलूबुख़ारा';

  @override
  String get budgetColourBerry => 'बेरी';

  @override
  String get budgetColourBrown => 'भूरा';

  @override
  String get budgetColourMoss => 'काई हरा';

  @override
  String get budgetColourPetrol => 'पेट्रोल नीला';

  @override
  String get budgetColourSlate => 'स्लेटी';

  @override
  String get budgetLastDay => 'आख़िरी दिन';

  @override
  String budgetDaysMoreEach(String amount) {
    return '+$amount हर दिन';
  }

  @override
  String budgetDaysLessEach(String amount) {
    return '−$amount हर दिन';
  }

  @override
  String budgetDaysMoreEachSpoken(String amount) {
    return 'हर दिन $amount ज़्यादा';
  }

  @override
  String budgetDaysLessEachSpoken(String amount) {
    return 'हर दिन $amount कम';
  }

  @override
  String budgetDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन बचे',
    );
    return '$_temp0';
  }

  @override
  String budgetAlreadyRunning(String name, String dates) {
    return '$name पहले से चल रहा है, $dates।';
  }

  @override
  String budgetCarriesOn(String name, String dates) {
    return '$name इसके बाद चलता है, $dates।';
  }

  @override
  String budgetOpenNamed(String name) {
    return '$name खोलें';
  }

  @override
  String budgetOverOf(String amount, String total) {
    return '$total से $amount ज़्यादा';
  }

  @override
  String budgetLeftOf(String amount, String total) {
    return '$total में से $amount बचे';
  }

  @override
  String get budgetCarryOnHint =>
      'उसी रक़म और अलग रखी रक़मों के साथ आगे बढ़ने के लिए बजट की नई अवधि शुरू करें।';

  @override
  String budgetEndedOn(String name, String date) {
    return '$name $date को ख़त्म हुआ';
  }

  @override
  String get budgetNoSafeUntilRuns =>
      'जब तक आज कोई बजट नहीं चलता, आज पर आज का सुरक्षित ख़र्च नहीं दिखता।';

  @override
  String get budgetRowToSpend => 'ख़र्च के लिए';

  @override
  String get budgetRowOver => 'ज़्यादा';

  @override
  String get budgetRowLeft => 'बचे';

  @override
  String budgetRowToSpendSpoken(String amount) {
    return '$amount ख़र्च के लिए';
  }

  @override
  String budgetRowOverSpoken(String amount) {
    return '$amount ज़्यादा';
  }

  @override
  String budgetRowLeftSpoken(String amount) {
    return '$amount बचे';
  }

  @override
  String get budgetActive => 'सक्रिय';

  @override
  String get budgetActiveNotStarted => 'सक्रिय, शुरू नहीं हुआ';

  @override
  String get budgetActiveEnded => 'सक्रिय, ख़त्म';

  @override
  String get budgetActiveArchived => 'सक्रिय, संग्रह में';

  @override
  String budgetRowMeta(String dates, String when) {
    return '$dates, $when';
  }

  @override
  String get budgetListStillOnDevice =>
      'ये अब भी इसी फ़ोन पर हैं। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get budgetLoading => 'बजट लोड हो रहे हैं';

  @override
  String get budgetListLoadFailed => 'आपके बजट लोड नहीं हो सके';

  @override
  String get budgetListEmptyTitle => 'अभी कोई बजट नहीं';

  @override
  String get budgetListEmptyMessage =>
      'हर बजट की अपनी रक़म और तारीख़ें होती हैं। अपना ख़र्च देखना शुरू करने के लिए एक बजट बनाएँ।';

  @override
  String get budgetListRunningToday => 'आज चल रहे';

  @override
  String get budgetListStartingLater => 'बाद में शुरू होंगे';

  @override
  String get budgetListEnded => 'ख़त्म हो चुके';

  @override
  String get budgetCreateNewSpoken => 'नया बजट बनाएँ';

  @override
  String budgetListArchivedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'संग्रह में रखे बजट ($count)',
    );
    return '$_temp0';
  }

  @override
  String budgetListShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count दिखाएँ',
    );
    return '$_temp0';
  }

  @override
  String budgetStartMonthFrom(String month, String name) {
    return '$name से $month शुरू करें';
  }

  @override
  String get budgetSwitchTitle => 'बजट बदलें';

  @override
  String get budgetSwitchSubtitle => 'आज और ख़र्च सक्रिय बजट को दिखाते हैं।';

  @override
  String get budgetManage => 'प्रबंधित करें';

  @override
  String get budgetSelectorFailedSpoken =>
      'आपका बजट लोड नहीं हो सका। फिर कोशिश करने के लिए टैप करें';

  @override
  String get budgetChoose => 'बजट चुनें';

  @override
  String budgetSelectorSpoken(String name, String dates) {
    return 'सक्रिय बजट $name, $dates। बजट बदलने के लिए टैप करें';
  }

  @override
  String get budgetSelectorFailed => 'आपका बजट लोड नहीं हो सका';

  @override
  String get budgetTapToRetry => 'फिर कोशिश करने के लिए टैप करें';

  @override
  String get budgetNoneSelected => 'कोई सक्रिय बजट नहीं चुना गया';

  @override
  String get budgetArchiveInstead => 'इसके बजाय संग्रह में रखें';

  @override
  String get budgetArchiveWhy =>
      'संग्रह में रखने से हर ख़र्च बना रहता है और इसे वापस लिया जा सकता है।';

  @override
  String budgetDeleteTitle(String name) {
    return '$name मिटाएँ?';
  }

  @override
  String budgetDeleteTitleExpenses(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name और उसके $count ख़र्च मिटाएँ?',
    );
    return '$_temp0';
  }

  @override
  String get budgetDeleteRangeTo => ' – ';

  @override
  String budgetDeleteSpent(String amount, String dates) {
    return '$dates में $amount ख़र्च हुए। रिपोर्ट से यह अवधि हट जाएगी। इसे वापस नहीं लिया जा सकता।';
  }

  @override
  String get budgetTabLoadFailedMessage =>
      'आपके बजट और ख़र्च अब भी इसी फ़ोन पर हैं। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get budgetTabEmptyTitle => 'अपना पहला बजट बनाएँ';

  @override
  String get budgetTabEmptyMessage =>
      'बजट आज का सुरक्षित ख़र्च निकालता है और हर ख़र्च को उसके संदर्भ में रखता है।';

  @override
  String get budgetPickerEmpty => 'अभी आपके पास कोई बजट नहीं है।';

  @override
  String get budgetNotStarted => 'शुरू नहीं हुआ';

  @override
  String get budgetDetailsTooltip => 'बजट की जानकारी';

  @override
  String budgetMoneyMapTitle(String amount) {
    return '$amount कहाँ है';
  }

  @override
  String get budgetUndoRefused =>
      'आपने इसमें ख़र्च जोड़े हैं। ज़रूरत हो तो योजना से बजट मिटा दें।';

  @override
  String budgetCurrencyLocked(int count, String currency) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'इस बजट की $count ख़रीदारियाँ $currency वाले बाद में चुकाने के खातों पर हैं। पहले उन्हें किसी दूसरे $currency बजट में ले जाएँ या उनके खातों से हटाएँ।',
      one:
          'इस बजट की $count ख़रीदारी $currency वाले बाद में चुकाने के खाते पर है। पहले उसे किसी दूसरे $currency बजट में ले जाएँ या उसके खाते से हटाएँ।',
    );
    return '$_temp0';
  }

  @override
  String get budgetNameEmpty => 'बजट का नाम ख़ाली नहीं हो सकता।';

  @override
  String get budgetAmountNotPositive =>
      'बजट की रक़म शून्य से ज़्यादा होनी चाहिए।';

  @override
  String get budgetEndBeforeStart =>
      'आख़िरी तारीख़ शुरू की तारीख़ के बाद होनी चाहिए।';

  @override
  String get budgetSetAsideNegative => 'यह ऋणात्मक नहीं हो सकता।';

  @override
  String get budgetSetAsideTooBig => 'यह बजट की रक़म से ज़्यादा नहीं हो सकता।';

  @override
  String onboardingDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन',
    );
    return '$_temp0';
  }

  @override
  String onboardingRange(String start, String end) {
    return '$start से $end तक';
  }

  @override
  String onboardingRangeFromToday(String end) {
    return 'आज से $end तक';
  }

  @override
  String onboardingRangeFromTodayInSentence(String end) {
    return 'आज से $end तक';
  }

  @override
  String onboardingEndValue(String date, String days) {
    return '$date, $days';
  }

  @override
  String get onboardingADay => 'प्रति दिन';

  @override
  String get onboardingInTotal => 'कुल';

  @override
  String get onboardingLeftToday => 'आज के लिए बचे';

  @override
  String onboardingADayFrom(String date) {
    return 'प्रति दिन, $date से';
  }

  @override
  String onboardingFigureADay(String amount) {
    return '$amount प्रति दिन';
  }

  @override
  String onboardingFigureInTotal(String amount) {
    return 'कुल $amount';
  }

  @override
  String onboardingFigureLeftToday(String amount) {
    return 'आज के लिए $amount बचे';
  }

  @override
  String onboardingFigureADayFrom(String amount, String date) {
    return '$date से $amount प्रति दिन';
  }

  @override
  String onboardingSentence(String text) {
    return '$text।';
  }

  @override
  String onboardingSpokenParts(String first, String second, String third) {
    return '$first। $second। $third';
  }

  @override
  String get onboardingBack => 'वापस';

  @override
  String get onboardingProgressLabel => 'आपका बजट तैयार हो रहा है';

  @override
  String onboardingStepOf(int step, int count) {
    return 'चरण $step / $count';
  }

  @override
  String onboardingStepShort(int step, int count) {
    return '$step / $count';
  }

  @override
  String get onboardingWelcomeHeadline =>
      'देखें कि आज आप कितना ख़र्च कर सकते हैं।';

  @override
  String get onboardingWelcomeDescription =>
      'Monivo आपके बजट को उसके दिनों में बराबर बाँटता है। जो आप ख़र्च नहीं करते, वह आगे के दिनों में चला जाता है।';

  @override
  String get onboardingWelcomePrivate =>
      'कोई अकाउंट नहीं चाहिए। सब कुछ इसी फ़ोन पर रहता है।';

  @override
  String get onboardingWelcomeSampleLabel => 'एक उदाहरण बजट में आज का हिस्सा';

  @override
  String onboardingWelcomeImage(String total, String days, String daily) {
    return 'मान लीजिए आपके पास $days के लिए $total हैं, जिसे दिनों में कटे संतरे की तरह दिखाया गया है। आज का हिस्सा निकालकर आज की पट्टी के रूप में दिखाया गया है: $total को $days से भाग देने पर $daily, जो पूरा आज के लिए बचा है।';
  }

  @override
  String onboardingWelcomeSum(String total, String days) {
    return 'मान लीजिए आपके पास $days के लिए $total हैं।';
  }

  @override
  String get onboardingPlayAgain => 'फिर से चलाएँ';

  @override
  String get onboardingSetUpMyBudget => 'मेरा बजट बनाएँ';

  @override
  String get onboardingRestoring => 'रीस्टोर हो रहा है…';

  @override
  String get onboardingRestoreFromBackup => 'बैकअप से रीस्टोर करें';

  @override
  String get onboardingAmountHeading => 'आपका बजट कितना है?';

  @override
  String get onboardingAmountModeGroup => 'रक़म है';

  @override
  String get onboardingAmountInTotal => 'कुल';

  @override
  String get onboardingAmountADay => 'प्रति दिन';

  @override
  String get onboardingNoAmount => 'अभी कोई रक़म नहीं';

  @override
  String get onboardingAmountHintTotal => 'बजट की पूरी रक़म लिखें।';

  @override
  String get onboardingAmountHintDay =>
      'लिखें कि आप हर दिन कितना ख़र्च कर सकते हैं।';

  @override
  String get onboardingAmountHintFix =>
      'आज के लिए क्या बचा है, यह देखने के लिए ऊपर की रक़म ठीक करें।';

  @override
  String get onboardingAmountBarEmpty => 'होम की पट्टी, रक़म डालने तक ख़ाली।';

  @override
  String onboardingAmountBarDrawn(String bar) {
    return '$bar, जैसा होम पर दिखेगा वैसा।';
  }

  @override
  String get onboardingAmountChooseNext => 'दिन आप अगले चरण में चुनेंगे।';

  @override
  String get onboardingAmountChangeNext => 'दिन आप अगले चरण में बदल सकते हैं।';

  @override
  String onboardingAmountFallbackCurrency(String symbol) {
    return 'भारतीय रुपये दिख रहे हैं। अपनी मुद्रा चुनने के लिए $symbol पर टैप करें।';
  }

  @override
  String get onboardingAmountOnePoint => 'सिर्फ़ एक दशमलव बिंदु';

  @override
  String get onboardingAmountTwelveDigits => 'ज़्यादा से ज़्यादा 12 अंक';

  @override
  String get onboardingAmountDigitsOnly => 'सिर्फ़ अंक';

  @override
  String onboardingAmountDecimalsAtMost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ज़्यादा से ज़्यादा $count दशमलव अंक',
    );
    return '$_temp0';
  }

  @override
  String get onboardingAmountHoldHint =>
      'पूरी रक़म मिटाने के लिए डिलीट दबाकर रखें।';

  @override
  String onboardingAmountCurrencyKey(String name) {
    return 'मुद्रा: $name। बदलें';
  }

  @override
  String onboardingAmountTooSmall(String minor) {
    return 'यह प्रति दिन $minor से कम है। बड़ी रक़म डालें।';
  }

  @override
  String get onboardingCurrency => 'मुद्रा';

  @override
  String onboardingAmountSubByDayPast(
    String typed,
    String start,
    String total,
    String left,
  ) {
    return '$start से $typed प्रति दिन से कुल $total बनते हैं, जो बचे हुए $left में बँटेंगे।';
  }

  @override
  String onboardingAmountSubPast(String total, String left, String end) {
    return '$end तक, बचे हुए $left में $total।';
  }

  @override
  String onboardingAmountSubTotal(String total, String days, String range) {
    return '$days के लिए $total, $range।';
  }

  @override
  String onboardingAmountSubTotalByDay(
    String total,
    String days,
    String range,
  ) {
    return '$days के लिए कुल $total, $range।';
  }

  @override
  String get onboardingDatesHeading => 'यह कब ख़त्म होगा?';

  @override
  String get onboardingDatesMovedBoth =>
      'आधी रात को शुरुआत और अंत एक दिन आगे खिसक गए।';

  @override
  String get onboardingDatesMovedStart =>
      'आधी रात को शुरुआत एक दिन आगे खिसक गई।';

  @override
  String get onboardingDatesSetAmountFirst => 'वापस जाकर पहले रक़म डालें।';

  @override
  String onboardingDatesByDayPast(
    String per,
    String days,
    String left,
    String daily,
  ) {
    return '$days के लिए $per प्रति दिन। $left बचे हैं, तो आज से $daily प्रति दिन।';
  }

  @override
  String onboardingDatesByDay(String per, String days) {
    return '$days के लिए $per प्रति दिन';
  }

  @override
  String onboardingDatesSpreadFrom(String total, String days, String start) {
    return '$start से $days में बँटे $total';
  }

  @override
  String onboardingDatesSpreadLeft(String total, String left) {
    return 'बचे हुए $left में बँटे $total, आज समेत';
  }

  @override
  String onboardingDatesSpread(String total, String days) {
    return '$days में बँटे $total, आज समेत';
  }

  @override
  String get onboardingDatesOnlyToday =>
      'सिर्फ़ आज बचा है, इसलिए सारा आज का है।';

  @override
  String onboardingDatesOnlyLeft(String left, int count) {
    return '$count में से सिर्फ़ $left बचे हैं।';
  }

  @override
  String onboardingDatesSpeechTotal(String figure, String range) {
    return 'कुल $figure। $range।';
  }

  @override
  String onboardingDatesSpeechDay(String figure, String range) {
    return '$figure प्रति दिन। $range।';
  }

  @override
  String onboardingEndOfMonth(String month) {
    return '$month का अंत';
  }

  @override
  String onboardingWeeksExactly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ठीक $count हफ़्ते',
    );
    return '$_temp0';
  }

  @override
  String onboardingWeeksAndDays(int count, String days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count हफ़्ते और $days',
    );
    return '$_temp0';
  }

  @override
  String get onboardingStartsToday => 'आज शुरू';

  @override
  String get onboardingStartsTomorrow => 'कल शुरू';

  @override
  String get onboardingStarts => 'शुरू';

  @override
  String get onboardingStartedYesterday => 'कल शुरू हुआ';

  @override
  String get onboardingStarted => 'शुरू हुआ';

  @override
  String onboardingStartLineRelative(String lead, String date) {
    return '$lead, $date';
  }

  @override
  String onboardingStartLine(String lead, String date) {
    return '$lead $date';
  }

  @override
  String onboardingChangeStart(String lead, String date) {
    return 'शुरुआत की तारीख़ बदलें, $lead $date';
  }

  @override
  String get onboardingDayEarlier => 'एक दिन पहले';

  @override
  String get onboardingDayLater => 'एक दिन बाद';

  @override
  String get onboardingEndsLabel => 'अंत चुनें, या लाइन खींचें';

  @override
  String get onboardingEndAMonth => 'एक महीना';

  @override
  String get onboardingEndThreeMonths => 'तीन महीने';

  @override
  String get onboardingEndDayBeforePayday => 'वेतन से एक दिन पहले';

  @override
  String get onboardingChangePayday => 'वेतन का दिन बदलें';

  @override
  String get onboardingSetPayday => 'वेतन का दिन चुनें';

  @override
  String get onboardingSetPaydayLabel =>
      'वेतन से एक दिन पहले, अपना वेतन का दिन चुनें';

  @override
  String get onboardingOpensSheet => 'एक शीट खुलती है';

  @override
  String onboardingEndMeta(String date, String days) {
    return '$date · $days';
  }

  @override
  String get onboardingEndDate => 'अंत की तारीख़';

  @override
  String get onboardingPaidOnLastWorkingDay =>
      'वेतन महीने के आख़िरी कामकाजी दिन आता है';

  @override
  String onboardingPaidOn(String ordinal) {
    return 'वेतन $ordinal तारीख़ को आता है';
  }

  @override
  String get onboardingPaydaySubtitle =>
      'आपका वेतन आमतौर पर किस दिन आता है? बजट उससे एक दिन पहले ख़त्म होता है।';

  @override
  String get onboardingPayDay => 'वेतन का दिन';

  @override
  String get onboardingLastWorkingDay => 'आख़िरी कामकाजी दिन';

  @override
  String onboardingEndOn(String date) {
    return '$date को ख़त्म करें';
  }

  @override
  String onboardingPaydayLengthFigure(String days, String figure, String word) {
    return '$days, $figure $word';
  }

  @override
  String onboardingPaydaySkippedAfterStart(
    String payday,
    String end,
    String length,
  ) {
    return '$payday शुरुआत के अगले दिन है, बजट के लिए बहुत जल्दी, इसलिए यह अगले वेतन तक चलेगा: $end को ख़त्म, $length।';
  }

  @override
  String onboardingPaydaySkippedTomorrow(
    String payday,
    String end,
    String length,
  ) {
    return '$payday कल है, बजट के लिए बहुत जल्दी, इसलिए यह अगले वेतन तक चलेगा: $end को ख़त्म, $length।';
  }

  @override
  String onboardingPaydaySkippedIn(
    String payday,
    String away,
    String end,
    String length,
  ) {
    return '$payday $away में है, बजट के लिए बहुत जल्दी, इसलिए यह अगले वेतन तक चलेगा: $end को ख़त्म, $length।';
  }

  @override
  String onboardingPaydayNext(String payday, String end, String length) {
    return 'अगला वेतन $payday। $end को ख़त्म, $length।';
  }

  @override
  String onboardingPaydayNextLastWorking(
    String payday,
    String month,
    String end,
    String length,
  ) {
    return 'अगला वेतन $payday, $month का आख़िरी कामकाजी दिन। $end को ख़त्म, $length। छुट्टियों की जानकारी नहीं है, इसलिए एक बार जाँच लें।';
  }

  @override
  String get onboardingStartDateTitle => 'शुरुआत की तारीख़';

  @override
  String get onboardingStartDateSubtitle =>
      'पहला दिन चुनें। अंत भी साथ में खिसकेगा।';

  @override
  String onboardingStartOn(String date) {
    return '$date से शुरू करें';
  }

  @override
  String get onboardingCalendarToday => 'आज';

  @override
  String get onboardingCalendarStart => 'शुरुआत';

  @override
  String get onboardingCalendarEnd => 'अंत';

  @override
  String get onboardingCalendarNotAvailable => 'उपलब्ध नहीं';

  @override
  String get onboardingReadyHeading => 'अपना बजट जाँचें, फिर बनाएँ';

  @override
  String get onboardingReadyAmount => 'रक़म';

  @override
  String get onboardingReadyDays => 'दिन';

  @override
  String get onboardingReadyName => 'नाम';

  @override
  String get onboardingCreateBudget => 'बजट बनाएँ';

  @override
  String get onboardingReadyNoAmountLine =>
      'आज का आँकड़ा देखने के लिए रक़म डालें।';

  @override
  String get onboardingReadyAmountReason =>
      'पहले रक़म डालें: जोड़ने के लिए रक़म पर टैप करें।';

  @override
  String get onboardingReadyDaysReason =>
      'बजट के लिए कम से कम 2 दिन चाहिए: बदलने के लिए दिन पर टैप करें।';

  @override
  String onboardingReadyFixedNotStarted(String date) {
    return '$date से, हर दिन आधी रात तक तय';
  }

  @override
  String onboardingReadyHeroToday(String amount) {
    return 'आज का सुरक्षित ख़र्च: आज $amount';
  }

  @override
  String onboardingReadyAmountByDay(String day, String total) {
    return '$day प्रति दिन, कुल $total';
  }

  @override
  String onboardingReadyDaysLeft(int left, int count) {
    return '$count में से $left दिन बचे';
  }

  @override
  String onboardingReadyDaysWords(String count, String start, String end) {
    return '$count, $start से $end तक';
  }

  @override
  String onboardingReadyCurrencyWords(String name, String code) {
    return '$name ($code)';
  }

  @override
  String onboardingReadyCreatedNotStarted(
    String name,
    String amount,
    String date,
  ) {
    return '$name बन गया। $date से $amount प्रति दिन।';
  }

  @override
  String onboardingReadyCreated(String name, String amount) {
    return '$name बन गया। आज का सुरक्षित ख़र्च $amount है।';
  }

  @override
  String onboardingReadyRowLabel(String term, String value) {
    return '$term: $value। बदलें';
  }

  @override
  String onboardingReadyNameHint(String name) {
    return 'ख़ाली छोड़ने पर इसका नाम “$name” होगा।';
  }

  @override
  String get onboardingCompleteDetails => 'कृपया बजट की सारी जानकारी भरें';

  @override
  String get onboardingCreateFailed =>
      'आपका बजट नहीं बन सका। फिर से कोशिश करें।';

  @override
  String get onboardingRestoreFinishFailed =>
      'बैकअप रीस्टोर हो गया, पर सेटअप पूरा नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get onboardingEndTooSoon =>
      'अंत शुरुआत से कम से कम एक दिन बाद होना चाहिए।';

  @override
  String get onboardingYearLongest => 'ज़्यादा से ज़्यादा एक साल।';

  @override
  String get onboardingAlreadyOver =>
      'ये तारीख़ें बीत चुकी हैं। आज या उसके बाद का अंत चुनें।';

  @override
  String get onboardingStartOutOfRange =>
      'एक महीने पहले से एक साल आगे तक की शुरुआत चुनें।';

  @override
  String get onboardingShortestNote => 'कम से कम 2 दिन।';

  @override
  String get onboardingBeforeTodayNote => 'यह आज से पहले ख़त्म नहीं हो सकता।';

  @override
  String get lockHeading => 'Monivo लॉक है';

  @override
  String get lockWithFingerprint =>
      'आज की रक़म देखने के लिए अपने फ़िंगरप्रिंट से अनलॉक करें।';

  @override
  String get lockWithFace =>
      'आज की रक़म देखने के लिए अपने चेहरे से अनलॉक करें।';

  @override
  String get lockWithBiometrics =>
      'आज की रक़म देखने के लिए अपने फ़िंगरप्रिंट या चेहरे से अनलॉक करें।';

  @override
  String get lockWithPasscode =>
      'आज की रक़म देखने के लिए अपने पासकोड से अनलॉक करें।';

  @override
  String get lockWithScreenLock =>
      'आज की रक़म देखने के लिए अपने फ़ोन के स्क्रीन लॉक (PIN, पैटर्न या पासवर्ड) से अनलॉक करें।';

  @override
  String get lockUnlock => 'अनलॉक करें';

  @override
  String get lockNotUnlocked =>
      'अनलॉक नहीं हुआ। फिर से कोशिश करने के लिए \"अनलॉक करें\" दबाएँ।';

  @override
  String get lockNoScreenLock =>
      'इस फ़ोन पर कोई स्क्रीन लॉक या फ़िंगरप्रिंट सेट नहीं है, इसलिए Monivo पुष्टि नहीं कर सकता कि यह आप हैं। फ़ोन की सेटिंग्स में स्क्रीन लॉक सेट करें, फिर \"अनलॉक करें\" दबाएँ।';

  @override
  String get lockLockedOut =>
      'बहुत ज़्यादा कोशिशें हुईं। फ़ोन को उसके PIN या पासवर्ड से अनलॉक करें, फिर \"अनलॉक करें\" दबाएँ।';

  @override
  String get lockCheckFailed =>
      'पुष्टि नहीं हो सकी कि यह आप हैं। फिर से कोशिश करने के लिए \"अनलॉक करें\" दबाएँ।';

  @override
  String get navMain => 'मुख्य';

  @override
  String get navDragHint => 'बदलने के लिए डॉक पर उँगली खिसकाएँ';

  @override
  String get navAddExpense => 'ख़र्च जोड़ें';

  @override
  String get coreLoading => 'लोड हो रहा है';

  @override
  String get coreLoadingHome => 'होम लोड हो रहा है';

  @override
  String get coreLoadingExpenses => 'ख़र्च लोड हो रहे हैं';

  @override
  String get coreSaved => 'सहेजा गया';

  @override
  String get coreClearAmount => 'रक़म साफ़ करें';

  @override
  String get coreDecimalPoint => 'दशमलव बिंदु';

  @override
  String get coreDeleteDigit => 'अंक मिटाएँ';

  @override
  String get coreDeleteHold => 'मिटाएँ (सब साफ़ करने के लिए दबाकर रखें)';

  @override
  String get coreUndone => 'वापस ले लिया';

  @override
  String coreAboutThing(String title) {
    return '$title के बारे में';
  }

  @override
  String get coreInfoWhat => 'यह क्या है?';

  @override
  String get coreInfoHow => 'इसे कैसे निकाला जाता है?';

  @override
  String get coreInfoExample => 'उदाहरण';

  @override
  String get coreInfoGoodToKnow => 'जानने लायक';

  @override
  String get coreNotificationsOn => 'सूचनाएँ चालू हैं। रिमाइंडर आएँगे।';

  @override
  String get coreNotificationsBlocked => 'Monivo के लिए सूचनाएँ बंद हैं';

  @override
  String get coreRemindersNeedOn => 'सूचनाएँ चालू होने तक रिमाइंडर नहीं आएँगे।';

  @override
  String get coreRemindersNeedAllow =>
      'जब तक आप सूचनाओं की अनुमति नहीं देते, रिमाइंडर नहीं आएँगे।';

  @override
  String get coreOpenNotificationSettings => 'सूचना सेटिंग्स खोलें';

  @override
  String get coreAllowNotifications => 'सूचनाओं की अनुमति दें';

  @override
  String get coreSetUpScreenLock => 'स्क्रीन लॉक सेट करें';

  @override
  String get coreOpenSettings => 'सेटिंग्स खोलें';

  @override
  String get corePasscodeHint =>
      'सेटिंग्स में Face ID और पासकोड में जाकर पासकोड चालू करें।';

  @override
  String get coreCurrencyDollars => 'डॉलर';

  @override
  String get coreCurrencyEuros => 'यूरो';

  @override
  String get coreCurrencyPounds => 'पाउंड';

  @override
  String get coreCurrencyYen => 'येन';

  @override
  String get coreCurrencyRupees => 'रुपये';

  @override
  String get coreCurrencyYenName => 'येन';

  @override
  String get termsRemainingBudget => 'बचा हुआ बजट';

  @override
  String get termsNotStarted => 'शुरू नहीं हुआ';

  @override
  String get termsMakeActive => 'सक्रिय करें';

  @override
  String get validationAmountEmpty => 'रक़म डालें।';

  @override
  String get validationAmountInvalid => 'सही संख्या डालें।';

  @override
  String get validationAmountNotPositive => 'शून्य से ज़्यादा रक़म डालें।';

  @override
  String validationAmountTooLarge(String max) {
    return '$max से कम रक़म डालें।';
  }

  @override
  String validationTooManyDecimals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'दशमलव के बाद ज़्यादा से ज़्यादा $count अंक रखें।',
    );
    return '$_temp0';
  }

  @override
  String validationNoDecimals(String currency) {
    return '$currency में दशमलव नहीं होते।';
  }

  @override
  String validationPastedWhole(String currency, String figure) {
    return '$currency में दशमलव नहीं होते, इसलिए यह $figure है।';
  }

  @override
  String get validationPastedNothing => 'उस टेक्स्ट में कोई रक़म नहीं है।';

  @override
  String get validationPastedTooMany => 'सिर्फ़ रक़म कॉपी करें।';

  @override
  String validationPastedOtherCurrency(String name, String own) {
    return 'यह $name में है। इसे $own में लिखें।';
  }

  @override
  String validationPastedOtherCurrencyOr(String name, String own) {
    return 'यह $name में है। इसे $own में लिखें, या';
  }

  @override
  String get validationConvertIt => 'इसे बदलें';

  @override
  String validationConvertItLabel(String digits, String name) {
    return '$digits $name बदलें';
  }

  @override
  String get validationBudgetNameEmpty => 'अपने बजट को नाम दें।';

  @override
  String get validationBillNameEmpty => 'बिल को नाम दें।';

  @override
  String validationNameTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'नाम $max अक्षरों से छोटा रखें।',
    );
    return '$_temp0';
  }

  @override
  String validationNoteTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'नोट $max अक्षरों से छोटा रखें।',
    );
    return '$_temp0';
  }

  @override
  String get validationEndBeforeStart =>
      'आख़िरी तारीख़ शुरू की तारीख़ के बाद होनी चाहिए।';

  @override
  String get validationCategoryMissing => 'श्रेणी चुनें।';

  @override
  String get validationDateMissing => 'तारीख़ चुनें।';

  @override
  String get validationDateInFuture => 'तारीख़ आगे की नहीं हो सकती।';

  @override
  String homeListAnd(String items, String last) {
    return '$items और $last';
  }

  @override
  String homeRange(String start, String end) {
    return '$start से $end';
  }

  @override
  String homeRangeStatus(String range, String status) {
    return '$range, $status';
  }

  @override
  String get homeWhenTomorrow => 'कल';

  @override
  String homeInNDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन में',
    );
    return '$_temp0';
  }

  @override
  String get homeCreateFailed => 'बजट नहीं बन सका। फिर से कोशिश करें।';

  @override
  String get homeStartFailed => 'बजट शुरू नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get homeUndoFailed => 'इसे वापस नहीं लिया जा सका। फिर से कोशिश करें।';

  @override
  String get homeRunningToday => 'आज चल रहे';

  @override
  String get homeOwnAmount => 'इसकी अपनी रक़म';

  @override
  String get homeADay => 'प्रतिदिन';

  @override
  String homeRunningSpoken(String name, String amount, String action) {
    return '$name आज चल रहा है: आज $amount सुरक्षित। $action।';
  }

  @override
  String homeRunningSpokenStatus(
    String name,
    String amount,
    String status,
    String action,
  ) {
    return '$name आज चल रहा है: आज $amount सुरक्षित, $status। $action।';
  }

  @override
  String get homeMakeItActive => 'इसे अपना चालू बजट बनाएँ';

  @override
  String get homeNoBudget => 'अभी कोई बजट नहीं';

  @override
  String get homeNoneActive => 'कोई चालू बजट नहीं';

  @override
  String homeNoneActiveSpoken(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'कोई चालू बजट नहीं। $names आज चल रहे हैं। बजट बदलें',
      one: 'कोई चालू बजट नहीं। $names आज चल रहा है। बजट बदलें',
    );
    return '$_temp0';
  }

  @override
  String get homeWouldBeKicker => 'आज का सुरक्षित ख़र्च होगा';

  @override
  String get homeEnterAmount =>
      'आज का सुरक्षित ख़र्च यहाँ देखने के लिए रक़म डालें।';

  @override
  String get homeWorkedOutFrom =>
      'आपके पास जो है और अगली तनख़्वाह तक के दिनों से निकाला गया।';

  @override
  String get homeHowMuch => 'अगली तनख़्वाह तक आपके पास कितने पैसे हैं?';

  @override
  String get homeAmountHint => 'अभी आपके पास के पैसे';

  @override
  String get homeAddMoneyFirst => 'पहले अपने पास के पैसे डालें';

  @override
  String get homeTooMuch => 'यह Monivo की सीमा से ज़्यादा है';

  @override
  String get homeNextPay => 'अगली तनख़्वाह आएगी';

  @override
  String get homePaydaySetsEnd =>
      'बजट आज शुरू होगा और तनख़्वाह से एक दिन पहले ख़त्म होगा।';

  @override
  String get homePickDate => 'तारीख़ चुनें';

  @override
  String get homeWhenPaid => 'अगली तनख़्वाह कब आएगी?';

  @override
  String get homeStartBudget => 'बजट शुरू करें';

  @override
  String get homeMoreOptions => 'और विकल्प';

  @override
  String get homeRestore => 'बैकअप से वापस लाएँ';

  @override
  String get homeRestoreFailed => 'वह बैकअप वापस नहीं लाया जा सका।';

  @override
  String get homeUseOne => 'या अपना कोई बजट इस्तेमाल करें';

  @override
  String homeOverDays(int count, String total, String end) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count दिनों में $total, आज से $end तक। बिल, अलग रखे पैसे और बचत का लक्ष्य आगे जोड़े जा सकते हैं।',
      one:
          '$count दिन में $total, आज से $end तक। बिल, अलग रखे पैसे और बचत का लक्ष्य आगे जोड़े जा सकते हैं।',
    );
    return '$_temp0';
  }

  @override
  String homeLessBills(int count, String total, String bills, String end) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$total में से $bills के बिल घटाकर, $count दिनों में, आज से $end तक।',
      one: '$total में से $bills के बिल घटाकर, $count दिन में, आज से $end तक।',
    );
    return '$_temp0';
  }

  @override
  String homeFromArchived(String name) {
    return '$name से, जो अब संग्रह में है।';
  }

  @override
  String homeArchivedBillsMove(String bills) {
    return 'इसके बिना चुकाए बिल नए बजट में जाएँगे: $bills।';
  }

  @override
  String homeNotLinkedNotSetAside(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names जुड़े नहीं हैं, इसलिए अलग नहीं रखे गए।',
      one: '$names जुड़ा नहीं है, इसलिए अलग नहीं रखा गया।',
    );
    return '$_temp0';
  }

  @override
  String homeWouldBe(String figure) {
    return 'आज का सुरक्षित ख़र्च $figure होगा, आधी रात तक तय।';
  }

  @override
  String homeBudgetStarted(String name) {
    return '$name बजट शुरू हो गया।';
  }

  @override
  String homeStartsFrom(String date) {
    return '$date से, अगर कुछ न बदले। आज के लिए नहीं।';
  }

  @override
  String homeFirstDaySpoken(
    String name,
    String date,
    String when,
    String figure,
  ) {
    return 'शुरू नहीं हुआ। $name $date को शुरू होगा, $when। इसके पहले दिन का सुरक्षित ख़र्च: $figure, अगर कुछ न बदले। आज के लिए नहीं। दिखाएँ कि यह कैसे निकाला गया।';
  }

  @override
  String get homeFreeToSpendLower => 'ख़र्च के लिए खुला';

  @override
  String get homeNoneRunsToday => 'आज कोई बजट नहीं चल रहा।';

  @override
  String homeNotCounted(String date, String name) {
    return '$date से पहले का ख़र्च $name में नहीं गिना जाएगा।';
  }

  @override
  String get homeStartTodayTitle => 'इसकी जगह आज ही शुरू करें?';

  @override
  String homeStartTodayWhy(int count, String daily) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'आज से यह $count दिन चलेगा, लगभग $daily प्रतिदिन। आज से का ख़र्च इसमें गिना जाएगा।',
    );
    return '$_temp0';
  }

  @override
  String get homeSeeWhatChanges => 'देखें क्या बदलेगा';

  @override
  String homeStartTodaySheet(String name) {
    return '$name आज शुरू करें?';
  }

  @override
  String get homeAsPlanned => 'तय योजना के अनुसार';

  @override
  String get homeFromToday => 'आज से';

  @override
  String homeAbout(String amount) {
    return 'लगभग $amount';
  }

  @override
  String homeCountsFromToday(String name) {
    return 'आज से का ख़र्च $name में गिना जाएगा। रक़म वही रहेगी, ज़्यादा दिनों में।';
  }

  @override
  String homeStartNamedToday(String name) {
    return '$name आज शुरू करें';
  }

  @override
  String homeKeepStart(String date) {
    return '$date ही रखें';
  }

  @override
  String homeStartsToday(String name) {
    return '$name आज शुरू हो रहा है।';
  }

  @override
  String homeStartsOn(String name, String date) {
    return '$name $date को शुरू होगा';
  }

  @override
  String homeADayFromThen(String figure) {
    return 'तब से $figure प्रतिदिन, अगर कुछ न बदले। आज के लिए नहीं।';
  }

  @override
  String homeRunsToday(String name, String figure) {
    return '$name आज चल रहा है: आज $figure सुरक्षित।';
  }

  @override
  String homeRunsStarting(String name, String start, String end, String when) {
    return '$name $start से $end तक चलेगा, $when शुरू होगा।';
  }

  @override
  String homeEndedOn(String name, String date) {
    return '$name $date को ख़त्म हुआ';
  }

  @override
  String homeEndedLeft(String left) {
    return '$left बचे';
  }

  @override
  String homeEndedLeftMet(String left) {
    return '$left बचे, बचत का लक्ष्य पूरा';
  }

  @override
  String homeEndedOver(String over) {
    return '$over ज़्यादा';
  }

  @override
  String homeEndedSpoken(String title, String result) {
    return '$title, $result। दिखाएँ कैसा रहा।';
  }

  @override
  String homeHowItWent(String name) {
    return '$name कैसा रहा';
  }

  @override
  String get homeSpent => 'ख़र्च';

  @override
  String get homeStillThere => 'अब भी है';

  @override
  String get homeMet => 'पूरा';

  @override
  String get homeNotSpent => 'ख़र्च नहीं हुआ';

  @override
  String get homeOver => 'ज़्यादा';

  @override
  String get homeOverWhy => 'अलग रखे पैसे और बचत का लक्ष्य भी ख़र्च हो गए';

  @override
  String homeReadyToStart(String name) {
    return '$name शुरू होने को तैयार है';
  }

  @override
  String homeSameAgain(String ended) {
    return '$ended फिर से, उसके ख़त्म होने के अगले दिन से। एक टैप में शुरू, वापस लेने के विकल्प के साथ।';
  }

  @override
  String homeSameAgainOver(String ended, String over) {
    return '$ended में $over ज़्यादा ख़र्च हुआ। यह फिर से $ended है; ज़रूरत हो तो पहले रक़म बदलें।';
  }

  @override
  String get homeDates => 'तारीख़ें';

  @override
  String get homeBillsSetAside => 'अलग रखे बिल';

  @override
  String get homeKeptAndSavings => 'अलग रखे, बचत का लक्ष्य';

  @override
  String homeWouldStart(String name, String figure) {
    return '$name $figure प्रतिदिन से शुरू होगा।';
  }

  @override
  String homeWouldStartBills(int count, String name, String figure) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$name $figure प्रतिदिन से शुरू होगा, इसके $count बिल अलग रखकर।',
      one: '$name $figure प्रतिदिन से शुरू होगा, इसका बिल अलग रखकर।',
    );
    return '$_temp0';
  }

  @override
  String homeBillsFirst(int count, String names, String sum, String month) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names ($sum) $month में देय हैं, इसलिए पहले अलग रखे गए।',
      one: '$names ($sum) $month में देय है, इसलिए पहले अलग रखा गया।',
    );
    return '$_temp0';
  }

  @override
  String homeTabCounted(String tab, String date) {
    return '$tab $date को चुकता होगा और पहले ही गिना जा चुका है।';
  }

  @override
  String homeStart(String name) {
    return '$name शुरू करें';
  }

  @override
  String homeStartAsItIs(String name) {
    return '$name जैसा है वैसा शुरू करें';
  }

  @override
  String homeStarting(String name) {
    return '$name शुरू हो रहा है…';
  }

  @override
  String get homeChangeFirst => 'पहले कुछ बदलें';

  @override
  String get homeChangeAmountFirst => 'पहले रक़म बदलें';

  @override
  String homeStarted(String name) {
    return '$name शुरू हो गया।';
  }

  @override
  String homeNextLineSemantics(String name, String start, String end) {
    return '$name की रेखा, $start से $end तक।';
  }

  @override
  String get homeStartNewPeriod => 'बजट की नई अवधि शुरू करें';

  @override
  String get homeReasonBillsUnavailable =>
      'बिल लोड नहीं हो सके, इसलिए वे शामिल नहीं हैं। आज की रक़म ज़्यादा हो सकती है।';

  @override
  String homeReasonOverBudget(String amount) {
    return 'आपने इस बजट की रक़म से $amount ज़्यादा ख़र्च किए हैं।';
  }

  @override
  String homeReasonOvercommitted(String amount) {
    return 'बिल और अलग रखे पैसे इस बजट में बचे पैसों से $amount ज़्यादा हैं।';
  }

  @override
  String homeReasonOverToday(String amount) {
    return 'आपने आज की सुरक्षित रक़म से $amount ज़्यादा ख़र्च किए हैं। कल की रक़म कम होगी।';
  }

  @override
  String get homeReasonNothingFreeAfter =>
      'बिल और अलग रखे पैसों के बाद ख़र्च के लिए कुछ नहीं बचा।';

  @override
  String get homeReasonNothingLeft => 'इस बजट में ख़र्च के लिए कुछ नहीं बचा।';

  @override
  String homeReasonReduced(String amount) {
    return 'बिल और अलग रखे पैसों की वजह से आज की रक़म $amount कम है।';
  }

  @override
  String homeAtRiskShort(String average, String short) {
    return 'अब तक के औसत से ($average प्रतिदिन, बिल भुगतान और आज को छोड़कर), यह बजट लगभग $short कम पर ख़त्म होगा।';
  }

  @override
  String homeAtRiskKeptAndSavings(String average, String amount) {
    return 'अब तक के औसत से ($average प्रतिदिन, बिल भुगतान और आज को छोड़कर), आप अलग रखे पैसों और बचत के लक्ष्य में से लगभग $amount इस्तेमाल कर लेंगे।';
  }

  @override
  String homeAtRiskSavings(String average, String amount) {
    return 'अब तक के औसत से ($average प्रतिदिन, बिल भुगतान और आज को छोड़कर), आप बचत के लक्ष्य में से लगभग $amount इस्तेमाल कर लेंगे।';
  }

  @override
  String homeAtRiskKept(String average, String amount) {
    return 'अब तक के औसत से ($average प्रतिदिन, बिल भुगतान और आज को छोड़कर), आप अलग रखे पैसों में से लगभग $amount इस्तेमाल कर लेंगे।';
  }

  @override
  String homeLessThanUnitAfter(String unit) {
    return 'बिल और अलग रखे पैसों के बाद प्रतिदिन $unit से कम बचा है।';
  }

  @override
  String homeLessThanUnit(String unit) {
    return 'इस बजट में प्रतिदिन $unit से कम बचा है।';
  }

  @override
  String homeBillPaymentsToday(String amount) {
    return 'आज के बिल भुगतान ($amount) पहले ही आपके बिलों में गिने जा चुके हैं और आज की रक़म से नहीं जाते।';
  }

  @override
  String homeUnlinkedBills(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'आने वाले $count बिल ($total) किसी बजट से नहीं जुड़े, इसलिए उनके लिए कुछ अलग नहीं रखा गया।',
      one:
          'आने वाला $count बिल ($total) किसी बजट से नहीं जुड़ा, इसलिए उसके लिए कुछ अलग नहीं रखा गया।',
    );
    return '$_temp0';
  }

  @override
  String homeCurrencyExcluded(int count, String codes, String currency) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$codes में $count जुड़े बिल शामिल नहीं हैं, क्योंकि यह बजट $currency इस्तेमाल करता है।',
      one:
          '$codes में $count जुड़ा बिल शामिल नहीं है, क्योंकि यह बजट $currency इस्तेमाल करता है।',
    );
    return '$_temp0';
  }

  @override
  String homeHeroSemanticsLeft(
    String amount,
    String status,
    String budget,
    String date,
    String spent,
    String left,
  ) {
    return 'आज का सुरक्षित ख़र्च, $amount। $status। $budget, $date तक। आज का ख़र्च $spent, आज के लिए बचे $left।';
  }

  @override
  String homeHeroSemanticsOver(
    String amount,
    String status,
    String budget,
    String date,
    String spent,
    String over,
  ) {
    return 'आज का सुरक्षित ख़र्च, $amount। $status। $budget, $date तक। आज का ख़र्च $spent, आज की रक़म से ज़्यादा $over।';
  }

  @override
  String homeTodayUsed(String percent) {
    return 'आज की रक़म का $percent% इस्तेमाल हुआ';
  }

  @override
  String homeDayOfPeriod(String day, String total) {
    return '$total में से दिन $day';
  }

  @override
  String homeDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन बचे',
    );
    return '$_temp0';
  }

  @override
  String homeDaysLeftInclToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन बचे, आज समेत',
    );
    return '$_temp0';
  }

  @override
  String homeAmountOverTotal(String amount, String total) {
    return '$total से $amount ज़्यादा';
  }

  @override
  String homeAmountLeftOfTotal(String amount, String total) {
    return '$total में से $amount बचे';
  }

  @override
  String homeOverSpread(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'यानी अगले $count दिनों में हर दिन लगभग $amount कम।',
      one: 'यानी अगले $count दिन लगभग $amount कम।',
    );
    return '$_temp0';
  }

  @override
  String homeTomorrowPreview(String amount) {
    return 'आज और कुछ ख़र्च न करें तो कल की रक़म लगभग $amount होगी।';
  }

  @override
  String get homeBillsNotLoaded => 'बिल लोड नहीं हो सके';

  @override
  String homePartBills(String amount) {
    return 'बिलों में $amount';
  }

  @override
  String homePartKept(String amount) {
    return '$amount अलग रखे';
  }

  @override
  String homePartSavings(String amount) {
    return '$amount का बचत लक्ष्य';
  }

  @override
  String get homeNothingSetAside => 'इस बजट से कुछ अलग नहीं रखा गया';

  @override
  String homeAfterParts(String parts) {
    return '$parts के बाद';
  }

  @override
  String homeUntilAfter(String date, String after) {
    return '$date तक, $after';
  }

  @override
  String get homeReadyAfterFirst => 'इस बजट में आपके पहले ख़र्च के बाद तैयार।';

  @override
  String homeNeedsFirstAndDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'आपका पहला ख़र्च और $count दिन और चाहिए।',
    );
    return '$_temp0';
  }

  @override
  String get homeReadyTomorrow => 'कल तैयार।';

  @override
  String homeReadyInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन और में तैयार।',
    );
    return '$_temp0';
  }

  @override
  String homeAmountShort(String amount) {
    return '$amount कम';
  }

  @override
  String get homeBillsNotIncluded => 'बिल शामिल नहीं';

  @override
  String get homeBillsOtherCurrency => 'दूसरी मुद्रा में बिल';

  @override
  String get homePrimingTitleMorning => 'हर सुबह आज का सुरक्षित ख़र्च पाएँ';

  @override
  String get homePrimingTitle => 'Monivo से याद दिलाने वाले संदेश पाएँ';

  @override
  String homePrimingMessageMorning(String time) {
    return 'Monivo इसे $time पर भेजता है और बिल देय होने से पहले याद दिलाता है। इन्हें पाने के लिए सूचनाएँ चालू करें।';
  }

  @override
  String get homePrimingMessage =>
      'Monivo बिल देय होने से पहले याद दिलाता है। इन्हें पाने के लिए सूचनाएँ चालू करें।';

  @override
  String get homePrimingAllow => 'सूचनाएँ चालू करें';

  @override
  String get homePaceEven => 'अब तक बिल्कुल बराबर रफ़्तार पर';

  @override
  String homePaceMore(String gap) {
    return 'आज तक बराबर रफ़्तार से लगभग $gap ज़्यादा';
  }

  @override
  String homePaceLess(String gap) {
    return 'आज तक बराबर रफ़्तार से लगभग $gap कम';
  }

  @override
  String homePaceSemantics(
    String caption,
    String spent,
    String day,
    String total,
    String planned,
  ) {
    return 'ख़र्च की रफ़्तार। $caption। $total में से दिन $day तक $spent ख़र्च; बराबर रफ़्तार से आज तक $planned होता।';
  }

  @override
  String get homePaceTitle => 'ख़र्च की रफ़्तार';

  @override
  String get homePaceEvenKey => 'बराबर रफ़्तार';

  @override
  String lineSpentPiece(String amount) {
    return '$amount ख़र्च';
  }

  @override
  String lineThisExpense(String amount) {
    return 'यह ख़र्च $amount';
  }

  @override
  String lineAmountLeft(String amount) {
    return '$amount बचे';
  }

  @override
  String lineDrawnToScale(String safe) {
    return 'आज के $safe पैमाने पर बने';
  }

  @override
  String lineDrawnToScaleRow(String safe) {
    return 'आज के $safe पैमाने पर, रेखा की शुरुआत में प्लेटफ़ॉर्म की तरह बने';
  }

  @override
  String lineNothingSpentYet(String head) {
    return '$head, अभी कुछ ख़र्च नहीं';
  }

  @override
  String lineThenOver(String amount) {
    return 'फिर $amount ज़्यादा, आज की रक़म के आगे';
  }

  @override
  String get linePastEnd => 'आज की रक़म के आगे';

  @override
  String lineThenDaysDaily(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'फिर $date तक $count दिन, हर दिन का एक निशान',
    );
    return '$_temp0';
  }

  @override
  String lineThenDaysWeekly(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'फिर $date तक $count दिन, हर हफ़्ते का एक निशान',
    );
    return '$_temp0';
  }

  @override
  String get lineTomorrowTakesAll => 'पूरा ज़्यादा ख़र्च कल पर जाएगा';

  @override
  String lineSharedByAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ज़्यादा ख़र्च इन सभी $count दिनों में बँटेगा',
    );
    return '$_temp0';
  }

  @override
  String get lineLastDayOfPeriod => 'आज अवधि का आख़िरी दिन है';

  @override
  String lineStripCompressed(int count, String over, String each) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'आज की रक़म से $over ज़्यादा, लगभग $each के $count टुकड़ों में, आज के बाद हर दिन का एक, जगह के लिए छोटे, पैमाने पर नहीं',
    );
    return '$_temp0';
  }

  @override
  String lineStripScaled(int count, String over, String each, String magnify) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'आज की रक़म से $over ज़्यादा, लगभग $each के $count टुकड़ों में, आज के बाद हर दिन का एक, प्लेटफ़ॉर्म के पैमाने से $magnify गुना बड़े',
    );
    return '$_temp0';
  }

  @override
  String get lineListboxLabel => 'प्लेटफ़ॉर्म पर आज के ख़र्च';

  @override
  String lineStopBillPart(String title, String amount) {
    return '$title $amount, अलग रखा';
  }

  @override
  String lineStopNotLinkedPart(String title, String amount) {
    return '$title $amount, अलग नहीं रखा';
  }

  @override
  String lineStopTabPart(String title) {
    return '$title का चुकता, पहले ही गिना हुआ';
  }

  @override
  String lineStopTabList(String owner, String name) {
    return '$name का चुकता, पहले ही गिना हुआ';
  }

  @override
  String get lineEndOfPeriod => 'अवधि का अंत';

  @override
  String lineListAndOxford(String items, String last) {
    return '$items, और $last';
  }

  @override
  String lineStopEndSemantics(String date) {
    return '$date, अवधि का अंत। विवरण खोलें';
  }

  @override
  String lineStopEndWithSemantics(String date, String stops) {
    return '$date, अवधि का अंत: $stops। विवरण खोलें';
  }

  @override
  String lineStopSemantics(String date, String stops) {
    return '$date: $stops। विवरण खोलें';
  }

  @override
  String get closeSavingsMet => 'बचत का लक्ष्य पूरा';

  @override
  String closeSavingsShort(String amount) {
    return 'बचत का लक्ष्य $amount से चूका';
  }

  @override
  String closeClosedUnder(String name, String amount) {
    return '$name $amount कम पर बंद हुआ';
  }

  @override
  String closeRanOver(String name, String amount) {
    return '$name में $amount ज़्यादा ख़र्च हुआ';
  }

  @override
  String get closeResultSavingsMet => 'बचत का लक्ष्य पूरा';

  @override
  String closeResultSavingsShort(String amount) {
    return 'बचत का लक्ष्य $amount से चूका';
  }

  @override
  String closeResultUnder(String amount) {
    return '$amount कम पर बंद हुआ';
  }

  @override
  String closeResultOver(String amount) {
    return '$amount ज़्यादा ख़र्च हुआ';
  }

  @override
  String closeRow(String name, String result) {
    return '$name: $result';
  }

  @override
  String closeRowSub(String date) {
    return '$date को ख़त्म हुआ। आधी रात तक यहाँ, फिर रिपोर्ट में।';
  }

  @override
  String closeRowSpoken(String name, String date, String result) {
    return '$name $date को ख़त्म हुआ: $result। देखें कैसा रहा';
  }

  @override
  String get closeSeeDays => 'दिन-ब-दिन देखें';

  @override
  String get closeLeftAtClose => 'बंद होने पर बचे';

  @override
  String get closeMoreNotSpent => 'और ख़र्च नहीं हुए';

  @override
  String get closeKeptAside => 'अलग रखे';

  @override
  String get closeSavingsGoal => 'बचत का लक्ष्य';

  @override
  String get closeSpent => 'ख़र्च';

  @override
  String closeUnpaid(int count, String names, String sum) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$names ($sum) चुकाए गए नहीं माने गए, इसलिए बचे हुए गिने गए।',
      one: '$names ($sum) चुकाया गया नहीं माना गया, इसलिए बचा हुआ गिना गया।',
    );
    return '$_temp0';
  }

  @override
  String closeUnpaidOwed(int count, String next) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ये अब भी बकाया हैं, इसलिए $next इन्हें अलग रखेगा।',
      one: 'यह अब भी बकाया है, इसलिए $next इसे अलग रखेगा।',
    );
    return '$_temp0';
  }

  @override
  String closeBillsInSpent(String amount) {
    return 'इसमें $amount अलग रखे बिल';
  }

  @override
  String get closeSavingsSpentToo => 'बचत का लक्ष्य भी ख़र्च हो गया';

  @override
  String get closeKeptSpentToo => 'अलग रखे पैसे भी ख़र्च हो गए';

  @override
  String closeBarWhole(String name, String amount) {
    return '$name के $amount पैमाने पर बने';
  }

  @override
  String closeBarOver(String whole, String over) {
    return '$whole: पूरा ख़र्च, फिर अंत के आगे $over ज़्यादा';
  }

  @override
  String closeBarParts(String whole, String parts) {
    return '$whole: $parts';
  }

  @override
  String closeMoreNotSpentAmount(String amount) {
    return '$amount और ख़र्च नहीं हुए';
  }

  @override
  String closeNotSpentAmount(String amount) {
    return '$amount ख़र्च नहीं हुए';
  }

  @override
  String closeGoalByEnd(String goal) {
    return 'अंत तक $goal का बचत लक्ष्य';
  }

  @override
  String closeGoalPartByEnd(String part, String goal) {
    return 'अंत तक $goal के बचत लक्ष्य में से $part';
  }

  @override
  String closeMonthGoalShort(String name, String goal, String spent) {
    return '$name का $goal का बचत लक्ष्य, बड़ा करके: इसमें से $spent ख़र्च';
  }

  @override
  String closeMonthLeftByStop(String amount) {
    return 'रुकने तक इसमें से $amount बचे';
  }

  @override
  String closeMonthWhatLeft(String name) {
    return '$name में जो बचा, बड़ा करके';
  }

  @override
  String closeMonthThenGoal(String goal) {
    return 'फिर रुकने तक $goal का बचत लक्ष्य';
  }

  @override
  String closeDayUnder(String day, String amount) {
    return '$day $amount कम पर बंद हुआ';
  }

  @override
  String closeDayOver(String day, String amount) {
    return '$day $amount ज़्यादा पर बंद हुआ';
  }

  @override
  String closeYesterdayUnder(String amount) {
    return 'कल $amount कम पर बंद हुआ';
  }

  @override
  String closeYesterdayOver(String amount) {
    return 'कल $amount ज़्यादा पर बंद हुआ';
  }

  @override
  String get closeTodaySame => 'इसलिए आज की रक़म वही है।';

  @override
  String closeTodayMore(String amount) {
    return 'इसलिए आज $amount ज़्यादा है।';
  }

  @override
  String closeTodayLess(String amount) {
    return 'इसलिए आज $amount कम है।';
  }

  @override
  String closeSince(String date) {
    return 'आपके पिछली बार देखने के बाद से, $date';
  }

  @override
  String closeSpentOf(String spent, String target) {
    return '$target में से $spent';
  }

  @override
  String closeQuietDay(String weekday, String day) {
    return '$weekday $day';
  }

  @override
  String closeQuietDayMonth(String weekday, String day, String month) {
    return '$weekday $day $month';
  }

  @override
  String closeQuietSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'कुछ दर्ज नहीं हुआ, इसलिए हर दिन बिना ख़र्च के बंद हुआ।',
      one: 'कुछ दर्ज नहीं हुआ, इसलिए दिन बिना ख़र्च के बंद हुआ।',
    );
    return '$_temp0';
  }

  @override
  String get closeAddForgotten => 'उन दिनों का कोई ख़र्च जोड़ें';

  @override
  String get closeGoesNote => 'आज का पहला ख़र्च दर्ज करते ही ये हट जाएँगे।';

  @override
  String get closeReviewDone =>
      'आज का दिन आधी रात को अपने आप बंद होगा। कल पहली बार देखने पर पता चलेगा कि यह कैसे ख़त्म हुआ।';

  @override
  String get reviewLoadFailedTitle => 'आज का हिसाब लोड नहीं हो सका';

  @override
  String get reviewLoadFailedMessage =>
      'आपका बजट और ख़र्च अब भी इसी फ़ोन पर हैं। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get reviewNoneTitle => 'आज कोई बजट नहीं चल रहा';

  @override
  String get reviewNoneMessage =>
      'समीक्षा चालू बजट के साथ चलती है, जब तक वह चल रहा हो।';

  @override
  String get reviewTitle => 'आज की समीक्षा';

  @override
  String reviewDateTime(String date, String time) {
    return '$date, $time';
  }

  @override
  String reviewOverShared(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'आज का $amount ज़्यादा ख़र्च अगले $count दिनों से कटेगा, इसलिए हर दिन थोड़ा कम मिलेगा।',
      one:
          'आज का $amount ज़्यादा ख़र्च अगले $count दिन से कटेगा, इसलिए वह थोड़ा कम होगा।',
    );
    return '$_temp0';
  }

  @override
  String reviewLeftShared(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'आज के बचे $amount अगले $count दिनों में बँटेंगे, इसलिए हर दिन थोड़ा ज़्यादा मिलेगा।',
      one:
          'आज के बचे $amount अगले $count दिन को मिलेंगे, इसलिए वह थोड़ा ज़्यादा होगा।',
    );
    return '$_temp0';
  }

  @override
  String reviewToday(String amount) {
    return 'आज $amount';
  }

  @override
  String reviewAbout(String amount) {
    return 'लगभग $amount';
  }

  @override
  String get reviewOutlinedEnd => 'रेखांकित सिरा';

  @override
  String get reviewForgotTitle => 'कुछ भूल गए?';

  @override
  String get reviewAddFromToday => 'आज का कोई ख़र्च जोड़ें';

  @override
  String get reviewNothingSpent => 'आज कुछ ख़र्च नहीं हुआ।';

  @override
  String reviewBarOver(String spent, String over, String today) {
    return 'आज: $spent ख़र्च, $today से $over ज़्यादा';
  }

  @override
  String reviewBarLeft(String spent, String left, String today) {
    return 'आज: $spent ख़र्च, $today में से $left बचे';
  }

  @override
  String reviewFigureOver(String amount) {
    return '$amount ज़्यादा';
  }

  @override
  String reviewFigureLeft(String amount) {
    return '$amount बचे';
  }

  @override
  String reviewTomorrowMore(String amount, String change) {
    return 'कल लगभग $amount, आज से $change ज़्यादा';
  }

  @override
  String reviewTomorrowLess(String amount, String change) {
    return 'कल लगभग $amount, आज से $change कम';
  }

  @override
  String get reviewTomorrowTitle => 'कल, अगर आज और कुछ ख़र्च न हो';

  @override
  String get insightWorthKnowing => 'जानने लायक';

  @override
  String get insightNoBudget =>
      'इस अवधि के ख़र्च की जानकारी पाने के लिए बजट की रक़म तय करें।';

  @override
  String insightGeneral(String spent, String total) {
    return 'आपने अपने $total के बजट में से $spent ख़र्च किए हैं।';
  }

  @override
  String insightBudgetOver(String name, String amount) {
    return '$name: आपने आज के सुरक्षित ख़र्च से $amount ज़्यादा ख़र्च किए हैं।';
  }

  @override
  String insightBudgetNear(String name, String percent, String left) {
    return '$name आज के सुरक्षित ख़र्च के $percent% पर है (आज के लिए $left बचे)।';
  }

  @override
  String insightBudgetWeeklyOver(String name, String amount) {
    return '$name: इस हफ़्ते का ख़र्च बजट के हफ़्ते के हिस्से से $amount ज़्यादा है।';
  }

  @override
  String insightBudgetProgress(
    int count,
    String name,
    String percent,
    String total,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$name ने अपने $total के बजट का $percent% इस्तेमाल कर लिया है, $count दिन बाक़ी हैं।',
      one:
          '$name ने अपने $total के बजट का $percent% इस्तेमाल कर लिया है, $count दिन बाक़ी है।',
    );
    return '$_temp0';
  }

  @override
  String insightOverBudget(String amount) {
    return 'आपने इस बजट की कुल रक़म से $amount ज़्यादा ख़र्च किए हैं। इस अवधि के बाक़ी दिनों के लिए कोई सुरक्षित रक़म नहीं बची।';
  }

  @override
  String insightProgress(int count, String percent) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'आपने इस बजट का $percent% इस्तेमाल कर लिया है, इसकी अवधि में $count दिन बचे हैं।',
      one:
          'आपने इस बजट का $percent% इस्तेमाल कर लिया है, इसकी अवधि में $count दिन बचा है।',
    );
    return '$_temp0';
  }

  @override
  String insightForecastShort(String average, String amount) {
    return 'हाल की लगभग $average प्रतिदिन की रफ़्तार से, यह बजट अपनी अवधि $amount कम पर ख़त्म कर सकता है।';
  }

  @override
  String insightForecastShortProtected(String average, String amount) {
    return 'हाल की लगभग $average प्रतिदिन की रफ़्तार से, यह बजट अपनी अवधि बिलों और अलग रखे पैसों की ज़रूरत से $amount कम पर ख़त्म कर सकता है।';
  }

  @override
  String insightForecastOk(String average, String amount) {
    return 'हाल की लगभग $average प्रतिदिन की रफ़्तार से, यह बजट अपनी अवधि लगभग $amount ख़र्च के लिए खुले रखकर ख़त्म करेगा।';
  }

  @override
  String insightForecastOkProtected(String average, String amount) {
    return 'हाल की लगभग $average प्रतिदिन की रफ़्तार से, यह बजट अपनी अवधि बिलों और अलग रखे पैसों के बाद लगभग $amount ख़र्च के लिए खुले रखकर ख़त्म करेगा।';
  }

  @override
  String get insightWithin => 'आप इस बजट के अंदर हैं। ऐसे ही चलते रहें!';

  @override
  String get linkBillsLoadBudgetFailed =>
      'यह बजट लोड नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get linkBillsLoadFailed =>
      'आपके बिल लोड नहीं हो सके। फिर से कोशिश करें।';

  @override
  String get linkBillsAllSetAside => 'आने वाले सभी बिल पहले से अलग रखे हैं।';

  @override
  String linkBillsLinked(int count, String budget) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बिल $budget से जोड़े गए।',
      one: '$count बिल $budget से जोड़ा गया।',
    );
    return '$_temp0';
  }

  @override
  String get linkBillsFailed => 'बिल जोड़े नहीं जा सके। फिर से कोशिश करें।';

  @override
  String linkBillsDue(String date, String amount) {
    return '$date को देय · $amount';
  }

  @override
  String linkBillsTitle(String budget) {
    return '$budget से बिल जोड़ें';
  }

  @override
  String get linkBillsSubtitle =>
      'जुड़े बिल चुकाए जाने तक इस बजट से अलग रखे जाते हैं।';

  @override
  String linkBillsOtherCurrency(String currency, String budgetCurrency) {
    return '$currency में · यह बजट $budgetCurrency इस्तेमाल करता है';
  }

  @override
  String get linkBillsSelect => 'जोड़ने के लिए बिल चुनें';

  @override
  String linkBillsLinkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बिल जोड़ें',
    );
    return '$_temp0';
  }

  @override
  String activityAndList(String list, String last) {
    return '$list और $last';
  }

  @override
  String activityOrList(String list, String last) {
    return '$list या $last';
  }

  @override
  String get activitySearch => 'ख़र्च खोजें';

  @override
  String get activitySearchHint => 'नाम, श्रेणी, #टैग या रक़म';

  @override
  String get activityCloseSearch => 'खोज बंद करें';

  @override
  String get activitySortAndFilter => 'क्रम और फ़िल्टर';

  @override
  String activitySortAndFilterOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'क्रम और फ़िल्टर, $count लागू',
    );
    return '$_temp0';
  }

  @override
  String get activityFilterByCategory => 'श्रेणी से फ़िल्टर करें';

  @override
  String get activityActiveFilters => 'लागू फ़िल्टर';

  @override
  String get activityAll => 'सभी';

  @override
  String get activityFilter => 'फ़िल्टर';

  @override
  String get activityMoreOptions => 'और विकल्प';

  @override
  String activityRemoveFilter(String name) {
    return 'फ़िल्टर हटाएँ: $name';
  }

  @override
  String get activityFiltersSet => 'क्रम और फ़िल्टर में लगाए फ़िल्टर';

  @override
  String get activityKindExpenses => 'ख़र्च';

  @override
  String get activityKindPayLater => 'बाद में चुकाएँ';

  @override
  String get activityKindBudgets => 'बजट';

  @override
  String get activityThisWeek => 'इस हफ़्ते';

  @override
  String get activityLastWeek => 'पिछले हफ़्ते';

  @override
  String get activityThisMonth => 'इस महीने';

  @override
  String get activityLastMonth => 'पिछले महीने';

  @override
  String get activityThisYear => 'इस साल';

  @override
  String get activityEarlier => 'पहले';

  @override
  String get spendingByDay => 'दिन के हिसाब से';

  @override
  String get spendingByCategory => 'श्रेणी के हिसाब से';

  @override
  String activitySince(String date) {
    return '$date से';
  }

  @override
  String activityUpTo(String value) {
    return '$value तक';
  }

  @override
  String activityOrMore(String amount) {
    return '$amount या ज़्यादा';
  }

  @override
  String activityFromDate(String date) {
    return '$date से';
  }

  @override
  String activityToDate(String date) {
    return '$date तक';
  }

  @override
  String activityMin(String amount) {
    return 'कम से कम $amount';
  }

  @override
  String activityMax(String amount) {
    return 'ज़्यादा से ज़्यादा $amount';
  }

  @override
  String get activityWithReceipt => 'रसीद के साथ';

  @override
  String get activityHasReceipt => 'रसीद है';

  @override
  String activityChipCount(int count, String label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$label, $count ख़र्च',
    );
    return '$_temp0';
  }

  @override
  String activityStatusLabel(String count, String sort) {
    return '$count। $sort';
  }

  @override
  String activityExpenseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ख़र्च',
    );
    return '$_temp0';
  }

  @override
  String activityCountShownOf(int total, int shown) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से $shown ख़र्च',
    );
    return '$_temp0';
  }

  @override
  String activityCountShownOfAmount(int total, int shown, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से $shown ख़र्च, $amount',
    );
    return '$_temp0';
  }

  @override
  String activityCountTagged(int count, String tags) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$tags टैग वाले $count ख़र्च',
    );
    return '$_temp0';
  }

  @override
  String activityCountTaggedAmount(int count, String tags, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$tags टैग वाले $count ख़र्च, $amount',
    );
    return '$_temp0';
  }

  @override
  String activityCountOf(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount के $count ख़र्च',
      one: '$amount का $count ख़र्च',
    );
    return '$_temp0';
  }

  @override
  String activityCountOfAmount(int count, String amount, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount के $count ख़र्च, कुल $total',
      one: '$amount का $count ख़र्च, $total',
    );
    return '$_temp0';
  }

  @override
  String activityCountMatch(int count, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '“$query” से मेल खाते $count ख़र्च',
    );
    return '$_temp0';
  }

  @override
  String activityCountMatchAmount(int count, String query, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '“$query” से मेल खाते $count ख़र्च, $amount',
    );
    return '$_temp0';
  }

  @override
  String get activityCountOnly => 'इकलौता ख़र्च';

  @override
  String activityCountOnlyAmount(String amount) {
    return 'इकलौता ख़र्च, $amount';
  }

  @override
  String activityCountAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count ख़र्च',
    );
    return '$_temp0';
  }

  @override
  String activityCountAllAmount(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count ख़र्च, $amount',
    );
    return '$_temp0';
  }

  @override
  String activitySortEveryDay(String sort) {
    return '$sort, सभी दिन एक साथ';
  }

  @override
  String get activitySortNewest => 'सबसे नए पहले';

  @override
  String get activitySortOldest => 'सबसे पुराने पहले';

  @override
  String get activitySortHighest => 'सबसे बड़ी रक़म';

  @override
  String get activitySortLowest => 'सबसे छोटी रक़म';

  @override
  String get activitySortAToZ => 'वर्णक्रम से';

  @override
  String get activitySortNewestHint => 'दिन, सबसे नए पहले';

  @override
  String get activitySortOldestHint => 'दिन, सबसे पुराने पहले';

  @override
  String get activitySortHighestHint => 'एक सूची, सबसे बड़ा पहले';

  @override
  String get activitySortLowestHint => 'एक सूची, सबसे छोटा पहले';

  @override
  String get activityShowNone => 'कोई ख़र्च मेल नहीं खाता';

  @override
  String activityShowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ख़र्च दिखाएँ',
    );
    return '$_temp0';
  }

  @override
  String activitySearchFiltersEmptyTitle(int filters, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      filters,
      locale: localeName,
      other: 'इन फ़िल्टरों के साथ “$query” से कुछ मेल नहीं खाता',
      one: 'इस फ़िल्टर के साथ “$query” से कुछ मेल नहीं खाता',
    );
    return '$_temp0';
  }

  @override
  String activityNothingMatches(String query) {
    return '“$query” से कुछ मेल नहीं खाता।';
  }

  @override
  String activityNothingMatchesIn(String budget, String query) {
    return '$budget में “$query” से कुछ मेल नहीं खाता।';
  }

  @override
  String activityMatchWithoutFilter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इस फ़िल्टर के बिना $count मेल खाते हैं।',
      one: 'इस फ़िल्टर के बिना $count मेल खाता है।',
    );
    return '$_temp0';
  }

  @override
  String activityMatchWithoutFilters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इन फ़िल्टरों के बिना $count मेल खाते हैं।',
      one: 'इन फ़िल्टरों के बिना $count मेल खाता है।',
    );
    return '$_temp0';
  }

  @override
  String activityLeadSpent(String amount) {
    return '$amount ख़र्च हुए';
  }

  @override
  String activityLeadSpentIn(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिनों में $amount ख़र्च हुए',
      one: '$count दिन में $amount ख़र्च हुए',
    );
    return '$_temp0';
  }

  @override
  String activityNotActive(String budget) {
    return 'यह चालू बजट नहीं है। ‘आज’ $budget के हिसाब से चलता है।';
  }

  @override
  String get activityEachKeepsBudget => 'हर ख़र्च अपने बजट में रहता है';

  @override
  String activityBudgetShown(String name) {
    return 'दिख रहा बजट: $name। बजट बदलें';
  }

  @override
  String activityMenuBudgetShown(String name) {
    return 'दिख रहा बजट: $name। बजट बदलें';
  }

  @override
  String activityMenuBudgetsShown(String names) {
    return 'दिख रहे बजट: $names। बजट बदलें';
  }

  @override
  String get activityChooseBudgets => 'बजट चुनें';

  @override
  String get activityNoActiveBudget => 'कोई चालू बजट नहीं';

  @override
  String activityNowActive(String name) {
    return '$name अब चालू है। ‘आज’ इसके हिसाब से चलता है।';
  }

  @override
  String activityShowingOnly(String name) {
    return 'सिर्फ़ $name दिख रहा है।';
  }

  @override
  String activityAcross(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बजट में',
    );
    return '$_temp0';
  }

  @override
  String get activitySummary => 'सारांश';

  @override
  String activitySummaryCountAverage(int count, String average) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ख़र्च · औसतन $average हर एक',
    );
    return '$_temp0';
  }

  @override
  String get activityBudgetsLoadFailed =>
      'आपके बजट लोड नहीं हो सके। फिर से कोशिश करें।';

  @override
  String get activityRefreshFailed =>
      'ख़र्च रीफ़्रेश नहीं हो सके। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get activityLoadFailedTitle => 'ख़र्च लोड नहीं हो सके';

  @override
  String get activityLoadFailedMessage =>
      'आपके ख़र्च अब भी इसी फ़ोन पर हैं। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get activitySelectOneBudget => 'जोड़ने के लिए कम से कम एक बजट चुनें।';

  @override
  String activityDayTitleToday(String date) {
    return 'आज, $date';
  }

  @override
  String activityDayOf(String spent, String target) {
    return '$target में से $spent';
  }

  @override
  String activityDayShownOf(String shown, String spent) {
    return '$spent ख़र्च में से $shown दिख रहे';
  }

  @override
  String activityDayLeft(String amount) {
    return '$amount बचे';
  }

  @override
  String activityDayUnder(String amount) {
    return '$amount कम';
  }

  @override
  String activityDayOver(String amount) {
    return '$amount ज़्यादा';
  }

  @override
  String activitySpentAmount(String amount) {
    return '$amount ख़र्च';
  }

  @override
  String activityItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम',
    );
    return '$_temp0';
  }

  @override
  String get activityUncategorised => 'बिना श्रेणी';

  @override
  String activityOnTab(String tab) {
    return 'बाद में चुकाएँ, $tab';
  }

  @override
  String get activityAddedWhileLocked => 'लॉक के दौरान जोड़ा';

  @override
  String get activityRowLocked => 'लॉक के दौरान जोड़ा';

  @override
  String get activityInfoAction => 'ख़र्च और बजट का ब्योरा';

  @override
  String get activityMoreActions => 'और विकल्प';

  @override
  String activityCategoryAndTime(String category, String time) {
    return '$category, $time';
  }

  @override
  String activityRowBudget(String name) {
    return 'बजट $name';
  }

  @override
  String activityRowTag(String tag) {
    return 'टैग $tag';
  }

  @override
  String get activityRowReceipt => 'रसीद लगी है';

  @override
  String activityPaidTab(String tab) {
    return '$tab चुकाया';
  }

  @override
  String get activityPayLaterPayment => 'बाद में चुकाने का भुगतान';

  @override
  String activityPayLaterPaymentAt(String time) {
    return 'बाद में चुकाने का भुगतान · $time';
  }

  @override
  String get activityNotSpending => 'ख़र्च नहीं';

  @override
  String activityPaidTabLabel(String tab, String amount) {
    return '$tab चुकाया, $amount, बाद में चुकाने का भुगतान, ख़र्च नहीं';
  }

  @override
  String activityPaidTabLabelAt(String tab, String amount, String time) {
    return '$tab चुकाया, $amount, $time, बाद में चुकाने का भुगतान, ख़र्च नहीं';
  }

  @override
  String activityBudgetStarted(String name) {
    return '$name शुरू हुआ';
  }

  @override
  String activityBudgetEnded(String name) {
    return '$name ख़त्म हुआ';
  }

  @override
  String activityBudgetMarkerDetail(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount · $count दिन',
    );
    return '$_temp0';
  }

  @override
  String get activityClearFilters => 'फ़िल्टर हटाएँ';

  @override
  String get activityClearSearch => 'खोज साफ़ करें';

  @override
  String get activityNoExpensesTitle => 'अभी कोई ख़र्च नहीं';

  @override
  String get activityNoExpensesMessage =>
      'जो भी ख़र्च करें उसे दर्ज करें, वह यहाँ दिन के हिसाब से दिखेगा।';

  @override
  String get activityAddFirst => 'अपना पहला ख़र्च जोड़ें';

  @override
  String get activityNothingToShow => 'दिखाने को कुछ नहीं';

  @override
  String get activityNothingToShowMessage => 'आपके ख़र्च यहाँ दिखेंगे।';

  @override
  String get activityEmptySearch => 'इस खोज से कुछ मेल नहीं खाता';

  @override
  String get activityEmptySearchFilter => 'खोज और फ़िल्टर से कुछ मेल नहीं खाता';

  @override
  String get activityEmptySearchFilters =>
      'खोज और फ़िल्टरों से कुछ मेल नहीं खाता';

  @override
  String get activityEmptyFilter => 'इस फ़िल्टर से कुछ मेल नहीं खाता';

  @override
  String get activityEmptyFilters => 'इन फ़िल्टरों से कुछ मेल नहीं खाता';

  @override
  String activityInBudget(String budget) {
    return ' $budget के';
  }

  @override
  String get activityInTheseBudgets => ' इन बजट के';

  @override
  String activityHidesSearch(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'यह खोज$where सभी $count ख़र्च छिपा रही है।',
      one: 'यह खोज$where इकलौता ख़र्च छिपा रही है।',
    );
    return '$_temp0';
  }

  @override
  String activityHidesSearchFilter(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'खोज और फ़िल्टर$where सभी $count ख़र्च छिपा रहे हैं।',
      one: 'खोज और फ़िल्टर$where इकलौता ख़र्च छिपा रहे हैं।',
    );
    return '$_temp0';
  }

  @override
  String activityHidesSearchFilters(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'खोज और फ़िल्टरों ने$where सभी $count ख़र्च छिपा रखे हैं।',
      one: 'खोज और फ़िल्टरों ने$where इकलौता ख़र्च छिपा रखा है।',
    );
    return '$_temp0';
  }

  @override
  String activityHidesFilter(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'यह फ़िल्टर$where सभी $count ख़र्च छिपा रहा है।',
      one: 'यह फ़िल्टर$where इकलौता ख़र्च छिपा रहा है।',
    );
    return '$_temp0';
  }

  @override
  String activityHidesFilters(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ये फ़िल्टर$where सभी $count ख़र्च छिपा रहे हैं।',
      one: 'ये फ़िल्टर$where इकलौता ख़र्च छिपा रहे हैं।',
    );
    return '$_temp0';
  }

  @override
  String get activityBudgetsAlone =>
      'बजट की शुरुआत और अंत तभी दिखते हैं जब कोई और फ़िल्टर या खोज लागू न हो।';

  @override
  String get activityNoBudgetMarkers => 'कोई बजट न शुरू हुआ, न ख़त्म हुआ।';

  @override
  String get activityWhatNoExpense => 'कोई ख़र्च नहीं';

  @override
  String get activityWhatNoBill => 'कोई बिल भुगतान नहीं';

  @override
  String activityWhatNoCategoryExpense(String category) {
    return '$category का कोई ख़र्च नहीं';
  }

  @override
  String activityWhatNoCategoryBill(String category) {
    return '$category का कोई बिल भुगतान नहीं';
  }

  @override
  String activityWhatBetween(String min, String max) {
    return ', $min से $max के बीच';
  }

  @override
  String activityWhatAtLeast(String amount) {
    return ', $amount या ज़्यादा का';
  }

  @override
  String activityWhatAtMost(String amount) {
    return ', $amount या कम का';
  }

  @override
  String activityWhatMatching(String query) {
    return ', “$query” से मेल खाता';
  }

  @override
  String activityWhatTagged(String tags) {
    return ', $tags टैग वाला';
  }

  @override
  String get activityWhatReceipt => ', रसीद के साथ';

  @override
  String get activityWhatPaidLater => ', बाद में चुकाया गया';

  @override
  String get activityWhatToday => ', आज';

  @override
  String get activityWhatYesterday => ', कल';

  @override
  String get activityWhatThisWeek => ', इस हफ़्ते';

  @override
  String get activityWhatLastWeek => ', पिछले हफ़्ते';

  @override
  String get activityWhatThisMonth => ', इस महीने';

  @override
  String get activityWhatLastMonth => ', पिछले महीने';

  @override
  String get activityWhatThisYear => ', इस साल';

  @override
  String activityWhatOn(String date) {
    return ', $date को';
  }

  @override
  String activityWhatIn(String dates) {
    return ', $dates में';
  }

  @override
  String activityWhatSince(String date) {
    return ', $date से';
  }

  @override
  String activityWhatUpTo(String date) {
    return ', $date तक';
  }

  @override
  String get activityWhatNotBills => ', बिल भुगतान छोड़कर';

  @override
  String get activityWhatEnd => '।';

  @override
  String get activityInfoCombinedTitle => 'सभी ख़र्च एक साथ';

  @override
  String get activityInfoCombinedWhat =>
      'एक सूची जिसमें आपके चुने हर बजट के ख़र्च हैं, ताकि आप उन्हें साथ में मिलाकर देख सकें। बजट आपस में नहीं मिलते: हर बजट की अपनी रक़म, अवधि और आज का सुरक्षित ख़र्च रहता है।';

  @override
  String get activityInfoCombinedHow =>
      'चुने गए बजट के ख़र्च एक सूची में आते हैं, दिन के हिसाब से समूह में और आपके चुने क्रम में। चिप्स के नीचे वाली लाइन खोज और फ़िल्टर के बाद दिख रहे ख़र्च गिनती है और उनका जोड़ बताती है।';

  @override
  String get activityInfoCombinedNotes =>
      '• हर ख़र्च अब भी अपने मूल बजट का है। हर पंक्ति का टैग बताता है कि किसका\n• ख़र्च का बजट, श्रेणी, रक़म, तारीख़ और समय देखने के लिए पंक्ति के जानकारी आइकन पर टैप करें\n• सिर्फ़ वे बजट चुने जा सकते हैं जो संग्रहित नहीं हैं\n• खोज, फ़िल्टर और क्रम सभी चुने बजट पर लागू होते हैं\n• बजट बदलने या अपने चालू बजट पर लौटने के लिए शीर्षक के नीचे बजट मेन्यू खोलें';

  @override
  String get activityInfoWhat =>
      'आपके चालू बजट का हर ख़र्च। ‘दिन के हिसाब से’ उन्हें लाइन पर एक-एक दिन करके दिखाता है: हर दिन बताता है कि उस दिन की रक़म के मुक़ाबले कितना ख़र्च हुआ और दिन कम पर ख़त्म हुआ या ज़्यादा पर। ‘श्रेणी के हिसाब से’ दिखाता है कि पैसा कहाँ गया। बजट बदलने या कई बजट साथ देखने के लिए शीर्षक के नीचे बजट के नाम पर टैप करें।';

  @override
  String get activityInfoHow =>
      'किसी दिन की रक़म उस दिन का सुरक्षित ख़र्च है: उस सुबह ख़र्च के लिए जो खुला था, बचे दिनों में बाँटा हुआ। कम या ज़्यादा का मतलब है वह रक़म घटा उस दिन का ख़र्च। फ़िल्टर या खोज लागू होने पर हर दिन बताता है कि उसके ख़र्च का कितना हिस्सा दिख रहा है।';

  @override
  String get activityInfoNotes =>
      '• श्रेणी चिप्स और ‘क्रम और फ़िल्टर’ सूची को छोटा करते हैं; चिप्स के नीचे की लाइन बताती है कि कितने ख़र्च दिख रहे हैं, और ‘फ़िल्टर हटाएँ’ इसे ख़त्म करता है\n• सबसे बड़ी और सबसे छोटी रक़म सभी दिनों की एक सूची बनाते हैं\n• हर ख़र्च एक बजट का होता है और उसी बजट के आज के सुरक्षित ख़र्च में गिना जाता है\n• किसी ख़र्च को मिटाने के लिए उसे बाईं ओर स्वाइप करें: पहले पूछा जाता है, और उसके बाद 4 सेकंड तक ‘वापस लें’ मिलता है\n• किसी ख़र्च को बदलने, दोहराने, दूसरी जगह ले जाने या मिटाने के लिए उसे दबाकर रखें';

  @override
  String get spendingMixedCurrencies =>
      'ये बजट अलग-अलग मुद्राओं में हैं, इसलिए इनकी श्रेणियाँ एक साथ नहीं जोड़ी जा सकतीं।';

  @override
  String get spendingViewOne => 'एक बजट देखें';

  @override
  String get spendingShowsByDay => 'इन्हें दिन के हिसाब से दिखाता है';

  @override
  String get spendingNotOverYet => 'अब तक किसी दिन ज़्यादा नहीं';

  @override
  String spendingOverOnDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन ज़्यादा',
    );
    return '$_temp0';
  }

  @override
  String spendingOverOn(String days) {
    return '$days को ज़्यादा';
  }

  @override
  String get spendingDayByDay => 'दिन-ब-दिन';

  @override
  String spendingDayByDayLabel(String summary) {
    return 'दिन-ब-दिन, $summary';
  }

  @override
  String get activityInfoSheetTitle => 'ख़र्च की जानकारी';

  @override
  String get activityInfoSheetSub => 'यह ख़र्च सिर्फ़ एक बजट का है।';

  @override
  String get activityUnknownBudget => 'अनजान बजट';

  @override
  String get activityTime => 'समय';

  @override
  String get activityNotSet => 'तय नहीं';

  @override
  String get activityMenuArchived => 'संग्रहित';

  @override
  String activityMenuDayOf(String day, String total, String date) {
    return '$total में से दिन $day, $date को ख़त्म';
  }

  @override
  String activityMenuStarts(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$date से शुरू, $count दिन चलेगा',
    );
    return '$_temp0';
  }

  @override
  String activityMenuEnded(String date) {
    return '$date को ख़त्म हुआ';
  }

  @override
  String get activityMenuAbout => 'बजट और इस सूची के बारे में';

  @override
  String get activityMenuShownTitle => 'ख़र्च में दिख रहे';

  @override
  String get activityMenuActiveTitle => 'चालू बजट';

  @override
  String activityMenuShowsAll(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‘ख़र्च’ सभी $count दिखाता है। ‘आज’ $name के हिसाब से चलता है।',
    );
    return '$_temp0';
  }

  @override
  String get activityMenuFollowIt => '‘आज’ और ‘ख़र्च’ इसके हिसाब से चलते हैं।';

  @override
  String get activityMenuOneList => 'ख़र्च में एक सूची';

  @override
  String get activityMenuShowOne =>
      'सिर्फ़ एक दिखाएँ। ‘आज’ उसी के हिसाब से चलेगा।';

  @override
  String get activityMenuLoading => 'आपके बजट लोड हो रहे हैं…';

  @override
  String get activityMenuNeedsBudgets => 'पहले आपके बजट लोड होने चाहिए';

  @override
  String get activityMenuChange => 'बजट बदलें';

  @override
  String get activityMenuTogether => 'बजट एक साथ देखें';

  @override
  String get activityMenuAddRemove => 'बजट जोड़ें या हटाएँ';

  @override
  String get activityMenuTwoOrMore => 'दो या ज़्यादा बजट से एक सूची';

  @override
  String get activityMenuPeriods => 'पिछली अवधियाँ और दूसरी तारीख़ें';

  @override
  String get activityMenuPeriodsLine => '‘आज’ बदले बिना पीछे देखें';

  @override
  String get activityMenuManage => 'बजट सँभालें';

  @override
  String get activityMenuManageLine => 'जोड़ें, बदलें या संग्रहित करें';

  @override
  String get activityMenuTickOne => 'एक और बजट चुनें';

  @override
  String activityMenuShowingThese(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ये $count अभी दिख रहे हैं',
    );
    return '$_temp0';
  }

  @override
  String activityMenuShowTogether(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बजट एक साथ दिखाएँ',
    );
    return '$_temp0';
  }

  @override
  String get activityMenuTogetherTitle => 'एक साथ देखें';

  @override
  String get activityMenuTogetherSub =>
      'दो या ज़्यादा चुनें। हर बजट की अपनी रक़म और तारीख़ें रहती हैं।';

  @override
  String get activityMenuLoadingBudgets => 'बजट लोड हो रहे हैं';

  @override
  String get activityMenuLoadFailed =>
      'आपके बजट लोड नहीं हो सके। कुछ नहीं बदला।';

  @override
  String get activitySheetShow => 'दिखाएँ';

  @override
  String get activitySheetWhen => 'कब';

  @override
  String get activitySheetThisBudget => 'यह बजट';

  @override
  String get activitySheetDates => 'तारीख़ें…';

  @override
  String activitySheetDatesChange(String range) {
    return 'तारीख़ें: $range। बदलें';
  }

  @override
  String get activitySheetChooseDates => 'तारीख़ें चुनें';

  @override
  String get activitySheetAllCategories => 'सभी श्रेणियाँ';

  @override
  String activitySheetCategoryChange(String name) {
    return 'श्रेणी: $name। बदलें';
  }

  @override
  String get activitySheetSort => 'क्रम';

  @override
  String get activitySheetMoreFilters => 'और फ़िल्टर';

  @override
  String get activitySheetMoreFiltersValue => 'रक़म, टैग, रसीद';

  @override
  String get activitySheetAtLeast => 'कम से कम';

  @override
  String get activitySheetAtMost => 'ज़्यादा से ज़्यादा';

  @override
  String get activitySheetTags => 'टैग';

  @override
  String get activitySheetReceiptOnly => 'सिर्फ़ रसीद वाले';

  @override
  String activitySheetLineLabel(String label, String value) {
    return '$label: $value';
  }

  @override
  String get activityDatesTapFirst => 'पहला दिन टैप करें, फिर आख़िरी।';

  @override
  String activityDatesNone(String days) {
    return '$days · कोई ख़र्च नहीं';
  }

  @override
  String activityDatesCount(int count, String days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$days · $count ख़र्च',
    );
    return '$_temp0';
  }

  @override
  String get activityDatesHelp =>
      'पहला दिन टैप करें, फिर आख़िरी। आज के बाद के दिनों में अभी कोई ख़र्च नहीं है।';

  @override
  String get activityDatesNoExpenses => 'इन दिनों में कोई ख़र्च नहीं';

  @override
  String activityDatesDayToday(String day) {
    return '$day, आज';
  }

  @override
  String activityDatesDayLater(String day) {
    return '$day, अभी कोई ख़र्च नहीं';
  }

  @override
  String get activityFilterFromDate => 'शुरुआती तारीख़';

  @override
  String get activityFilterToDate => 'आख़िरी तारीख़';

  @override
  String get activityFilterTitle => 'फ़िल्टर';

  @override
  String get activityFilterReset => 'रीसेट करें';

  @override
  String get activityFilterDateRange => 'तारीख़ की सीमा';

  @override
  String get activityFilterFrom => 'से';

  @override
  String get activityFilterTo => 'तक';

  @override
  String get activityFilterClearStart => 'शुरुआती तारीख़ हटाएँ';

  @override
  String get activityFilterClearEnd => 'आख़िरी तारीख़ हटाएँ';

  @override
  String get activityFilterAmountRange => 'रक़म की सीमा';

  @override
  String get activityFilterMin => 'न्यूनतम';

  @override
  String get activityFilterMax => 'अधिकतम';

  @override
  String get activityFilterTagHint => 'टैग जोड़ें, जैसे लंच';

  @override
  String get activityFilterAddTag => 'टैग जोड़ें';

  @override
  String get activityFilterReceiptOnly => 'सिर्फ़ रसीद वाले ख़र्च';

  @override
  String get expenseOpenFailed => 'यह ख़र्च खुल नहीं सका। फिर से कोशिश करें।';

  @override
  String get expenseChooseBudgetFirst => 'पहले इस ख़र्च के लिए बजट चुनें।';

  @override
  String get expenseAdded => 'ख़र्च जोड़ा गया';

  @override
  String get expenseSaveFailed => 'ख़र्च सेव नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get expenseUpdated => 'ख़र्च अपडेट हुआ';

  @override
  String get expenseChangesFailed =>
      'आपके बदलाव सेव नहीं हो सके। फिर से कोशिश करें।';

  @override
  String get expenseDeleteFailed =>
      'ख़र्च मिटाया नहीं जा सका। फिर से कोशिश करें।';

  @override
  String get expenseDeleted => 'ख़र्च हटाया गया';

  @override
  String get expenseBack => 'ख़र्च वापस आ गया';

  @override
  String get expenseRestoreFailed =>
      'ख़र्च वापस नहीं लाया जा सका। फिर से कोशिश करें।';

  @override
  String get expenseNotFound => 'ख़र्च नहीं मिला';

  @override
  String get expenseIdEmpty => 'ख़र्च की पहचान ख़ाली नहीं हो सकती';

  @override
  String get expenseInvalidReceipt => 'रसीद का पता सही नहीं है';

  @override
  String expenseTooManyTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count से ज़्यादा टैग नहीं जोड़े जा सकते',
    );
    return '$_temp0';
  }

  @override
  String expenseTagTooLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'टैग $count अक्षरों तक का हो सकता है',
    );
    return '$_temp0';
  }

  @override
  String expenseTagLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'आप $count टैग तक जोड़ सकते हैं',
    );
    return '$_temp0';
  }

  @override
  String expenseTagAlready(String tag) {
    return 'पहले ही $tag के रूप में जुड़ा है';
  }

  @override
  String expenseRemoveTag(String tag) {
    return 'टैग $tag हटाएँ';
  }

  @override
  String get expenseAddTagHint => 'टैग जोड़ें';

  @override
  String get expenseFinishFailed => 'यह पूरा नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get expenseEditTitle => 'ख़र्च बदलें';

  @override
  String get expenseTitle => 'ख़र्च';

  @override
  String get expenseBackToSpending => 'ख़र्च पर वापस जाएँ';

  @override
  String get expenseOpenFailedTitle => 'यह ख़र्च खुल नहीं सका';

  @override
  String get expenseOpenFailedMessage =>
      'यह अब भी इसी फ़ोन पर है। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get expenseNotFoundMessage =>
      'शायद इसे किसी दूसरी स्क्रीन पर मिटा दिया गया।';

  @override
  String get expenseBackToExpenses => 'ख़र्चों पर वापस जाएँ';

  @override
  String expenseFromBudget(String budget) {
    return '$budget से';
  }

  @override
  String expenseCategoryFromBudget(String category, String budget) {
    return '$category, $budget से';
  }

  @override
  String get expenseShareOfDay => 'दिन में हिस्सा';

  @override
  String expenseShareValue(String percent, String amount) {
    return '$amount का $percent%';
  }

  @override
  String get expenseReceipt => 'रसीद';

  @override
  String get expensePaidBill => 'चुकाया गया बिल';

  @override
  String expenseOnTab(String tab) {
    return '$tab पर';
  }

  @override
  String expenseTabPaidOf(String paid, String amount) {
    return '$amount में से $paid चुकाया';
  }

  @override
  String get expenseDuplicate => 'दोहराएँ';

  @override
  String get expenseMoveToBudget => 'दूसरे बजट में ले जाएँ';

  @override
  String get expenseDeleteExpense => 'ख़र्च मिटाएँ';

  @override
  String expenseAddedOn(String date) {
    return '$date को जोड़ा';
  }

  @override
  String expenseAddedEdited(String date, String edited) {
    return '$date को जोड़ा, $edited को बदला';
  }

  @override
  String get expenseOpenPhoto => 'फ़ोटो खोलें';

  @override
  String get expenseNotOnPhone => 'इस फ़ोन पर नहीं';

  @override
  String get expenseReceiptUnavailable => 'रसीद उपलब्ध नहीं';

  @override
  String get expenseDuplicateHint => 'इन्हीं ब्योरों से नया ख़र्च शुरू करें';

  @override
  String get expenseUndoHint => 'कुछ सेकंड तक आप इसे वापस ले सकते हैं';

  @override
  String expenseDeleteTitle(String name) {
    return '$name मिटाएँ?';
  }

  @override
  String get expenseDeleteTitleUnnamed => 'यह ख़र्च मिटाएँ?';

  @override
  String expenseEffectTodaysAmount(String amount) {
    return 'आज की रक़म $amount हो जाएगी।';
  }

  @override
  String expenseEffectOverToday(String amount) {
    return 'आज की रक़म से ज़्यादा $amount हो जाएगा।';
  }

  @override
  String expenseEffectLeftToday(String amount) {
    return 'आज के लिए बचे $amount हो जाएँगे।';
  }

  @override
  String expenseFacts(String amount, String when) {
    return '$amount, $when।';
  }

  @override
  String expenseFactsTime(String amount, String when, String time) {
    return '$amount, $when, $time।';
  }

  @override
  String expenseFactsCategory(String amount, String category, String when) {
    return '$category पर $amount, $when।';
  }

  @override
  String expenseFactsCategoryTime(
    String amount,
    String category,
    String when,
    String time,
  ) {
    return '$category पर $amount, $when, $time।';
  }

  @override
  String get expenseNoOtherBudget => 'ले जाने के लिए कोई दूसरा बजट नहीं है।';

  @override
  String expenseMoveCurrency(String currency) {
    return 'यह $currency में है। रक़म बदली नहीं जाती, इसलिए यह ख़र्च यहाँ नहीं जा सकता।';
  }

  @override
  String expenseMoveOutside(String date) {
    return 'इस ख़र्च की तारीख़ $date है, जो इस अवधि से बाहर है।';
  }

  @override
  String get expenseMoveTitle => 'बजट में ले जाएँ';

  @override
  String get expenseMoveRule =>
      'ख़र्च की तारीख़ बजट की अवधि में होनी चाहिए, और बजट की मुद्रा भी वही होनी चाहिए।';

  @override
  String expensePaidBillMoveHint(String title) {
    return 'चुकाया गया बिल: $title। इसे ले जाने से यह बिल से अलग हो जाएगा।';
  }

  @override
  String get expensePaidBillMoveRowHint =>
      'बिल से अलग करता है। वापस नहीं लिया जा सकता।';

  @override
  String expenseBillStaysPaidIf(String title) {
    return 'यह ख़र्च मिटाने या ले जाने पर भी $title चुकाया हुआ रहेगा।';
  }

  @override
  String expenseBillBackTodaysAmount(String amount, String figure) {
    return '$amount वापस ‘ख़र्च के लिए खुला’ में जाएगा और आज की रक़म $figure हो जाएगी।';
  }

  @override
  String expenseBillBackOverToday(String amount, String figure) {
    return '$amount वापस ‘ख़र्च के लिए खुला’ में जाएगा और आज की रक़म से ज़्यादा $figure हो जाएगा।';
  }

  @override
  String expenseBillBackLeftToday(String amount, String figure) {
    return '$amount वापस ‘ख़र्च के लिए खुला’ में जाएगा और आज के लिए बचे $figure हो जाएँगे।';
  }

  @override
  String expenseBillStaysPaid(String title) {
    return '$title चुकाया हुआ रहेगा।';
  }

  @override
  String get expenseDateHelp => 'ख़र्च की तारीख़';

  @override
  String get expenseSelectDate => 'तारीख़ चुनें';

  @override
  String expenseDateLabel(String value) {
    return 'तारीख़, $value';
  }

  @override
  String expenseDateLabelError(String value, String error) {
    return 'तारीख़, $value, $error';
  }

  @override
  String get expenseTimeHelp => 'ख़र्च का समय';

  @override
  String get expenseSelectTime => 'समय चुनें';

  @override
  String expenseTimeLabel(String value) {
    return 'समय, $value';
  }

  @override
  String expenseOutsidePeriod(String budget, String dates) {
    return '$budget बजट की अवधि ($dates) से बाहर।';
  }

  @override
  String get expenseCameraFailed =>
      'कैमरा नहीं खुल सका। देखें कि Monivo उसे इस्तेमाल कर सकता है।';

  @override
  String get expenseImageFailed =>
      'वह तस्वीर नहीं जुड़ सकी। कोई दूसरी आज़माएँ।';

  @override
  String get expenseAttachReceipt => 'रसीद जोड़ें';

  @override
  String get expenseTakePhoto => 'फ़ोटो लें';

  @override
  String get expenseFromGallery => 'गैलरी से चुनें';

  @override
  String get expenseAddPhoto => 'फ़ोटो जोड़ें';

  @override
  String get expenseKeptOnPhone => 'सिर्फ़ इसी फ़ोन पर रखी जाती है।';

  @override
  String get expenseReplace => 'बदलें';

  @override
  String get expenseReceiptMissingTitle => 'यह फ़ोटो इस फ़ोन पर नहीं है';

  @override
  String get expenseReceiptMissingMessage =>
      'शायद यह मिटा दी गई, या किसी दूसरे फ़ोन के बैकअप से आई है।';

  @override
  String get expenseRemoveReceipt => 'रसीद हटाएँ';

  @override
  String get expenseChooseAnother => 'दूसरी चुनें';

  @override
  String get expenseReceiptRemoved => 'रसीद हटाई गई';

  @override
  String get expenseReceiptPhoto => 'रसीद की फ़ोटो';

  @override
  String get expenseChooseCategory => 'श्रेणी चुनें';

  @override
  String get expenseFindCategory => 'श्रेणी खोजें';

  @override
  String get expenseNotUsedYet => 'अभी इस्तेमाल नहीं हुई';

  @override
  String expenseCategoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count श्रेणियाँ',
      one: '$count श्रेणी',
    );
    return '$_temp0';
  }

  @override
  String expenseCategoryCountRanked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count श्रेणियाँ, सबसे ज़्यादा इस्तेमाल वाली पहले',
      one: '$count श्रेणी, सबसे ज़्यादा इस्तेमाल वाली पहले',
    );
    return '$_temp0';
  }

  @override
  String expenseNoCategoryMatch(String query) {
    return '“$query” से कोई श्रेणी मेल नहीं खाती';
  }

  @override
  String get expenseDiscardChangesTitle => 'बदलाव छोड़ दें?';

  @override
  String get expenseDiscardChangesMessage => 'आपके बदलाव सेव नहीं हुए हैं।';

  @override
  String expenseTabCurrency(String tab, String currency) {
    return '$tab $currency में है। $currency वाला बजट चुनें, या कोई दूसरा खाता।';
  }

  @override
  String expenseCountInTitle(String currency) {
    return 'इसे $currency में गिनें?';
  }

  @override
  String expenseCountInMessage(String budget, String currency, String amount) {
    return '$budget $currency इस्तेमाल करता है, इसलिए यह ख़र्च वहाँ $amount गिना जाएगा। रक़म बदली नहीं जाती; सेव करने से पहले देख लें कि यह $currency में है।';
  }

  @override
  String expenseSaveIn(String currency) {
    return '$currency में सेव करें';
  }

  @override
  String get expenseGoBack => 'वापस जाएँ';

  @override
  String get expenseChooseCategoryError => 'इस ख़र्च के लिए श्रेणी चुनें।';

  @override
  String get expenseChooseBudgetError => 'वह बजट चुनें जिसका यह ख़र्च है।';

  @override
  String get expenseChangesSaved => 'बदलाव सेव हुए';

  @override
  String get expenseSaveChanges => 'बदलाव सेव करें';

  @override
  String expenseDayTime(String day, String time) {
    return '$day, $time';
  }

  @override
  String expenseWhenNoTime(String day) {
    return 'तारीख़: $day, कोई समय नहीं। बदलें';
  }

  @override
  String expenseWhenLabel(String value) {
    return 'तारीख़ और समय: $value। बदलें';
  }

  @override
  String get expenseDateAndTime => 'तारीख़ और समय';

  @override
  String get expenseNoTime => 'कोई समय नहीं';

  @override
  String get expenseTapToChange => 'बदलने के लिए टैप करें';

  @override
  String expenseWasTapToChange(String amount) {
    return 'पहले $amount · बदलने के लिए टैप करें';
  }

  @override
  String get expenseCategoriesFailed => 'श्रेणियाँ लोड नहीं हो सकीं।';

  @override
  String get expenseDetails => 'ब्योरा';

  @override
  String get expenseBudgetsFailed => 'आपके बजट लोड नहीं हो सके।';

  @override
  String get expenseCreateBudgetFirst => 'ख़र्च जोड़ने से पहले बजट बनाएँ।';

  @override
  String get expenseCreate => 'बनाएँ';

  @override
  String expenseBudgetDates(String dates) {
    return '$dates। हर बजट का हिसाब अलग होता है।';
  }

  @override
  String get expenseDifferentCurrency => 'अलग मुद्रा';

  @override
  String expenseDifferentCurrencyMessage(String budget, String currency) {
    return '$budget $currency इस्तेमाल करता है। रक़म बदली नहीं जाती, इसलिए इसे $currency में डालें।';
  }

  @override
  String get expenseBillNoTab => 'बिल भुगतान किसी खाते पर नहीं डाले जा सकते।';

  @override
  String get expenseWhichTab => 'कौन-सा खाता';

  @override
  String expenseEarlierStays(String day, String budget, String amount) {
    return '$day का ख़र्च $budget के बाक़ी दिनों के लिए बचे पैसे से निकलता है, इसलिए आज की रक़म $amount ही रहती है।';
  }

  @override
  String expenseEarlierDrops(
    int count,
    String day,
    String budget,
    String by,
    String change,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$day का ख़र्च $budget के बाक़ी दिनों के लिए बचे पैसे से निकलता है, इसलिए आज की रक़म $by घटती है (बचे $count दिनों में $change)।',
    );
    return '$_temp0';
  }

  @override
  String expenseEarlierRises(
    int count,
    String day,
    String budget,
    String by,
    String change,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$day का ख़र्च $budget के बाक़ी दिनों के लिए बचे पैसे से निकलता है, इसलिए आज की रक़म $by बढ़ती है (बचे $count दिनों में $change)।',
    );
    return '$_temp0';
  }

  @override
  String get expenseTodaysAmount => 'आज की रक़म';

  @override
  String get expenseOverToday => 'आज ज़्यादा';

  @override
  String get expenseLeftToday => 'आज के लिए बचे';

  @override
  String get expenseEarlierDay => 'पिछला कोई दिन';

  @override
  String expenseWasArrow(String amount) {
    return '$amount →';
  }

  @override
  String expenseWasNow(String amount) {
    return 'पहले $amount, अब';
  }

  @override
  String get expenseIconRestaurant => 'रेस्टोरेंट';

  @override
  String get expenseIconFastFood => 'फ़ास्ट फ़ूड';

  @override
  String get expenseIconCafe => 'कैफ़े';

  @override
  String get expenseIconGroceries => 'किराना';

  @override
  String get expenseIconShoppingCart => 'शॉपिंग कार्ट';

  @override
  String get expenseIconShoppingBag => 'शॉपिंग बैग';

  @override
  String get expenseIconClothes => 'कपड़े';

  @override
  String get expenseIconFuel => 'ईंधन';

  @override
  String get expenseIconCar => 'कार';

  @override
  String get expenseIconBus => 'बस';

  @override
  String get expenseIconTrain => 'ट्रेन';

  @override
  String get expenseIconFlights => 'हवाई यात्रा';

  @override
  String get expenseIconHotel => 'होटल';

  @override
  String get expenseIconHome => 'घर';

  @override
  String get expenseIconElectricity => 'बिजली';

  @override
  String get expenseIconWater => 'पानी';

  @override
  String get expenseIconInternet => 'इंटरनेट';

  @override
  String get expenseIconPhone => 'फ़ोन';

  @override
  String get expenseIconLaptop => 'लैपटॉप';

  @override
  String get expenseIconSubscriptions => 'सदस्यताएँ';

  @override
  String get expenseIconMovies => 'फ़िल्में';

  @override
  String get expenseIconMusic => 'संगीत';

  @override
  String get expenseIconGames => 'गेम';

  @override
  String get expenseIconFitness => 'फ़िटनेस';

  @override
  String get expenseIconSpa => 'स्पा';

  @override
  String get expenseIconHospital => 'अस्पताल';

  @override
  String get expenseIconMedicine => 'दवा';

  @override
  String get expenseIconEducation => 'पढ़ाई';

  @override
  String get expenseIconChildcare => 'बच्चों की देखभाल';

  @override
  String get expenseIconPets => 'पालतू जानवर';

  @override
  String get expenseIconGifts => 'उपहार';

  @override
  String get expenseIconCelebration => 'जश्न';

  @override
  String get expenseIconCharity => 'दान';

  @override
  String get expenseIconRepairs => 'मरम्मत';

  @override
  String get expenseIconCleaning => 'सफ़ाई';

  @override
  String get expenseIconPayments => 'भुगतान';

  @override
  String get expenseIconReceipt => 'रसीद';

  @override
  String get expenseIconWallet => 'बटुआ';

  @override
  String get expenseIconSavings => 'बचत';

  @override
  String get expenseIconWork => 'काम';

  @override
  String get expenseIconOther => 'अन्य';

  @override
  String get expenseIconGeneral => 'सामान्य';

  @override
  String get outsideWidgetEmpty =>
      'जो आप दो या ज़्यादा दिन ख़रीदते हैं, वह यहाँ दिखता है।';

  @override
  String outsideLockedItem(String amount, String category) {
    return '$amount $category';
  }

  @override
  String outsideRecordAgainSpokenLocked(String item) {
    return 'फिर से दर्ज करें, $item';
  }

  @override
  String outsideRecordAgainSpoken(String title, String amount) {
    return 'फिर से दर्ज करें, $title, $amount';
  }

  @override
  String outsideRecordAgainSpokenTab(String title, String amount, String tab) {
    return 'फिर से दर्ज करें, $title, $amount, $tab खाते पर';
  }

  @override
  String outsideRecordAgainSpokenToday(String title, String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'फिर से दर्ज करें, $title, $amount। आज पहले ही $count बार दर्ज हुआ',
    );
    return '$_temp0';
  }

  @override
  String outsideRecordAgainSpokenTabToday(
    String title,
    String amount,
    String tab,
    int count,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'फिर से दर्ज करें, $title, $amount, $tab खाते पर। आज पहले ही $count बार दर्ज हुआ',
    );
    return '$_temp0';
  }

  @override
  String outsideAdded(String item) {
    return '$item जोड़ा गया';
  }

  @override
  String outsideAddedOnTab(String item, String tab) {
    return '$item जोड़ा गया, $tab खाते पर';
  }

  @override
  String outsideAddedIn(String item, String category) {
    return '$item जोड़ा गया, $category में';
  }

  @override
  String outsideLockedAdded(String amount) {
    return '$amount जोड़ा गया।';
  }

  @override
  String outsideAddedAgain(String title, String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$title $amount फिर से जोड़ा गया (आज $count)',
    );
    return '$_temp0';
  }

  @override
  String outsideAgain(String title) {
    return '$title फिर से';
  }

  @override
  String outsideUndoSpokenLocked(String item) {
    return '$item वापस लें';
  }

  @override
  String outsideUndoSpoken(String title, String amount) {
    return '$title $amount वापस लें';
  }

  @override
  String get outsideNamesHidden => 'नाम छिपे हैं';

  @override
  String outsideRemoved(String title, String amount) {
    return '$title $amount हटाया गया';
  }

  @override
  String outsideRemovedAmount(String amount) {
    return '$amount हटाया गया';
  }

  @override
  String outsideSentenceEnd(String sentence) {
    return '$sentence।';
  }

  @override
  String outsideToBudget(String name) {
    return '$name में';
  }

  @override
  String outsideLeftToday(String amount) {
    return 'आज के लिए $amount बचे';
  }

  @override
  String outsideOverToday(String amount) {
    return 'आज की रक़म से $amount ज़्यादा';
  }

  @override
  String outsideLeftWas(String left, String before) {
    return '$left, पहले $before था';
  }

  @override
  String get outsideOverTitle => 'आज की रक़म से ज़्यादा';

  @override
  String outsideStaysToday(String amount) {
    return 'आज की रक़म $amount ही रहेगी';
  }

  @override
  String get outsideAddExpense => 'ख़र्च जोड़ें';

  @override
  String get outsideLocked => 'लॉक है';

  @override
  String get outsideSafeSpendingTitle => 'आज का सुरक्षित ख़र्च';

  @override
  String get outsideOpenToSee =>
      'आज का सुरक्षित ख़र्च देखने के लिए Monivo खोलें।';

  @override
  String get outsideLockScreenAddTitle => 'लॉक स्क्रीन से जोड़ें';

  @override
  String get outsideLockScreenAddOn =>
      'Monivo टाइल बिना अनलॉक किए जोड़ती है। यह सिर्फ़ आज की रक़म दिखाती है, आपका इतिहास कभी नहीं।';

  @override
  String get outsideLockScreenAddOff =>
      'Monivo टाइल पहले अनलॉक करने को कहती है';

  @override
  String get outsideLockScreenAddBlocked =>
      'इसे इस्तेमाल करने के लिए ऐप लॉक बंद करें';

  @override
  String outsideAdding(String item) {
    return '$item जोड़ा जा रहा है…';
  }

  @override
  String outsideNotAdded(String item) {
    return '$item नहीं जुड़ा';
  }

  @override
  String get outsideWindowNoBudget =>
      'कोई बजट नहीं चल रहा। Monivo में एक बजट सेट करें।';

  @override
  String outsideWindowEnded(String name, String date) {
    return '$name $date को ख़त्म हुआ। Monivo में इसकी अगली अवधि शुरू करें।';
  }

  @override
  String outsideWindowNotStarted(String name, String date) {
    return '$name $date को शुरू होगा।';
  }

  @override
  String get outsideStaleDay =>
      'यह शॉर्टकट किसी और दिन का था। आज जोड़ने के लिए Monivo खोलें।';

  @override
  String get outsideOpenMonivo => 'Monivo खोलें';

  @override
  String outsideTabNow(String tab, String amount) {
    return '$tab अब $amount';
  }

  @override
  String outsideOverNote(String share, String amount) {
    return '$share, इसलिए कल लगभग $amount होगा।';
  }

  @override
  String get outsideUndoFailed => 'वापस नहीं लिया जा सका। फिर से कोशिश करें।';

  @override
  String get outsideUnlock => 'अनलॉक करें';

  @override
  String get outsideSaveNoBudget =>
      'आज ऐसा कोई बजट नहीं चल रहा जिसमें इसे सहेजा जा सके।';

  @override
  String tileOver(String amount) {
    return '$amount ज़्यादा';
  }

  @override
  String tileLeft(String amount) {
    return '$amount बचे';
  }

  @override
  String get tileTapToAdd => 'जोड़ने के लिए टैप करें';

  @override
  String tileSpoken(String rest) {
    return 'Monivo: $rest। ख़र्च जोड़ें';
  }

  @override
  String get tileUnlockToAdd => 'जोड़ने के लिए अनलॉक करें';

  @override
  String get tileLockedSpoken => 'Monivo: ख़र्च जोड़ें। पहले अनलॉक होगा';

  @override
  String get tileStale => 'अपडेट करने के लिए टैप करें';

  @override
  String get tileError => 'लोड नहीं हो सका';

  @override
  String get tileTapToOpen => 'खोलने के लिए टैप करें';

  @override
  String get tileErrorSpoken => 'Monivo: लोड नहीं हो सका। Monivo खोलता है';

  @override
  String get tileNoBudget => 'कोई बजट नहीं';

  @override
  String get tileTapToSetUp => 'सेट करने के लिए टैप करें';

  @override
  String get tileNoBudgetSpoken =>
      'Monivo: कोई बजट नहीं चल रहा। बजट सेट करने के लिए Monivo खोलता है';

  @override
  String tileStarts(String date) {
    return '$date से शुरू';
  }

  @override
  String get tileStartsShort => 'शुरू होगा';

  @override
  String tileStartsSpoken(String name, String date) {
    return 'Monivo: $name $date को शुरू होगा। Monivo खोलता है';
  }

  @override
  String get tileEnded => 'बजट ख़त्म हुआ';

  @override
  String get tileEndedShort => 'ख़त्म';

  @override
  String get tileTapToStart => 'शुरू करने के लिए टैप करें';

  @override
  String tileEndedSpoken(String name) {
    return 'Monivo: $name ख़त्म हुआ। Monivo खोलता है';
  }

  @override
  String get tileLockedOpenSpoken => 'Monivo: ख़र्च जोड़ें';

  @override
  String get tileStaleSpoken =>
      'Monivo: ख़र्च जोड़ें। ऐप अपडेट होने के बाद आज की रक़म दिखेगी';

  @override
  String shortcutAdd(String title, String amount) {
    return '$title $amount जोड़ें';
  }

  @override
  String get shortcutNewExpense => 'नया ख़र्च';

  @override
  String get shortcutPinnedGone => 'अब Monivo में नहीं है';

  @override
  String get shortcutLockedPinMessage =>
      'ऐप लॉक चालू है। जोड़ने के लिए Monivo खोलें।';

  @override
  String shortcutNotAdded(String title) {
    return '$title नहीं जुड़ा।';
  }

  @override
  String get shortcutNotRunning => 'इसका बजट आज नहीं चल रहा।';

  @override
  String get notifyTypedHint => 'रक़म, फिर क्या ख़रीदा';

  @override
  String get notifyNew => 'नया';

  @override
  String get notifyConvert => 'कन्वर्ट करें';

  @override
  String get notifyCheck => 'जाँचें';

  @override
  String get notifyOther => 'अन्य';

  @override
  String get notifyPressToUndo => 'वापस लेने के लिए दबाकर रखें।';

  @override
  String notifyStatusNothing(String budget) {
    return '$budget · अभी कुछ ख़र्च नहीं हुआ।';
  }

  @override
  String notifyStatusSpent(String budget, String spent, String amount) {
    return '$budget · $amount में से $spent ख़र्च हुए।';
  }

  @override
  String notifyTitleSeveral(String budget, String rest) {
    return '$budget: $rest';
  }

  @override
  String notifyAdded(String item) {
    return '$item जोड़ा गया।';
  }

  @override
  String notifyAddedOnTab(String item, String tab) {
    return '$item जोड़ा गया, $tab खाते पर।';
  }

  @override
  String notifyAddedIn(String item, String category) {
    return '$item जोड़ा गया, $category में।';
  }

  @override
  String notifyAddedTo(String item, String budget) {
    return '$item $budget में जोड़ा गया।';
  }

  @override
  String notifyAddedToOnTab(String item, String budget, String tab) {
    return '$item $budget में जोड़ा गया, $tab खाते पर।';
  }

  @override
  String notifyAddedToIn(String item, String budget, String category) {
    return '$item $budget में जोड़ा गया, श्रेणी $category।';
  }

  @override
  String notifyTomorrowAbout(String amount) {
    return 'कल लगभग $amount।';
  }

  @override
  String notifyAskCategory(String item) {
    return '$item अभी सहेजा नहीं गया: कौन-सी श्रेणी?';
  }

  @override
  String notifyNoAmount(String typed) {
    return 'कुछ नहीं जुड़ा: “$typed” में कोई रक़म नहीं है। “120 लंच” जैसा जवाब दें।';
  }

  @override
  String notifyOtherCurrency(
    String budget,
    String currency,
    String typed,
    String typedCurrency,
    String sign,
  ) {
    return 'कुछ नहीं जुड़ा: $budget $currency में है और “$typed” $typedCurrency में है। $sign में जवाब दें, या Monivo में बदलें।';
  }

  @override
  String notifyTwoNumbers(String typed) {
    return 'कुछ नहीं जुड़ा: “$typed” में दो संख्याएँ हैं। इसे क्विक ऐड में जाँचें।';
  }

  @override
  String notifyNoDecimals(String currency) {
    return 'कुछ नहीं जुड़ा: $currency में रक़म में दशमलव नहीं होते।';
  }

  @override
  String notifyTooPrecise(String currency, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'कुछ नहीं जुड़ा: $currency में रक़म में ज़्यादा से ज़्यादा $count दशमलव अंक होते हैं।',
    );
    return '$_temp0';
  }

  @override
  String get notifyCurrencyInr => 'रुपये';

  @override
  String get notifyCurrencyUsd => 'डॉलर';

  @override
  String get notifyCurrencyEur => 'यूरो';

  @override
  String get notifyCurrencyGbp => 'पाउंड';

  @override
  String get notifyCurrencyJpy => 'येन';

  @override
  String get notifyCurrencyAed => 'दिरहम';

  @override
  String get notifyCurrencyOmr => 'रियाल';

  @override
  String get notifyCurrencyAud => 'ऑस्ट्रेलियाई डॉलर';

  @override
  String get notifyCurrencyCad => 'कनाडाई डॉलर';

  @override
  String get notifyCurrencySgd => 'सिंगापुर डॉलर';

  @override
  String get notifyTodayTitle => 'आज का सुरक्षित ख़र्च';

  @override
  String get notifyNoBudgetBody =>
      'आज कोई बजट नहीं चल रहा। अपने बजट देखने के लिए ऐप खोलें।';

  @override
  String notifyNotStarted(String name, String date) {
    return 'आज कोई बजट नहीं चल रहा। $name $date को शुरू होगा; टैप करके देखें।';
  }

  @override
  String notifyEndedTitle(String name) {
    return '$name ख़त्म हुआ';
  }

  @override
  String notifyEndedBody(String next) {
    return '$next शुरू होने को तैयार है। आज खोलकर इसे शुरू करने के लिए टैप करें।';
  }

  @override
  String get notifyUnavailableBody =>
      'आज का सुरक्षित ख़र्च देखने के लिए Monivo खोलें।';

  @override
  String get notifyChannelName => 'बजट रिमाइंडर';

  @override
  String get notifyChannelDescription =>
      'आज के सुरक्षित ख़र्च का रोज़ का रिमाइंडर और शाम का सारांश';

  @override
  String get notifyEveningTitle => 'शाम का सारांश';

  @override
  String get notifyEveningUnavailable =>
      'आज का हिसाब देखने के लिए Monivo खोलें।';

  @override
  String get notifyBillsUnavailable =>
      'बिल उपलब्ध नहीं: रक़म ज़्यादा हो सकती है।';

  @override
  String get notifyNoBudgetToday => 'आज कोई बजट नहीं चल रहा।';

  @override
  String notifyEveningSpent(String budget, String spent, String amount) {
    return '$budget: $amount में से $spent ख़र्च हुए।';
  }

  @override
  String notifyEveningNothing(String budget) {
    return '$budget: आज कुछ ख़र्च नहीं हुआ।';
  }

  @override
  String notifyEndsAtMidnight(String budget) {
    return '$budget आधी रात को ख़त्म होगा।';
  }

  @override
  String notifyBudgetLine(String budget, String value) {
    return '$budget: $value';
  }

  @override
  String notifyBudgetLineMayBeHigh(String budget, String value) {
    return '$budget: $value (ज़्यादा हो सकती है)';
  }

  @override
  String notifyMorningSame(String budget) {
    return '$budget · कल जितना ही।';
  }

  @override
  String notifyMorningDown(String budget, String amount) {
    return '$budget · कल के $amount से कम।';
  }

  @override
  String notifyMorningUp(String budget, String amount) {
    return '$budget · कल के $amount से ज़्यादा।';
  }

  @override
  String get notifyPerBudget => 'हर बजट का आज का सुरक्षित ख़र्च';

  @override
  String get notifyAnd => ' और ';

  @override
  String notifyEndedSeveral(String names) {
    return '$names ख़त्म हुए';
  }

  @override
  String notifyEndedSavingsMet(String name) {
    return '$name ख़त्म हुआ: बचत का लक्ष्य पूरा';
  }

  @override
  String notifyEndedSavingsShort(String name, String amount) {
    return '$name ख़त्म हुआ: बचत का लक्ष्य $amount कम रहा';
  }

  @override
  String notifyEndedUnder(String name, String amount) {
    return '$name बजट से $amount कम पर ख़त्म हुआ';
  }

  @override
  String notifyEndedOver(String name, String amount) {
    return '$name बजट से $amount ज़्यादा पर ख़त्म हुआ';
  }

  @override
  String notifyReadyToStart(String next) {
    return '$next शुरू होने को तैयार है।';
  }

  @override
  String get notifyOneTapOnToday => 'आज पर एक टैप।';

  @override
  String notifyMorningTitle(String amount) {
    return 'आज आप $amount ख़र्च कर सकते हैं';
  }

  @override
  String notifyOverBudget(String budget, String amount) {
    return '$budget: आपने इस बजट की रक़म से $amount ज़्यादा ख़र्च किए हैं। आज ख़र्च के लिए कुछ नहीं बचा।';
  }

  @override
  String notifyOvercommitted(String budget, String amount) {
    return '$budget: बिल और अलग रखा पैसा बची रक़म से $amount ज़्यादा है। आज ख़र्च के लिए कुछ नहीं बचा।';
  }

  @override
  String notifyNothingFreeAfter(String budget) {
    return '$budget: बिल और अलग रखे पैसे के बाद आज ख़र्च के लिए कुछ नहीं बचा।';
  }

  @override
  String notifyNothingFree(String budget) {
    return '$budget: आज ख़र्च के लिए कुछ नहीं बचा।';
  }

  @override
  String notifyOverBudgetShort(String amount) {
    return 'बजट से $amount ज़्यादा';
  }

  @override
  String notifyShortBy(String amount) {
    return '$amount कम';
  }

  @override
  String get notifyNothingFreeShort => 'ख़र्च के लिए कुछ नहीं बचा';

  @override
  String get widgetMayBeHigh => 'रक़म ज़्यादा हो सकती है';

  @override
  String get widgetBillsUnavailable =>
      'बिल उपलब्ध नहीं, इसलिए आज की रक़म ज़्यादा हो सकती है।';

  @override
  String widgetSummary(String hero, String left, String days) {
    return '$hero $left, $days।';
  }

  @override
  String get widgetSafeToday => 'आज सुरक्षित';

  @override
  String get widgetSpentToday => 'आज ख़र्च';

  @override
  String get widgetOverToday => 'आज की रक़म से ज़्यादा';

  @override
  String get widgetLeftToday => 'आज के लिए बचे';

  @override
  String get widgetNoBudgetTitle => 'कोई बजट नहीं चल रहा';

  @override
  String get widgetNoBudgetBody =>
      'बजट शुरू करने या चुनने के लिए Monivo खोलें।';

  @override
  String widgetStart(String name) {
    return '$name शुरू करें';
  }

  @override
  String get widgetErrorTitle => 'आपका बजट लोड नहीं हो सका';

  @override
  String get widgetErrorBody => 'Monivo खोलें और फिर से कोशिश करें।';

  @override
  String get widgetErrorShort => 'लोड नहीं हो सका';

  @override
  String reportBudgetLine(String name) {
    return '$name बजट';
  }

  @override
  String get reportSwitchBudget => 'बजट बदलें';

  @override
  String reportMakeActive(String name) {
    return '$name को चालू करें';
  }

  @override
  String reportNowActive(String name) {
    return '$name अब आपका चालू बजट है। आज वाला पेज इसी के हिसाब से चलेगा।';
  }

  @override
  String get reportBudgetPeriods => 'बजट की अवधि';

  @override
  String reportEndedOn(String date) {
    return '$date को ख़त्म';
  }

  @override
  String reportStartsOnDate(String date) {
    return '$date से शुरू';
  }

  @override
  String reportDayOf(String day, String total) {
    return '$total में से दिन $day';
  }

  @override
  String get reportOtherDates => 'दूसरी तारीख़ें';

  @override
  String reportOtherDatesShowing(String what) {
    return 'दूसरी तारीख़ें: $what';
  }

  @override
  String get reportOtherDatesIntro =>
      'रिपोर्ट आपके बजट के हिसाब से चलती हैं। दिनों की कोई और अवधि यहाँ चुनें।';

  @override
  String get reportThisWeek => 'इस हफ़्ते';

  @override
  String get reportLast30Days => 'पिछले 30 दिन';

  @override
  String get reportThisMonth => 'इस महीने';

  @override
  String get reportEarlierBudgets => 'पिछले बजट';

  @override
  String reportEarlierBudgetsSub(String name) {
    return '$name और उससे पहले के, एक-एक करके';
  }

  @override
  String get reportCustomDates => 'अपनी चुनी तारीख़ें…';

  @override
  String get reportCustomDatesSub => 'कोई भी शुरुआत और अंत';

  @override
  String get reportCustomShort => 'अपनी चुनी तारीख़ें';

  @override
  String reportStretchSpent(String dates, String spent) {
    return '$dates · $spent ख़र्च';
  }

  @override
  String reportClosedUnder(String name, String amount) {
    return '$name $amount कम पर बंद हुआ';
  }

  @override
  String reportClosedOver(String name, String amount) {
    return '$name $amount ज़्यादा पर बंद हुआ';
  }

  @override
  String reportSpentAmount(String amount) {
    return '$amount ख़र्च';
  }

  @override
  String reportResultUnder(String amount) {
    return '$amount कम';
  }

  @override
  String reportResultOver(String amount) {
    return '$amount ज़्यादा';
  }

  @override
  String reportResultLeft(String amount) {
    return '$amount बचे';
  }

  @override
  String reportSpentOf(String budget) {
    return '$budget में से ख़र्च';
  }

  @override
  String get reportDays => 'दिन';

  @override
  String reportDaysSplit(String under, String over) {
    return '$under कम, $over ज़्यादा';
  }

  @override
  String reportAverageWithoutBills(String bills) {
    return 'अलग रखे बिल ($bills) नहीं गिने गए';
  }

  @override
  String get reportDaysItWentOver => 'जिन दिनों ज़्यादा ख़र्च हुआ';

  @override
  String get reportNoDayOver => 'किसी दिन ज़्यादा ख़र्च नहीं हुआ';

  @override
  String reportEveryDayWithin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count दिन अपने सुरक्षित ख़र्च के अंदर रहे।',
    );
    return '$_temp0';
  }

  @override
  String reportDaysOverIntro(int total, String over) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से $over दिन ज़्यादा ख़र्च हुआ।',
    );
    return '$_temp0';
  }

  @override
  String reportDaysOverIntroTop(int total, String over) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total में से $over दिन ज़्यादा ख़र्च हुआ; ये तीन सबसे ज़्यादा।',
    );
    return '$_temp0';
  }

  @override
  String reportSeeAllDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count दिन देखें',
    );
    return '$_temp0';
  }

  @override
  String reportShowAllDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count दिन दिखाएँ',
    );
    return '$_temp0';
  }

  @override
  String reportIsRunning(String name) {
    return '$name चल रहा है';
  }

  @override
  String reportHandOver(String amount, String date) {
    return '$date तक $amount।';
  }

  @override
  String reportHandOverUnder(
    String amount,
    String date,
    String today,
    String active,
    String ended,
    String result,
  ) {
    return '$date तक $amount। आज का सुरक्षित ख़र्च $today है, जो सिर्फ़ $active से निकाला गया है; $ended के बचे $result नहीं जोड़े गए।';
  }

  @override
  String reportHandOverOver(
    String amount,
    String date,
    String today,
    String active,
    String ended,
    String result,
  ) {
    return '$date तक $amount। आज का सुरक्षित ख़र्च $today है, जो सिर्फ़ $active से निकाला गया है; $ended का $result ज़्यादा ख़र्च नहीं घटाया गया।';
  }

  @override
  String reportSee(String name) {
    return '$name देखें';
  }

  @override
  String reportStartsOn(String name, String date) {
    return '$name $date को शुरू होगा';
  }

  @override
  String reportNotStartedMessage(String amount, String date, String daily) {
    return '$date तक $amount, रोज़ $daily। तब से “दिन-ब-दिन” और “पैसा कहाँ गया” भरने लगेंगे।';
  }

  @override
  String reportHandOverToStartUnder(
    String amount,
    String date,
    String daily,
    String ended,
    String result,
  ) {
    return '$date तक $amount, तब से रोज़ $daily। $ended के बचे $result नहीं जोड़े गए।';
  }

  @override
  String reportHandOverToStartOver(
    String amount,
    String date,
    String daily,
    String ended,
    String result,
  ) {
    return '$date तक $amount, तब से रोज़ $daily। $ended का $result ज़्यादा ख़र्च नहीं घटाया गया।';
  }

  @override
  String reportSpentOfSoFar(String amount, String budget) {
    return 'अब तक $budget में से $amount ख़र्च';
  }

  @override
  String reportTrackSpoken(String budget, String parts) {
    return '$budget में से: $parts';
  }

  @override
  String reportOutcomeSpoken(String budget, String spent, String left) {
    return '$budget में से: $spent ख़र्च, $left';
  }

  @override
  String get reportOpenDayHint => 'उस दिन के ख़र्च खोलता है';

  @override
  String reportRowDay(String weekday, String day) {
    return '$weekday $day';
  }

  @override
  String reportAmountOf(String spent, String target) {
    return '$target में से $spent';
  }

  @override
  String reportDaySub(String spent, String target, String result) {
    return '$target में से $spent · $result';
  }

  @override
  String get reportNothingThatDay => 'उस दिन कुछ दर्ज नहीं हुआ।';

  @override
  String reportMaking(String kind) {
    return '$kind बन रहा है…';
  }

  @override
  String reportEmptyTitle(String span) {
    return '$span में कोई ख़र्च नहीं';
  }

  @override
  String get reportEmptyMessage =>
      'ख़र्च जोड़ते ही “दिन-ब-दिन” और “पैसा कहाँ गया” भरने लगेंगे।';

  @override
  String get reportAddExpense => 'ख़र्च जोड़ें';

  @override
  String get reportNoBudgetTitle => 'कोई चालू बजट नहीं';

  @override
  String get reportNoBudgetMessage =>
      'रिपोर्ट आपके बजट के हिसाब से चलती हैं। कोई बजट चुनें या बनाएँ, ताकि दिखे कि उसका पैसा कहाँ गया।';

  @override
  String get reportChooseBudget => 'बजट चुनें';

  @override
  String get reportShowThisMonth => 'इस महीने को दिखाएँ';

  @override
  String get reportLoadFailedMessage =>
      'आपके ख़र्च अब भी इसी फ़ोन पर हैं। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get reportBudgetUnreadable =>
      'आपका बजट लोड नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get reportStaleBudget => 'आपका बजट लोड नहीं हो सका';

  @override
  String get reportStaleReport => 'रिपोर्ट अपडेट नहीं हो सकी';

  @override
  String get reportStaleMessage => 'यह आख़िरी बार लोड हुई रिपोर्ट है।';

  @override
  String get reportLoading => 'रिपोर्ट लोड हो रही हैं';

  @override
  String get reportBuildFailed => 'यह रिपोर्ट नहीं बन सकी';

  @override
  String reportExportShared(String kind) {
    return '$kind रिपोर्ट शेयर हो गई।';
  }

  @override
  String reportExportSaved(String kind) {
    return '$kind रिपोर्ट सेव हो गई।';
  }

  @override
  String reportExportHandedOff(String kind) {
    return '$kind रिपोर्ट शेयर शीट पर भेज दी गई।';
  }

  @override
  String reportExportCancelled(String kind) {
    return '$kind रिपोर्ट शेयर नहीं हुई।';
  }

  @override
  String reportExportFailed(String kind) {
    return '$kind रिपोर्ट एक्सपोर्ट नहीं हो सकी। फिर से कोशिश करें।';
  }

  @override
  String get reportExport => 'CSV या PDF एक्सपोर्ट करें';

  @override
  String get reportExportCsv => 'CSV एक्सपोर्ट करें';

  @override
  String get reportExportPdf => 'PDF एक्सपोर्ट करें';

  @override
  String reportRecordedOver(String what, String over, String target) {
    return '$what दर्ज हुआ। आज अपनी रक़म से $over ज़्यादा है, रक़म $target ही रहेगी।';
  }

  @override
  String reportRecordedLeft(String what, String left, String target) {
    return '$what दर्ज हुआ। आज की रक़म में से $left बचे हैं, रक़म $target ही रहेगी।';
  }

  @override
  String reportSpentIn(String amount, String dates) {
    return '$amount ख़र्च, $dates';
  }

  @override
  String get reportDailyAverage => 'रोज़ का औसत';

  @override
  String reportAverageOverFinished(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पूरे दिनों में रोज़ का औसत $amount।',
    );
    return '$_temp0';
  }

  @override
  String reportAverageOverDays(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिनों में रोज़ का औसत $amount।',
    );
    return '$_temp0';
  }

  @override
  String reportAverageOverDaysToday(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'आज समेत $count दिनों में रोज़ का औसत $amount।',
    );
    return '$_temp0';
  }

  @override
  String reportExpensesIn(int count, String budget) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$budget में $count ख़र्च।',
    );
    return '$_temp0';
  }

  @override
  String reportExpensesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ख़र्च।',
    );
    return '$_temp0';
  }

  @override
  String reportSameAs(String previous) {
    return '$previous जितना ही';
  }

  @override
  String reportLessThan(String amount, String previous) {
    return '$previous से $amount कम';
  }

  @override
  String reportMoreThan(String amount, String previous) {
    return '$previous से $amount ज़्यादा';
  }

  @override
  String reportSameAsLine(String previous) {
    return '$previous जितना ही।';
  }

  @override
  String reportLessThanLine(String amount, String previous) {
    return '$previous से $amount कम।';
  }

  @override
  String reportMoreThanLine(String amount, String previous) {
    return '$previous से $amount ज़्यादा।';
  }

  @override
  String reportFellMost(String name, String amount) {
    return '$name में सबसे ज़्यादा कमी आई, $amount कम।';
  }

  @override
  String reportRoseMost(String name, String amount) {
    return '$name में सबसे ज़्यादा बढ़त हुई, $amount ज़्यादा।';
  }

  @override
  String get reportDayByDay => 'दिन-ब-दिन';

  @override
  String get reportLegendTarget => 'उस दिन का सुरक्षित ख़र्च';

  @override
  String get reportLegendUnder => 'कम';

  @override
  String get reportLegendOver => 'ज़्यादा';

  @override
  String get reportLegendToday => 'आज, अब तक';

  @override
  String get reportThatDaysAmount => 'उस दिन की रक़म';

  @override
  String get reportTableKeyOver => 'उसके आगे: ज़्यादा';

  @override
  String get reportTableLabel => 'दिन-ब-दिन: ख़र्च, उस दिन की रक़म और नतीजा';

  @override
  String get reportTableDay => 'दिन';

  @override
  String get reportTableSpentOf => 'उस दिन की रक़म में से ख़र्च';

  @override
  String get reportTableResult => 'नतीजा';

  @override
  String reportDayOfMonth(String month) {
    return '$month के दिन';
  }

  @override
  String reportChartLabel(String middle) {
    return 'हर दिन का ख़र्च, उस दिन के सुरक्षित ख़र्च के मुक़ाबले। $middle। नीचे की तालिका में हर आँकड़ा है।';
  }

  @override
  String get reportChartLabelPlain =>
      'हर दिन का ख़र्च, उस दिन के सुरक्षित ख़र्च के मुक़ाबले। नीचे की तालिका में हर आँकड़ा है।';

  @override
  String reportChartLabelShort(String middle) {
    return 'हर दिन का ख़र्च, उस दिन के सुरक्षित ख़र्च के मुक़ाबले। $middle।';
  }

  @override
  String reportChartBehind(String name) {
    return 'इसके पीछे की स्लेटी रेखा $name की है।';
  }

  @override
  String reportSoFar(String name) {
    return '$name, अब तक';
  }

  @override
  String get reportDayOfBudget => 'बजट के दिन';

  @override
  String reportChartOverUnder(String days) {
    return '$days को ज़्यादा, बाक़ी पूरे दिनों में कम';
  }

  @override
  String reportChartOver(String days) {
    return '$days को ज़्यादा';
  }

  @override
  String get reportChartUnderAll => 'हर पूरे दिन कम';

  @override
  String get reportChartToday => 'आज जारी है';

  @override
  String reportChartWithToday(String clause) {
    return '$clause; आज जारी है';
  }

  @override
  String reportListAnd(String list, String last) {
    return '$list और $last';
  }

  @override
  String reportDaysInMonth(String days, String month) {
    return '$days $month';
  }

  @override
  String reportAboutFree(String amount, String date) {
    return '$date को लगभग $amount बचेंगे';
  }

  @override
  String reportAboutShort(String amount, String date) {
    return '$date को लगभग $amount कम पड़ेंगे';
  }

  @override
  String reportForecastNote(String average) {
    return 'अगर आप रोज़ औसतन $average ख़र्च करते रहें।';
  }

  @override
  String get reportWhereItWent => 'पैसा कहाँ गया';

  @override
  String reportShowTop(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सिर्फ़ ऊपर की $count दिखाएँ',
    );
    return '$_temp0';
  }

  @override
  String reportShowAllCategories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सभी $count श्रेणियाँ दिखाएँ',
    );
    return '$_temp0';
  }

  @override
  String get reportShowsTheseExpenses => 'ये ख़र्च दिखाता है';

  @override
  String reportRankSemantics(
    int count,
    String rank,
    String name,
    String amount,
    String percent,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$rank, $name, $amount, ख़र्च का $percent%, $count ख़र्च',
    );
    return '$_temp0';
  }

  @override
  String reportRankSemanticsChange(
    int count,
    String rank,
    String name,
    String amount,
    String percent,
    String change,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$rank, $name, $amount, ख़र्च का $percent%, $count ख़र्च, $change',
    );
    return '$_temp0';
  }

  @override
  String reportCategorySheetSub(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$amount · $count ख़र्च',
    );
    return '$_temp0';
  }

  @override
  String get reportNoSpendingYet => 'इस अवधि में अभी कोई ख़र्च नहीं';

  @override
  String reportHighest(String date, String amount) {
    return 'सबसे ज़्यादा $date · $amount';
  }

  @override
  String reportDailySpendingLabel(int count, String average) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिनों का रोज़ का ख़र्च, औसत $average रोज़',
    );
    return '$_temp0';
  }

  @override
  String reportDailySpendingLabelHighest(
    int count,
    String average,
    String date,
    String amount,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count दिनों का रोज़ का ख़र्च, औसत $average रोज़, सबसे ज़्यादा $date, $amount',
    );
    return '$_temp0';
  }

  @override
  String get reportNoDayChosen => 'कोई दिन नहीं चुना';

  @override
  String reportAverageLabel(String amount) {
    return 'औसत $amount';
  }

  @override
  String reportAverageADay(String amount) {
    return 'औसत $amount प्रति दिन';
  }

  @override
  String reportKeyEntry(String label, String value) {
    return '$label $value';
  }

  @override
  String settingsDataExpenses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ख़र्च',
    );
    return '$_temp0';
  }

  @override
  String settingsDataBills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बिल',
    );
    return '$_temp0';
  }

  @override
  String settingsDataBudgets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बजट',
    );
    return '$_temp0';
  }

  @override
  String settingsDataPayLaterTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बाद में चुकाने वाले खाते',
      one: '$count बाद में चुकाने वाला खाता',
    );
    return '$_temp0';
  }

  @override
  String settingsDataTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count खाते',
      one: '$count खाता',
    );
    return '$_temp0';
  }

  @override
  String settingsDataCategories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count श्रेणियाँ',
      one: '$count श्रेणी',
    );
    return '$_temp0';
  }

  @override
  String settingsDataRowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पंक्तियाँ',
      one: '$count पंक्ति',
    );
    return '$_temp0';
  }

  @override
  String settingsDataAnd(String rest, String last) {
    return '$rest और $last';
  }

  @override
  String settingsDataDaysTwo(String start, String end) {
    return '$start और $end';
  }

  @override
  String settingsDataDaysRange(String start, String end) {
    return '$start से $end तक';
  }

  @override
  String settingsDataRow(String number) {
    return 'पंक्ति $number';
  }

  @override
  String settingsDataRows(String list) {
    return 'पंक्तियाँ $list';
  }

  @override
  String settingsDataRowsMore(String list, int count) {
    return 'पंक्तियाँ $list और $count अन्य';
  }

  @override
  String get settingsKindBudgets => 'बजट';

  @override
  String get settingsKindExpenses => 'ख़र्च';

  @override
  String get settingsKindPayLaterTabs => 'बाद में चुकाने वाले खाते';

  @override
  String get restoreTitle => 'यह बैकअप रीस्टोर करें?';

  @override
  String get restoreBackUpFirst => 'पहले इस फ़ोन का बैकअप लें';

  @override
  String get restoreWithoutBackup => 'बिना बैकअप के रीस्टोर करें';

  @override
  String get restoreReplaces =>
      'यह सब कुछ बदल देगा, सेटिंग्स भी, ऐप लॉक को छोड़कर।';

  @override
  String get restoreNotSaved =>
      'बैकअप सेव नहीं हुआ। इस फ़ोन पर आपका डेटा नहीं बदला।';

  @override
  String get restoreRestoring => 'रीस्टोर हो रहा है…';

  @override
  String get restoreReplacingHead => 'बदला जा रहा है…';

  @override
  String get restoreKeepOpen => 'Monivo खुला रखें।';

  @override
  String restoreStepSpoken(String stage) {
    return '$stage। Monivo खुला रखें।';
  }

  @override
  String get restoreRestoredTitle => 'बैकअप रीस्टोर हो गया';

  @override
  String get restoreFailedTitle => 'यह बैकअप रीस्टोर नहीं हो सका';

  @override
  String get restoreAppLockKept => 'ऐप लॉक पहले जैसा ही रहा।';

  @override
  String get restoreNothingChanged => 'इस फ़ोन पर कुछ नहीं बदला।';

  @override
  String restoreStillHas(String holds) {
    return 'इसमें अब भी $holds हैं।';
  }

  @override
  String get restoreOpenToday => 'आज खोलें';

  @override
  String get restoreChooseAgain => 'फ़ाइल फिर से चुनें';

  @override
  String get restoreRestore => 'रीस्टोर करें';

  @override
  String get restoreStageReading => 'बैकअप पढ़ा जा रहा है';

  @override
  String get restoreStageReplacing => 'आपका डेटा बदला जा रहा है';

  @override
  String get restoreStageFigures => 'आज के आँकड़े निकाले जा रहे हैं';

  @override
  String restoreLostList(String list) {
    return '$list।';
  }

  @override
  String get restoreCouldntWrite => 'यह फ़ोन बैकअप का डेटा नहीं लिख सका।';

  @override
  String get restoreCouldntRead =>
      'फ़ाइल पढ़ी नहीं जा सकी। हो सकता है वह हट गई हो, या पूरी डाउनलोड न हुई हो।';

  @override
  String get restoreNothingWasChanged => 'कुछ नहीं बदला गया।';

  @override
  String get restoreBackupFailed => 'बैकअप नहीं बन सका। फिर से कोशिश करें।';

  @override
  String get restoreNone => 'कोई नहीं';

  @override
  String restoreDateTime(String date, String time) {
    return '$date, $time';
  }

  @override
  String restoreFrom(String from) {
    return '$from का बैकअप।';
  }

  @override
  String get restoreNowHolds => 'इस फ़ोन में अब बैकअप का डेटा है।';

  @override
  String get restoreNowMatches => 'यह फ़ोन अब बैकअप से मेल खाता है।';

  @override
  String restoreNowHoldsFrom(String from) {
    return 'इस फ़ोन में अब $from के बैकअप का डेटा है।';
  }

  @override
  String restoreNowMatchesFrom(String from) {
    return 'यह फ़ोन अब $from के बैकअप से मेल खाता है।';
  }

  @override
  String get restoreHeadBefore => 'पहले';

  @override
  String get restoreHeadPhone => 'इस फ़ोन पर';

  @override
  String get restoreHeadBackup => 'बैकअप में';

  @override
  String get restoreNewestExpense => 'सबसे नया ख़र्च';

  @override
  String restoreRowSpoken(String label, String shown, String backup) {
    return '$label: इस फ़ोन पर $shown, बैकअप में $backup';
  }

  @override
  String restoreRowSpokenSame(String label, String shown, String before) {
    return '$label: इस फ़ोन पर $shown, पहले $before था। बैकअप जैसा ही';
  }

  @override
  String restoreRowSpokenTurned(
    String label,
    String shown,
    String before,
    String backup,
  ) {
    return '$label: इस फ़ोन पर $shown, पहले $before था। बैकअप में $backup';
  }

  @override
  String get restoreOnlyHereLost => 'जो सिर्फ़ इस फ़ोन पर है, वह मिट जाएगा';

  @override
  String restoreAddedAfterLost(String day) {
    return '$day के बाद जोड़ा गया सब कुछ मिट जाएगा';
  }

  @override
  String get restoreBackupSaved => 'बैकअप सेव हो गया।';

  @override
  String get restoreBackupHandedOff => 'बैकअप शेयर शीट पर भेजा गया।';

  @override
  String get restoreBackupShared => 'बैकअप शेयर हो गया।';

  @override
  String get restoreBackupSavedMessage =>
      'रीस्टोर इसे वहीं से खोल सकता है जहाँ आपने इसे सेव किया।';

  @override
  String get restoreBackupHandedOffMessage =>
      'देख लें कि यह वहाँ पहुँचा जहाँ आपने भेजा।';

  @override
  String get restoreBackupSharedMessage =>
      'आज का डेटा उस फ़ाइल से वापस आ सकता है।';

  @override
  String get restoreProgress =>
      'आपका बैकअप रीस्टोर हो रहा है… Monivo खुला रखें।';

  @override
  String get restoreRefusedNewerTitle =>
      'इस बैकअप के लिए Monivo का नया वर्ज़न चाहिए';

  @override
  String get restoreRefusedExportTitle => 'यह एक्सपोर्ट है, बैकअप नहीं';

  @override
  String get restoreRefusedDamagedTitle => 'यह फ़ाइल रीस्टोर नहीं हो सकती';

  @override
  String get restoreRefusedDamaged =>
      'यह Monivo का बैकअप नहीं है, या ख़राब हो गया है।';

  @override
  String get restoreRefusedReadTitle => 'यह बैकअप पढ़ा नहीं जा सका';

  @override
  String get restoreRefusedTryLater => 'थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get restoreUpdateMonivo => 'Monivo अपडेट करें';

  @override
  String get backupNewerPlain =>
      'यह बैकअप Monivo के नए वर्ज़न का है। Monivo अपडेट करें, फिर इसे रीस्टोर करें।';

  @override
  String backupNewerVersions(String made, String here) {
    return 'यह Monivo $made से बना था। इस फ़ोन पर $here है। Monivo अपडेट करें, फिर इसे रीस्टोर करें।';
  }

  @override
  String get backupIsExport =>
      'यह Monivo का एक्सपोर्ट है, बैकअप नहीं, इसलिए यह आपके डेटा की जगह नहीं ले सकता। इसके रिकॉर्ड जोड़ने के लिए इम्पोर्ट इस्तेमाल करें। कुछ नहीं बदला गया।';

  @override
  String get backupShareText => 'Monivo बैकअप';

  @override
  String get exportShareText => 'Monivo एक्सपोर्ट';

  @override
  String get settingsRecordsCheckUnavailable => 'रिकॉर्ड जाँच उपलब्ध नहीं है।';

  @override
  String get settingsRecordsCheckFailed =>
      'आपके रिकॉर्ड जाँचे नहीं जा सके। फिर से कोशिश करें।';

  @override
  String get settingsLoadFailed =>
      'आपकी सेटिंग्स लोड नहीं हो सकीं। फिर से कोशिश करें।';

  @override
  String get currencySaveFailed => 'मुद्रा सेव नहीं हो सकी। फिर से कोशिश करें।';

  @override
  String get currencyCodeEmpty => 'मुद्रा कोड ख़ाली नहीं हो सकता।';

  @override
  String get settingsRemindersSaveFailed =>
      'आपकी सूचना सेटिंग्स सेव नहीं हो सकीं। फिर से कोशिश करें।';

  @override
  String get settingsRemindersNotScheduled =>
      'सेटिंग्स सेव हो गईं, पर रिमाइंडर तय नहीं हो सके। फ़ोन की सेटिंग्स में देखें कि Monivo को सूचनाएँ भेजने की इजाज़त है।';

  @override
  String get settingsRemindersUpdated => 'सूचनाएँ अपडेट हो गईं।';

  @override
  String get settingsUnlockMonivo => 'Monivo अनलॉक करें';

  @override
  String get settingsLockConfirmOn => 'ऐप लॉक चालू करने के लिए पुष्टि करें';

  @override
  String get settingsLockConfirmOff => 'ऐप लॉक बंद करने के लिए पुष्टि करें';

  @override
  String get settingsLockStillOff =>
      'पुष्टि नहीं हुई, इसलिए ऐप लॉक अब भी बंद है।';

  @override
  String get settingsLockStillOn =>
      'पुष्टि नहीं हुई, इसलिए ऐप लॉक अब भी चालू है।';

  @override
  String get settingsLockSaveFailed =>
      'ऐप लॉक की सेटिंग सेव नहीं हो सकी। फिर से कोशिश करें।';

  @override
  String get exportFailed =>
      'आपका डेटा एक्सपोर्ट नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get exportCsvSaved => 'स्प्रेडशीट सेव हो गई।';

  @override
  String get exportCsvShared => 'स्प्रेडशीट शेयर हो गई।';

  @override
  String get exportCsvHandedOff =>
      'स्प्रेडशीट शेयर शीट पर भेजी गई। देख लें कि यह वहाँ पहुँची जहाँ आपने भेजी।';

  @override
  String get exportCsvCancelled =>
      'स्प्रेडशीट नहीं भेजी गई। इस फ़ोन पर कुछ नहीं रखा गया।';

  @override
  String get exportJsonSaved => 'डेटा फ़ाइल सेव हो गई।';

  @override
  String get exportJsonShared => 'डेटा फ़ाइल शेयर हो गई।';

  @override
  String get exportJsonHandedOff =>
      'डेटा फ़ाइल शेयर शीट पर भेजी गई। देख लें कि यह वहाँ पहुँची जहाँ आपने भेजी।';

  @override
  String get exportJsonCancelled =>
      'डेटा फ़ाइल नहीं भेजी गई। इस फ़ोन पर कुछ नहीं रखा गया।';

  @override
  String settingsImportUndone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इम्पोर्ट वापस लिया गया। $count ख़र्च फिर से हटा दिए गए।',
    );
    return '$_temp0';
  }

  @override
  String get settingsImportUndoFailed =>
      'इम्पोर्ट वापस नहीं लिया जा सका। फिर से कोशिश करें।';

  @override
  String get settingsImportInvalid =>
      'यह फ़ाइल इम्पोर्ट नहीं हो सकी। तारीख़, रक़म और श्रेणी वाले कॉलम की CSV, या Monivo से एक्सपोर्ट की गई JSON फ़ाइल इस्तेमाल करें।';

  @override
  String get settingsImportFailed =>
      'फ़ाइल इम्पोर्ट नहीं हो सकी। फिर से कोशिश करें।';

  @override
  String get backupSavedInfo =>
      'बैकअप सेव हो गया। रीस्टोर इसे वहीं से खोल सकता है जहाँ आपने इसे सेव किया।';

  @override
  String get backupHandedOffInfo =>
      'बैकअप शेयर शीट पर भेजा गया। देख लें कि यह वहाँ पहुँचा जहाँ आपने भेजा।';

  @override
  String get backupNotSavedInfo =>
      'बैकअप सेव नहीं हुआ। इस फ़ोन पर कुछ नहीं रखा गया।';

  @override
  String get backupCreateFailed => 'बैकअप नहीं बन सका। फिर से कोशिश करें।';

  @override
  String get restoreDoneInfo => 'बैकअप रीस्टोर हो गया।';

  @override
  String get restoreInvalidFile =>
      'यह फ़ाइल Monivo का बैकअप नहीं है, या ख़राब हो गई है। कुछ नहीं बदला गया।';

  @override
  String get restoreFailedInfo =>
      'बैकअप रीस्टोर नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get settingsBudgetAmountUpdated => 'बजट की रक़म अपडेट हो गई।';

  @override
  String get settingsBudgetAmountFailed =>
      'बजट की रक़म नहीं बदली जा सकी। फिर से कोशिश करें।';

  @override
  String get settingsBudgetAmountZero =>
      'बजट की रक़म शून्य से ज़्यादा होनी चाहिए।';

  @override
  String settingsBudgetAmountTooLarge(String max) {
    return 'बजट की रक़म $max से कम होनी चाहिए।';
  }

  @override
  String get settingsNewPeriodStarted => 'नई बजट अवधि शुरू हो गई।';

  @override
  String get settingsNewPeriodFailed =>
      'नई बजट अवधि शुरू नहीं हो सकी। फिर से कोशिश करें।';

  @override
  String get settingsImportData => 'डेटा इम्पोर्ट करें';

  @override
  String get settingsImportDataDetail =>
      'स्प्रेडशीट (CSV) या डेटा फ़ाइल (JSON) से। जो यहाँ है उसमें जुड़ जाता है।';

  @override
  String get restoreFromBackup => 'बैकअप से रीस्टोर करें';

  @override
  String get restoreFromBackupDetail =>
      'इस फ़ोन पर सब कुछ बदल देता है। पहले आप देख लेंगे कि उसमें क्या है।';

  @override
  String get exportTitle => 'एक्सपोर्ट';

  @override
  String get exportSubtitle =>
      'एक फ़ाइल बनाता है जिसे शेयर करें, रखें या किसी दूसरे ऐप में खोलें।';

  @override
  String get exportCsvTitle => 'स्प्रेडशीट (CSV)';

  @override
  String get exportCsvDetail =>
      'आपके ख़र्च, हर एक अपनी पंक्ति में, तारीख़, समय, रक़म, श्रेणी, बजट और नोट के साथ। Excel, Numbers या Google Sheets में खुलती है।';

  @override
  String get exportJsonTitle => 'डेटा फ़ाइल (JSON)';

  @override
  String get exportJsonDetail =>
      'आपका सारा डेटा एक फ़ाइल में: बजट, ख़र्च, बिल और बाद में चुकाने वाले खाते। सेटिंग्स इसी फ़ोन पर रहती हैं। इम्पोर्ट इसे फ़ोन पर मौजूद डेटा में जोड़ता है; सब कुछ बदलने के लिए बैकअप और रीस्टोर इस्तेमाल करें।';

  @override
  String get backupSheetSubtitle =>
      'एक फ़ाइल जिसमें आपके सारे बजट, ख़र्च, बिल और सेटिंग्स हैं। इसे किसी सुरक्षित जगह रखें।';

  @override
  String get backupToDevice => 'इस फ़ोन पर सेव करें';

  @override
  String get backupToDeviceDetail =>
      'कोई फ़ोल्डर चुनें, जैसे Downloads या Files। रीस्टोर इसे वहीं से खोल सकता है।';

  @override
  String get backupShare => 'शेयर करें';

  @override
  String get backupShareDetail =>
      'इसे Google Drive, ईमेल या किसी दूसरे ऐप पर भेजें, ताकि एक कॉपी इस फ़ोन से बाहर रहे।';

  @override
  String get settingsCsvTitle => 'यह फ़ाइल इम्पोर्ट करें?';

  @override
  String settingsCsvSkipAlready(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पहले से Monivo में हैं ($rows)।',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvSkipNoAmount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count में रक़म नहीं है ($rows)।',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvSkipUnreadable(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पढ़ी नहीं जा सकीं ($rows)।',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvSkipCurrency(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count ऐसी मुद्रा में हैं जो आपका कोई बजट इस्तेमाल नहीं करता ($rows)। रक़में कभी बदली नहीं जातीं।',
    );
    return '$_temp0';
  }

  @override
  String get settingsCsvNothingNew => 'इम्पोर्ट करने को कुछ नया नहीं';

  @override
  String settingsCsvSpanTotal(String days, String total) {
    return '$days, कुल $total';
  }

  @override
  String get settingsCsvInto => 'किस बजट में';

  @override
  String settingsCsvRowsWontCome(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पंक्तियाँ नहीं आएँगी',
      one: '$count पंक्ति नहीं आएगी',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvRowsSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पंक्तियाँ छोड़ दी जाएँगी',
      one: '$count पंक्ति छोड़ दी जाएगी',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvRowsOutside(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count पंक्तियाँ अपने बजट की तारीख़ों से बाहर',
      one: '$count पंक्ति अपने बजट की तारीख़ों से बाहर',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvOutsideKept(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$rows: रखी गईं, पर कोई बजट इन्हें नहीं गिनता।',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvImportButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ख़र्च इम्पोर्ट करें',
    );
    return '$_temp0';
  }

  @override
  String get settingsCsvNewBudget => 'एक नया बजट';

  @override
  String get settingsCsvSomeBudget => 'एक बजट';

  @override
  String settingsSentenceEnd(String text) {
    return '$text।';
  }

  @override
  String get settingsCsvCoverAll => 'इसकी तारीख़ें हर पंक्ति को कवर करती हैं।';

  @override
  String settingsCsvCoverSome(int covered, int count) {
    return 'इसकी तारीख़ें $count में से $covered पंक्तियों को कवर करती हैं।';
  }

  @override
  String settingsCsvInBudget(int count, String name) {
    return '$name में $count';
  }

  @override
  String settingsCsvAsFileSays(String list) {
    return '$list, जैसा फ़ाइल में लिखा है।';
  }

  @override
  String get settingsCsvMadeForThese =>
      'इन ख़र्चों के लिए, इस महीने के लिए बना।';

  @override
  String settingsCsvIntoChange(String title) {
    return '$title में। बजट बदलें';
  }

  @override
  String settingsCsvIntoDetail(String title, String detail) {
    return '$title में। $detail';
  }

  @override
  String settingsCsvBudgetLine(String amount, String span) {
    return '$amount · $span';
  }

  @override
  String get settingsCsvDashTo => ' से ';

  @override
  String settingsCsvLeftMoves(String from, String to) {
    return 'आज के लिए बचे $from से $to हो जाएँगे।';
  }

  @override
  String settingsCsvDayBeforeOver(String from, String to, String over) {
    return 'इनकी तारीख़ आज से पहले की है, इसलिए आज का सुरक्षित ख़र्च $from से $to हो जाएगा, और आज $over ज़्यादा है।';
  }

  @override
  String settingsCsvDayBeforeLeft(String from, String to, String left) {
    return 'इनकी तारीख़ आज से पहले की है, इसलिए आज का सुरक्षित ख़र्च $from से $to हो जाएगा, और आज के लिए $left बचेंगे।';
  }

  @override
  String settingsCsvDayOver(String from, String to, String over) {
    return 'आज का सुरक्षित ख़र्च $from से $to हो जाएगा, और आज $over ज़्यादा है।';
  }

  @override
  String settingsCsvDayLeft(String from, String to, String left) {
    return 'आज का सुरक्षित ख़र्च $from से $to हो जाएगा, और आज के लिए $left बचेंगे।';
  }

  @override
  String get settingsCsvImportInto => 'किसमें इम्पोर्ट करें';

  @override
  String get settingsCsvNeverConverted => 'रक़में कभी बदली नहीं जातीं।';

  @override
  String settingsCsvTargetLine(String line, int covered, int count) {
    return '$line। इसकी तारीख़ें $count में से $covered को कवर करती हैं।';
  }

  @override
  String get settingsImportNothingNew => 'इम्पोर्ट करने को कुछ नया नहीं।';

  @override
  String get settingsImportNewerKept =>
      'जहाँ दोनों में एक ही रिकॉर्ड था, वहाँ नया वाला रखा गया।';

  @override
  String settingsImportExpensesImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ख़र्च इम्पोर्ट हुए',
    );
    return '$_temp0';
  }

  @override
  String settingsImportExpensesTotal(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$total के $count ख़र्च इम्पोर्ट हुए',
    );
    return '$_temp0';
  }

  @override
  String settingsImportExpensesUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ख़र्च अपडेट हुए',
    );
    return '$_temp0';
  }

  @override
  String settingsImportAdded(String list) {
    return '$list जोड़े गए';
  }

  @override
  String settingsImportUpdated(String list) {
    return '$list अपडेट हुए';
  }

  @override
  String settingsImportKindAdded(int count, String names) {
    return '$count जोड़े गए: $names।';
  }

  @override
  String settingsImportKindUpdated(int count, String names) {
    return '$count नई कॉपी से अपडेट हुए: $names।';
  }

  @override
  String settingsImportNamesMore(String list, int count) {
    return '$list और $count अन्य';
  }

  @override
  String settingsImportGroupWords(String days, String amount) {
    return '$days, $amount';
  }

  @override
  String settingsImportAlready(int count) {
    return '$count पहले से Monivo में';
  }

  @override
  String settingsImportAlreadyNoneNew(int count) {
    return '$count पहले से Monivo में, कोई नया नहीं';
  }

  @override
  String settingsImportUnreadable(int count) {
    return '$count पढ़े नहीं जा सके';
  }

  @override
  String settingsImportOtherCurrency(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ऐसी मुद्रा में हैं जो उनका बजट इस्तेमाल नहीं करता',
    );
    return '$_temp0';
  }

  @override
  String settingsImportUpdatedNewer(int count) {
    return '$count नई कॉपी से अपडेट हुए';
  }

  @override
  String get settingsImportNewerDetail => 'फ़ाइल वाली कॉपी आपकी कॉपी से नई थी।';

  @override
  String get settingsImportSameDetail =>
      'आपके जैसे ही थे, इसलिए जैसे थे वैसे ही छोड़ दिए गए।';

  @override
  String settingsImportSetAside(String bill, String amount, String budget) {
    return '$bill $amount $budget से अलग रखा गया है।';
  }

  @override
  String settingsImportExpensesAdded(int count) {
    return '$count जोड़े गए।';
  }

  @override
  String settingsImportExpensesAddedInto(int count, String list) {
    return '$count जोड़े गए: $list।';
  }

  @override
  String settingsImportCategoriesReplaced(String words) {
    return 'फ़ाइल की सूची से बदली गईं। $words';
  }

  @override
  String settingsImportNotImported(int count) {
    return '$count इम्पोर्ट नहीं हुए';
  }

  @override
  String settingsImportFrom(String file) {
    return '$file से';
  }

  @override
  String settingsImportFromNewer(String file) {
    return '$file से। जहाँ दोनों में एक ही रिकॉर्ड था, वहाँ नया वाला रखा गया।';
  }

  @override
  String get settingsImportUndo => 'यह इम्पोर्ट वापस लें';

  @override
  String settingsImportWhyDated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'इन $count की तारीख़ आज से पहले की है, इसलिए यह तुरंत बदल गया।',
      one: 'इसकी तारीख़ आज से पहले की है, इसलिए यह तुरंत बदल गया।',
    );
    return '$_temp0';
  }

  @override
  String settingsImportWhyBill(String bill) {
    return '$bill अब अलग रखा गया है, इसलिए यह तुरंत बदल गया।';
  }

  @override
  String get settingsImportWhyFile => 'फ़ाइल ने इसे तुरंत बदल दिया।';

  @override
  String settingsImportTodayOver(String amount) {
    return 'आज $amount ज़्यादा है।';
  }

  @override
  String settingsImportLeftToday(String amount) {
    return 'आज $amount बचे हैं।';
  }

  @override
  String settingsImportTodayTitle(String from, String to) {
    return 'आज का सुरक्षित ख़र्च $from → $to';
  }

  @override
  String settingsImportTodaySpoken(String from, String to, String detail) {
    return 'आज का सुरक्षित ख़र्च $from से $to हो गया। $detail';
  }

  @override
  String get settingsIntegrityTitle => 'रिकॉर्ड जाँच';

  @override
  String get settingsIntegrityAnExpense => 'एक ख़र्च';

  @override
  String get settingsIntegrityABill => 'एक बिल';

  @override
  String get settingsIntegrityABillPayment => 'एक बिल भुगतान';

  @override
  String get settingsIntegrityARepeat => 'एक दोहराव';

  @override
  String get settingsIntegrityARecord => 'एक रिकॉर्ड';

  @override
  String settingsIntegrityDated(String name, String date) {
    return '$name, $date';
  }

  @override
  String settingsIntegrityBillName(String name) {
    return '$name, बिल';
  }

  @override
  String settingsIntegrityBudgetName(String name) {
    return '$name, बजट';
  }

  @override
  String settingsIntegrityRepeatName(String name) {
    return '$name, दोहराया जाने वाला ख़र्च';
  }

  @override
  String get settingsIntegrityExpenseBudgetGone =>
      'इसका बजट मिटा दिया गया, इसलिए कोई बजट इसे नहीं गिनता।';

  @override
  String get settingsIntegrityExpenseCategoryGone =>
      'इसकी श्रेणी मिटा दी गई। ख़र्च में कोई दूसरी चुनें।';

  @override
  String get settingsIntegrityExpenseAmount =>
      'इसकी रक़म शून्य से ज़्यादा नहीं है, इसलिए कुल में नहीं गिनी जा सकती।';

  @override
  String get settingsIntegrityBudgetDates =>
      'यह शुरू होने से पहले ख़त्म होता है।';

  @override
  String get settingsIntegrityBudgetAmount => 'इसकी रक़म पढ़ी नहीं जा सकती।';

  @override
  String get settingsIntegrityBudgetSetAside =>
      'इसमें अलग रखी रक़म या बचत का लक्ष्य शून्य से कम है।';

  @override
  String get settingsIntegrityBillAmount =>
      'इसकी रक़म शून्य से ज़्यादा नहीं है।';

  @override
  String get settingsIntegrityBillBudgetGone =>
      'यह एक मिटाए गए बजट से जुड़ा है, इसलिए अलग नहीं रखा गया।';

  @override
  String get settingsIntegrityBillCurrency =>
      'इसकी मुद्रा इसके बजट की मुद्रा नहीं है, इसलिए इसे अलग नहीं रखा जा सकता।';

  @override
  String get settingsIntegrityBillPaymentLeft =>
      'यह बिना चुकाया दिखता है, पर इसका भुगतान अब भी दर्ज है।';

  @override
  String get settingsIntegrityPaymentBillGone =>
      'इसका बिल मिटा दिया गया। भुगतान आपके इतिहास में रहता है।';

  @override
  String get settingsIntegrityRepeatingCategoryGone =>
      'इसकी श्रेणी मिटा दी गई।';

  @override
  String get settingsIntegrityUnknown =>
      'इसमें कुछ आपके बाक़ी रिकॉर्ड से मेल नहीं खाता।';

  @override
  String get settingsIntegrityBackupNotSaved =>
      'बैकअप सेव नहीं हुआ। कुछ नहीं बदला।';

  @override
  String get settingsIntegrityBackedUp => 'अभी-अभी बैकअप लिया';

  @override
  String get settingsIntegrityChecked => 'अभी-अभी जाँचा';

  @override
  String get settingsIntegrityPassedTitle => 'सब कुछ ठीक लग रहा है';

  @override
  String get settingsIntegrityPassed =>
      'बजट, ख़र्च, बिल और उनके जुड़ाव सब मेल खाते हैं।';

  @override
  String settingsIntegrityIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count रिकॉर्ड को देखना है',
      one: '$count रिकॉर्ड को देखना है',
    );
    return '$_temp0';
  }

  @override
  String get settingsIntegrityBackUpFirst =>
      'इन्हें ठीक करने से पहले बैकअप लें, ताकि कुछ न खोए।';

  @override
  String settingsIntegrityMore(int count) {
    return '…और $count अन्य';
  }

  @override
  String get settingsIntegrityMoved => 'ले जाया गया। अब एक बजट इसे गिनता है।';

  @override
  String get settingsIntegrityBackingUp => 'बैकअप लिया जा रहा है…';

  @override
  String get settingsIntegrityBackUpNow => 'अभी बैकअप लें';

  @override
  String get settingsIntegrityMove => 'किसी बजट में ले जाएँ';

  @override
  String get settingsIntegrityOpenExpense => 'ख़र्च खोलें';

  @override
  String get settingsIntegrityOpenBudget => 'बजट खोलें';

  @override
  String get settingsIntegrityOpenBill => 'बिल खोलें';

  @override
  String get themeSystemDetail => 'फ़ोन की थीम अपनाएँ';

  @override
  String get themeLightDetail => 'हमेशा हल्की थीम';

  @override
  String get themeDarkDetail => 'हमेशा गहरी थीम';

  @override
  String get paletteDefault => 'डिफ़ॉल्ट';

  @override
  String get paletteDefaultDetail => 'नारंगी और गहरा नीला';

  @override
  String get paletteLilac => 'लाइलैक';

  @override
  String get paletteLilacDetail => 'लाइलैक पर पत्ती जैसा हरा';

  @override
  String get paletteButter => 'मक्खन';

  @override
  String get paletteButterDetail => 'मक्खनी पर गहरा नीला';

  @override
  String get palettePool => 'पूल';

  @override
  String get palettePoolDetail => 'पूल के नीले पर अंगूरी';

  @override
  String get palettePistachio => 'पिस्ता';

  @override
  String get palettePistachioDetail => 'पिस्ता पर रास्पबेरी';

  @override
  String get paletteRose => 'गुलाब';

  @override
  String get paletteRoseDetail => 'गुलाबी पर गहरा हरा';

  @override
  String get paletteTitle => 'रंग-पट्टी';

  @override
  String paletteUsePalette(String name) {
    return '$name इस्तेमाल करें';
  }

  @override
  String paletteIsOn(String name) {
    return '$name चालू है';
  }

  @override
  String get paletteUseTheme => 'यह थीम इस्तेमाल करें';

  @override
  String get paletteHeading => 'रंग';

  @override
  String get themeHeading => 'थीम';

  @override
  String get themeLightWord => 'हल्की';

  @override
  String get themeDarkWord => 'गहरी';

  @override
  String themeFollowsPhone(String mode) {
    return 'आपके फ़ोन जैसी, अभी $mode।';
  }

  @override
  String paletteChipInUseSpoken(String name, String description) {
    return '$name रंग, $description, अभी इस्तेमाल में';
  }

  @override
  String paletteChipSpoken(String name, String description) {
    return '$name रंग, $description';
  }

  @override
  String palettePreviewSpoken(
    String name,
    String mode,
    String daily,
    String spent,
    String left,
    String bill,
    String billAmount,
    String periodSpent,
    String bills,
    String kept,
    String savings,
  ) {
    return '$name रंगों में आज वाले पेज की झलक, $mode: आज $daily, लाइन पर $spent ख़र्च और $left बचे, $bill $billAmount अलग रखा गया, और यह बजट: $periodSpent ख़र्च, बिल $bills, अलग रखा $kept, बचत का लक्ष्य $savings। इस्तेमाल करें पर टैप करने तक कुछ नहीं बदलेगा';
  }

  @override
  String get palettePreviewBand => 'झलक, इस्तेमाल करें पर टैप करने तक';

  @override
  String paletteYoursNow(String name) {
    return '$name, अभी आपके रंग';
  }

  @override
  String paletteCompareSpoken(String name) {
    return '$name से तुलना करें, जो अभी आपके रंग हैं';
  }

  @override
  String paletteCompareValue(int percent, String tried, String yours) {
    return '$percent% $tried, बाक़ी $yours';
  }

  @override
  String get paletteTodayWord => 'आज';

  @override
  String get paletteThisBudget => 'यह बजट';

  @override
  String get paletteSampleElectricity => 'बिजली';

  @override
  String get paletteSampleWater => 'पानी';

  @override
  String get paletteSampleBudget => 'दिसंबर';

  @override
  String get paletteSampleTea => 'चाय';

  @override
  String get paletteSampleLunch => 'दोपहर का खाना';

  @override
  String get paletteSampleAuto => 'ऑटो';

  @override
  String get paletteColourSpent => 'ख़र्च';

  @override
  String get paletteColourBills => 'बिल';

  @override
  String get paletteColourKept => 'अलग रखा';

  @override
  String get paletteColourSavings => 'बचत का लक्ष्य';

  @override
  String get paletteColourOver => 'ज़्यादा';

  @override
  String get paletteShapeSpent =>
      'अंगूठी अब भी दिखाती है कि ख़र्च कहाँ ख़त्म होता है।';

  @override
  String get paletteShapeBills => 'बिल अब भी चौकोर दिखते हैं।';

  @override
  String get paletteShapeKept => 'अलग रखा अब भी हीरे जैसा दिखता है।';

  @override
  String get paletteShapeSavings => 'बचत का लक्ष्य अब भी अंगूठी जैसा दिखता है।';

  @override
  String get paletteShapeOver => 'ज़्यादा अब भी क्रॉस के साथ दिखता है।';

  @override
  String paletteCloseNote(
    String mode,
    String name,
    String colour,
    String shape,
  ) {
    return '$mode थीम में $name की लाइन $colour के रंग के क़रीब है। $shape';
  }

  @override
  String get currencySearchHint => 'नाम या कोड से खोजें';

  @override
  String currencyNoMatch(String query) {
    return '\"$query\" से कोई मुद्रा मेल नहीं खाती';
  }

  @override
  String get currencyNotChosen => 'नहीं चुनी गई';

  @override
  String get currencyChange => 'मुद्रा बदलें';

  @override
  String get updateOpenFailed =>
      'रिलीज़ पेज खुल नहीं सका। फिर से कोशिश करने के लिए अपडेट करें पर टैप करें।';

  @override
  String get updateInvalidLink => 'इस अपडेट का लिंक सही नहीं है।';

  @override
  String get updateCopyLink => 'लिंक कॉपी करें';

  @override
  String get updateLinkCopied => 'लिंक कॉपी हो गया';

  @override
  String get updateAvailableTitle => 'अपडेट उपलब्ध है';

  @override
  String get updateAvailableBody =>
      'GitHub पर नया वर्ज़न है। अपडेट करें इसका पेज आपके ब्राउज़र में खोलता है, जहाँ से आप इसे डाउनलोड और इंस्टॉल कर सकते हैं। अपने-आप कुछ इंस्टॉल नहीं होता।';

  @override
  String get updateCurrentVersion => 'मौजूदा वर्ज़न';

  @override
  String get updateLatestVersion => 'सबसे नया वर्ज़न';

  @override
  String get updateWhatsNew => 'नया क्या है';

  @override
  String get updateUpdate => 'अपडेट करें';

  @override
  String get updateSkipVersion => 'यह वर्ज़न छोड़ें';

  @override
  String get converterTitle => 'दाम बदलें';

  @override
  String get converterConvert => 'बदलें';

  @override
  String converterUseInExpense(String answer) {
    return '$answer को नए ख़र्च में इस्तेमाल करें';
  }

  @override
  String converterUse(String answer) {
    return '$answer इस्तेमाल करें';
  }

  @override
  String get converterFrom => 'किस मुद्रा से';

  @override
  String get converterTo => 'किस मुद्रा में';

  @override
  String get converterListPartial =>
      'हर मुद्रा देखने के लिए इंटरनेट से जुड़ें।';

  @override
  String converterCurrencyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count मुद्राएँ',
      one: '$count मुद्रा',
    );
    return '$_temp0';
  }

  @override
  String converterExpenseNote(String source, String rate) {
    return '$rate की दर पर $source';
  }

  @override
  String converterAmountSpoken(String amount, String name) {
    return 'रक़म $amount, $name';
  }

  @override
  String converterCurrencySpoken(String name) {
    return 'मुद्रा: $name। बदलें';
  }

  @override
  String converterSwapSpoken(String from, String to) {
    return 'अदला-बदली: $from से $to में बदलें';
  }

  @override
  String converterIntoSpoken(String name) {
    return 'किसमें: $name। बदलें';
  }

  @override
  String converterIntoBudgetSpoken(String name) {
    return 'किसमें: $name, आपके बजट की मुद्रा। बदलें';
  }

  @override
  String get converterGettingRate => 'आज की दर लाई जा रही है…';

  @override
  String get converterGetRate => 'आज की दर लाएँ';

  @override
  String get converterTypeAmount => 'रक़म लिखें';

  @override
  String converterIsAboutSpoken(String source, String answer) {
    return '$source लगभग $answer है';
  }

  @override
  String get converterIsAbout => 'लगभग';

  @override
  String converterCantGoInto(String words, String word) {
    return '$words को $word वाले बजट में नहीं डाला जा सकता।';
  }

  @override
  String converterBudgetIsIn(String words, String word) {
    return 'आपका बजट $words में है, इसलिए $word वाला जवाब ख़र्च के रूप में नहीं जोड़ा जा सकता।';
  }

  @override
  String converterShowIn(String words) {
    return '$words में दिखाएँ';
  }

  @override
  String converterRateFor(String rate, String one) {
    return '$one के लिए $rate';
  }

  @override
  String get converterNoConnection =>
      'इस मुद्रा जोड़ी की विनिमय दर लाने के लिए इंटरनेट कनेक्शन चाहिए।';

  @override
  String get converterTimeout =>
      'विनिमय दर सेवा ने जवाब देने में बहुत देर लगाई। अपना कनेक्शन देखें और फिर से कोशिश करें।';

  @override
  String converterUnsupported(String base, String quote) {
    return 'दर देने वाली सेवा $base → $quote की दर नहीं देती। कोई दूसरी मुद्रा आज़माएँ।';
  }

  @override
  String get converterServiceDown =>
      'विनिमय दर सेवा अभी उपलब्ध नहीं है। कुछ मिनट में फिर से कोशिश करें।';

  @override
  String get converterBadResponse =>
      'विनिमय दर सेवा ने अनपेक्षित जवाब भेजा। बाद में फिर से कोशिश करें।';

  @override
  String get converterOfflineTitle => 'आप ऑफ़लाइन हैं';

  @override
  String get converterFailedTitle => 'दर नहीं मिल सकी';

  @override
  String converterFetchedAt(String day, String time) {
    return '$day, $time को लाया गया';
  }

  @override
  String converterSavedAt(String day, String time) {
    return '$day, $time को सहेजा गया';
  }

  @override
  String converterDayTime(String day, String time) {
    return '$day $time';
  }

  @override
  String get converterToday => 'आज';

  @override
  String get converterYesterday => 'कल';

  @override
  String get converterSameCurrency => 'एक ही मुद्रा।';

  @override
  String get converterLeadOffline => 'ऑफ़लाइन';

  @override
  String get converterLeadFailed => 'अपडेट नहीं हो सका';

  @override
  String converterSavedShort(String day) {
    return 'सहेजी गई दर, $day।';
  }

  @override
  String converterSavedShortOld(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'सहेजी गई दर, $day, $count दिन पुरानी।',
      one: 'सहेजी गई दर, $day, $count दिन पुरानी।',
    );
    return '$_temp0';
  }

  @override
  String converterSavedLong(String lead, String day, String rate) {
    return '$lead। $day की सहेजी गई दर: $rate। यह बैंक दर नहीं है।';
  }

  @override
  String converterSavedLongOld(
    int count,
    String lead,
    String day,
    String rate,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$lead। $day की सहेजी गई दर, $count दिन पुरानी: $rate। यह बैंक दर नहीं है।',
    );
    return '$_temp0';
  }

  @override
  String converterRateShort(String day) {
    return '$day की दर। यह बैंक दर नहीं है।';
  }

  @override
  String converterRateLong(String rate, String day, String when) {
    return '$rate। $day की संदर्भ दर, $when जाँची गई। यह बैंक दर नहीं है।';
  }

  @override
  String converterNoRateTitle(String word) {
    return 'इस फ़ोन पर अभी $word की कोई दर नहीं';
  }

  @override
  String get converterNoRateBody =>
      'आज की दर पाने के लिए एक बार इंटरनेट से जुड़ें। यह ऑफ़लाइन होने पर काम आती है; पुरानी दर अपनी तारीख़ के साथ दिखती है।';

  @override
  String get tabletHomeShowMap => 'बजट का नक़्शा दिखाएँ';

  @override
  String get tabletHomeHideMap => 'बजट का नक़्शा छिपाएँ';

  @override
  String get tabletHomeDetails => 'ब्योरा';

  @override
  String get payLaterToday => 'आज';

  @override
  String get payLaterTomorrow => 'कल';

  @override
  String payLaterSettleUpWhen(String when) {
    return '$when चुकता करें';
  }

  @override
  String get payLaterArchived => 'संग्रहित';

  @override
  String payLaterAmountOverdue(String amount) {
    return '$amount बाक़ी, तारीख़ निकल चुकी';
  }

  @override
  String payLaterOwesSpoken(String amount) {
    return '$amount बकाया';
  }

  @override
  String payLaterInCreditAmount(String amount) {
    return 'आपका $amount बाक़ी';
  }

  @override
  String payLaterInCreditSpoken(String amount) {
    return 'आपका $amount बाक़ी';
  }

  @override
  String get payLaterNothingYet => 'अभी कुछ नहीं';

  @override
  String get payLaterOverdue => 'तारीख़ निकल चुकी';

  @override
  String get payLaterPayWhenYouLike => 'जब चाहें चुकाएँ';

  @override
  String get payLaterSomethingOverdue => 'कुछ बाक़ी है, तारीख़ निकल चुकी';

  @override
  String get payLaterHomeNothingOwedSpoken =>
      'बाद में चुकाएँ, कुछ बकाया नहीं। आपके खाते चुकता हैं';

  @override
  String get payLaterTabsSettled => 'आपके खाते चुकता हैं';

  @override
  String payLaterNextSettleUp(String when) {
    return 'अगली बार चुकता करना $when';
  }

  @override
  String payLaterHomeOwedSpoken(String amount) {
    return 'बाद में चुकाएँ, $amount बकाया';
  }

  @override
  String get payLaterYouOwe => 'आप पर बकाया';

  @override
  String get payLaterPurchase => 'ख़रीदारी';

  @override
  String get payLaterCouldntLoadTabs => 'आपके खाते लोड नहीं हो सके।';

  @override
  String get payLaterLoadingTabs => 'खाते लोड हो रहे हैं';

  @override
  String get payLaterSelectorEmpty =>
      'खाता उस जगह का हिसाब रखता है जो आपको बाद में चुकाने देती है।';

  @override
  String get payLaterCreateFirstTab => 'अपना पहला खाता बनाएँ';

  @override
  String get payLaterTab => 'खाता';

  @override
  String payLaterTabInCurrency(String tab, String currency) {
    return '$tab · $currency में';
  }

  @override
  String get payLaterCouldntSettle => 'चुकता नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get payLaterCouldntUndo => 'पहले जैसा नहीं हो सका। फिर से कोशिश करें।';

  @override
  String payLaterSentences(String first, String second) {
    return '$first। $second';
  }

  @override
  String payLaterKindArchived(String kind) {
    return '$kind, संग्रहित';
  }

  @override
  String payLaterNothingOwedIn(String currency) {
    return '$currency में कुछ बकाया नहीं';
  }

  @override
  String payLaterOwedAfter(String amount) {
    return 'इसके बाद बकाया: $amount';
  }

  @override
  String payLaterInCreditAfter(String amount) {
    return 'इसके बाद आपका बाक़ी: $amount';
  }

  @override
  String payLaterTabUnarchived(String tab) {
    return '$tab संग्रह से वापस आया';
  }

  @override
  String get payLaterCouldntUnarchive =>
      'खाता संग्रह से वापस नहीं आ सका। फिर से कोशिश करें।';

  @override
  String get payLaterTabNotFound => 'खाता नहीं मिला';

  @override
  String get payLaterMayBeDeleted => 'शायद इसे मिटा दिया गया है।';

  @override
  String get payLaterBackToPayLater => 'बाद में चुकाएँ पर वापस';

  @override
  String get payLaterEditTab => 'खाता बदलें';

  @override
  String get payLaterMore => 'और';

  @override
  String get payLaterUnarchive => 'संग्रह से वापस लाएँ';

  @override
  String get payLaterArchive => 'संग्रहित करें';

  @override
  String get payLaterDeleteTab => 'खाता मिटाएँ';

  @override
  String get payLaterSettleDatePassed =>
      'चुकता करने की पिछली तारीख़ निकल गई। तब से की गई ख़रीदारी किसी चुकता में शामिल नहीं है, जब तक आप अगली तारीख़ नहीं चुनते।';

  @override
  String get payLaterSetDate => 'तारीख़ तय करें';

  @override
  String get payLaterArchivedOwes =>
      'यह खाता संग्रहित है, पर इस पर अभी भी पैसे बकाया हैं। चुकता होने तक यह आपके कुल में गिना जाता है।';

  @override
  String get payLaterArchivedCredit =>
      'यह खाता संग्रहित है, पर इसमें आपका पैसा बाक़ी है।';

  @override
  String get payLaterArchivedNoPurchases =>
      'संग्रहित खातों में नई ख़रीदारी नहीं जुड़ सकती।';

  @override
  String get payLaterAddToTab => 'खाते में जोड़ें';

  @override
  String get payLaterRecordPartPayment => 'आंशिक भुगतान दर्ज करें';

  @override
  String payLaterPaymentOf(String amount) {
    return '$amount का भुगतान';
  }

  @override
  String payLaterPaidOn(String day) {
    return '$day को चुकाया';
  }

  @override
  String get payLaterEditPayment => 'भुगतान बदलें';

  @override
  String get payLaterDeletePayment => 'भुगतान मिटाएँ';

  @override
  String get payLaterDeletePaymentTitle => 'यह भुगतान मिटाएँ?';

  @override
  String payLaterOwedAgain(String amount, String tab) {
    return '$tab पर $amount फिर से बकाया हो जाएगा।';
  }

  @override
  String get payLaterNothingOwedAgain => 'कुछ भी फिर से बकाया नहीं होगा।';

  @override
  String payLaterCreditGoesDown(String tab, String amount) {
    return '$tab में आपका बाक़ी पैसा $amount कम हो जाएगा।';
  }

  @override
  String payLaterStillOwes(String tab, String amount) {
    return '$tab पर अभी $amount बकाया है। पहले इसे चुकता करें, फिर संग्रहित करें।';
  }

  @override
  String payLaterHoldsCredit(String tab, String amount) {
    return '$tab में आपका $amount बाक़ी है। इसे इस्तेमाल करने के लिए ख़रीदारी जोड़ें, या जिस भुगतान से यह बचा उसे कम करें, फिर खाता संग्रहित करें।';
  }

  @override
  String get payLaterCantArchiveYet => 'अभी संग्रहित नहीं हो सकता';

  @override
  String get payLaterDeleteTabTitle => 'यह खाता मिटाएँ?';

  @override
  String payLaterDeleteTabBody(String tab) {
    return '\"$tab\" में कोई ख़रीदारी या भुगतान नहीं है, इसलिए और कुछ नहीं बदलेगा।';
  }

  @override
  String get payLaterOwedWord => 'बकाया';

  @override
  String get payLaterInCreditWord => 'आपका बाक़ी';

  @override
  String get payLaterCouldntOpenTab => 'यह खाता नहीं खुल सका।';

  @override
  String get payLaterDiscardChanges => 'बदलाव छोड़ दें?';

  @override
  String get payLaterDiscardPayment => 'यह भुगतान छोड़ दें?';

  @override
  String get payLaterChangesNotSaved => 'आपके बदलाव सहेजे नहीं गए हैं।';

  @override
  String get payLaterEnteredNotSaved => 'आपने जो भरा वह सहेजा नहीं गया है।';

  @override
  String get payLaterEnterAmountAboveZero => 'शून्य से ज़्यादा रक़म भरें।';

  @override
  String payLaterPaymentUpTo(String amount) {
    return 'यह भुगतान $amount तक हो सकता है।';
  }

  @override
  String payLaterYouOweOnTab(String amount) {
    return 'इस खाते पर आप पर $amount बकाया है।';
  }

  @override
  String get payLaterPaidOnHelp => 'चुकाने की तारीख़';

  @override
  String get payLaterPaymentUpdated => 'भुगतान बदला गया';

  @override
  String get payLaterTabSettled => 'खाता चुकता हुआ';

  @override
  String get payLaterPaymentRecorded => 'भुगतान दर्ज हुआ';

  @override
  String get payLaterCouldntSavePayment =>
      'भुगतान सहेजा नहीं जा सका। फिर से कोशिश करें।';

  @override
  String get payLaterCouldntRecordPayment =>
      'भुगतान दर्ज नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get payLaterRecordPayment => 'भुगतान दर्ज करें';

  @override
  String payLaterTabYouOwe(String tab, String amount) {
    return '$tab · आप पर $amount बकाया';
  }

  @override
  String get payLaterPaidToday => 'आज चुकाया';

  @override
  String get payLaterNoteOptional => 'नोट (वैकल्पिक)';

  @override
  String get payLaterChooseWhatThisPays => 'चुनें कि यह किसका भुगतान है';

  @override
  String get payLaterOldestFirst =>
      'नहीं तो सबसे पुरानी ख़रीदारी पहले चुकाई जाती है';

  @override
  String payLaterChosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चुने गए',
    );
    return '$_temp0';
  }

  @override
  String get payLaterSaveChanges => 'बदलाव सहेजें';

  @override
  String payLaterDayOwes(String day, String amount) {
    return '$day · $amount बकाया';
  }

  @override
  String get payLaterChargeLink => 'कुल अलग है?';

  @override
  String get payLaterChargeTitle => 'कुल जाँचें';

  @override
  String get payLaterChargeFieldLabel => 'वे कहते हैं आप पर कितना बकाया है';

  @override
  String payLaterChargeThisTab(String amount) {
    return 'यह खाता $amount';
  }

  @override
  String get payLaterChargeDifference => 'अंतर';

  @override
  String get payLaterChargeEmptyHint => 'जो कुल उन्होंने बताया, वह लिखें।';

  @override
  String get payLaterChargeAddDifference => 'अंतर जोड़ें';

  @override
  String payLaterChargeCounted(String category, String day) {
    return '$day $category ख़र्च में गिना जाएगा।';
  }

  @override
  String payLaterChargeOnDay(String day) {
    return '$day को';
  }

  @override
  String get payLaterChargeChangeDate => 'तारीख़ बदलें';

  @override
  String get payLaterChargeDateHelp => 'शुल्क की तारीख़';

  @override
  String payLaterChargeAlreadyOver(String before, String after) {
    return 'आप आज पहले से ज़्यादा ख़र्च कर चुके हैं: $before अब $after हो जाएगा।';
  }

  @override
  String payLaterChargeGoesOver(String zero, String over) {
    return 'आज का बचा $zero हो जाएगा, और आप आज $over ज़्यादा ख़र्च कर चुके होंगे।';
  }

  @override
  String payLaterChargeLeftToday(String before, String after) {
    return 'आज का बचा $before से $after हो जाएगा।';
  }

  @override
  String get payLaterChargeNoBudget =>
      'इस शुल्क के लिए खाते वाली मुद्रा में बजट चाहिए।';

  @override
  String get payLaterChargeReasonLabel => 'यह किसलिए है? (वैकल्पिक)';

  @override
  String get payLaterChargeDelivery => 'डिलीवरी';

  @override
  String get payLaterChargeService => 'सर्विस चार्ज';

  @override
  String get payLaterChargeOther => 'अन्य';

  @override
  String get payLaterChargeExtra => 'अतिरिक्त शुल्क';

  @override
  String payLaterChargeAdd(String amount) {
    return '$amount शुल्क जोड़ें';
  }

  @override
  String payLaterChargeAddAndSettle(String total) {
    return 'जोड़ें और $total चुकता करें';
  }

  @override
  String get payLaterChargeBigWarning =>
      'यह खाते के दोगुने से ज़्यादा है। कुल जाँचें।';

  @override
  String get payLaterChargeTotalIsRight => 'कुल सही है';

  @override
  String get payLaterChargeCheckAmount => 'रक़म जाँचें';

  @override
  String get payLaterChargeBigChecked =>
      'खाते के दोगुने से ज़्यादा। आपने इसे जाँच लिया है।';

  @override
  String payLaterChargeLess(String amount) {
    return 'खाते से $amount कम। कोई ख़रीदारी ग़लत हो सकती है, या कोई भुगतान दर्ज नहीं हुआ। ठीक करने के लिए ग़लत वाले पर टैप करें।';
  }

  @override
  String get payLaterChargeShowPurchases => 'ख़रीदारी दिखाएँ';

  @override
  String payLaterChargeRecordPayment(String amount) {
    return '$amount का भुगतान दर्ज करें';
  }

  @override
  String get payLaterChargeKeepAsIs => 'खाता जैसा है वैसा रखें';

  @override
  String get payLaterChargeSame => 'खाते जितना ही। कुछ बदलना नहीं है।';

  @override
  String get payLaterChargeAdding => 'जोड़ रहे हैं…';

  @override
  String get payLaterChargeSaveFailed =>
      'शुल्क नहीं जुड़ सका। खाता नहीं बदला। फिर से कोशिश करें।';

  @override
  String payLaterChargeAdded(String note, String tab, String owed) {
    return '$note जुड़ गया। $tab पर अब $owed बकाया है।';
  }

  @override
  String payLaterChargeAddedAndSettled(String note, String tab, String paid) {
    return '$note जुड़ गया और $tab चुकता हुआ: $paid। पहले जैसा करने पर दोनों वापस होंगे।';
  }

  @override
  String payLaterChargeSettleFailed(String note) {
    return '$note जुड़ गया, पर चुकता नहीं हो सका। फिर से चुकता करके देखें।';
  }

  @override
  String payLaterChargeBridge(String extra) {
    return 'इस खाते से $extra ज़्यादा। अगर कुछ जुड़ा है, तो पहले उसे शुल्क के रूप में जोड़ें।';
  }

  @override
  String payLaterChargePayOnly(String owed) {
    return 'सिर्फ़ $owed चुकाएँ';
  }

  @override
  String get payLaterNoTabsYet => 'अभी कोई खाता नहीं';

  @override
  String get payLaterEmptyBody =>
      'खाता उस जगह का हिसाब रखता है जो आपको बाद में चुकाने देती है, जैसे कैंटीन या मोहल्ले की दुकान।';

  @override
  String get payLaterCreateTab => 'खाता बनाएँ';

  @override
  String get payLaterArchivedHasBalance => 'संग्रहित, पर हिसाब बाक़ी';

  @override
  String get payLaterArchivedTabs => 'संग्रहित खाते';

  @override
  String payLaterArchivedNothingOwed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count खाते, जिन पर कुछ बकाया नहीं',
    );
    return '$_temp0';
  }

  @override
  String payLaterArchivedStillOwe(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$names संग्रहित हैं, पर इन पर अभी भी पैसे बकाया हैं। चुकता होने तक ये आपके कुल में गिने जाते हैं।',
      one:
          '$names संग्रहित है, पर इस पर अभी भी पैसे बकाया हैं। चुकता होने तक यह आपके कुल में गिना जाता है।',
    );
    return '$_temp0';
  }

  @override
  String payLaterArchivedHoldCredit(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$names संग्रहित हैं, पर इनमें आपका पैसा बाक़ी है, इसलिए ये यहाँ दिखते रहेंगे।',
      one:
          '$names संग्रहित है, पर इसमें आपका पैसा बाक़ी है, इसलिए यह यहाँ दिखता रहेगा।',
    );
    return '$_temp0';
  }

  @override
  String payLaterNamesTwo(String first, String second) {
    return '$first और $second';
  }

  @override
  String get payLaterLoadingYourTabs => 'आपके खाते लोड हो रहे हैं';

  @override
  String get payLaterWhenAskedSub => 'चुकता करने का कोई दिन नहीं, कभी देर नहीं';

  @override
  String get payLaterMoreSubNew =>
      'दूसरे दिन, महीने का कोई और दिन, या आपकी चुनी तारीख़ें';

  @override
  String get payLaterMoreSubEdit => 'दूसरे दिन या आपकी चुनी तारीख़ें';

  @override
  String get payLaterMoreTitle => 'कुछ और';

  @override
  String get payLaterSectionSub =>
      'हर तारीख़ बताती है कि आज ख़रीदी चीज़ कब चुकानी है।';

  @override
  String get payLaterRhythmWhenAsked => 'माँगे जाने पर';

  @override
  String get payLaterRhythmEveryDay => 'हर दिन';

  @override
  String get payLaterRhythmEveryWeek => 'हर हफ़्ते';

  @override
  String payLaterRhythmEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'हर $count दिन',
    );
    return '$_temp0';
  }

  @override
  String payLaterRhythmMonthlyOn(String ordinal) {
    return 'हर महीने की $ordinal तारीख़';
  }

  @override
  String get payLaterRhythmManual => 'आपकी चुनी तारीख़ पर';

  @override
  String get payLaterUseThisDate => 'यह तारीख़ लें';

  @override
  String payLaterUseRhythm(String rhythm) {
    return '$rhythm लें';
  }

  @override
  String payLaterOverdueUpTo(String to, String since) {
    return '$to तक की ख़रीदारी $since से बाक़ी मानी जाएगी।';
  }

  @override
  String payLaterOverdueOn(String to, String since) {
    return '$to की ख़रीदारी $since से बाक़ी मानी जाएगी।';
  }

  @override
  String payLaterOverdueFromTo(String from, String to, String since) {
    return '$from से $to तक की ख़रीदारी $since से बाक़ी मानी जाएगी।';
  }

  @override
  String get payLaterOffsetOnTheDay => 'उसी दिन';

  @override
  String get payLaterOffsetDayBefore => 'एक दिन पहले';

  @override
  String get payLaterOffsetWeekBefore => 'एक हफ़्ता पहले';

  @override
  String payLaterOffsetDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन पहले',
    );
    return '$_temp0';
  }

  @override
  String get payLaterOffsetLabelOnTheDay => 'उसी दिन';

  @override
  String get payLaterOffsetLabelDayBefore => '1 दिन पहले';

  @override
  String get payLaterOffsetLabelWeekBefore => '1 हफ़्ता पहले';

  @override
  String payLaterOffsetLabelDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन पहले',
    );
    return '$_temp0';
  }

  @override
  String get payLaterDiscardTab => 'यह खाता छोड़ दें?';

  @override
  String get payLaterTabSaved => 'खाता सहेजा गया';

  @override
  String get payLaterTabAdded => 'खाता जुड़ गया';

  @override
  String get payLaterNoSettleDateSet => 'चुकता करने की तारीख़ तय नहीं';

  @override
  String payLaterNextWhen(String when) {
    return 'अगली: $when';
  }

  @override
  String payLaterAsNow(String text) {
    return '$text, अभी जैसा';
  }

  @override
  String get payLaterNoReminderWhenAsked =>
      'चुकता करने का कोई दिन नहीं, इसलिए याद दिलाने को कुछ नहीं।';

  @override
  String get payLaterPickDateForReminder =>
      'याद दिलाने के लिए «कुछ और» में चुकता करने की तारीख़ चुनें।';

  @override
  String get payLaterBeforeSettleDay => 'चुकता करने के दिन से पहले';

  @override
  String payLaterReminderSub(String day, String time, String offset) {
    return '$day, $time, $offset';
  }

  @override
  String get payLaterNoDefaultCategory => 'कोई तय श्रेणी नहीं';

  @override
  String payLaterNewPurchasesGoTo(String category) {
    return 'नई ख़रीदारी $category में जाती है';
  }

  @override
  String get payLaterNoContact => 'कोई संपर्क नहीं';

  @override
  String get payLaterContactSaved => 'संपर्क सहेजा गया';

  @override
  String get payLaterNoteSaved => 'नोट सहेजा गया';

  @override
  String get payLaterFixedPurchases => 'तय: इस खाते में ख़रीदारी है।';

  @override
  String get payLaterFixedPayments => 'तय: इस खाते में भुगतान है।';

  @override
  String get payLaterFixedBoth => 'तय: इस खाते में ख़रीदारी और भुगतान है।';

  @override
  String get payLaterNameError => '1 से 100 अक्षरों का नाम भरें।';

  @override
  String get payLaterCurrency => 'मुद्रा';

  @override
  String get payLaterCurrencyFixedOnce =>
      'खाते में ख़रीदारी या भुगतान होते ही तय हो जाती है।';

  @override
  String get payLaterTabName => 'खाते का नाम';

  @override
  String get payLaterTabNameHint =>
      'दफ़्तर की कैंटीन, मोहल्ले की दुकान, कोई दोस्त…';

  @override
  String get payLaterType => 'प्रकार';

  @override
  String get payLaterMoreFold => 'संपर्क, नोट और तय विकल्प';

  @override
  String get payLaterAddTab => 'खाता जोड़ें';

  @override
  String get payLaterNewPurchasesGoToLabel => 'नई ख़रीदारी यहाँ जाती है';

  @override
  String get payLaterNoDefaultCategoryLabel => 'कोई तय श्रेणी नहीं';

  @override
  String get payLaterContact => 'संपर्क';

  @override
  String get payLaterContactHint => 'फ़ोन, व्यक्ति या जगह';

  @override
  String get payLaterNote => 'नोट';

  @override
  String get payLaterReminderComes => 'याद कब दिलाएँ';

  @override
  String get payLaterKindEveryFewDays => 'हर कुछ दिन';

  @override
  String get payLaterKindMonthDay => 'हर महीने एक दिन';

  @override
  String get payLaterKindPickDates => 'मेरी चुनी तारीख़ें';

  @override
  String get payLaterKindOfRhythm => 'किस तरह का क्रम';

  @override
  String get payLaterUse => 'लें';

  @override
  String get payLaterDaysError => '1 से 365 के बीच दिनों की संख्या भरें।';

  @override
  String get payLaterEvery => 'हर';

  @override
  String get payLaterDaysSuffix => 'दिन';

  @override
  String get payLaterStarting => 'शुरुआत';

  @override
  String get payLaterMonthDayError => 'महीने का 1 से 31 के बीच कोई दिन चुनें।';

  @override
  String get payLaterDayOfMonth => 'महीने का दिन';

  @override
  String get payLaterSettleDate => 'चुकता करने की तारीख़';

  @override
  String get payLaterPickADate => 'तारीख़ चुनें';

  @override
  String get payLaterHintDays => '1 से 365 तक।';

  @override
  String get payLaterHintMonth =>
      '1 से 31 तक। छोटे महीनों में 29 से 31 तारीख़ महीने के आख़िरी दिन पड़ती है।';

  @override
  String get payLaterHintPick =>
      'कुछ नहीं दोहराता: हर बार चुकता करने की तारीख़ आप चुनते हैं।';

  @override
  String payLaterHintNext(String lead) {
    return '$lead अगली बार चुकता: ';
  }

  @override
  String payLaterHintThen(String day) {
    return ', फिर $day';
  }

  @override
  String payLaterHintJoins(String rhythm) {
    return '। यह सूची में “$rhythm” के रूप में चुना हुआ जुड़ जाएगा।';
  }

  @override
  String payLaterPreview(String name, String kind, String title, String sub) {
    return 'झलक: $name, $kind। $title, $sub';
  }

  @override
  String payLaterPreviewValue(
    String name,
    String kind,
    String title,
    String sub,
    String value,
  ) {
    return 'झलक: $name, $kind। $title, $sub, $value';
  }

  @override
  String get payLaterRemindMe => 'मुझे याद दिलाएँ';

  @override
  String get payLaterImpactCheckFailed =>
      'इस ख़रीदारी के भुगतान जाँचे नहीं जा सके। फिर से कोशिश करें।';

  @override
  String get payLaterImpactDeleteFailed =>
      'ख़र्च मिटाया नहीं जा सका। फिर से कोशिश करें।';

  @override
  String get payLaterImpactSaveFailed =>
      'आपके बदलाव सहेजे नहीं जा सके। फिर से कोशिश करें।';

  @override
  String get payLaterImpactDeleteTitle => 'यह ख़रीदारी मिटाएँ?';

  @override
  String get payLaterImpactSaveTitle => 'यह बदलाव सहेजें?';

  @override
  String payLaterImpactPaid(String amount) {
    return 'इस ख़रीदारी पर पहले से चुकाए गए $amount';
  }

  @override
  String payLaterImpactStays(String amount) {
    return '$amount चुकाए हुए ही रहेंगे';
  }

  @override
  String payLaterImpactKeepCredit(String paid, String stays, String amount) {
    return '$paid: $stays, और $amount खाते में आपके नाम बाक़ी रहेगा।';
  }

  @override
  String payLaterImpactKeepMove(
    String paid,
    String stays,
    String amount,
    String towards,
  ) {
    return '$paid: $stays, और $amount $towards में जाएँगे।';
  }

  @override
  String payLaterImpactKeepMoveCredit(
    String paid,
    String stays,
    String moved,
    String towards,
    String credit,
  ) {
    return '$paid: $stays, $moved $towards में जाएँगे, और $credit खाते में आपके नाम बाक़ी रहेगा।';
  }

  @override
  String payLaterImpactCreditOnly(String paid) {
    return '$paid खाते में आपके नाम बाक़ी रहेगा।';
  }

  @override
  String payLaterImpactMoveOnly(String paid, String towards) {
    return '$paid $towards में जाएँगे।';
  }

  @override
  String payLaterImpactMoveCredit(
    String paid,
    String moved,
    String towards,
    String credit,
  ) {
    return '$paid: $moved $towards में जाएँगे, और $credit खाते में आपके नाम बाक़ी रहेगा।';
  }

  @override
  String payLaterImpactNoUndo(String outcome) {
    return '$outcome इसे पहले जैसा नहीं किया जा सकता।';
  }

  @override
  String payLaterTargetsMore(String first, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$first और $count दूसरी ख़रीदारी',
    );
    return '$_temp0';
  }

  @override
  String payLaterYourDayPurchases(String day) {
    return '$day की आपकी ख़रीदारी';
  }

  @override
  String payLaterYourDayPurchase(String day) {
    return '$day की आपकी ख़रीदारी';
  }

  @override
  String payLaterYourNotePurchases(String note, String day) {
    return '$day की आपकी \"$note\" ख़रीदारी';
  }

  @override
  String payLaterNoteOn(String note, String day) {
    return '$day की \"$note\"';
  }

  @override
  String get payLaterTabsStillHere =>
      'आपके खाते अभी भी इसी डिवाइस पर हैं। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String get payLaterTabStillHere =>
      'यह अभी भी इसी डिवाइस पर है। थोड़ी देर में फिर से कोशिश करें।';

  @override
  String payLaterTabArchived(String tab) {
    return '$tab संग्रहित हुआ';
  }

  @override
  String get payLaterCouldntArchive =>
      'खाता संग्रहित नहीं हो सका। फिर से कोशिश करें।';

  @override
  String get payLaterTabDeleted => 'खाता मिटाया गया';

  @override
  String get payLaterCouldntDeleteTab =>
      'खाता मिटाया नहीं जा सका। फिर से कोशिश करें।';

  @override
  String get payLaterPaymentDeleted => 'भुगतान मिटाया गया';

  @override
  String get payLaterCouldntDeletePayment =>
      'भुगतान मिटाया नहीं जा सका। फिर से कोशिश करें।';

  @override
  String get payLaterCouldntSaveTab =>
      'खाता सहेजा नहीं जा सका। फिर से कोशिश करें।';

  @override
  String get payLaterCouldntOpenTabTitle => 'यह खाता नहीं खुल सका';

  @override
  String get payLaterChooseCurrency => 'मुद्रा चुनें।';

  @override
  String get payLaterSettleDateNotPast =>
      'चुकता करने की तारीख़ आज या उसके बाद की चुनें।';

  @override
  String get payLaterReminderRange => '0 से 7 दिन पहले तक की याद चुनें।';

  @override
  String get payLaterOtherCurrency => 'इस खाते की रक़में दूसरी मुद्रा में हैं।';

  @override
  String get payLaterCurrencyCantChange =>
      'इस खाते में पहले से ख़रीदारी या भुगतान है, इसलिए इसकी मुद्रा नहीं बदल सकती।';

  @override
  String get payLaterSettleBeforeArchive =>
      'संग्रहित करने से पहले यह खाता चुकता करें। इस पर अभी पैसे बकाया हैं या इसमें आपका पैसा बाक़ी है।';

  @override
  String get payLaterCantDeleteUsed =>
      'इस खाते में ख़रीदारी या भुगतान है, इसलिए इसे मिटाया नहीं जा सकता। इसकी जगह इसे संग्रहित करें।';

  @override
  String get payLaterChosenNotOnTab =>
      'चुनी गई कुछ ख़रीदारी इस खाते में नहीं है।';

  @override
  String get payLaterPaymentCantMove => 'भुगतान दूसरे खाते में नहीं जा सकता।';

  @override
  String get payLaterPaymentOtherTab => 'यह भुगतान किसी दूसरे खाते का है।';

  @override
  String get payLaterPaymentNotFound => 'भुगतान नहीं मिला';

  @override
  String get payLaterPaymentFutureDate =>
      'भुगतान की तारीख़ आज के बाद की नहीं हो सकती।';

  @override
  String get payLaterMoreThanOwed => 'यह इस खाते पर बकाया से ज़्यादा है।';

  @override
  String get payLaterTabArchivedPickAnother =>
      'यह खाता संग्रहित है। कोई दूसरा खाता चुनें।';

  @override
  String get payLaterBudgetNotFound => 'बजट नहीं मिला';

  @override
  String payLaterTabInOtherCurrency(String currency) {
    return 'यह खाता $currency में है। $currency वाला बजट चुनें।';
  }

  @override
  String get payLaterBillNotOnTab =>
      'बिल का भुगतान «बाद में चुकाएँ» खाते में नहीं जा सकता।';

  @override
  String get payLaterExpenseNotFound => 'ख़र्च नहीं मिला';

  @override
  String get payLaterReminderChannelName => 'बाद में चुकाएँ की याद';

  @override
  String get payLaterReminderChannelDescription =>
      'खाता चुकता करने के दिन से पहले की याद';

  @override
  String get payLaterReminderTitle => 'चुकता करने की याद';

  @override
  String payLaterReminderToday(String tab) {
    return '$tab: चुकता करने का दिन';
  }

  @override
  String payLaterReminderInDays(String tab, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$tab: $count दिन में चुकता करना है',
    );
    return '$_temp0';
  }

  @override
  String get loanNotFound => 'यह उधार अब यहाँ नहीं है।';

  @override
  String get loanEnterAmount => 'शून्य से ज़्यादा रक़म डालें।';

  @override
  String get loanNameError => '100 अक्षरों तक का नाम डालें।';

  @override
  String get loanDateInFuture => 'तारीख़ भविष्य की नहीं हो सकती।';

  @override
  String get loanDueBeforeStart =>
      'लौटाने की तारीख़ उधार से पहले की नहीं हो सकती।';

  @override
  String get loanNothingOwed => 'इस उधार पर कुछ बाक़ी नहीं है।';

  @override
  String loanTooMuch(String amount) {
    return 'सिर्फ़ $amount बाक़ी है।';
  }

  @override
  String loanBelowRepaid(String amount) {
    return '$amount पहले ही लौटाया या छोड़ा जा चुका है, इसलिए उधार इससे कम नहीं हो सकता।';
  }

  @override
  String loanRepaymentBeforeStart(String date) {
    return 'भुगतान उधार की तारीख़ $date से पहले का नहीं हो सकता।';
  }

  @override
  String loanStartAfterRepayment(String date) {
    return 'पहला भुगतान $date को हुआ था, इसलिए उधार उसके बाद का नहीं हो सकता।';
  }

  @override
  String get loanLockedByRepayments =>
      'कुछ लौटाए जाने के बाद यह नहीं बदल सकता।';

  @override
  String get loanCantDeleteRepaid =>
      'इस उधार पर भुगतान हुए हैं, इसलिए इसे मिटाया नहीं जा सकता। इसे रद्द करें।';

  @override
  String get loanIsCancelled => 'यह उधार रद्द है। पहले इसे वापस लाएँ।';

  @override
  String get loanBudgetGone => 'वह बजट अब यहाँ नहीं है।';

  @override
  String loanBudgetCurrency(String budget) {
    return '$budget दूसरी मुद्रा में है।';
  }

  @override
  String loanBudgetDates(String date, String budget, String range) {
    return '$date $budget से बाहर है, जो $range चलता है।';
  }

  @override
  String get loanSaveFailed => 'सेव नहीं हो सका। फिर से कोशिश करें।';

  @override
  String budgetLoanCurrencyLocked(int count, String currency) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'इस बजट में उधार के $count लेन-देन $currency में हैं, इसलिए इसकी मुद्रा नहीं बदल सकती।',
      one:
          'इस बजट में उधार का $count लेन-देन $currency में है, इसलिए इसकी मुद्रा नहीं बदल सकती।',
    );
    return '$_temp0';
  }

  @override
  String budgetDeleteLoansLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'दिए या लिए उधार की $count रक़में अपने उधार में बनी रहेंगी, पर किसी बजट से नहीं।',
      one:
          'दिए या लिए उधार की $count रक़म अपने उधार में बनी रहेगी, पर किसी बजट से नहीं।',
    );
    return '$_temp0';
  }

  @override
  String closeClosedLeft(String name, String amount) {
    return '$name $amount बचाकर बंद हुआ';
  }

  @override
  String closeClosedShort(String name, String amount) {
    return '$name $amount की कमी पर बंद हुआ';
  }

  @override
  String closeResultLeft(String amount) {
    return '$amount बचाकर बंद हुआ';
  }

  @override
  String closeResultShort(String amount) {
    return '$amount की कमी पर बंद हुआ';
  }

  @override
  String lineStopLoanPart(String title, String amount) {
    return '$title को $amount लौटाने हैं, अलग रखे';
  }

  @override
  String homeReasonLoansShort(String amount) {
    return 'उधार दिए और लौटाए पैसों के बाद इस बजट में $amount की कमी है।';
  }

  @override
  String homeAmountLeftBorrowed(String amount) {
    return 'उधार लिए पैसों समेत $amount बचे';
  }

  @override
  String homePartLoans(String amount) {
    return '$amount लौटाने के लिए';
  }

  @override
  String get homeLentAndBorrowed => 'दिया और लिया उधार';

  @override
  String get homeToPayBack => 'लौटाने हैं';

  @override
  String get homeOpenLoan => 'उधार खोलें';

  @override
  String get homeLoanSub =>
      'आपका लिया उधार। अलग रखा है, इसलिए आज की रक़म में इसका ध्यान रखा गया है';

  @override
  String homePayBackLine(String title, String date) {
    return '$title को लौटाएँ, $date';
  }

  @override
  String notifyLoansShort(String budget, String amount) {
    return 'उधार दिए और लौटाए पैसों के बाद $budget में $amount की कमी है। आज ख़र्च के लिए कुछ नहीं बचा।';
  }

  @override
  String notifyEndedLeft(String name, String amount) {
    return '$name $amount बचाकर ख़त्म हुआ';
  }

  @override
  String notifyEndedShort(String name, String amount) {
    return '$name $amount की कमी पर ख़त्म हुआ';
  }

  @override
  String planTrackLent(String label, String amount) {
    return '$label, उधार दिए $amount';
  }

  @override
  String budgetLeftAtClose(String amount) {
    return 'बंद होते समय $amount बचे';
  }

  @override
  String budgetShortAtClose(String amount) {
    return 'बंद होते समय $amount की कमी';
  }

  @override
  String budgetClosedTrackShort(
    String budget,
    String spent,
    String left,
    String name,
  ) {
    return '$budget में से: ख़र्च $spent, फिर $name बंद होते समय $left की कमी';
  }

  @override
  String budgetNewEndsEarlyShort(
    String name,
    String date,
    String left,
    String next,
  ) {
    return '$name $date को $left की कमी पर ख़त्म होगा। आज आप जो भी जोड़ेंगे, वह $next में जाएगा।';
  }

  @override
  String reportHandOverShort(
    String amount,
    String date,
    String today,
    String active,
    String ended,
    String result,
  ) {
    return '$date तक $amount। आज का सुरक्षित ख़र्च $today है, जो सिर्फ़ $active से निकाला गया है; $ended की $result की कमी नहीं घटाई गई।';
  }

  @override
  String reportHandOverToStartShort(
    String amount,
    String date,
    String daily,
    String ended,
    String result,
  ) {
    return '$date तक $amount, तब से रोज़ $daily। $ended की $result की कमी नहीं घटाई गई।';
  }

  @override
  String get budgetRowShort => 'कम';

  @override
  String budgetRowShortSpoken(String amount) {
    return '$amount कम';
  }

  @override
  String settingsDataLoans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count उधार',
    );
    return '$_temp0';
  }

  @override
  String get settingsKindLoans => 'उधार';

  @override
  String settingsImportLoansKept(String names) {
    return '$names वैसा ही रखा गया: फ़ाइल की चुकौतियाँ जोड़ने पर दी गई रक़म से ज़्यादा चुकाया दिखता।';
  }

  @override
  String get loansTab => 'उधार';

  @override
  String get loansOwedToYou => 'आपको मिलना है';

  @override
  String get loansYouOwe => 'आपको चुकाना है';

  @override
  String loansOfLent(String amount) {
    return '$amount दिए में से';
  }

  @override
  String loansOfBorrowed(String amount) {
    return '$amount लिए में से';
  }

  @override
  String loansOverdueAmount(String amount) {
    return '$amount देर हो चुकी';
  }

  @override
  String loansNext(String day) {
    return 'अगला $day';
  }

  @override
  String get loansNextToday => 'अगला आज';

  @override
  String get loansNothingSoon => 'जल्द कुछ देय नहीं';

  @override
  String get loansWhichSide => 'दिया या लिया हुआ पैसा';

  @override
  String get loansMoneyLent => 'दिया हुआ पैसा';

  @override
  String get loansMoneyBorrowed => 'लिया हुआ पैसा';

  @override
  String get loansLend => 'उधार दें';

  @override
  String get loansBorrow => 'उधार लें';

  @override
  String loansAnd(String first, String second) {
    return '$first और $second';
  }

  @override
  String get loansFilterShow => 'दिखाएँ';

  @override
  String get loansFilterAll => 'सभी';

  @override
  String get loansFilterActive => 'चालू';

  @override
  String get loansFilterOverdue => 'देर हो चुकी';

  @override
  String get loansFilterSettled => 'चुकता';

  @override
  String loansFilterSpoken(int count, String filter) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$filter, $count उधार',
    );
    return '$_temp0';
  }

  @override
  String loanLeft(String amount) {
    return '$amount बाक़ी';
  }

  @override
  String loanRepaidAmount(String amount) {
    return '$amount चुकाए';
  }

  @override
  String loanLetGoAmount(String amount) {
    return '$amount छोड़े';
  }

  @override
  String get loanNotCounted => 'गिना नहीं जाता';

  @override
  String loanDaysLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन की देरी',
    );
    return '$_temp0';
  }

  @override
  String loanLateDue(String late, String day) {
    return '$late, $day तक देना था';
  }

  @override
  String loanDueInDays(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$day तक, $count दिन में',
    );
    return '$_temp0';
  }

  @override
  String loanDue(String day) {
    return '$day तक';
  }

  @override
  String get loanDueToday => 'आज तक';

  @override
  String loanAlsoSetAside(String due) {
    return '$due · अलग रखा';
  }

  @override
  String get loanNoDueDate => 'कोई तय तारीख़ नहीं';

  @override
  String loanSettledOn(String day) {
    return '$day को चुकता';
  }

  @override
  String loanCancelledOn(String day) {
    return '$day को रद्द';
  }

  @override
  String loanOfRepaid(String repaid, String original) {
    return '$original में से $repaid चुकाए';
  }

  @override
  String get loanRecordRepayment => 'चुकौती दर्ज करें';

  @override
  String loanRecordRepaymentFor(String name) {
    return 'चुकौती दर्ज करें, $name';
  }

  @override
  String loansTodayStop(String day) {
    return 'आज, $day';
  }

  @override
  String get loansFinished => 'पूरे हुए';

  @override
  String get loansNoneOverdue => 'किसी में देरी नहीं है।';

  @override
  String get loansNoneSettled => 'अभी कुछ चुकता नहीं हुआ।';

  @override
  String get loansNoneOwesYou => 'किसी पर आपका कुछ बाक़ी नहीं।';

  @override
  String get loansNoneYouOwe => 'आप पर कुछ बाक़ी नहीं।';

  @override
  String get loansNoneLent => 'आपने कुछ उधार नहीं दिया।';

  @override
  String get loansNoneBorrowed => 'आपने कुछ उधार नहीं लिया।';

  @override
  String get loansSearch => 'नाम से उधार खोजें';

  @override
  String get loansSearchHint => 'नाम से खोजें';

  @override
  String loansNoOne(String query) {
    return '“$query” नाम का कोई नहीं।';
  }

  @override
  String loansNoOneHere(String query) {
    return 'यहाँ “$query” नाम का कोई नहीं।';
  }

  @override
  String get loansClearSearch => 'खोज मिटाएँ';

  @override
  String get loansEmptyTitle => 'अभी न कुछ दिया, न लिया';

  @override
  String get loansEmptyBody =>
      'अपने और किसी और के बीच के पैसे का हिसाब रखें। यह न ख़र्च गिना जाता है, न आमदनी, पर आपके बजट में बची रक़म बदलता है।';

  @override
  String get loansILentMoney => 'मैंने पैसे उधार दिए';

  @override
  String get loansIBorrowedMoney => 'मैंने पैसे उधार लिए';

  @override
  String get loansErrorTitle => 'आपके उधार नहीं खुले';

  @override
  String get loansErrorBody =>
      'कुछ खोया नहीं है: वे इसी फ़ोन में सहेजे हैं। आपके बजट की रक़में अब भी उन्हें गिनती हैं।';

  @override
  String get loansLoading => 'आपके उधार लोड हो रहे हैं';

  @override
  String get loanStillToComeBack => 'मिलना बाक़ी';

  @override
  String get loanStillToPayBack => 'चुकाना बाक़ी';

  @override
  String get loanRepaidWord => 'चुकाए गए';

  @override
  String get loanLetGoWord => 'छोड़े गए';

  @override
  String get loanLentCancelled => 'दिए, फिर रद्द';

  @override
  String get loanBorrowedCancelled => 'लिए, फिर रद्द';

  @override
  String get loanGiveMoreTime => 'और समय दें';

  @override
  String get loanChangeDate => 'तारीख़ बदलें';

  @override
  String get loanNewDueDate => 'नई तारीख़';

  @override
  String get loanLeftOut => 'किसी जोड़ में नहीं';

  @override
  String get loanYouLent => 'आपने दिए';

  @override
  String get loanYouBorrowed => 'आपने लिए';

  @override
  String loanDayFrom(String day, String budget) {
    return '$day, $budget से';
  }

  @override
  String loanDayInto(String day, String budget) {
    return '$day, $budget में';
  }

  @override
  String loanDayNoBudget(String day) {
    return '$day, कोई बजट नहीं';
  }

  @override
  String loanTheyRepaid(String name) {
    return '$name ने चुकाए';
  }

  @override
  String get loanYouRepaid => 'आपने चुकाए';

  @override
  String get loanNothingLeft => 'कुछ बाक़ी नहीं';

  @override
  String get loanEarlier => 'पहले की चुकौतियाँ';

  @override
  String loanSpan(String first, String last) {
    return '$first से $last';
  }

  @override
  String get loanLetGo => 'छोड़ा गया';

  @override
  String loanNoMoneyMoved(String day) {
    return '$day, कोई पैसा नहीं चला';
  }

  @override
  String loanDueBack(String day) {
    return '$day तक मिलना है';
  }

  @override
  String loanPayBackBy(String day) {
    return '$day तक चुकाना है';
  }

  @override
  String loanWasDue(String day) {
    return '$day तक देना था';
  }

  @override
  String loanInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन में',
    );
    return '$_temp0';
  }

  @override
  String get loanThatsToday => 'आज ही';

  @override
  String get loanWheneverSuits => 'जब सुविधा हो, तब';

  @override
  String get loanWhenAsked => 'माँगने पर चुकाएँ';

  @override
  String loanSetAsideIn(String amount, String budget) {
    return '$amount, $budget में अलग रखे';
  }

  @override
  String loanRepaymentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count चुकौती',
    );
    return '$_temp0';
  }

  @override
  String loanDaysAfterLent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'देने के $count दिन बाद',
    );
    return '$_temp0';
  }

  @override
  String loanDaysAfterBorrowed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'लेने के $count दिन बाद',
    );
    return '$_temp0';
  }

  @override
  String get loanSameDay => 'उसी दिन';

  @override
  String loanRecordLeft(String amount) {
    return 'चुकौती दर्ज करें, $amount बाक़ी';
  }

  @override
  String loanReminderAt(String day, String time) {
    return '$day, $time';
  }

  @override
  String get loanReminderOff => 'बंद';

  @override
  String loanLastReminder(String day) {
    return 'आख़िरी $day को भेजा';
  }

  @override
  String get loanContact => 'संपर्क';

  @override
  String get loanCopied => 'कॉपी हुआ';

  @override
  String loanAlsoOwesYou(String name, String amount) {
    return '$name पर $amount और बाक़ी';
  }

  @override
  String loanYouAlsoOwe(String name, String amount) {
    return '$name को $amount और चुकाने हैं';
  }

  @override
  String get loanEdit => 'उधार बदलें';

  @override
  String get loanMarkSettled => 'चुकता करें';

  @override
  String get loanCancel => 'उधार रद्द करें';

  @override
  String get loanCancelHint => 'गिनती बंद, पूरा ब्योरा रहेगा';

  @override
  String get loanDelete => 'उधार मिटाएँ';

  @override
  String get loanDeleteHint => 'ग़लती से जुड़ा? यह हटा देगा';

  @override
  String get loanBringBack => 'वापस लाएँ';

  @override
  String get loanBringBackHint => 'यह फिर आपके बजट में गिना जाएगा';

  @override
  String get loanMore => 'इस उधार के और विकल्प';

  @override
  String get loanBackToLoans => 'उधार पर लौटें';

  @override
  String get loanGoneTitle => 'उधार नहीं मिला';

  @override
  String get loanGoneBody => 'शायद इसे मिटा दिया गया है।';

  @override
  String get loanTodaysAmount => 'आज की रक़म';

  @override
  String loanTodaysAmountIn(String budget) {
    return '$budget में आज की रक़म';
  }

  @override
  String get loanNoChange => 'कोई बदलाव नहीं';

  @override
  String loanBecomes(String label, String before, String after) {
    return '$label: $before से $after';
  }

  @override
  String loanStays(String label, String amount) {
    return '$label: $amount ही रहेगी';
  }

  @override
  String loanWillBeShort(String budget, String amount) {
    return '$budget में $amount कम पड़ेंगे।';
  }

  @override
  String get loanCanStillSave => 'आप फिर भी सहेज सकते हैं।';

  @override
  String get loanCancelTitle => 'यह उधार रद्द करें?';

  @override
  String get loanCancelBody =>
      'यह पूरे ब्योरे के साथ सूची में रहेगा, पर इसका कुछ भी गिना नहीं जाएगा। आप इसे वापस ला सकते हैं।';

  @override
  String get loanKeepIt => 'रहने दें';

  @override
  String get loanEndedRecord => 'इसका ब्योरा बदलेगा। यह बजट ख़त्म हो चुका है';

  @override
  String get loanCountAgainTitle => 'इसे फिर से गिनें?';

  @override
  String loanOwesAgain(String name, String amount) {
    return '$name पर $amount फिर बाक़ी होंगे।';
  }

  @override
  String loanYouOweAgain(String name, String amount) {
    return '$name को $amount फिर चुकाने होंगे।';
  }

  @override
  String get loanLeaveIt => 'ऐसे ही रहने दें';

  @override
  String get loanCountAgain => 'फिर से गिनें';

  @override
  String get loanNew => 'नया उधार';

  @override
  String get loanILent => 'मैंने दिए';

  @override
  String get loanIBorrowed => 'मैंने लिए';

  @override
  String get loanWhichWay => 'पैसा किधर गया';

  @override
  String get loanYouLentThis => 'यह आपने दिया';

  @override
  String get loanYouBorrowedThis => 'यह आपने लिया';

  @override
  String get loanFixed => 'तय है, क्योंकि इसका कुछ हिस्सा चुकता है';

  @override
  String get loanCashOnly =>
      'सिर्फ़ नक़द। बाद में चुकाने वाली ख़रीद “बाद में चुकाएँ” में जाती है।';

  @override
  String loanFromBudget(String budget) {
    return '$budget से';
  }

  @override
  String loanIntoBudget(String budget) {
    return '$budget में';
  }

  @override
  String get loanNoBudget => 'कोई बजट नहीं';

  @override
  String get loanOn => 'तारीख़';

  @override
  String get loanLentTo => 'किसे दिए';

  @override
  String get loanBorrowedFrom => 'किससे लिए';

  @override
  String get loanPeople => 'पहले इस्तेमाल किए नाम';

  @override
  String loanEffectLeaves(String budget) {
    return 'यह $budget से निकलेगा, पर ख़र्च नहीं है।';
  }

  @override
  String loanEffectAdds(String budget) {
    return 'यह $budget में जुड़ेगा, पर आमदनी नहीं है।';
  }

  @override
  String get loanEffectNone =>
      'कोई बजट नहीं बदलेगा। उधार यहाँ फिर भी दर्ज रहेगा।';

  @override
  String loanEffectEnded(String budget) {
    return '$budget ख़त्म हो चुका है। सिर्फ़ उसका ब्योरा बदलेगा; आज की रक़म वैसी ही रहेगी।';
  }

  @override
  String get loanEffectNoChange => 'कोई बजट नहीं बदलेगा।';

  @override
  String get loanInAWeek => 'एक हफ़्ते में';

  @override
  String get loanInAMonth => 'एक महीने में';

  @override
  String loanEndOf(String budget) {
    return '$budget के अंत तक';
  }

  @override
  String get loanDueDate => 'चुकाने की तारीख़';

  @override
  String get loanSetItAside => 'चुकाने के लिए अलग रखें';

  @override
  String loanSetItAsideSub(String budget, String day) {
    return '$day तक $budget में अलग रहेगा, बिल की तरह';
  }

  @override
  String get loanMoreTitle => 'रिमाइंडर, संपर्क और नोट';

  @override
  String loanReminderOn(String day) {
    return 'रिमाइंडर $day';
  }

  @override
  String get loanRemindSub =>
      'तारीख़ से पहले, उसी दिन, और देर होने पर एक बार और';

  @override
  String get loanRemindNeedsDate => 'रिमाइंडर के लिए तारीख़ जोड़ें।';

  @override
  String get loanContactLabel => 'फ़ोन या ईमेल (वैकल्पिक)';

  @override
  String get loanNoteLabel => 'नोट (वैकल्पिक)';

  @override
  String get loanSaveLent => 'दिए हुए के रूप में सहेजें';

  @override
  String get loanSaveBorrowed => 'लिए हुए के रूप में सहेजें';

  @override
  String loanSaveLentAmount(String amount) {
    return '$amount दिए हुए के रूप में सहेजें';
  }

  @override
  String loanSaveBorrowedAmount(String amount) {
    return '$amount लिए हुए के रूप में सहेजें';
  }

  @override
  String get loanSaveChanges => 'बदलाव सहेजें';

  @override
  String get loanAddName => 'नाम जोड़ें।';

  @override
  String get loanAddAmount => 'रक़म जोड़ें।';

  @override
  String loanMinSettled(String amount) {
    return 'इसमें से $amount पहले ही चुकता है, इसलिए इससे कम नहीं हो सकता।';
  }

  @override
  String get loanDiscardNew => 'यह उधार छोड़ दें?';

  @override
  String get loanFormFailed => 'यह नहीं खुला';

  @override
  String get loanFormFailedBody => 'कुछ खोया नहीं है। फिर कोशिश करें।';

  @override
  String loanNameRepays(String name) {
    return '$name की चुकौती';
  }

  @override
  String loanRepayName(String name) {
    return '$name को चुकाएँ';
  }

  @override
  String get loanEditRepayment => 'चुकौती बदलें';

  @override
  String loanNameOwes(String name) {
    return '$name पर बाक़ी';
  }

  @override
  String get loanStillOwed => 'अब भी बाक़ी';

  @override
  String get loanLetRestGo => 'बाक़ी छोड़ दें';

  @override
  String loanTooMuchThey(String amount, String name) {
    return 'यह $name पर बाक़ी रक़म से $amount ज़्यादा है।';
  }

  @override
  String loanTooMuchYou(String amount, String name) {
    return 'यह $name को चुकानी रक़म से $amount ज़्यादा है।';
  }

  @override
  String loanUse(String amount) {
    return '$amount रखें';
  }

  @override
  String loanOnlyOwed(String amount) {
    return 'सिर्फ़ $amount बाक़ी थे।';
  }

  @override
  String get loanWhyOwnMoney => 'आमदनी नहीं: यह आपका ही पैसा लौट रहा है।';

  @override
  String loanWhyFromSetAside(String budget) {
    return '$budget में अलग रखे पैसों से। यह ख़र्च नहीं है।';
  }

  @override
  String loanWhyOtherPays(String budget, String holder) {
    return '$budget से चुकाया, इसलिए $holder अब इसे अलग नहीं रखेगा।';
  }

  @override
  String get loanWhyGivingBack => 'ख़र्च नहीं: आप लिया हुआ पैसा लौटा रहे हैं।';

  @override
  String loanWhyNoBudgetHeld(String holder) {
    return 'इसे कोई बजट नहीं चुकाता। $holder अब इसे अलग नहीं रखेगा।';
  }

  @override
  String loanWhyEnded(String budget) {
    return '$budget ख़त्म हो चुका है, इसलिए आज की रक़म वैसी ही रहेगी।';
  }

  @override
  String loanWhyEndedHeld(String budget, String holder) {
    return '$budget ख़त्म हो चुका है, इसलिए सिर्फ़ उसका ब्योरा बदलेगा। $holder अब इसे अलग नहीं रखेगा।';
  }

  @override
  String get loanWhyNoMoney => 'कोई पैसा नहीं चलेगा। ब्योरा बना रहेगा।';

  @override
  String loanWhyNoMoneyHeld(String holder, String amount) {
    return 'कोई पैसा नहीं चलेगा। $holder अब $amount अलग नहीं रखेगा।';
  }

  @override
  String loanRecordAmount(String amount) {
    return '$amount दर्ज करें';
  }

  @override
  String loanRecordAndLetGo(String amount, String rest) {
    return '$amount दर्ज करें, $rest छोड़ें';
  }

  @override
  String loanLetAmountGo(String amount) {
    return '$amount छोड़ें';
  }

  @override
  String get loanRemoveRepayment => 'यह चुकौती हटाएँ';

  @override
  String get loanPaidOnHelp => 'चुकाने की तारीख़';

  @override
  String get loanDiscardRepayment => 'यह चुकौती छोड़ दें?';

  @override
  String get loanSettleTitle => 'यह उधार चुकता करें';

  @override
  String get loanWhatHappened => 'क्या हुआ';

  @override
  String loanTheyRepaidRest(String name) {
    return '$name ने बाक़ी चुका दिए';
  }

  @override
  String get loanIRepaidRest => 'मैंने बाक़ी चुका दिए';

  @override
  String get loanRecordedAsRepayment => 'यह चुकौती के रूप में दर्ज होगा';

  @override
  String get loanILetGo => 'बाक़ी मैंने छोड़ दिए';

  @override
  String loanTheyLetGo(String name) {
    return '$name ने बाक़ी छोड़ दिए';
  }

  @override
  String get loanSettledNoMoney => 'बिना पैसे चले चुकता';

  @override
  String get loanWhichBudgetLeave => 'यह किस बजट से गया?';

  @override
  String get loanWhichBudgetInto => 'यह किस बजट में आया?';

  @override
  String loanADayFor(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन तक रोज़ $amount',
    );
    return '$_temp0';
  }

  @override
  String get loanBudgetEnded => 'यह बजट ख़त्म हो चुका है';

  @override
  String get loanMoneyElsewhere => 'पैसा कहीं और का है। कुछ नहीं बदलेगा।';

  @override
  String loanRecorded(String amount, String left) {
    return '$amount दर्ज हुए। $left बाक़ी।';
  }

  @override
  String loanRepaidFullThey(String name) {
    return '$name ने यह उधार पूरा चुका दिया।';
  }

  @override
  String get loanRepaidFullYou => 'आपने यह उधार पूरा चुका दिया।';

  @override
  String loanSettledLetGo(String amount) {
    return 'चुकता। $amount छोड़े गए।';
  }

  @override
  String loanSettledBoth(String amount, String rest) {
    return 'चुकता। $amount चुकाए, $rest छोड़े गए।';
  }

  @override
  String get loanRepaymentChanged => 'चुकौती बदली गई।';

  @override
  String get loanRepaymentRemoved => 'चुकौती हटाई गई।';

  @override
  String get loanCancelledNotice => 'उधार रद्द हुआ। ब्योरा सहेजा है।';

  @override
  String get loanCountingAgain => 'फिर से गिना जा रहा है।';

  @override
  String get loanDeleted => 'उधार मिटाया गया।';

  @override
  String loanLentNotice(String amount, String name) {
    return '$name को $amount दिए।';
  }

  @override
  String loanBorrowedNotice(String amount, String name) {
    return '$name से $amount लिए।';
  }

  @override
  String get loanChangesSaved => 'बदलाव सहेजे गए।';

  @override
  String loanNowDue(String day) {
    return 'अब $day तक।';
  }

  @override
  String loanTailToday(String amount) {
    return 'आज की रक़म $amount है।';
  }

  @override
  String loanTailBudget(String budget, String amount) {
    return '$budget: रोज़ $amount।';
  }

  @override
  String loanTailShort(String budget, String amount) {
    return '$budget में $amount कम हैं।';
  }

  @override
  String loanPayoffMore(String amount, String day) {
    return '$day तक रोज़ $amount ज़्यादा';
  }

  @override
  String loanPayoffLess(String amount, String day) {
    return '$day तक रोज़ $amount कम';
  }

  @override
  String loanPayoffMoreIn(String amount, String budget, String day) {
    return '$budget में $day तक रोज़ $amount ज़्यादा';
  }

  @override
  String loanPayoffLessIn(String amount, String budget, String day) {
    return '$budget में $day तक रोज़ $amount कम';
  }

  @override
  String get loanReminderChannelName => 'उधार के रिमाइंडर';

  @override
  String get loanReminderChannelDescription =>
      'जब दिए या लिए पैसों की तारीख़ आए';

  @override
  String loanRemindBackTomorrow(String name) {
    return 'कल मिलना है: $name';
  }

  @override
  String loanRemindBackToday(String name) {
    return 'आज मिलना है: $name';
  }

  @override
  String loanRemindPayTomorrow(String name) {
    return 'कल चुकाना है: $name';
  }

  @override
  String loanRemindPayToday(String name) {
    return 'आज चुकाना है: $name';
  }

  @override
  String loanRemindLate(String name) {
    return 'एक दिन की देरी: $name';
  }

  @override
  String get loanRemindBodyLent => 'चुका दिया? दर्ज करें। या और समय दें।';

  @override
  String get loanRemindBodyBorrowed => 'चुका दिया? Monivo में दर्ज करें।';

  @override
  String homeLessSetAside(int count, String total, String amount, String end) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$total में से बिल और लौटाने के $amount घटाकर, $count दिनों में, आज से $end तक।',
      one:
          '$total में से बिल और लौटाने के $amount घटाकर, $count दिन में, आज से $end तक।',
    );
    return '$_temp0';
  }

  @override
  String planTrackPayBack(String label, String amount) {
    return '$label, लौटाने हैं $amount';
  }

  @override
  String get loanOpenPayLater => '“बाद में चुकाएँ” खोलें';

  @override
  String loanOwesInAll(String name, String amount) {
    return '$name पर आपके कुल $amount हैं';
  }

  @override
  String loanYouOweInAll(String name, String amount) {
    return 'आपको $name को कुल $amount चुकाने हैं';
  }

  @override
  String loanWhyMoved(String wanted, String budget) {
    return '$wanted में यह तारीख़ नहीं आती, इसलिए $budget इस्तेमाल होगा।';
  }

  @override
  String budgetFormOutsideLoans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'दिए या लिए उधार की $count रक़में इन तारीख़ों से बाहर हैं, इसलिए यहाँ नहीं गिनी जाएँगी',
      one:
          'दिए या लिए उधार की $count रक़म इन तारीख़ों से बाहर है, इसलिए यहाँ नहीं गिनी जाएगी',
    );
    return '$_temp0';
  }

  @override
  String budgetDeleteAsideLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'यह आपके $count उधारों के लिए पैसे अलग रखना बंद कर देगा।',
      one: 'यह आपके $count उधार के लिए पैसे अलग रखना बंद कर देगा।',
    );
    return '$_temp0';
  }
}
