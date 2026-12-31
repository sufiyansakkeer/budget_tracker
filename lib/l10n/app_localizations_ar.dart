// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get commonTryAgain => 'حاول مرة أخرى';

  @override
  String get commonClose => 'إغلاق';

  @override
  String get commonUndo => 'تراجع';

  @override
  String get commonToday => 'اليوم';

  @override
  String get commonKeepEditing => 'متابعة التعديل';

  @override
  String get commonListSeparator => '، ';

  @override
  String get homeRowsLabel => 'مصاريف اليوم، بترتيب المنصة';

  @override
  String get homeNothingYet => 'لم يُصرف شيء اليوم بعد.';

  @override
  String get homeInAll => 'في المجموع';

  @override
  String homeRowSemantics(String title, String time, String amount) {
    return '‎$title، ‎$time، ‎$amount. فتح';
  }

  @override
  String homeEarlierTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف سابق اليوم',
      many: '$count مصروفًا سابقًا اليوم',
      few: '$count مصروفات سابقة اليوم',
      two: 'مصروفان سابقان اليوم',
      one: 'مصروف واحد سابق اليوم',
    );
    return '$_temp0';
  }

  @override
  String homeEarlierFrom(String time) {
    return 'منذ ‎$time';
  }

  @override
  String homeEarlierSemantics(int count, String sum) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف سابق اليوم، ‎$sum في المجموع. افتح القائمة',
      many: '$count مصروفًا سابقًا اليوم، ‎$sum في المجموع. افتح القائمة',
      few: '$count مصروفات سابقة اليوم، ‎$sum في المجموع. افتح القائمة',
      two: 'مصروفان سابقان اليوم، ‎$sum في المجموع. افتح القائمة',
      one: 'مصروف واحد سابق اليوم، ‎$sum في المجموع. افتح القائمة',
    );
    return '$_temp0';
  }

  @override
  String homeEarlierSheetTitle(int count, String sum) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف سابق اليوم، ‎$sum في المجموع',
      many: '$count مصروفًا سابقًا اليوم، ‎$sum في المجموع',
      few: '$count مصروفات سابقة اليوم، ‎$sum في المجموع',
      two: 'مصروفان سابقان اليوم، ‎$sum في المجموع',
      one: 'مصروف واحد سابق اليوم، ‎$sum في المجموع',
    );
    return '$_temp0';
  }

  @override
  String get homeNoticeText => 'تعذّر تحميل الفواتير.';

  @override
  String get homeBillsMissingHere =>
      'تعذّر تحميل الفواتير، لذا تظهر حسابات الدفع لاحقًا فقط.';

  @override
  String get homeNotLinkedTitle => 'فواتير غير مربوطة';

  @override
  String get homeNoticeAlert =>
      'تعذّر تحميل الفواتير، لذا لم تُحتسب. قد يكون مبلغ اليوم أعلى مما ينبغي.';

  @override
  String get homeHowWorkedOut => 'كيف يُحسب';

  @override
  String get homeUnavailable => 'غير متاح';

  @override
  String get homeSameAsYesterday => 'مثل أمس.';

  @override
  String homeUpFromYesterday(String amount) {
    return 'أعلى من أمس بـ ‎$amount.';
  }

  @override
  String homeDownFromYesterday(String amount) {
    return 'أقل من أمس بـ ‎$amount.';
  }

  @override
  String homeClosedUnder(String day, String amount) {
    return 'أُغلق ‎$day بـ ‎$amount دون الحد.';
  }

  @override
  String homeClosedOver(String day, String amount) {
    return 'أُغلق ‎$day بـ ‎$amount فوق الحد.';
  }

  @override
  String get homeComingUpTitle => 'القادم';

  @override
  String get homeSetAside => 'مُجنَّب';

  @override
  String get homeSettleUpWord => 'تسوية';

  @override
  String get homeOwed => 'مستحق';

  @override
  String get homeAnyTime => 'ادفع لاحقًا، في أي وقت';

  @override
  String get homeTabOverdueSub =>
      'فات موعد التسوية. محسوب مسبقًا: خرجت المشتريات من ميزانيتك عند شرائها';

  @override
  String get homeNotSetAside => 'غير مُجنَّب';

  @override
  String get homeOverdue => 'متأخر';

  @override
  String get homeDueToday => 'مستحق اليوم';

  @override
  String get homeOpenBill => 'فتح الفاتورة';

  @override
  String get homeOpenTab => 'فتح الحساب';

  @override
  String get homeOverdueSub =>
      'متأخر. لا يزال مُجنَّبًا، لذا مبلغ اليوم يأخذه في الحسبان';

  @override
  String get homeDueTodaySub =>
      'مستحق اليوم. مُجنَّب، لذا مبلغ اليوم يأخذه في الحسبان';

  @override
  String homeComingUpCount(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حتى ‎$date',
    );
    return '$_temp0';
  }

  @override
  String homeNothingDue(String date) {
    return 'لا شيء مستحق حتى ‎$date.';
  }

  @override
  String homeSpentAmount(String amount) {
    return 'صُرف ‎$amount';
  }

  @override
  String get homeSpentTodayTitle => 'المصروف اليوم';

  @override
  String get homeNothingYetShort => 'لا شيء بعد';

  @override
  String homeInDays(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$date، بعد $count يوم',
      many: '‎$date، بعد $count يومًا',
      few: '‎$date، بعد $count أيام',
      two: '‎$date، بعد يومين',
      one: '‎$date، بعد يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String homeTomorrowOn(String date) {
    return '‎$date، غدًا';
  }

  @override
  String homeDaysAgo(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$date، قبل $count يوم',
      many: '‎$date، قبل $count يومًا',
      few: '‎$date، قبل $count أيام',
      two: '‎$date، قبل يومين',
      one: '‎$date، قبل يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String homeOpenDetails(String state) {
    return '‎$state. فتح التفاصيل';
  }

  @override
  String get homeRecordAgainTitle => 'سجّل مرة أخرى';

  @override
  String homeRecordAgainFailed(String title) {
    return 'تعذّر تسجيل ‎$title. حاول مرة أخرى.';
  }

  @override
  String homeRecordedSpoken(int count) {
    return 'سُجّل. $count اليوم';
  }

  @override
  String homeRecordedToday(int count) {
    return '$count اليوم';
  }

  @override
  String homeRecordAgainSemantics(String title, String amount) {
    return 'سجّل ‎$title، ‎$amount، الآن';
  }

  @override
  String homeRecordAgainSemanticsTab(String title, String amount, String tab) {
    return 'سجّل ‎$title، ‎$amount، على حساب ‎$tab، الآن';
  }

  @override
  String homeAlreadyRecorded(int count) {
    return 'سُجّل $count اليوم من قبل';
  }

  @override
  String get homeTomorrowAbout => 'غدًا وكل يوم بعده، نحو';

  @override
  String get homeTomorrowIfNothingMore => 'إذا لم يُصرف شيء آخر اليوم';

  @override
  String homeTomorrowWithMore(String step) {
    return 'مع ‎$step إضافية اليوم';
  }

  @override
  String homeBudgetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ميزانية',
      many: '$count ميزانية',
      few: '$count ميزانيات',
      two: 'ميزانيتان',
      one: 'ميزانية واحدة',
    );
    return '$_temp0';
  }

  @override
  String homeTitleBarSemantics(String name) {
    return 'ميزانية ‎$name. تبديل الميزانية';
  }

  @override
  String homeTitleBarSemanticsMany(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ميزانية ‎$name، واحدة من $count. تبديل الميزانية',
    );
    return '$_temp0';
  }

  @override
  String homeMoreBy(int count, String date, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count أخرى حتى ‎$date: ‎$names',
    );
    return '$_temp0';
  }

  @override
  String get homeEditExpense => 'تعديل المصروف';

  @override
  String get homePaidNow => 'دُفع الآن';

  @override
  String get homePaidNowSub => 'جزء من مصروف اليوم';

  @override
  String get homeOnTabSub => 'محسوب مسبقًا: خرج من اليوم عند شرائه';

  @override
  String get homeBillSub =>
      'فاتورة قادمة. مُجنَّبة، لذا مبلغ اليوم يأخذها في الحسبان';

  @override
  String get homeTabSub =>
      'محسوب مسبقًا: خرجت المشتريات من ميزانيتك عند شرائها';

  @override
  String get homeNotLinkedSub =>
      'غير مربوطة بميزانية، لذا ليست مُجنَّبة. دفعها سيُخصم مما تصرفه في ذلك اليوم';

  @override
  String get homeLinkBills => 'ربط الفواتير';

  @override
  String homeLinkBill(String bill, String budget) {
    return 'اربط ‎$bill بـ ‎$budget';
  }

  @override
  String homeLinkEffectStays(String amount) {
    return 'الربط يجنّبها. يبقى مبلغ اليوم ‎$amount.';
  }

  @override
  String homeLinkEffectMoves(String before, String after) {
    return 'الربط يجنّبها. يتغير مبلغ اليوم من ‎$before إلى ‎$after.';
  }

  @override
  String homeLinkEffectSpoken(String before, String after) {
    return 'الربط يجنّبها. يتغير مبلغ اليوم من ‎$before إلى ‎$after.';
  }

  @override
  String homeBillLinked(String bill, String amount, String budget) {
    return 'رُبطت ‎$bill ‎$amount بـ ‎$budget';
  }

  @override
  String homeBillUnlinked(String bill) {
    return 'أُلغي ربط ‎$bill';
  }

  @override
  String get homeLinkFailed => 'تعذّر ربط الفاتورة. حاول مرة أخرى.';

  @override
  String homeExpenseWhen(String time) {
    return 'اليوم، ‎$time';
  }

  @override
  String homeOnTab(String tab) {
    return 'ادفع لاحقًا، ‎$tab';
  }

  @override
  String homeSettleUp(String tab) {
    return 'تسوية ‎$tab';
  }

  @override
  String homeMarkPaid(String amount) {
    return 'تحديد كمدفوعة ‎$amount';
  }

  @override
  String get homePaid => 'مدفوعة';

  @override
  String get homeChangeAmountOrDate => 'تغيير المبلغ أو التاريخ';

  @override
  String get homeChangeAmount => 'تغيير المبلغ';

  @override
  String get homeNotLinkedOverdueSub =>
      'متأخرة. غير مربوطة بميزانية، لذا ليست مُجنَّبة. دفعها يُخصم مما تصرفه في ذلك اليوم';

  @override
  String get homePaidOn => 'تاريخ الدفع';

  @override
  String homePaidOnDueDay(String date) {
    return '‎$date، يوم استحقاقها';
  }

  @override
  String get homePaidToday => 'دُفعت اليوم';

  @override
  String homePaidOnDate(String date) {
    return 'دُفعت ‎$date';
  }

  @override
  String homeFromBudgetSetAside(String when, String budget) {
    return '‎$when من ‎$budget، حيث هي مُجنَّبة.';
  }

  @override
  String homeTodayStays(String amount) {
    return 'يبقى مبلغ اليوم ‎$amount.';
  }

  @override
  String homeTodayBecomesWas(String amount, String was) {
    return 'يصبح مبلغ اليوم ‎$amount، وكان ‎$was.';
  }

  @override
  String get homeDraftToday => 'إذا دُفعت اليوم، تُخصم من اليوم.';

  @override
  String homeDatedEffect(int count, String date, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'إذا دُفعت في ‎$date، تُحسب من مصروف ذلك اليوم وتُوزَّع على $count يومًا باقيًا: يصبح مبلغ اليوم ‎$amount.',
      few:
          'إذا دُفعت في ‎$date، تُحسب من مصروف ذلك اليوم وتُوزَّع على الأيام الـ $count الباقية: يصبح مبلغ اليوم ‎$amount.',
      two:
          'إذا دُفعت في ‎$date، تُحسب من مصروف ذلك اليوم وتُوزَّع على اليومين الباقيين: يصبح مبلغ اليوم ‎$amount.',
      one:
          'إذا دُفعت في ‎$date، تُحسب من مصروف ذلك اليوم وتُوزَّع على اليوم الباقي: يصبح مبلغ اليوم ‎$amount.',
    );
    return '$_temp0';
  }

  @override
  String homePaidSub(String when, String amount, String budget) {
    return '‎$when، ‎$amount من ‎$budget';
  }

  @override
  String homeBillPaid(String title, String amount) {
    return 'دُفعت ‎$title، ‎$amount.';
  }

  @override
  String homeBillPaidDated(String title, String amount, String date) {
    return 'دُفعت ‎$title، ‎$amount، بتاريخ ‎$date.';
  }

  @override
  String homeSettleEffect(String amount) {
    return 'يدفع كامل ‎$amount اليوم. لا يتغير مبلغ اليوم.';
  }

  @override
  String get homeSettledSub => 'سُوّي اليوم، لا شيء مستحق';

  @override
  String get homeSettled => 'مُسوّى';

  @override
  String get homePayFailed => 'تعذّر تسجيله. حاول مرة أخرى.';

  @override
  String homeForecastFree(String margin, String date, String average) {
    return 'يتبقى نحو ‎$margin في ‎$date إذا حافظت على متوسطك البالغ ‎$average في اليوم.';
  }

  @override
  String homeForecastShort(String margin, String date, String average) {
    return 'ينقصك نحو ‎$margin في ‎$date إذا حافظت على متوسطك البالغ ‎$average في اليوم.';
  }

  @override
  String get homeWorkingNote =>
      'مبلغ اليوم ثابت حتى منتصف الليل. ما تصرفه اليوم يغيّر المتبقي اليوم ومبلغ الغد.';

  @override
  String get homeSpentSoFar => 'المصروف حتى الآن';

  @override
  String get homeLeftInBudget => 'المتبقي في هذه الميزانية';

  @override
  String get homeBills => 'الفواتير';

  @override
  String get homeKeptAside => 'المحجوز';

  @override
  String get homeSavingsGoal => 'هدف الادخار';

  @override
  String get homeFreeToSpend => 'متاح للصرف';

  @override
  String get homeFreeToSpendNoBills => 'متاح للصرف، دون احتساب الفواتير';

  @override
  String get homeSpentTodayBack =>
      'المصروف اليوم (أُعيد إضافته ليبقى مبلغ اليوم ثابتًا)';

  @override
  String get homeTodaysSafe => 'الصرف الآمن اليوم';

  @override
  String homeBudgetLine(String name) {
    return 'ميزانية ‎$name';
  }

  @override
  String homeBillLine(String title, String date) {
    return '‎$title، تستحق في ‎$date';
  }

  @override
  String homeDaysDivisor(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم باقٍ، مع اليوم',
      many: '$count يومًا باقيًا، مع اليوم',
      few: '$count أيام باقية، مع اليوم',
      two: 'يومان باقيان، مع اليوم',
      one: 'يوم واحد باقٍ، مع اليوم',
    );
    return '$_temp0';
  }

  @override
  String homeDaysInPeriod(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم، من أولها',
      many: '$count يومًا، من أولها',
      few: '$count أيام، من أولها',
      two: 'يومان، من أولهما',
      one: 'يوم واحد، من أوله',
    );
    return '$_temp0';
  }

  @override
  String get homeFirstDaysSafe => 'الصرف الآمن لليوم الأول';

  @override
  String homeDaysValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get homeLoadFailedTitle => 'تعذّر تحميل اليوم';

  @override
  String get homeLoadFailedMessage =>
      'ميزانياتك ومصاريفك لا تزال على هذا الجهاز. حاول مرة أخرى بعد قليل.';

  @override
  String get homeHideDetails => 'إخفاء التفاصيل';

  @override
  String get homeShowDetails => 'عرض التفاصيل';

  @override
  String homeSafeToday(String amount) {
    return '‎$amount آمن اليوم';
  }

  @override
  String homeMakeActive(String name) {
    return 'اجعل ‎$name نشطة';
  }

  @override
  String get homeOpenBudget => 'فتح الميزانية';

  @override
  String get todayUnavailableTitle => 'تعذّر الحساب الآن';

  @override
  String get todayUnavailableTryingAgain => 'تجري المحاولة مرة أخرى…';

  @override
  String get todayUnavailableWhy =>
      'تعذّرت قراءة أرقام هذه الميزانية، لذا لا يوجد مبلغ لليوم. المصاريف التي تضيفها تُحفظ مع ذلك.';

  @override
  String todayUnavailableWhyNamed(String owner, String name) {
    return 'تعذّرت قراءة أرقام ‎$name، لذا لا يوجد مبلغ لليوم. المصاريف التي تضيفها تُحفظ مع ذلك.';
  }

  @override
  String todayUnavailableTriedAt(String time) {
    return 'أُعيدت المحاولة في ‎$time. لا يزال الحساب متعذّرًا.';
  }

  @override
  String get statusOnTrack => 'على المسار';

  @override
  String get statusSpendCarefully => 'اصرف بحذر';

  @override
  String get statusOverToday => 'تجاوز مبلغ اليوم';

  @override
  String get statusAtRisk => 'في خطر';

  @override
  String get statusOvercommitted => 'التزامات أكثر من المتاح';

  @override
  String get statusOverBudget => 'تجاوز الميزانية';

  @override
  String get statusNotStarted => 'لم تبدأ';

  @override
  String get statusEnded => 'انتهت';

  @override
  String get statusOverOnLastDay =>
      'اليوم هو آخر يوم في الفترة، لذا لا يوجد يوم لاحق يتقاسم التجاوز.';

  @override
  String get lineToday => 'اليوم';

  @override
  String lineFixedLine(String symbol) {
    return 'الصرف الآمن اليوم بـ ‎$symbol، ثابت حتى منتصف الليل';
  }

  @override
  String get lineLeftToday => 'متبقٍّ اليوم';

  @override
  String get lineOverToday => 'فوق مبلغ اليوم';

  @override
  String get lineClosedLead => 'أُغلق بـ';

  @override
  String get lineClosedTail => 'دون الحد';

  @override
  String get lineClosedOverTail => 'فوق الحد';

  @override
  String lineThenDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ثم $count يوم',
      many: 'ثم $count يومًا',
      few: 'ثم $count أيام',
      two: 'ثم يومان',
      one: 'ثم يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get lineLastDay => 'آخر يوم';

  @override
  String get lineMarkDay => 'علامة = يوم';

  @override
  String get lineMarkWeek => 'علامة = أسبوع';

  @override
  String get lineBillsUnavailableTitle => 'الفواتير غير متاحة';

  @override
  String get lineBillsUnavailableSub => 'قد يكون المبلغ مرتفعًا';

  @override
  String get lineAllOffTomorrow => 'يُخصم كله من مبلغ الغد.';

  @override
  String lineAllOffTomorrowLeaving(String next) {
    return 'يُخصم كله من مبلغ الغد، فيبقى نحو ‎$next.';
  }

  @override
  String lineStripShared(int count, String each) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يتقاسمه $count يومًا تاليًا: نحو ‎$each أقل لكل يوم.',
      few: 'تتقاسمه الأيام الـ $count التالية: نحو ‎$each أقل لكل يوم.',
      two: 'يتقاسمه اليومان التاليان: نحو ‎$each أقل لكل يوم.',
    );
    return '$_temp0';
  }

  @override
  String lineStripSharedTomorrow(int count, String each, String next) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'يتقاسمه $count يومًا تاليًا: نحو ‎$each أقل لكل يوم، والغد نحو ‎$next.',
      few:
          'تتقاسمه الأيام الـ $count التالية: نحو ‎$each أقل لكل يوم، والغد نحو ‎$next.',
      two:
          'يتقاسمه اليومان التاليان: نحو ‎$each أقل لكل يوم، والغد نحو ‎$next.',
    );
    return '$_temp0';
  }

  @override
  String lineShareSentence(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يتقاسم $count يومًا تاليًا التجاوز.',
      few: 'تتقاسم الأيام الـ $count التالية التجاوز.',
      two: 'يتقاسم اليومان التاليان التجاوز.',
      one: 'يتقاسم اليوم التالي التجاوز.',
    );
    return '$_temp0';
  }

  @override
  String lineShareSentenceTomorrow(int count, String next) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يتقاسم $count يومًا تاليًا التجاوز، فيكون الغد نحو ‎$next.',
      few: 'تتقاسم الأيام الـ $count التالية التجاوز، فيكون الغد نحو ‎$next.',
      two: 'يتقاسم اليومان التاليان التجاوز، فيكون الغد نحو ‎$next.',
      one: 'يتقاسم اليوم التالي التجاوز، فيكون الغد نحو ‎$next.',
    );
    return '$_temp0';
  }

  @override
  String get lineStopEnd => 'النهاية';

  @override
  String lineStopNotSetAside(String date) {
    return '‎$date، غير مُجنَّب';
  }

  @override
  String lineStopTab(String owner, String name) {
    return 'حساب ‎$name';
  }

  @override
  String lineSheetEnd(String date) {
    return '‎$date، نهاية الفترة';
  }

  @override
  String lineOfAmount(String amount) {
    return 'من ‎$amount';
  }

  @override
  String get addNeedsBudgetTitle => 'تُحفظ المصاريف في ميزانية';

  @override
  String get addNeedsBudget =>
      'بهذا يخصمها Monivo من الصرف الآمن اليوم. أنشئ ميزانية في صفحة اليوم أولًا: المال الذي لديك وموعد راتبك القادم.';

  @override
  String get addSetUpOnToday => 'إعداد في صفحة اليوم';

  @override
  String get addTitle => 'مصروف جديد';

  @override
  String get addDescriptionLabel => 'الوصف';

  @override
  String get addOptional => '(اختياري)';

  @override
  String get addNoteLabel => 'ما هو؟';

  @override
  String get addClearDescription => 'مسح الوصف';

  @override
  String get addDescriptionCleared => 'مُسح الوصف';

  @override
  String get addUsedBefore => 'استُخدم من قبل';

  @override
  String get addUsedBeforeEmpty => 'ستظهر هنا الأوصاف التي تستخدمها كثيرًا.';

  @override
  String get addLoadingUsedBefore => 'جارٍ تحميل الأوصاف المستخدمة من قبل';

  @override
  String addSuggestion(String text, String category) {
    return '‎$text، ‎$category';
  }

  @override
  String addSuggestionsShown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count وصف استُخدم من قبل، تحت المربع',
      many: '$count وصفًا استُخدم من قبل، تحت المربع',
      few: '$count أوصاف استُخدمت من قبل، تحت المربع',
      two: 'وصفان استُخدما من قبل، تحت المربع',
      one: 'وصف واحد استُخدم من قبل، تحت المربع',
    );
    return '$_temp0';
  }

  @override
  String addAsLastTime(String category) {
    return '‎$category، كالمرة الماضية';
  }

  @override
  String addClearedWords(String category) {
    return 'مُسح ‎$category: تغيّرت الكلمات';
  }

  @override
  String addClearedWithDescription(String category) {
    return 'مُسح ‎$category مع الوصف';
  }

  @override
  String addUsually(String text, String category) {
    return '‎$text عادةً ‎$category.';
  }

  @override
  String addSwitchTo(String category) {
    return 'التبديل إلى ‎$category';
  }

  @override
  String addCharacterLimit(int max) {
    return 'هذا هو الحد الأقصى: $max حرفًا';
  }

  @override
  String addCharactersLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقي $count حرف',
      many: 'بقي $count حرفًا',
      few: 'بقيت $count أحرف',
      two: 'بقي حرفان',
      one: 'بقي حرف واحد',
    );
    return '$_temp0';
  }

  @override
  String get addTapToChangeAmount => 'اضغط لتغيير المبلغ';

  @override
  String get addCategories => 'الفئة، الأكثر استخدامًا أولًا';

  @override
  String get addMore => 'المزيد';

  @override
  String get addAllCategories => 'كل الفئات';

  @override
  String get addPaid => 'الدفع';

  @override
  String get addPaidNow => 'الآن';

  @override
  String get addPaidLater => 'ادفع لاحقًا';

  @override
  String get addMoreDetails => 'تفاصيل أكثر';

  @override
  String get addPreviewLabel => 'أثر هذا المصروف';

  @override
  String get addTomorrow => 'غدًا';

  @override
  String get addYesterday => 'أمس';

  @override
  String get addSpokenToday => 'اليوم';

  @override
  String get addSpokenYesterday => 'أمس';

  @override
  String addDateChipLabel(String day) {
    return 'التاريخ: ‎$day. تغيير التاريخ';
  }

  @override
  String get addAmountEmpty => 'المبلغ، فارغ';

  @override
  String addAmountSpoken(String amount) {
    return 'المبلغ ‎$amount';
  }

  @override
  String addSave(String amount) {
    return 'إضافة ‎$amount';
  }

  @override
  String get addExpense => 'إضافة مصروف';

  @override
  String addWas(String amount) {
    return 'كان ‎$amount';
  }

  @override
  String addWasOver(String amount) {
    return 'كان ‎$amount فوق الحد';
  }

  @override
  String addAbout(String amount) {
    return 'نحو ‎$amount';
  }

  @override
  String get addPastToday => 'تجاوز مبلغ اليوم.';

  @override
  String get addThisExpense => 'هذا المصروف';

  @override
  String get addBackUnder => 'عاد ضمن مبلغ اليوم.';

  @override
  String addSpokenWords(String figure, String words) {
    return '‎$figure ‎$words.';
  }

  @override
  String addSpokenWordsWas(String figure, String words, String was) {
    return '‎$figure ‎$words، ‎$was.';
  }

  @override
  String addSpokenTomorrow(String amount) {
    return 'غدًا، نحو ‎$amount';
  }

  @override
  String addAdded(String amount) {
    return 'أُضيف ‎$amount';
  }

  @override
  String addAddedTitled(String title, String amount) {
    return 'أُضيف ‎$title ‎$amount';
  }

  @override
  String get addThenLeftToday => '. المتبقي اليوم ';

  @override
  String addDeleted(String amount) {
    return 'حُذف ‎$amount';
  }

  @override
  String addDeletedTitled(String title, String amount) {
    return 'حُذف ‎$title ‎$amount';
  }

  @override
  String addDeletedTwo(String first, String second) {
    return 'حُذف ‎$first و‎$second';
  }

  @override
  String addDeletedTwoTotal(String first, String second, String total) {
    return 'حُذف ‎$first و‎$second ‎$total';
  }

  @override
  String addDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُذف $count مصروف',
      many: 'حُذف $count مصروفًا',
      few: 'حُذفت $count مصاريف',
      two: 'حُذف مصروفان',
    );
    return '$_temp0';
  }

  @override
  String addDeletedCountTotal(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حُذف $count مصروف، ‎$total',
      many: 'حُذف $count مصروفًا، ‎$total',
      few: 'حُذفت $count مصاريف، ‎$total',
      two: 'حُذف مصروفان، ‎$total',
    );
    return '$_temp0';
  }

  @override
  String addBackCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عاد $count مصروف',
      many: 'عاد $count مصروفًا',
      few: 'عادت $count مصاريف',
      two: 'عاد مصروفان',
      one: 'عاد مصروف واحد',
    );
    return '$_temp0';
  }

  @override
  String addBack(String amount) {
    return 'عاد ‎$amount';
  }

  @override
  String addBackTitled(String title, String amount) {
    return 'عاد ‎$title ‎$amount';
  }

  @override
  String addMoved(String amount, String to) {
    return 'نُقل ‎$amount إلى ‎$to';
  }

  @override
  String addMovedTitled(String title, String amount, String to) {
    return 'نُقل ‎$title ‎$amount إلى ‎$to';
  }

  @override
  String get addSavesToLead => 'إلى ';

  @override
  String addSavesToTail(String dates) {
    return '، ‎$dates';
  }

  @override
  String addSavesToSpoken(String budget, String dates) {
    return 'يُحفظ في ‎$budget، ‎$dates';
  }

  @override
  String get addChangeBudget => 'اختر ميزانية أخرى';

  @override
  String get addBudgetSheetTitle => 'الحفظ في أي ميزانية؟';

  @override
  String get addBudgetSheetSub => 'تُحسب كل ميزانية وحدها. هذه تعمل اليوم.';

  @override
  String addEndedOn(String budget, String date) {
    return 'انتهت ميزانية ‎$budget في ‎$date';
  }

  @override
  String get addStartNewPeriod => 'ابدأ فترة ميزانية جديدة';

  @override
  String addToDayIn(String budget) {
    return 'أضف إلى يوم من ‎$budget';
  }

  @override
  String addStartsOn(String budget, String date) {
    return 'تبدأ ‎$budget في ‎$date';
  }

  @override
  String addStartToday(String budget) {
    return 'ابدأ ‎$budget اليوم';
  }

  @override
  String addAddInstead(String budget) {
    return 'أضف إلى ‎$budget بدلًا من ذلك';
  }

  @override
  String get addAddElsewhere => 'أضف إلى ميزانية أخرى بدلًا من ذلك';

  @override
  String addWhereShouldGo(String amount) {
    return 'أين يذهب ‎$amount؟';
  }

  @override
  String addAboutADay(String daily, String date) {
    return 'نحو ‎$daily في اليوم، حتى ‎$date';
  }

  @override
  String get addDateHelp => 'تاريخ المصروف';

  @override
  String get addChooseTab => 'اختر حسابًا لهذه المشتريات.';

  @override
  String get addDiscardTitle => 'تجاهل هذا المصروف؟';

  @override
  String get addDiscardMessage => 'ما أدخلته لم يُحفظ.';

  @override
  String get addDiscard => 'تجاهل';

  @override
  String get addLoadFailedTitle => 'تعذّر التحميل';

  @override
  String get addLoadFailedMessage =>
      'ميزانيتك وفئاتك لا تزال على هذا الجهاز. حاول مرة أخرى.';

  @override
  String get addLoadingCategories => 'جارٍ تحميل الفئات';

  @override
  String get addOnePoint => 'فاصلة عشرية واحدة فقط';

  @override
  String get addDigitsOnly => 'أرقام فقط';

  @override
  String addWholeDigitsAtMost(int count) {
    return '$count أرقام كحد أقصى';
  }

  @override
  String addDecimalsAtMost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منزلة عشرية كحد أقصى',
      few: '$count منازل عشرية كحد أقصى',
      two: 'منزلتان عشريتان كحد أقصى',
      one: 'منزلة عشرية واحدة كحد أقصى',
    );
    return '$_temp0';
  }

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsPrivacyTitle => 'ما يبقى على هذا الهاتف';

  @override
  String get settingsPrivacyWhat =>
      'ميزانياتك ومصاريفك وفواتيرك وإعداداتك محفوظة على هذا الجهاز فقط، وكل شيء يعمل دون اتصال بالإنترنت.';

  @override
  String get settingsPrivacyNotes =>
      '• لا حاجة إلى حساب\n• لا تُجمع أي بيانات شخصية أو مالية ولا تُرسل إلى أي مكان\n• يرسل التطبيق نوعين من طلبات الشبكة، ولا يحمل أيٌّ منهما بياناتك: عند كل فتح، وعند الضغط على \"التحقق من التحديثات\"، يسأل GitHub عن أحدث إصدار؛ ومحوّل العملات يجلب أسعار الصرف من Frankfurter';

  @override
  String get settingsCurrencyScope =>
      'الافتراضية للميزانيات الجديدة وحسابات الدفع لاحقًا';

  @override
  String get settingsCurrencyTitle => 'العملة';

  @override
  String get settingsOpenExpenseFailed =>
      'تعذّر فتح هذا المصروف. حاول مرة أخرى.';

  @override
  String get settingsMoveExpenseFailed =>
      'تعذّر نقل هذا المصروف. حاول مرة أخرى.';

  @override
  String get settingsImportTitle => 'استيراد ملف البيانات هذا؟';

  @override
  String get settingsImportMessage =>
      'تنضم سجلاته إلى سجلاتك. وحيث توجد نسختان، تُحفظ الأحدث.';

  @override
  String get settingsImport => 'استيراد';

  @override
  String get settingsLoadFailedTitle => 'تعذّر تحميل الإعدادات';

  @override
  String get settingsLoadFailedMessage =>
      'إعداداتك لا تزال على هذا الجهاز. حاول مرة أخرى بعد قليل.';

  @override
  String get settingsYourData => 'بياناتك';

  @override
  String get settingsCheckRecords => 'فحص السجلات بحثًا عن روابط مكسورة';

  @override
  String get settingsBackUp => 'نسخ احتياطي';

  @override
  String get settingsNeverBackedUp => 'لم يُنسخ احتياطيًا قط';

  @override
  String settingsLastBackedUp(String when) {
    return 'آخر نسخ احتياطي ‎$when';
  }

  @override
  String get settingsBackUpSub => 'كل شيء، في ملف واحد تحتفظ به';

  @override
  String get settingsExport => 'تصدير كل البيانات';

  @override
  String get settingsExportSub => 'جدول بيانات (CSV) أو ملف بيانات (JSON)';

  @override
  String get settingsImportOrRestore => 'استيراد أو استعادة';

  @override
  String get settingsImportOrRestoreSub =>
      'أضف بيانات من ملف، أو استعد نسخة احتياطية';

  @override
  String get settingsReminders => 'التذكيرات';

  @override
  String get settingsRemindersToggle => 'تذكيرات الصباح والمساء';

  @override
  String get settingsRemindersSub =>
      'الصرف الآمن اليوم، ثم نظرة على ما مضى من اليوم';

  @override
  String get settingsMorning => 'الصباح';

  @override
  String get settingsMorningSub => 'الصرف الآمن اليوم لكل ميزانية جارية';

  @override
  String get settingsEvening => 'المساء';

  @override
  String get settingsEveningSub => 'تنبيه لمراجعة اليوم';

  @override
  String get settingsLookAndFeel => 'المظهر';

  @override
  String get settingsThemeAndPalette => 'السمة والألوان';

  @override
  String settingsThemeValue(String theme, String palette) {
    return '‎$theme، ‎$palette';
  }

  @override
  String get settingsThemeSystem => 'النظام';

  @override
  String get settingsThemeLight => 'فاتح';

  @override
  String get settingsThemeDark => 'داكن';

  @override
  String get settingsVibration => 'الاهتزاز';

  @override
  String get settingsVibrationSub =>
      'نقرة خفيفة عند الاختيار أو الحفظ أو الوصول إلى نهاية القائمة';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get settingsLanguageSystem => 'النظام';

  @override
  String get settingsLanguageSystemSub => 'لغة هذا الهاتف';

  @override
  String get settingsLanguageSheetSub => 'تبقى أرقام المبالغ والتواريخ كما هي.';

  @override
  String settingsLanguageChosen(String language) {
    return '‎$language، مختارة';
  }

  @override
  String get settingsMoney => 'المال';

  @override
  String get settingsCurrencyRow => 'عملة الميزانيات الجديدة';

  @override
  String get settingsCurrencyRowSub => 'وحسابات الدفع لاحقًا الجديدة';

  @override
  String get settingsCategories => 'الفئات';

  @override
  String get settingsCategoriesSub => 'أضف فئاتك، أو غيّر أسماءها، أو أرشفها';

  @override
  String get settingsPrivacy => 'الخصوصية';

  @override
  String get settingsPrivacyRowSub =>
      'كلها. لا تُرسل أي من بياناتك إلى أي مكان.';

  @override
  String get settingsTools => 'الأدوات';

  @override
  String settingsConvertLastUsed(String name) {
    return 'آخر استخدام: ‎$name';
  }

  @override
  String get settingsConvertSub => 'أي عملة، بالسعر المرجعي لليوم';

  @override
  String get settingsWidget => 'أداة الشاشة الرئيسية';

  @override
  String get settingsWidgetAdded => 'على شاشتك الرئيسية';

  @override
  String get settingsWidgetNotAdded => 'غير مضافة';

  @override
  String get settingsWidgetSub => 'مبلغ اليوم دون فتح Monivo';

  @override
  String get settingsWidgetStepsTitle => 'أضف الأداة';

  @override
  String get settingsWidgetSteps =>
      'المس شاشتك الرئيسية مطولًا، واضغط إضافة أداة (iPhone: +)، وابحث عن Monivo.';

  @override
  String get settingsAbout => 'حول التطبيق';

  @override
  String get settingsCheckUpdates => 'التحقق من التحديثات';

  @override
  String get settingsNoReleasePage => 'لا توجد صفحة إصدار لهذا التحديث.';

  @override
  String get settingsReleasePageFailed =>
      'تعذّر فتح صفحة الإصدار. حاول مرة أخرى.';

  @override
  String settingsUpdateOut(String version) {
    return 'صدر ‎$version. لا يُثبَّت شيء تلقائيًا.';
  }

  @override
  String get settingsCheckingUpdates => 'جارٍ التحقق من التحديثات…';

  @override
  String get settingsUpToDate => 'محدَّث';

  @override
  String get settingsCheckFailed => 'تعذّر التحقق من التحديثات';

  @override
  String settingsGetVersion(String version) {
    return 'احصل على ‎$version';
  }

  @override
  String get settingsLicenses => 'تراخيص المصادر المفتوحة';

  @override
  String get settingsAuthenticating => 'جارٍ التحقق...';

  @override
  String get settingsAppLock => 'قفل التطبيق';

  @override
  String get settingsAppLockNoLock =>
      'بصمة الإصبع أو الوجه أو قفل الشاشة. لم يُعدّ أيٌّ منها على هذا الهاتف بعد.';

  @override
  String settingsAppLockSub(int seconds) {
    return 'بصمة الإصبع أو الوجه أو قفل الشاشة. يُقفل بعد $seconds ثانية من مغادرتك.';
  }

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get commonDelete => 'حذف';

  @override
  String get commonDiscard => 'تجاهل';

  @override
  String get commonRetry => 'إعادة المحاولة';

  @override
  String get commonDone => 'تم';

  @override
  String get commonYesterday => 'أمس';

  @override
  String get commonTomorrow => 'غدًا';

  @override
  String get commonPaid => 'مدفوعة';

  @override
  String get commonBudget => 'الميزانية';

  @override
  String get commonCategory => 'الفئة';

  @override
  String get commonCategories => 'الفئات';

  @override
  String get commonBills => 'الفواتير';

  @override
  String get commonAmount => 'المبلغ';

  @override
  String get commonDate => 'التاريخ';

  @override
  String get commonNote => 'ملاحظة';

  @override
  String get commonDescription => 'الوصف';

  @override
  String get commonSpending => 'الإنفاق';

  @override
  String get commonSettings => 'الإعدادات';

  @override
  String get commonPlan => 'الخطة';

  @override
  String get commonReports => 'التقارير';

  @override
  String get commonChange => 'تغيير';

  @override
  String get commonNotNow => 'ليس الآن';

  @override
  String get commonContinue => 'متابعة';

  @override
  String get commonApply => 'تطبيق';

  @override
  String get commonOk => 'حسنًا';

  @override
  String get commonEdit => 'تعديل';

  @override
  String get commonSave => 'حفظ';

  @override
  String get commonAdd => 'إضافة';

  @override
  String get commonRemove => 'إزالة';

  @override
  String get commonClear => 'مسح';

  @override
  String get commonConfirm => 'تأكيد';

  @override
  String get commonLater => 'لاحقًا';

  @override
  String get commonKeep => 'إبقاء';

  @override
  String get billCategoryRent => 'الإيجار';

  @override
  String get billCategoryUtilities => 'المرافق';

  @override
  String get billCategoryElectricity => 'الكهرباء';

  @override
  String get billCategoryWater => 'المياه';

  @override
  String get billCategoryInternet => 'الإنترنت';

  @override
  String get billCategoryPhone => 'الهاتف';

  @override
  String get billCategoryEmi => 'قسط شهري';

  @override
  String get billCategoryInsurance => 'التأمين';

  @override
  String get billCategorySubscription => 'اشتراك';

  @override
  String get billCategoryEducation => 'التعليم';

  @override
  String get billCategoryHealthcare => 'الرعاية الصحية';

  @override
  String get billCategoryGovernment => 'جهات حكومية';

  @override
  String get billCategoryCreditCard => 'بطاقة ائتمان';

  @override
  String get billCategoryOther => 'أخرى';

  @override
  String get repeatOneTime => 'مرة واحدة';

  @override
  String get repeatWeekly => 'أسبوعيًا';

  @override
  String get repeatMonthly => 'شهريًا';

  @override
  String get repeatYearly => 'سنويًا';

  @override
  String get billsFilterAll => 'الكل';

  @override
  String get billsFilterOverdue => 'متأخرة';

  @override
  String get billsFilterDueSoon => 'مستحقة قريبًا';

  @override
  String get billsFilterLater => 'لاحقًا';

  @override
  String get billsFilterPaid => 'مدفوعة';

  @override
  String get billsFilterRecurring => 'متكررة';

  @override
  String get billsFilterNotLinked => 'غير مربوطة';

  @override
  String get billStatusPaid => 'مدفوعة';

  @override
  String get billStatusOverdue => 'متأخرة';

  @override
  String get billStatusDueToday => 'مستحقة اليوم';

  @override
  String get billStatusUpcoming => 'قادمة';

  @override
  String get billDueDateRequired => 'اختر تاريخ الاستحقاق.';

  @override
  String get billIntervalTooSmall => 'يجب أن تكون فترة التكرار 1 على الأقل';

  @override
  String get billReminderOffsetNegative =>
      'لا يمكن أن يكون موعد التذكير قبل الاستحقاق بقيمة سالبة';

  @override
  String get billNotFound => 'الفاتورة غير موجودة';

  @override
  String get billIdEmpty => 'معرّف الفاتورة مطلوب';

  @override
  String get billBudgetNotFound => 'الميزانية غير موجودة';

  @override
  String get billAlreadyPaid => 'هذه الفاتورة مدفوعة بالفعل';

  @override
  String get billAmountAboveZero => 'أدخل مبلغًا أكبر من صفر';

  @override
  String get billPaymentAfterToday => 'لا يمكن أن يكون تاريخ الدفع بعد اليوم';

  @override
  String billNoRunningBudgetIn(String currency) {
    return 'لا توجد ميزانية جارية بعملة ‎$currency لتسجيل هذه الدفعة';
  }

  @override
  String billExpenseNote(String title) {
    return 'فاتورة: ‎$title';
  }

  @override
  String get billReminderChannelName => 'تذكيرات الفواتير';

  @override
  String get billReminderChannelDescription =>
      'تذكيرات بالفواتير القادمة والمتأخرة';

  @override
  String get billMarkPaid => 'تحديد كمدفوعة';

  @override
  String get billReminderDueTodayTitle => 'فاتورة مستحقة اليوم';

  @override
  String billReminderDueTodayBody(String title, String amount) {
    return 'فاتورة ‎$title بمبلغ ‎$amount مستحقة اليوم.';
  }

  @override
  String get billReminderDueTomorrowTitle => 'فاتورة مستحقة غدًا';

  @override
  String billReminderDueTomorrowBody(String title, String amount) {
    return 'فاتورة ‎$title بمبلغ ‎$amount مستحقة غدًا.';
  }

  @override
  String get billReminderUpcomingTitle => 'فاتورة قادمة';

  @override
  String billReminderUpcomingBody(int count, String title, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'فاتورة ‎$title بمبلغ ‎$amount مستحقة خلال $count يوم.',
      many: 'فاتورة ‎$title بمبلغ ‎$amount مستحقة خلال $count يومًا.',
      few: 'فاتورة ‎$title بمبلغ ‎$amount مستحقة خلال $count أيام.',
      two: 'فاتورة ‎$title بمبلغ ‎$amount مستحقة خلال يومين.',
      one: 'فاتورة ‎$title بمبلغ ‎$amount مستحقة خلال يوم واحد.',
    );
    return '$_temp0';
  }

  @override
  String get billAdded => 'أُضيفت الفاتورة';

  @override
  String get billUpdated => 'حُدّثت الفاتورة';

  @override
  String get billDeleted => 'حُذفت الفاتورة';

  @override
  String get billMarkedPaid => 'حُدّدت الفاتورة كمدفوعة';

  @override
  String get billMarkedUnpaid => 'حُدّدت الفاتورة كغير مدفوعة';

  @override
  String get billSaveFailed => 'تعذّر حفظ الفاتورة. حاول مرة أخرى.';

  @override
  String get billSaveChangesFailed => 'تعذّر حفظ تغييراتك. حاول مرة أخرى.';

  @override
  String get billDeleteFailed => 'تعذّر حذف الفاتورة. حاول مرة أخرى.';

  @override
  String get billMarkPaidFailed =>
      'تعذّر تحديد الفاتورة كمدفوعة. حاول مرة أخرى.';

  @override
  String get billPayFailed => 'تعذّر دفع الفاتورة. حاول مرة أخرى.';

  @override
  String get billMarkUnpaidFailed =>
      'تعذّر تحديد الفاتورة كغير مدفوعة. حاول مرة أخرى.';

  @override
  String get billUndoFailed => 'تعذّر التراجع. حاول مرة أخرى.';

  @override
  String get billsLoadFailedRetry => 'تعذّر تحميل فواتيرك. حاول مرة أخرى.';

  @override
  String get billOpenFailed => 'تعذّر فتح هذه الفاتورة. حاول مرة أخرى.';

  @override
  String billAddedStaysUnpaid(String amount, String budget, String title) {
    return 'أُضيف ‎$amount إلى ‎$budget. تبقى ‎$title غير مدفوعة.';
  }

  @override
  String billMarkedPaidExpenseAdded(String budget) {
    return 'حُدّدت كمدفوعة. أُضيف مصروف إلى ‎$budget.';
  }

  @override
  String billAmountAddedHead(String title, String amount) {
    return 'أُضيف ‎$title ‎$amount. ';
  }

  @override
  String billPaidHead(String title, String amount) {
    return 'دُفعت ‎$title، ‎$amount. ';
  }

  @override
  String billPaidNoticeWords(String words) {
    return '‎$words.';
  }

  @override
  String billIsBack(String title) {
    return 'عادت ‎$title';
  }

  @override
  String get billPaymentUndone => 'أُلغيت الدفعة';

  @override
  String get billDeletedSinceReminder => 'حُذفت هذه الفاتورة.';

  @override
  String get categoryNameEmpty => 'الاسم مطلوب';

  @override
  String categoryNameTooLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يجب ألا يزيد الاسم على $count حرف',
      many: 'يجب ألا يزيد الاسم على $count حرفًا',
      few: 'يجب ألا يزيد الاسم على $count أحرف',
      two: 'يجب ألا يزيد الاسم على حرفين',
      one: 'يجب ألا يزيد الاسم على حرف واحد',
    );
    return '$_temp0';
  }

  @override
  String get categoryChooseIcon => 'اختر أيقونة';

  @override
  String get categoryUnknownIcon => 'أيقونة غير معروفة';

  @override
  String get categoryChooseColour => 'اختر لونًا';

  @override
  String get categoryColourFormat => 'يجب أن يكون اللون بصيغة #RRGGBB';

  @override
  String get categoryNotFound => 'الفئة غير موجودة';

  @override
  String get categoryBuiltInNoDelete =>
      'يمكن أرشفة الفئات المدمجة لكن لا يمكن حذفها';

  @override
  String get categoryNameTaken => 'توجد فئة بهذا الاسم بالفعل';

  @override
  String get categoryKeepOne => 'أبقِ فئة واحدة على الأقل متاحة';

  @override
  String categoryAddedNamed(String name) {
    return 'أُضيفت \"‎$name\"';
  }

  @override
  String categoryUpdatedNamed(String name) {
    return 'حُدّثت \"‎$name\"';
  }

  @override
  String categoryArchivedQuoted(String name) {
    return 'أُرشفت \"‎$name\"';
  }

  @override
  String categoryUnarchived(String name) {
    return 'أُلغيت أرشفة ‎$name';
  }

  @override
  String categoryArchived(String name) {
    return 'أُرشفت ‎$name';
  }

  @override
  String get categoryDeleted => 'حُذفت الفئة';

  @override
  String get categorySaveFailed => 'تعذّر حفظ الفئة. حاول مرة أخرى.';

  @override
  String get categoryChangeFailed => 'تعذّر تغيير الفئة. حاول مرة أخرى.';

  @override
  String get categoryDeleteFailed => 'تعذّر حذف الفئة. حاول مرة أخرى.';

  @override
  String get categoriesLoadFailedRetry => 'تعذّر تحميل فئاتك. حاول مرة أخرى.';

  @override
  String get billNotLinked => 'غير مربوطة';

  @override
  String get billPickerHelper => 'تُجنَّب من هذه الميزانية حتى تُدفع';

  @override
  String billBudgetArchived(String name) {
    return '‎$name · مؤرشفة';
  }

  @override
  String billBudgetEnded(String name) {
    return '‎$name · انتهت';
  }

  @override
  String billsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فاتورة',
      many: '$count فاتورة',
      few: '$count فواتير',
      two: 'فاتورتان',
      one: 'فاتورة واحدة',
    );
    return '$_temp0';
  }

  @override
  String billsAmountUnpaid(String amount) {
    return '‎$amount غير مدفوعة';
  }

  @override
  String billsAmountPaid(String amount) {
    return '‎$amount مدفوعة';
  }

  @override
  String billPaidDate(String date) {
    return 'دُفعت ‎$date';
  }

  @override
  String get billPaidToday => 'دُفعت اليوم';

  @override
  String billDaysOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'متأخرة $count يوم',
      many: 'متأخرة $count يومًا',
      few: 'متأخرة $count أيام',
      two: 'متأخرة يومين',
      one: 'متأخرة يومًا واحدًا',
    );
    return '$_temp0';
  }

  @override
  String get billDueTomorrow => 'مستحقة غدًا';

  @override
  String billDueInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مستحقة خلال $count يوم',
      many: 'مستحقة خلال $count يومًا',
      few: 'مستحقة خلال $count أيام',
      two: 'مستحقة خلال يومين',
      one: 'مستحقة خلال يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String billDueInWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مستحقة خلال $count أسبوع',
      many: 'مستحقة خلال $count أسبوعًا',
      few: 'مستحقة خلال $count أسابيع',
      two: 'مستحقة خلال أسبوعين',
      one: 'مستحقة خلال أسبوع',
    );
    return '$_temp0';
  }

  @override
  String billDueOn(String date) {
    return 'مستحقة في ‎$date';
  }

  @override
  String get billRowSetAside => 'مُجنَّبة';

  @override
  String get billRowNotLinked => 'غير مربوطة';

  @override
  String get billRowLinked => 'مربوطة';

  @override
  String get billRowNotSetAside => 'غير مُجنَّبة';

  @override
  String billOverdueSince(String day) {
    return 'متأخرة منذ ‎$day';
  }

  @override
  String billTodayDay(String day) {
    return 'اليوم، ‎$day';
  }

  @override
  String billTomorrowDay(String day) {
    return 'غدًا، ‎$day';
  }

  @override
  String billDayInDays(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$day، بعد $count يوم',
      many: '‎$day، بعد $count يومًا',
      few: '‎$day، بعد $count أيام',
      two: '‎$day، بعد يومين',
      one: '‎$day، بعد يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String billRowSpoken(String title, String amount, String when) {
    return '‎$title، ‎$amount، ‎$when. فتح الفاتورة';
  }

  @override
  String billRowSpokenWord(
    String title,
    String amount,
    String when,
    String word,
  ) {
    return '‎$title، ‎$amount، ‎$when، ‎$word. فتح الفاتورة';
  }

  @override
  String billMarkPaidSpoken(String title, String amount) {
    return 'تحديد كمدفوعة: ‎$title، ‎$amount';
  }

  @override
  String get billMarkPaidTitle => 'تحديدها كمدفوعة؟';

  @override
  String billMarkPaidRepeats(String title, String repeat) {
    String _temp0 = intl.Intl.selectLogic(repeat, {
      'weekly': 'الأسبوع التالي',
      'monthly': 'الشهر التالي',
      'yearly': 'السنة التالية',
      'other': 'الموعد التالي',
    });
    return 'ستُحدَّد \"‎$title\" كمدفوعة وينتقل تاريخ استحقاقها إلى $_temp0.';
  }

  @override
  String billMarkPaidOnce(String title) {
    return 'ستُحدَّد \"‎$title\" كمدفوعة.';
  }

  @override
  String billDueMovesNext(String repeat) {
    String _temp0 = intl.Intl.selectLogic(repeat, {
      'weekly': 'الأسبوع التالي',
      'monthly': 'الشهر التالي',
      'yearly': 'السنة التالية',
      'other': 'الموعد التالي',
    });
    return 'ينتقل تاريخ استحقاقها إلى $_temp0.';
  }

  @override
  String billPaidOutsideTitle(String name) {
    return 'دُفعت خارج ‎$name؟';
  }

  @override
  String billPaidOutsideMessage(String title, String amount, String name) {
    return 'لن تُسجَّل ‎$title كمصروف. استخدم هذا فقط إذا لم يأتِ مبلغ ‎$amount من ‎$name.';
  }

  @override
  String billPaidOutsideFallback(String amount) {
    return 'يرتفع المتاح للصرف بمقدار ‎$amount ويرتفع معه مبلغ اليوم.';
  }

  @override
  String get billFreeToSpend => 'المتاح للصرف';

  @override
  String get billTodaysAmount => 'مبلغ اليوم';

  @override
  String get billNextDue => 'الاستحقاق التالي';

  @override
  String billNextDueOn(String day) {
    return 'الاستحقاق التالي ‎$day';
  }

  @override
  String billFactUnchanged(String label, String value) {
    return '‎$label: ‎$value، دون تغيير';
  }

  @override
  String billFactFromTo(String label, String from, String to) {
    return '‎$label: من ‎$from إلى ‎$to';
  }

  @override
  String get billMarkUnpaidTitle => 'تحديدها كغير مدفوعة؟';

  @override
  String get billMarkUnpaid => 'تحديد كغير مدفوعة';

  @override
  String billUnpaidUnknown(String title) {
    return 'ستعود \"‎$title\" غير مدفوعة. سيُحذف أي مصروف سُجّل عند تحديدها كمدفوعة.';
  }

  @override
  String billUnpaidKeeps(String title) {
    return 'ستعود \"‎$title\" غير مدفوعة. تبقى المصاريف المسجّلة لها.';
  }

  @override
  String billUnpaidOne(String title, String note, String amount, String date) {
    return 'ستعود \"‎$title\" غير مدفوعة وسيُحذف المصروف \"‎$note\" (‎$amount، ‎$date) المسجّل لها.';
  }

  @override
  String billUnpaidMany(int count, String title, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ستعود \"‎$title\" غير مدفوعة وسيُحذف $count مصروف مسجّل لها (‎$amount).',
      many:
          'ستعود \"‎$title\" غير مدفوعة وسيُحذف $count مصروفًا مسجّلًا لها (‎$amount).',
      few:
          'ستعود \"‎$title\" غير مدفوعة وستُحذف المصاريف الـ$count المسجّلة لها (‎$amount).',
      two:
          'ستعود \"‎$title\" غير مدفوعة وسيُحذف المصروفان المسجّلان لها (‎$amount).',
      one:
          'ستعود \"‎$title\" غير مدفوعة وسيُحذف المصروف المسجّل لها (‎$amount).',
    );
    return '$_temp0';
  }

  @override
  String get billTitle => 'الفاتورة';

  @override
  String get billEditTooltip => 'تعديل الفاتورة';

  @override
  String get billBackToBillsTooltip => 'العودة إلى الفواتير';

  @override
  String get billBudgetGone => 'ميزانية لم تعد موجودة';

  @override
  String get billBudgetUnnamed => 'ميزانية';

  @override
  String get billDeleteTitle => 'حذف هذه الفاتورة؟';

  @override
  String billDeleteMessage(String title) {
    return 'ستُزال \"‎$title\" وتذكيراتها المجدولة. تبقى المصاريف التي سجّلتها.';
  }

  @override
  String get billUpdatedShort => 'تم التحديث';

  @override
  String get billFinishFailed => 'تعذّر إتمام ذلك. حاول مرة أخرى.';

  @override
  String get billOpenFailedTitle => 'تعذّر فتح هذه الفاتورة';

  @override
  String get billOpenFailedMessage =>
      'لا تزال على هذا الجهاز. حاول مرة أخرى بعد قليل.';

  @override
  String get billMayBeDeleted => 'ربما حُذفت.';

  @override
  String get billBackToBills => 'العودة إلى الفواتير';

  @override
  String get billEffectNoExpense => 'حُدّدت كمدفوعة دون تسجيل مصروف';

  @override
  String billEffectToday(String figure, String words) {
    return 'خُصمت من اليوم: ‎$figure ‎$words';
  }

  @override
  String billEffectFromSetAside(String budget) {
    return 'مما جنّبته ‎$budget';
  }

  @override
  String billEffectFromSetAsideStays(String budget, String amount) {
    return 'مما جنّبته ‎$budget. يبقى مبلغ اليوم ‎$amount.';
  }

  @override
  String billEffectRecordedIn(String budget) {
    return 'سُجّلت في ‎$budget';
  }

  @override
  String billThenDate(String date) {
    return 'ثم ‎$date';
  }

  @override
  String get billThenWords => 'تظهر التالية عند دفع هذه';

  @override
  String get repeatOneTimeWord => 'لمرة واحدة';

  @override
  String get repeatWeeklyWord => 'أسبوعيًا';

  @override
  String get repeatMonthlyWord => 'شهريًا';

  @override
  String get repeatYearlyWord => 'سنويًا';

  @override
  String repeatEveryWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count أسبوع',
      many: 'كل $count أسبوعًا',
      few: 'كل $count أسابيع',
      two: 'كل أسبوعين',
      one: 'كل أسبوع',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count شهر',
      many: 'كل $count شهرًا',
      few: 'كل $count أشهر',
      two: 'كل شهرين',
      one: 'كل شهر',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count سنة',
      many: 'كل $count سنة',
      few: 'كل $count سنوات',
      two: 'كل سنتين',
      one: 'كل سنة',
    );
    return '$_temp0';
  }

  @override
  String billDetailsSub(String category, String repeats) {
    return '‎$category، ‎$repeats';
  }

  @override
  String billDetailsSubFrom(String category, String repeats, String budget) {
    return '‎$category، ‎$repeats، من ‎$budget';
  }

  @override
  String get billNotLinkedNotSetAside => 'غير مربوطة، لذا ليست مُجنَّبة';

  @override
  String billDueAfterBudgetEnds(String budget) {
    return 'مستحقة بعد انتهاء ‎$budget، لذا لم تُجنَّب بعد';
  }

  @override
  String get billNotSetAside => 'غير مُجنَّبة';

  @override
  String get billLineLabel => 'الدفعات وتاريخ الاستحقاق التالي';

  @override
  String get billHistoryFailed => 'تعذّر تحميل سجل الدفعات.';

  @override
  String billSetAsideUntilPaid(String budget) {
    return 'مُجنَّبة من ‎$budget حتى تُدفع';
  }

  @override
  String get billNothingMoreDue => 'لا شيء مستحق بعد ذلك';

  @override
  String get billOneTimeBill => 'فاتورة لمرة واحدة';

  @override
  String get billPaidFrom => 'الدفع من';

  @override
  String get billDueTime => 'وقت الاستحقاق';

  @override
  String get billTheDefault => 'الافتراضي';

  @override
  String get billReminder => 'التذكير';

  @override
  String get billOff => 'متوقف';

  @override
  String get billOnDueDate => 'في تاريخ الاستحقاق';

  @override
  String billDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count يوم',
      many: 'قبل $count يومًا',
      few: 'قبل $count أيام',
      two: 'قبل يومين',
      one: 'قبل يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get billDeleteBill => 'حذف الفاتورة';

  @override
  String billAddedOn(String date) {
    return 'أُضيفت ‎$date';
  }

  @override
  String billDueDayToday(String day) {
    return 'مستحقة ‎$day، اليوم';
  }

  @override
  String billDueDayTomorrow(String day) {
    return 'مستحقة ‎$day، غدًا';
  }

  @override
  String billDueDayInDays(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'مستحقة ‎$day، بعد $count يوم',
      many: 'مستحقة ‎$day، بعد $count يومًا',
      few: 'مستحقة ‎$day، بعد $count أيام',
      two: 'مستحقة ‎$day، بعد يومين',
      one: 'مستحقة ‎$day، بعد يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get billPaidOutsideThisBudget => 'دُفعت خارج هذه الميزانية';

  @override
  String get billMarkPaidNoExpense => 'تحديد كمدفوعة دون مصروف';

  @override
  String billEarlierPayments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دفعة سابقة',
      many: '$count دفعة سابقة',
      few: '$count دفعات سابقة',
      two: 'دفعتان سابقتان',
      one: 'دفعة سابقة واحدة',
    );
    return '$_temp0';
  }

  @override
  String billSinceDate(String date) {
    return 'منذ ‎$date';
  }

  @override
  String billPayNoBudgetReason(String currency) {
    return 'لا توجد ميزانية جارية بعملة ‎$currency يمكنها تسجيلها كمصروف، لذا ستُحدَّد كمدفوعة دون مصروف.';
  }

  @override
  String billPayTodayLeft(String amount) {
    return 'يتبقى ‎$amount';
  }

  @override
  String billPayTodayOver(String amount) {
    return 'تجاوز بـ ‎$amount';
  }

  @override
  String get billPaidOnHelp => 'تاريخ الدفع';

  @override
  String billPayNoBudgetCovers(String currency, String day) {
    return 'لا توجد ميزانية بعملة ‎$currency تشمل ‎$day. اختر يومًا آخر.';
  }

  @override
  String get billPayEnterAmount => 'أدخل المبلغ المدفوع.';

  @override
  String get billPayTooLarge => 'هذا المبلغ كبير جدًا.';

  @override
  String get billPayRecordFailed => 'تعذّر تسجيلها. حاول مرة أخرى.';

  @override
  String get billPayAddExpenseTitle => 'إضافة مصروف';

  @override
  String billPayTitle(String title) {
    return 'دفع ‎$title';
  }

  @override
  String billPayRecordsAsExpense(String amount) {
    return 'تُسجّل ‎$amount كمصروف';
  }

  @override
  String billStaysUnpaid(String title) {
    return 'تبقى ‎$title غير مدفوعة.';
  }

  @override
  String billStaysUnpaidSetAside(String title) {
    return 'تبقى ‎$title غير مدفوعة ومُجنَّبة.';
  }

  @override
  String billStaysUnpaidOverdue(String title) {
    return 'تبقى ‎$title غير مدفوعة ومتأخرة.';
  }

  @override
  String billPayInstead(String title) {
    return 'ادفع ‎$title بدلًا من ذلك';
  }

  @override
  String billPaysOverdueSince(String title, String day) {
    return 'تدفع ‎$title، المتأخرة منذ ‎$day';
  }

  @override
  String billPaysDue(String title, String day) {
    return 'تدفع ‎$title، المستحقة ‎$day';
  }

  @override
  String billSetAsideIn(String budget, String amount) {
    return 'مُجنَّبة في ‎$budget · ‎$amount';
  }

  @override
  String get billNotLinkedToBudget => 'غير مربوطة بميزانية، لذا ليست مُجنَّبة';

  @override
  String billLinkedNotSetAside(String budget) {
    return 'مربوطة بـ ‎$budget، لكنها ليست مُجنَّبة هناك';
  }

  @override
  String get billRecordPlainInstead => 'سجّلها كمصروف عادي بدلًا من ذلك';

  @override
  String billThenPlainSpending(String amount, String stays) {
    return 'يصبح ‎$amount عندها إنفاقًا عاديًا؛ ‎$stays';
  }

  @override
  String billThenOutOfToday(String amount, String today, String stays) {
    return 'يُخصم ‎$amount عندها من اليوم (‎$today)؛ ‎$stays';
  }

  @override
  String get billFromPlain => 'كإنفاق عادي';

  @override
  String get billFromWhereSetAside => 'حيث هي مُجنَّبة';

  @override
  String get billFromNotLinked => 'غير مربوطة، لذا ليست مُجنَّبة';

  @override
  String get billFromNotSetAsideThere => 'ليست مُجنَّبة هناك';

  @override
  String get billFrom => 'من';

  @override
  String get billChangeBudget => 'تغيير الميزانية';

  @override
  String billNoteSetAsideSame(String budget, String today) {
    return 'دُفعت مما جنّبته ‎$budget، لذا يبقى مبلغ اليوم ‎$today.';
  }

  @override
  String billNoteMore(
    String amount,
    String budget,
    String extra,
    String today,
    String was,
  ) {
    return 'يُخصم كامل ‎$amount من ‎$budget. الزيادة ‎$extra وحدها تُنقص مبلغ اليوم: ‎$today، وكان ‎$was.';
  }

  @override
  String billNoteLess(
    String amount,
    String budget,
    String spare,
    String today,
    String was,
  ) {
    return 'يُخصم كامل ‎$amount من ‎$budget. مبلغ ‎$spare غير المطلوب يرفع مبلغ اليوم: ‎$today، وكان ‎$was.';
  }

  @override
  String billNotePastDay(String day, String budget, String today) {
    return 'دُفعت في ‎$day، لذا تُحسب ضمن إنفاق ‎$budget لا ضمن إنفاق اليوم: مبلغ اليوم ‎$today.';
  }

  @override
  String billEffectUnchangedTail(String words) {
    return '‎$words، دون تغيير: كانت مُجنَّبة';
  }

  @override
  String billEffectMore(String amount) {
    return '‎$amount أكثر مما جُنِّب · ';
  }

  @override
  String billEffectLess(String amount) {
    return '‎$amount أقل مما جُنِّب · ';
  }

  @override
  String billEffectWhyPlain(String words) {
    return '‎$words: مصروف عادي';
  }

  @override
  String billEffectWhyNotLinked(String words, String title) {
    return '‎$words: ‎$title غير مربوطة';
  }

  @override
  String billEffectWhyNotSetAside(String words, String budget) {
    return '‎$words: ليست مُجنَّبة في ‎$budget';
  }

  @override
  String billPayAddAmount(String amount) {
    return 'إضافة ‎$amount';
  }

  @override
  String billPayMarkPaidAmount(String amount) {
    return 'تحديد كمدفوعة ‎$amount';
  }

  @override
  String billPayAmountChange(String amount) {
    return '‎$amount. تغيير المبلغ';
  }

  @override
  String get billPayTapToChange => 'المس للتغيير';

  @override
  String billPreviewSpokenUnchanged(String figure, String words) {
    return 'أثر هذه الدفعة: ‎$figure ‎$words، دون تغيير.';
  }

  @override
  String billPreviewSpokenWas(String figure, String words, String was) {
    return 'أثر هذه الدفعة: ‎$figure ‎$words، ‎$was.';
  }

  @override
  String billPreviewSpokenTomorrow(String about) {
    return 'غدًا، ‎$about.';
  }

  @override
  String get billUnchanged => 'دون تغيير';

  @override
  String get billThisPayment => 'هذه الدفعة';

  @override
  String get billNoteFromTodayPlain =>
      'بما أنها مصروف عادي، تُخصم من اليوم كأي مصروف.';

  @override
  String billNoteFromTodayNotLinked(String title) {
    return 'بما أن ‎$title غير مربوطة، تُخصم من اليوم كأي مصروف.';
  }

  @override
  String billNoteFromTodayNotSetAside(String budget) {
    return 'بما أن ‎$budget لم تجنّبها، تُخصم من اليوم كأي مصروف.';
  }

  @override
  String get billPayFrom => 'الدفع من';

  @override
  String get billPayFromSetAside =>
      'حيث هي مُجنَّبة. لا يتغير مبلغ اليوم إلا إذا دفعت مبلغًا مختلفًا.';

  @override
  String billPayFromNotSetAside(String budget) {
    return 'ليست مُجنَّبة هناك، لذا تُحسب من إنفاق ‎$budget.';
  }

  @override
  String get billsInfoTitle => 'الفواتير والتذكيرات';

  @override
  String get billsInfoWhat =>
      'دفعات تريد تذكّرها، مثل الإيجار أو المرافق أو الاشتراكات. اربط الفاتورة بميزانية فيُجنَّب مبلغها من تلك الميزانية حتى تُدفع.';

  @override
  String get billsInfoHow =>
      'تُرتَّب الفواتير حسب موعد استحقاقها مقارنةً بميزانيتك النشطة:\nمستحقة حتى نهايتها: الفواتير غير المدفوعة المستحقة في يوم انتهائها أو قبله، والمتأخرة أولًا. يجمع السطر تحت العنوان ما هو مُجنَّب وما ليس كذلك، لكل عملة.\nبعدها: الفواتير غير المدفوعة المستحقة بعد انتهائها. لا تُجنِّب الميزانية إلا ما يُستحق ضمن تواريخها، لذا لم تُجنَّب هذه بعد.\nمدفوعة: الفواتير المحدَّدة كمدفوعة.\n\nتقول كل فاتورة بالكلمات إن كانت مُجنَّبة أو مربوطة أو غير مربوطة.';

  @override
  String get billsInfoNotes =>
      '• الفاتورة المستحقة اليوم ليست متأخرة؛ تصبح متأخرة من اليوم التالي\n• الفواتير المستحقة خلال الأيام السبعة القادمة، والمتأخرة، يظهر معها زر تحديد كمدفوعة. دفع الفاتورة يسجّلها كمصروف، كإضافة مصروف: إذا دُفعت من الميزانية التي جنّبتها، يبقى مبلغ اليوم كما هو إلا إذا دفعت مبلغًا مختلفًا\n• تحديد فاتورة متكررة كمدفوعة ينقل تاريخ استحقاقها إلى موعدها التالي\n• بعد تحديد الفاتورة كمدفوعة أو حذفها مباشرة، يعيدها التراجع كما كانت ويحذف المصروف الذي سجّلته الدفعة\n• التذكيرات اختيارية لكل فاتورة: إشعار في تاريخ الاستحقاق أو قبله بعدد محدد من الأيام. يجب السماح بالإشعارات على جهازك';

  @override
  String get billsLoadFailedTitle => 'تعذّر تحميل فواتيرك';

  @override
  String get billsLoadFailedMessage =>
      'فواتيرك لا تزال على هذا الجهاز. حاول مرة أخرى بعد قليل.';

  @override
  String get billsEmptyTitle => 'لا فواتير بعد';

  @override
  String get billsEmptyMessage =>
      'أضف الإيجار والمرافق والاشتراكات وغيرها من الدفعات. تُربط الفواتير الجديدة بميزانيتك النشطة، فتُجنَّب قبل حساب مبلغ اليوم.';

  @override
  String get billsNewBill => 'فاتورة جديدة';

  @override
  String get billsAddBill => 'إضافة فاتورة';

  @override
  String get billsAddBillTooltip => 'إضافة فاتورة جديدة';

  @override
  String get billsNoMatchTitle => 'لا فواتير مطابقة';

  @override
  String billsNoMatchMessage(String query) {
    return 'لا شيء يطابق \"‎$query\".';
  }

  @override
  String get billsClearSearch => 'مسح البحث';

  @override
  String get billsSearch => 'البحث في الفواتير';

  @override
  String get billsCloseSearch => 'إغلاق البحث';

  @override
  String billsSearchCount(int total, int shown, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'نتائج مطابقة لـ “‎$query”: $shown من $total',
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
          'نتائج مطابقة لـ “‎$query”: $shown من $total، $toPay للدفع و$paid مدفوعة',
    );
    return '$_temp0';
  }

  @override
  String get billsSectionUnpaid => 'غير مدفوعة';

  @override
  String billsDueBy(String date) {
    return 'مستحقة حتى ‎$date';
  }

  @override
  String billsAfterBudget(String budget) {
    return 'بعد ‎$budget';
  }

  @override
  String billsAfterLinked(String date) {
    return 'مربوطة، لكنها مستحقة بعد ‎$date، لذا لم تُجنَّب بعد.';
  }

  @override
  String billsAfterNotLinked(String date) {
    return 'مستحقة بعد ‎$date، لذا لم تُجنَّب بعد.';
  }

  @override
  String billsPaidIn(String budget) {
    return 'مدفوعة في ‎$budget';
  }

  @override
  String get billsPaidBefore => 'مدفوعة سابقًا';

  @override
  String billsOfItOverdue(String amount) {
    return '‎$amount منها متأخرة';
  }

  @override
  String get billsShowFewer => 'عرض أقل';

  @override
  String billsShowAllPaid(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عرض كل المدفوعة ($count)',
    );
    return '$_temp0';
  }

  @override
  String billNextDueSentence(String day) {
    return 'الاستحقاق التالي ‎$day.';
  }

  @override
  String billWhenFrom(String when, String budget) {
    return '‎$when · من ‎$budget';
  }

  @override
  String get billsLoading => 'جارٍ تحميل الفواتير';

  @override
  String get billDiscardChangesTitle => 'تجاهل التغييرات؟';

  @override
  String get billDiscardTitle => 'تجاهل هذه الفاتورة؟';

  @override
  String get billChangesNotSaved => 'لم تُحفظ تغييراتك.';

  @override
  String get billEntryNotSaved => 'لم يُحفظ ما أدخلته.';

  @override
  String billAmountInCurrency(String currency, String budget) {
    return 'المبلغ بعملة ‎$currency، عملة ‎$budget';
  }

  @override
  String billChangeCurrencyTitle(String currency) {
    return 'تغيير عملة هذه الفاتورة إلى ‎$currency؟';
  }

  @override
  String billChangeCurrencyEmpty(String currency) {
    return 'لا تُجنَّب الفاتورة إلا من ميزانية بعملتها نفسها. أدخل المبلغ بعملة ‎$currency.';
  }

  @override
  String billChangeCurrencyAmount(String amount, String currency) {
    return 'سيعني المبلغ ‎$amount القيمة ‎$currency ‎$amount. عدّل المبلغ إن كان ذلك خطأ.';
  }

  @override
  String billChangeTo(String currency) {
    return 'التغيير إلى ‎$currency';
  }

  @override
  String get billIntervalHint => 'أدخل عدد مرات التكرار، 1 أو أكثر.';

  @override
  String get billDueDate => 'تاريخ الاستحقاق';

  @override
  String get billSaved => 'تم الحفظ';

  @override
  String get billNameLabel => 'اسم الفاتورة';

  @override
  String get billNameHint => 'الإيجار، الإنترنت…';

  @override
  String get billCurrencySubtitle => 'عملة هذه الفاتورة';

  @override
  String get billMoreOptions => 'التذكير والفئة والملاحظة';

  @override
  String get billSaveChanges => 'حفظ التغييرات';

  @override
  String get billCommonBillsLabel => 'فواتير شائعة: تملأ الاسم والفئة';

  @override
  String get billDue => 'الاستحقاق';

  @override
  String get billPickDate => 'اختر تاريخًا';

  @override
  String get billRepeats => 'التكرار';

  @override
  String get repeatOnce => 'مرة واحدة';

  @override
  String get billPickDueToSeeNext =>
      'اختر تاريخ الاستحقاق لترى المواعيد التالية.';

  @override
  String get billPickDue => 'اختر تاريخ الاستحقاق.';

  @override
  String billOnceOn(String date) {
    return 'مرة واحدة، في ‎$date.';
  }

  @override
  String billEveryWeekday(String weekday) {
    return 'كل ‎$weekday';
  }

  @override
  String billOnTheDayOfMonth(String ordinal, String day) {
    return 'في يوم ‎$day من كل شهر';
  }

  @override
  String billEveryDayMonth(String date) {
    return 'كل ‎$date';
  }

  @override
  String billRepeatHint(
    String lead,
    String first,
    String second,
    String third,
  ) {
    return '‎$lead: ‎$first، ثم ‎$second، ‎$third.';
  }

  @override
  String get billSetAsideFromLabel => 'تُجنَّب من';

  @override
  String get billLoadingBudgets => 'جارٍ تحميل الميزانيات';

  @override
  String get billBudgetsLoadFailed => 'تعذّر تحميل ميزانياتك.';

  @override
  String get billBudgetsLoadFailedKeeps =>
      'تعذّر تحميل ميزانياتك. تحتفظ الفاتورة بميزانيتها.';

  @override
  String get billNoBudgetToLink => 'لا توجد ميزانية للربط';

  @override
  String get billNoBudgetToLinkMessage =>
      'لا توجد ميزانية جارية أو قادمة. يمكنك ربط هذه الفاتورة لاحقًا.';

  @override
  String billBudgetsEndOn(int count, String names, String date, String who) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تنتهي ‎$names في ‎$date، قبل استحقاق ‎$who.',
    );
    return '$_temp0';
  }

  @override
  String billBudgetsEnd(int count, String names, String who) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تنتهي ‎$names قبل استحقاق ‎$who.',
    );
    return '$_temp0';
  }

  @override
  String get billTheBill => 'الفاتورة';

  @override
  String billNamesAnd(String rest, String last) {
    return '‎$rest و‎$last';
  }

  @override
  String billCurrencyMismatch(String budget, String currency) {
    return 'تستخدم ‎$budget عملة ‎$currency، لذا لن تُجنَّب هذه الفاتورة حتى تكون بعملة ‎$currency.';
  }

  @override
  String get billEffectEmpty =>
      'أضف المبلغ وتاريخ الاستحقاق لترى أثر هذه الفاتورة على مبلغ اليوم.';

  @override
  String get billNotSetAsideYet => 'لم تُجنَّب بعد.';

  @override
  String billAfterEndCantHold(String due, String budget, String end) {
    return '‎$due بعد انتهاء ‎$budget في ‎$end، لذا لا تستطيع ‎$budget حجزها.';
  }

  @override
  String billTodayStays(String amount) {
    return 'يبقى مبلغ اليوم ‎$amount.';
  }

  @override
  String billSetAsideFromLead(String budget) {
    return 'تُجنَّب من ‎$budget.';
  }

  @override
  String billHeldFromStart(String amount, String date, String budget) {
    return 'يُحجز ‎$amount من ‎$date، حين تبدأ ‎$budget. لا يتغير مبلغ اليوم.';
  }

  @override
  String billHeldUntilPaid(String amount) {
    return 'يُحجز ‎$amount حتى تُدفع.';
  }

  @override
  String billHeldPerDay(int count, String amount, String perDay) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'يُحجز ‎$amount حتى تُدفع، ‎$perDay يوميًا على مدى $count يوم باقٍ.',
      many:
          'يُحجز ‎$amount حتى تُدفع، ‎$perDay يوميًا على مدى $count يومًا باقيًا.',
      few:
          'يُحجز ‎$amount حتى تُدفع، ‎$perDay يوميًا على مدى الأيام الـ$count الباقية.',
      two:
          'يُحجز ‎$amount حتى تُدفع، ‎$perDay يوميًا على مدى اليومين الباقيين.',
      one: 'يُحجز ‎$amount حتى تُدفع، ‎$perDay يوميًا على مدى اليوم الباقي.',
    );
    return '$_temp0';
  }

  @override
  String billNoBudgetCoversYet(String due, String title) {
    return 'لا توجد ميزانية تشمل ‎$due بعد. عندما تبدأ فترة الميزانية التالية، اربط ‎$title بها.';
  }

  @override
  String billNoBudgetCoversYetIt(String due) {
    return 'لا توجد ميزانية تشمل ‎$due بعد. عندما تبدأ فترة الميزانية التالية، اربطها بها.';
  }

  @override
  String get billNoLongerSetAside => 'لم تعد مُجنَّبة.';

  @override
  String get billNotSetAsideDot => 'غير مُجنَّبة.';

  @override
  String billStopsHolding(String budget, String amount) {
    return 'تتوقف ‎$budget عن حجز ‎$amount.';
  }

  @override
  String billNotHeldAnywhere(String amount) {
    return 'لا يُحجز ‎$amount من أي ميزانية، لذا يُخصم من اليوم الذي تدفعه فيه.';
  }

  @override
  String get billOverToday => 'التجاوز اليوم';

  @override
  String get billLeftToday => 'المتبقي اليوم';

  @override
  String billAbout(String amount) {
    return 'نحو ‎$amount';
  }

  @override
  String billEffectBecomes(String label, String was, String now) {
    return '‎$label، ‎$was، يصبح ‎$now';
  }

  @override
  String get billNoReminder => 'دون تذكير';

  @override
  String billReminderAt(String when, String time) {
    return 'التذكير ‎$when الساعة ‎$time';
  }

  @override
  String get billReminderTimePassed => 'فات وقت التذكير';

  @override
  String billDayTime(String day, String time) {
    return '‎$day، ‎$time';
  }

  @override
  String get billCategoryFromName => 'الفئة من الاسم';

  @override
  String get billRemindMe => 'ذكّرني';

  @override
  String get billDefault => 'افتراضي';

  @override
  String get billNoteHint => 'رقم الحساب، أو مزوّد الخدمة، أو أي شيء مفيد';

  @override
  String repeatUnitWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أسبوع',
      many: 'أسبوعًا',
      few: 'أسابيع',
      two: 'أسبوع',
      one: 'أسبوع',
    );
    return '$_temp0';
  }

  @override
  String repeatUnitMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'شهر',
      many: 'شهرًا',
      few: 'أشهر',
      two: 'شهر',
      one: 'شهر',
    );
    return '$_temp0';
  }

  @override
  String repeatUnitYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سنة',
      many: 'سنةً',
      few: 'سنوات',
      two: 'سنة',
      one: 'سنة',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryWeeksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count أسبوع',
      many: 'كل $count أسبوعًا',
      few: 'كل $count أسابيع',
      two: 'كل أسبوعين',
      one: 'كل أسبوع',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryMonthsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count شهر',
      many: 'كل $count شهرًا',
      few: 'كل $count أشهر',
      two: 'كل شهرين',
      one: 'كل شهر',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryYearsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count سنة',
      many: 'كل $count سنة',
      few: 'كل $count سنوات',
      two: 'كل سنتين',
      one: 'كل سنة',
    );
    return '$_temp0';
  }

  @override
  String get billTheDayBefore => 'قبلها بيوم';

  @override
  String get billOneWeekBefore => 'قبلها بأسبوع';

  @override
  String get billOnTheDay => 'في اليوم نفسه';

  @override
  String get billRepeatsEvery => 'يتكرر كل';

  @override
  String billRepeatEveryLabel(String unit) {
    return 'التكرار كل … ‎$unit';
  }

  @override
  String get billReminderPassed => 'فات وقت هذا التذكير، لذا لن يُرسَل.';

  @override
  String get categoriesInfoWhat =>
      'لكل مصروف فئة واحدة. تستخدمها لوحة الإضافة وعرض «حسب الفئة» في الإنفاق.';

  @override
  String get categoriesInfoHow =>
      'الفئات المدمجة تأتي مع التطبيق: يمكنك تغيير اسمها أو أيقونتها، لكن لا يمكن حذفها. الفئة التي تضيفها يمكن حذفها ما دام لا يستخدمها أي مصروف.';

  @override
  String get categoriesInfoNotes =>
      '• الأرشفة تُخفي الفئة عند الإضافة. تحتفظ بها مصاريفها وتظل تُحتسب في الإنفاق\n• يمكنك إلغاء أرشفة أي فئة مؤرشفة في أي وقت\n• تبقى فئة واحدة على الأقل متاحة دائمًا';

  @override
  String categoryDeleteTitle(String name) {
    return 'حذف ‎$name؟';
  }

  @override
  String get categoryDeleteMessage =>
      'لا يستخدمها أي مصروف. لا يمكن التراجع عن ذلك.';

  @override
  String get categoryDeleteDiscards => 'ستُفقد تغييراتك غير المحفوظة معها.';

  @override
  String get categoriesLoading => 'جارٍ تحميل الفئات';

  @override
  String get categoriesLoadFailedTitle => 'تعذّر تحميل فئاتك';

  @override
  String get categoriesLoadFailedMessage =>
      'لا تزال على هذا الجهاز. حاول مرة أخرى بعد قليل.';

  @override
  String get categoriesNew => 'فئة جديدة';

  @override
  String get categoriesAvailable => 'المتاحة';

  @override
  String get categoriesArchived => 'المؤرشفة';

  @override
  String get categoriesArchivedNote =>
      'مخفية عند الإضافة. تحتفظ بها المصاريف السابقة.';

  @override
  String categoryUnarchiveNamed(String name) {
    return 'إلغاء أرشفة ‎$name';
  }

  @override
  String get categoryUnarchive => 'إلغاء الأرشفة';

  @override
  String get categoryIconPreview => 'كيف ستظهر في الإنفاق';

  @override
  String get categoryIconYourCategory => 'فئتك';

  @override
  String categoryIconChosen(String icon) {
    return 'تم اختيار ‎$icon. اختر غيرها لتغييرها.';
  }

  @override
  String get categoryIconLetterHint => 'إلى أن تختار أيقونة، يظهر الحرف الأول.';

  @override
  String get categoryIconTypeHint =>
      'اكتب اسمًا، فتظهر الأيقونات المناسبة له أولًا.';

  @override
  String get categoryIconFind => 'ابحث عن أيقونة';

  @override
  String get categoryIconClearFind => 'امسح البحث';

  @override
  String categoryIconFits(String name) {
    return 'تناسب «‎$name»';
  }

  @override
  String categoryIconFound(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count من $total',
      many: '$count من $total',
      few: '$count من $total',
      two: '$count من $total',
      one: '$count من $total',
      zero: '$count من $total',
    );
    return '$_temp0';
  }

  @override
  String categoryIconNoneFound(String query) {
    return 'لا أيقونة لـ «‎$query»';
  }

  @override
  String get categoryIconKindTravel => 'التنقل';

  @override
  String get categoryIconKindFood => 'الطعام والشراب';

  @override
  String get categoryIconKindHome => 'المنزل والفواتير';

  @override
  String get categoryIconKindShopping => 'التسوق والخروج';

  @override
  String get categoryIconKindHealth => 'الصحة والرعاية';

  @override
  String get categoryIconKindMoney => 'المال والعمل والدراسة';

  @override
  String get categoryIconRoute => 'سفر';

  @override
  String get categoryIconAutoRickshaw => 'ركشة';

  @override
  String get categoryIconHealth => 'صحة';

  @override
  String categoryIconAdded(String name) {
    return 'تمت إضافة ‎$name. أصبحت ضمن فئات المصروف الجديد.';
  }

  @override
  String get categoryDiscardChangesTitle => 'تجاهل التغييرات؟';

  @override
  String get categoryDiscardTitle => 'تجاهل هذه الفئة؟';

  @override
  String get categoryChangesNotSaved => 'لم تُحفظ تغييراتك.';

  @override
  String get categoryEntryNotSaved => 'لم يُحفظ ما أدخلته.';

  @override
  String categoryArchiveUnderOldNameIcon(String name) {
    return 'ستُؤرشف ‎$name باسمها وأيقونتها القديمين.';
  }

  @override
  String categoryArchiveUnderOldName(String name) {
    return 'ستُؤرشف ‎$name باسمها القديم.';
  }

  @override
  String categoryArchiveUnderOldIcon(String name) {
    return 'ستُؤرشف ‎$name بأيقونتها القديمة.';
  }

  @override
  String get categoryArchiveWithoutSaving => 'أرشفة دون حفظ؟';

  @override
  String get categoryArchive => 'أرشفة';

  @override
  String categoryCanDelete(String name) {
    return 'لا يستخدم أي مصروف ‎$name، لذا يمكن حذفها.';
  }

  @override
  String categoryBuiltInArchive(String name) {
    return 'لا يمكن حذف الفئات المدمجة. الأرشفة تُخفي ‎$name عند الإضافة؛ وتحتفظ بها مصاريفها.';
  }

  @override
  String categoryUsedArchive(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'لدى ‎$name $count مصروف، لذا لا يمكن حذفها. الأرشفة تُخفيها عند الإضافة؛ وتحتفظ بها مصاريفها.',
      many:
          'لدى ‎$name $count مصروفًا، لذا لا يمكن حذفها. الأرشفة تُخفيها عند الإضافة؛ وتحتفظ بها مصاريفها.',
      few:
          'لدى ‎$name $count مصاريف، لذا لا يمكن حذفها. الأرشفة تُخفيها عند الإضافة؛ وتحتفظ بها مصاريفها.',
      two:
          'لدى ‎$name مصروفان، لذا لا يمكن حذفها. الأرشفة تُخفيها عند الإضافة؛ وتحتفظ بها مصاريفها.',
      one:
          'لدى ‎$name مصروف واحد، لذا لا يمكن حذفها. الأرشفة تُخفيها عند الإضافة؛ وتحتفظ بها مصاريفها.',
    );
    return '$_temp0';
  }

  @override
  String categoryDeleteNamed(String name) {
    return 'حذف ‎$name';
  }

  @override
  String categoryArchiveNamed(String name) {
    return 'أرشفة ‎$name';
  }

  @override
  String get categoryEdit => 'تعديل الفئة';

  @override
  String get categoryName => 'الاسم';

  @override
  String get categoryEditNameAndIcon => 'تعديل الاسم والأيقونة';

  @override
  String categoryNameOf(String name) {
    return 'اسم ‎$name';
  }

  @override
  String get categoryIcon => 'الأيقونة';

  @override
  String get categorySaveChanges => 'حفظ التغييرات';

  @override
  String get categoryAdd => 'إضافة فئة';

  @override
  String get categoryNotUsedYet => 'لم تُستخدم بعد';

  @override
  String categoryUsedBy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يستخدمها $count مصروف',
      many: 'يستخدمها $count مصروفًا',
      few: 'يستخدمها $count مصاريف',
      two: 'يستخدمها مصروفان',
      one: 'يستخدمها مصروف واحد',
    );
    return '$_temp0';
  }

  @override
  String get categoryCustomSpoken => 'مخصصة';

  @override
  String get categoryCustomBadge => 'مخصصة';

  @override
  String categoryInUse(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يستخدم $count مصروف \"‎$name\". أرشفها بدلًا من ذلك.',
      many: 'يستخدم $count مصروفًا \"‎$name\". أرشفها بدلًا من ذلك.',
      few: 'تستخدم $count مصاريف \"‎$name\". أرشفها بدلًا من ذلك.',
      two: 'يستخدم مصروفان \"‎$name\". أرشفها بدلًا من ذلك.',
      one: 'يستخدم مصروف واحد \"‎$name\". أرشفها بدلًا من ذلك.',
    );
    return '$_temp0';
  }

  @override
  String get planTabPayLater => 'ادفع لاحقًا';

  @override
  String planActiveRange(String start, String end) {
    return 'الميزانية النشطة، من ‎$start إلى ‎$end';
  }

  @override
  String planBudgetAmount(String amount) {
    return 'ميزانية ‎$amount';
  }

  @override
  String planRecorded(
    String title,
    String amount,
    String spent,
    String free,
    String daily,
  ) {
    return 'سُجّل ‎$title ‎$amount. صار المصروف ‎$spent والمتاح للصرف ‎$free. يبقى مبلغ اليوم ‎$daily.';
  }

  @override
  String planRecordedNoTitle(
    String amount,
    String spent,
    String free,
    String daily,
  ) {
    return 'سُجّل ‎$amount. صار المصروف ‎$spent والمتاح للصرف ‎$free. يبقى مبلغ اليوم ‎$daily.';
  }

  @override
  String planRecordedShort(
    String title,
    String amount,
    String spent,
    String short,
    String daily,
  ) {
    return 'سُجّل ‎$title ‎$amount. صار المصروف ‎$spent وينقص المتاح للصرف ‎$short. يبقى مبلغ اليوم ‎$daily.';
  }

  @override
  String planRecordedShortNoTitle(
    String amount,
    String spent,
    String short,
    String daily,
  ) {
    return 'سُجّل ‎$amount. صار المصروف ‎$spent وينقص المتاح للصرف ‎$short. يبقى مبلغ اليوم ‎$daily.';
  }

  @override
  String planLeftInBudget(String amount) {
    return 'تبقّى ‎$amount في هذه الميزانية';
  }

  @override
  String planOverBudget(String amount) {
    return 'تجاوز هذه الميزانية بـ ‎$amount';
  }

  @override
  String get planSpent => 'المصروف';

  @override
  String get planBillsDue => 'فواتير مستحقة';

  @override
  String get planKeptAside => 'المحجوز';

  @override
  String get planSavingsGoal => 'هدف الادخار';

  @override
  String get planFreeToSpend => 'متاح للصرف';

  @override
  String get planFreeToSpendNoBills => 'متاح للصرف، دون احتساب الفواتير';

  @override
  String get planUnavailable => 'غير متاح';

  @override
  String get planNone => 'لا شيء';

  @override
  String get planNotSet => 'غير محدد';

  @override
  String get planUnavailableLower => 'غير متاحة';

  @override
  String get planNoneLower => 'لا شيء';

  @override
  String get planNotSetLower => 'غير محدد';

  @override
  String planShort(String amount) {
    return 'ينقص ‎$amount';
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
    return 'من ‎$budget: المصروف ‎$spent، فواتير مستحقة ‎$bills، المحجوز ‎$kept، هدف الادخار ‎$savings، متاح للصرف ‎$free';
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
    return 'من ‎$budget: المصروف ‎$spent، فواتير مستحقة ‎$bills، المحجوز ‎$kept، هدف الادخار ‎$savings، متاح للصرف دون احتساب الفواتير ‎$free';
  }

  @override
  String get planHowWorkedOut => 'كيف يُحسب';

  @override
  String get planFreeToSpendADay => 'المتاح للصرف يوميًا';

  @override
  String get planNotActiveTitle => 'ليست ميزانيتك النشطة';

  @override
  String planNotActive(String active, String name) {
    return 'تتبع شاشتا اليوم والإنفاق ‎$active. اجعل ‎$name نشطة لتتبعها هناك وتضيف إليها المصاريف.';
  }

  @override
  String planNotActiveNoActive(String name) {
    return 'تتبع شاشتا اليوم والإنفاق الميزانية النشطة. اجعل ‎$name نشطة لتتبعها هناك وتضيف إليها المصاريف.';
  }

  @override
  String planDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقي $count يوم، مع اليوم',
      many: 'بقي $count يومًا، مع اليوم',
      few: 'بقيت $count أيام، مع اليوم',
      two: 'بقي يومان، مع اليوم',
      one: 'بقي يوم واحد، مع اليوم',
      zero: 'لم يبقَ أي يوم',
    );
    return '$_temp0';
  }

  @override
  String get planEditBudget => 'تعديل الميزانية';

  @override
  String get planStartNewPeriod => 'ابدأ فترة ميزانية جديدة';

  @override
  String get planPaidEarly => 'قبضت مبكرًا؟ ابدأ فترة ميزانية جديدة';

  @override
  String get planOtherBudgets => 'ميزانيات أخرى';

  @override
  String get planAllBudgets => 'كل الميزانيات';

  @override
  String get planNoOtherBudgets => 'لا توجد ميزانية أخرى جارية أو قادمة.';

  @override
  String planOtherAmount(String amount) {
    return '‎$amount، تُحسب وحدها';
  }

  @override
  String get planADay => 'يوميًا';

  @override
  String planAmountADay(String amount) {
    return '‎$amount يوميًا';
  }

  @override
  String planOwedOnTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' مستحقة على $count حساب',
      many: ' مستحقة على $count حسابًا',
      few: ' مستحقة على $count حسابات',
      two: ' مستحقة على حسابين',
      one: ' مستحقة على حساب واحد',
      zero: ' مستحقة على $count حساب',
    );
    return '$_temp0';
  }

  @override
  String planMonthMeta(String month, String added, String paid) {
    return 'في ‎$month أضفت ‎$added ودفعت ‎$paid. لا شيء متأخر.';
  }

  @override
  String planMonthMetaOverdue(
    String month,
    String added,
    String paid,
    String overdue,
  ) {
    return 'في ‎$month أضفت ‎$added ودفعت ‎$paid. ‎$overdue متأخرة.';
  }

  @override
  String get planTabsLabel => 'الحسابات';

  @override
  String get planAlreadyCountedWhenBought => 'محتسَب عند الشراء';

  @override
  String planTabKind(String category, String rhythm) {
    return '‎$category، يُسوّى ‎$rhythm';
  }

  @override
  String get planTabFoodDining => 'الطعام والمطاعم';

  @override
  String get planTabGroceries => 'البقالة';

  @override
  String get planTabShopping => 'التسوق';

  @override
  String get planTabPersonal => 'شخصي';

  @override
  String get planTabOther => 'أخرى';

  @override
  String get planRhythmWhenAsked => 'عند الطلب';

  @override
  String get planRhythmEveryDay => 'كل يوم';

  @override
  String planRhythmEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count يوم',
      many: 'كل $count يومًا',
      few: 'كل $count أيام',
      two: 'كل يومين',
      one: 'كل يوم',
      zero: 'كل $count يوم',
    );
    return '$_temp0';
  }

  @override
  String get planRhythmMonthly => 'شهريًا';

  @override
  String get planRhythmManual => 'في يوم تختاره';

  @override
  String planBranchLabel(String name) {
    return '‎$name: المستحق بترتيب التاريخ، حتى موعد التسوية';
  }

  @override
  String planFromBefore(String month) {
    return 'من قبل ‎$month';
  }

  @override
  String get planOwedAtStart => 'المستحق عند بدء الفترة';

  @override
  String planPurchaseSub(String day, String category) {
    return '‎$day، ‎$category';
  }

  @override
  String planNoPurchases(String month) {
    return 'لا مشتريات في ‎$month';
  }

  @override
  String get planNothingAdded => 'لم يُضف شيء في هذه الفترة';

  @override
  String get planSettleUp => 'تسوية';

  @override
  String planSettleUpFor(String tab) {
    return 'تسوية ‎$tab';
  }

  @override
  String planSettleUpAmount(String amount) {
    return 'تسوية ‎$amount';
  }

  @override
  String planSettleUpForAmount(String tab, String amount) {
    return 'تسوية ‎$tab، ‎$amount';
  }

  @override
  String planSettledNotice(String tab, String amount) {
    return 'سُوّي ‎$tab، ‎$amount.';
  }

  @override
  String get planPaidOff => 'مسدَّد';

  @override
  String planSettleToday(String day) {
    return '‎$day، اليوم';
  }

  @override
  String planSettleTomorrow(String day) {
    return '‎$day، غدًا';
  }

  @override
  String planSettleInDays(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$day، بعد $count يوم',
      many: '‎$day، بعد $count يومًا',
      few: '‎$day، بعد $count أيام',
      two: '‎$day، بعد يومين',
      one: '‎$day، بعد يوم',
      zero: '‎$day، بعد $count يوم',
    );
    return '$_temp0';
  }

  @override
  String planOverdue(String amount) {
    return '‎$amount متأخرة.';
  }

  @override
  String get planNoDay => 'مستحق، دون يوم للتسوية';

  @override
  String get planPayWhenAsked => 'ادفع عند الطلب';

  @override
  String get planSetDate => 'حدّد موعد التسوية التالي';

  @override
  String get planInCredit => 'رصيد لصالحك';

  @override
  String get planPaidAhead => 'مدفوع مقدمًا';

  @override
  String get planSettled => 'مُسوّى';

  @override
  String get planNothingOwed => 'لا شيء مستحق';

  @override
  String get planNewTab => 'حساب جديد';

  @override
  String get budgetStillOnDevice =>
      'لا تزال على هذا الجهاز. حاول مرة أخرى بعد قليل.';

  @override
  String budgetFailedTryAgain(String message) {
    return '‎$message حاول مرة أخرى.';
  }

  @override
  String budgetNowActive(String name) {
    return 'صارت ‎$name ميزانيتك النشطة';
  }

  @override
  String get budgetActivateFailed => 'تعذّر جعل هذه الميزانية نشطة.';

  @override
  String budgetArchiveBillsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'لن تُجنَّب $count فاتورة غير مدفوعة تُدفع منها حتى تربطها بميزانية أخرى.',
      many:
          'لن تُجنَّب $count فاتورة غير مدفوعة تُدفع منها حتى تربطها بميزانية أخرى.',
      few:
          'لن تُجنَّب $count فواتير غير مدفوعة تُدفع منها حتى تربطها بميزانية أخرى.',
      two:
          'لن تُجنَّب فاتورتان غير مدفوعتين تُدفعان منها حتى تربطهما بميزانية أخرى.',
      one:
          'لن تُجنَّب فاتورة واحدة غير مدفوعة تُدفع منها حتى تربطها بميزانية أخرى.',
      zero:
          'لن تُجنَّب $count فاتورة غير مدفوعة تُدفع منها حتى تربطها بميزانية أخرى.',
    );
    return '$_temp0';
  }

  @override
  String get budgetArchiveTitle => 'أرشفة هذه الميزانية؟';

  @override
  String budgetArchiveMessage(String name) {
    return 'ستُؤرشف «‎$name»، وتبقى مصاريفها.';
  }

  @override
  String get budgetArchive => 'أرشفة';

  @override
  String get budgetUnarchive => 'إلغاء الأرشفة';

  @override
  String get budgetArchived => 'أُرشفت الميزانية';

  @override
  String budgetArchivedSwitched(String name) {
    return 'أُرشفت الميزانية. صارت ‎$name نشطة الآن.';
  }

  @override
  String get budgetArchiveFailed => 'تعذّرت أرشفة الميزانية.';

  @override
  String budgetUnarchived(String name) {
    return 'أُلغيت أرشفة ‎$name';
  }

  @override
  String get budgetUnarchiveFailed => 'تعذّر إلغاء أرشفة الميزانية.';

  @override
  String budgetCopyName(String name) {
    return '‎$name (نسخة)';
  }

  @override
  String budgetCreatedNamed(String name) {
    return 'أُنشئت «‎$name»';
  }

  @override
  String get budgetDuplicateFailed => 'تعذّر نسخ الميزانية.';

  @override
  String budgetDeleteTabsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'ستُزال $count عملية شراء من حسابات الدفع لاحقًا؛ وأي مبلغ دُفع عنها ينتقل إلى مشتريات أخرى أو يبقى رصيدًا.',
      many:
          'ستُزال $count عملية شراء من حسابات الدفع لاحقًا؛ وأي مبلغ دُفع عنها ينتقل إلى مشتريات أخرى أو يبقى رصيدًا.',
      few:
          'ستُزال $count عمليات شراء من حسابات الدفع لاحقًا؛ وأي مبلغ دُفع عنها ينتقل إلى مشتريات أخرى أو يبقى رصيدًا.',
      two:
          'ستُزال عمليتا شراء من حسابات الدفع لاحقًا؛ وأي مبلغ دُفع عنهما ينتقل إلى مشتريات أخرى أو يبقى رصيدًا.',
      one:
          'ستُزال عملية شراء واحدة من حساب الدفع لاحقًا؛ وأي مبلغ دُفع عنها ينتقل إلى مشتريات أخرى أو يبقى رصيدًا.',
      zero:
          'ستُزال $count عملية شراء من حسابات الدفع لاحقًا؛ وأي مبلغ دُفع عنها ينتقل إلى مشتريات أخرى أو يبقى رصيدًا.',
    );
    return '$_temp0';
  }

  @override
  String budgetDeleteBillsLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستصبح $count فاتورة تُدفع منها غير مربوطة.',
      many: 'ستصبح $count فاتورة تُدفع منها غير مربوطة.',
      few: 'ستصبح $count فواتير تُدفع منها غير مربوطة.',
      two: 'ستصبح فاتورتان تُدفعان منها غير مربوطتين.',
      one: 'ستصبح فاتورة واحدة تُدفع منها غير مربوطة.',
      zero: 'ستصبح $count فاتورة تُدفع منها غير مربوطة.',
    );
    return '$_temp0';
  }

  @override
  String get budgetDeleteNoNext =>
      'لن تكون في الرئيسية ميزانية حتى تُنشئ واحدة.';

  @override
  String budgetDeleteSwitchTo(String name) {
    return 'ستنتقل الرئيسية إلى «‎$name».';
  }

  @override
  String get budgetDeleted => 'حُذفت الميزانية';

  @override
  String budgetDeletedSwitched(String name) {
    return 'حُذفت الميزانية. صارت ‎$name نشطة الآن.';
  }

  @override
  String get budgetDeleteFailed => 'تعذّر حذف الميزانية.';

  @override
  String get budgetMoreActions => 'إجراءات أخرى';

  @override
  String get budgetDuplicate => 'نسخ';

  @override
  String get budgetReferenceTitle => 'عشاء';

  @override
  String get budgetMakeActiveSpoken => 'اجعل هذه الميزانية النشطة';

  @override
  String get budgetAddExpense => 'أضف مصروفًا';

  @override
  String get budgetLoadFailedTitle => 'تعذّر تحميل هذه الميزانية';

  @override
  String get budgetNotFound => 'الميزانية غير موجودة';

  @override
  String get budgetNotFoundMessage => 'ربما حُذفت.';

  @override
  String get budgetBackToBudgets => 'العودة إلى الميزانيات';

  @override
  String get budgetArchiveActiveTitle => 'أرشفة ميزانيتك النشطة؟';

  @override
  String budgetArchiveActiveMessage(String name) {
    return 'ستُؤرشف «‎$name»، وتبقى مصاريفها. تظل شاشتا اليوم والإنفاق تتبعانها حتى تختار ميزانية أخرى، ولا تعرض شاشة اليوم الصرف الآمن اليوم لميزانية مؤرشفة.';
  }

  @override
  String budgetArchiveAndSwitch(String name) {
    return 'أرشفة والانتقال إلى ‎$name';
  }

  @override
  String get budgetDuplicateTitle => 'نسخ الميزانية';

  @override
  String get budgetDuplicateNameLabel => 'اسم الميزانية الجديدة';

  @override
  String budgetDuplicateSameDates(String dates) {
    return 'التواريخ نفسها: ‎$dates. للمتابعة بعد انتهائها، استخدم «ابدأ فترة ميزانية جديدة» بدلًا من ذلك.';
  }

  @override
  String get budgetStartTodayInstead => 'ابدأها اليوم بدلًا من ذلك';

  @override
  String budgetUnderAtClose(String amount) {
    return 'أقل من الحد بـ ‎$amount عند الإغلاق';
  }

  @override
  String budgetOverAtClose(String amount) {
    return 'تجاوز الحد بـ ‎$amount عند الإغلاق';
  }

  @override
  String get budgetAverageADay => 'المتوسط اليومي';

  @override
  String get budgetNotLinked => 'غير مربوطة';

  @override
  String get budgetTodaysSafe => 'الصرف الآمن اليوم';

  @override
  String budgetRan(String dates) {
    return 'استمرت ‎$dates.';
  }

  @override
  String budgetStartsIn(String when, String range) {
    return 'تبدأ ‎$when. تستمر ‎$range.';
  }

  @override
  String budgetOverIts(String days) {
    return 'على مدى ‎$days';
  }

  @override
  String budgetNextWithSetAsides(
    String next,
    String amount,
    String owner,
    String name,
  ) {
    return '‎$next: ‎$amount، مع مبالغ ‎$name المجنّبة وفواتيرها غير المدفوعة.';
  }

  @override
  String budgetNextWithBills(
    String next,
    String amount,
    String owner,
    String name,
  ) {
    return '‎$next: ‎$amount، مع فواتير ‎$name غير المدفوعة.';
  }

  @override
  String get budgetStartsTodayUnless => 'تبدأ اليوم ما لم تختر يومًا آخر.';

  @override
  String get budgetYouPickStart => 'أنت تختار متى تبدأ.';

  @override
  String budgetFreeFrom(String amount, String date) {
    return '‎$amount متاحة للصرف من ‎$date';
  }

  @override
  String budgetTodayFollows(String name, String day) {
    return 'تتبع شاشة اليوم ‎$name من ‎$day.';
  }

  @override
  String budgetStartsOn(String name, String day) {
    return 'تبدأ ‎$name في ‎$day.';
  }

  @override
  String budgetStaysUntilEnds(String active, String name, String day) {
    return 'تبقى ‎$active نشطة حتى تنتهي. تتبع شاشة اليوم ‎$name من ‎$day.';
  }

  @override
  String budgetStaysActive(String active) {
    return 'تبقى ‎$active ميزانيتك النشطة.';
  }

  @override
  String budgetBillOnDate(String title, String date) {
    return '‎$title ‎$date';
  }

  @override
  String budgetNotLinkedSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فاتورة، غير مُجنَّبة',
      many: '$count فاتورة، غير مُجنَّبة',
      few: '$count فواتير، غير مُجنَّبة',
      two: 'فاتورتان، غير مُجنَّبتين',
      one: 'فاتورة واحدة، غير مُجنَّبة',
      zero: '$count فاتورة، غير مُجنَّبة',
    );
    return '$_temp0';
  }

  @override
  String budgetFirstDaySub(String date) {
    return 'في ‎$date، ما لم يتغير شيء قبل ذلك';
  }

  @override
  String budgetClosedTrackOver(
    String budget,
    String spent,
    String left,
    String name,
  ) {
    return 'من ‎$budget: المصروف ‎$spent، ثم تجاوز بـ ‎$left عند إغلاق ‎$name';
  }

  @override
  String budgetClosedTrackLeft(
    String budget,
    String spent,
    String left,
    String name,
  ) {
    return 'من ‎$budget: المصروف ‎$spent، ثم تبقّى ‎$left عند إغلاق ‎$name';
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
    return 'من ‎$budget، ابتداءً من ‎$date: فواتير مستحقة ‎$bills، المحجوز ‎$kept، هدف الادخار ‎$savings، ثم ‎$free متاحة للصرف، مرسومة بخط متقطع لأنها لم تبدأ';
  }

  @override
  String get budgetForecastNotRunning => 'يبدأ التوقع حين تبدأ الميزانية.';

  @override
  String budgetStartsDay(String date) {
    return 'تبدأ ‎$date';
  }

  @override
  String budgetEndedDay(String date) {
    return 'انتهت ‎$date';
  }

  @override
  String get budgetArchivedLabel => 'مؤرشفة';

  @override
  String get budgetCantWorkOut => 'يتعذّر حسابه';

  @override
  String get budgetSomeCant => 'يتعذّر حساب بعض الأرقام';

  @override
  String get budgetTryingAgain => 'جارٍ المحاولة مرة أخرى…';

  @override
  String budgetTriedAt(String time) {
    return 'أُعيدت المحاولة الساعة ‎$time. لا يزال يتعذّر الحساب.';
  }

  @override
  String budgetCantWorkOutWhy(String owner, String name) {
    return 'الفواتير المستحقة والمتاح للصرف والصرف الآمن اليوم تحتاج إلى أرقام ‎$name، وتعذّرت قراءتها. الباقي هو ما سُجّل.';
  }

  @override
  String budgetRanFromTo(String start, String end) {
    return 'استمرت من ‎$start إلى ‎$end';
  }

  @override
  String budgetRunsFromTo(String start, String end) {
    return 'تستمر من ‎$start إلى ‎$end';
  }

  @override
  String budgetFromTo(String start, String end) {
    return 'من ‎$start إلى ‎$end';
  }

  @override
  String budgetExpenseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف',
      many: '$count مصروفًا',
      few: '$count مصاريف',
      two: 'مصروفان',
      one: 'مصروف واحد',
      zero: '$count مصروف',
    );
    return '$_temp0';
  }

  @override
  String get budgetNothingSetAside => 'لا يُجنَّب منها شيء.';

  @override
  String budgetExpensesKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تبقى مصاريفها الـ$count ولا يُجنَّب منها شيء.',
      many: 'تبقى مصاريفها الـ$count ولا يُجنَّب منها شيء.',
      few: 'تبقى مصاريفها الـ$count ولا يُجنَّب منها شيء.',
      two: 'يبقى مصروفاها ولا يُجنَّب منها شيء.',
      one: 'يبقى مصروفها الوحيد ولا يُجنَّب منها شيء.',
      zero: 'تبقى مصاريفها الـ$count ولا يُجنَّب منها شيء.',
    );
    return '$_temp0';
  }

  @override
  String get budgetUnarchiveToRecord => 'ألغِ أرشفتها لتسجّل المصاريف مجددًا.';

  @override
  String get budgetReportsKeepsIt => 'تحفظها التقارير ضمن الميزانيات السابقة.';

  @override
  String budgetUnarchiveName(String name) {
    return 'إلغاء أرشفة ‎$name';
  }

  @override
  String budgetSeeInReports(String name) {
    return 'اعرض ‎$name في التقارير';
  }

  @override
  String budgetTrackOver(String budget, String spent, String left) {
    return 'من ‎$budget: المصروف ‎$spent، ثم تجاوز بـ ‎$left';
  }

  @override
  String budgetTrackLeft(String budget, String spent, String left) {
    return 'من ‎$budget: المصروف ‎$spent، ثم تبقّى ‎$left';
  }

  @override
  String budgetUnknownTrack(
    String budget,
    String spent,
    String kept,
    String savings,
  ) {
    return 'من ‎$budget: المصروف ‎$spent، المحجوز ‎$kept، هدف الادخار ‎$savings. يتعذّر حساب الفواتير المستحقة والمتاح للصرف';
  }

  @override
  String get budgetFormNewTitle => 'ميزانية جديدة';

  @override
  String get budgetFormNextTitle => 'الفترة التالية';

  @override
  String get budgetFormName => 'الاسم';

  @override
  String get budgetFormNameHint => 'مثل: شخصية، رحلة، زفاف';

  @override
  String get budgetFormTotal => 'المبلغ الإجمالي';

  @override
  String get budgetFormDaily => 'المبلغ اليومي';

  @override
  String get budgetFormByDay => 'احسبها من مبلغ يومي';

  @override
  String get budgetFormByTotal => 'أدخل الإجمالي بدلًا من ذلك';

  @override
  String get budgetFormSavedAsTotal => 'تُحفظ كمبلغ الميزانية';

  @override
  String get budgetFormDates => 'التواريخ';

  @override
  String get budgetFormStarts => 'تبدأ';

  @override
  String get budgetFormEnds => 'تنتهي';

  @override
  String get budgetFormTo => 'إلى';

  @override
  String get budgetFormSetAsideHint =>
      'كلاهما اختياري. يُجنَّبان أولًا، فلا يدخلان في المبلغ اليومي.';

  @override
  String get budgetFormLook => 'المظهر والملاحظات';

  @override
  String get budgetFormLookHint =>
      'اختياري. يساعدك على التمييز بين الميزانيات في القوائم.';

  @override
  String get budgetFormNotes => 'ملاحظات';

  @override
  String get budgetFormNotesHint => 'أي شيء تريد تذكّره عن هذه الميزانية';

  @override
  String get budgetFormCreate => 'أنشئ الميزانية';

  @override
  String get budgetFormSave => 'احفظ التغييرات';

  @override
  String budgetFormDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم، مع الأول والأخير',
      many: '$count يومًا، مع الأول والأخير',
      few: '$count أيام، مع الأول والأخير',
      two: 'يومان، مع الأول والأخير',
      one: 'يوم واحد',
      zero: '$count يوم، مع الأول والأخير',
    );
    return '$_temp0';
  }

  @override
  String budgetFormDaysLike(String days, String name) {
    return '‎$days، مثل ‎$name';
  }

  @override
  String budgetFormRestartedSame(int count, String name, String passed) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'من اليوم، بطول ‎$name: $count يوم. تواريخها التالية، ‎$passed، قد مضت.',
      many:
          'من اليوم، بطول ‎$name: $count يومًا. تواريخها التالية، ‎$passed، قد مضت.',
      few:
          'من اليوم، بطول ‎$name: $count أيام. تواريخها التالية، ‎$passed، قد مضت.',
      two: 'من اليوم، بطول ‎$name: يومان. تواريخها التالية، ‎$passed، قد مضت.',
      one:
          'من اليوم، بطول ‎$name: يوم واحد. تواريخها التالية، ‎$passed، قد مضت.',
      zero:
          'من اليوم، بطول ‎$name: $count يوم. تواريخها التالية، ‎$passed، قد مضت.',
    );
    return '$_temp0';
  }

  @override
  String budgetFormRestartedMonth(String name, String passed) {
    return 'من اليوم، لمدة شهر، مثل ‎$name. تواريخها التالية، ‎$passed، قد مضت.';
  }

  @override
  String budgetFormCopiedFrom(String name) {
    return 'منسوخة من ‎$name: المبلغ والعملة والمبالغ المجنّبة والمظهر. تبدأ التواريخ من نهايتها.';
  }

  @override
  String budgetFormCopiedFromToday(String name) {
    return 'منسوخة من ‎$name: المبلغ والعملة والمبالغ المجنّبة والمظهر. تبدأ التواريخ اليوم.';
  }

  @override
  String budgetFormIconName(String name) {
    return 'أيقونة ‎$name';
  }

  @override
  String budgetFormColourName(String name) {
    return 'اللون ‎$name';
  }

  @override
  String get budgetFormANote => 'ملاحظة';

  @override
  String get budgetFormLookNothing => 'لا أيقونة ولا لون ولا ملاحظة';

  @override
  String budgetFormSameAs(String name, String what) {
    return 'مثل ‎$name: ‎$what';
  }

  @override
  String get budgetFormRegionLabel => 'ما تمنحه هذه الميزانية';

  @override
  String get budgetFormKickerAfter => 'الصرف الآمن اليوم بعد الحفظ';

  @override
  String get budgetFormKickerFirstDay => 'الصرف الآمن في يومها الأول';

  @override
  String get budgetFormTodayWord => 'اليوم';

  @override
  String budgetFormFigureToday(String amount) {
    return '‎$amount اليوم';
  }

  @override
  String get budgetFormLeftToday => 'المتبقي اليوم';

  @override
  String budgetFormAbout(String amount) {
    return 'نحو ‎$amount';
  }

  @override
  String budgetFormWas(String amount) {
    return 'كان ‎$amount';
  }

  @override
  String get budgetFormWaitAmount =>
      'أضف المبلغ لترى ما تمنحه هذه الميزانية يوميًا.';

  @override
  String get budgetFormWaitDates => 'اختر نهاية بعد البداية لتراه.';

  @override
  String get budgetFormWaitCurrency => 'يظهر حين يمكن حفظ العملة.';

  @override
  String get budgetFormCantWorkOut =>
      'يتعذّر حساب الصرف الآمن اليوم لهذه الميزانية الآن.';

  @override
  String get budgetFormBillsUnavailable =>
      'تعذّرت قراءة الفواتير، لذا لم يُجنَّب منها شيء هنا بعد.';

  @override
  String budgetFormFreeOver(String amount, String days) {
    return '‎$amount متاحة للصرف على مدى ‎$days';
  }

  @override
  String budgetFormDraftTrack(String track, String days) {
    return '‎$track، على مدى ‎$days، علامة لكل يوم';
  }

  @override
  String get budgetFormArchived =>
      'مؤرشفة، لذا لا صرف آمن لها اليوم. ألغِ أرشفتها لتسجّل المصاريف مجددًا.';

  @override
  String budgetFormEnded(String date) {
    return 'انتهت ‎$date، لذا لا صرف آمن لها اليوم.';
  }

  @override
  String budgetFormNotLinkedOne(String bill, String date) {
    return '‎$bill، المستحقة ‎$date، لا تجنّبها أي ميزانية. اربطها من الخطة ← الفواتير إن كانت هذه الميزانية ستدفعها.';
  }

  @override
  String budgetFormNotLinkedMany(String bills) {
    return '‎$bills تقع ضمن تواريخها. لا تجنّبها أي ميزانية بعد، لذا لا تُخصم من هذا المبلغ.';
  }

  @override
  String get budgetFormStartsTodayActive =>
      'تبدأ اليوم، لذا تصبح ميزانيتك النشطة.';

  @override
  String get budgetFormRunsTodayActive =>
      'تعمل اليوم، لذا تصبح ميزانيتك النشطة.';

  @override
  String get budgetFormNoneRunsActive =>
      'لا ميزانية تعمل اليوم، لذا تصبح ميزانيتك النشطة.';

  @override
  String budgetFormStaysForNow(String day, String active) {
    return 'تبدأ ‎$day، لذا تبقى ‎$active ميزانيتك النشطة حاليًا.';
  }

  @override
  String budgetFormStaysThisBudget(String day, String active) {
    return 'تبدأ ‎$day، لذا تبقى ‎$active ميزانيتك النشطة. يمكنك جعل هذه الميزانية نشطة حينها.';
  }

  @override
  String budgetFormStaysMakeActive(String day, String active, String name) {
    return 'تبدأ ‎$day، لذا تبقى ‎$active ميزانيتك النشطة. يمكنك جعل ‎$name نشطة حينها.';
  }

  @override
  String get budgetFormCurrencyLocked => 'لا يمكن تغيير العملة';

  @override
  String get budgetFormRelabelTitle => 'تحتفظ المصاريف بمبالغها';

  @override
  String get budgetFormBillsLeftOut => 'بعض الفواتير مستبعدة';

  @override
  String get budgetFormNotTodayTitle => 'لن تعمل هذه الميزانية اليوم';

  @override
  String get budgetFormNotTodayBody =>
      'إنها ميزانيتك النشطة، لذا لن يظهر في الرئيسية صرف آمن اليوم حتى تعمل ميزانية اليوم.';

  @override
  String get budgetFormExcludedBody =>
      'تبقى في هذه الميزانية لكنها لن تُحسب في المصروف ولا المتبقي في هذه الميزانية ولا الصرف الآمن اليوم.';

  @override
  String budgetFormDateSpoken(String label, String date) {
    return '‎$label ‎$date. تغيير';
  }

  @override
  String budgetFormDateSpokenError(String label, String date, String error) {
    return '‎$label ‎$date. ‎$error تغيير';
  }

  @override
  String get budgetFormDiscardChanges => 'تجاهل التغييرات؟';

  @override
  String get budgetFormDiscardNew => 'تجاهل هذه الميزانية؟';

  @override
  String get budgetFormChangesNotSaved => 'لم تُحفظ تغييراتك.';

  @override
  String get budgetFormEntryNotSaved => 'لم يُحفظ ما أدخلته.';

  @override
  String budgetFormRelabelAll(String currency) {
    return 'تحتفظ مصاريف هذه الميزانية بمبالغها وستُحسب بـ ‎$currency. لا يُحوَّل شيء.';
  }

  @override
  String budgetFormRelabel(int count, String currency) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'تحتفظ مصاريف هذه الميزانية الـ$count بمبالغها وستُحسب بـ ‎$currency. لا يُحوَّل شيء.',
      many:
          'تحتفظ مصاريف هذه الميزانية الـ$count بمبالغها وستُحسب بـ ‎$currency. لا يُحوَّل شيء.',
      few:
          'تحتفظ مصاريف هذه الميزانية الـ$count بمبالغها وستُحسب بـ ‎$currency. لا يُحوَّل شيء.',
      two:
          'يحتفظ مصروفا هذه الميزانية بمبلغيهما وسيُحسبان بـ ‎$currency. لا يُحوَّل شيء.',
      one:
          'يحتفظ المصروف الوحيد في هذه الميزانية بمبلغه وسيُحسب بـ ‎$currency. لا يُحوَّل شيء.',
      zero:
          'تحتفظ مصاريف هذه الميزانية الـ$count بمبالغها وستُحسب بـ ‎$currency. لا يُحوَّل شيء.',
    );
    return '$_temp0';
  }

  @override
  String budgetFormChangeCurrencyTitle(String currency) {
    return 'تغيير العملة إلى ‎$currency؟';
  }

  @override
  String budgetFormChangeCurrencyMessage(
    String relabel,
    String example,
    String after,
    String from,
    String currency,
  ) {
    return '‎$relabel مصروف بقيمة ‎$example سيظهر ‎$after. لتبقى هذه المبالغ بـ ‎$from، ابدأ ميزانية جديدة بـ ‎$currency بدلًا من ذلك.';
  }

  @override
  String get budgetFormChangeCurrency => 'تغيير العملة';

  @override
  String budgetFormKeepCurrency(String currency) {
    return 'إبقاء ‎$currency';
  }

  @override
  String budgetFormSumDaily(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$amount يوميًا × $count يوم',
      many: '‎$amount يوميًا × $count يومًا',
      few: '‎$amount يوميًا × $count أيام',
      two: '‎$amount يوميًا × يومين',
      one: '‎$amount يوميًا × يوم واحد',
      zero: '‎$amount يوميًا × $count يوم',
    );
    return '$_temp0';
  }

  @override
  String budgetFormSumKept(String amount) {
    return '‎$amount محجوزة';
  }

  @override
  String budgetFormSumSavings(String amount) {
    return '‎$amount ادخار';
  }

  @override
  String budgetFormOutsideDates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف خارج هذه التواريخ',
      many: '$count مصروفًا خارج هذه التواريخ',
      few: '$count مصاريف خارج هذه التواريخ',
      two: 'مصروفان خارج هذه التواريخ',
      one: 'مصروف واحد خارج هذه التواريخ',
      zero: '$count مصروف خارج هذه التواريخ',
    );
    return '$_temp0';
  }

  @override
  String budgetFormSetAsideAll(String total, String of) {
    return 'معًا تجنّبان ‎$total من ‎$of، فلن يبقى شيء متاح للصرف.';
  }

  @override
  String budgetFormBillsOtherCurrency(int count, String codes) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فاتورة مربوطة بـ ‎$codes ولن تُحسب حتى تحدّثها.',
      many: '$count فاتورة مربوطة بـ ‎$codes ولن تُحسب حتى تحدّثها.',
      few: '$count فواتير مربوطة بـ ‎$codes ولن تُحسب حتى تحدّثها.',
      two: 'فاتورتان مربوطتان بـ ‎$codes ولن تُحسبا حتى تحدّثهما.',
      one: 'فاتورة مربوطة واحدة بـ ‎$codes ولن تُحسب حتى تحدّثها.',
      zero: '$count فاتورة مربوطة بـ ‎$codes ولن تُحسب حتى تحدّثها.',
    );
    return '$_temp0';
  }

  @override
  String get budgetFormStartDateHelp => 'تاريخ بدء الميزانية';

  @override
  String get budgetFormEndDateHelp => 'تاريخ انتهاء الميزانية';

  @override
  String budgetFormKeepCurrencyToSave(String currency) {
    return 'أبقِ هذه الميزانية بـ ‎$currency لتحفظها.';
  }

  @override
  String get budgetFormCreatedActive => 'أُنشئت الميزانية وصارت نشطة';

  @override
  String get budgetFormUpdated => 'حُدّثت الميزانية';

  @override
  String get budgetFormCreated => 'أُنشئت الميزانية';

  @override
  String get budgetFormSaveFailed => 'تعذّر حفظ تغييراتك. حاول مرة أخرى.';

  @override
  String get budgetFormCreateFailed => 'تعذّر إنشاء الميزانية. حاول مرة أخرى.';

  @override
  String budgetFormActivateFailed(String name) {
    return 'تعذّر جعل ‎$name نشطة. حاول مرة أخرى من تفاصيلها.';
  }

  @override
  String get budgetFormOpenFailed => 'تعذّر فتح هذه الميزانية';

  @override
  String get budgetFormStartBudget => 'ابدأ الميزانية';

  @override
  String budgetFormStartNamed(String name) {
    return 'ابدأ ‎$name';
  }

  @override
  String get budgetFormCurrencySheet => 'عملة هذه الميزانية';

  @override
  String get budgetFormNothingFree => 'لا شيء متاح للصرف';

  @override
  String get budgetNewChangeAmount => 'تغيير المبلغ أو المبالغ المجنّبة';

  @override
  String get budgetNewBillsSetAside => 'فواتير مُجنَّبة';

  @override
  String get budgetNewUnavailable =>
      'تعذّر حساب الفترة الجديدة. حاول مرة أخرى بعد قليل.';

  @override
  String budgetNewAskStarts(String name, String date) {
    return 'تبدأ ‎$name في ‎$date. متى تبدأ الفترة الجديدة؟';
  }

  @override
  String budgetNewAskEnded(String name, String date) {
    return 'انتهت ‎$name في ‎$date. متى تبدأ الفترة الجديدة؟';
  }

  @override
  String budgetNewAskRuns(String name, String date) {
    return 'تستمر ‎$name حتى ‎$date. متى تبدأ الفترة الجديدة؟';
  }

  @override
  String budgetNewAfter(String name, String date) {
    return 'بعد ‎$name، ‎$date';
  }

  @override
  String budgetNewToday(String date) {
    return 'اليوم، ‎$date';
  }

  @override
  String budgetNewFromDayAfter(String date, String name) {
    return 'من ‎$date، اليوم التالي لـ ‎$name';
  }

  @override
  String budgetNewAsPlanned(String date) {
    return 'في ‎$date، كما هو مخطط';
  }

  @override
  String budgetNewKeepsLast(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تحتفظ ‎$name بآخر $count يوم.',
      many: 'تحتفظ ‎$name بآخر $count يومًا.',
      few: 'تحتفظ ‎$name بآخر $count أيام.',
      two: 'تحتفظ ‎$name بآخر يومين.',
      one: 'تحتفظ ‎$name بيومها الأخير.',
      zero: 'تحتفظ ‎$name بآخر $count يوم.',
    );
    return '$_temp0';
  }

  @override
  String budgetNewEndsEarly(String name, String date, String next) {
    return 'تنتهي ‎$name في ‎$date. أي شيء تضيفه اليوم يذهب إلى ‎$next.';
  }

  @override
  String budgetNewEndsEarlyLeft(
    String name,
    String date,
    String left,
    String next,
  ) {
    return 'تنتهي ‎$name في ‎$date ويتبقى ‎$left. أي شيء تضيفه اليوم يذهب إلى ‎$next.';
  }

  @override
  String budgetNewEndsEarlyOver(
    String name,
    String date,
    String left,
    String next,
  ) {
    return 'تنتهي ‎$name في ‎$date متجاوزة بـ ‎$left. أي شيء تضيفه اليوم يذهب إلى ‎$next.';
  }

  @override
  String budgetNewCoversSince(String name) {
    return 'تغطي الأيام منذ انتهاء ‎$name.';
  }

  @override
  String budgetNewRuns(String start, String end) {
    return 'تستمر ‎$start – ‎$end.';
  }

  @override
  String budgetNewNothingChanges(String date) {
    return 'لا شيء يتغير. تبدأ في ‎$date.';
  }

  @override
  String budgetNewDayAfterEnded(String name) {
    return 'اليوم التالي لانتهاء ‎$name.';
  }

  @override
  String budgetNewSetUpFor(String name, String date) {
    return 'جهّز ‎$name لـ ‎$date';
  }

  @override
  String budgetNewStartToday(String name) {
    return 'ابدأ ‎$name اليوم';
  }

  @override
  String budgetNewKeep(String date) {
    return 'أبقِ ‎$date';
  }

  @override
  String budgetNewMonthAfter(String name) {
    return 'الشهر التالي لـ ‎$name';
  }

  @override
  String budgetNewSameSetAsides(String name) {
    return 'المبالغ المجنّبة نفسها كـ ‎$name';
  }

  @override
  String budgetNewSameAs(String name) {
    return 'مثل ‎$name';
  }

  @override
  String budgetNewSpan(String start, String end) {
    return '‎$start – ‎$end';
  }

  @override
  String budgetNewOnDay(String date) {
    return 'في ‎$date';
  }

  @override
  String budgetNewFigureSpoken(String label, String figure, String when) {
    return '‎$label ‎$figure ‎$when';
  }

  @override
  String budgetNewSetUp(String name, String date) {
    return 'جُهّزت ‎$name لـ ‎$date.';
  }

  @override
  String get budgetTargetAboveZero => 'أدخل مبلغًا أكبر من صفر.';

  @override
  String budgetTargetBelowMax(String max) {
    return 'يجب أن يكون مبلغ الميزانية أقل من ‎$max.';
  }

  @override
  String get budgetTargetZeroOrMore => 'أدخل مبلغًا يساوي صفرًا أو أكثر.';

  @override
  String budgetTargetNotAboveBudget(String amount) {
    return 'لا يمكن أن يزيد على مبلغ الميزانية، ‎$amount.';
  }

  @override
  String get budgetTargetSaved => 'حُدّث الصرف الآمن اليوم.';

  @override
  String budgetTargetSavedToday(String today) {
    return 'حُدّث الصرف الآمن اليوم. اليوم ‎$today.';
  }

  @override
  String budgetTargetSavedTomorrow(String today, String tomorrow) {
    return 'حُدّث الصرف الآمن اليوم. اليوم ‎$today، ومن الغد نحو ‎$tomorrow.';
  }

  @override
  String get budgetTargetNoChange => 'لا تغيير';

  @override
  String budgetTargetUpADay(String amount) {
    return '+‎$amount يوميًا';
  }

  @override
  String budgetTargetDownADay(String amount) {
    return '−‎$amount يوميًا';
  }

  @override
  String budgetTargetMoreFromTomorrow(String amount) {
    return '‎$amount أكثر يوميًا من الغد';
  }

  @override
  String budgetTargetLessFromTomorrow(String amount) {
    return '‎$amount أقل يوميًا من الغد';
  }

  @override
  String get budgetTargetSavingsHelp =>
      'المال الذي تريد أن يبقى دون صرف في النهاية';

  @override
  String get budgetTargetKeptHelp => 'مال في هذه الميزانية لا تريد احتسابه';

  @override
  String get budgetTargetAmount => 'مبلغ الميزانية';

  @override
  String budgetTargetWas(String amount) {
    return 'كان ‎$amount';
  }

  @override
  String get budgetTargetEndDate => 'تاريخ الانتهاء';

  @override
  String budgetTargetEndWas(String date, String was) {
    return '‎$date، كان ‎$was';
  }

  @override
  String budgetTargetEndMoreDays(String date) {
    return '‎$date · أيام أكثر تعني مبلغًا أقل اليوم';
  }

  @override
  String get budgetTargetSaveFailed => 'تعذّر حفظ التغيير';

  @override
  String get budgetTargetNumbersKept => 'أرقامك لا تزال هنا. حاول مرة أخرى.';

  @override
  String get budgetTargetApplying => 'جارٍ التطبيق…';

  @override
  String get budgetTargetTitle => 'تغيير الصرف الآمن اليوم';

  @override
  String get budgetTargetOverBudgetTail => '، تجاوز الميزانية';

  @override
  String budgetTargetRowSame(String label, String amount) {
    return '‎$label: ‎$amount، دون تغيير';
  }

  @override
  String budgetTargetRowChange(String label, String from, String to) {
    return '‎$label: من ‎$from إلى ‎$to';
  }

  @override
  String budgetTargetRowChangeOver(String label, String from, String to) {
    return '‎$label: من ‎$from إلى ‎$to، تجاوز الميزانية';
  }

  @override
  String get budgetTargetFromTomorrow => 'من الغد';

  @override
  String get budgetTargetADay => 'يوميًا';

  @override
  String get budgetIconPersonal => 'شخصية';

  @override
  String get budgetIconFamily => 'العائلة';

  @override
  String get budgetIconVacation => 'إجازة';

  @override
  String get budgetIconWedding => 'زفاف';

  @override
  String get budgetIconBusiness => 'عمل';

  @override
  String get budgetIconTravel => 'سفر';

  @override
  String get budgetIconHome => 'المنزل';

  @override
  String get budgetColourPlum => 'برقوقي';

  @override
  String get budgetColourBerry => 'توتي';

  @override
  String get budgetColourBrown => 'بني';

  @override
  String get budgetColourMoss => 'طحلبي';

  @override
  String get budgetColourPetrol => 'بترولي';

  @override
  String get budgetColourSlate => 'رمادي أردوازي';

  @override
  String get budgetLastDay => 'اليوم الأخير';

  @override
  String budgetDaysMoreEach(String amount) {
    return '‎+$amount لكل يوم';
  }

  @override
  String budgetDaysLessEach(String amount) {
    return '‎−$amount لكل يوم';
  }

  @override
  String budgetDaysMoreEachSpoken(String amount) {
    return '‎$amount زيادة لكل يوم';
  }

  @override
  String budgetDaysLessEachSpoken(String amount) {
    return '‎$amount أقل لكل يوم';
  }

  @override
  String budgetDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقي $count يوم',
      many: 'بقي $count يومًا',
      few: 'بقيت $count أيام',
      two: 'بقي يومان',
      one: 'بقي يوم واحد',
      zero: 'لم يبقَ أي يوم',
    );
    return '$_temp0';
  }

  @override
  String budgetAlreadyRunning(String name, String dates) {
    return '‎$name جارية بالفعل، ‎$dates.';
  }

  @override
  String budgetCarriesOn(String name, String dates) {
    return 'تكمل ‎$name بعدها، ‎$dates.';
  }

  @override
  String budgetOpenNamed(String name) {
    return 'افتح ‎$name';
  }

  @override
  String budgetOverOf(String amount, String total) {
    return 'تجاوز ‎$total بـ ‎$amount';
  }

  @override
  String budgetLeftOf(String amount, String total) {
    return 'تبقّى ‎$amount من ‎$total';
  }

  @override
  String get budgetCarryOnHint =>
      'ابدأ فترة ميزانية جديدة لتكمل بالمبلغ والمبالغ المجنّبة نفسها.';

  @override
  String budgetEndedOn(String name, String date) {
    return 'انتهت ‎$name في ‎$date';
  }

  @override
  String get budgetNoSafeUntilRuns =>
      'لا تعرض شاشة اليوم الصرف الآمن اليوم حتى تعمل ميزانية اليوم.';

  @override
  String get budgetRowToSpend => 'للصرف';

  @override
  String get budgetRowOver => 'تجاوز';

  @override
  String get budgetRowLeft => 'متبقٍ';

  @override
  String budgetRowToSpendSpoken(String amount) {
    return '‎$amount للصرف';
  }

  @override
  String budgetRowOverSpoken(String amount) {
    return 'تجاوز بـ ‎$amount';
  }

  @override
  String budgetRowLeftSpoken(String amount) {
    return 'تبقّى ‎$amount';
  }

  @override
  String get budgetActive => 'نشطة';

  @override
  String get budgetActiveNotStarted => 'نشطة، لم تبدأ';

  @override
  String get budgetActiveEnded => 'نشطة، انتهت';

  @override
  String get budgetActiveArchived => 'نشطة، مؤرشفة';

  @override
  String budgetRowMeta(String dates, String when) {
    return '‎$dates، ‎$when';
  }

  @override
  String get budgetListStillOnDevice =>
      'لا تزال على هذا الجهاز. حاول مرة أخرى بعد قليل.';

  @override
  String get budgetLoading => 'جارٍ تحميل الميزانيات';

  @override
  String get budgetListLoadFailed => 'تعذّر تحميل ميزانياتك';

  @override
  String get budgetListEmptyTitle => 'لا ميزانيات بعد';

  @override
  String get budgetListEmptyMessage =>
      'لكل ميزانية مبلغها وتواريخها. أنشئ واحدة لتبدأ تتبّع إنفاقك.';

  @override
  String get budgetListRunningToday => 'تعمل اليوم';

  @override
  String get budgetListStartingLater => 'تبدأ لاحقًا';

  @override
  String get budgetListEnded => 'انتهت';

  @override
  String get budgetCreateNewSpoken => 'أنشئ ميزانية جديدة';

  @override
  String budgetListArchivedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الميزانيات المؤرشفة ($count)',
    );
    return '$_temp0';
  }

  @override
  String budgetListShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عرض الكل ($count)',
    );
    return '$_temp0';
  }

  @override
  String budgetStartMonthFrom(String month, String name) {
    return 'ابدأ ‎$month من ‎$name';
  }

  @override
  String get budgetSwitchTitle => 'تبديل الميزانية';

  @override
  String get budgetSwitchSubtitle =>
      'تتبع شاشتا اليوم والإنفاق الميزانية النشطة.';

  @override
  String get budgetManage => 'إدارة';

  @override
  String get budgetSelectorFailedSpoken =>
      'تعذّر تحميل ميزانيتك. انقر للمحاولة مرة أخرى';

  @override
  String get budgetChoose => 'اختر ميزانية';

  @override
  String budgetSelectorSpoken(String name, String dates) {
    return 'الميزانية النشطة ‎$name، ‎$dates. انقر لتبديل الميزانية';
  }

  @override
  String get budgetSelectorFailed => 'تعذّر تحميل ميزانيتك';

  @override
  String get budgetTapToRetry => 'انقر للمحاولة مرة أخرى';

  @override
  String get budgetNoneSelected => 'لم تُختر ميزانية نشطة';

  @override
  String get budgetArchiveInstead => 'أرشفة بدلًا من ذلك';

  @override
  String get budgetArchiveWhy => 'الأرشفة تحتفظ بكل مصروف ويمكن التراجع عنها.';

  @override
  String budgetDeleteTitle(String name) {
    return 'حذف ‎$name؟';
  }

  @override
  String budgetDeleteTitleExpenses(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'حذف ‎$name و$count مصروف فيها؟',
      many: 'حذف ‎$name و$count مصروفًا فيها؟',
      few: 'حذف ‎$name و$count مصاريف فيها؟',
      two: 'حذف ‎$name ومصروفيها؟',
      one: 'حذف ‎$name ومصروفها الوحيد؟',
      zero: 'حذف ‎$name و$count مصروف فيها؟',
    );
    return '$_temp0';
  }

  @override
  String get budgetDeleteRangeTo => ' إلى ';

  @override
  String budgetDeleteSpent(String amount, String dates) {
    return 'صُرف ‎$amount من ‎$dates. ستفقد التقارير هذه الفترة. لا يمكن التراجع عن هذا.';
  }

  @override
  String get budgetTabLoadFailedMessage =>
      'ميزانياتك ومصاريفك لا تزال على هذا الجهاز. حاول مرة أخرى بعد قليل.';

  @override
  String get budgetTabEmptyTitle => 'أنشئ ميزانيتك الأولى';

  @override
  String get budgetTabEmptyMessage =>
      'الميزانية تحسب الصرف الآمن اليوم وتضع كل مصروف في سياقه.';

  @override
  String get budgetPickerEmpty => 'ليست لديك ميزانيات بعد.';

  @override
  String get budgetNotStarted => 'لم تبدأ';

  @override
  String get budgetDetailsTooltip => 'تفاصيل الميزانية';

  @override
  String budgetMoneyMapTitle(String amount) {
    return 'أين ذهبت ‎$amount';
  }

  @override
  String get budgetUndoRefused =>
      'أضفت إليها مصاريف. احذف الميزانية من الخطة إن احتجت.';

  @override
  String budgetCurrencyLocked(int count, String currency) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count عملية شراء في هذه الميزانية على حسابات الدفع لاحقًا بـ ‎$currency. انقلها إلى ميزانية أخرى بـ ‎$currency أو أزلها من حساباتها أولًا.',
      many:
          '$count عملية شراء في هذه الميزانية على حسابات الدفع لاحقًا بـ ‎$currency. انقلها إلى ميزانية أخرى بـ ‎$currency أو أزلها من حساباتها أولًا.',
      few:
          '$count عمليات شراء في هذه الميزانية على حسابات الدفع لاحقًا بـ ‎$currency. انقلها إلى ميزانية أخرى بـ ‎$currency أو أزلها من حساباتها أولًا.',
      two:
          'عمليتا شراء في هذه الميزانية على حسابات الدفع لاحقًا بـ ‎$currency. انقلهما إلى ميزانية أخرى بـ ‎$currency أو أزلهما من حساباتهما أولًا.',
      one:
          'عملية شراء واحدة في هذه الميزانية على حساب دفع لاحق بـ ‎$currency. انقلها إلى ميزانية أخرى بـ ‎$currency أو أزلها من حسابها أولًا.',
      zero:
          '$count عملية شراء في هذه الميزانية على حسابات الدفع لاحقًا بـ ‎$currency. انقلها إلى ميزانية أخرى بـ ‎$currency أو أزلها من حساباتها أولًا.',
    );
    return '$_temp0';
  }

  @override
  String get budgetNameEmpty => 'لا يمكن أن يكون اسم الميزانية فارغًا.';

  @override
  String get budgetAmountNotPositive =>
      'يجب أن يكون مبلغ الميزانية أكبر من صفر.';

  @override
  String get budgetEndBeforeStart =>
      'يجب أن يكون تاريخ الانتهاء بعد تاريخ البدء.';

  @override
  String get budgetSetAsideNegative => 'لا يمكن أن يكون سالبًا.';

  @override
  String get budgetSetAsideTooBig => 'لا يمكن أن يزيد على مبلغ الميزانية.';

  @override
  String onboardingDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم',
      many: '$count يومًا',
      few: '$count أيام',
      two: 'يومان',
      one: 'يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String onboardingRange(String start, String end) {
    return 'من ‎$start إلى ‎$end';
  }

  @override
  String onboardingRangeFromToday(String end) {
    return 'من اليوم إلى ‎$end';
  }

  @override
  String onboardingRangeFromTodayInSentence(String end) {
    return 'من اليوم إلى ‎$end';
  }

  @override
  String onboardingEndValue(String date, String days) {
    return '‎$date، ‎$days';
  }

  @override
  String get onboardingADay => 'في اليوم';

  @override
  String get onboardingInTotal => 'في المجموع';

  @override
  String get onboardingLeftToday => 'متبقٍّ اليوم';

  @override
  String onboardingADayFrom(String date) {
    return 'في اليوم من ‎$date';
  }

  @override
  String onboardingFigureADay(String amount) {
    return '‎$amount في اليوم';
  }

  @override
  String onboardingFigureInTotal(String amount) {
    return '‎$amount في المجموع';
  }

  @override
  String onboardingFigureLeftToday(String amount) {
    return '‎$amount متبقٍّ اليوم';
  }

  @override
  String onboardingFigureADayFrom(String amount, String date) {
    return '‎$amount في اليوم من ‎$date';
  }

  @override
  String onboardingSentence(String text) {
    return '‎$text.';
  }

  @override
  String onboardingSpokenParts(String first, String second, String third) {
    return '‎$first. ‎$second. ‎$third';
  }

  @override
  String get onboardingBack => 'رجوع';

  @override
  String get onboardingProgressLabel => 'إعداد ميزانيتك';

  @override
  String onboardingStepOf(int step, int count) {
    return 'الخطوة $step من $count';
  }

  @override
  String onboardingStepShort(int step, int count) {
    return '$step من $count';
  }

  @override
  String get onboardingWelcomeHeadline => 'اعرف كم يمكنك أن تصرف اليوم.';

  @override
  String get onboardingWelcomeDescription =>
      'يقسّم Monivo ميزانيتك بالتساوي على أيامها. وما لا تصرفه ينتقل إلى الأيام التالية.';

  @override
  String get onboardingWelcomePrivate =>
      'لا حاجة إلى حساب. كل شيء يبقى على هذا الهاتف.';

  @override
  String get onboardingWelcomeSampleLabel => 'حصة اليوم من ميزانية مثال';

  @override
  String onboardingWelcomeImage(String total, String days, String daily) {
    return 'لنفترض أن لديك ‎$total لمدة ‎$days، مرسومة كبرتقالة مقسّمة إلى أيام. تُؤخذ حصة اليوم وتُرسم كشريط اليوم: ‎$total مقسومة على ‎$days تساوي ‎$daily، كلها متبقية اليوم.';
  }

  @override
  String onboardingWelcomeSum(String total, String days) {
    return 'لنفترض أن لديك ‎$total لمدة ‎$days.';
  }

  @override
  String get onboardingPlayAgain => 'إعادة التشغيل';

  @override
  String get onboardingSetUpMyBudget => 'إعداد ميزانيتي';

  @override
  String get onboardingRestoring => 'جارٍ الاستعادة…';

  @override
  String get onboardingRestoreFromBackup => 'الاستعادة من نسخة احتياطية';

  @override
  String get onboardingAmountHeading => 'كم ميزانيتك؟';

  @override
  String get onboardingAmountModeGroup => 'المبلغ';

  @override
  String get onboardingAmountInTotal => 'في المجموع';

  @override
  String get onboardingAmountADay => 'في اليوم';

  @override
  String get onboardingNoAmount => 'لا يوجد مبلغ بعد';

  @override
  String get onboardingAmountHintTotal => 'اكتب المبلغ الكامل للميزانية.';

  @override
  String get onboardingAmountHintDay => 'اكتب ما يمكنك صرفه كل يوم.';

  @override
  String get onboardingAmountHintFix =>
      'صحّح المبلغ أعلاه لترى ما يتبقى اليوم.';

  @override
  String get onboardingAmountBarEmpty =>
      'شريط الرئيسية، فارغ حتى تُدخل مبلغًا.';

  @override
  String onboardingAmountBarDrawn(String bar) {
    return '‎$bar، مرسومًا كما ستعرضه الرئيسية.';
  }

  @override
  String get onboardingAmountChooseNext => 'ستختار الأيام في الخطوة التالية.';

  @override
  String get onboardingAmountChangeNext =>
      'يمكنك تغيير الأيام في الخطوة التالية.';

  @override
  String onboardingAmountFallbackCurrency(String symbol) {
    return 'العرض بالروبية الهندية. اضغط ‎$symbol لاختيار عملتك.';
  }

  @override
  String get onboardingAmountOnePoint => 'فاصلة عشرية واحدة فقط';

  @override
  String get onboardingAmountTwelveDigits => '12 رقمًا كحد أقصى';

  @override
  String get onboardingAmountDigitsOnly => 'أرقام فقط';

  @override
  String onboardingAmountDecimalsAtMost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count منزلة عشرية كحد أقصى',
      many: '$count منزلة عشرية كحد أقصى',
      few: '$count منازل عشرية كحد أقصى',
      two: 'منزلتان عشريتان كحد أقصى',
      one: 'منزلة عشرية واحدة كحد أقصى',
    );
    return '$_temp0';
  }

  @override
  String get onboardingAmountHoldHint =>
      'اضغط مطولًا على الحذف لمسح المبلغ كله.';

  @override
  String onboardingAmountCurrencyKey(String name) {
    return 'العملة: ‎$name. تغيير';
  }

  @override
  String onboardingAmountTooSmall(String minor) {
    return 'هذا أقل من ‎$minor في اليوم. أدخل مبلغًا أكبر.';
  }

  @override
  String get onboardingCurrency => 'العملة';

  @override
  String onboardingAmountSubByDayPast(
    String typed,
    String start,
    String total,
    String left,
  ) {
    return '‎$typed في اليوم من ‎$start يعني ‎$total، موزّعة على ‎$left المتبقية.';
  }

  @override
  String onboardingAmountSubPast(String total, String left, String end) {
    return '‎$total على ‎$left المتبقية، حتى ‎$end.';
  }

  @override
  String onboardingAmountSubTotal(String total, String days, String range) {
    return '‎$total لمدة ‎$days، ‎$range.';
  }

  @override
  String onboardingAmountSubTotalByDay(
    String total,
    String days,
    String range,
  ) {
    return '‎$total في المجموع لمدة ‎$days، ‎$range.';
  }

  @override
  String get onboardingDatesHeading => 'متى تنتهي؟';

  @override
  String get onboardingDatesMovedBoth =>
      'تقدّمت البداية والنهاية يومًا عند منتصف الليل.';

  @override
  String get onboardingDatesMovedStart =>
      'تقدّمت البداية يومًا عند منتصف الليل.';

  @override
  String get onboardingDatesSetAmountFirst => 'ارجع وحدّد مبلغًا أولًا.';

  @override
  String onboardingDatesByDayPast(
    String per,
    String days,
    String left,
    String daily,
  ) {
    return '‎$per في اليوم لمدة ‎$days. مع بقاء ‎$left، يصبح ‎$daily في اليوم من اليوم.';
  }

  @override
  String onboardingDatesByDay(String per, String days) {
    return '‎$per في اليوم لمدة ‎$days';
  }

  @override
  String onboardingDatesSpreadFrom(String total, String days, String start) {
    return '‎$total موزّعة على ‎$days من ‎$start';
  }

  @override
  String onboardingDatesSpreadLeft(String total, String left) {
    return '‎$total موزّعة على ‎$left المتبقية، مع اليوم';
  }

  @override
  String onboardingDatesSpread(String total, String days) {
    return '‎$total موزّعة على ‎$days، مع اليوم';
  }

  @override
  String get onboardingDatesOnlyToday =>
      'لم يبقَ إلا اليوم، فالمبلغ كله لليوم.';

  @override
  String onboardingDatesOnlyLeft(String left, int count) {
    return 'لم يبقَ إلا ‎$left من $count.';
  }

  @override
  String onboardingDatesSpeechTotal(String figure, String range) {
    return '‎$figure في المجموع. ‎$range.';
  }

  @override
  String onboardingDatesSpeechDay(String figure, String range) {
    return '‎$figure في اليوم. ‎$range.';
  }

  @override
  String onboardingEndOfMonth(String month) {
    return 'نهاية ‎$month';
  }

  @override
  String onboardingWeeksExactly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count أسبوع بالضبط',
      many: '$count أسبوعًا بالضبط',
      few: '$count أسابيع بالضبط',
      two: 'أسبوعان بالضبط',
      one: 'أسبوع واحد بالضبط',
    );
    return '$_temp0';
  }

  @override
  String onboardingWeeksAndDays(int count, String days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count أسبوع و‎$days',
      many: '$count أسبوعًا و‎$days',
      few: '$count أسابيع و‎$days',
      two: 'أسبوعان و‎$days',
      one: 'أسبوع و‎$days',
    );
    return '$_temp0';
  }

  @override
  String get onboardingStartsToday => 'تبدأ اليوم';

  @override
  String get onboardingStartsTomorrow => 'تبدأ غدًا';

  @override
  String get onboardingStarts => 'تبدأ';

  @override
  String get onboardingStartedYesterday => 'بدأت أمس';

  @override
  String get onboardingStarted => 'بدأت';

  @override
  String onboardingStartLineRelative(String lead, String date) {
    return '‎$lead، ‎$date';
  }

  @override
  String onboardingStartLine(String lead, String date) {
    return '‎$lead ‎$date';
  }

  @override
  String onboardingChangeStart(String lead, String date) {
    return 'تغيير تاريخ البداية، ‎$lead ‎$date';
  }

  @override
  String get onboardingDayEarlier => 'يوم أبكر';

  @override
  String get onboardingDayLater => 'يوم أبعد';

  @override
  String get onboardingEndsLabel => 'اختر نهاية، أو اسحب الخط';

  @override
  String get onboardingEndAMonth => 'شهر';

  @override
  String get onboardingEndThreeMonths => 'ثلاثة أشهر';

  @override
  String get onboardingEndDayBeforePayday => 'اليوم السابق للراتب';

  @override
  String get onboardingChangePayday => 'تغيير يوم الراتب';

  @override
  String get onboardingSetPayday => 'تحديد يوم الراتب';

  @override
  String get onboardingSetPaydayLabel => 'اليوم السابق للراتب، حدّد يوم راتبك';

  @override
  String get onboardingOpensSheet => 'تفتح لوحة';

  @override
  String onboardingEndMeta(String date, String days) {
    return '‎$date · ‎$days';
  }

  @override
  String get onboardingEndDate => 'تاريخ النهاية';

  @override
  String get onboardingPaidOnLastWorkingDay => 'يصل الراتب في آخر يوم عمل';

  @override
  String onboardingPaidOn(String ordinal) {
    return 'يصل الراتب في اليوم ‎$ordinal';
  }

  @override
  String get onboardingPaydaySubtitle =>
      'في أي يوم يصل راتبك عادةً؟ تنتهي الميزانية في اليوم السابق له.';

  @override
  String get onboardingPayDay => 'يوم الراتب';

  @override
  String get onboardingLastWorkingDay => 'آخر يوم عمل';

  @override
  String onboardingEndOn(String date) {
    return 'الانتهاء في ‎$date';
  }

  @override
  String onboardingPaydayLengthFigure(String days, String figure, String word) {
    return '‎$days، ‎$figure ‎$word';
  }

  @override
  String onboardingPaydaySkippedAfterStart(
    String payday,
    String end,
    String length,
  ) {
    return '‎$payday هو اليوم التالي للبداية، وهذا أقرب من أن يكفي لميزانية، لذا تمتد إلى الراتب الذي بعده: تنتهي ‎$end، ‎$length.';
  }

  @override
  String onboardingPaydaySkippedTomorrow(
    String payday,
    String end,
    String length,
  ) {
    return '‎$payday غدًا، وهذا أقرب من أن يكفي لميزانية، لذا تمتد إلى الراتب الذي بعده: تنتهي ‎$end، ‎$length.';
  }

  @override
  String onboardingPaydaySkippedIn(
    String payday,
    String away,
    String end,
    String length,
  ) {
    return '‎$payday بعد ‎$away، وهذا أقرب من أن يكفي لميزانية، لذا تمتد إلى الراتب الذي بعده: تنتهي ‎$end، ‎$length.';
  }

  @override
  String onboardingPaydayNext(String payday, String end, String length) {
    return 'الراتب القادم ‎$payday. تنتهي ‎$end، ‎$length.';
  }

  @override
  String onboardingPaydayNextLastWorking(
    String payday,
    String month,
    String end,
    String length,
  ) {
    return 'الراتب القادم ‎$payday، آخر يوم عمل في ‎$month. تنتهي ‎$end، ‎$length. العطلات غير معروفة، فتحقّق منه.';
  }

  @override
  String get onboardingStartDateTitle => 'تاريخ البداية';

  @override
  String get onboardingStartDateSubtitle =>
      'اختر اليوم الأول. تتحرك النهاية معه.';

  @override
  String onboardingStartOn(String date) {
    return 'البدء في ‎$date';
  }

  @override
  String get onboardingCalendarToday => 'اليوم';

  @override
  String get onboardingCalendarStart => 'البداية';

  @override
  String get onboardingCalendarEnd => 'النهاية';

  @override
  String get onboardingCalendarNotAvailable => 'غير متاح';

  @override
  String get onboardingReadyHeading => 'راجع ميزانيتك، ثم أنشئها';

  @override
  String get onboardingReadyAmount => 'المبلغ';

  @override
  String get onboardingReadyDays => 'الأيام';

  @override
  String get onboardingReadyName => 'الاسم';

  @override
  String get onboardingCreateBudget => 'إنشاء الميزانية';

  @override
  String get onboardingReadyNoAmountLine => 'أضف مبلغًا لترى رقم اليوم.';

  @override
  String get onboardingReadyAmountReason =>
      'أضف مبلغًا أولًا: اضغط المبلغ لإضافته.';

  @override
  String get onboardingReadyDaysReason =>
      'تحتاج الميزانية إلى يومين على الأقل: اضغط الأيام لتغييرها.';

  @override
  String onboardingReadyFixedNotStarted(String date) {
    return 'من ‎$date، ثابت كل يوم حتى منتصف الليل';
  }

  @override
  String onboardingReadyHeroToday(String amount) {
    return 'الصرف الآمن اليوم: ‎$amount اليوم';
  }

  @override
  String onboardingReadyAmountByDay(String day, String total) {
    return '‎$day في اليوم، ‎$total في المجموع';
  }

  @override
  String onboardingReadyDaysLeft(int left, int count) {
    return '$left من $count يومًا متبقية';
  }

  @override
  String onboardingReadyDaysWords(String count, String start, String end) {
    return '‎$count، من ‎$start إلى ‎$end';
  }

  @override
  String onboardingReadyCurrencyWords(String name, String code) {
    return '‎$name (‎$code)';
  }

  @override
  String onboardingReadyCreatedNotStarted(
    String name,
    String amount,
    String date,
  ) {
    return 'أُنشئت ‎$name. ‎$amount في اليوم من ‎$date.';
  }

  @override
  String onboardingReadyCreated(String name, String amount) {
    return 'أُنشئت ‎$name. الصرف الآمن اليوم ‎$amount.';
  }

  @override
  String onboardingReadyRowLabel(String term, String value) {
    return '‎$term: ‎$value. تغيير';
  }

  @override
  String onboardingReadyNameHint(String name) {
    return 'إذا تركته فارغًا، فسيكون اسمها «‎$name».';
  }

  @override
  String get onboardingCompleteDetails => 'يُرجى إكمال كل تفاصيل الميزانية';

  @override
  String get onboardingCreateFailed => 'تعذّر إنشاء ميزانيتك. حاول مرة أخرى.';

  @override
  String get onboardingRestoreFinishFailed =>
      'استُعيدت النسخة الاحتياطية، لكن تعذّر إكمال الإعداد. حاول مرة أخرى.';

  @override
  String get onboardingEndTooSoon =>
      'يجب أن تكون النهاية بعد البداية بيوم على الأقل.';

  @override
  String get onboardingYearLongest => 'سنة هي الحد الأقصى.';

  @override
  String get onboardingAlreadyOver =>
      'انتهت هذه التواريخ بالفعل. اختر نهاية من اليوم فصاعدًا.';

  @override
  String get onboardingStartOutOfRange => 'اختر بداية بين شهر مضى وسنة قادمة.';

  @override
  String get onboardingShortestNote => 'يومان هما الحد الأدنى.';

  @override
  String get onboardingBeforeTodayNote => 'لا يمكن أن تنتهي قبل اليوم.';

  @override
  String get lockHeading => 'Monivo مقفل';

  @override
  String get lockWithFingerprint => 'افتح القفل ببصمة إصبعك لترى مبلغ اليوم.';

  @override
  String get lockWithFace => 'افتح القفل بوجهك لترى مبلغ اليوم.';

  @override
  String get lockWithBiometrics =>
      'افتح القفل ببصمة إصبعك أو بوجهك لترى مبلغ اليوم.';

  @override
  String get lockWithPasscode => 'افتح القفل برمز الدخول لترى مبلغ اليوم.';

  @override
  String get lockWithScreenLock =>
      'افتح القفل بقفل شاشة هاتفك (الرقم السري أو النمط أو كلمة المرور) لترى مبلغ اليوم.';

  @override
  String get lockUnlock => 'فتح القفل';

  @override
  String get lockNotUnlocked =>
      'لم يُفتح القفل. اضغط «فتح القفل» للمحاولة مرة أخرى.';

  @override
  String get lockNoScreenLock =>
      'لا يوجد قفل شاشة أو بصمة على هذا الهاتف، لذا لا يستطيع Monivo التأكد من أنك أنت. أعدّ قفل شاشة من إعدادات هاتفك، ثم اضغط «فتح القفل».';

  @override
  String get lockLockedOut =>
      'محاولات كثيرة جدًا. افتح هاتفك برقمه السري أو كلمة مروره، ثم اضغط «فتح القفل».';

  @override
  String get lockCheckFailed =>
      'تعذّر التأكد من أنك أنت. اضغط «فتح القفل» للمحاولة مرة أخرى.';

  @override
  String get navMain => 'الرئيسية';

  @override
  String get navDragHint => 'اسحب على الشريط للتنقل';

  @override
  String get navAddExpense => 'إضافة مصروف';

  @override
  String get coreLoading => 'جارٍ التحميل';

  @override
  String get coreLoadingHome => 'جارٍ تحميل الصفحة الرئيسية';

  @override
  String get coreLoadingExpenses => 'جارٍ تحميل المصاريف';

  @override
  String get coreSaved => 'تم الحفظ';

  @override
  String get coreClearAmount => 'مسح المبلغ';

  @override
  String get coreDecimalPoint => 'الفاصلة العشرية';

  @override
  String get coreDeleteDigit => 'حذف رقم';

  @override
  String get coreDeleteHold => 'حذف (اضغط مطولًا للمسح)';

  @override
  String get coreUndone => 'تم التراجع';

  @override
  String coreAboutThing(String title) {
    return 'عن ‎$title';
  }

  @override
  String get coreInfoWhat => 'ما هذا؟';

  @override
  String get coreInfoHow => 'كيف يُحسب؟';

  @override
  String get coreInfoExample => 'مثال';

  @override
  String get coreInfoGoodToKnow => 'معلومة مفيدة';

  @override
  String get coreNotificationsOn => 'الإشعارات مفعّلة. ستصلك التذكيرات.';

  @override
  String get coreNotificationsBlocked => 'الإشعارات محظورة لتطبيق Monivo';

  @override
  String get coreRemindersNeedOn => 'لن تصلك التذكيرات حتى تُفعَّل الإشعارات.';

  @override
  String get coreRemindersNeedAllow => 'لن تصلك التذكيرات حتى تسمح بالإشعارات.';

  @override
  String get coreOpenNotificationSettings => 'فتح إعدادات الإشعارات';

  @override
  String get coreAllowNotifications => 'السماح بالإشعارات';

  @override
  String get coreSetUpScreenLock => 'إعداد قفل الشاشة';

  @override
  String get coreOpenSettings => 'فتح الإعدادات';

  @override
  String get corePasscodeHint =>
      'فعّل رمز الدخول من الإعدادات، ثم Face ID ورمز الدخول.';

  @override
  String get coreCurrencyDollars => 'دولارات';

  @override
  String get coreCurrencyEuros => 'يوروهات';

  @override
  String get coreCurrencyPounds => 'جنيهات';

  @override
  String get coreCurrencyYen => 'ين';

  @override
  String get coreCurrencyRupees => 'روبيات';

  @override
  String get coreCurrencyYenName => 'الين';

  @override
  String get termsRemainingBudget => 'الميزانية المتبقية';

  @override
  String get termsNotStarted => 'لم تبدأ';

  @override
  String get termsMakeActive => 'اجعلها النشطة';

  @override
  String get validationAmountEmpty => 'أدخل مبلغًا.';

  @override
  String get validationAmountInvalid => 'أدخل رقمًا صحيحًا.';

  @override
  String get validationAmountNotPositive => 'أدخل مبلغًا أكبر من صفر.';

  @override
  String validationAmountTooLarge(String max) {
    return 'أدخل مبلغًا أقل من ‎$max.';
  }

  @override
  String validationTooManyDecimals(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'استخدم $count منزلة عشرية على الأكثر.',
      many: 'استخدم $count منزلة عشرية على الأكثر.',
      few: 'استخدم $count منازل عشرية على الأكثر.',
      two: 'استخدم منزلتين عشريتين على الأكثر.',
      one: 'استخدم منزلة عشرية واحدة على الأكثر.',
    );
    return '$_temp0';
  }

  @override
  String validationNoDecimals(String currency) {
    return '‎$currency بلا كسور عشرية.';
  }

  @override
  String validationPastedWhole(String currency, String figure) {
    return '‎$currency بلا كسور عشرية، لذا المبلغ ‎$figure.';
  }

  @override
  String get validationPastedNothing => 'لا يوجد مبلغ في هذا النص.';

  @override
  String get validationPastedTooMany => 'انسخ المبلغ وحده.';

  @override
  String validationPastedOtherCurrency(String name, String own) {
    return 'هذا المبلغ بعملة ‎$name. اكتبه بـ ‎$own.';
  }

  @override
  String validationPastedOtherCurrencyOr(String name, String own) {
    return 'هذا المبلغ بعملة ‎$name. اكتبه بـ ‎$own، أو';
  }

  @override
  String get validationConvertIt => 'حوّله';

  @override
  String validationConvertItLabel(String digits, String name) {
    return 'تحويل ‎$digits ‎$name';
  }

  @override
  String get validationBudgetNameEmpty => 'سمِّ ميزانيتك.';

  @override
  String get validationBillNameEmpty => 'سمِّ الفاتورة.';

  @override
  String validationNameTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'اجعل الاسم أقل من $max حرف.',
      many: 'اجعل الاسم أقل من $max حرفًا.',
      few: 'اجعل الاسم أقل من $max أحرف.',
      two: 'اجعل الاسم أقل من حرفين.',
      one: 'اجعل الاسم أقل من حرف واحد.',
    );
    return '$_temp0';
  }

  @override
  String validationNoteTooLong(int max) {
    String _temp0 = intl.Intl.pluralLogic(
      max,
      locale: localeName,
      other: 'اجعل الملاحظة أقل من $max حرف.',
      many: 'اجعل الملاحظة أقل من $max حرفًا.',
      few: 'اجعل الملاحظة أقل من $max أحرف.',
      two: 'اجعل الملاحظة أقل من حرفين.',
      one: 'اجعل الملاحظة أقل من حرف واحد.',
    );
    return '$_temp0';
  }

  @override
  String get validationEndBeforeStart =>
      'يجب أن يكون تاريخ الانتهاء بعد تاريخ البدء.';

  @override
  String get validationCategoryMissing => 'اختر فئة.';

  @override
  String get validationDateMissing => 'اختر تاريخًا.';

  @override
  String get validationDateInFuture => 'لا يمكن أن يكون التاريخ في المستقبل.';

  @override
  String homeListAnd(String items, String last) {
    return '‎$items و‎$last';
  }

  @override
  String homeRange(String start, String end) {
    return '‎$start إلى ‎$end';
  }

  @override
  String homeRangeStatus(String range, String status) {
    return '‎$range، ‎$status';
  }

  @override
  String get homeWhenTomorrow => 'غدًا';

  @override
  String homeInNDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بعد $count يوم',
      many: 'بعد $count يومًا',
      few: 'بعد $count أيام',
      two: 'بعد يومين',
      one: 'بعد يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get homeCreateFailed => 'تعذّر إنشاء الميزانية. حاول مرة أخرى.';

  @override
  String get homeStartFailed => 'تعذّر بدء الميزانية. حاول مرة أخرى.';

  @override
  String get homeUndoFailed => 'تعذّر التراجع. حاول مرة أخرى.';

  @override
  String get homeRunningToday => 'تسري اليوم';

  @override
  String get homeOwnAmount => 'لها مبلغها الخاص';

  @override
  String get homeADay => 'في اليوم';

  @override
  String homeRunningSpoken(String name, String amount, String action) {
    return '‎$name تسري اليوم: ‎$amount آمن اليوم. ‎$action.';
  }

  @override
  String homeRunningSpokenStatus(
    String name,
    String amount,
    String status,
    String action,
  ) {
    return '‎$name تسري اليوم: ‎$amount آمن اليوم، ‎$status. ‎$action.';
  }

  @override
  String get homeMakeItActive => 'اجعلها ميزانيتك النشطة';

  @override
  String get homeNoBudget => 'لا ميزانية بعد';

  @override
  String get homeNoneActive => 'لا ميزانية نشطة';

  @override
  String homeNoneActiveSpoken(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لا ميزانية نشطة. تسري اليوم: ‎$names. تبديل الميزانية',
    );
    return '$_temp0';
  }

  @override
  String get homeWouldBeKicker => 'سيكون الصرف الآمن اليوم';

  @override
  String get homeEnterAmount => 'أدخل مبلغًا لترى الصرف الآمن اليوم هنا.';

  @override
  String get homeWorkedOutFrom =>
      'يُحسب مما لديك ومن عدد الأيام حتى راتبك القادم.';

  @override
  String get homeHowMuch => 'كم لديك حتى راتبك القادم؟';

  @override
  String get homeAmountHint => 'المال الذي لديك الآن';

  @override
  String get homeAddMoneyFirst => 'أضف المال الذي لديك أولًا';

  @override
  String get homeTooMuch => 'هذا أكثر مما يتسع له Monivo';

  @override
  String get homeNextPay => 'يصل الراتب القادم';

  @override
  String get homePaydaySetsEnd =>
      'تبدأ الميزانية اليوم وتنتهي في اليوم السابق لراتبك.';

  @override
  String get homePickDate => 'اختر تاريخًا';

  @override
  String get homeWhenPaid => 'متى يصل راتبك القادم؟';

  @override
  String get homeStartBudget => 'ابدأ الميزانية';

  @override
  String get homeMoreOptions => 'خيارات أخرى';

  @override
  String get homeRestore => 'الاستعادة من نسخة احتياطية';

  @override
  String get homeRestoreFailed => 'تعذّرت استعادة تلك النسخة الاحتياطية.';

  @override
  String get homeUseOne => 'أو استخدم ميزانية لديك';

  @override
  String homeOverDays(int count, String total, String end) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '‎$total على مدى $count يوم، من اليوم حتى ‎$end. يمكن إضافة الفواتير والمال المحجوز وهدف الادخار بعد ذلك.',
      many:
          '‎$total على مدى $count يومًا، من اليوم حتى ‎$end. يمكن إضافة الفواتير والمال المحجوز وهدف الادخار بعد ذلك.',
      few:
          '‎$total على مدى $count أيام، من اليوم حتى ‎$end. يمكن إضافة الفواتير والمال المحجوز وهدف الادخار بعد ذلك.',
      two:
          '‎$total على مدى يومين، من اليوم حتى ‎$end. يمكن إضافة الفواتير والمال المحجوز وهدف الادخار بعد ذلك.',
      one:
          '‎$total على مدى يوم واحد، من اليوم حتى ‎$end. يمكن إضافة الفواتير والمال المحجوز وهدف الادخار بعد ذلك.',
    );
    return '$_temp0';
  }

  @override
  String homeLessBills(int count, String total, String bills, String end) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '‎$total ناقص ‎$bills للفواتير، على مدى $count يوم، من اليوم حتى ‎$end.',
      many:
          '‎$total ناقص ‎$bills للفواتير، على مدى $count يومًا، من اليوم حتى ‎$end.',
      few:
          '‎$total ناقص ‎$bills للفواتير، على مدى $count أيام، من اليوم حتى ‎$end.',
      two: '‎$total ناقص ‎$bills للفواتير، على مدى يومين، من اليوم حتى ‎$end.',
      one:
          '‎$total ناقص ‎$bills للفواتير، على مدى يوم واحد، من اليوم حتى ‎$end.',
    );
    return '$_temp0';
  }

  @override
  String homeFromArchived(String name) {
    return 'من ‎$name، المؤرشفة الآن.';
  }

  @override
  String homeArchivedBillsMove(String bills) {
    return 'تنتقل فواتيرها غير المدفوعة إلى الميزانية الجديدة: ‎$bills.';
  }

  @override
  String homeNotLinkedNotSetAside(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$names غير مربوطة، لذا ليست مُجنَّبة.',
    );
    return '$_temp0';
  }

  @override
  String homeWouldBe(String figure) {
    return 'سيكون الصرف الآمن اليوم ‎$figure، ثابتًا حتى منتصف الليل.';
  }

  @override
  String homeBudgetStarted(String name) {
    return 'بدأت ميزانية ‎$name.';
  }

  @override
  String homeStartsFrom(String date) {
    return 'من ‎$date، إن لم يتغير شيء. ليس لليوم.';
  }

  @override
  String homeFirstDaySpoken(
    String name,
    String date,
    String when,
    String figure,
  ) {
    return 'لم تبدأ. تبدأ ‎$name ‎$date، ‎$when. الصرف الآمن ليومها الأول: ‎$figure، إن لم يتغير شيء. ليس لليوم. اعرض كيف يُحسب.';
  }

  @override
  String get homeFreeToSpendLower => 'متاح للصرف';

  @override
  String get homeNoneRunsToday => 'لا ميزانية تسري اليوم.';

  @override
  String homeNotCounted(String date, String name) {
    return 'ما تصرفه قبل ‎$date لا يُحتسب في ‎$name.';
  }

  @override
  String get homeStartTodayTitle => 'هل تبدأها اليوم بدلًا من ذلك؟';

  @override
  String homeStartTodayWhy(int count, String daily) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'من اليوم تسري $count يوم، بنحو ‎$daily في اليوم. وسيُحتسب فيها ما تصرفه من اليوم.',
      many:
          'من اليوم تسري $count يومًا، بنحو ‎$daily في اليوم. وسيُحتسب فيها ما تصرفه من اليوم.',
      few:
          'من اليوم تسري $count أيام، بنحو ‎$daily في اليوم. وسيُحتسب فيها ما تصرفه من اليوم.',
      two:
          'من اليوم تسري يومين، بنحو ‎$daily في اليوم. وسيُحتسب فيها ما تصرفه من اليوم.',
      one:
          'من اليوم تسري يوم واحد، بنحو ‎$daily في اليوم. وسيُحتسب فيها ما تصرفه من اليوم.',
    );
    return '$_temp0';
  }

  @override
  String get homeSeeWhatChanges => 'اعرض ما يتغير';

  @override
  String homeStartTodaySheet(String name) {
    return 'هل تبدأ ‎$name اليوم؟';
  }

  @override
  String get homeAsPlanned => 'كما هو مخطط';

  @override
  String get homeFromToday => 'من اليوم';

  @override
  String homeAbout(String amount) {
    return 'نحو ‎$amount';
  }

  @override
  String homeCountsFromToday(String name) {
    return 'ما تصرفه من اليوم يُحتسب في ‎$name. يبقى المبلغ نفسه، على مدى أيام أكثر.';
  }

  @override
  String homeStartNamedToday(String name) {
    return 'ابدأ ‎$name اليوم';
  }

  @override
  String homeKeepStart(String date) {
    return 'إبقاء ‎$date';
  }

  @override
  String homeStartsToday(String name) {
    return 'تبدأ ‎$name اليوم.';
  }

  @override
  String homeStartsOn(String name, String date) {
    return 'تبدأ ‎$name في ‎$date';
  }

  @override
  String homeADayFromThen(String figure) {
    return '‎$figure في اليوم من حينها، إن لم يتغير شيء. ليس لليوم.';
  }

  @override
  String homeRunsToday(String name, String figure) {
    return '‎$name تسري اليوم: ‎$figure آمن اليوم.';
  }

  @override
  String homeRunsStarting(String name, String start, String end, String when) {
    return 'تسري ‎$name من ‎$start إلى ‎$end، وتبدأ ‎$when.';
  }

  @override
  String homeEndedOn(String name, String date) {
    return 'انتهت ‎$name في ‎$date';
  }

  @override
  String homeEndedLeft(String left) {
    return 'تبقّى ‎$left';
  }

  @override
  String homeEndedLeftMet(String left) {
    return 'تبقّى ‎$left، وتحقق هدف الادخار';
  }

  @override
  String homeEndedOver(String over) {
    return 'تجاوز بـ ‎$over';
  }

  @override
  String homeEndedSpoken(String title, String result) {
    return '‎$title، ‎$result. اعرض كيف سارت.';
  }

  @override
  String homeHowItWent(String name) {
    return 'كيف سارت ‎$name';
  }

  @override
  String get homeSpent => 'المصروف';

  @override
  String get homeStillThere => 'لا يزال موجودًا';

  @override
  String get homeMet => 'تحقق';

  @override
  String get homeNotSpent => 'لم يُصرف';

  @override
  String get homeOver => 'التجاوز';

  @override
  String get homeOverWhy => 'صُرف المحجوز وهدف الادخار أيضًا';

  @override
  String homeReadyToStart(String name) {
    return '‎$name جاهزة للبدء';
  }

  @override
  String homeSameAgain(String ended) {
    return '‎$ended مرة أخرى، من اليوم التالي لانتهائها. لمسة واحدة تبدؤها، مع إمكانية التراجع.';
  }

  @override
  String homeSameAgainOver(String ended, String over) {
    return 'تجاوزت ‎$ended بـ ‎$over. هذه ‎$ended مرة أخرى؛ غيّر المبلغ أولًا إن احتجت.';
  }

  @override
  String get homeDates => 'التواريخ';

  @override
  String get homeBillsSetAside => 'الفواتير المُجنَّبة';

  @override
  String get homeKeptAndSavings => 'المحجوز، هدف الادخار';

  @override
  String homeWouldStart(String name, String figure) {
    return 'ستبدأ ‎$name بـ ‎$figure في اليوم.';
  }

  @override
  String homeWouldStartBills(int count, String name, String figure) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستبدأ ‎$name بـ ‎$figure في اليوم، مع تجنيب $count فاتورة لها.',
      many: 'ستبدأ ‎$name بـ ‎$figure في اليوم، مع تجنيب $count فاتورة لها.',
      few: 'ستبدأ ‎$name بـ ‎$figure في اليوم، مع تجنيب $count فواتير لها.',
      two: 'ستبدأ ‎$name بـ ‎$figure في اليوم، مع تجنيب فاتورتيها.',
      one: 'ستبدأ ‎$name بـ ‎$figure في اليوم، مع تجنيب فاتورتها.',
    );
    return '$_temp0';
  }

  @override
  String homeBillsFirst(int count, String names, String sum, String month) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$names (‎$sum) مستحقة في ‎$month، لذا تُجنَّب أولًا.',
    );
    return '$_temp0';
  }

  @override
  String homeTabCounted(String tab, String date) {
    return 'يُسوّى ‎$tab في ‎$date وهو محسوب مسبقًا.';
  }

  @override
  String homeStart(String name) {
    return 'ابدأ ‎$name';
  }

  @override
  String homeStartAsItIs(String name) {
    return 'ابدأ ‎$name كما هي';
  }

  @override
  String homeStarting(String name) {
    return 'جارٍ بدء ‎$name…';
  }

  @override
  String get homeChangeFirst => 'غيّر شيئًا أولًا';

  @override
  String get homeChangeAmountFirst => 'غيّر المبلغ أولًا';

  @override
  String homeStarted(String name) {
    return 'بدأت ‎$name.';
  }

  @override
  String homeNextLineSemantics(String name, String start, String end) {
    return 'خط ‎$name، من ‎$start إلى ‎$end.';
  }

  @override
  String get homeStartNewPeriod => 'ابدأ فترة ميزانية جديدة';

  @override
  String get homeReasonBillsUnavailable =>
      'تعذّر تحميل الفواتير، لذا لم تُحتسب. قد يكون مبلغ اليوم أعلى مما ينبغي.';

  @override
  String homeReasonOverBudget(String amount) {
    return 'صرفت ‎$amount أكثر من مبلغ هذه الميزانية.';
  }

  @override
  String homeReasonOvercommitted(String amount) {
    return 'الفواتير والمال المُجنَّب أكثر بـ ‎$amount مما تبقّى في هذه الميزانية.';
  }

  @override
  String homeReasonOverToday(String amount) {
    return 'صرفت ‎$amount أكثر من المبلغ الآمن اليوم. سيكون مبلغ الغد أقل.';
  }

  @override
  String get homeReasonNothingFreeAfter =>
      'لا شيء متاح للصرف بعد الفواتير والمال المُجنَّب.';

  @override
  String get homeReasonNothingLeft => 'لم يتبقَّ شيء للصرف في هذه الميزانية.';

  @override
  String homeReasonReduced(String amount) {
    return 'مبلغ اليوم أقل بـ ‎$amount بسبب الفواتير والمال المُجنَّب.';
  }

  @override
  String homeAtRiskShort(String average, String short) {
    return 'بمتوسطك حتى الآن (‎$average في اليوم، دون دفعات الفواتير أو اليوم)، ستنتهي هذه الميزانية بعجز نحو ‎$short.';
  }

  @override
  String homeAtRiskKeptAndSavings(String average, String amount) {
    return 'بمتوسطك حتى الآن (‎$average في اليوم، دون دفعات الفواتير أو اليوم)، ستستخدم نحو ‎$amount من المال المحجوز وهدف ادخارك.';
  }

  @override
  String homeAtRiskSavings(String average, String amount) {
    return 'بمتوسطك حتى الآن (‎$average في اليوم، دون دفعات الفواتير أو اليوم)، ستستخدم نحو ‎$amount من هدف ادخارك.';
  }

  @override
  String homeAtRiskKept(String average, String amount) {
    return 'بمتوسطك حتى الآن (‎$average في اليوم، دون دفعات الفواتير أو اليوم)، ستستخدم نحو ‎$amount من المال المحجوز.';
  }

  @override
  String homeLessThanUnitAfter(String unit) {
    return 'يتبقّى أقل من ‎$unit في اليوم بعد الفواتير والمال المُجنَّب.';
  }

  @override
  String homeLessThanUnit(String unit) {
    return 'يتبقّى أقل من ‎$unit في اليوم في هذه الميزانية.';
  }

  @override
  String homeBillPaymentsToday(String amount) {
    return 'دفعات الفواتير اليوم (‎$amount) محسوبة مسبقًا ضمن فواتيرك ولا تستهلك مبلغ اليوم.';
  }

  @override
  String homeUnlinkedBills(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count فاتورة قادمة (‎$total) غير مربوطة بميزانية، لذا لا شيء مُجنَّب لها.',
      many:
          '$count فاتورة قادمة (‎$total) غير مربوطة بميزانية، لذا لا شيء مُجنَّب لها.',
      few:
          '$count فواتير قادمة (‎$total) غير مربوطة بميزانية، لذا لا شيء مُجنَّب لها.',
      two:
          'فاتورتين قادمة (‎$total) غير مربوطة بميزانية، لذا لا شيء مُجنَّب لها.',
      one:
          'فاتورة واحدة قادمة (‎$total) غير مربوطة بميزانية، لذا لا شيء مُجنَّب لها.',
    );
    return '$_temp0';
  }

  @override
  String homeCurrencyExcluded(int count, String codes, String currency) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count فاتورة مربوطة بـ ‎$codes غير محتسبة لأن هذه الميزانية تستخدم ‎$currency.',
      many:
          '$count فاتورة مربوطة بـ ‎$codes غير محتسبة لأن هذه الميزانية تستخدم ‎$currency.',
      few:
          '$count فواتير مربوطة بـ ‎$codes غير محتسبة لأن هذه الميزانية تستخدم ‎$currency.',
      two:
          'فاتورتين مربوطة بـ ‎$codes غير محتسبة لأن هذه الميزانية تستخدم ‎$currency.',
      one:
          'فاتورة واحدة مربوطة بـ ‎$codes غير محتسبة لأن هذه الميزانية تستخدم ‎$currency.',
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
    return 'الصرف الآمن اليوم، ‎$amount. ‎$status. ‎$budget، حتى ‎$date. المصروف اليوم ‎$spent، المتبقي اليوم ‎$left.';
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
    return 'الصرف الآمن اليوم، ‎$amount. ‎$status. ‎$budget، حتى ‎$date. المصروف اليوم ‎$spent، فوق مبلغ اليوم ‎$over.';
  }

  @override
  String homeTodayUsed(String percent) {
    return 'استُخدم ‎$percent% من مبلغ اليوم';
  }

  @override
  String homeDayOfPeriod(String day, String total) {
    return 'اليوم ‎$day من ‎$total';
  }

  @override
  String homeDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم متبقٍّ',
      many: '$count يومًا متبقيًا',
      few: '$count أيام متبقية',
      two: 'يومان متبقيان',
      one: 'يوم واحد متبقٍّ',
    );
    return '$_temp0';
  }

  @override
  String homeDaysLeftInclToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count يوم متبقٍّ، مع اليوم',
      many: '$count يومًا متبقيًا، مع اليوم',
      few: '$count أيام متبقية، مع اليوم',
      two: 'يومان متبقيان، مع اليوم',
      one: 'يوم واحد متبقٍّ، مع اليوم',
    );
    return '$_temp0';
  }

  @override
  String homeAmountOverTotal(String amount, String total) {
    return 'تجاوز ‎$total بـ ‎$amount';
  }

  @override
  String homeAmountLeftOfTotal(String amount, String total) {
    return 'تبقّى ‎$amount من ‎$total';
  }

  @override
  String homeOverSpread(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أي نحو ‎$amount أقل في كل يوم من الأيام القادمة ($count يوم).',
      many: 'أي نحو ‎$amount أقل في كل يوم من الأيام القادمة ($count يومًا).',
      few: 'أي نحو ‎$amount أقل في كل يوم من الأيام القادمة ($count أيام).',
      two: 'أي نحو ‎$amount أقل في كل يوم من الأيام القادمة (يومين).',
      one: 'أي نحو ‎$amount أقل في كل يوم من الأيام القادمة (يوم واحد).',
    );
    return '$_temp0';
  }

  @override
  String homeTomorrowPreview(String amount) {
    return 'إن لم تصرف شيئًا آخر اليوم، فمبلغ الغد نحو ‎$amount.';
  }

  @override
  String get homeBillsNotLoaded => 'تعذّر تحميل الفواتير';

  @override
  String homePartBills(String amount) {
    return '‎$amount للفواتير';
  }

  @override
  String homePartKept(String amount) {
    return '‎$amount محجوز';
  }

  @override
  String homePartSavings(String amount) {
    return 'هدف ادخار بقيمة ‎$amount';
  }

  @override
  String get homeNothingSetAside => 'لا شيء مُجنَّب من هذه الميزانية';

  @override
  String homeAfterParts(String parts) {
    return 'بعد ‎$parts';
  }

  @override
  String homeUntilAfter(String date, String after) {
    return 'حتى ‎$date، ‎$after';
  }

  @override
  String get homeReadyAfterFirst => 'جاهز بعد أول مصروف لك في هذه الميزانية.';

  @override
  String homeNeedsFirstAndDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يحتاج إلى أول مصروف لك و$count يوم إضافية.',
      many: 'يحتاج إلى أول مصروف لك و$count يومًا إضافية.',
      few: 'يحتاج إلى أول مصروف لك و$count أيام إضافية.',
      two: 'يحتاج إلى أول مصروف لك ويومين إضافية.',
      one: 'يحتاج إلى أول مصروف لك ويوم واحد إضافية.',
    );
    return '$_temp0';
  }

  @override
  String get homeReadyTomorrow => 'جاهز غدًا.';

  @override
  String homeReadyInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'جاهز بعد $count يوم أخرى.',
      many: 'جاهز بعد $count يومًا أخرى.',
      few: 'جاهز بعد $count أيام أخرى.',
      two: 'جاهز بعد يومين أخرى.',
      one: 'جاهز بعد يوم واحد أخرى.',
    );
    return '$_temp0';
  }

  @override
  String homeAmountShort(String amount) {
    return 'ينقص ‎$amount';
  }

  @override
  String get homeBillsNotIncluded => 'الفواتير غير محتسبة';

  @override
  String get homeBillsOtherCurrency => 'فواتير بعملة أخرى';

  @override
  String get homePrimingTitleMorning => 'احصل على الصرف الآمن اليوم كل صباح';

  @override
  String get homePrimingTitle => 'احصل على تذكيرات من Monivo';

  @override
  String homePrimingMessageMorning(String time) {
    return 'يرسله Monivo في ‎$time ويذكّرك قبل استحقاق الفواتير. اسمح بالإشعارات لتصلك.';
  }

  @override
  String get homePrimingMessage =>
      'يذكّرك Monivo قبل استحقاق الفواتير. اسمح بالإشعارات لتصلك.';

  @override
  String get homePrimingAllow => 'السماح بالإشعارات';

  @override
  String get homePaceEven => 'على وتيرة متساوية تمامًا حتى الآن';

  @override
  String homePaceMore(String gap) {
    return 'نحو ‎$gap أكثر من الوتيرة المتساوية حتى اليوم';
  }

  @override
  String homePaceLess(String gap) {
    return 'نحو ‎$gap أقل من الوتيرة المتساوية حتى اليوم';
  }

  @override
  String homePaceSemantics(
    String caption,
    String spent,
    String day,
    String total,
    String planned,
  ) {
    return 'وتيرة الصرف. ‎$caption. صُرف ‎$spent حتى اليوم ‎$day من ‎$total؛ والوتيرة المتساوية ‎$planned حتى اليوم.';
  }

  @override
  String get homePaceTitle => 'وتيرة الصرف';

  @override
  String get homePaceEvenKey => 'وتيرة متساوية';

  @override
  String lineSpentPiece(String amount) {
    return 'مصروف ‎$amount';
  }

  @override
  String lineThisExpense(String amount) {
    return 'هذا المصروف ‎$amount';
  }

  @override
  String lineAmountLeft(String amount) {
    return 'متبقٍّ ‎$amount';
  }

  @override
  String lineDrawnToScale(String safe) {
    return 'مبلغ اليوم ‎$safe مرسومًا بمقياس';
  }

  @override
  String lineDrawnToScaleRow(String safe) {
    return 'مبلغ اليوم ‎$safe مرسومًا بمقياس كمنصة في بداية الخط';
  }

  @override
  String lineNothingSpentYet(String head) {
    return '‎$head، لم يُصرف شيء بعد';
  }

  @override
  String lineThenOver(String amount) {
    return 'ثم ‎$amount فوقه، بعد نهاية مبلغ اليوم';
  }

  @override
  String get linePastEnd => 'بعد نهاية مبلغ اليوم';

  @override
  String lineThenDaysDaily(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ثم $count يوم حتى ‎$date، علامة لكل يوم',
      many: 'ثم $count يومًا حتى ‎$date، علامة لكل يوم',
      few: 'ثم $count أيام حتى ‎$date، علامة لكل يوم',
      two: 'ثم يومين حتى ‎$date، علامة لكل يوم',
      one: 'ثم يوم واحد حتى ‎$date، علامة لكل يوم',
    );
    return '$_temp0';
  }

  @override
  String lineThenDaysWeekly(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ثم $count يوم حتى ‎$date، علامة لكل أسبوع',
      many: 'ثم $count يومًا حتى ‎$date، علامة لكل أسبوع',
      few: 'ثم $count أيام حتى ‎$date، علامة لكل أسبوع',
      two: 'ثم يومين حتى ‎$date، علامة لكل أسبوع',
      one: 'ثم يوم واحد حتى ‎$date، علامة لكل أسبوع',
    );
    return '$_temp0';
  }

  @override
  String get lineTomorrowTakesAll => 'يتحمّل الغد التجاوز كله';

  @override
  String lineSharedByAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تتقاسم الأيام كلها التجاوز ($count يوم)',
      many: 'تتقاسم الأيام كلها التجاوز ($count يومًا)',
      few: 'تتقاسم الأيام كلها التجاوز ($count أيام)',
      two: 'تتقاسم الأيام كلها التجاوز (يومين)',
      one: 'تتقاسم الأيام كلها التجاوز (يوم واحد)',
    );
    return '$_temp0';
  }

  @override
  String get lineLastDayOfPeriod => 'اليوم هو آخر يوم في الفترة';

  @override
  String lineStripCompressed(int count, String over, String each) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '‎$over فوق مبلغ اليوم مقسّمة إلى $count قطعة بنحو ‎$each لكل منها، واحدة لكل يوم بعد اليوم، مختصرة لتتسع، ليست بمقياس',
      many:
          '‎$over فوق مبلغ اليوم مقسّمة إلى $count قطعة بنحو ‎$each لكل منها، واحدة لكل يوم بعد اليوم، مختصرة لتتسع، ليست بمقياس',
      few:
          '‎$over فوق مبلغ اليوم مقسّمة إلى $count قطع بنحو ‎$each لكل منها، واحدة لكل يوم بعد اليوم، مختصرة لتتسع، ليست بمقياس',
      two:
          '‎$over فوق مبلغ اليوم مقسّمة إلى قطعتين بنحو ‎$each لكل منها، واحدة لكل يوم بعد اليوم، مختصرة لتتسع، ليست بمقياس',
      one:
          '‎$over فوق مبلغ اليوم مقسّمة إلى قطعة واحدة بنحو ‎$each لكل منها، واحدة لكل يوم بعد اليوم، مختصرة لتتسع، ليست بمقياس',
    );
    return '$_temp0';
  }

  @override
  String lineStripScaled(int count, String over, String each, String magnify) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '‎$over فوق مبلغ اليوم مقسّمة إلى $count قطعة بنحو ‎$each لكل منها، واحدة لكل يوم بعد اليوم، مرسومة بـ ‎$magnify أضعاف مقياس المنصة',
      many:
          '‎$over فوق مبلغ اليوم مقسّمة إلى $count قطعة بنحو ‎$each لكل منها، واحدة لكل يوم بعد اليوم، مرسومة بـ ‎$magnify أضعاف مقياس المنصة',
      few:
          '‎$over فوق مبلغ اليوم مقسّمة إلى $count قطع بنحو ‎$each لكل منها، واحدة لكل يوم بعد اليوم، مرسومة بـ ‎$magnify أضعاف مقياس المنصة',
      two:
          '‎$over فوق مبلغ اليوم مقسّمة إلى قطعتين بنحو ‎$each لكل منها، واحدة لكل يوم بعد اليوم، مرسومة بـ ‎$magnify أضعاف مقياس المنصة',
      one:
          '‎$over فوق مبلغ اليوم مقسّمة إلى قطعة واحدة بنحو ‎$each لكل منها، واحدة لكل يوم بعد اليوم، مرسومة بـ ‎$magnify أضعاف مقياس المنصة',
    );
    return '$_temp0';
  }

  @override
  String get lineListboxLabel => 'مصاريف اليوم على المنصة';

  @override
  String lineStopBillPart(String title, String amount) {
    return '‎$title ‎$amount، مُجنَّبة';
  }

  @override
  String lineStopNotLinkedPart(String title, String amount) {
    return '‎$title ‎$amount، غير مُجنَّبة';
  }

  @override
  String lineStopTabPart(String title) {
    return 'تسوية ‎$title، محسوبة مسبقًا';
  }

  @override
  String lineStopTabList(String owner, String name) {
    return 'تسوية ‎$name، محسوبة مسبقًا';
  }

  @override
  String get lineEndOfPeriod => 'نهاية الفترة';

  @override
  String lineListAndOxford(String items, String last) {
    return '‎$items، و‎$last';
  }

  @override
  String lineStopEndSemantics(String date) {
    return '‎$date، نهاية الفترة. فتح التفاصيل';
  }

  @override
  String lineStopEndWithSemantics(String date, String stops) {
    return '‎$date، نهاية الفترة: ‎$stops. فتح التفاصيل';
  }

  @override
  String lineStopSemantics(String date, String stops) {
    return '‎$date: ‎$stops. فتح التفاصيل';
  }

  @override
  String get closeSavingsMet => 'تحقق هدف الادخار';

  @override
  String closeSavingsShort(String amount) {
    return 'نقص هدف الادخار ‎$amount';
  }

  @override
  String closeClosedUnder(String name, String amount) {
    return 'أُغلقت ‎$name دون الحد بـ ‎$amount';
  }

  @override
  String closeRanOver(String name, String amount) {
    return 'تجاوزت ‎$name بـ ‎$amount';
  }

  @override
  String get closeResultSavingsMet => 'تحقق هدف الادخار';

  @override
  String closeResultSavingsShort(String amount) {
    return 'نقص هدف الادخار ‎$amount';
  }

  @override
  String closeResultUnder(String amount) {
    return 'أُغلقت دون الحد بـ ‎$amount';
  }

  @override
  String closeResultOver(String amount) {
    return 'تجاوزت بـ ‎$amount';
  }

  @override
  String closeRow(String name, String result) {
    return '‎$name: ‎$result';
  }

  @override
  String closeRowSub(String date) {
    return 'انتهت ‎$date. تبقى هنا حتى منتصف الليل، ثم في التقارير.';
  }

  @override
  String closeRowSpoken(String name, String date, String result) {
    return 'انتهت ‎$name في ‎$date: ‎$result. اعرض كيف سارت';
  }

  @override
  String get closeSeeDays => 'اعرض يومًا بيوم';

  @override
  String get closeLeftAtClose => 'متبقٍّ عند الإغلاق';

  @override
  String get closeMoreNotSpent => 'أخرى لم تُصرف';

  @override
  String get closeKeptAside => 'محجوز';

  @override
  String get closeSavingsGoal => 'هدف الادخار';

  @override
  String get closeSpent => 'مصروف';

  @override
  String closeUnpaid(int count, String names, String sum) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لم تُحدَّد ‎$names (‎$sum) كمدفوعة، لذا تُحتسب متبقية.',
    );
    return '$_temp0';
  }

  @override
  String closeUnpaidOwed(int count, String next) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لا تزال مستحقة، لذا تجنّبها ‎$next.',
    );
    return '$_temp0';
  }

  @override
  String closeBillsInSpent(String amount) {
    return 'منها ‎$amount فواتير مُجنَّبة';
  }

  @override
  String get closeSavingsSpentToo => 'صُرف هدف الادخار أيضًا';

  @override
  String get closeKeptSpentToo => 'صُرف المحجوز أيضًا';

  @override
  String closeBarWhole(String name, String amount) {
    return 'مبلغ ‎$name ‎$amount مرسومًا بمقياس';
  }

  @override
  String closeBarOver(String whole, String over) {
    return '‎$whole: صُرف كله، ثم ‎$over فوقه بعد النهاية';
  }

  @override
  String closeBarParts(String whole, String parts) {
    return '‎$whole: ‎$parts';
  }

  @override
  String closeMoreNotSpentAmount(String amount) {
    return '‎$amount أخرى لم تُصرف';
  }

  @override
  String closeNotSpentAmount(String amount) {
    return '‎$amount لم تُصرف';
  }

  @override
  String closeGoalByEnd(String goal) {
    return 'هدف الادخار ‎$goal عند النهاية';
  }

  @override
  String closeGoalPartByEnd(String part, String goal) {
    return '‎$part من هدف الادخار ‎$goal عند النهاية';
  }

  @override
  String closeMonthGoalShort(String name, String goal, String spent) {
    return 'هدف ادخار ‎$name البالغ ‎$goal، مكبّرًا: صُرف منه ‎$spent';
  }

  @override
  String closeMonthLeftByStop(String amount) {
    return 'تبقّى منه ‎$amount عند التوقف';
  }

  @override
  String closeMonthWhatLeft(String name) {
    return 'ما تركته ‎$name، مكبّرًا';
  }

  @override
  String closeMonthThenGoal(String goal) {
    return 'ثم هدف الادخار ‎$goal عند التوقف';
  }

  @override
  String closeDayUnder(String day, String amount) {
    return 'أُغلق ‎$day دون الحد بـ ‎$amount';
  }

  @override
  String closeDayOver(String day, String amount) {
    return 'أُغلق ‎$day فوق الحد بـ ‎$amount';
  }

  @override
  String closeYesterdayUnder(String amount) {
    return 'أُغلق أمس دون الحد بـ ‎$amount';
  }

  @override
  String closeYesterdayOver(String amount) {
    return 'أُغلق أمس فوق الحد بـ ‎$amount';
  }

  @override
  String get closeTodaySame => 'لذا يبقى اليوم كما هو.';

  @override
  String closeTodayMore(String amount) {
    return 'لذا اليوم أكثر بـ ‎$amount.';
  }

  @override
  String closeTodayLess(String amount) {
    return 'لذا اليوم أقل بـ ‎$amount.';
  }

  @override
  String closeSince(String date) {
    return 'منذ آخر نظرة، ‎$date';
  }

  @override
  String closeSpentOf(String spent, String target) {
    return '‎$spent من ‎$target';
  }

  @override
  String closeQuietDay(String weekday, String day) {
    return '‎$weekday ‎$day';
  }

  @override
  String closeQuietDayMonth(String weekday, String day, String month) {
    return '‎$weekday ‎$day ‎$month';
  }

  @override
  String closeQuietSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لم يُسجَّل شيء، لذا أُغلق كل منها دون صرف.',
      many: 'لم يُسجَّل شيء، لذا أُغلق كل منها دون صرف.',
      few: 'لم يُسجَّل شيء، لذا أُغلق كل منها دون صرف.',
      two: 'لم يُسجَّل شيء، لذا أُغلق كل منهما دون صرف.',
      one: 'لم يُسجَّل شيء، لذا أُغلق دون صرف.',
    );
    return '$_temp0';
  }

  @override
  String get closeAddForgotten => 'أضف مصروفًا من تلك الأيام';

  @override
  String get closeGoesNote => 'تختفي هذه عندما تسجّل أول مصروف اليوم.';

  @override
  String get closeReviewDone =>
      'يُغلق اليوم نفسه عند منتصف الليل. وأول نظرة لك غدًا تُظهر كيف انتهى.';

  @override
  String get reviewLoadFailedTitle => 'تعذّر تحميل اليوم';

  @override
  String get reviewLoadFailedMessage =>
      'ميزانيتك ومصاريفك لا تزال على هذا الجهاز. حاول مرة أخرى بعد قليل.';

  @override
  String get reviewNoneTitle => 'لا ميزانية تسري اليوم';

  @override
  String get reviewNoneMessage =>
      'تتبع المراجعة الميزانية النشطة ما دامت تسري.';

  @override
  String get reviewTitle => 'مراجعة اليوم';

  @override
  String reviewDateTime(String date, String time) {
    return '‎$date، ‎$time';
  }

  @override
  String reviewOverShared(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'تجاوز اليوم البالغ ‎$amount يُخصم من الأيام القادمة ($count يوم)، فيقلّ كل منها قليلًا.',
      many:
          'تجاوز اليوم البالغ ‎$amount يُخصم من الأيام القادمة ($count يومًا)، فيقلّ كل منها قليلًا.',
      few:
          'تجاوز اليوم البالغ ‎$amount يُخصم من الأيام القادمة ($count أيام)، فيقلّ كل منها قليلًا.',
      two:
          'تجاوز اليوم البالغ ‎$amount يُخصم من الأيام القادمة (يومين)، فيقلّ كل منها قليلًا.',
      one:
          'تجاوز اليوم البالغ ‎$amount يُخصم من الأيام القادمة (يوم واحد)، فيقلّ كل منها قليلًا.',
    );
    return '$_temp0';
  }

  @override
  String reviewLeftShared(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'متبقي اليوم البالغ ‎$amount تتقاسمه الأيام القادمة ($count يوم)، فيزيد كل منها قليلًا.',
      many:
          'متبقي اليوم البالغ ‎$amount تتقاسمه الأيام القادمة ($count يومًا)، فيزيد كل منها قليلًا.',
      few:
          'متبقي اليوم البالغ ‎$amount تتقاسمه الأيام القادمة ($count أيام)، فيزيد كل منها قليلًا.',
      two:
          'متبقي اليوم البالغ ‎$amount تتقاسمه الأيام القادمة (يومين)، فيزيد كل منها قليلًا.',
      one:
          'متبقي اليوم البالغ ‎$amount تتقاسمه الأيام القادمة (يوم واحد)، فيزيد كل منها قليلًا.',
    );
    return '$_temp0';
  }

  @override
  String reviewToday(String amount) {
    return 'اليوم ‎$amount';
  }

  @override
  String reviewAbout(String amount) {
    return 'نحو ‎$amount';
  }

  @override
  String get reviewOutlinedEnd => 'الطرف المحدَّد';

  @override
  String get reviewForgotTitle => 'هل نسيت شيئًا؟';

  @override
  String get reviewAddFromToday => 'أضف مصروفًا من اليوم';

  @override
  String get reviewNothingSpent => 'لم يُصرف شيء اليوم.';

  @override
  String reviewBarOver(String spent, String over, String today) {
    return 'اليوم: صُرف ‎$spent، بتجاوز ‎$over فوق ‎$today';
  }

  @override
  String reviewBarLeft(String spent, String left, String today) {
    return 'اليوم: صُرف ‎$spent، وتبقّى ‎$left من ‎$today';
  }

  @override
  String reviewFigureOver(String amount) {
    return '‎$amount فوق المبلغ';
  }

  @override
  String reviewFigureLeft(String amount) {
    return '‎$amount متبقٍّ';
  }

  @override
  String reviewTomorrowMore(String amount, String change) {
    return 'غدًا نحو ‎$amount، أكثر من اليوم بـ ‎$change';
  }

  @override
  String reviewTomorrowLess(String amount, String change) {
    return 'غدًا نحو ‎$amount، أقل من اليوم بـ ‎$change';
  }

  @override
  String get reviewTomorrowTitle => 'غدًا، إن لم يُصرف شيء آخر اليوم';

  @override
  String get insightWorthKnowing => 'من المفيد معرفته';

  @override
  String get insightNoBudget =>
      'حدّد مبلغًا للميزانية لتظهر لك ملاحظات الصرف لهذه الفترة.';

  @override
  String insightGeneral(String spent, String total) {
    return 'صرفت ‎$spent من ميزانيتك البالغة ‎$total.';
  }

  @override
  String insightBudgetOver(String name, String amount) {
    return '‎$name: صرفت ‎$amount فوق الصرف الآمن اليوم.';
  }

  @override
  String insightBudgetNear(String name, String percent, String left) {
    return 'بلغت ‎$name ‎$percent% من الصرف الآمن اليوم (متبقٍّ اليوم ‎$left).';
  }

  @override
  String insightBudgetWeeklyOver(String name, String amount) {
    return '‎$name: صرف هذا الأسبوع أكثر بـ ‎$amount من حصته الأسبوعية من الميزانية.';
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
          'استخدمت ‎$name ‎$percent% من ميزانيتها البالغة ‎$total مع بقاء $count يوم.',
      many:
          'استخدمت ‎$name ‎$percent% من ميزانيتها البالغة ‎$total مع بقاء $count يومًا.',
      few:
          'استخدمت ‎$name ‎$percent% من ميزانيتها البالغة ‎$total مع بقاء $count أيام.',
      two:
          'استخدمت ‎$name ‎$percent% من ميزانيتها البالغة ‎$total مع بقاء يومين.',
      one:
          'استخدمت ‎$name ‎$percent% من ميزانيتها البالغة ‎$total مع بقاء يوم واحد.',
    );
    return '$_temp0';
  }

  @override
  String insightOverBudget(String amount) {
    return 'صرفت ‎$amount أكثر من المبلغ الكلي لهذه الميزانية. لا يتبقّى مبلغ آمن للصرف لبقية هذه الفترة.';
  }

  @override
  String insightProgress(int count, String percent) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'استخدمت ‎$percent% من هذه الميزانية مع بقاء $count يوم في فترتها.',
      many:
          'استخدمت ‎$percent% من هذه الميزانية مع بقاء $count يومًا في فترتها.',
      few: 'استخدمت ‎$percent% من هذه الميزانية مع بقاء $count أيام في فترتها.',
      two: 'استخدمت ‎$percent% من هذه الميزانية مع بقاء يومين في فترتها.',
      one: 'استخدمت ‎$percent% من هذه الميزانية مع بقاء يوم واحد في فترتها.',
    );
    return '$_temp0';
  }

  @override
  String insightForecastShort(String average, String amount) {
    return 'بوتيرتك الأخيرة البالغة نحو ‎$average في اليوم، قد تنهي هذه الميزانية فترتها بعجز ‎$amount.';
  }

  @override
  String insightForecastShortProtected(String average, String amount) {
    return 'بوتيرتك الأخيرة البالغة نحو ‎$average في اليوم، قد تنهي هذه الميزانية فترتها بعجز ‎$amount عمّا تحتاجه للفواتير والمال المُجنَّب.';
  }

  @override
  String insightForecastOk(String average, String amount) {
    return 'بوتيرتك الأخيرة البالغة نحو ‎$average في اليوم، يُتوقع أن تنهي هذه الميزانية فترتها ونحو ‎$amount متاح للصرف.';
  }

  @override
  String insightForecastOkProtected(String average, String amount) {
    return 'بوتيرتك الأخيرة البالغة نحو ‎$average في اليوم، يُتوقع أن تنهي هذه الميزانية فترتها ونحو ‎$amount متاح للصرف بعد الفواتير والمال المُجنَّب.';
  }

  @override
  String get insightWithin => 'أنت ضمن هذه الميزانية. واصل!';

  @override
  String get linkBillsLoadBudgetFailed =>
      'تعذّر تحميل هذه الميزانية. حاول مرة أخرى.';

  @override
  String get linkBillsLoadFailed => 'تعذّر تحميل فواتيرك. حاول مرة أخرى.';

  @override
  String get linkBillsAllSetAside => 'كل الفواتير القادمة مُجنَّبة مسبقًا.';

  @override
  String linkBillsLinked(int count, String budget) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'رُبطت $count فاتورة بـ ‎$budget.',
      many: 'رُبطت $count فاتورة بـ ‎$budget.',
      few: 'رُبطت $count فواتير بـ ‎$budget.',
      two: 'رُبطت فاتورتين بـ ‎$budget.',
      one: 'رُبطت فاتورة واحدة بـ ‎$budget.',
    );
    return '$_temp0';
  }

  @override
  String get linkBillsFailed => 'تعذّر ربط الفواتير. حاول مرة أخرى.';

  @override
  String linkBillsDue(String date, String amount) {
    return 'تستحق ‎$date · ‎$amount';
  }

  @override
  String linkBillsTitle(String budget) {
    return 'ربط الفواتير بـ ‎$budget';
  }

  @override
  String get linkBillsSubtitle =>
      'تُجنَّب الفواتير المربوطة من هذه الميزانية حتى تُدفع.';

  @override
  String linkBillsOtherCurrency(String currency, String budgetCurrency) {
    return 'بـ ‎$currency · هذه الميزانية تستخدم ‎$budgetCurrency';
  }

  @override
  String get linkBillsSelect => 'اختر فواتير لربطها';

  @override
  String linkBillsLinkCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ربط $count فاتورة',
      many: 'ربط $count فاتورة',
      few: 'ربط $count فواتير',
      two: 'ربط فاتورتين',
      one: 'ربط فاتورة واحدة',
    );
    return '$_temp0';
  }

  @override
  String activityAndList(String list, String last) {
    return '‎$list و‎$last';
  }

  @override
  String activityOrList(String list, String last) {
    return '‎$list أو ‎$last';
  }

  @override
  String get activitySearch => 'البحث في المصاريف';

  @override
  String get activitySearchHint => 'الاسم أو الفئة أو #وسم أو المبلغ';

  @override
  String get activityCloseSearch => 'إغلاق البحث';

  @override
  String get activitySortAndFilter => 'الترتيب والتصفية';

  @override
  String activitySortAndFilterOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الترتيب والتصفية، $count مفعّل',
    );
    return '$_temp0';
  }

  @override
  String get activityFilterByCategory => 'التصفية حسب الفئة';

  @override
  String get activityActiveFilters => 'عوامل التصفية المفعّلة';

  @override
  String get activityAll => 'الكل';

  @override
  String get activityFilter => 'تصفية';

  @override
  String get activityMoreOptions => 'خيارات أخرى';

  @override
  String activityRemoveFilter(String name) {
    return 'إزالة عامل التصفية: ‎$name';
  }

  @override
  String get activityFiltersSet => 'عوامل التصفية المحددة في الترتيب والتصفية';

  @override
  String get activityKindExpenses => 'المصاريف';

  @override
  String get activityKindPayLater => 'ادفع لاحقًا';

  @override
  String get activityKindBudgets => 'الميزانيات';

  @override
  String get activityThisWeek => 'هذا الأسبوع';

  @override
  String get activityLastWeek => 'الأسبوع الماضي';

  @override
  String get activityThisMonth => 'هذا الشهر';

  @override
  String get activityLastMonth => 'الشهر الماضي';

  @override
  String get activityThisYear => 'هذا العام';

  @override
  String get activityEarlier => 'سابقًا';

  @override
  String get spendingByDay => 'حسب اليوم';

  @override
  String get spendingByCategory => 'حسب الفئة';

  @override
  String activitySince(String date) {
    return 'منذ ‎$date';
  }

  @override
  String activityUpTo(String value) {
    return 'حتى ‎$value';
  }

  @override
  String activityOrMore(String amount) {
    return '‎$amount أو أكثر';
  }

  @override
  String activityFromDate(String date) {
    return 'من ‎$date';
  }

  @override
  String activityToDate(String date) {
    return 'إلى ‎$date';
  }

  @override
  String activityMin(String amount) {
    return 'الحد الأدنى ‎$amount';
  }

  @override
  String activityMax(String amount) {
    return 'الحد الأقصى ‎$amount';
  }

  @override
  String get activityWithReceipt => 'مع إيصال';

  @override
  String get activityHasReceipt => 'فيه إيصال';

  @override
  String activityChipCount(int count, String label) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$label، $count مصروف',
      many: '‎$label، $count مصروفًا',
      few: '‎$label، $count مصاريف',
      two: '‎$label، مصروفان',
      one: '‎$label، مصروف واحد',
    );
    return '$_temp0';
  }

  @override
  String activityStatusLabel(String count, String sort) {
    return '‎$count. ‎$sort';
  }

  @override
  String activityExpenseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف',
      many: '$count مصروفًا',
      few: '$count مصاريف',
      two: 'مصروفان',
      one: 'مصروف واحد',
    );
    return '$_temp0';
  }

  @override
  String activityCountShownOf(int total, int shown) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$shown من $total مصروف',
      many: '$shown من $total مصروفًا',
      few: '$shown من $total مصاريف',
      two: '$shown من مصروفين',
      one: '$shown من مصروف واحد',
    );
    return '$_temp0';
  }

  @override
  String activityCountShownOfAmount(int total, int shown, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$shown من $total مصروف، ‎$amount',
      many: '$shown من $total مصروفًا، ‎$amount',
      few: '$shown من $total مصاريف، ‎$amount',
      two: '$shown من مصروفين، ‎$amount',
      one: '$shown من مصروف واحد، ‎$amount',
    );
    return '$_temp0';
  }

  @override
  String activityCountTagged(int count, String tags) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف موسوم بـ ‎$tags',
      many: '$count مصروفًا موسومًا بـ ‎$tags',
      few: '$count مصاريف موسومة بـ ‎$tags',
      two: 'مصروفان موسومان بـ ‎$tags',
      one: 'مصروف واحد موسوم بـ ‎$tags',
    );
    return '$_temp0';
  }

  @override
  String activityCountTaggedAmount(int count, String tags, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف موسوم بـ ‎$tags، ‎$amount',
      many: '$count مصروفًا موسومًا بـ ‎$tags، ‎$amount',
      few: '$count مصاريف موسومة بـ ‎$tags، ‎$amount',
      two: 'مصروفان موسومان بـ ‎$tags، ‎$amount',
      one: 'مصروف واحد موسوم بـ ‎$tags، ‎$amount',
    );
    return '$_temp0';
  }

  @override
  String activityCountOf(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف بمبلغ ‎$amount',
      many: '$count مصروفًا بمبلغ ‎$amount',
      few: '$count مصاريف بمبلغ ‎$amount',
      two: 'مصروفان بمبلغ ‎$amount',
      one: 'مصروف واحد بمبلغ ‎$amount',
    );
    return '$_temp0';
  }

  @override
  String activityCountOfAmount(int count, String amount, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف بمبلغ ‎$amount، ‎$total في المجموع',
      many: '$count مصروفًا بمبلغ ‎$amount، ‎$total في المجموع',
      few: '$count مصاريف بمبلغ ‎$amount، ‎$total في المجموع',
      two: 'مصروفان بمبلغ ‎$amount، ‎$total في المجموع',
      one: 'مصروف واحد بمبلغ ‎$amount، ‎$total',
    );
    return '$_temp0';
  }

  @override
  String activityCountMatch(int count, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف يطابق «‎$query»',
      many: '$count مصروفًا يطابق «‎$query»',
      few: '$count مصاريف تطابق «‎$query»',
      two: 'مصروفان يطابقان «‎$query»',
      one: 'مصروف واحد يطابق «‎$query»',
    );
    return '$_temp0';
  }

  @override
  String activityCountMatchAmount(int count, String query, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف يطابق «‎$query»، ‎$amount',
      many: '$count مصروفًا يطابق «‎$query»، ‎$amount',
      few: '$count مصاريف تطابق «‎$query»، ‎$amount',
      two: 'مصروفان يطابقان «‎$query»، ‎$amount',
      one: 'مصروف واحد يطابق «‎$query»، ‎$amount',
    );
    return '$_temp0';
  }

  @override
  String get activityCountOnly => 'المصروف الوحيد';

  @override
  String activityCountOnlyAmount(String amount) {
    return 'المصروف الوحيد، ‎$amount';
  }

  @override
  String activityCountAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'جميع المصاريف الـ$count',
      many: 'جميع المصاريف الـ$count',
      few: 'جميع المصاريف الـ$count',
      two: 'المصروفان كلاهما',
      one: 'المصروف الوحيد',
    );
    return '$_temp0';
  }

  @override
  String activityCountAllAmount(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'جميع المصاريف الـ$count، ‎$amount',
      many: 'جميع المصاريف الـ$count، ‎$amount',
      few: 'جميع المصاريف الـ$count، ‎$amount',
      two: 'المصروفان كلاهما، ‎$amount',
      one: 'المصروف الوحيد، ‎$amount',
    );
    return '$_temp0';
  }

  @override
  String activitySortEveryDay(String sort) {
    return '‎$sort، كل الأيام معًا';
  }

  @override
  String get activitySortNewest => 'الأحدث أولًا';

  @override
  String get activitySortOldest => 'الأقدم أولًا';

  @override
  String get activitySortHighest => 'المبلغ الأعلى';

  @override
  String get activitySortLowest => 'المبلغ الأدنى';

  @override
  String get activitySortAToZ => 'أبجديًا';

  @override
  String get activitySortNewestHint => 'الأيام، الأحدث أولًا';

  @override
  String get activitySortOldestHint => 'الأيام، الأقدم أولًا';

  @override
  String get activitySortHighestHint => 'قائمة واحدة، الأكبر أولًا';

  @override
  String get activitySortLowestHint => 'قائمة واحدة، الأصغر أولًا';

  @override
  String get activityShowNone => 'لا مصاريف مطابقة';

  @override
  String activityShowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عرض $count مصروف',
      many: 'عرض $count مصروفًا',
      few: 'عرض $count مصاريف',
      two: 'عرض مصروفين',
      one: 'عرض مصروف واحد',
    );
    return '$_temp0';
  }

  @override
  String activitySearchFiltersEmptyTitle(int filters, String query) {
    String _temp0 = intl.Intl.pluralLogic(
      filters,
      locale: localeName,
      other: 'لا شيء يطابق «‎$query» مع عوامل التصفية هذه',
      one: 'لا شيء يطابق «‎$query» مع عامل التصفية هذا',
    );
    return '$_temp0';
  }

  @override
  String activityNothingMatches(String query) {
    return 'لا شيء يطابق «‎$query».';
  }

  @override
  String activityNothingMatchesIn(String budget, String query) {
    return 'لا شيء في ‎$budget يطابق «‎$query».';
  }

  @override
  String activityMatchWithoutFilter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف يطابق دون عامل التصفية هذا.',
      many: '$count مصروفًا يطابق دون عامل التصفية هذا.',
      few: '$count مصاريف تطابق دون عامل التصفية هذا.',
      two: 'مصروفان يطابقان دون عامل التصفية هذا.',
      one: 'مصروف واحد يطابق دون عامل التصفية هذا.',
    );
    return '$_temp0';
  }

  @override
  String activityMatchWithoutFilters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف يطابق دون عوامل التصفية هذه.',
      many: '$count مصروفًا يطابق دون عوامل التصفية هذه.',
      few: '$count مصاريف تطابق دون عوامل التصفية هذه.',
      two: 'مصروفان يطابقان دون عوامل التصفية هذه.',
      one: 'مصروف واحد يطابق دون عوامل التصفية هذه.',
    );
    return '$_temp0';
  }

  @override
  String activityLeadSpent(String amount) {
    return 'صُرف ‎$amount';
  }

  @override
  String activityLeadSpentIn(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'صُرف ‎$amount في $count يوم',
      many: 'صُرف ‎$amount في $count يومًا',
      few: 'صُرف ‎$amount في $count أيام',
      two: 'صُرف ‎$amount في يومين',
      one: 'صُرف ‎$amount في يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String activityNotActive(String budget) {
    return 'ليست الميزانية النشطة. «اليوم» يتبع ‎$budget.';
  }

  @override
  String get activityEachKeepsBudget => 'يبقى كل مصروف في ميزانيته';

  @override
  String activityBudgetShown(String name) {
    return 'الميزانية المعروضة: ‎$name. تغيير الميزانية';
  }

  @override
  String activityMenuBudgetShown(String name) {
    return 'الميزانية المعروضة: ‎$name. تغيير الميزانيات';
  }

  @override
  String activityMenuBudgetsShown(String names) {
    return 'الميزانيات المعروضة: ‎$names. تغيير الميزانيات';
  }

  @override
  String get activityChooseBudgets => 'اختر الميزانيات';

  @override
  String get activityNoActiveBudget => 'لا ميزانية نشطة';

  @override
  String activityNowActive(String name) {
    return '‎$name نشطة الآن. «اليوم» يتبعها.';
  }

  @override
  String activityShowingOnly(String name) {
    return 'يُعرض ‎$name فقط.';
  }

  @override
  String activityAcross(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'في $count ميزانية',
      many: 'في $count ميزانية',
      few: 'في $count ميزانيات',
      two: 'في ميزانيتين',
      one: 'في ميزانية واحدة',
    );
    return '$_temp0';
  }

  @override
  String get activitySummary => 'الملخص';

  @override
  String activitySummaryCountAverage(int count, String average) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف · بمتوسط ‎$average لكل مصروف',
      many: '$count مصروفًا · بمتوسط ‎$average لكل مصروف',
      few: '$count مصاريف · بمتوسط ‎$average لكل مصروف',
      two: 'مصروفان · بمتوسط ‎$average لكل مصروف',
      one: 'مصروف واحد · بمتوسط ‎$average لكل مصروف',
    );
    return '$_temp0';
  }

  @override
  String get activityBudgetsLoadFailed =>
      'تعذّر تحميل ميزانياتك. حاول مرة أخرى.';

  @override
  String get activityRefreshFailed =>
      'تعذّر تحديث المصاريف. حاول مرة أخرى بعد قليل.';

  @override
  String get activityLoadFailedTitle => 'تعذّر تحميل المصاريف';

  @override
  String get activityLoadFailedMessage =>
      'مصاريفك لا تزال على هذا الجهاز. حاول مرة أخرى بعد قليل.';

  @override
  String get activitySelectOneBudget => 'اختر ميزانية واحدة على الأقل للدمج.';

  @override
  String activityDayTitleToday(String date) {
    return 'اليوم، ‎$date';
  }

  @override
  String activityDayOf(String spent, String target) {
    return '‎$spent من ‎$target';
  }

  @override
  String activityDayShownOf(String shown, String spent) {
    return 'يظهر ‎$shown من ‎$spent مُنفَق';
  }

  @override
  String activityDayLeft(String amount) {
    return '‎$amount متبقٍّ';
  }

  @override
  String activityDayUnder(String amount) {
    return '‎$amount دون الحد';
  }

  @override
  String activityDayOver(String amount) {
    return '‎$amount فوق الحد';
  }

  @override
  String activitySpentAmount(String amount) {
    return 'صُرف ‎$amount';
  }

  @override
  String activityItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عنصر',
      many: '$count عنصرًا',
      few: '$count عناصر',
      two: 'عنصران',
      one: 'عنصر واحد',
    );
    return '$_temp0';
  }

  @override
  String get activityUncategorised => 'بلا فئة';

  @override
  String activityOnTab(String tab) {
    return 'ادفع لاحقًا، ‎$tab';
  }

  @override
  String get activityAddedWhileLocked => 'أُضيف أثناء القفل';

  @override
  String get activityRowLocked => 'أُضيف أثناء القفل';

  @override
  String get activityInfoAction => 'تفاصيل المصروف والميزانية';

  @override
  String get activityMoreActions => 'المزيد من الإجراءات';

  @override
  String activityCategoryAndTime(String category, String time) {
    return '‎$category، ‎$time';
  }

  @override
  String activityRowBudget(String name) {
    return 'الميزانية ‎$name';
  }

  @override
  String activityRowTag(String tag) {
    return 'الوسم ‎$tag';
  }

  @override
  String get activityRowReceipt => 'إيصال مرفق';

  @override
  String activityPaidTab(String tab) {
    return 'دُفع ‎$tab';
  }

  @override
  String get activityPayLaterPayment => 'دفعة «ادفع لاحقًا»';

  @override
  String activityPayLaterPaymentAt(String time) {
    return 'دفعة «ادفع لاحقًا» · ‎$time';
  }

  @override
  String get activityNotSpending => 'ليس إنفاقًا';

  @override
  String activityPaidTabLabel(String tab, String amount) {
    return 'دُفع ‎$tab، ‎$amount، دفعة «ادفع لاحقًا»، ليست إنفاقًا';
  }

  @override
  String activityPaidTabLabelAt(String tab, String amount, String time) {
    return 'دُفع ‎$tab، ‎$amount، ‎$time، دفعة «ادفع لاحقًا»، ليست إنفاقًا';
  }

  @override
  String activityBudgetStarted(String name) {
    return 'بدأت ‎$name';
  }

  @override
  String activityBudgetEnded(String name) {
    return 'انتهت ‎$name';
  }

  @override
  String activityBudgetMarkerDetail(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$amount · $count يوم',
      many: '‎$amount · $count يومًا',
      few: '‎$amount · $count أيام',
      two: '‎$amount · يومان',
      one: '‎$amount · يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String get activityClearFilters => 'مسح عوامل التصفية';

  @override
  String get activityClearSearch => 'مسح البحث';

  @override
  String get activityNoExpensesTitle => 'لا مصاريف بعد';

  @override
  String get activityNoExpensesMessage =>
      'سجّل ما تصرفه وسيظهر هنا مجمّعًا حسب اليوم.';

  @override
  String get activityAddFirst => 'أضف أول مصروف';

  @override
  String get activityNothingToShow => 'لا شيء لعرضه';

  @override
  String get activityNothingToShowMessage => 'ستظهر مصاريفك هنا.';

  @override
  String get activityEmptySearch => 'لا شيء يطابق هذا البحث';

  @override
  String get activityEmptySearchFilter => 'لا شيء يطابق البحث وعامل التصفية';

  @override
  String get activityEmptySearchFilters => 'لا شيء يطابق البحث وعوامل التصفية';

  @override
  String get activityEmptyFilter => 'لا شيء يطابق عامل التصفية هذا';

  @override
  String get activityEmptyFilters => 'لا شيء يطابق عوامل التصفية هذه';

  @override
  String activityInBudget(String budget) {
    return ' في ‎$budget';
  }

  @override
  String get activityInTheseBudgets => ' في هذه الميزانيات';

  @override
  String activityHidesSearch(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يُخفي هذا البحث جميع المصاريف الـ$count‎$where.',
      many: 'يُخفي هذا البحث جميع المصاريف الـ$count‎$where.',
      few: 'يُخفي هذا البحث جميع المصاريف الـ$count‎$where.',
      two: 'يُخفي هذا البحث المصروفين كليهما‎$where.',
      one: 'يُخفي هذا البحث المصروف الوحيد‎$where.',
    );
    return '$_temp0';
  }

  @override
  String activityHidesSearchFilter(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يُخفي البحث وعامل التصفية جميع المصاريف الـ$count‎$where.',
      many: 'يُخفي البحث وعامل التصفية جميع المصاريف الـ$count‎$where.',
      few: 'يُخفي البحث وعامل التصفية جميع المصاريف الـ$count‎$where.',
      two: 'يُخفي البحث وعامل التصفية المصروفين كليهما‎$where.',
      one: 'يُخفي البحث وعامل التصفية المصروف الوحيد‎$where.',
    );
    return '$_temp0';
  }

  @override
  String activityHidesSearchFilters(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يُخفي البحث وعوامل التصفية جميع المصاريف الـ$count‎$where.',
      many: 'يُخفي البحث وعوامل التصفية جميع المصاريف الـ$count‎$where.',
      few: 'يُخفي البحث وعوامل التصفية جميع المصاريف الـ$count‎$where.',
      two: 'يُخفي البحث وعوامل التصفية المصروفين كليهما‎$where.',
      one: 'يُخفي البحث وعوامل التصفية المصروف الوحيد‎$where.',
    );
    return '$_temp0';
  }

  @override
  String activityHidesFilter(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يُخفي عامل التصفية هذا جميع المصاريف الـ$count‎$where.',
      many: 'يُخفي عامل التصفية هذا جميع المصاريف الـ$count‎$where.',
      few: 'يُخفي عامل التصفية هذا جميع المصاريف الـ$count‎$where.',
      two: 'يُخفي عامل التصفية هذا المصروفين كليهما‎$where.',
      one: 'يُخفي عامل التصفية هذا المصروف الوحيد‎$where.',
    );
    return '$_temp0';
  }

  @override
  String activityHidesFilters(int count, String where) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تُخفي عوامل التصفية هذه جميع المصاريف الـ$count‎$where.',
      many: 'تُخفي عوامل التصفية هذه جميع المصاريف الـ$count‎$where.',
      few: 'تُخفي عوامل التصفية هذه جميع المصاريف الـ$count‎$where.',
      two: 'تُخفي عوامل التصفية هذه المصروفين كليهما‎$where.',
      one: 'تُخفي عوامل التصفية هذه المصروف الوحيد‎$where.',
    );
    return '$_temp0';
  }

  @override
  String get activityBudgetsAlone =>
      'تظهر بدايات الميزانيات ونهاياتها فقط حين لا يكون هناك بحث أو عامل تصفية آخر.';

  @override
  String get activityNoBudgetMarkers => 'لم تبدأ أي ميزانية ولم تنتهِ.';

  @override
  String get activityWhatNoExpense => 'لا مصروف';

  @override
  String get activityWhatNoBill => 'لا دفعة فاتورة';

  @override
  String activityWhatNoCategoryExpense(String category) {
    return 'لا مصروف من فئة ‎$category';
  }

  @override
  String activityWhatNoCategoryBill(String category) {
    return 'لا دفعة فاتورة من فئة ‎$category';
  }

  @override
  String activityWhatBetween(String min, String max) {
    return ' بين ‎$min و‎$max';
  }

  @override
  String activityWhatAtLeast(String amount) {
    return ' بمبلغ ‎$amount أو أكثر';
  }

  @override
  String activityWhatAtMost(String amount) {
    return ' بمبلغ ‎$amount أو أقل';
  }

  @override
  String activityWhatMatching(String query) {
    return ' يطابق «‎$query»';
  }

  @override
  String activityWhatTagged(String tags) {
    return ' موسوم بـ ‎$tags';
  }

  @override
  String get activityWhatReceipt => ' مع إيصال';

  @override
  String get activityWhatPaidLater => ' دُفع لاحقًا';

  @override
  String get activityWhatToday => ' اليوم';

  @override
  String get activityWhatYesterday => ' أمس';

  @override
  String get activityWhatThisWeek => ' هذا الأسبوع';

  @override
  String get activityWhatLastWeek => ' الأسبوع الماضي';

  @override
  String get activityWhatThisMonth => ' هذا الشهر';

  @override
  String get activityWhatLastMonth => ' الشهر الماضي';

  @override
  String get activityWhatThisYear => ' هذا العام';

  @override
  String activityWhatOn(String date) {
    return ' في ‎$date';
  }

  @override
  String activityWhatIn(String dates) {
    return ' خلال ‎$dates';
  }

  @override
  String activityWhatSince(String date) {
    return ' منذ ‎$date';
  }

  @override
  String activityWhatUpTo(String date) {
    return ' حتى ‎$date';
  }

  @override
  String get activityWhatNotBills => '، دون احتساب دفعات الفواتير';

  @override
  String get activityWhatEnd => '.';

  @override
  String get activityInfoCombinedTitle => 'المصاريف مجتمعة';

  @override
  String get activityInfoCombinedWhat =>
      'قائمة واحدة تعرض مصاريف كل ميزانية اخترتها، لتقارن بينها أو تراجعها معًا. الميزانيات نفسها لا تُدمج: تحتفظ كل واحدة بمبلغها وفترتها وصرفها الآمن اليوم.';

  @override
  String get activityInfoCombinedHow =>
      'تُحمَّل مصاريف الميزانيات المختارة في قائمة واحدة، مجمّعة حسب اليوم ومرتبة كما تختار. يعدّ السطر تحت الرقائق المصاريفَ الظاهرة بعد البحث والتصفية ويجمعها.';

  @override
  String get activityInfoCombinedNotes =>
      '• يبقى كل مصروف تابعًا لميزانيته الأصلية، ويُظهر الوسم في كل صف أيّها\n• اضغط على رمز المعلومات في الصف لترى ميزانية المصروف وفئته ومبلغه وتاريخه ووقته\n• يمكن اختيار الميزانيات غير المؤرشفة فقط\n• يعمل البحث والتصفية والترتيب على كل الميزانيات المختارة\n• افتح قائمة الميزانيات تحت العنوان لتغيير الميزانيات أو العودة إلى ميزانيتك النشطة';

  @override
  String get activityInfoWhat =>
      'كل مصروف في ميزانيتك النشطة. «حسب اليوم» يضعها على الخط يومًا بيوم: يقول كل يوم ما صُرف مقابل مبلغ ذلك اليوم وهل انتهى دون الحد أو فوقه. «حسب الفئة» يرتّب أين ذهب المال. اضغط على اسم الميزانية تحت العنوان لتبديل الميزانية أو عرض الميزانيات معًا.';

  @override
  String get activityInfoHow =>
      'مبلغ اليوم هو صرفه الآمن: ما كان متاحًا للصرف ذلك الصباح موزّعًا على الأيام المتبقية. «دون الحد» أو «فوق الحد» هو ذلك المبلغ ناقص ما صُرف في اليوم. مع تفعيل تصفية أو بحث، يقول كل يوم كم يظهر من إنفاقه.';

  @override
  String get activityInfoNotes =>
      '• تضيّق رقائق الفئات و«الترتيب والتصفية» القائمة؛ يقول السطر تحت الرقائق كم مصروفًا يظهر، و«مسح عوامل التصفية» يُنهي ذلك\n• «المبلغ الأعلى» و«المبلغ الأدنى» يرتّبان قائمة واحدة عبر كل الأيام\n• ينتمي كل مصروف إلى ميزانية واحدة ويُحتسب في صرفها الآمن اليوم\n• اسحب المصروف نحو اليمين لحذفه: يُسأل عنه أولًا، ويُتاح التراجع لمدة 4 ثوانٍ بعده\n• اضغط مطوّلًا على مصروف لتعديله أو تكراره أو نقله أو حذفه';

  @override
  String get spendingMixedCurrencies =>
      'هذه الميزانيات بعملات مختلفة، لذا لا يمكن جمع فئاتها معًا.';

  @override
  String get spendingViewOne => 'عرض ميزانية واحدة';

  @override
  String get spendingShowsByDay => 'يعرضها حسب اليوم';

  @override
  String get spendingNotOverYet => 'لا تجاوز في أي يوم حتى الآن';

  @override
  String spendingOverOnDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تجاوز في $count يوم',
      many: 'تجاوز في $count يومًا',
      few: 'تجاوز في $count أيام',
      two: 'تجاوز في يومين',
      one: 'تجاوز في يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String spendingOverOn(String days) {
    return 'تجاوز في ‎$days';
  }

  @override
  String get spendingDayByDay => 'يومًا بيوم';

  @override
  String spendingDayByDayLabel(String summary) {
    return 'يومًا بيوم، ‎$summary';
  }

  @override
  String get activityInfoSheetTitle => 'معلومات المصروف';

  @override
  String get activityInfoSheetSub => 'ينتمي هذا المصروف إلى ميزانية واحدة فقط.';

  @override
  String get activityUnknownBudget => 'ميزانية غير معروفة';

  @override
  String get activityTime => 'الوقت';

  @override
  String get activityNotSet => 'غير محدد';

  @override
  String get activityMenuArchived => 'مؤرشفة';

  @override
  String activityMenuDayOf(String day, String total, String date) {
    return 'اليوم ‎$day من ‎$total، تنتهي ‎$date';
  }

  @override
  String activityMenuStarts(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تبدأ ‎$date، مدتها $count يوم',
      many: 'تبدأ ‎$date، مدتها $count يومًا',
      few: 'تبدأ ‎$date، مدتها $count أيام',
      two: 'تبدأ ‎$date، مدتها يومان',
      one: 'تبدأ ‎$date، مدتها يوم واحد',
    );
    return '$_temp0';
  }

  @override
  String activityMenuEnded(String date) {
    return 'انتهت ‎$date';
  }

  @override
  String get activityMenuAbout => 'عن الميزانيات وهذه القائمة';

  @override
  String get activityMenuShownTitle => 'معروضة في الإنفاق';

  @override
  String get activityMenuActiveTitle => 'الميزانية النشطة';

  @override
  String activityMenuShowsAll(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يعرض «الإنفاق» جميعها ($count). «اليوم» يتبع ‎$name.',
      two: 'يعرض «الإنفاق» كلتيهما. «اليوم» يتبع ‎$name.',
    );
    return '$_temp0';
  }

  @override
  String get activityMenuFollowIt => '«اليوم» و«الإنفاق» يتبعانها.';

  @override
  String get activityMenuOneList => 'قائمة واحدة في الإنفاق';

  @override
  String get activityMenuShowOne => 'اعرض واحدة فقط. «اليوم» يتبعها.';

  @override
  String get activityMenuLoading => 'جارٍ تحميل ميزانياتك…';

  @override
  String get activityMenuNeedsBudgets => 'يلزم تحميل ميزانياتك';

  @override
  String get activityMenuChange => 'تغيير الميزانيات';

  @override
  String get activityMenuTogether => 'عرض الميزانيات معًا';

  @override
  String get activityMenuAddRemove => 'أضف ميزانية أو أزلها';

  @override
  String get activityMenuTwoOrMore => 'قائمة واحدة من ميزانيتين أو أكثر';

  @override
  String get activityMenuPeriods => 'فترات سابقة وتواريخ أخرى';

  @override
  String get activityMenuPeriodsLine => 'راجع ما مضى دون تغيير «اليوم»';

  @override
  String get activityMenuManage => 'إدارة الميزانيات';

  @override
  String get activityMenuManageLine => 'أضف أو عدّل أو أرشف';

  @override
  String get activityMenuTickOne => 'حدّد ميزانية أخرى';

  @override
  String activityMenuShowingThese(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تُعرض هذه الـ$count الآن',
      many: 'تُعرض هذه الـ$count الآن',
      few: 'تُعرض هذه الـ$count الآن',
      two: 'تُعرض هاتان الآن',
      one: 'تُعرض هذه الآن',
    );
    return '$_temp0';
  }

  @override
  String activityMenuShowTogether(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اعرض $count ميزانية معًا',
      many: 'اعرض $count ميزانية معًا',
      few: 'اعرض $count ميزانيات معًا',
      two: 'اعرض الميزانيتين معًا',
      one: 'اعرض الميزانية',
    );
    return '$_temp0';
  }

  @override
  String get activityMenuTogetherTitle => 'عرض معًا';

  @override
  String get activityMenuTogetherSub =>
      'حدّد ميزانيتين أو أكثر. تحتفظ كل ميزانية بمبلغها وتواريخها.';

  @override
  String get activityMenuLoadingBudgets => 'جارٍ تحميل الميزانيات';

  @override
  String get activityMenuLoadFailed => 'تعذّر تحميل ميزانياتك. لم يتغيّر شيء.';

  @override
  String get activitySheetShow => 'عرض';

  @override
  String get activitySheetWhen => 'متى';

  @override
  String get activitySheetThisBudget => 'هذه الميزانية';

  @override
  String get activitySheetDates => 'التواريخ…';

  @override
  String activitySheetDatesChange(String range) {
    return 'التواريخ: ‎$range. تغيير';
  }

  @override
  String get activitySheetChooseDates => 'اختر التواريخ';

  @override
  String get activitySheetAllCategories => 'كل الفئات';

  @override
  String activitySheetCategoryChange(String name) {
    return 'الفئة: ‎$name. تغيير';
  }

  @override
  String get activitySheetSort => 'الترتيب';

  @override
  String get activitySheetMoreFilters => 'تصفية إضافية';

  @override
  String get activitySheetMoreFiltersValue => 'المبلغ، الوسوم، الإيصال';

  @override
  String get activitySheetAtLeast => 'على الأقل';

  @override
  String get activitySheetAtMost => 'على الأكثر';

  @override
  String get activitySheetTags => 'الوسوم';

  @override
  String get activitySheetReceiptOnly => 'مع إيصال فقط';

  @override
  String activitySheetLineLabel(String label, String value) {
    return '‎$label: ‎$value';
  }

  @override
  String get activityDatesTapFirst => 'اضغط على أول يوم، ثم على آخر يوم.';

  @override
  String activityDatesNone(String days) {
    return '‎$days · لا مصاريف';
  }

  @override
  String activityDatesCount(int count, String days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$days · $count مصروف',
      many: '‎$days · $count مصروفًا',
      few: '‎$days · $count مصاريف',
      two: '‎$days · مصروفان',
      one: '‎$days · مصروف واحد',
    );
    return '$_temp0';
  }

  @override
  String get activityDatesHelp =>
      'اضغط على أول يوم، ثم على آخر يوم. الأيام بعد اليوم لا مصاريف فيها بعد.';

  @override
  String get activityDatesNoExpenses => 'لا مصاريف في هذه الأيام';

  @override
  String activityDatesDayToday(String day) {
    return '‎$day، اليوم';
  }

  @override
  String activityDatesDayLater(String day) {
    return '‎$day، لا مصاريف بعد';
  }

  @override
  String get activityFilterFromDate => 'من تاريخ';

  @override
  String get activityFilterToDate => 'إلى تاريخ';

  @override
  String get activityFilterTitle => 'عوامل التصفية';

  @override
  String get activityFilterReset => 'إعادة الضبط';

  @override
  String get activityFilterDateRange => 'نطاق التاريخ';

  @override
  String get activityFilterFrom => 'من';

  @override
  String get activityFilterTo => 'إلى';

  @override
  String get activityFilterClearStart => 'مسح تاريخ البداية';

  @override
  String get activityFilterClearEnd => 'مسح تاريخ النهاية';

  @override
  String get activityFilterAmountRange => 'نطاق المبلغ';

  @override
  String get activityFilterMin => 'الأدنى';

  @override
  String get activityFilterMax => 'الأقصى';

  @override
  String get activityFilterTagHint => 'أضف وسمًا، مثل غداء';

  @override
  String get activityFilterAddTag => 'إضافة وسم';

  @override
  String get activityFilterReceiptOnly => 'المصاريف ذات الإيصال فقط';

  @override
  String get expenseOpenFailed => 'تعذّر فتح هذا المصروف. حاول مرة أخرى.';

  @override
  String get expenseChooseBudgetFirst => 'اختر ميزانية لهذا المصروف أولًا.';

  @override
  String get expenseAdded => 'أُضيف المصروف';

  @override
  String get expenseSaveFailed => 'تعذّر حفظ المصروف. حاول مرة أخرى.';

  @override
  String get expenseUpdated => 'حُدّث المصروف';

  @override
  String get expenseChangesFailed => 'تعذّر حفظ تغييراتك. حاول مرة أخرى.';

  @override
  String get expenseDeleteFailed => 'تعذّر حذف المصروف. حاول مرة أخرى.';

  @override
  String get expenseDeleted => 'حُذف المصروف';

  @override
  String get expenseBack => 'عاد المصروف';

  @override
  String get expenseRestoreFailed => 'تعذّر استعادة المصروف. حاول مرة أخرى.';

  @override
  String get expenseNotFound => 'المصروف غير موجود';

  @override
  String get expenseIdEmpty => 'لا يمكن أن يكون معرّف المصروف فارغًا';

  @override
  String get expenseInvalidReceipt => 'مسار الإيصال غير صالح';

  @override
  String expenseTooManyTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لا يمكن إضافة أكثر من $count وسم',
      many: 'لا يمكن إضافة أكثر من $count وسمًا',
      few: 'لا يمكن إضافة أكثر من $count وسوم',
      two: 'لا يمكن إضافة أكثر من وسمين',
      one: 'لا يمكن إضافة أكثر من وسم واحد',
    );
    return '$_temp0';
  }

  @override
  String expenseTagTooLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يمكن أن يصل الوسم إلى $count حرف',
      many: 'يمكن أن يصل الوسم إلى $count حرفًا',
      few: 'يمكن أن يصل الوسم إلى $count أحرف',
      two: 'يمكن أن يصل الوسم إلى حرفين',
      one: 'يمكن أن يصل الوسم إلى حرف واحد',
    );
    return '$_temp0';
  }

  @override
  String expenseTagLimit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'يمكنك إضافة حتى $count وسم',
      many: 'يمكنك إضافة حتى $count وسمًا',
      few: 'يمكنك إضافة حتى $count وسوم',
      two: 'يمكنك إضافة وسمين فقط',
      one: 'يمكنك إضافة وسم واحد فقط',
    );
    return '$_temp0';
  }

  @override
  String expenseTagAlready(String tag) {
    return 'مضاف مسبقًا باسم ‎$tag';
  }

  @override
  String expenseRemoveTag(String tag) {
    return 'إزالة الوسم ‎$tag';
  }

  @override
  String get expenseAddTagHint => 'أضف وسمًا';

  @override
  String get expenseFinishFailed => 'تعذّر إتمام ذلك. حاول مرة أخرى.';

  @override
  String get expenseEditTitle => 'تعديل المصروف';

  @override
  String get expenseTitle => 'المصروف';

  @override
  String get expenseBackToSpending => 'العودة إلى الإنفاق';

  @override
  String get expenseOpenFailedTitle => 'تعذّر فتح هذا المصروف';

  @override
  String get expenseOpenFailedMessage =>
      'لا يزال على هذا الجهاز. حاول مرة أخرى بعد قليل.';

  @override
  String get expenseNotFoundMessage => 'ربما حُذف من شاشة أخرى.';

  @override
  String get expenseBackToExpenses => 'العودة إلى المصاريف';

  @override
  String expenseFromBudget(String budget) {
    return 'من ‎$budget';
  }

  @override
  String expenseCategoryFromBudget(String category, String budget) {
    return '‎$category، من ‎$budget';
  }

  @override
  String get expenseShareOfDay => 'حصته من اليوم';

  @override
  String expenseShareValue(String percent, String amount) {
    return '‎$percent% من ‎$amount';
  }

  @override
  String get expenseReceipt => 'الإيصال';

  @override
  String get expensePaidBill => 'فاتورة مدفوعة';

  @override
  String expenseOnTab(String tab) {
    return 'على ‎$tab';
  }

  @override
  String expenseTabPaidOf(String paid, String amount) {
    return 'دُفع ‎$paid من ‎$amount';
  }

  @override
  String get expenseDuplicate => 'تكرار';

  @override
  String get expenseMoveToBudget => 'نقل إلى ميزانية أخرى';

  @override
  String get expenseDeleteExpense => 'حذف المصروف';

  @override
  String expenseAddedOn(String date) {
    return 'أُضيف ‎$date';
  }

  @override
  String expenseAddedEdited(String date, String edited) {
    return 'أُضيف ‎$date، وعُدّل ‎$edited';
  }

  @override
  String get expenseOpenPhoto => 'فتح الصورة';

  @override
  String get expenseNotOnPhone => 'ليست على هذا الهاتف';

  @override
  String get expenseReceiptUnavailable => 'الإيصال غير متاح';

  @override
  String get expenseDuplicateHint => 'ابدأ مصروفًا جديدًا بالتفاصيل نفسها';

  @override
  String get expenseUndoHint => 'يمكنك التراجع خلال ثوانٍ قليلة';

  @override
  String expenseDeleteTitle(String name) {
    return 'حذف ‎$name؟';
  }

  @override
  String get expenseDeleteTitleUnnamed => 'حذف هذا المصروف؟';

  @override
  String expenseEffectTodaysAmount(String amount) {
    return 'يصبح مبلغ اليوم ‎$amount.';
  }

  @override
  String expenseEffectOverToday(String amount) {
    return 'يصبح تجاوز اليوم ‎$amount.';
  }

  @override
  String expenseEffectLeftToday(String amount) {
    return 'يصبح المتبقي اليوم ‎$amount.';
  }

  @override
  String expenseFacts(String amount, String when) {
    return '‎$amount، ‎$when.';
  }

  @override
  String expenseFactsTime(String amount, String when, String time) {
    return '‎$amount، ‎$when الساعة ‎$time.';
  }

  @override
  String expenseFactsCategory(String amount, String category, String when) {
    return '‎$amount على ‎$category، ‎$when.';
  }

  @override
  String expenseFactsCategoryTime(
    String amount,
    String category,
    String when,
    String time,
  ) {
    return '‎$amount على ‎$category، ‎$when الساعة ‎$time.';
  }

  @override
  String get expenseNoOtherBudget => 'لا توجد ميزانية أخرى للنقل إليها.';

  @override
  String expenseMoveCurrency(String currency) {
    return 'تستخدم ‎$currency. لا تُحوَّل المبالغ، لذا لا يمكن نقل هذا المصروف إليها.';
  }

  @override
  String expenseMoveOutside(String date) {
    return 'تاريخ هذا المصروف ‎$date، خارج هذه الفترة.';
  }

  @override
  String get expenseMoveTitle => 'النقل إلى ميزانية';

  @override
  String get expenseMoveRule =>
      'يجب أن يقع تاريخ المصروف داخل فترة الميزانية، وأن تستخدم الميزانية العملة نفسها.';

  @override
  String expensePaidBillMoveHint(String title) {
    return 'فاتورة مدفوعة: ‎$title. نقله يفصله عن الفاتورة.';
  }

  @override
  String get expensePaidBillMoveRowHint =>
      'يفصله عن الفاتورة. لا يمكن التراجع عن ذلك.';

  @override
  String expenseBillStaysPaidIf(String title) {
    return 'إذا حذفت هذا المصروف أو نقلته، تبقى ‎$title مدفوعة.';
  }

  @override
  String expenseBillBackTodaysAmount(String amount, String figure) {
    return 'يعود ‎$amount إلى المتاح للصرف، ويصبح مبلغ اليوم ‎$figure.';
  }

  @override
  String expenseBillBackOverToday(String amount, String figure) {
    return 'يعود ‎$amount إلى المتاح للصرف، ويصبح تجاوز اليوم ‎$figure.';
  }

  @override
  String expenseBillBackLeftToday(String amount, String figure) {
    return 'يعود ‎$amount إلى المتاح للصرف، ويصبح المتبقي اليوم ‎$figure.';
  }

  @override
  String expenseBillStaysPaid(String title) {
    return 'تبقى ‎$title مدفوعة.';
  }

  @override
  String get expenseDateHelp => 'تاريخ المصروف';

  @override
  String get expenseSelectDate => 'اختر التاريخ';

  @override
  String expenseDateLabel(String value) {
    return 'التاريخ، ‎$value';
  }

  @override
  String expenseDateLabelError(String value, String error) {
    return 'التاريخ، ‎$value، ‎$error';
  }

  @override
  String get expenseTimeHelp => 'وقت المصروف';

  @override
  String get expenseSelectTime => 'اختر الوقت';

  @override
  String expenseTimeLabel(String value) {
    return 'الوقت، ‎$value';
  }

  @override
  String expenseOutsidePeriod(String budget, String dates) {
    return 'خارج فترة ميزانية ‎$budget (‎$dates).';
  }

  @override
  String get expenseCameraFailed =>
      'تعذّر فتح الكاميرا. تأكد من أن Monivo يمكنه استخدامها.';

  @override
  String get expenseImageFailed => 'تعذّر إرفاق تلك الصورة. جرّب صورة أخرى.';

  @override
  String get expenseAttachReceipt => 'إرفاق إيصال';

  @override
  String get expenseTakePhoto => 'التقاط صورة';

  @override
  String get expenseFromGallery => 'الاختيار من المعرض';

  @override
  String get expenseAddPhoto => 'إضافة صورة';

  @override
  String get expenseKeptOnPhone => 'تُحفظ على هذا الهاتف فقط.';

  @override
  String get expenseReplace => 'استبدال';

  @override
  String get expenseReceiptMissingTitle => 'هذه الصورة ليست على هذا الهاتف';

  @override
  String get expenseReceiptMissingMessage =>
      'ربما حُذفت، أو جاءت من نسخة احتياطية لهاتف آخر.';

  @override
  String get expenseRemoveReceipt => 'إزالة الإيصال';

  @override
  String get expenseChooseAnother => 'اختيار صورة أخرى';

  @override
  String get expenseReceiptRemoved => 'أُزيل الإيصال';

  @override
  String get expenseReceiptPhoto => 'صورة الإيصال';

  @override
  String get expenseChooseCategory => 'اختر فئة';

  @override
  String get expenseFindCategory => 'ابحث عن فئة';

  @override
  String get expenseNotUsedYet => 'لم تُستخدم بعد';

  @override
  String expenseCategoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فئة',
      many: '$count فئة',
      few: '$count فئات',
      two: 'فئتان',
      one: 'فئة واحدة',
    );
    return '$_temp0';
  }

  @override
  String expenseCategoryCountRanked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فئة، الأكثر استخدامًا أولًا',
      many: '$count فئة، الأكثر استخدامًا أولًا',
      few: '$count فئات، الأكثر استخدامًا أولًا',
      two: 'فئتان، الأكثر استخدامًا أولًا',
      one: 'فئة واحدة، الأكثر استخدامًا أولًا',
    );
    return '$_temp0';
  }

  @override
  String expenseNoCategoryMatch(String query) {
    return 'لا فئة تطابق «‎$query»';
  }

  @override
  String get expenseDiscardChangesTitle => 'تجاهل التغييرات؟';

  @override
  String get expenseDiscardChangesMessage => 'لم تُحفظ تغييراتك.';

  @override
  String expenseTabCurrency(String tab, String currency) {
    return 'الحساب ‎$tab بعملة ‎$currency. اختر ميزانية بعملة ‎$currency، أو حسابًا آخر.';
  }

  @override
  String expenseCountInTitle(String currency) {
    return 'احتسابه بعملة ‎$currency؟';
  }

  @override
  String expenseCountInMessage(String budget, String currency, String amount) {
    return 'تستخدم ‎$budget عملة ‎$currency، لذا سيُحتسب هذا المصروف فيها ‎$amount. لا يُحوَّل المبلغ؛ تأكد أنه بعملة ‎$currency قبل الحفظ.';
  }

  @override
  String expenseSaveIn(String currency) {
    return 'الحفظ بعملة ‎$currency';
  }

  @override
  String get expenseGoBack => 'رجوع';

  @override
  String get expenseChooseCategoryError => 'اختر فئة لهذا المصروف.';

  @override
  String get expenseChooseBudgetError =>
      'اختر الميزانية التي ينتمي إليها هذا المصروف.';

  @override
  String get expenseChangesSaved => 'حُفظت التغييرات';

  @override
  String get expenseSaveChanges => 'حفظ التغييرات';

  @override
  String expenseDayTime(String day, String time) {
    return '‎$day، ‎$time';
  }

  @override
  String expenseWhenNoTime(String day) {
    return 'التاريخ: ‎$day، بلا وقت. تغيير';
  }

  @override
  String expenseWhenLabel(String value) {
    return 'التاريخ والوقت: ‎$value. تغيير';
  }

  @override
  String get expenseDateAndTime => 'التاريخ والوقت';

  @override
  String get expenseNoTime => 'بلا وقت';

  @override
  String get expenseTapToChange => 'اضغط للتغيير';

  @override
  String expenseWasTapToChange(String amount) {
    return 'كان ‎$amount · اضغط للتغيير';
  }

  @override
  String get expenseCategoriesFailed => 'تعذّر تحميل الفئات.';

  @override
  String get expenseDetails => 'التفاصيل';

  @override
  String get expenseBudgetsFailed => 'تعذّر تحميل ميزانياتك.';

  @override
  String get expenseCreateBudgetFirst => 'أنشئ ميزانية قبل إضافة المصاريف.';

  @override
  String get expenseCreate => 'إنشاء';

  @override
  String expenseBudgetDates(String dates) {
    return '‎$dates. تُحسب كل ميزانية وحدها.';
  }

  @override
  String get expenseDifferentCurrency => 'عملة مختلفة';

  @override
  String expenseDifferentCurrencyMessage(String budget, String currency) {
    return 'تستخدم ‎$budget عملة ‎$currency. لا يُحوَّل المبلغ، لذا أدخله بعملة ‎$currency.';
  }

  @override
  String get expenseBillNoTab => 'لا يمكن وضع دفعات الفواتير على حساب.';

  @override
  String get expenseWhichTab => 'أي حساب';

  @override
  String expenseEarlierStays(String day, String budget, String amount) {
    return 'الإنفاق يوم ‎$day يُخصم مما تبقّى لبقية ‎$budget، لذا يبقى مبلغ اليوم ‎$amount.';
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
          'الإنفاق يوم ‎$day يُخصم مما تبقّى لبقية ‎$budget، لذا ينخفض مبلغ اليوم بمقدار ‎$by (‎$change موزّعة على الأيام الـ$count المتبقية).',
      many:
          'الإنفاق يوم ‎$day يُخصم مما تبقّى لبقية ‎$budget، لذا ينخفض مبلغ اليوم بمقدار ‎$by (‎$change موزّعة على الأيام الـ$count المتبقية).',
      few:
          'الإنفاق يوم ‎$day يُخصم مما تبقّى لبقية ‎$budget، لذا ينخفض مبلغ اليوم بمقدار ‎$by (‎$change موزّعة على الأيام الـ$count المتبقية).',
      two:
          'الإنفاق يوم ‎$day يُخصم مما تبقّى لبقية ‎$budget، لذا ينخفض مبلغ اليوم بمقدار ‎$by (‎$change موزّعة على اليومين المتبقيين).',
      one:
          'الإنفاق يوم ‎$day يُخصم مما تبقّى لبقية ‎$budget، لذا ينخفض مبلغ اليوم بمقدار ‎$by (‎$change موزّعة على اليوم المتبقي).',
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
          'الإنفاق يوم ‎$day يُخصم مما تبقّى لبقية ‎$budget، لذا يرتفع مبلغ اليوم بمقدار ‎$by (‎$change موزّعة على الأيام الـ$count المتبقية).',
      many:
          'الإنفاق يوم ‎$day يُخصم مما تبقّى لبقية ‎$budget، لذا يرتفع مبلغ اليوم بمقدار ‎$by (‎$change موزّعة على الأيام الـ$count المتبقية).',
      few:
          'الإنفاق يوم ‎$day يُخصم مما تبقّى لبقية ‎$budget، لذا يرتفع مبلغ اليوم بمقدار ‎$by (‎$change موزّعة على الأيام الـ$count المتبقية).',
      two:
          'الإنفاق يوم ‎$day يُخصم مما تبقّى لبقية ‎$budget، لذا يرتفع مبلغ اليوم بمقدار ‎$by (‎$change موزّعة على اليومين المتبقيين).',
      one:
          'الإنفاق يوم ‎$day يُخصم مما تبقّى لبقية ‎$budget، لذا يرتفع مبلغ اليوم بمقدار ‎$by (‎$change موزّعة على اليوم المتبقي).',
    );
    return '$_temp0';
  }

  @override
  String get expenseTodaysAmount => 'مبلغ اليوم';

  @override
  String get expenseOverToday => 'تجاوز اليوم';

  @override
  String get expenseLeftToday => 'المتبقي اليوم';

  @override
  String get expenseEarlierDay => 'يوم سابق';

  @override
  String expenseWasArrow(String amount) {
    return '‎$amount ←';
  }

  @override
  String expenseWasNow(String amount) {
    return 'كان ‎$amount، والآن';
  }

  @override
  String get expenseIconRestaurant => 'مطعم';

  @override
  String get expenseIconFastFood => 'وجبات سريعة';

  @override
  String get expenseIconCafe => 'مقهى';

  @override
  String get expenseIconGroceries => 'بقالة';

  @override
  String get expenseIconShoppingCart => 'عربة تسوق';

  @override
  String get expenseIconShoppingBag => 'حقيبة تسوق';

  @override
  String get expenseIconClothes => 'ملابس';

  @override
  String get expenseIconFuel => 'وقود';

  @override
  String get expenseIconCar => 'سيارة';

  @override
  String get expenseIconBus => 'حافلة';

  @override
  String get expenseIconTrain => 'قطار';

  @override
  String get expenseIconFlights => 'رحلات طيران';

  @override
  String get expenseIconHotel => 'فندق';

  @override
  String get expenseIconHome => 'المنزل';

  @override
  String get expenseIconElectricity => 'كهرباء';

  @override
  String get expenseIconWater => 'ماء';

  @override
  String get expenseIconInternet => 'إنترنت';

  @override
  String get expenseIconPhone => 'هاتف';

  @override
  String get expenseIconLaptop => 'حاسوب محمول';

  @override
  String get expenseIconSubscriptions => 'اشتراكات';

  @override
  String get expenseIconMovies => 'أفلام';

  @override
  String get expenseIconMusic => 'موسيقى';

  @override
  String get expenseIconGames => 'ألعاب';

  @override
  String get expenseIconFitness => 'لياقة';

  @override
  String get expenseIconSpa => 'منتجع صحي';

  @override
  String get expenseIconHospital => 'مستشفى';

  @override
  String get expenseIconMedicine => 'دواء';

  @override
  String get expenseIconEducation => 'تعليم';

  @override
  String get expenseIconChildcare => 'رعاية الأطفال';

  @override
  String get expenseIconPets => 'حيوانات أليفة';

  @override
  String get expenseIconGifts => 'هدايا';

  @override
  String get expenseIconCelebration => 'احتفال';

  @override
  String get expenseIconCharity => 'تبرعات';

  @override
  String get expenseIconRepairs => 'إصلاحات';

  @override
  String get expenseIconCleaning => 'تنظيف';

  @override
  String get expenseIconPayments => 'مدفوعات';

  @override
  String get expenseIconReceipt => 'إيصال';

  @override
  String get expenseIconWallet => 'محفظة';

  @override
  String get expenseIconSavings => 'مدخرات';

  @override
  String get expenseIconWork => 'عمل';

  @override
  String get expenseIconOther => 'أخرى';

  @override
  String get expenseIconGeneral => 'عام';

  @override
  String get outsideWidgetEmpty => 'ما تشتريه في يومين أو أكثر يظهر هنا.';

  @override
  String outsideLockedItem(String amount, String category) {
    return '‏‎$amount ‎$category';
  }

  @override
  String outsideRecordAgainSpokenLocked(String item) {
    return 'سجّل مرة أخرى، ‎$item';
  }

  @override
  String outsideRecordAgainSpoken(String title, String amount) {
    return 'سجّل مرة أخرى، ‎$title، ‎$amount';
  }

  @override
  String outsideRecordAgainSpokenTab(String title, String amount, String tab) {
    return 'سجّل مرة أخرى، ‎$title، ‎$amount، على حساب ‎$tab';
  }

  @override
  String outsideRecordAgainSpokenToday(String title, String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سجّل مرة أخرى، ‎$title، ‎$amount. سُجّل $count اليوم من قبل',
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
          'سجّل مرة أخرى، ‎$title، ‎$amount، على حساب ‎$tab. سُجّل $count اليوم من قبل',
    );
    return '$_temp0';
  }

  @override
  String outsideAdded(String item) {
    return 'أُضيف ‎$item';
  }

  @override
  String outsideAddedOnTab(String item, String tab) {
    return 'أُضيف ‎$item، على حساب ‎$tab';
  }

  @override
  String outsideAddedIn(String item, String category) {
    return 'أُضيف ‎$item، في ‎$category';
  }

  @override
  String outsideLockedAdded(String amount) {
    return 'أُضيف ‎$amount.';
  }

  @override
  String outsideAddedAgain(String title, String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُضيف ‎$title ‎$amount مرة أخرى ($count اليوم)',
    );
    return '$_temp0';
  }

  @override
  String outsideAgain(String title) {
    return '‏‎$title مرة أخرى';
  }

  @override
  String outsideUndoSpokenLocked(String item) {
    return 'تراجع عن ‎$item';
  }

  @override
  String outsideUndoSpoken(String title, String amount) {
    return 'تراجع عن ‎$title ‎$amount';
  }

  @override
  String get outsideNamesHidden => 'الأسماء مخفية';

  @override
  String outsideRemoved(String title, String amount) {
    return 'أُزيل ‎$title ‎$amount';
  }

  @override
  String outsideRemovedAmount(String amount) {
    return 'أُزيل ‎$amount';
  }

  @override
  String outsideSentenceEnd(String sentence) {
    return '‏‎$sentence.';
  }

  @override
  String outsideToBudget(String name) {
    return 'إلى ‎$name';
  }

  @override
  String outsideLeftToday(String amount) {
    return '‏‎$amount متبقٍّ اليوم';
  }

  @override
  String outsideOverToday(String amount) {
    return '‏‎$amount فوق مبلغ اليوم';
  }

  @override
  String outsideLeftWas(String left, String before) {
    return '‏‎$left، وكان ‎$before';
  }

  @override
  String get outsideOverTitle => 'فوق مبلغ اليوم';

  @override
  String outsideStaysToday(String amount) {
    return 'يبقى مبلغ اليوم ‎$amount';
  }

  @override
  String get outsideAddExpense => 'إضافة مصروف';

  @override
  String get outsideLocked => 'مقفل';

  @override
  String get outsideSafeSpendingTitle => 'الصرف الآمن اليوم';

  @override
  String get outsideOpenToSee => 'افتح Monivo لترى الصرف الآمن اليوم.';

  @override
  String get outsideLockScreenAddTitle => 'الإضافة من شاشة القفل';

  @override
  String get outsideLockScreenAddOn =>
      'يضيف مربع Monivo دون فتح القفل. يعرض رقم اليوم فقط، ولا يعرض سجلك أبدًا.';

  @override
  String get outsideLockScreenAddOff => 'يطلب منك مربع Monivo فتح القفل أولًا';

  @override
  String get outsideLockScreenAddBlocked => 'أوقف قفل التطبيق لاستخدام هذا';

  @override
  String outsideAdding(String item) {
    return 'جارٍ إضافة ‎$item…';
  }

  @override
  String outsideNotAdded(String item) {
    return 'لم يُضَف ‎$item';
  }

  @override
  String get outsideWindowNoBudget => 'لا ميزانية جارية. أعدّ واحدة في Monivo.';

  @override
  String outsideWindowEnded(String name, String date) {
    return 'انتهت ‎$name في ‎$date. ابدأ فترتها التالية في Monivo.';
  }

  @override
  String outsideWindowNotStarted(String name, String date) {
    return 'تبدأ ‎$name في ‎$date.';
  }

  @override
  String get outsideStaleDay =>
      'كان هذا الاختصار ليوم آخر. افتح Monivo لإضافته اليوم.';

  @override
  String get outsideOpenMonivo => 'فتح Monivo';

  @override
  String outsideTabNow(String tab, String amount) {
    return '‏‎$tab الآن ‎$amount';
  }

  @override
  String outsideOverNote(String share, String amount) {
    return '‏‎$share، لذا سيكون الغد نحو ‎$amount.';
  }

  @override
  String get outsideUndoFailed => 'تعذّر التراجع عنه. حاول مرة أخرى.';

  @override
  String get outsideUnlock => 'فتح القفل';

  @override
  String get outsideSaveNoBudget => 'لا ميزانية جارية اليوم لحفظ هذا فيها.';

  @override
  String tileOver(String amount) {
    return 'تجاوز ‎$amount';
  }

  @override
  String tileLeft(String amount) {
    return 'متبقٍّ ‎$amount';
  }

  @override
  String get tileTapToAdd => 'اضغط للإضافة';

  @override
  String tileSpoken(String rest) {
    return 'Monivo: ‎$rest. أضف مصروفًا';
  }

  @override
  String get tileUnlockToAdd => 'افتح القفل للإضافة';

  @override
  String get tileLockedSpoken => 'Monivo: أضف مصروفًا. يُفتح القفل أولًا';

  @override
  String get tileStale => 'اضغط للتحديث';

  @override
  String get tileError => 'تعذّر التحميل';

  @override
  String get tileTapToOpen => 'اضغط للفتح';

  @override
  String get tileErrorSpoken => 'Monivo: تعذّر التحميل. يفتح Monivo';

  @override
  String get tileNoBudget => 'لا ميزانية';

  @override
  String get tileTapToSetUp => 'اضغط للإعداد';

  @override
  String get tileNoBudgetSpoken =>
      'Monivo: لا ميزانية جارية. يفتح Monivo لإعداد واحدة';

  @override
  String tileStarts(String date) {
    return 'تبدأ ‎$date';
  }

  @override
  String get tileStartsShort => 'تبدأ';

  @override
  String tileStartsSpoken(String name, String date) {
    return 'Monivo: تبدأ ‎$name في ‎$date. يفتح Monivo';
  }

  @override
  String get tileEnded => 'انتهت الميزانية';

  @override
  String get tileEndedShort => 'انتهت';

  @override
  String get tileTapToStart => 'اضغط للبدء';

  @override
  String tileEndedSpoken(String name) {
    return 'Monivo: انتهت ‎$name. يفتح Monivo';
  }

  @override
  String get tileLockedOpenSpoken => 'Monivo: أضف مصروفًا';

  @override
  String get tileStaleSpoken =>
      'Monivo: أضف مصروفًا. يظهر رقم اليوم بعد أن يتحدّث التطبيق';

  @override
  String shortcutAdd(String title, String amount) {
    return 'أضف ‎$title ‎$amount';
  }

  @override
  String get shortcutNewExpense => 'مصروف جديد';

  @override
  String get shortcutPinnedGone => 'لم يعد في Monivo';

  @override
  String get shortcutLockedPinMessage =>
      'قفل التطبيق مُفعّل. افتح Monivo للإضافة.';

  @override
  String shortcutNotAdded(String title) {
    return 'لم يُضَف ‎$title.';
  }

  @override
  String get shortcutNotRunning => 'ميزانيته غير جارية اليوم.';

  @override
  String get notifyTypedHint => 'المبلغ، ثم ما اشتريت';

  @override
  String get notifyNew => 'جديد';

  @override
  String get notifyConvert => 'تحويل';

  @override
  String get notifyCheck => 'تحقّق';

  @override
  String get notifyOther => 'أخرى';

  @override
  String get notifyPressToUndo => 'اضغط مطولًا للتراجع.';

  @override
  String notifyStatusNothing(String budget) {
    return '‏‎$budget · لم يُصرف شيء بعد.';
  }

  @override
  String notifyStatusSpent(String budget, String spent, String amount) {
    return '‏‎$budget · صُرف ‎$spent من ‎$amount.';
  }

  @override
  String notifyTitleSeveral(String budget, String rest) {
    return '‏‎$budget: ‎$rest';
  }

  @override
  String notifyAdded(String item) {
    return 'أُضيف ‎$item.';
  }

  @override
  String notifyAddedOnTab(String item, String tab) {
    return 'أُضيف ‎$item، على حساب ‎$tab.';
  }

  @override
  String notifyAddedIn(String item, String category) {
    return 'أُضيف ‎$item، في ‎$category.';
  }

  @override
  String notifyAddedTo(String item, String budget) {
    return 'أُضيف ‎$item إلى ‎$budget.';
  }

  @override
  String notifyAddedToOnTab(String item, String budget, String tab) {
    return 'أُضيف ‎$item إلى ‎$budget، على حساب ‎$tab.';
  }

  @override
  String notifyAddedToIn(String item, String budget, String category) {
    return 'أُضيف ‎$item إلى ‎$budget، في ‎$category.';
  }

  @override
  String notifyTomorrowAbout(String amount) {
    return 'غدًا نحو ‎$amount.';
  }

  @override
  String notifyAskCategory(String item) {
    return 'لم يُحفظ ‎$item بعد: أي فئة؟';
  }

  @override
  String notifyNoAmount(String typed) {
    return 'لم يُضَف شيء: «‎$typed» بلا مبلغ. ردّ بمثل «120 غداء».';
  }

  @override
  String notifyOtherCurrency(
    String budget,
    String currency,
    String typed,
    String typedCurrency,
    String sign,
  ) {
    return 'لم يُضَف شيء: ‎$budget بعملة ‎$currency و«‎$typed» بعملة ‎$typedCurrency. ردّ بـ ‎$sign، أو حوّله في Monivo.';
  }

  @override
  String notifyTwoNumbers(String typed) {
    return 'لم يُضَف شيء: «‎$typed» فيه رقمان. تحقّق منه في الإضافة السريعة.';
  }

  @override
  String notifyNoDecimals(String currency) {
    return 'لم يُضَف شيء: المبالغ بعملة ‎$currency بلا كسور عشرية.';
  }

  @override
  String notifyTooPrecise(String currency, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'لم يُضَف شيء: المبالغ بعملة ‎$currency لها $count منزلة عشرية على الأكثر.',
      many:
          'لم يُضَف شيء: المبالغ بعملة ‎$currency لها $count منزلة عشرية على الأكثر.',
      few:
          'لم يُضَف شيء: المبالغ بعملة ‎$currency لها $count منازل عشرية على الأكثر.',
      two:
          'لم يُضَف شيء: المبالغ بعملة ‎$currency لها منزلتان عشريتان على الأكثر.',
      one:
          'لم يُضَف شيء: المبالغ بعملة ‎$currency لها منزلة عشرية واحدة على الأكثر.',
    );
    return '$_temp0';
  }

  @override
  String get notifyCurrencyInr => 'الروبية';

  @override
  String get notifyCurrencyUsd => 'الدولار';

  @override
  String get notifyCurrencyEur => 'اليورو';

  @override
  String get notifyCurrencyGbp => 'الجنيه الإسترليني';

  @override
  String get notifyCurrencyJpy => 'الين';

  @override
  String get notifyCurrencyAed => 'الدرهم';

  @override
  String get notifyCurrencyOmr => 'الريال';

  @override
  String get notifyCurrencyAud => 'الدولار الأسترالي';

  @override
  String get notifyCurrencyCad => 'الدولار الكندي';

  @override
  String get notifyCurrencySgd => 'الدولار السنغافوري';

  @override
  String get notifyTodayTitle => 'الصرف الآمن اليوم';

  @override
  String get notifyNoBudgetBody =>
      'لا ميزانية جارية اليوم. افتح التطبيق لمراجعة ميزانياتك.';

  @override
  String notifyNotStarted(String name, String date) {
    return 'لا ميزانية جارية اليوم. تبدأ ‎$name في ‎$date؛ اضغط لعرضها.';
  }

  @override
  String notifyEndedTitle(String name) {
    return 'انتهت ‎$name';
  }

  @override
  String notifyEndedBody(String next) {
    return '‏‎$next جاهزة للبدء. اضغط لفتح «اليوم» وبدئها.';
  }

  @override
  String get notifyUnavailableBody => 'افتح Monivo لترى الصرف الآمن اليوم.';

  @override
  String get notifyChannelName => 'تذكيرات الميزانية';

  @override
  String get notifyChannelDescription =>
      'تذكير يومي بالصرف الآمن اليوم وملخص مسائي';

  @override
  String get notifyEveningTitle => 'ملخص المساء';

  @override
  String get notifyEveningUnavailable => 'افتح Monivo لمراجعة اليوم.';

  @override
  String get notifyBillsUnavailable =>
      'الفواتير غير متاحة: قد يكون المبلغ مرتفعًا.';

  @override
  String get notifyNoBudgetToday => 'لا ميزانية جارية اليوم.';

  @override
  String notifyEveningSpent(String budget, String spent, String amount) {
    return '‏‎$budget: صُرف ‎$spent من ‎$amount.';
  }

  @override
  String notifyEveningNothing(String budget) {
    return '‏‎$budget: لم يُصرف شيء اليوم.';
  }

  @override
  String notifyEndsAtMidnight(String budget) {
    return 'تنتهي ‎$budget عند منتصف الليل.';
  }

  @override
  String notifyBudgetLine(String budget, String value) {
    return '‏‎$budget: ‎$value';
  }

  @override
  String notifyBudgetLineMayBeHigh(String budget, String value) {
    return '‏‎$budget: ‎$value (قد يكون مرتفعًا)';
  }

  @override
  String notifyMorningSame(String budget) {
    return '‏‎$budget · مثل أمس.';
  }

  @override
  String notifyMorningDown(String budget, String amount) {
    return '‏‎$budget · أقل من ‎$amount أمس.';
  }

  @override
  String notifyMorningUp(String budget, String amount) {
    return '‏‎$budget · أعلى من ‎$amount أمس.';
  }

  @override
  String get notifyPerBudget => 'الصرف الآمن اليوم لكل ميزانية';

  @override
  String get notifyAnd => ' و';

  @override
  String notifyEndedSeveral(String names) {
    return 'انتهت ‎$names';
  }

  @override
  String notifyEndedSavingsMet(String name) {
    return 'انتهت ‎$name: تحقّق هدف الادخار';
  }

  @override
  String notifyEndedSavingsShort(String name, String amount) {
    return 'انتهت ‎$name: هدف الادخار ناقص ‎$amount';
  }

  @override
  String notifyEndedUnder(String name, String amount) {
    return 'انتهت ‎$name تحت الميزانية بـ ‎$amount';
  }

  @override
  String notifyEndedOver(String name, String amount) {
    return 'انتهت ‎$name فوق الميزانية بـ ‎$amount';
  }

  @override
  String notifyReadyToStart(String next) {
    return '‏‎$next جاهزة للبدء.';
  }

  @override
  String get notifyOneTapOnToday => 'نقرة واحدة في «اليوم».';

  @override
  String notifyMorningTitle(String amount) {
    return 'يمكنك اليوم صرف ‎$amount';
  }

  @override
  String notifyOverBudget(String budget, String amount) {
    return '‏‎$budget: صرفت ‎$amount أكثر من مبلغ هذه الميزانية. لا شيء متاح للصرف اليوم.';
  }

  @override
  String notifyOvercommitted(String budget, String amount) {
    return '‏‎$budget: الفواتير والمال المُجنَّب أكثر مما تبقّى بـ ‎$amount. لا شيء متاح للصرف اليوم.';
  }

  @override
  String notifyNothingFreeAfter(String budget) {
    return '‏‎$budget: لا شيء متاح للصرف اليوم بعد الفواتير والمال المُجنَّب.';
  }

  @override
  String notifyNothingFree(String budget) {
    return '‏‎$budget: لا شيء متاح للصرف اليوم.';
  }

  @override
  String notifyOverBudgetShort(String amount) {
    return 'تجاوز الميزانية بـ ‎$amount';
  }

  @override
  String notifyShortBy(String amount) {
    return 'ناقص ‎$amount';
  }

  @override
  String get notifyNothingFreeShort => 'لا شيء متاح للصرف';

  @override
  String get widgetMayBeHigh => 'قد يكون المبلغ مرتفعًا';

  @override
  String get widgetBillsUnavailable =>
      'الفواتير غير متاحة، لذا قد يكون مبلغ اليوم مرتفعًا.';

  @override
  String widgetSummary(String hero, String left, String days) {
    return '‏‎$hero ‎$left، ‎$days.';
  }

  @override
  String get widgetSafeToday => 'آمن اليوم';

  @override
  String get widgetSpentToday => 'صُرف اليوم';

  @override
  String get widgetOverToday => 'فوق مبلغ اليوم';

  @override
  String get widgetLeftToday => 'متبقٍّ اليوم';

  @override
  String get widgetNoBudgetTitle => 'لا ميزانية جارية';

  @override
  String get widgetNoBudgetBody => 'افتح Monivo لبدء ميزانية أو اختيارها.';

  @override
  String widgetStart(String name) {
    return 'ابدأ ‎$name';
  }

  @override
  String get widgetErrorTitle => 'تعذّر تحميل ميزانيتك';

  @override
  String get widgetErrorBody => 'افتح Monivo وحاول مرة أخرى.';

  @override
  String get widgetErrorShort => 'تعذّر التحميل';

  @override
  String reportBudgetLine(String name) {
    return 'ميزانية ‎$name';
  }

  @override
  String get reportSwitchBudget => 'تبديل الميزانية';

  @override
  String reportMakeActive(String name) {
    return 'اجعل ‎$name نشطة';
  }

  @override
  String reportNowActive(String name) {
    return 'أصبحت ‎$name ميزانيتك النشطة. صفحة اليوم تتبعها الآن.';
  }

  @override
  String get reportBudgetPeriods => 'فترة الميزانية';

  @override
  String reportEndedOn(String date) {
    return 'انتهت ‎$date';
  }

  @override
  String reportStartsOnDate(String date) {
    return 'تبدأ ‎$date';
  }

  @override
  String reportDayOf(String day, String total) {
    return 'اليوم ‎$day من ‎$total';
  }

  @override
  String get reportOtherDates => 'تواريخ أخرى';

  @override
  String reportOtherDatesShowing(String what) {
    return 'تواريخ أخرى: ‎$what';
  }

  @override
  String get reportOtherDatesIntro =>
      'تتبع التقارير ميزانياتك. اختر هنا أي فترة أخرى من الأيام.';

  @override
  String get reportThisWeek => 'هذا الأسبوع';

  @override
  String get reportLast30Days => 'آخر 30 يومًا';

  @override
  String get reportThisMonth => 'هذا الشهر';

  @override
  String get reportEarlierBudgets => 'ميزانيات سابقة';

  @override
  String reportEarlierBudgetsSub(String name) {
    return '‎$name وما قبلها، واحدة في كل مرة';
  }

  @override
  String get reportCustomDates => 'تواريخ تختارها…';

  @override
  String get reportCustomDatesSub => 'أي بداية ونهاية';

  @override
  String get reportCustomShort => 'تواريخ تختارها';

  @override
  String reportStretchSpent(String dates, String spent) {
    return '‎$dates · صُرف ‎$spent';
  }

  @override
  String reportClosedUnder(String name, String amount) {
    return 'أُغلقت ‎$name بـ ‎$amount دون الحد';
  }

  @override
  String reportClosedOver(String name, String amount) {
    return 'أُغلقت ‎$name بـ ‎$amount فوق الحد';
  }

  @override
  String reportSpentAmount(String amount) {
    return 'المصروف ‎$amount';
  }

  @override
  String reportResultUnder(String amount) {
    return '‎$amount دون الحد';
  }

  @override
  String reportResultOver(String amount) {
    return '‎$amount فوق الحد';
  }

  @override
  String reportResultLeft(String amount) {
    return '‎$amount متبقٍّ';
  }

  @override
  String reportSpentOf(String budget) {
    return 'المصروف من ‎$budget';
  }

  @override
  String get reportDays => 'الأيام';

  @override
  String reportDaysSplit(String under, String over) {
    return '‎$under دون الحد، ‎$over فوق الحد';
  }

  @override
  String reportAverageWithoutBills(String bills) {
    return 'دون احتساب الفواتير المُجنَّبة (‎$bills)';
  }

  @override
  String get reportDaysItWentOver => 'الأيام التي تجاوزت الحد';

  @override
  String get reportNoDayOver => 'لم يتجاوز أي يوم الحد';

  @override
  String reportEveryDayWithin(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بقي كل يوم من الأيام الـ$count ضمن صرفه الآمن.',
      many: 'بقي كل يوم من الأيام الـ$count ضمن صرفه الآمن.',
      few: 'بقي كل يوم من الأيام الـ$count ضمن صرفه الآمن.',
      two: 'بقي كلا اليومين ضمن صرفه الآمن.',
      one: 'بقي اليوم الوحيد ضمن صرفه الآمن.',
    );
    return '$_temp0';
  }

  @override
  String reportDaysOverIntro(int total, String over) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'تجاوز ‎$over من $total يوم الحد.',
      many: 'تجاوز ‎$over من $total يومًا الحد.',
      few: 'تجاوز ‎$over من $total أيام الحد.',
      two: 'تجاوز ‎$over من يومين الحد.',
      one: 'تجاوز ‎$over من يوم واحد الحد.',
    );
    return '$_temp0';
  }

  @override
  String reportDaysOverIntroTop(int total, String over) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'تجاوز ‎$over من $total يوم الحد؛ هذه الثلاثة بأكبر فرق.',
      many: 'تجاوز ‎$over من $total يومًا الحد؛ هذه الثلاثة بأكبر فرق.',
      few: 'تجاوز ‎$over من $total أيام الحد؛ هذه الثلاثة بأكبر فرق.',
      two: 'تجاوز ‎$over من يومين الحد؛ هذه الثلاثة بأكبر فرق.',
      one: 'تجاوز ‎$over من يوم واحد الحد؛ هذه الثلاثة بأكبر فرق.',
    );
    return '$_temp0';
  }

  @override
  String reportSeeAllDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'عرض الأيام الـ$count كلها',
      many: 'عرض الأيام الـ$count كلها',
      few: 'عرض الأيام الـ$count كلها',
      two: 'عرض اليومين',
      one: 'عرض اليوم',
    );
    return '$_temp0';
  }

  @override
  String reportShowAllDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'إظهار الأيام الـ$count كلها',
      many: 'إظهار الأيام الـ$count كلها',
      few: 'إظهار الأيام الـ$count كلها',
      two: 'إظهار اليومين',
      one: 'إظهار اليوم',
    );
    return '$_temp0';
  }

  @override
  String reportIsRunning(String name) {
    return '‎$name جارية';
  }

  @override
  String reportHandOver(String amount, String date) {
    return '‎$amount حتى ‎$date.';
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
    return '‎$amount حتى ‎$date. الصرف الآمن اليوم ‎$today، محسوبًا من ‎$active وحدها؛ لا يُضاف ‎$result المتبقي من ‎$ended.';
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
    return '‎$amount حتى ‎$date. الصرف الآمن اليوم ‎$today، محسوبًا من ‎$active وحدها؛ لا يُخصم تجاوز ‎$ended البالغ ‎$result.';
  }

  @override
  String reportSee(String name) {
    return 'عرض ‎$name';
  }

  @override
  String reportStartsOn(String name, String date) {
    return 'تبدأ ‎$name ‎$date';
  }

  @override
  String reportNotStartedMessage(String amount, String date, String daily) {
    return '‎$amount حتى ‎$date، ‎$daily في اليوم. يمتلئ «يومًا بيوم» و«أين ذهب المال» من حينها.';
  }

  @override
  String reportHandOverToStartUnder(
    String amount,
    String date,
    String daily,
    String ended,
    String result,
  ) {
    return '‎$amount حتى ‎$date، ‎$daily في اليوم من حينها. لا يُضاف ‎$result المتبقي من ‎$ended.';
  }

  @override
  String reportHandOverToStartOver(
    String amount,
    String date,
    String daily,
    String ended,
    String result,
  ) {
    return '‎$amount حتى ‎$date، ‎$daily في اليوم من حينها. لا يُخصم تجاوز ‎$ended البالغ ‎$result.';
  }

  @override
  String reportSpentOfSoFar(String amount, String budget) {
    return 'صُرف ‎$amount من ‎$budget حتى الآن';
  }

  @override
  String reportTrackSpoken(String budget, String parts) {
    return 'من ‎$budget: ‎$parts';
  }

  @override
  String reportOutcomeSpoken(String budget, String spent, String left) {
    return 'من ‎$budget: صُرف ‎$spent، ‎$left';
  }

  @override
  String get reportOpenDayHint => 'يفتح مصاريف ذلك اليوم';

  @override
  String reportRowDay(String weekday, String day) {
    return '‎$weekday ‎$day';
  }

  @override
  String reportAmountOf(String spent, String target) {
    return '‎$spent من ‎$target';
  }

  @override
  String reportDaySub(String spent, String target, String result) {
    return '‎$spent من ‎$target · ‎$result';
  }

  @override
  String get reportNothingThatDay => 'لم يُسجَّل شيء في ذلك اليوم.';

  @override
  String reportMaking(String kind) {
    return 'جارٍ إنشاء ملف ‎$kind…';
  }

  @override
  String reportEmptyTitle(String span) {
    return 'لا مصاريف في ‎$span';
  }

  @override
  String get reportEmptyMessage =>
      'يمتلئ «يومًا بيوم» و«أين ذهب المال» كلما أضفت مصاريف.';

  @override
  String get reportAddExpense => 'إضافة مصروف';

  @override
  String get reportNoBudgetTitle => 'لا ميزانية نشطة';

  @override
  String get reportNoBudgetMessage =>
      'تتبع التقارير ميزانياتك. اختر ميزانية أو أنشئ واحدة لترى أين ذهب مالها.';

  @override
  String get reportChooseBudget => 'اختر ميزانية';

  @override
  String get reportShowThisMonth => 'عرض هذا الشهر';

  @override
  String get reportLoadFailedMessage =>
      'مصاريفك لا تزال على هذا الجهاز. حاول مرة أخرى بعد قليل.';

  @override
  String get reportBudgetUnreadable => 'تعذّر تحميل ميزانيتك. حاول مرة أخرى.';

  @override
  String get reportStaleBudget => 'تعذّر تحميل ميزانيتك';

  @override
  String get reportStaleReport => 'تعذّر تحديث التقرير';

  @override
  String get reportStaleMessage => 'هذا آخر تقرير اكتمل تحميله.';

  @override
  String get reportLoading => 'جارٍ تحميل التقارير';

  @override
  String get reportBuildFailed => 'تعذّر إنشاء هذا التقرير';

  @override
  String reportExportShared(String kind) {
    return 'تمت مشاركة تقرير ‎$kind.';
  }

  @override
  String reportExportSaved(String kind) {
    return 'حُفظ تقرير ‎$kind.';
  }

  @override
  String reportExportHandedOff(String kind) {
    return 'أُرسل تقرير ‎$kind إلى قائمة المشاركة.';
  }

  @override
  String reportExportCancelled(String kind) {
    return 'لم تتم مشاركة تقرير ‎$kind.';
  }

  @override
  String reportExportFailed(String kind) {
    return 'تعذّر تصدير تقرير ‎$kind. حاول مرة أخرى.';
  }

  @override
  String get reportExport => 'تصدير CSV أو PDF';

  @override
  String get reportExportCsv => 'تصدير CSV';

  @override
  String get reportExportPdf => 'تصدير PDF';

  @override
  String reportRecordedOver(String what, String over, String target) {
    return 'سُجّل ‎$what. اليوم فوق مبلغه بـ ‎$over، ويبقى مبلغه ‎$target.';
  }

  @override
  String reportRecordedLeft(String what, String left, String target) {
    return 'سُجّل ‎$what. بقي لليوم ‎$left من مبلغه، ويبقى مبلغه ‎$target.';
  }

  @override
  String reportSpentIn(String amount, String dates) {
    return 'صُرف ‎$amount، ‎$dates';
  }

  @override
  String get reportDailyAverage => 'المتوسط اليومي';

  @override
  String reportAverageOverFinished(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'المتوسط اليومي ‎$amount على $count يوم مكتمل.',
      many: 'المتوسط اليومي ‎$amount على $count يومًا مكتملًا.',
      few: 'المتوسط اليومي ‎$amount على $count أيام مكتملة.',
      two: 'المتوسط اليومي ‎$amount على يومين مكتملين.',
      one: 'المتوسط اليومي ‎$amount على يوم واحد مكتمل.',
    );
    return '$_temp0';
  }

  @override
  String reportAverageOverDays(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'المتوسط اليومي ‎$amount على $count يوم.',
      many: 'المتوسط اليومي ‎$amount على $count يومًا.',
      few: 'المتوسط اليومي ‎$amount على $count أيام.',
      two: 'المتوسط اليومي ‎$amount على يومين.',
      one: 'المتوسط اليومي ‎$amount على يوم واحد.',
    );
    return '$_temp0';
  }

  @override
  String reportAverageOverDaysToday(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'المتوسط اليومي ‎$amount على $count يوم، بما فيها اليوم.',
      many: 'المتوسط اليومي ‎$amount على $count يومًا، بما فيها اليوم.',
      few: 'المتوسط اليومي ‎$amount على $count أيام، بما فيها اليوم.',
      two: 'المتوسط اليومي ‎$amount على يومين، بما فيهما اليوم.',
      one: 'المتوسط اليومي ‎$amount على يوم واحد، بما فيه اليوم.',
    );
    return '$_temp0';
  }

  @override
  String reportExpensesIn(int count, String budget) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف في ‎$budget.',
      many: '$count مصروفًا في ‎$budget.',
      few: '$count مصاريف في ‎$budget.',
      two: 'مصروفان في ‎$budget.',
      one: 'مصروف واحد في ‎$budget.',
    );
    return '$_temp0';
  }

  @override
  String reportExpensesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف.',
      many: '$count مصروفًا.',
      few: '$count مصاريف.',
      two: 'مصروفان.',
      one: 'مصروف واحد.',
    );
    return '$_temp0';
  }

  @override
  String reportSameAs(String previous) {
    return 'مثل ‎$previous';
  }

  @override
  String reportLessThan(String amount, String previous) {
    return 'أقل بـ ‎$amount من ‎$previous';
  }

  @override
  String reportMoreThan(String amount, String previous) {
    return 'أكثر بـ ‎$amount من ‎$previous';
  }

  @override
  String reportSameAsLine(String previous) {
    return 'مثل ‎$previous.';
  }

  @override
  String reportLessThanLine(String amount, String previous) {
    return 'أقل بـ ‎$amount من ‎$previous.';
  }

  @override
  String reportMoreThanLine(String amount, String previous) {
    return 'أكثر بـ ‎$amount من ‎$previous.';
  }

  @override
  String reportFellMost(String name, String amount) {
    return 'كان أكبر انخفاض في ‎$name، أقل بـ ‎$amount.';
  }

  @override
  String reportRoseMost(String name, String amount) {
    return 'كانت أكبر زيادة في ‎$name، أكثر بـ ‎$amount.';
  }

  @override
  String get reportDayByDay => 'يومًا بيوم';

  @override
  String get reportLegendTarget => 'الصرف الآمن لذلك اليوم';

  @override
  String get reportLegendUnder => 'دون الحد';

  @override
  String get reportLegendOver => 'فوق الحد';

  @override
  String get reportLegendToday => 'اليوم حتى الآن';

  @override
  String get reportThatDaysAmount => 'مبلغ ذلك اليوم';

  @override
  String get reportTableKeyOver => 'ما بعده: تجاوز';

  @override
  String get reportTableLabel =>
      'يومًا بيوم: المصروف، ومبلغ ذلك اليوم، والنتيجة';

  @override
  String get reportTableDay => 'اليوم';

  @override
  String get reportTableSpentOf => 'المصروف من مبلغ ذلك اليوم';

  @override
  String get reportTableResult => 'النتيجة';

  @override
  String reportDayOfMonth(String month) {
    return 'أيام ‎$month';
  }

  @override
  String reportChartLabel(String middle) {
    return 'المصروف كل يوم مقابل الصرف الآمن لذلك اليوم. ‎$middle. يعرض الجدول أدناه كل القيم.';
  }

  @override
  String get reportChartLabelPlain =>
      'المصروف كل يوم مقابل الصرف الآمن لذلك اليوم. يعرض الجدول أدناه كل القيم.';

  @override
  String reportChartLabelShort(String middle) {
    return 'المصروف كل يوم مقابل الصرف الآمن لذلك اليوم. ‎$middle.';
  }

  @override
  String reportChartBehind(String name) {
    return '‎$name هي الخط الرمادي خلفه.';
  }

  @override
  String reportSoFar(String name) {
    return '‎$name حتى الآن';
  }

  @override
  String get reportDayOfBudget => 'أيام الميزانية';

  @override
  String reportChartOverUnder(String days) {
    return 'فوق الحد في ‎$days، ودون الحد في بقية الأيام المكتملة';
  }

  @override
  String reportChartOver(String days) {
    return 'فوق الحد في ‎$days';
  }

  @override
  String get reportChartUnderAll => 'دون الحد في كل يوم مكتمل';

  @override
  String get reportChartToday => 'اليوم جارٍ';

  @override
  String reportChartWithToday(String clause) {
    return '‎$clause؛ اليوم جارٍ';
  }

  @override
  String reportListAnd(String list, String last) {
    return '‎$list و‎$last';
  }

  @override
  String reportDaysInMonth(String days, String month) {
    return '‎$days ‎$month';
  }

  @override
  String reportAboutFree(String amount, String date) {
    return 'يتبقى نحو ‎$amount في ‎$date';
  }

  @override
  String reportAboutShort(String amount, String date) {
    return 'ينقصك نحو ‎$amount في ‎$date';
  }

  @override
  String reportForecastNote(String average) {
    return 'إذا حافظت على متوسطك البالغ ‎$average في اليوم.';
  }

  @override
  String get reportWhereItWent => 'أين ذهب المال';

  @override
  String reportShowTop(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'إظهار أعلى $count فقط',
    );
    return '$_temp0';
  }

  @override
  String reportShowAllCategories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'إظهار الفئات الـ$count كلها',
      many: 'إظهار الفئات الـ$count كلها',
      few: 'إظهار الفئات الـ$count كلها',
      two: 'إظهار الفئتين',
      one: 'إظهار الفئة',
    );
    return '$_temp0';
  }

  @override
  String get reportShowsTheseExpenses => 'يعرض هذه المصاريف';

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
      other: '‎$rank، ‎$name، ‎$amount، ‎$percent% من الإنفاق، $count مصروف',
      many: '‎$rank، ‎$name، ‎$amount، ‎$percent% من الإنفاق، $count مصروفًا',
      few: '‎$rank، ‎$name، ‎$amount، ‎$percent% من الإنفاق، $count مصاريف',
      two: '‎$rank، ‎$name، ‎$amount، ‎$percent% من الإنفاق، مصروفان',
      one: '‎$rank، ‎$name، ‎$amount، ‎$percent% من الإنفاق، مصروف واحد',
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
      other:
          '‎$rank، ‎$name، ‎$amount، ‎$percent% من الإنفاق، $count مصروف، ‎$change',
      many:
          '‎$rank، ‎$name، ‎$amount، ‎$percent% من الإنفاق، $count مصروفًا، ‎$change',
      few:
          '‎$rank، ‎$name، ‎$amount، ‎$percent% من الإنفاق، $count مصاريف، ‎$change',
      two: '‎$rank، ‎$name، ‎$amount، ‎$percent% من الإنفاق، مصروفان، ‎$change',
      one:
          '‎$rank، ‎$name، ‎$amount، ‎$percent% من الإنفاق، مصروف واحد، ‎$change',
    );
    return '$_temp0';
  }

  @override
  String reportCategorySheetSub(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$amount · $count مصروف',
      many: '‎$amount · $count مصروفًا',
      few: '‎$amount · $count مصاريف',
      two: '‎$amount · مصروفان',
      one: '‎$amount · مصروف واحد',
    );
    return '$_temp0';
  }

  @override
  String get reportNoSpendingYet => 'لا إنفاق في هذه الفترة بعد';

  @override
  String reportHighest(String date, String amount) {
    return 'الأعلى ‎$date · ‎$amount';
  }

  @override
  String reportDailySpendingLabel(int count, String average) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'الإنفاق اليومي على $count يوم، بمتوسط ‎$average في اليوم',
      many: 'الإنفاق اليومي على $count يومًا، بمتوسط ‎$average في اليوم',
      few: 'الإنفاق اليومي على $count أيام، بمتوسط ‎$average في اليوم',
      two: 'الإنفاق اليومي على يومين، بمتوسط ‎$average في اليوم',
      one: 'الإنفاق اليومي على يوم واحد، بمتوسط ‎$average في اليوم',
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
          'الإنفاق اليومي على $count يوم، بمتوسط ‎$average في اليوم، الأعلى ‎$date، ‎$amount',
      many:
          'الإنفاق اليومي على $count يومًا، بمتوسط ‎$average في اليوم، الأعلى ‎$date، ‎$amount',
      few:
          'الإنفاق اليومي على $count أيام، بمتوسط ‎$average في اليوم، الأعلى ‎$date، ‎$amount',
      two:
          'الإنفاق اليومي على يومين، بمتوسط ‎$average في اليوم، الأعلى ‎$date، ‎$amount',
      one:
          'الإنفاق اليومي على يوم واحد، بمتوسط ‎$average في اليوم، الأعلى ‎$date، ‎$amount',
    );
    return '$_temp0';
  }

  @override
  String get reportNoDayChosen => 'لم يُختر يوم';

  @override
  String reportAverageLabel(String amount) {
    return 'المتوسط ‎$amount';
  }

  @override
  String reportAverageADay(String amount) {
    return 'المتوسط ‎$amount في اليوم';
  }

  @override
  String reportKeyEntry(String label, String value) {
    return '‎$label ‎$value';
  }

  @override
  String settingsDataExpenses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count مصروف',
      many: '$count مصروفًا',
      few: '$count مصروفات',
      two: 'مصروفان',
      one: 'مصروف واحد',
    );
    return '$_temp0';
  }

  @override
  String settingsDataBills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فاتورة',
      many: '$count فاتورة',
      few: '$count فواتير',
      two: 'فاتورتان',
      one: 'فاتورة واحدة',
    );
    return '$_temp0';
  }

  @override
  String settingsDataBudgets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ميزانية',
      many: '$count ميزانية',
      few: '$count ميزانيات',
      two: 'ميزانيتان',
      one: 'ميزانية واحدة',
    );
    return '$_temp0';
  }

  @override
  String settingsDataPayLaterTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حساب للدفع لاحقًا',
      many: '$count حسابًا للدفع لاحقًا',
      few: '$count حسابات للدفع لاحقًا',
      two: 'حسابان للدفع لاحقًا',
      one: 'حساب واحد للدفع لاحقًا',
    );
    return '$_temp0';
  }

  @override
  String settingsDataTabs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حساب',
      many: '$count حسابًا',
      few: '$count حسابات',
      two: 'حسابان',
      one: 'حساب واحد',
    );
    return '$_temp0';
  }

  @override
  String settingsDataCategories(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فئة',
      many: '$count فئة',
      few: '$count فئات',
      two: 'فئتان',
      one: 'فئة واحدة',
    );
    return '$_temp0';
  }

  @override
  String settingsDataRowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صف',
      many: '$count صفًا',
      few: '$count صفوف',
      two: 'صفان',
      one: 'صف واحد',
    );
    return '$_temp0';
  }

  @override
  String settingsDataAnd(String rest, String last) {
    return '‎$rest و‎$last';
  }

  @override
  String settingsDataDaysTwo(String start, String end) {
    return '‎$start و‎$end';
  }

  @override
  String settingsDataDaysRange(String start, String end) {
    return 'من ‎$start إلى ‎$end';
  }

  @override
  String settingsDataRow(String number) {
    return 'الصف ‎$number';
  }

  @override
  String settingsDataRows(String list) {
    return 'الصفوف ‎$list';
  }

  @override
  String settingsDataRowsMore(String list, int count) {
    return 'الصفوف ‎$list و$count أخرى';
  }

  @override
  String get settingsKindBudgets => 'الميزانيات';

  @override
  String get settingsKindExpenses => 'المصاريف';

  @override
  String get settingsKindPayLaterTabs => 'حسابات الدفع لاحقًا';

  @override
  String get restoreTitle => 'استعادة هذه النسخة الاحتياطية؟';

  @override
  String get restoreBackUpFirst => 'انسخ هذا الهاتف احتياطيًا أولًا';

  @override
  String get restoreWithoutBackup => 'الاستعادة دون نسخة احتياطية';

  @override
  String get restoreReplaces =>
      'تستبدل كل شيء، حتى الإعدادات، ما عدا قفل التطبيق.';

  @override
  String get restoreNotSaved =>
      'لم تُحفظ النسخة الاحتياطية. بياناتك على هذا الهاتف لم تتغير.';

  @override
  String get restoreRestoring => 'جارٍ الاستعادة…';

  @override
  String get restoreReplacingHead => 'جارٍ الاستبدال…';

  @override
  String get restoreKeepOpen => 'أبقِ Monivo مفتوحًا.';

  @override
  String restoreStepSpoken(String stage) {
    return '‎$stage. أبقِ Monivo مفتوحًا.';
  }

  @override
  String get restoreRestoredTitle => 'تمت استعادة النسخة الاحتياطية';

  @override
  String get restoreFailedTitle => 'تعذّرت استعادة هذه النسخة الاحتياطية';

  @override
  String get restoreAppLockKept => 'بقي قفل التطبيق كما كان.';

  @override
  String get restoreNothingChanged => 'لم يتغير شيء على هذا الهاتف.';

  @override
  String restoreStillHas(String holds) {
    return 'لا يزال يحتوي على ‎$holds.';
  }

  @override
  String get restoreOpenToday => 'فتح اليوم';

  @override
  String get restoreChooseAgain => 'اختر الملف مرة أخرى';

  @override
  String get restoreRestore => 'استعادة';

  @override
  String get restoreStageReading => 'قراءة النسخة الاحتياطية';

  @override
  String get restoreStageReplacing => 'استبدال بياناتك';

  @override
  String get restoreStageFigures => 'حساب أرقام اليوم';

  @override
  String restoreLostList(String list) {
    return '‎$list.';
  }

  @override
  String get restoreCouldntWrite =>
      'تعذّر على هذا الهاتف كتابة بيانات النسخة الاحتياطية.';

  @override
  String get restoreCouldntRead =>
      'تعذّرت قراءة الملف. ربما نُقل، أو لم يكتمل تنزيله.';

  @override
  String get restoreNothingWasChanged => 'لم يتغير شيء.';

  @override
  String get restoreBackupFailed =>
      'تعذّر إنشاء النسخة الاحتياطية. حاول مرة أخرى.';

  @override
  String get restoreNone => 'لا يوجد';

  @override
  String restoreDateTime(String date, String time) {
    return '‎$date، ‎$time';
  }

  @override
  String restoreFrom(String from) {
    return 'بتاريخ ‎$from.';
  }

  @override
  String get restoreNowHolds =>
      'يحمل هذا الهاتف الآن بيانات النسخة الاحتياطية.';

  @override
  String get restoreNowMatches => 'يطابق هذا الهاتف الآن النسخة الاحتياطية.';

  @override
  String restoreNowHoldsFrom(String from) {
    return 'يحمل هذا الهاتف الآن بيانات النسخة الاحتياطية المؤرخة ‎$from.';
  }

  @override
  String restoreNowMatchesFrom(String from) {
    return 'يطابق هذا الهاتف الآن النسخة الاحتياطية المؤرخة ‎$from.';
  }

  @override
  String get restoreHeadBefore => 'قبل';

  @override
  String get restoreHeadPhone => 'على هذا الهاتف';

  @override
  String get restoreHeadBackup => 'في النسخة الاحتياطية';

  @override
  String get restoreNewestExpense => 'أحدث مصروف';

  @override
  String restoreRowSpoken(String label, String shown, String backup) {
    return '‎$label: ‎$shown على هذا الهاتف، و‎$backup في النسخة الاحتياطية';
  }

  @override
  String restoreRowSpokenSame(String label, String shown, String before) {
    return '‎$label: ‎$shown على هذا الهاتف، وكان ‎$before. مثل النسخة الاحتياطية';
  }

  @override
  String restoreRowSpokenTurned(
    String label,
    String shown,
    String before,
    String backup,
  ) {
    return '‎$label: ‎$shown على هذا الهاتف، وكان ‎$before. و‎$backup في النسخة الاحتياطية';
  }

  @override
  String get restoreOnlyHereLost => 'سيُفقد ما هو موجود على هذا الهاتف فقط';

  @override
  String restoreAddedAfterLost(String day) {
    return 'سيُفقد كل ما أُضيف بعد ‎$day';
  }

  @override
  String get restoreBackupSaved => 'حُفظت النسخة الاحتياطية.';

  @override
  String get restoreBackupHandedOff =>
      'أُرسلت النسخة الاحتياطية إلى قائمة المشاركة.';

  @override
  String get restoreBackupShared => 'تمت مشاركة النسخة الاحتياطية.';

  @override
  String get restoreBackupSavedMessage =>
      'يمكن فتحها للاستعادة من المكان الذي حفظتها فيه.';

  @override
  String get restoreBackupHandedOffMessage => 'تأكد من وصولها إلى حيث أرسلتها.';

  @override
  String get restoreBackupSharedMessage =>
      'يمكن استرجاع بيانات اليوم من ذلك الملف.';

  @override
  String get restoreProgress =>
      'جارٍ استعادة نسختك الاحتياطية… أبقِ Monivo مفتوحًا.';

  @override
  String get restoreRefusedNewerTitle =>
      'تحتاج هذه النسخة الاحتياطية إلى إصدار أحدث من Monivo';

  @override
  String get restoreRefusedExportTitle => 'هذا ملف تصدير، وليس نسخة احتياطية';

  @override
  String get restoreRefusedDamagedTitle => 'لا يمكن استعادة هذا الملف';

  @override
  String get restoreRefusedDamaged =>
      'ليست نسخة احتياطية من Monivo، أو أنها تالفة.';

  @override
  String get restoreRefusedReadTitle => 'تعذّرت قراءة هذه النسخة الاحتياطية';

  @override
  String get restoreRefusedTryLater => 'حاول مرة أخرى بعد قليل.';

  @override
  String get restoreUpdateMonivo => 'تحديث Monivo';

  @override
  String get backupNewerPlain =>
      'هذه النسخة الاحتياطية من إصدار أحدث من Monivo. حدّث Monivo، ثم استعدها.';

  @override
  String backupNewerVersions(String made, String here) {
    return 'أُنشئت بـ Monivo ‎$made، وعلى هذا الهاتف ‎$here. حدّث Monivo، ثم استعدها.';
  }

  @override
  String get backupIsExport =>
      'هذا ملف تصدير من Monivo، وليس نسخة احتياطية، لذا لا يمكنه أن يحل محل بياناتك. لإضافة سجلاته، استخدم الاستيراد بدلًا من ذلك. لم يتغير شيء.';

  @override
  String get backupShareText => 'نسخة Monivo الاحتياطية';

  @override
  String get exportShareText => 'ملف تصدير Monivo';

  @override
  String get settingsRecordsCheckUnavailable => 'فحص السجلات غير متاح.';

  @override
  String get settingsRecordsCheckFailed => 'تعذّر فحص سجلاتك. حاول مرة أخرى.';

  @override
  String get settingsLoadFailed => 'تعذّر تحميل إعداداتك. حاول مرة أخرى.';

  @override
  String get currencySaveFailed => 'تعذّر حفظ العملة. حاول مرة أخرى.';

  @override
  String get currencyCodeEmpty => 'لا يمكن أن يكون رمز العملة فارغًا.';

  @override
  String get settingsRemindersSaveFailed =>
      'تعذّر حفظ إعدادات الإشعارات. حاول مرة أخرى.';

  @override
  String get settingsRemindersNotScheduled =>
      'حُفظت الإعدادات، لكن تعذّرت جدولة التذكيرات. تأكد من السماح لـ Monivo بإرسال الإشعارات في إعدادات جهازك.';

  @override
  String get settingsRemindersUpdated => 'حُدّثت الإشعارات.';

  @override
  String get settingsUnlockMonivo => 'افتح قفل Monivo';

  @override
  String get settingsLockConfirmOn => 'أكّد لتشغيل قفل التطبيق';

  @override
  String get settingsLockConfirmOff => 'أكّد لإيقاف قفل التطبيق';

  @override
  String get settingsLockStillOff =>
      'لم يتم التأكيد، لذا لا يزال قفل التطبيق متوقفًا.';

  @override
  String get settingsLockStillOn =>
      'لم يتم التأكيد، لذا لا يزال قفل التطبيق مفعّلًا.';

  @override
  String get settingsLockSaveFailed =>
      'تعذّر حفظ إعداد قفل التطبيق. حاول مرة أخرى.';

  @override
  String get exportFailed => 'تعذّر تصدير بياناتك. حاول مرة أخرى.';

  @override
  String get exportCsvSaved => 'حُفظ جدول البيانات.';

  @override
  String get exportCsvShared => 'تمت مشاركة جدول البيانات.';

  @override
  String get exportCsvHandedOff =>
      'أُرسل جدول البيانات إلى قائمة المشاركة. تأكد من وصوله إلى حيث أرسلته.';

  @override
  String get exportCsvCancelled =>
      'لم يُرسل جدول البيانات. لم يُحتفظ بشيء على هذا الهاتف.';

  @override
  String get exportJsonSaved => 'حُفظ ملف البيانات.';

  @override
  String get exportJsonShared => 'تمت مشاركة ملف البيانات.';

  @override
  String get exportJsonHandedOff =>
      'أُرسل ملف البيانات إلى قائمة المشاركة. تأكد من وصوله إلى حيث أرسلته.';

  @override
  String get exportJsonCancelled =>
      'لم يُرسل ملف البيانات. لم يُحتفظ بشيء على هذا الهاتف.';

  @override
  String settingsImportUndone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'أُلغي الاستيراد. أُخرج $count مصروف.',
      many: 'أُلغي الاستيراد. أُخرج $count مصروفًا.',
      few: 'أُلغي الاستيراد. أُخرجت $count مصروفات.',
      two: 'أُلغي الاستيراد. أُخرج مصروفان.',
      one: 'أُلغي الاستيراد. أُخرج مصروف واحد.',
    );
    return '$_temp0';
  }

  @override
  String get settingsImportUndoFailed =>
      'تعذّر التراجع عن الاستيراد. حاول مرة أخرى.';

  @override
  String get settingsImportInvalid =>
      'تعذّر استيراد هذا الملف. استخدم ملف CSV فيه أعمدة التاريخ والمبلغ والفئة، أو ملف JSON مُصدَّرًا من Monivo.';

  @override
  String get settingsImportFailed => 'تعذّر استيراد الملف. حاول مرة أخرى.';

  @override
  String get backupSavedInfo =>
      'حُفظت النسخة الاحتياطية. يمكن فتحها للاستعادة من المكان الذي حفظتها فيه.';

  @override
  String get backupHandedOffInfo =>
      'أُرسلت النسخة الاحتياطية إلى قائمة المشاركة. تأكد من وصولها إلى حيث أرسلتها.';

  @override
  String get backupNotSavedInfo =>
      'لم تُحفظ النسخة الاحتياطية. لم يُحتفظ بشيء على هذا الهاتف.';

  @override
  String get backupCreateFailed =>
      'تعذّر إنشاء النسخة الاحتياطية. حاول مرة أخرى.';

  @override
  String get restoreDoneInfo => 'تمت استعادة النسخة الاحتياطية.';

  @override
  String get restoreInvalidFile =>
      'هذا الملف ليس نسخة احتياطية من Monivo، أو أنه تالف. لم يتغير شيء.';

  @override
  String get restoreFailedInfo =>
      'تعذّرت استعادة النسخة الاحتياطية. حاول مرة أخرى.';

  @override
  String get settingsBudgetAmountUpdated => 'حُدّث مبلغ الميزانية.';

  @override
  String get settingsBudgetAmountFailed =>
      'تعذّر تغيير مبلغ الميزانية. حاول مرة أخرى.';

  @override
  String get settingsBudgetAmountZero =>
      'يجب أن يكون مبلغ الميزانية أكبر من صفر.';

  @override
  String settingsBudgetAmountTooLarge(String max) {
    return 'يجب أن يكون مبلغ الميزانية أقل من ‎$max.';
  }

  @override
  String get settingsNewPeriodStarted => 'بدأت فترة ميزانية جديدة.';

  @override
  String get settingsNewPeriodFailed =>
      'تعذّر بدء فترة ميزانية جديدة. حاول مرة أخرى.';

  @override
  String get settingsImportData => 'استيراد بيانات';

  @override
  String get settingsImportDataDetail =>
      'من جدول بيانات (CSV) أو ملف بيانات (JSON). يُضاف إلى ما هو موجود هنا.';

  @override
  String get restoreFromBackup => 'الاستعادة من نسخة احتياطية';

  @override
  String get restoreFromBackupDetail =>
      'تستبدل كل ما على هذا الهاتف. سترى ما فيها أولًا.';

  @override
  String get exportTitle => 'تصدير';

  @override
  String get exportSubtitle =>
      'يُنشئ ملفًا لمشاركته أو الاحتفاظ به أو فتحه في تطبيق آخر.';

  @override
  String get exportCsvTitle => 'جدول بيانات (CSV)';

  @override
  String get exportCsvDetail =>
      'مصاريفك، كل مصروف في صف، مع التاريخ والوقت والمبلغ والفئة والميزانية والملاحظة. يُفتح في Excel أو Numbers أو Google Sheets.';

  @override
  String get exportJsonTitle => 'ملف بيانات (JSON)';

  @override
  String get exportJsonDetail =>
      'كل بياناتك في ملف واحد: الميزانيات والمصاريف والفواتير وحسابات الدفع لاحقًا. تبقى الإعدادات على هذا الهاتف. الاستيراد يضيفها إلى ما على الهاتف؛ ولاستبدال كل شيء، استخدم النسخ الاحتياطي والاستعادة.';

  @override
  String get backupSheetSubtitle =>
      'ملف واحد فيه كل ميزانياتك ومصاريفك وفواتيرك وإعداداتك. احتفظ به في مكان آمن.';

  @override
  String get backupToDevice => 'حفظ على هذا الجهاز';

  @override
  String get backupToDeviceDetail =>
      'اختر مجلدًا، مثل التنزيلات أو الملفات. يمكن فتحها للاستعادة من هناك.';

  @override
  String get backupShare => 'مشاركة';

  @override
  String get backupShareDetail =>
      'أرسلها إلى Google Drive أو البريد الإلكتروني أو تطبيق آخر، لتحتفظ بنسخة خارج هذا الهاتف.';

  @override
  String get settingsCsvTitle => 'استيراد هذا الملف؟';

  @override
  String settingsCsvSkipAlready(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صف موجودة في Monivo بالفعل (‎$rows).',
      many: '$count صفًا موجودة في Monivo بالفعل (‎$rows).',
      few: '$count صفوف موجودة في Monivo بالفعل (‎$rows).',
      two: 'صفان موجودان في Monivo بالفعل (‎$rows).',
      one: 'صف واحد موجود في Monivo بالفعل (‎$rows).',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvSkipNoAmount(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صف بلا مبلغ (‎$rows).',
      many: '$count صفًا بلا مبلغ (‎$rows).',
      few: '$count صفوف بلا مبلغ (‎$rows).',
      two: 'صفان بلا مبلغ (‎$rows).',
      one: 'صف واحد بلا مبلغ (‎$rows).',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvSkipUnreadable(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تعذّرت قراءة $count صف (‎$rows).',
      many: 'تعذّرت قراءة $count صفًا (‎$rows).',
      few: 'تعذّرت قراءة $count صفوف (‎$rows).',
      two: 'تعذّرت قراءة صفين (‎$rows).',
      one: 'تعذّرت قراءة صف واحد (‎$rows).',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvSkipCurrency(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count صف بعملة لا تستخدمها أي من ميزانياتك (‎$rows). لا تُحوَّل المبالغ أبدًا.',
      many:
          '$count صفًا بعملة لا تستخدمها أي من ميزانياتك (‎$rows). لا تُحوَّل المبالغ أبدًا.',
      few:
          '$count صفوف بعملة لا تستخدمها أي من ميزانياتك (‎$rows). لا تُحوَّل المبالغ أبدًا.',
      two:
          'صفان بعملة لا تستخدمها أي من ميزانياتك (‎$rows). لا تُحوَّل المبالغ أبدًا.',
      one:
          'صف واحد بعملة لا تستخدمها أي من ميزانياتك (‎$rows). لا تُحوَّل المبالغ أبدًا.',
    );
    return '$_temp0';
  }

  @override
  String get settingsCsvNothingNew => 'لا جديد للاستيراد';

  @override
  String settingsCsvSpanTotal(String days, String total) {
    return '‎$days، ‎$total في المجموع';
  }

  @override
  String get settingsCsvInto => 'إلى';

  @override
  String settingsCsvRowsWontCome(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لن يُستورد $count صف',
      many: 'لن يُستورد $count صفًا',
      few: 'لن تُستورد $count صفوف',
      two: 'لن يُستورد صفان',
      one: 'لن يُستورد صف واحد',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvRowsSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سيُتخطى $count صف',
      many: 'سيُتخطى $count صفًا',
      few: 'ستُتخطى $count صفوف',
      two: 'سيُتخطى صفان',
      one: 'سيُتخطى صف واحد',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvRowsOutside(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صف خارج تواريخ ميزانيتها',
      many: '$count صفًا خارج تواريخ ميزانيتها',
      few: '$count صفوف خارج تواريخ ميزانيتها',
      two: 'صفان خارج تواريخ ميزانيتهما',
      one: 'صف واحد خارج تواريخ ميزانيته',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvOutsideKept(int count, String rows) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$rows: محفوظة، لكن لا تحسبها أي ميزانية.',
      one: '‎$rows: محفوظ، لكن لا تحسبه أي ميزانية.',
    );
    return '$_temp0';
  }

  @override
  String settingsCsvImportButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'استيراد $count مصروف',
      many: 'استيراد $count مصروفًا',
      few: 'استيراد $count مصروفات',
      two: 'استيراد مصروفين',
      one: 'استيراد مصروف واحد',
    );
    return '$_temp0';
  }

  @override
  String get settingsCsvNewBudget => 'ميزانية جديدة';

  @override
  String get settingsCsvSomeBudget => 'ميزانية';

  @override
  String settingsSentenceEnd(String text) {
    return '‎$text.';
  }

  @override
  String get settingsCsvCoverAll => 'تغطي تواريخها كل الصفوف.';

  @override
  String settingsCsvCoverSome(int covered, int count) {
    return 'تغطي تواريخها $covered من أصل $count من الصفوف.';
  }

  @override
  String settingsCsvInBudget(int count, String name) {
    return '$count في ‎$name';
  }

  @override
  String settingsCsvAsFileSays(String list) {
    return '‎$list، كما يذكر الملف.';
  }

  @override
  String get settingsCsvMadeForThese => 'أُنشئت لهذه المصاريف، لهذا الشهر.';

  @override
  String settingsCsvIntoChange(String title) {
    return 'إلى ‎$title. تغيير الميزانية';
  }

  @override
  String settingsCsvIntoDetail(String title, String detail) {
    return 'إلى ‎$title. ‎$detail';
  }

  @override
  String settingsCsvBudgetLine(String amount, String span) {
    return '‎$amount · ‎$span';
  }

  @override
  String get settingsCsvDashTo => ' إلى ';

  @override
  String settingsCsvLeftMoves(String from, String to) {
    return 'يتغير المتبقي اليوم من ‎$from إلى ‎$to.';
  }

  @override
  String settingsCsvDayBeforeOver(String from, String to, String over) {
    return 'تاريخها قبل اليوم، لذا يتغير الصرف الآمن اليوم من ‎$from إلى ‎$to، ويتجاوز اليوم الحد بـ ‎$over.';
  }

  @override
  String settingsCsvDayBeforeLeft(String from, String to, String left) {
    return 'تاريخها قبل اليوم، لذا يتغير الصرف الآمن اليوم من ‎$from إلى ‎$to، ويبقى ‎$left لليوم.';
  }

  @override
  String settingsCsvDayOver(String from, String to, String over) {
    return 'يتغير الصرف الآمن اليوم من ‎$from إلى ‎$to، ويتجاوز اليوم الحد بـ ‎$over.';
  }

  @override
  String settingsCsvDayLeft(String from, String to, String left) {
    return 'يتغير الصرف الآمن اليوم من ‎$from إلى ‎$to، ويبقى ‎$left لليوم.';
  }

  @override
  String get settingsCsvImportInto => 'الاستيراد إلى';

  @override
  String get settingsCsvNeverConverted => 'لا تُحوَّل المبالغ أبدًا.';

  @override
  String settingsCsvTargetLine(String line, int covered, int count) {
    return '‎$line. تغطي تواريخها $covered من أصل $count.';
  }

  @override
  String get settingsImportNothingNew => 'لا جديد للاستيراد.';

  @override
  String get settingsImportNewerKept => 'حيث وُجدت نسختان، حُفظت الأحدث.';

  @override
  String settingsImportExpensesImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم استيراد $count مصروف',
      many: 'تم استيراد $count مصروفًا',
      few: 'تم استيراد $count مصروفات',
      two: 'تم استيراد مصروفين',
      one: 'تم استيراد مصروف واحد',
    );
    return '$_temp0';
  }

  @override
  String settingsImportExpensesTotal(int count, String total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم استيراد $count مصروف بقيمة ‎$total',
      many: 'تم استيراد $count مصروفًا بقيمة ‎$total',
      few: 'تم استيراد $count مصروفات بقيمة ‎$total',
      two: 'تم استيراد مصروفين بقيمة ‎$total',
      one: 'تم استيراد مصروف واحد بقيمة ‎$total',
    );
    return '$_temp0';
  }

  @override
  String settingsImportExpensesUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تحديث $count مصروف',
      many: 'تم تحديث $count مصروفًا',
      few: 'تم تحديث $count مصروفات',
      two: 'تم تحديث مصروفين',
      one: 'تم تحديث مصروف واحد',
    );
    return '$_temp0';
  }

  @override
  String settingsImportAdded(String list) {
    return 'تمت إضافة ‎$list';
  }

  @override
  String settingsImportUpdated(String list) {
    return 'تم تحديث ‎$list';
  }

  @override
  String settingsImportKindAdded(int count, String names) {
    return 'أُضيف $count: ‎$names.';
  }

  @override
  String settingsImportKindUpdated(int count, String names) {
    return 'حُدّث $count إلى نسخة أحدث: ‎$names.';
  }

  @override
  String settingsImportNamesMore(String list, int count) {
    return '‎$list و$count غيرها';
  }

  @override
  String settingsImportGroupWords(String days, String amount) {
    return '‎$days، ‎$amount';
  }

  @override
  String settingsImportAlready(int count) {
    return '$count موجود في Monivo بالفعل';
  }

  @override
  String settingsImportAlreadyNoneNew(int count) {
    return '$count موجود في Monivo بالفعل، لا جديد';
  }

  @override
  String settingsImportUnreadable(int count) {
    return 'تعذّرت قراءة $count';
  }

  @override
  String settingsImportOtherCurrency(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count بعملة لا تستخدمها ميزانيتها',
    );
    return '$_temp0';
  }

  @override
  String settingsImportUpdatedNewer(int count) {
    return 'حُدّث $count إلى نسخة أحدث';
  }

  @override
  String get settingsImportNewerDetail => 'كانت نسخة الملف أحدث من نسختك.';

  @override
  String get settingsImportSameDetail => 'مثل ما لديك، لذا بقيت كما هي.';

  @override
  String settingsImportSetAside(String bill, String amount, String budget) {
    return '‎$bill ‎$amount مُجنَّبة من ‎$budget.';
  }

  @override
  String settingsImportExpensesAdded(int count) {
    return 'أُضيف $count.';
  }

  @override
  String settingsImportExpensesAddedInto(int count, String list) {
    return 'أُضيف $count: ‎$list.';
  }

  @override
  String settingsImportCategoriesReplaced(String words) {
    return 'استُبدلت بقائمة الملف. ‎$words';
  }

  @override
  String settingsImportNotImported(int count) {
    return 'لم يُستورد $count';
  }

  @override
  String settingsImportFrom(String file) {
    return 'من ‎$file';
  }

  @override
  String settingsImportFromNewer(String file) {
    return 'من ‎$file. حيث وُجدت نسختان، حُفظت الأحدث.';
  }

  @override
  String get settingsImportUndo => 'التراجع عن هذا الاستيراد';

  @override
  String settingsImportWhyDated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تاريخ الـ $count قبل اليوم، لذا تغيّر فورًا.',
      one: 'تاريخه قبل اليوم، لذا تغيّر فورًا.',
    );
    return '$_temp0';
  }

  @override
  String settingsImportWhyBill(String bill) {
    return '‎$bill مُجنَّبة الآن، لذا تغيّر فورًا.';
  }

  @override
  String get settingsImportWhyFile => 'غيّره الملف فورًا.';

  @override
  String settingsImportTodayOver(String amount) {
    return 'تجاوز اليوم الحد بـ ‎$amount.';
  }

  @override
  String settingsImportLeftToday(String amount) {
    return 'يتبقى ‎$amount اليوم.';
  }

  @override
  String settingsImportTodayTitle(String from, String to) {
    return 'الصرف الآمن اليوم من ‎$from إلى ‎$to';
  }

  @override
  String settingsImportTodaySpoken(String from, String to, String detail) {
    return 'تغيّر الصرف الآمن اليوم من ‎$from إلى ‎$to. ‎$detail';
  }

  @override
  String get settingsIntegrityTitle => 'فحص السجلات';

  @override
  String get settingsIntegrityAnExpense => 'مصروف';

  @override
  String get settingsIntegrityABill => 'فاتورة';

  @override
  String get settingsIntegrityABillPayment => 'دفعة فاتورة';

  @override
  String get settingsIntegrityARepeat => 'مصروف متكرر';

  @override
  String get settingsIntegrityARecord => 'سجل';

  @override
  String settingsIntegrityDated(String name, String date) {
    return '‎$name، ‎$date';
  }

  @override
  String settingsIntegrityBillName(String name) {
    return '‎$name، فاتورة';
  }

  @override
  String settingsIntegrityBudgetName(String name) {
    return '‎$name، ميزانية';
  }

  @override
  String settingsIntegrityRepeatName(String name) {
    return '‎$name، مصروف متكرر';
  }

  @override
  String get settingsIntegrityExpenseBudgetGone =>
      'حُذفت ميزانيته، لذا لا تحسبه أي ميزانية.';

  @override
  String get settingsIntegrityExpenseCategoryGone =>
      'حُذفت فئته. اختر فئة أخرى في المصروف.';

  @override
  String get settingsIntegrityExpenseAmount =>
      'مبلغه ليس أكبر من صفر، لذا لا يمكن احتسابه في المجاميع.';

  @override
  String get settingsIntegrityBudgetDates => 'تنتهي قبل أن تبدأ.';

  @override
  String get settingsIntegrityBudgetAmount => 'تعذّرت قراءة مبلغها.';

  @override
  String get settingsIntegrityBudgetSetAside =>
      'المبلغ المُجنَّب أو هدف الادخار فيها أقل من صفر.';

  @override
  String get settingsIntegrityBillAmount => 'مبلغها ليس أكبر من صفر.';

  @override
  String get settingsIntegrityBillBudgetGone =>
      'مرتبطة بميزانية حُذفت، لذا ليست مُجنَّبة.';

  @override
  String get settingsIntegrityBillCurrency =>
      'عملتها ليست عملة ميزانيتها، لذا لا يمكن تجنيبها.';

  @override
  String get settingsIntegrityBillPaymentLeft =>
      'مُعلَّمة كغير مدفوعة، لكن دفعتها لا تزال مسجّلة.';

  @override
  String get settingsIntegrityPaymentBillGone =>
      'حُذفت فاتورتها. تبقى الدفعة في سجلك.';

  @override
  String get settingsIntegrityRepeatingCategoryGone => 'حُذفت فئته.';

  @override
  String get settingsIntegrityUnknown => 'شيء فيه لا يتطابق مع بقية سجلاتك.';

  @override
  String get settingsIntegrityBackupNotSaved =>
      'لم تُحفظ النسخة الاحتياطية. لم يتغير شيء.';

  @override
  String get settingsIntegrityBackedUp => 'نُسخ احتياطيًا للتو';

  @override
  String get settingsIntegrityChecked => 'فُحص للتو';

  @override
  String get settingsIntegrityPassedTitle => 'كل شيء يبدو سليمًا';

  @override
  String get settingsIntegrityPassed =>
      'الميزانيات والمصاريف والفواتير وروابطها كلها متّسقة.';

  @override
  String settingsIntegrityIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سجل تحتاج إلى مراجعة',
      many: '$count سجلًا تحتاج إلى مراجعة',
      few: '$count سجلات تحتاج إلى مراجعة',
      two: 'سجلان يحتاجان إلى مراجعة',
      one: 'سجل واحد يحتاج إلى مراجعة',
    );
    return '$_temp0';
  }

  @override
  String get settingsIntegrityBackUpFirst =>
      'انسخ احتياطيًا قبل إصلاحها، حتى لا يضيع شيء.';

  @override
  String settingsIntegrityMore(int count) {
    return '…و$count غيرها';
  }

  @override
  String get settingsIntegrityMoved => 'نُقل. تحسبه ميزانية الآن.';

  @override
  String get settingsIntegrityBackingUp => 'جارٍ النسخ الاحتياطي…';

  @override
  String get settingsIntegrityBackUpNow => 'انسخ احتياطيًا الآن';

  @override
  String get settingsIntegrityMove => 'النقل إلى ميزانية';

  @override
  String get settingsIntegrityOpenExpense => 'فتح المصروف';

  @override
  String get settingsIntegrityOpenBudget => 'فتح الميزانية';

  @override
  String get settingsIntegrityOpenBill => 'فتح الفاتورة';

  @override
  String get themeSystemDetail => 'اتباع سمة الجهاز';

  @override
  String get themeLightDetail => 'استخدام السمة الفاتحة دائمًا';

  @override
  String get themeDarkDetail => 'استخدام السمة الداكنة دائمًا';

  @override
  String get paletteDefault => 'افتراضية';

  @override
  String get paletteDefaultDetail => 'يوسفي وكحلي';

  @override
  String get paletteLilac => 'ليلكي';

  @override
  String get paletteLilacDetail => 'أخضر ورقي على ليلكي';

  @override
  String get paletteButter => 'زبدي';

  @override
  String get paletteButterDetail => 'أزرق لازوردي على زبدي';

  @override
  String get palettePool => 'مسبح';

  @override
  String get palettePoolDetail => 'عنبي على أزرق المسبح';

  @override
  String get palettePistachio => 'فستقي';

  @override
  String get palettePistachioDetail => 'توت أحمر على فستقي';

  @override
  String get paletteRose => 'وردي';

  @override
  String get paletteRoseDetail => 'أخضر داكن على وردي';

  @override
  String get paletteTitle => 'لوحة الألوان';

  @override
  String paletteUsePalette(String name) {
    return 'استخدام ألوان «$name»';
  }

  @override
  String paletteIsOn(String name) {
    return 'ألوان «$name» مفعّلة';
  }

  @override
  String get paletteUseTheme => 'استخدام هذه السمة';

  @override
  String get paletteHeading => 'الألوان';

  @override
  String get themeHeading => 'السمة';

  @override
  String get themeLightWord => 'فاتحة';

  @override
  String get themeDarkWord => 'داكنة';

  @override
  String themeFollowsPhone(String mode) {
    return 'تتبع هاتفك، ‎$mode الآن.';
  }

  @override
  String paletteChipInUseSpoken(String name, String description) {
    return 'ألوان ‎$name، ‎$description، مستخدمة الآن';
  }

  @override
  String paletteChipSpoken(String name, String description) {
    return 'ألوان ‎$name، ‎$description';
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
    return 'معاينة صفحة اليوم بألوان ‎$name، ‎$mode: ‎$daily اليوم، و‎$spent مصروف و‎$left متبقٍّ على الخط، و‎$bill ‎$billAmount مُجنَّبة، وهذه الميزانية: ‎$periodSpent مصروف، والفواتير ‎$bills، والمُجنَّب ‎$kept، وهدف الادخار ‎$savings. لا يتغير شيء حتى تضغط استخدام';
  }

  @override
  String get palettePreviewBand => 'معاينة، حتى تضغط استخدام';

  @override
  String paletteYoursNow(String name) {
    return '$name، ألوانك الآن';
  }

  @override
  String paletteCompareSpoken(String name) {
    return 'قارن مع $name، ألوانك الآن';
  }

  @override
  String paletteCompareValue(int percent, String tried, String yours) {
    return '‎$percent% $tried، والباقي $yours';
  }

  @override
  String get paletteTodayWord => 'اليوم';

  @override
  String get paletteThisBudget => 'هذه الميزانية';

  @override
  String get paletteSampleElectricity => 'الكهرباء';

  @override
  String get paletteSampleWater => 'الماء';

  @override
  String get paletteSampleBudget => 'ديسمبر';

  @override
  String get paletteSampleTea => 'شاي';

  @override
  String get paletteSampleLunch => 'غداء';

  @override
  String get paletteSampleAuto => 'تاكسي';

  @override
  String get paletteColourSpent => 'المصروف';

  @override
  String get paletteColourBills => 'الفواتير';

  @override
  String get paletteColourKept => 'المُجنَّب';

  @override
  String get paletteColourSavings => 'هدف الادخار';

  @override
  String get paletteColourOver => 'التجاوز';

  @override
  String get paletteShapeSpent => 'لا تزال الحلقة تحدد أين ينتهي المصروف.';

  @override
  String get paletteShapeBills => 'لا تزال الفواتير تظهر مربعات.';

  @override
  String get paletteShapeKept => 'لا يزال المُجنَّب يظهر معيّنًا.';

  @override
  String get paletteShapeSavings => 'لا يزال هدف الادخار يظهر حلقة.';

  @override
  String get paletteShapeOver => 'لا يزال التجاوز يظهر بعلامة ×.';

  @override
  String paletteCloseNote(
    String mode,
    String name,
    String colour,
    String shape,
  ) {
    return 'في الوضع ‎$mode، خط ‎$name قريب من لون ‎$colour. ‎$shape';
  }

  @override
  String get currencySearchHint => 'ابحث بالاسم أو الرمز';

  @override
  String currencyNoMatch(String query) {
    return 'لا عملة تطابق \"‎$query\"';
  }

  @override
  String get currencyNotChosen => 'لم تُختر';

  @override
  String get currencyChange => 'تغيير العملة';

  @override
  String get updateOpenFailed =>
      'تعذّر فتح صفحة الإصدار. اضغط تحديث للمحاولة مرة أخرى.';

  @override
  String get updateInvalidLink => 'رابط هذا التحديث غير صالح.';

  @override
  String get updateCopyLink => 'نسخ الرابط';

  @override
  String get updateLinkCopied => 'تم نسخ الرابط';

  @override
  String get updateAvailableTitle => 'يتوفر تحديث';

  @override
  String get updateAvailableBody =>
      'يتوفر إصدار أحدث على GitHub. يفتح زر تحديث صفحته في متصفحك، حيث يمكنك تنزيله وتثبيته. لا يُثبَّت شيء تلقائيًا.';

  @override
  String get updateCurrentVersion => 'الإصدار الحالي';

  @override
  String get updateLatestVersion => 'أحدث إصدار';

  @override
  String get updateWhatsNew => 'الجديد';

  @override
  String get updateUpdate => 'تحديث';

  @override
  String get updateSkipVersion => 'تخطي هذا الإصدار';

  @override
  String get converterTitle => 'تحويل سعر';

  @override
  String get converterConvert => 'تحويل';

  @override
  String converterUseInExpense(String answer) {
    return 'استخدام ‎$answer في مصروف جديد';
  }

  @override
  String converterUse(String answer) {
    return 'استخدام ‎$answer';
  }

  @override
  String get converterFrom => 'التحويل من';

  @override
  String get converterTo => 'التحويل إلى';

  @override
  String get converterListPartial => 'اتصل بالإنترنت لرؤية كل العملات.';

  @override
  String converterCurrencyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عملة',
      many: '$count عملة',
      few: '$count عملات',
      two: 'عملتان',
      one: 'عملة واحدة',
    );
    return '$_temp0';
  }

  @override
  String converterExpenseNote(String source, String rate) {
    return '‎$source بسعر ‎$rate';
  }

  @override
  String converterAmountSpoken(String amount, String name) {
    return 'المبلغ ‎$amount، ‎$name';
  }

  @override
  String converterCurrencySpoken(String name) {
    return 'العملة: ‎$name. تغيير';
  }

  @override
  String converterSwapSpoken(String from, String to) {
    return 'تبديل: التحويل من ‎$from إلى ‎$to';
  }

  @override
  String converterIntoSpoken(String name) {
    return 'إلى: ‎$name. تغيير';
  }

  @override
  String converterIntoBudgetSpoken(String name) {
    return 'إلى: ‎$name، عملة ميزانيتك. تغيير';
  }

  @override
  String get converterGettingRate => 'جارٍ جلب سعر اليوم…';

  @override
  String get converterGetRate => 'جلب سعر اليوم';

  @override
  String get converterTypeAmount => 'اكتب مبلغًا';

  @override
  String converterIsAboutSpoken(String source, String answer) {
    return '‎$source يساوي نحو ‎$answer';
  }

  @override
  String get converterIsAbout => 'يساوي نحو';

  @override
  String converterCantGoInto(String words, String word) {
    return 'لا يمكن إضافة ‎$words إلى ميزانية بـ ‎$word.';
  }

  @override
  String converterBudgetIsIn(String words, String word) {
    return 'ميزانيتك بـ ‎$words، لذا لا يمكن إضافة ناتج بـ ‎$word كمصروف.';
  }

  @override
  String converterShowIn(String words) {
    return 'العرض بـ ‎$words';
  }

  @override
  String converterRateFor(String rate, String one) {
    return '‎$rate مقابل ‎$one';
  }

  @override
  String get converterNoConnection =>
      'يلزم اتصال بالإنترنت لجلب سعر الصرف لهذا الزوج من العملات.';

  @override
  String get converterTimeout =>
      'استغرقت خدمة أسعار الصرف وقتًا طويلًا للرد. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String converterUnsupported(String base, String quote) {
    return 'لا ينشر مزوّد الأسعار سعرًا من ‎$base إلى ‎$quote. جرّب عملة أخرى.';
  }

  @override
  String get converterServiceDown =>
      'خدمة أسعار الصرف غير متاحة مؤقتًا. حاول مرة أخرى بعد بضع دقائق.';

  @override
  String get converterBadResponse =>
      'أرسلت خدمة أسعار الصرف ردًا غير متوقع. حاول مرة أخرى لاحقًا.';

  @override
  String get converterOfflineTitle => 'أنت غير متصل';

  @override
  String get converterFailedTitle => 'تعذّر جلب السعر';

  @override
  String converterFetchedAt(String day, String time) {
    return 'جُلب ‎$day، ‎$time';
  }

  @override
  String converterSavedAt(String day, String time) {
    return 'حُفظ ‎$day، ‎$time';
  }

  @override
  String converterDayTime(String day, String time) {
    return '‎$day ‎$time';
  }

  @override
  String get converterToday => 'اليوم';

  @override
  String get converterYesterday => 'أمس';

  @override
  String get converterSameCurrency => 'العملة نفسها.';

  @override
  String get converterLeadOffline => 'غير متصل';

  @override
  String get converterLeadFailed => 'تعذّر التحديث';

  @override
  String converterSavedShort(String day) {
    return 'سعر محفوظ، ‎$day.';
  }

  @override
  String converterSavedShortOld(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'سعر محفوظ، ‎$day، عمره $count يوم.',
      many: 'سعر محفوظ، ‎$day، عمره $count يومًا.',
      few: 'سعر محفوظ، ‎$day، عمره $count أيام.',
      two: 'سعر محفوظ، ‎$day، عمره يومان.',
      one: 'سعر محفوظ، ‎$day، عمره يوم واحد.',
    );
    return '$_temp0';
  }

  @override
  String converterSavedLong(String lead, String day, String rate) {
    return '‎$lead. سعر محفوظ من ‎$day: ‎$rate. ليس سعرًا مصرفيًا.';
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
          '‎$lead. سعر محفوظ من ‎$day، عمره $count يوم: ‎$rate. ليس سعرًا مصرفيًا.',
      many:
          '‎$lead. سعر محفوظ من ‎$day، عمره $count يومًا: ‎$rate. ليس سعرًا مصرفيًا.',
      few:
          '‎$lead. سعر محفوظ من ‎$day، عمره $count أيام: ‎$rate. ليس سعرًا مصرفيًا.',
      two: '‎$lead. سعر محفوظ من ‎$day، عمره يومان: ‎$rate. ليس سعرًا مصرفيًا.',
      one:
          '‎$lead. سعر محفوظ من ‎$day، عمره يوم واحد: ‎$rate. ليس سعرًا مصرفيًا.',
    );
    return '$_temp0';
  }

  @override
  String converterRateShort(String day) {
    return 'سعر ‎$day. ليس سعرًا مصرفيًا.';
  }

  @override
  String converterRateLong(String rate, String day, String when) {
    return '‎$rate. السعر المرجعي ليوم ‎$day، تم التحقق ‎$when. ليس سعرًا مصرفيًا.';
  }

  @override
  String converterNoRateTitle(String word) {
    return 'لا يوجد سعر لـ ‎$word على هذا الهاتف بعد';
  }

  @override
  String get converterNoRateBody =>
      'اتصل مرة واحدة لجلب سعر اليوم. يُحفظ لوقت عدم اتصالك؛ ويظهر السعر الأقدم بتاريخه.';

  @override
  String get tabletHomeShowMap => 'اعرض خريطة الميزانية';

  @override
  String get tabletHomeHideMap => 'أخفِ خريطة الميزانية';

  @override
  String get tabletHomeDetails => 'التفاصيل';

  @override
  String get payLaterToday => 'اليوم';

  @override
  String get payLaterTomorrow => 'غدًا';

  @override
  String payLaterSettleUpWhen(String when) {
    return 'التسوية ‎$when';
  }

  @override
  String get payLaterArchived => 'مؤرشف';

  @override
  String payLaterAmountOverdue(String amount) {
    return '‎$amount متأخرة';
  }

  @override
  String payLaterOwesSpoken(String amount) {
    return 'عليه ‎$amount';
  }

  @override
  String payLaterInCreditAmount(String amount) {
    return 'رصيد لصالحك ‎$amount';
  }

  @override
  String payLaterInCreditSpoken(String amount) {
    return 'رصيد لصالحك ‎$amount';
  }

  @override
  String get payLaterNothingYet => 'لا شيء بعد';

  @override
  String get payLaterOverdue => 'متأخر';

  @override
  String get payLaterPayWhenYouLike => 'ادفع متى شئت';

  @override
  String get payLaterSomethingOverdue => 'هناك ما تأخر';

  @override
  String get payLaterHomeNothingOwedSpoken =>
      'ادفع لاحقًا، لا شيء مستحق. حساباتك مُسوّاة';

  @override
  String get payLaterTabsSettled => 'حساباتك مُسوّاة';

  @override
  String payLaterNextSettleUp(String when) {
    return 'التسوية التالية ‎$when';
  }

  @override
  String payLaterHomeOwedSpoken(String amount) {
    return 'ادفع لاحقًا، المستحق ‎$amount';
  }

  @override
  String get payLaterYouOwe => 'عليك';

  @override
  String get payLaterPurchase => 'مشتريات';

  @override
  String get payLaterCouldntLoadTabs => 'تعذّر تحميل حساباتك.';

  @override
  String get payLaterLoadingTabs => 'جارٍ تحميل الحسابات';

  @override
  String get payLaterSelectorEmpty =>
      'الحساب يتابع ما عليك لجهة تسمح لك بالدفع لاحقًا.';

  @override
  String get payLaterCreateFirstTab => 'أنشئ حسابك الأول';

  @override
  String get payLaterTab => 'الحساب';

  @override
  String payLaterTabInCurrency(String tab, String currency) {
    return '‎$tab · بعملة ‎$currency';
  }

  @override
  String get payLaterCouldntSettle => 'تعذّرت التسوية. حاول مرة أخرى.';

  @override
  String get payLaterCouldntUndo => 'تعذّر التراجع. حاول مرة أخرى.';

  @override
  String payLaterSentences(String first, String second) {
    return '‎$first. ‎$second';
  }

  @override
  String payLaterKindArchived(String kind) {
    return '‎$kind، مؤرشف';
  }

  @override
  String payLaterNothingOwedIn(String currency) {
    return 'لا شيء مستحق بعملة ‎$currency';
  }

  @override
  String payLaterOwedAfter(String amount) {
    return 'المستحق بعدها: ‎$amount';
  }

  @override
  String payLaterInCreditAfter(String amount) {
    return 'رصيد لصالحك بعدها: ‎$amount';
  }

  @override
  String payLaterTabUnarchived(String tab) {
    return 'أُلغيت أرشفة ‎$tab';
  }

  @override
  String get payLaterCouldntUnarchive =>
      'تعذّر إلغاء أرشفة الحساب. حاول مرة أخرى.';

  @override
  String get payLaterTabNotFound => 'الحساب غير موجود';

  @override
  String get payLaterMayBeDeleted => 'ربما حُذف.';

  @override
  String get payLaterBackToPayLater => 'العودة إلى ادفع لاحقًا';

  @override
  String get payLaterEditTab => 'تعديل الحساب';

  @override
  String get payLaterMore => 'المزيد';

  @override
  String get payLaterUnarchive => 'إلغاء الأرشفة';

  @override
  String get payLaterArchive => 'أرشفة';

  @override
  String get payLaterDeleteTab => 'حذف الحساب';

  @override
  String get payLaterSettleDatePassed =>
      'مرّ آخر موعد للتسوية. المشتريات منذ ذلك الحين ليست ضمن أي تسوية حتى تختار الموعد التالي.';

  @override
  String get payLaterSetDate => 'تحديد الموعد';

  @override
  String get payLaterArchivedOwes =>
      'هذا الحساب مؤرشف لكن ما زال عليه مال. يُحتسب في مجاميعك حتى يُسوّى.';

  @override
  String get payLaterArchivedCredit => 'هذا الحساب مؤرشف لكن فيه رصيد لصالحك.';

  @override
  String get payLaterArchivedNoPurchases =>
      'لا تقبل الحسابات المؤرشفة مشتريات جديدة.';

  @override
  String get payLaterAddToTab => 'إضافة إلى الحساب';

  @override
  String get payLaterRecordPartPayment => 'تسجيل دفعة جزئية';

  @override
  String payLaterPaymentOf(String amount) {
    return 'دفعة بقيمة ‎$amount';
  }

  @override
  String payLaterPaidOn(String day) {
    return 'دُفعت ‎$day';
  }

  @override
  String get payLaterEditPayment => 'تعديل الدفعة';

  @override
  String get payLaterDeletePayment => 'حذف الدفعة';

  @override
  String get payLaterDeletePaymentTitle => 'حذف هذه الدفعة؟';

  @override
  String payLaterOwedAgain(String amount, String tab) {
    return 'سيصبح ‎$amount مستحقًا مجددًا على ‎$tab.';
  }

  @override
  String get payLaterNothingOwedAgain => 'لن يصبح شيء مستحقًا مجددًا.';

  @override
  String payLaterCreditGoesDown(String tab, String amount) {
    return 'ينخفض رصيدك في ‎$tab بمقدار ‎$amount.';
  }

  @override
  String payLaterStillOwes(String tab, String amount) {
    return 'ما زال على ‎$tab مبلغ ‎$amount. سوِّه أولًا، ثم أرشفه.';
  }

  @override
  String payLaterHoldsCredit(String tab, String amount) {
    return 'في ‎$tab رصيد لصالحك قدره ‎$amount. أضف مشتريات لاستخدامه، أو خفّض الدفعة التي تركته، ثم أرشف الحساب.';
  }

  @override
  String get payLaterCantArchiveYet => 'لا يمكن الأرشفة بعد';

  @override
  String get payLaterDeleteTabTitle => 'حذف هذا الحساب؟';

  @override
  String payLaterDeleteTabBody(String tab) {
    return 'لا مشتريات ولا دفعات في «‎$tab»، فلن يتغير شيء آخر.';
  }

  @override
  String get payLaterOwedWord => 'مستحقة';

  @override
  String get payLaterInCreditWord => 'رصيد لصالحك';

  @override
  String get payLaterCouldntOpenTab => 'تعذّر فتح هذا الحساب.';

  @override
  String get payLaterDiscardChanges => 'تجاهل التغييرات؟';

  @override
  String get payLaterDiscardPayment => 'تجاهل هذه الدفعة؟';

  @override
  String get payLaterChangesNotSaved => 'لم تُحفظ تغييراتك.';

  @override
  String get payLaterEnteredNotSaved => 'لم يُحفظ ما أدخلته.';

  @override
  String get payLaterEnterAmountAboveZero => 'أدخل مبلغًا أكبر من صفر.';

  @override
  String payLaterPaymentUpTo(String amount) {
    return 'يمكن أن تصل هذه الدفعة إلى ‎$amount.';
  }

  @override
  String payLaterYouOweOnTab(String amount) {
    return 'عليك ‎$amount في هذا الحساب.';
  }

  @override
  String get payLaterPaidOnHelp => 'تاريخ الدفع';

  @override
  String get payLaterPaymentUpdated => 'حُدّثت الدفعة';

  @override
  String get payLaterTabSettled => 'سُوّي الحساب';

  @override
  String get payLaterPaymentRecorded => 'سُجّلت الدفعة';

  @override
  String get payLaterCouldntSavePayment => 'تعذّر حفظ الدفعة. حاول مرة أخرى.';

  @override
  String get payLaterCouldntRecordPayment =>
      'تعذّر تسجيل الدفعة. حاول مرة أخرى.';

  @override
  String get payLaterRecordPayment => 'تسجيل دفعة';

  @override
  String payLaterTabYouOwe(String tab, String amount) {
    return '‎$tab · عليك ‎$amount';
  }

  @override
  String get payLaterPaidToday => 'دُفعت اليوم';

  @override
  String get payLaterNoteOptional => 'ملاحظة (اختيارية)';

  @override
  String get payLaterChooseWhatThisPays => 'اختر ما تسدّده هذه الدفعة';

  @override
  String get payLaterOldestFirst => 'وإلا فتُسدَّد أقدم المشتريات أولًا';

  @override
  String payLaterChosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'اختير $count',
      many: 'اختير $count',
      few: 'اختيرت $count',
      two: 'اختير اثنان',
      one: 'اختير واحد',
      zero: 'لم يُختر شيء',
    );
    return '$_temp0';
  }

  @override
  String get payLaterSaveChanges => 'حفظ التغييرات';

  @override
  String payLaterDayOwes(String day, String amount) {
    return '‎$day · المستحق ‎$amount';
  }

  @override
  String get payLaterChargeLink => 'المجموع مختلف؟';

  @override
  String get payLaterChargeTitle => 'تحقّق من المجموع';

  @override
  String get payLaterChargeFieldLabel => 'ما يقولون إنه عليك';

  @override
  String payLaterChargeThisTab(String amount) {
    return 'هذا الحساب ‎$amount';
  }

  @override
  String get payLaterChargeDifference => 'الفرق';

  @override
  String get payLaterChargeEmptyHint => 'اكتب المجموع الذي أعطوك إياه.';

  @override
  String get payLaterChargeAddDifference => 'أضف الفرق';

  @override
  String payLaterChargeCounted(String category, String day) {
    return 'يُحتسب ضمن إنفاق ‎$category ‎$day.';
  }

  @override
  String payLaterChargeOnDay(String day) {
    return 'في ‎$day';
  }

  @override
  String get payLaterChargeChangeDate => 'غيّر التاريخ';

  @override
  String get payLaterChargeDateHelp => 'تاريخ الرسوم';

  @override
  String payLaterChargeAlreadyOver(String before, String after) {
    return 'تجاوزت مبلغ اليوم بالفعل: ‎$before يصبح ‎$after.';
  }

  @override
  String payLaterChargeGoesOver(String zero, String over) {
    return 'يصبح المتبقي اليوم ‎$zero، وتتجاوز مبلغ اليوم بمقدار ‎$over.';
  }

  @override
  String payLaterChargeLeftToday(String before, String after) {
    return 'يتغير المتبقي اليوم من ‎$before إلى ‎$after.';
  }

  @override
  String get payLaterChargeNoBudget =>
      'تحتاج هذه الرسوم إلى ميزانية بعملة الحساب نفسها.';

  @override
  String get payLaterChargeReasonLabel => 'مقابل ماذا؟ (اختياري)';

  @override
  String get payLaterChargeDelivery => 'توصيل';

  @override
  String get payLaterChargeService => 'رسوم خدمة';

  @override
  String get payLaterChargeOther => 'أخرى';

  @override
  String get payLaterChargeExtra => 'رسوم إضافية';

  @override
  String payLaterChargeAdd(String amount) {
    return 'إضافة رسوم ‎$amount';
  }

  @override
  String payLaterChargeAddAndSettle(String total) {
    return 'إضافة وتسوية ‎$total';
  }

  @override
  String get payLaterChargeBigWarning =>
      'هذا أكثر من ضعف الحساب. تحقّق من المجموع.';

  @override
  String get payLaterChargeTotalIsRight => 'المجموع صحيح';

  @override
  String get payLaterChargeCheckAmount => 'تحقّق من المبلغ';

  @override
  String get payLaterChargeBigChecked => 'أكثر من ضعف الحساب. لقد تحقّقت منه.';

  @override
  String payLaterChargeLess(String amount) {
    return 'أقل من الحساب بمقدار ‎$amount. ربما في المشتريات خطأ، أو لم تُسجَّل دفعة. اضغط على الخطأ لتصحيحه.';
  }

  @override
  String get payLaterChargeShowPurchases => 'اعرض المشتريات';

  @override
  String payLaterChargeRecordPayment(String amount) {
    return 'سجّل دفعة بقيمة ‎$amount';
  }

  @override
  String get payLaterChargeKeepAsIs => 'أبقِ الحساب كما هو';

  @override
  String get payLaterChargeSame => 'مثل الحساب. لا شيء لتغييره.';

  @override
  String get payLaterChargeAdding => 'جارٍ الإضافة…';

  @override
  String get payLaterChargeSaveFailed =>
      'تعذّرت إضافة الرسوم. لم يتغير الحساب. حاول مرة أخرى.';

  @override
  String payLaterChargeAdded(String note, String tab, String owed) {
    return 'أُضيفت ‎$note. على ‎$tab الآن ‎$owed.';
  }

  @override
  String payLaterChargeAddedAndSettled(String note, String tab, String paid) {
    return 'أُضيفت ‎$note وسُوّي ‎$tab: ‎$paid. التراجع يلغي الاثنين.';
  }

  @override
  String payLaterChargeSettleFailed(String note) {
    return 'أُضيفت ‎$note، لكن التسوية لم تنجح. جرّب التسوية مرة أخرى.';
  }

  @override
  String payLaterChargeBridge(String extra) {
    return 'أكثر من هذا الحساب بمقدار ‎$extra. إن أُضيف شيء، فأضفه كرسوم أولًا.';
  }

  @override
  String payLaterChargePayOnly(String owed) {
    return 'ادفع ‎$owed فقط';
  }

  @override
  String get payLaterNoTabsYet => 'لا حسابات بعد';

  @override
  String get payLaterEmptyBody =>
      'الحساب يتابع ما عليك لجهة تسمح لك بالدفع لاحقًا، مثل مقصف أو متجر الحي.';

  @override
  String get payLaterCreateTab => 'أنشئ حسابًا';

  @override
  String get payLaterArchivedHasBalance => 'مؤرشف، وفيه رصيد';

  @override
  String get payLaterArchivedTabs => 'الحسابات المؤرشفة';

  @override
  String payLaterArchivedNothingOwed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count حساب لا شيء عليها',
      many: '$count حسابًا لا شيء عليها',
      few: '$count حسابات لا شيء عليها',
      two: 'حسابان لا شيء عليهما',
      one: 'حساب واحد لا شيء عليه',
      zero: 'لا حسابات',
    );
    return '$_temp0';
  }

  @override
  String payLaterArchivedStillOwe(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '‎$names مؤرشفة لكن ما زال عليها مال. تُحتسب في مجاميعك حتى تُسوّى.',
      one: '‎$names مؤرشف لكن ما زال عليه مال. يُحتسب في مجاميعك حتى يُسوّى.',
    );
    return '$_temp0';
  }

  @override
  String payLaterArchivedHoldCredit(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$names مؤرشفة لكن فيها رصيد لصالحك، لذا تبقى في هذه القائمة.',
      one: '‎$names مؤرشف لكن فيه رصيد لصالحك، لذا يبقى في هذه القائمة.',
    );
    return '$_temp0';
  }

  @override
  String payLaterNamesTwo(String first, String second) {
    return '‎$first و‎$second';
  }

  @override
  String get payLaterLoadingYourTabs => 'جارٍ تحميل حساباتك';

  @override
  String get payLaterWhenAskedSub => 'دون يوم للتسوية، لا يتأخر أبدًا';

  @override
  String get payLaterMoreSubNew =>
      'أيام أخرى، أو يوم آخر من الشهر، أو تواريخ تختارها';

  @override
  String get payLaterMoreSubEdit => 'أيام أخرى أو تواريخ تختارها';

  @override
  String get payLaterMoreTitle => 'شيء آخر';

  @override
  String get payLaterSectionSub => 'كل تاريخ هو موعد استحقاق ما تشتريه اليوم.';

  @override
  String get payLaterRhythmWhenAsked => 'عند الطلب';

  @override
  String get payLaterRhythmEveryDay => 'كل يوم';

  @override
  String get payLaterRhythmEveryWeek => 'كل أسبوع';

  @override
  String payLaterRhythmEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'كل $count يوم',
      many: 'كل $count يومًا',
      few: 'كل $count أيام',
      two: 'كل يومين',
      one: 'كل يوم',
      zero: 'كل $count يوم',
    );
    return '$_temp0';
  }

  @override
  String payLaterRhythmMonthlyOn(String ordinal) {
    return 'كل شهر في اليوم ‎$ordinal';
  }

  @override
  String get payLaterRhythmManual => 'في تاريخ تختاره';

  @override
  String get payLaterUseThisDate => 'استخدم هذا التاريخ';

  @override
  String payLaterUseRhythm(String rhythm) {
    return 'استخدم ‎$rhythm';
  }

  @override
  String payLaterOverdueUpTo(String to, String since) {
    return 'ستكون المشتريات حتى ‎$to متأخرة منذ ‎$since.';
  }

  @override
  String payLaterOverdueOn(String to, String since) {
    return 'ستكون مشتريات ‎$to متأخرة منذ ‎$since.';
  }

  @override
  String payLaterOverdueFromTo(String from, String to, String since) {
    return 'ستكون المشتريات من ‎$from إلى ‎$to متأخرة منذ ‎$since.';
  }

  @override
  String get payLaterOffsetOnTheDay => 'في اليوم نفسه';

  @override
  String get payLaterOffsetDayBefore => 'في اليوم السابق';

  @override
  String get payLaterOffsetWeekBefore => 'قبل أسبوع';

  @override
  String payLaterOffsetDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count يوم',
      many: 'قبل $count يومًا',
      few: 'قبل $count أيام',
      two: 'قبل يومين',
      one: 'قبل يوم',
      zero: 'قبل $count يوم',
    );
    return '$_temp0';
  }

  @override
  String get payLaterOffsetLabelOnTheDay => 'في اليوم نفسه';

  @override
  String get payLaterOffsetLabelDayBefore => 'قبل يوم';

  @override
  String get payLaterOffsetLabelWeekBefore => 'قبل أسبوع';

  @override
  String payLaterOffsetLabelDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'قبل $count يوم',
      many: 'قبل $count يومًا',
      few: 'قبل $count أيام',
      two: 'قبل يومين',
      one: 'قبل يوم',
      zero: 'قبل $count يوم',
    );
    return '$_temp0';
  }

  @override
  String get payLaterDiscardTab => 'تجاهل هذا الحساب؟';

  @override
  String get payLaterTabSaved => 'حُفظ الحساب';

  @override
  String get payLaterTabAdded => 'أُضيف الحساب';

  @override
  String get payLaterNoSettleDateSet => 'لم يُحدَّد موعد للتسوية';

  @override
  String payLaterNextWhen(String when) {
    return 'التالي: ‎$when';
  }

  @override
  String payLaterAsNow(String text) {
    return '‎$text، كما هو الآن';
  }

  @override
  String get payLaterNoReminderWhenAsked =>
      'لا يوم للتسوية، فلا شيء نذكّرك به.';

  @override
  String get payLaterPickDateForReminder =>
      'اختر موعد تسوية من «شيء آخر» لتصلك تذكرة.';

  @override
  String get payLaterBeforeSettleDay => 'قبل يوم التسوية';

  @override
  String payLaterReminderSub(String day, String time, String offset) {
    return '‎$day، ‎$time، ‎$offset';
  }

  @override
  String get payLaterNoDefaultCategory => 'لا فئة افتراضية';

  @override
  String payLaterNewPurchasesGoTo(String category) {
    return 'المشتريات الجديدة تذهب إلى ‎$category';
  }

  @override
  String get payLaterNoContact => 'لا جهة اتصال';

  @override
  String get payLaterContactSaved => 'جهة الاتصال محفوظة';

  @override
  String get payLaterNoteSaved => 'الملاحظة محفوظة';

  @override
  String get payLaterFixedPurchases => 'ثابتة: في هذا الحساب مشتريات.';

  @override
  String get payLaterFixedPayments => 'ثابتة: في هذا الحساب دفعات.';

  @override
  String get payLaterFixedBoth => 'ثابتة: في هذا الحساب مشتريات ودفعات.';

  @override
  String get payLaterNameError => 'أدخل اسمًا من 1 إلى 100 حرف.';

  @override
  String get payLaterCurrency => 'العملة';

  @override
  String get payLaterCurrencyFixedOnce =>
      'تثبت حين تصير في الحساب مشتريات أو دفعات.';

  @override
  String get payLaterTabName => 'اسم الحساب';

  @override
  String get payLaterTabNameHint => 'مقصف المكتب، متجر الحي، صديق…';

  @override
  String get payLaterType => 'النوع';

  @override
  String get payLaterMoreFold => 'جهة الاتصال والملاحظة والإعدادات الافتراضية';

  @override
  String get payLaterAddTab => 'إضافة الحساب';

  @override
  String get payLaterNewPurchasesGoToLabel => 'المشتريات الجديدة تذهب إلى';

  @override
  String get payLaterNoDefaultCategoryLabel => 'لا فئة افتراضية';

  @override
  String get payLaterContact => 'جهة الاتصال';

  @override
  String get payLaterContactHint => 'هاتف أو شخص أو مكان';

  @override
  String get payLaterNote => 'ملاحظة';

  @override
  String get payLaterReminderComes => 'موعد التذكرة';

  @override
  String get payLaterKindEveryFewDays => 'كل بضعة أيام';

  @override
  String get payLaterKindMonthDay => 'يوم في كل شهر';

  @override
  String get payLaterKindPickDates => 'تواريخ أختارها';

  @override
  String get payLaterKindOfRhythm => 'نوع الإيقاع';

  @override
  String get payLaterUse => 'استخدم';

  @override
  String get payLaterDaysError => 'أدخل عدد أيام من 1 إلى 365.';

  @override
  String get payLaterEvery => 'كل';

  @override
  String get payLaterDaysSuffix => 'أيام';

  @override
  String get payLaterStarting => 'بدءًا من';

  @override
  String get payLaterMonthDayError => 'اختر يومًا من الشهر من 1 إلى 31.';

  @override
  String get payLaterDayOfMonth => 'يوم الشهر';

  @override
  String get payLaterSettleDate => 'موعد التسوية';

  @override
  String get payLaterPickADate => 'اختر تاريخًا';

  @override
  String get payLaterHintDays => 'من 1 إلى 365.';

  @override
  String get payLaterHintMonth =>
      'من 1 إلى 31. الأيام من 29 إلى 31 تقع في آخر يوم من الأشهر الأقصر.';

  @override
  String get payLaterHintPick => 'لا شيء يتكرر: تختار كل موعد تسوية بنفسك.';

  @override
  String payLaterHintNext(String lead) {
    return '‎$lead التسوية التالية: ';
  }

  @override
  String payLaterHintThen(String day) {
    return '، ثم ‎$day';
  }

  @override
  String payLaterHintJoins(String rhythm) {
    return '. يُضاف إلى القائمة باسم «‎$rhythm»، مختارًا.';
  }

  @override
  String payLaterPreview(String name, String kind, String title, String sub) {
    return 'معاينة: ‎$name، ‎$kind. ‎$title، ‎$sub';
  }

  @override
  String payLaterPreviewValue(
    String name,
    String kind,
    String title,
    String sub,
    String value,
  ) {
    return 'معاينة: ‎$name، ‎$kind. ‎$title، ‎$sub، ‎$value';
  }

  @override
  String get payLaterRemindMe => 'ذكّرني';

  @override
  String get payLaterImpactCheckFailed =>
      'تعذّر التحقق من دفعات هذه المشتريات. حاول مرة أخرى.';

  @override
  String get payLaterImpactDeleteFailed => 'تعذّر حذف المصروف. حاول مرة أخرى.';

  @override
  String get payLaterImpactSaveFailed => 'تعذّر حفظ تغييراتك. حاول مرة أخرى.';

  @override
  String get payLaterImpactDeleteTitle => 'حذف هذه المشتريات؟';

  @override
  String get payLaterImpactSaveTitle => 'حفظ هذا التغيير؟';

  @override
  String payLaterImpactPaid(String amount) {
    return '‎$amount مدفوعة بالفعل على هذه المشتريات';
  }

  @override
  String payLaterImpactStays(String amount) {
    return '‎$amount تبقى مدفوعة';
  }

  @override
  String payLaterImpactKeepCredit(String paid, String stays, String amount) {
    return '‎$paid: ‎$stays، و‎$amount سيبقى في الحساب رصيدًا لصالحك.';
  }

  @override
  String payLaterImpactKeepMove(
    String paid,
    String stays,
    String amount,
    String towards,
  ) {
    return '‎$paid: ‎$stays، و‎$amount ستُحتسب لـ‎$towards.';
  }

  @override
  String payLaterImpactKeepMoveCredit(
    String paid,
    String stays,
    String moved,
    String towards,
    String credit,
  ) {
    return '‎$paid: ‎$stays، و‎$moved ستُحتسب لـ‎$towards، و‎$credit سيبقى في الحساب رصيدًا لصالحك.';
  }

  @override
  String payLaterImpactCreditOnly(String paid) {
    return '‎$paid سيبقى في الحساب رصيدًا لصالحك.';
  }

  @override
  String payLaterImpactMoveOnly(String paid, String towards) {
    return '‎$paid ستُحتسب لـ‎$towards.';
  }

  @override
  String payLaterImpactMoveCredit(
    String paid,
    String moved,
    String towards,
    String credit,
  ) {
    return '‎$paid: ‎$moved ستُحتسب لـ‎$towards، و‎$credit سيبقى في الحساب رصيدًا لصالحك.';
  }

  @override
  String payLaterImpactNoUndo(String outcome) {
    return '‎$outcome لا يمكنك التراجع عن هذا.';
  }

  @override
  String payLaterTargetsMore(String first, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$first و$count من المشتريات الأخرى',
      many: '‎$first و$count من المشتريات الأخرى',
      few: '‎$first و$count مشتريات أخرى',
      two: '‎$first ومشتريان آخران',
      one: '‎$first ومشتريات أخرى',
    );
    return '$_temp0';
  }

  @override
  String payLaterYourDayPurchases(String day) {
    return 'مشترياتك في ‎$day';
  }

  @override
  String payLaterYourDayPurchase(String day) {
    return 'مشترياتك في ‎$day';
  }

  @override
  String payLaterYourNotePurchases(String note, String day) {
    return 'مشترياتك «‎$note» في ‎$day';
  }

  @override
  String payLaterNoteOn(String note, String day) {
    return '«‎$note» في ‎$day';
  }

  @override
  String get payLaterTabsStillHere =>
      'حساباتك ما زالت على هذا الجهاز. حاول مرة أخرى بعد قليل.';

  @override
  String get payLaterTabStillHere =>
      'ما زال على هذا الجهاز. حاول مرة أخرى بعد قليل.';

  @override
  String payLaterTabArchived(String tab) {
    return 'أُرشف ‎$tab';
  }

  @override
  String get payLaterCouldntArchive => 'تعذّرت أرشفة الحساب. حاول مرة أخرى.';

  @override
  String get payLaterTabDeleted => 'حُذف الحساب';

  @override
  String get payLaterCouldntDeleteTab => 'تعذّر حذف الحساب. حاول مرة أخرى.';

  @override
  String get payLaterPaymentDeleted => 'حُذفت الدفعة';

  @override
  String get payLaterCouldntDeletePayment => 'تعذّر حذف الدفعة. حاول مرة أخرى.';

  @override
  String get payLaterCouldntSaveTab => 'تعذّر حفظ الحساب. حاول مرة أخرى.';

  @override
  String get payLaterCouldntOpenTabTitle => 'تعذّر فتح هذا الحساب';

  @override
  String get payLaterChooseCurrency => 'اختر عملة.';

  @override
  String get payLaterSettleDateNotPast => 'اختر موعد تسوية اليوم أو بعده.';

  @override
  String get payLaterReminderRange => 'اختر تذكرة قبل 0 إلى 7 أيام.';

  @override
  String get payLaterOtherCurrency => 'أرقام هذا الحساب بعملة أخرى.';

  @override
  String get payLaterCurrencyCantChange =>
      'في هذا الحساب مشتريات أو دفعات، فلا يمكن تغيير عملته.';

  @override
  String get payLaterSettleBeforeArchive =>
      'سوِّ هذا الحساب قبل أرشفته. ما زال عليه مال أو فيه رصيد لصالحك.';

  @override
  String get payLaterCantDeleteUsed =>
      'في هذا الحساب مشتريات أو دفعات، فلا يمكن حذفه. أرشفه بدلًا من ذلك.';

  @override
  String get payLaterChosenNotOnTab =>
      'بعض المشتريات المختارة ليست في هذا الحساب.';

  @override
  String get payLaterPaymentCantMove => 'لا يمكن نقل دفعة إلى حساب آخر.';

  @override
  String get payLaterPaymentOtherTab => 'هذه الدفعة تخص حسابًا آخر.';

  @override
  String get payLaterPaymentNotFound => 'الدفعة غير موجودة';

  @override
  String get payLaterPaymentFutureDate =>
      'لا يمكن أن يكون تاريخ الدفعة بعد اليوم.';

  @override
  String get payLaterMoreThanOwed => 'هذا أكثر مما على هذا الحساب.';

  @override
  String get payLaterTabArchivedPickAnother =>
      'هذا الحساب مؤرشف. اختر حسابًا آخر.';

  @override
  String get payLaterBudgetNotFound => 'الميزانية غير موجودة';

  @override
  String payLaterTabInOtherCurrency(String currency) {
    return 'هذا الحساب بعملة ‎$currency. اختر ميزانية بعملة ‎$currency.';
  }

  @override
  String get payLaterBillNotOnTab =>
      'لا يمكن وضع دفعة فاتورة في حساب «ادفع لاحقًا».';

  @override
  String get payLaterExpenseNotFound => 'المصروف غير موجود';

  @override
  String get payLaterReminderChannelName => 'تذكيرات ادفع لاحقًا';

  @override
  String get payLaterReminderChannelDescription =>
      'تذكيرات قبل يوم تسوية الحساب';

  @override
  String get payLaterReminderTitle => 'تذكير بالتسوية';

  @override
  String payLaterReminderToday(String tab) {
    return '‎$tab: يوم التسوية';
  }

  @override
  String payLaterReminderInDays(String tab, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$tab: التسوية بعد $count يوم',
      many: '‎$tab: التسوية بعد $count يومًا',
      few: '‎$tab: التسوية بعد $count أيام',
      two: '‎$tab: التسوية بعد يومين',
      one: '‎$tab: التسوية بعد يوم',
      zero: '‎$tab: التسوية بعد $count يوم',
    );
    return '$_temp0';
  }

  @override
  String get loanNotFound => 'لم يعد هذا القرض موجودًا.';

  @override
  String get loanEnterAmount => 'أدخل مبلغًا أكبر من صفر.';

  @override
  String get loanNameError => 'أدخل اسمًا لا يتجاوز 100 حرف.';

  @override
  String get loanDateInFuture => 'لا يمكن أن يكون التاريخ في المستقبل.';

  @override
  String get loanDueBeforeStart => 'لا يمكن أن يسبق موعد السداد تاريخ القرض.';

  @override
  String get loanNothingOwed => 'لا شيء مستحق على هذا القرض.';

  @override
  String loanTooMuch(String amount) {
    return 'المتبقي ‎$amount فقط.';
  }

  @override
  String loanBelowRepaid(String amount) {
    return 'سُدّد أو أُعفي ‎$amount بالفعل، فلا يمكن أن يقل القرض عن ذلك.';
  }

  @override
  String loanRepaymentBeforeStart(String date) {
    return 'لا يمكن أن يسبق السداد القرض نفسه في ‎$date.';
  }

  @override
  String loanStartAfterRepayment(String date) {
    return 'كان أول سداد في ‎$date، فلا يمكن أن يكون القرض بعد ذلك.';
  }

  @override
  String get loanLockedByRepayments => 'لا يمكن تغيير هذا بعد سداد شيء.';

  @override
  String get loanCantDeleteRepaid =>
      'لهذا القرض دفعات سداد، فلا يمكن حذفه. ألغِه بدلًا من ذلك.';

  @override
  String get loanIsCancelled => 'هذا القرض ملغى. أعده أولًا.';

  @override
  String get loanBudgetGone => 'لم تعد تلك الميزانية موجودة.';

  @override
  String loanBudgetCurrency(String budget) {
    return 'تستخدم ‎$budget عملة أخرى.';
  }

  @override
  String loanBudgetDates(String date, String budget, String range) {
    return '‎$date خارج ‎$budget، التي تمتد ‎$range.';
  }

  @override
  String get loanSaveFailed => 'تعذّر الحفظ. حاول مرة أخرى.';

  @override
  String budgetLoanCurrencyLocked(int count, String currency) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count حركة قروض في هذه الميزانية بـ ‎$currency، فلا يمكن تغيير عملتها.',
      many:
          '$count حركة قروض في هذه الميزانية بـ ‎$currency، فلا يمكن تغيير عملتها.',
      few:
          '$count حركات قروض في هذه الميزانية بـ ‎$currency، فلا يمكن تغيير عملتها.',
      two: 'حركتا قروض في هذه الميزانية بـ ‎$currency، فلا يمكن تغيير عملتها.',
      one:
          'حركة قرض واحدة في هذه الميزانية بـ ‎$currency، فلا يمكن تغيير عملتها.',
      zero:
          '$count حركة قروض في هذه الميزانية بـ ‎$currency، فلا يمكن تغيير عملتها.',
    );
    return '$_temp0';
  }

  @override
  String budgetDeleteLoansLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ستبقى $count دفعة لمال أقرضته أو اقترضته في سجلها، دون ميزانية.',
      many: 'ستبقى $count دفعة لمال أقرضته أو اقترضته في سجلها، دون ميزانية.',
      few: 'ستبقى $count دفعات لمال أقرضته أو اقترضته في سجلها، دون ميزانية.',
      two: 'ستبقى دفعتان لمال أقرضته أو اقترضته في سجلهما، دون ميزانية.',
      one: 'ستبقى دفعة واحدة لمال أقرضته أو اقترضته في سجلها، دون ميزانية.',
      zero: 'ستبقى $count دفعة لمال أقرضته أو اقترضته في سجلها، دون ميزانية.',
    );
    return '$_temp0';
  }

  @override
  String closeClosedLeft(String name, String amount) {
    return 'أُغلقت ‎$name وتبقّى ‎$amount';
  }

  @override
  String closeClosedShort(String name, String amount) {
    return 'أُغلقت ‎$name وينقصها ‎$amount';
  }

  @override
  String closeResultLeft(String amount) {
    return 'أُغلقت وتبقّى ‎$amount';
  }

  @override
  String closeResultShort(String amount) {
    return 'أُغلقت وينقصها ‎$amount';
  }

  @override
  String lineStopLoanPart(String title, String amount) {
    return 'سداد ‎$amount إلى ‎$title، مُجنَّب';
  }

  @override
  String homeReasonLoansShort(String amount) {
    return 'بعد المال الذي أقرضته أو سددته، ينقص هذه الميزانية ‎$amount.';
  }

  @override
  String homeAmountLeftBorrowed(String amount) {
    return 'تبقّى ‎$amount، مع المال المقترض';
  }

  @override
  String homePartLoans(String amount) {
    return '‎$amount للسداد';
  }

  @override
  String get homeLentAndBorrowed => 'إقراض واقتراض';

  @override
  String get homeToPayBack => 'للسداد';

  @override
  String get homeOpenLoan => 'فتح القرض';

  @override
  String get homeLoanSub =>
      'مال اقترضته. مُجنَّب، لذا مبلغ اليوم يأخذه في الحسبان';

  @override
  String homePayBackLine(String title, String date) {
    return 'السداد إلى ‎$title، ‎$date';
  }

  @override
  String notifyLoansShort(String budget, String amount) {
    return 'ينقص ‎$budget مبلغ ‎$amount بعد المال الذي أقرضته أو سددته. لا شيء متاح للصرف اليوم.';
  }

  @override
  String notifyEndedLeft(String name, String amount) {
    return 'انتهت ‎$name وتبقّى ‎$amount';
  }

  @override
  String notifyEndedShort(String name, String amount) {
    return 'انتهت ‎$name وينقصها ‎$amount';
  }

  @override
  String planTrackLent(String label, String amount) {
    return '‎$label، أُقرض منها ‎$amount';
  }

  @override
  String budgetLeftAtClose(String amount) {
    return 'تبقّى ‎$amount عند الإغلاق';
  }

  @override
  String budgetShortAtClose(String amount) {
    return 'ينقص ‎$amount عند الإغلاق';
  }

  @override
  String budgetClosedTrackShort(
    String budget,
    String spent,
    String left,
    String name,
  ) {
    return 'من ‎$budget: المصروف ‎$spent، ثم نقص ‎$left عند إغلاق ‎$name';
  }

  @override
  String budgetNewEndsEarlyShort(
    String name,
    String date,
    String left,
    String next,
  ) {
    return 'تنتهي ‎$name في ‎$date وينقصها ‎$left. أي شيء تضيفه اليوم يذهب إلى ‎$next.';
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
    return '‎$amount حتى ‎$date. الصرف الآمن اليوم ‎$today، محسوبًا من ‎$active وحدها؛ لا يُخصم نقص ‎$ended البالغ ‎$result.';
  }

  @override
  String reportHandOverToStartShort(
    String amount,
    String date,
    String daily,
    String ended,
    String result,
  ) {
    return '‎$amount حتى ‎$date، ‎$daily في اليوم من حينها. لا يُخصم نقص ‎$ended البالغ ‎$result.';
  }

  @override
  String get budgetRowShort => 'ناقص';

  @override
  String budgetRowShortSpoken(String amount) {
    return 'ينقص ‎$amount';
  }

  @override
  String settingsDataLoans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count قرض',
      many: '$count قرضًا',
      few: '$count قروض',
      two: 'قرضان',
      one: 'قرض واحد',
      zero: '$count قرض',
    );
    return '$_temp0';
  }

  @override
  String get settingsKindLoans => 'القروض';

  @override
  String settingsImportLoansKept(String names) {
    return 'بقي ‎$names كما كان: مع دفعات الملف يصبح المسدد أكثر من المبلغ الأصلي.';
  }

  @override
  String get loansTab => 'القروض';

  @override
  String get loansOwedToYou => 'مستحق لك';

  @override
  String get loansYouOwe => 'مستحق عليك';

  @override
  String loansOfLent(String amount) {
    return 'من ‎$amount أقرضتها';
  }

  @override
  String loansOfBorrowed(String amount) {
    return 'من ‎$amount اقترضتها';
  }

  @override
  String loansOverdueAmount(String amount) {
    return '‎$amount متأخرة';
  }

  @override
  String loansNext(String day) {
    return 'التالي ‎$day';
  }

  @override
  String get loansNextToday => 'التالي اليوم';

  @override
  String get loansNothingSoon => 'لا شيء مستحق قريبًا';

  @override
  String get loansWhichSide => 'أموال أقرضتها أو اقترضتها';

  @override
  String get loansMoneyLent => 'أموال أقرضتها';

  @override
  String get loansMoneyBorrowed => 'أموال اقترضتها';

  @override
  String get loansLend => 'إقراض';

  @override
  String get loansBorrow => 'اقتراض';

  @override
  String loansAnd(String first, String second) {
    return '‎$first و‎$second';
  }

  @override
  String get loansFilterShow => 'عرض';

  @override
  String get loansFilterAll => 'الكل';

  @override
  String get loansFilterActive => 'جارية';

  @override
  String get loansFilterOverdue => 'متأخرة';

  @override
  String get loansFilterSettled => 'مسوّاة';

  @override
  String loansFilterSpoken(int count, String filter) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$filter، $count قرض',
      many: '‎$filter، $count قرضًا',
      few: '‎$filter، $count قروض',
      two: '‎$filter، قرضان',
      one: '‎$filter، قرض واحد',
      zero: '‎$filter، $count قرض',
    );
    return '$_temp0';
  }

  @override
  String loanLeft(String amount) {
    return '‎$amount متبقية';
  }

  @override
  String loanRepaidAmount(String amount) {
    return '‎$amount مسدَّدة';
  }

  @override
  String loanLetGoAmount(String amount) {
    return '‎$amount أُسقطت';
  }

  @override
  String get loanNotCounted => 'غير محتسب';

  @override
  String loanDaysLate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'متأخر $count يوم',
      many: 'متأخر $count يومًا',
      few: 'متأخر $count أيام',
      two: 'متأخر يومين',
      one: 'متأخر يومًا واحدًا',
      zero: 'متأخر $count يوم',
    );
    return '$_temp0';
  }

  @override
  String loanLateDue(String late, String day) {
    return '‎$late، كان موعده ‎$day';
  }

  @override
  String loanDueInDays(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'موعده ‎$day، بعد $count يوم',
      many: 'موعده ‎$day، بعد $count يومًا',
      few: 'موعده ‎$day، بعد $count أيام',
      two: 'موعده ‎$day، بعد يومين',
      one: 'موعده ‎$day، بعد يوم',
      zero: 'موعده ‎$day، بعد $count يوم',
    );
    return '$_temp0';
  }

  @override
  String loanDue(String day) {
    return 'موعده ‎$day';
  }

  @override
  String get loanDueToday => 'موعده اليوم';

  @override
  String loanAlsoSetAside(String due) {
    return '‎$due · مجنَّب';
  }

  @override
  String get loanNoDueDate => 'دون موعد سداد';

  @override
  String loanSettledOn(String day) {
    return 'سُوّي ‎$day';
  }

  @override
  String loanCancelledOn(String day) {
    return 'أُلغي ‎$day';
  }

  @override
  String loanOfRepaid(String repaid, String original) {
    return 'سُدّد ‎$repaid من ‎$original';
  }

  @override
  String get loanRecordRepayment => 'تسجيل سداد';

  @override
  String loanRecordRepaymentFor(String name) {
    return 'تسجيل سداد، ‎$name';
  }

  @override
  String loansTodayStop(String day) {
    return 'اليوم، ‎$day';
  }

  @override
  String get loansFinished => 'منتهية';

  @override
  String get loansNoneOverdue => 'لا شيء متأخر.';

  @override
  String get loansNoneSettled => 'لم يُسوَّ شيء بعد.';

  @override
  String get loansNoneOwesYou => 'ليس لك شيء على أحد.';

  @override
  String get loansNoneYouOwe => 'لا شيء مستحق عليك.';

  @override
  String get loansNoneLent => 'لم تقرض شيئًا بعد.';

  @override
  String get loansNoneBorrowed => 'لم تقترض شيئًا بعد.';

  @override
  String get loansSearch => 'البحث في القروض بالاسم';

  @override
  String get loansSearchHint => 'ابحث بالاسم';

  @override
  String loansNoOne(String query) {
    return 'لا أحد باسم «‎$query».';
  }

  @override
  String loansNoOneHere(String query) {
    return 'لا أحد باسم «‎$query» هنا.';
  }

  @override
  String get loansClearSearch => 'مسح البحث';

  @override
  String get loansEmptyTitle => 'لا إقراض ولا اقتراض بعد';

  @override
  String get loansEmptyBody =>
      'تابع الأموال بينك وبين غيرك. لا تُحسب إنفاقًا ولا دخلًا، لكنها تغيّر المتبقي في ميزانيتك.';

  @override
  String get loansILentMoney => 'أقرضت مالًا';

  @override
  String get loansIBorrowedMoney => 'اقترضت مالًا';

  @override
  String get loansErrorTitle => 'تعذّر فتح قروضك';

  @override
  String get loansErrorBody =>
      'لم يضع شيء: قروضك محفوظة على هذا الهاتف، ولا تزال أرقام ميزانيتك تحتسبها.';

  @override
  String get loansLoading => 'جارٍ تحميل قروضك';

  @override
  String get loanStillToComeBack => 'لم تُسدَّد لك بعد';

  @override
  String get loanStillToPayBack => 'بقيت عليك';

  @override
  String get loanRepaidWord => 'مسدَّدة';

  @override
  String get loanLetGoWord => 'أُسقطت';

  @override
  String get loanLentCancelled => 'أُقرضت، ثم أُلغي القرض';

  @override
  String get loanBorrowedCancelled => 'اقتُرضت، ثم أُلغي القرض';

  @override
  String get loanGiveMoreTime => 'تمديد الموعد';

  @override
  String get loanChangeDate => 'تغيير الموعد';

  @override
  String get loanNewDueDate => 'موعد السداد الجديد';

  @override
  String get loanLeftOut => 'لا يُحتسب في أي مجموع';

  @override
  String get loanYouLent => 'أقرضت';

  @override
  String get loanYouBorrowed => 'اقترضت';

  @override
  String loanDayFrom(String day, String budget) {
    return '‎$day، من ‎$budget';
  }

  @override
  String loanDayInto(String day, String budget) {
    return '‎$day، إلى ‎$budget';
  }

  @override
  String loanDayNoBudget(String day) {
    return '‎$day، دون ميزانية';
  }

  @override
  String loanTheyRepaid(String name) {
    return 'سداد من ‎$name';
  }

  @override
  String get loanYouRepaid => 'سدّدت';

  @override
  String get loanNothingLeft => 'لم يبقَ شيء';

  @override
  String get loanEarlier => 'دفعات سداد سابقة';

  @override
  String loanSpan(String first, String last) {
    return 'من ‎$first إلى ‎$last';
  }

  @override
  String get loanLetGo => 'إسقاط';

  @override
  String loanNoMoneyMoved(String day) {
    return '‎$day، دون انتقال مال';
  }

  @override
  String loanDueBack(String day) {
    return 'موعد السداد لك ‎$day';
  }

  @override
  String loanPayBackBy(String day) {
    return 'عليك السداد في ‎$day';
  }

  @override
  String loanWasDue(String day) {
    return 'كان موعده ‎$day';
  }

  @override
  String loanInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بعد $count يوم',
      many: 'بعد $count يومًا',
      few: 'بعد $count أيام',
      two: 'بعد يومين',
      one: 'بعد يوم',
      zero: 'بعد $count يوم',
    );
    return '$_temp0';
  }

  @override
  String get loanThatsToday => 'اليوم';

  @override
  String get loanWheneverSuits => 'يُسدَّد متى تيسّر';

  @override
  String get loanWhenAsked => 'يُسدَّد عند الطلب';

  @override
  String loanSetAsideIn(String amount, String budget) {
    return '‎$amount مجنّبة في ‎$budget';
  }

  @override
  String loanRepaymentsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دفعة سداد',
      many: '$count دفعة سداد',
      few: '$count دفعات سداد',
      two: 'دفعتا سداد',
      one: 'دفعة سداد واحدة',
      zero: '$count دفعة سداد',
    );
    return '$_temp0';
  }

  @override
  String loanDaysAfterLent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بعد $count يوم من الإقراض',
      many: 'بعد $count يومًا من الإقراض',
      few: 'بعد $count أيام من الإقراض',
      two: 'بعد يومين من الإقراض',
      one: 'بعد يوم من الإقراض',
      zero: 'بعد $count يوم من الإقراض',
    );
    return '$_temp0';
  }

  @override
  String loanDaysAfterBorrowed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'بعد $count يوم من الاقتراض',
      many: 'بعد $count يومًا من الاقتراض',
      few: 'بعد $count أيام من الاقتراض',
      two: 'بعد يومين من الاقتراض',
      one: 'بعد يوم من الاقتراض',
      zero: 'بعد $count يوم من الاقتراض',
    );
    return '$_temp0';
  }

  @override
  String get loanSameDay => 'في اليوم نفسه';

  @override
  String loanRecordLeft(String amount) {
    return 'تسجيل سداد، المتبقي ‎$amount';
  }

  @override
  String loanReminderAt(String day, String time) {
    return '‎$day، ‎$time';
  }

  @override
  String get loanReminderOff => 'متوقف';

  @override
  String loanLastReminder(String day) {
    return 'أُرسل آخر تذكير ‎$day';
  }

  @override
  String get loanContact => 'جهة الاتصال';

  @override
  String get loanCopied => 'نُسخت';

  @override
  String loanAlsoOwesYou(String name, String amount) {
    return 'لك أيضًا على ‎$name ‎$amount';
  }

  @override
  String loanYouAlsoOwe(String name, String amount) {
    return 'عليك أيضًا لـ ‎$name ‎$amount';
  }

  @override
  String get loanEdit => 'تعديل القرض';

  @override
  String get loanMarkSettled => 'تسوية القرض';

  @override
  String get loanCancel => 'إلغاء القرض';

  @override
  String get loanCancelHint => 'يتوقف احتسابه ويبقى سجله';

  @override
  String get loanDelete => 'حذف القرض';

  @override
  String get loanDeleteHint => 'أُضيف بالخطأ؟ هذا يزيله';

  @override
  String get loanBringBack => 'إعادته';

  @override
  String get loanBringBackHint => 'يُحتسب في ميزانياتك من جديد';

  @override
  String get loanMore => 'المزيد لهذا القرض';

  @override
  String get loanBackToLoans => 'العودة إلى القروض';

  @override
  String get loanGoneTitle => 'القرض غير موجود';

  @override
  String get loanGoneBody => 'ربما حُذف.';

  @override
  String get loanTodaysAmount => 'مبلغ اليوم';

  @override
  String loanTodaysAmountIn(String budget) {
    return 'مبلغ اليوم في ‎$budget';
  }

  @override
  String get loanNoChange => 'دون تغيير';

  @override
  String loanBecomes(String label, String before, String after) {
    return '‎$label: من ‎$before إلى ‎$after';
  }

  @override
  String loanStays(String label, String amount) {
    return '‎$label: يبقى ‎$amount';
  }

  @override
  String loanWillBeShort(String budget, String amount) {
    return 'ستنقص ‎$budget بمقدار ‎$amount.';
  }

  @override
  String get loanCanStillSave => 'لا يزال بإمكانك الحفظ.';

  @override
  String get loanCancelTitle => 'إلغاء هذا القرض؟';

  @override
  String get loanCancelBody =>
      'يبقى في قائمتك بكامل سجله، لكن لا يُحتسب منه شيء. يمكنك إعادته.';

  @override
  String get loanKeepIt => 'الإبقاء عليه';

  @override
  String get loanEndedRecord => 'يتغير سجلها. انتهت هذه الميزانية';

  @override
  String get loanCountAgainTitle => 'احتسابه من جديد؟';

  @override
  String loanOwesAgain(String name, String amount) {
    return 'سيعود لك على ‎$name ‎$amount.';
  }

  @override
  String loanYouOweAgain(String name, String amount) {
    return 'سيعود عليك لـ ‎$name ‎$amount.';
  }

  @override
  String get loanLeaveIt => 'تركه كما هو';

  @override
  String get loanCountAgain => 'احتسابه من جديد';

  @override
  String get loanNew => 'قرض جديد';

  @override
  String get loanILent => 'أقرضت';

  @override
  String get loanIBorrowed => 'اقترضت';

  @override
  String get loanWhichWay => 'إلى أين ذهب المال';

  @override
  String get loanYouLentThis => 'أقرضت هذا المبلغ';

  @override
  String get loanYouBorrowedThis => 'اقترضت هذا المبلغ';

  @override
  String get loanFixed => 'ثابت، لأن جزءًا منه سُوّي';

  @override
  String get loanCashOnly =>
      'للنقد فقط. ما اشتريته لتدفعه لاحقًا مكانه «ادفع لاحقًا».';

  @override
  String loanFromBudget(String budget) {
    return 'من ‎$budget';
  }

  @override
  String loanIntoBudget(String budget) {
    return 'إلى ‎$budget';
  }

  @override
  String get loanNoBudget => 'دون ميزانية';

  @override
  String get loanOn => 'التاريخ';

  @override
  String get loanLentTo => 'لمن أقرضت';

  @override
  String get loanBorrowedFrom => 'ممن اقترضت';

  @override
  String get loanPeople => 'أشخاص استخدمتهم من قبل';

  @override
  String loanEffectLeaves(String budget) {
    return 'يخرج من ‎$budget، لكنه ليس إنفاقًا.';
  }

  @override
  String loanEffectAdds(String budget) {
    return 'يُضاف إلى ‎$budget، لكنه ليس دخلًا.';
  }

  @override
  String get loanEffectNone => 'لا تتغير أي ميزانية. يبقى القرض مسجلًا هنا.';

  @override
  String loanEffectEnded(String budget) {
    return 'انتهت ‎$budget. يتغير سجلها فقط، ويبقى مبلغ اليوم كما هو.';
  }

  @override
  String get loanEffectNoChange => 'لا تتغير أي ميزانية.';

  @override
  String get loanInAWeek => 'بعد أسبوع';

  @override
  String get loanInAMonth => 'بعد شهر';

  @override
  String loanEndOf(String budget) {
    return 'نهاية ‎$budget';
  }

  @override
  String get loanDueDate => 'موعد السداد';

  @override
  String get loanSetItAside => 'تجنيبه للسداد';

  @override
  String loanSetItAsideSub(String budget, String day) {
    return 'يُجنَّب في ‎$budget حتى ‎$day، كأي فاتورة';
  }

  @override
  String get loanMoreTitle => 'التذكير وجهة الاتصال والملاحظة';

  @override
  String loanReminderOn(String day) {
    return 'تذكير ‎$day';
  }

  @override
  String get loanRemindSub => 'قبل موعده، وفي يومه، ومرة أخرى إن تأخر';

  @override
  String get loanRemindNeedsDate => 'أضف موعد سداد ليصلك تذكير.';

  @override
  String get loanContactLabel => 'هاتف أو بريد (اختياري)';

  @override
  String get loanNoteLabel => 'ملاحظة (اختيارية)';

  @override
  String get loanSaveLent => 'حفظ كإقراض';

  @override
  String get loanSaveBorrowed => 'حفظ كاقتراض';

  @override
  String loanSaveLentAmount(String amount) {
    return 'حفظ ‎$amount كإقراض';
  }

  @override
  String loanSaveBorrowedAmount(String amount) {
    return 'حفظ ‎$amount كاقتراض';
  }

  @override
  String get loanSaveChanges => 'حفظ التغييرات';

  @override
  String get loanAddName => 'أضف اسمًا.';

  @override
  String get loanAddAmount => 'أضف مبلغًا.';

  @override
  String loanMinSettled(String amount) {
    return 'سُوّي منه ‎$amount، فلا يمكن أن يقل عن ذلك.';
  }

  @override
  String get loanDiscardNew => 'تجاهل هذا القرض؟';

  @override
  String get loanFormFailed => 'تعذّر فتح هذه الصفحة';

  @override
  String get loanFormFailedBody => 'لم يضع شيء. حاول من جديد.';

  @override
  String loanNameRepays(String name) {
    return 'سداد من ‎$name';
  }

  @override
  String loanRepayName(String name) {
    return 'السداد إلى ‎$name';
  }

  @override
  String get loanEditRepayment => 'تعديل السداد';

  @override
  String loanNameOwes(String name) {
    return 'المستحق على ‎$name';
  }

  @override
  String get loanStillOwed => 'المتبقي';

  @override
  String get loanLetRestGo => 'إسقاط الباقي';

  @override
  String loanTooMuchThey(String amount, String name) {
    return 'يزيد هذا بمقدار ‎$amount على ما بقي على ‎$name.';
  }

  @override
  String loanTooMuchYou(String amount, String name) {
    return 'يزيد هذا بمقدار ‎$amount على ما بقي عليك لـ ‎$name.';
  }

  @override
  String loanUse(String amount) {
    return 'استخدام ‎$amount';
  }

  @override
  String loanOnlyOwed(String amount) {
    return 'كان المستحق ‎$amount فقط.';
  }

  @override
  String get loanWhyOwnMoney => 'ليس دخلًا: إنه مالك يعود إليك.';

  @override
  String loanWhyFromSetAside(String budget) {
    return 'يُسدَّد مما جنّبته ‎$budget. ليس إنفاقًا.';
  }

  @override
  String loanWhyOtherPays(String budget, String holder) {
    return 'تسدّده ‎$budget، فلا تعود ‎$holder تجنّبه.';
  }

  @override
  String get loanWhyGivingBack => 'ليس إنفاقًا: أنت تعيد ما اقترضته.';

  @override
  String loanWhyNoBudgetHeld(String holder) {
    return 'لا تسدّده أي ميزانية. ولا تعود ‎$holder تجنّبه.';
  }

  @override
  String loanWhyEnded(String budget) {
    return 'انتهت ‎$budget، لذا يبقى مبلغ اليوم كما هو.';
  }

  @override
  String loanWhyEndedHeld(String budget, String holder) {
    return 'انتهت ‎$budget، فيتغير سجلها فقط. ولا تعود ‎$holder تجنّبه.';
  }

  @override
  String get loanWhyNoMoney => 'لا ينتقل مال. ويبقى السجل.';

  @override
  String loanWhyNoMoneyHeld(String holder, String amount) {
    return 'لا ينتقل مال. ولا تعود ‎$holder تجنّب ‎$amount.';
  }

  @override
  String loanRecordAmount(String amount) {
    return 'تسجيل ‎$amount';
  }

  @override
  String loanRecordAndLetGo(String amount, String rest) {
    return 'تسجيل ‎$amount وإسقاط ‎$rest';
  }

  @override
  String loanLetAmountGo(String amount) {
    return 'إسقاط ‎$amount';
  }

  @override
  String get loanRemoveRepayment => 'إزالة هذا السداد';

  @override
  String get loanPaidOnHelp => 'تاريخ السداد';

  @override
  String get loanDiscardRepayment => 'تجاهل هذا السداد؟';

  @override
  String get loanSettleTitle => 'تسوية هذا القرض';

  @override
  String get loanWhatHappened => 'ما الذي حدث';

  @override
  String loanTheyRepaidRest(String name) {
    return 'سداد الباقي من ‎$name';
  }

  @override
  String get loanIRepaidRest => 'سدّدت الباقي';

  @override
  String get loanRecordedAsRepayment => 'يُسجَّل كسداد';

  @override
  String get loanILetGo => 'أسقطت الباقي';

  @override
  String loanTheyLetGo(String name) {
    return 'إسقاط الباقي من ‎$name';
  }

  @override
  String get loanSettledNoMoney => 'يُسوّى دون انتقال مال';

  @override
  String get loanWhichBudgetLeave => 'من أي ميزانية خرج؟';

  @override
  String get loanWhichBudgetInto => 'إلى أي ميزانية دخل؟';

  @override
  String loanADayFor(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '‎$amount في اليوم لمدة $count يوم',
      many: '‎$amount في اليوم لمدة $count يومًا',
      few: '‎$amount في اليوم لمدة $count أيام',
      two: '‎$amount في اليوم ليومين',
      one: '‎$amount في اليوم ليوم واحد',
      zero: '‎$amount في اليوم لمدة $count يوم',
    );
    return '$_temp0';
  }

  @override
  String get loanBudgetEnded => 'انتهت هذه الميزانية';

  @override
  String get loanMoneyElsewhere => 'مال من مكان آخر. لا يتغير شيء.';

  @override
  String loanRecorded(String amount, String left) {
    return 'سُجّل ‎$amount. المتبقي ‎$left.';
  }

  @override
  String loanRepaidFullThey(String name) {
    return 'سُدّد القرض كاملًا من ‎$name.';
  }

  @override
  String get loanRepaidFullYou => 'سدّدت هذا القرض كاملًا.';

  @override
  String loanSettledLetGo(String amount) {
    return 'سُوّي القرض. أُسقط ‎$amount.';
  }

  @override
  String loanSettledBoth(String amount, String rest) {
    return 'سُوّي القرض. سُدّد ‎$amount وأُسقط ‎$rest.';
  }

  @override
  String get loanRepaymentChanged => 'عُدّل السداد.';

  @override
  String get loanRepaymentRemoved => 'أُزيل السداد.';

  @override
  String get loanCancelledNotice => 'أُلغي القرض. سجله محفوظ.';

  @override
  String get loanCountingAgain => 'يُحتسب من جديد.';

  @override
  String get loanDeleted => 'حُذف القرض.';

  @override
  String loanLentNotice(String amount, String name) {
    return 'أقرضت ‎$amount إلى ‎$name.';
  }

  @override
  String loanBorrowedNotice(String amount, String name) {
    return 'اقترضت ‎$amount من ‎$name.';
  }

  @override
  String get loanChangesSaved => 'حُفظت التغييرات.';

  @override
  String loanNowDue(String day) {
    return 'موعده الآن ‎$day.';
  }

  @override
  String loanTailToday(String amount) {
    return 'مبلغ اليوم ‎$amount.';
  }

  @override
  String loanTailBudget(String budget, String amount) {
    return '‎$budget: ‎$amount في اليوم.';
  }

  @override
  String loanTailShort(String budget, String amount) {
    return 'تنقص ‎$budget بمقدار ‎$amount.';
  }

  @override
  String loanPayoffMore(String amount, String day) {
    return 'زيادة ‎$amount في اليوم حتى ‎$day';
  }

  @override
  String loanPayoffLess(String amount, String day) {
    return 'نقص ‎$amount في اليوم حتى ‎$day';
  }

  @override
  String loanPayoffMoreIn(String amount, String budget, String day) {
    return 'زيادة ‎$amount في اليوم في ‎$budget حتى ‎$day';
  }

  @override
  String loanPayoffLessIn(String amount, String budget, String day) {
    return 'نقص ‎$amount في اليوم في ‎$budget حتى ‎$day';
  }

  @override
  String get loanReminderChannelName => 'تذكيرات القروض';

  @override
  String get loanReminderChannelDescription =>
      'عند حلول موعد سداد ما أقرضته أو اقترضته';

  @override
  String loanRemindBackTomorrow(String name) {
    return 'موعد السداد غدًا: ‎$name';
  }

  @override
  String loanRemindBackToday(String name) {
    return 'موعد السداد اليوم: ‎$name';
  }

  @override
  String loanRemindPayTomorrow(String name) {
    return 'عليك السداد غدًا: ‎$name';
  }

  @override
  String loanRemindPayToday(String name) {
    return 'عليك السداد اليوم: ‎$name';
  }

  @override
  String loanRemindLate(String name) {
    return 'متأخر يومًا: ‎$name';
  }

  @override
  String get loanRemindBodyLent => 'سُدّد بالفعل؟ سجّله. أو مدّد الموعد.';

  @override
  String get loanRemindBodyBorrowed => 'سدّدته؟ سجّله في Monivo.';

  @override
  String homeLessSetAside(int count, String total, String amount, String end) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '‎$total ناقص ‎$amount للفواتير وللسداد، على مدى $count يوم، من اليوم حتى ‎$end.',
      many:
          '‎$total ناقص ‎$amount للفواتير وللسداد، على مدى $count يومًا، من اليوم حتى ‎$end.',
      few:
          '‎$total ناقص ‎$amount للفواتير وللسداد، على مدى $count أيام، من اليوم حتى ‎$end.',
      two:
          '‎$total ناقص ‎$amount للفواتير وللسداد، على مدى يومين، من اليوم حتى ‎$end.',
      one:
          '‎$total ناقص ‎$amount للفواتير وللسداد، على مدى يوم واحد، من اليوم حتى ‎$end.',
    );
    return '$_temp0';
  }

  @override
  String planTrackPayBack(String label, String amount) {
    return '‎$label، للسداد ‎$amount';
  }

  @override
  String get loanOpenPayLater => 'افتح «ادفع لاحقًا»';

  @override
  String loanOwesInAll(String name, String amount) {
    return 'لك على ‎$name ‎$amount في المجموع';
  }

  @override
  String loanYouOweInAll(String name, String amount) {
    return 'عليك لـ ‎$name ‎$amount في المجموع';
  }

  @override
  String loanWhyMoved(String wanted, String budget) {
    return '‎$wanted لا تشمل هذا التاريخ، لذا تُستخدم ‎$budget.';
  }

  @override
  String budgetFormOutsideLoans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count دفعة لمال أقرضته أو اقترضته خارج هذه التواريخ، فلن تُحسب هنا',
      many:
          '$count دفعة لمال أقرضته أو اقترضته خارج هذه التواريخ، فلن تُحسب هنا',
      few:
          '$count دفعات لمال أقرضته أو اقترضته خارج هذه التواريخ، فلن تُحسب هنا',
      two: 'دفعتان لمال أقرضته أو اقترضته خارج هذه التواريخ، فلن تُحسبا هنا',
      one: 'دفعة واحدة لمال أقرضته أو اقترضته خارج هذه التواريخ، فلن تُحسب هنا',
      zero:
          '$count دفعة لمال أقرضته أو اقترضته خارج هذه التواريخ، فلن تُحسب هنا',
    );
    return '$_temp0';
  }

  @override
  String budgetDeleteAsideLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'لن تحتجز بعد الآن مالًا لـ $count قرض عليك.',
      many: 'لن تحتجز بعد الآن مالًا لـ $count قرضًا عليك.',
      few: 'لن تحتجز بعد الآن مالًا لـ $count قروض عليك.',
      two: 'لن تحتجز بعد الآن مالًا لقرضين عليك.',
      one: 'لن تحتجز بعد الآن مالًا لقرض واحد عليك.',
      zero: 'لن تحتجز مالًا لأي قرض عليك.',
    );
    return '$_temp0';
  }
}
