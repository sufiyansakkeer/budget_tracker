import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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
    Locale('en'),
    Locale('ar'),
    Locale('hi'),
  ];

  /// No description provided for @commonTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonTryAgain;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// No description provided for @commonToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get commonToday;

  /// No description provided for @commonKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get commonKeepEditing;

  /// Between the items of a list said in a sentence ("Rent, Gym").
  ///
  /// In en, this message translates to:
  /// **', '**
  String get commonListSeparator;

  /// No description provided for @homeRowsLabel.
  ///
  /// In en, this message translates to:
  /// **'Today’s expenses, in the platform’s order'**
  String get homeRowsLabel;

  /// No description provided for @homeNothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing spent yet today.'**
  String get homeNothingYet;

  /// No description provided for @homeInAll.
  ///
  /// In en, this message translates to:
  /// **'in all'**
  String get homeInAll;

  /// No description provided for @homeRowSemantics.
  ///
  /// In en, this message translates to:
  /// **'{title}, {time}, {amount}. Open'**
  String homeRowSemantics(String title, String time, String amount);

  /// No description provided for @homeEarlierTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} earlier today}}'**
  String homeEarlierTitle(int count);

  /// No description provided for @homeEarlierFrom.
  ///
  /// In en, this message translates to:
  /// **'from {time}'**
  String homeEarlierFrom(String time);

  /// No description provided for @homeEarlierSemantics.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} earlier expense today, {sum} in all. Open the list} other{{count} earlier expenses today, {sum} in all. Open the list}}'**
  String homeEarlierSemantics(int count, String sum);

  /// No description provided for @homeEarlierSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} earlier today, {sum} in all}}'**
  String homeEarlierSheetTitle(int count, String sum);

  /// No description provided for @homeNoticeText.
  ///
  /// In en, this message translates to:
  /// **'Bills couldn’t load.'**
  String get homeNoticeText;

  /// No description provided for @homeBillsMissingHere.
  ///
  /// In en, this message translates to:
  /// **'Bills couldn’t load, so only pay later tabs are listed.'**
  String get homeBillsMissingHere;

  /// No description provided for @homeNotLinkedTitle.
  ///
  /// In en, this message translates to:
  /// **'Bills not linked'**
  String get homeNotLinkedTitle;

  /// No description provided for @homeNoticeAlert.
  ///
  /// In en, this message translates to:
  /// **'Bills couldn’t be loaded, so they aren’t included. Today’s amount may be too high.'**
  String get homeNoticeAlert;

  /// No description provided for @homeHowWorkedOut.
  ///
  /// In en, this message translates to:
  /// **'How it’s worked out'**
  String get homeHowWorkedOut;

  /// No description provided for @homeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get homeUnavailable;

  /// No description provided for @homeSameAsYesterday.
  ///
  /// In en, this message translates to:
  /// **'Same as yesterday.'**
  String get homeSameAsYesterday;

  /// No description provided for @homeUpFromYesterday.
  ///
  /// In en, this message translates to:
  /// **'Up {amount} from yesterday.'**
  String homeUpFromYesterday(String amount);

  /// No description provided for @homeDownFromYesterday.
  ///
  /// In en, this message translates to:
  /// **'Down {amount} from yesterday.'**
  String homeDownFromYesterday(String amount);

  /// No description provided for @homeClosedUnder.
  ///
  /// In en, this message translates to:
  /// **'{day} closed {amount} under.'**
  String homeClosedUnder(String day, String amount);

  /// No description provided for @homeClosedOver.
  ///
  /// In en, this message translates to:
  /// **'{day} closed {amount} over.'**
  String homeClosedOver(String day, String amount);

  /// No description provided for @homeComingUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Coming up'**
  String get homeComingUpTitle;

  /// No description provided for @homeSetAside.
  ///
  /// In en, this message translates to:
  /// **'Set aside'**
  String get homeSetAside;

  /// No description provided for @homeSettleUpWord.
  ///
  /// In en, this message translates to:
  /// **'Settle up'**
  String get homeSettleUpWord;

  /// No description provided for @homeOwed.
  ///
  /// In en, this message translates to:
  /// **'Owed'**
  String get homeOwed;

  /// No description provided for @homeAnyTime.
  ///
  /// In en, this message translates to:
  /// **'Pay later, any time'**
  String get homeAnyTime;

  /// No description provided for @homeTabOverdueSub.
  ///
  /// In en, this message translates to:
  /// **'A settle-up day has passed. Already counted: the purchases came out of your budget when you bought them'**
  String get homeTabOverdueSub;

  /// No description provided for @homeNotSetAside.
  ///
  /// In en, this message translates to:
  /// **'Not set aside'**
  String get homeNotSetAside;

  /// No description provided for @homeOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get homeOverdue;

  /// No description provided for @homeDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get homeDueToday;

  /// No description provided for @homeOpenBill.
  ///
  /// In en, this message translates to:
  /// **'Open bill'**
  String get homeOpenBill;

  /// No description provided for @homeOpenTab.
  ///
  /// In en, this message translates to:
  /// **'Open tab'**
  String get homeOpenTab;

  /// No description provided for @homeOverdueSub.
  ///
  /// In en, this message translates to:
  /// **'Overdue. Still set aside, so today’s amount already allows for it'**
  String get homeOverdueSub;

  /// No description provided for @homeDueTodaySub.
  ///
  /// In en, this message translates to:
  /// **'Due today. Set aside, so today’s amount already allows for it'**
  String get homeDueTodaySub;

  /// No description provided for @homeComingUpCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} by {date}}}'**
  String homeComingUpCount(int count, String date);

  /// No description provided for @homeNothingDue.
  ///
  /// In en, this message translates to:
  /// **'Nothing due by {date}.'**
  String homeNothingDue(String date);

  /// No description provided for @homeSpentAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} spent'**
  String homeSpentAmount(String amount);

  /// No description provided for @homeSpentTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Spent today'**
  String get homeSpentTodayTitle;

  /// No description provided for @homeNothingYetShort.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get homeNothingYetShort;

  /// No description provided for @homeInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{date}, in {count} days}}'**
  String homeInDays(int count, String date);

  /// No description provided for @homeTomorrowOn.
  ///
  /// In en, this message translates to:
  /// **'{date}, tomorrow'**
  String homeTomorrowOn(String date);

  /// No description provided for @homeDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{date}, {count} day ago} other{{date}, {count} days ago}}'**
  String homeDaysAgo(int count, String date);

  /// No description provided for @homeOpenDetails.
  ///
  /// In en, this message translates to:
  /// **'{state}. Open details'**
  String homeOpenDetails(String state);

  /// No description provided for @homeRecordAgainTitle.
  ///
  /// In en, this message translates to:
  /// **'Record again'**
  String get homeRecordAgainTitle;

  /// No description provided for @homeRecordAgainFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t record {title}. Try again.'**
  String homeRecordAgainFailed(String title);

  /// No description provided for @homeRecordedSpoken.
  ///
  /// In en, this message translates to:
  /// **'Recorded. {count} today'**
  String homeRecordedSpoken(int count);

  /// No description provided for @homeRecordedToday.
  ///
  /// In en, this message translates to:
  /// **'{count} today'**
  String homeRecordedToday(int count);

  /// No description provided for @homeRecordAgainSemantics.
  ///
  /// In en, this message translates to:
  /// **'Record {title}, {amount}, now'**
  String homeRecordAgainSemantics(String title, String amount);

  /// No description provided for @homeRecordAgainSemanticsTab.
  ///
  /// In en, this message translates to:
  /// **'Record {title}, {amount}, on the {tab} tab, now'**
  String homeRecordAgainSemanticsTab(String title, String amount, String tab);

  /// No description provided for @homeAlreadyRecorded.
  ///
  /// In en, this message translates to:
  /// **'Already recorded {count} today'**
  String homeAlreadyRecorded(int count);

  /// No description provided for @homeTomorrowAbout.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow and every day after, about'**
  String get homeTomorrowAbout;

  /// No description provided for @homeTomorrowIfNothingMore.
  ///
  /// In en, this message translates to:
  /// **'If nothing more today'**
  String get homeTomorrowIfNothingMore;

  /// No description provided for @homeTomorrowWithMore.
  ///
  /// In en, this message translates to:
  /// **'With {step} more today'**
  String homeTomorrowWithMore(String step);

  /// No description provided for @homeBudgetCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} budgets}}'**
  String homeBudgetCount(int count);

  /// No description provided for @homeTitleBarSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name} budget. Switch budget'**
  String homeTitleBarSemantics(String name);

  /// No description provided for @homeTitleBarSemanticsMany.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{name} budget, one of {count} budgets. Switch budget}}'**
  String homeTitleBarSemanticsMany(String name, int count);

  /// No description provided for @homeMoreBy.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} more by {date}: {names}}}'**
  String homeMoreBy(int count, String date, String names);

  /// No description provided for @homeEditExpense.
  ///
  /// In en, this message translates to:
  /// **'Edit expense'**
  String get homeEditExpense;

  /// No description provided for @homePaidNow.
  ///
  /// In en, this message translates to:
  /// **'Paid now'**
  String get homePaidNow;

  /// No description provided for @homePaidNowSub.
  ///
  /// In en, this message translates to:
  /// **'Part of today’s spending'**
  String get homePaidNowSub;

  /// No description provided for @homeOnTabSub.
  ///
  /// In en, this message translates to:
  /// **'Already counted: it came out of today when you bought it'**
  String get homeOnTabSub;

  /// No description provided for @homeBillSub.
  ///
  /// In en, this message translates to:
  /// **'Upcoming bill. Set aside, so today’s amount already allows for it'**
  String get homeBillSub;

  /// No description provided for @homeTabSub.
  ///
  /// In en, this message translates to:
  /// **'Already counted: the purchases came out of your budget when you bought them'**
  String get homeTabSub;

  /// No description provided for @homeNotLinkedSub.
  ///
  /// In en, this message translates to:
  /// **'Not linked to a budget, so it is not set aside. Paying it will come out of what you spend that day'**
  String get homeNotLinkedSub;

  /// No description provided for @homeLinkBills.
  ///
  /// In en, this message translates to:
  /// **'Link bills'**
  String get homeLinkBills;

  /// No description provided for @homeLinkBill.
  ///
  /// In en, this message translates to:
  /// **'Link {bill} to {budget}'**
  String homeLinkBill(String bill, String budget);

  /// No description provided for @homeLinkEffectStays.
  ///
  /// In en, this message translates to:
  /// **'Linking sets it aside. Today’s amount stays {amount}.'**
  String homeLinkEffectStays(String amount);

  /// No description provided for @homeLinkEffectMoves.
  ///
  /// In en, this message translates to:
  /// **'Linking sets it aside. Today’s amount {before} → {after}.'**
  String homeLinkEffectMoves(String before, String after);

  /// No description provided for @homeLinkEffectSpoken.
  ///
  /// In en, this message translates to:
  /// **'Linking sets it aside. Today’s amount goes from {before} to {after}.'**
  String homeLinkEffectSpoken(String before, String after);

  /// No description provided for @homeBillLinked.
  ///
  /// In en, this message translates to:
  /// **'{bill} {amount} linked to {budget}'**
  String homeBillLinked(String bill, String amount, String budget);

  /// No description provided for @homeBillUnlinked.
  ///
  /// In en, this message translates to:
  /// **'{bill} unlinked'**
  String homeBillUnlinked(String bill);

  /// No description provided for @homeLinkFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t link the bill. Try again.'**
  String get homeLinkFailed;

  /// No description provided for @homeExpenseWhen.
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String homeExpenseWhen(String time);

  /// No description provided for @homeOnTab.
  ///
  /// In en, this message translates to:
  /// **'Pay later, {tab}'**
  String homeOnTab(String tab);

  /// No description provided for @homeSettleUp.
  ///
  /// In en, this message translates to:
  /// **'Settle up {tab}'**
  String homeSettleUp(String tab);

  /// No description provided for @homeMarkPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark paid {amount}'**
  String homeMarkPaid(String amount);

  /// No description provided for @homePaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get homePaid;

  /// No description provided for @homeChangeAmountOrDate.
  ///
  /// In en, this message translates to:
  /// **'Change amount or date'**
  String get homeChangeAmountOrDate;

  /// No description provided for @homeChangeAmount.
  ///
  /// In en, this message translates to:
  /// **'Change amount'**
  String get homeChangeAmount;

  /// No description provided for @homeNotLinkedOverdueSub.
  ///
  /// In en, this message translates to:
  /// **'Overdue. Not linked to a budget, so it is not set aside. Paying it comes out of what you spend that day'**
  String get homeNotLinkedOverdueSub;

  /// No description provided for @homePaidOn.
  ///
  /// In en, this message translates to:
  /// **'Paid on'**
  String get homePaidOn;

  /// No description provided for @homePaidOnDueDay.
  ///
  /// In en, this message translates to:
  /// **'{date}, its due day'**
  String homePaidOnDueDay(String date);

  /// No description provided for @homePaidToday.
  ///
  /// In en, this message translates to:
  /// **'Paid today'**
  String get homePaidToday;

  /// No description provided for @homePaidOnDate.
  ///
  /// In en, this message translates to:
  /// **'Paid {date}'**
  String homePaidOnDate(String date);

  /// No description provided for @homeFromBudgetSetAside.
  ///
  /// In en, this message translates to:
  /// **'{when} from {budget}, where it’s set aside.'**
  String homeFromBudgetSetAside(String when, String budget);

  /// No description provided for @homeTodayStays.
  ///
  /// In en, this message translates to:
  /// **'Today’s amount stays {amount}.'**
  String homeTodayStays(String amount);

  /// No description provided for @homeTodayBecomesWas.
  ///
  /// In en, this message translates to:
  /// **'Today’s amount becomes {amount}, was {was}.'**
  String homeTodayBecomesWas(String amount, String was);

  /// No description provided for @homeDraftToday.
  ///
  /// In en, this message translates to:
  /// **'Paid today, it comes out of today.'**
  String get homeDraftToday;

  /// No description provided for @homeDatedEffect.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Paid on {date}, it counts as that day’s spending, shared over the {count} days left: today’s amount becomes {amount}.}}'**
  String homeDatedEffect(int count, String date, String amount);

  /// No description provided for @homePaidSub.
  ///
  /// In en, this message translates to:
  /// **'{when}, {amount} from {budget}'**
  String homePaidSub(String when, String amount, String budget);

  /// No description provided for @homeBillPaid.
  ///
  /// In en, this message translates to:
  /// **'{title} paid, {amount}.'**
  String homeBillPaid(String title, String amount);

  /// No description provided for @homeBillPaidDated.
  ///
  /// In en, this message translates to:
  /// **'{title} paid, {amount}, dated {date}.'**
  String homeBillPaidDated(String title, String amount, String date);

  /// No description provided for @homeSettleEffect.
  ///
  /// In en, this message translates to:
  /// **'Pays the whole {amount} today. Today’s amount doesn’t change.'**
  String homeSettleEffect(String amount);

  /// No description provided for @homeSettledSub.
  ///
  /// In en, this message translates to:
  /// **'Settled today, nothing owed'**
  String get homeSettledSub;

  /// No description provided for @homeSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get homeSettled;

  /// No description provided for @homePayFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t record it. Try again.'**
  String get homePayFailed;

  /// No description provided for @homeForecastFree.
  ///
  /// In en, this message translates to:
  /// **'About {margin} free on {date} if you keep your average of {average} a day.'**
  String homeForecastFree(String margin, String date, String average);

  /// No description provided for @homeForecastShort.
  ///
  /// In en, this message translates to:
  /// **'About {margin} short on {date} if you keep your average of {average} a day.'**
  String homeForecastShort(String margin, String date, String average);

  /// No description provided for @homeWorkingNote.
  ///
  /// In en, this message translates to:
  /// **'Today’s amount is fixed until midnight. Spending today moves Left today and tomorrow’s amount.'**
  String get homeWorkingNote;

  /// No description provided for @homeSpentSoFar.
  ///
  /// In en, this message translates to:
  /// **'Spent so far'**
  String get homeSpentSoFar;

  /// No description provided for @homeLeftInBudget.
  ///
  /// In en, this message translates to:
  /// **'Left in this budget'**
  String get homeLeftInBudget;

  /// No description provided for @homeBills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get homeBills;

  /// No description provided for @homeKeptAside.
  ///
  /// In en, this message translates to:
  /// **'Kept aside'**
  String get homeKeptAside;

  /// No description provided for @homeSavingsGoal.
  ///
  /// In en, this message translates to:
  /// **'Savings goal'**
  String get homeSavingsGoal;

  /// No description provided for @homeFreeToSpend.
  ///
  /// In en, this message translates to:
  /// **'Free to spend'**
  String get homeFreeToSpend;

  /// No description provided for @homeFreeToSpendNoBills.
  ///
  /// In en, this message translates to:
  /// **'Free to spend, bills not included'**
  String get homeFreeToSpendNoBills;

  /// No description provided for @homeSpentTodayBack.
  ///
  /// In en, this message translates to:
  /// **'Spent today (added back, so today’s amount stays fixed)'**
  String get homeSpentTodayBack;

  /// No description provided for @homeTodaysSafe.
  ///
  /// In en, this message translates to:
  /// **'Today’s Safe Spending'**
  String get homeTodaysSafe;

  /// No description provided for @homeBudgetLine.
  ///
  /// In en, this message translates to:
  /// **'{name} budget'**
  String homeBudgetLine(String name);

  /// No description provided for @homeBillLine.
  ///
  /// In en, this message translates to:
  /// **'{title}, due {date}'**
  String homeBillLine(String title, String date);

  /// No description provided for @homeDaysDivisor.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day left, today included} other{{count} days left, today included}}'**
  String homeDaysDivisor(int count);

  /// No description provided for @homeDaysInPeriod.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day, from its first} other{{count} days, from its first}}'**
  String homeDaysInPeriod(int count);

  /// No description provided for @homeFirstDaysSafe.
  ///
  /// In en, this message translates to:
  /// **'First day’s Safe Spending'**
  String get homeFirstDaysSafe;

  /// No description provided for @homeDaysValue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day} other{{count} days}}'**
  String homeDaysValue(int count);

  /// No description provided for @homeLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load Today'**
  String get homeLoadFailedTitle;

  /// No description provided for @homeLoadFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your budgets and expenses are still on this device. Try again in a moment.'**
  String get homeLoadFailedMessage;

  /// No description provided for @homeHideDetails.
  ///
  /// In en, this message translates to:
  /// **'Hide details'**
  String get homeHideDetails;

  /// No description provided for @homeShowDetails.
  ///
  /// In en, this message translates to:
  /// **'Show details'**
  String get homeShowDetails;

  /// No description provided for @homeSafeToday.
  ///
  /// In en, this message translates to:
  /// **'{amount} safe today'**
  String homeSafeToday(String amount);

  /// No description provided for @homeMakeActive.
  ///
  /// In en, this message translates to:
  /// **'Make {name} active'**
  String homeMakeActive(String name);

  /// No description provided for @homeOpenBudget.
  ///
  /// In en, this message translates to:
  /// **'Open budget'**
  String get homeOpenBudget;

  /// No description provided for @todayUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Can’t be worked out right now'**
  String get todayUnavailableTitle;

  /// No description provided for @todayUnavailableTryingAgain.
  ///
  /// In en, this message translates to:
  /// **'Trying again…'**
  String get todayUnavailableTryingAgain;

  /// No description provided for @todayUnavailableWhy.
  ///
  /// In en, this message translates to:
  /// **'This budget’s figures couldn’t be read, so there’s no amount for today. Expenses you add are still saved.'**
  String get todayUnavailableWhy;

  /// owner is the English possessive ("December’s"); other languages use name.
  ///
  /// In en, this message translates to:
  /// **'{owner} figures couldn’t be read, so there’s no amount for today. Expenses you add are still saved.'**
  String todayUnavailableWhyNamed(String owner, String name);

  /// No description provided for @todayUnavailableTriedAt.
  ///
  /// In en, this message translates to:
  /// **'Tried again at {time}. Still can’t be worked out.'**
  String todayUnavailableTriedAt(String time);

  /// No description provided for @statusOnTrack.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get statusOnTrack;

  /// No description provided for @statusSpendCarefully.
  ///
  /// In en, this message translates to:
  /// **'Spend carefully'**
  String get statusSpendCarefully;

  /// No description provided for @statusOverToday.
  ///
  /// In en, this message translates to:
  /// **'Over today\'s amount'**
  String get statusOverToday;

  /// No description provided for @statusAtRisk.
  ///
  /// In en, this message translates to:
  /// **'At risk'**
  String get statusAtRisk;

  /// No description provided for @statusOvercommitted.
  ///
  /// In en, this message translates to:
  /// **'Overcommitted'**
  String get statusOvercommitted;

  /// No description provided for @statusOverBudget.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get statusOverBudget;

  /// No description provided for @statusNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get statusNotStarted;

  /// No description provided for @statusEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get statusEnded;

  /// No description provided for @statusOverOnLastDay.
  ///
  /// In en, this message translates to:
  /// **'Today is the last day of the period, so no later day shares the overspend.'**
  String get statusOverOnLastDay;

  /// No description provided for @lineToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get lineToday;

  /// No description provided for @lineFixedLine.
  ///
  /// In en, this message translates to:
  /// **'Today’s Safe Spending in {symbol}, fixed until midnight'**
  String lineFixedLine(String symbol);

  /// No description provided for @lineLeftToday.
  ///
  /// In en, this message translates to:
  /// **'left today'**
  String get lineLeftToday;

  /// No description provided for @lineOverToday.
  ///
  /// In en, this message translates to:
  /// **'over today'**
  String get lineOverToday;

  /// No description provided for @lineClosedLead.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get lineClosedLead;

  /// No description provided for @lineClosedTail.
  ///
  /// In en, this message translates to:
  /// **'under'**
  String get lineClosedTail;

  /// No description provided for @lineClosedOverTail.
  ///
  /// In en, this message translates to:
  /// **'over'**
  String get lineClosedOverTail;

  /// No description provided for @lineThenDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Then {count} day} other{Then {count} days}}'**
  String lineThenDays(int count);

  /// No description provided for @lineLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last day'**
  String get lineLastDay;

  /// No description provided for @lineMarkDay.
  ///
  /// In en, this message translates to:
  /// **'1 mark = 1 day'**
  String get lineMarkDay;

  /// No description provided for @lineMarkWeek.
  ///
  /// In en, this message translates to:
  /// **'1 mark = 1 week'**
  String get lineMarkWeek;

  /// No description provided for @lineBillsUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Bills unavailable'**
  String get lineBillsUnavailableTitle;

  /// No description provided for @lineBillsUnavailableSub.
  ///
  /// In en, this message translates to:
  /// **'Amount may be high'**
  String get lineBillsUnavailableSub;

  /// No description provided for @lineAllOffTomorrow.
  ///
  /// In en, this message translates to:
  /// **'All of it comes off tomorrow’s amount.'**
  String get lineAllOffTomorrow;

  /// No description provided for @lineAllOffTomorrowLeaving.
  ///
  /// In en, this message translates to:
  /// **'All of it comes off tomorrow’s amount, leaving about {next}.'**
  String lineAllOffTomorrowLeaving(String next);

  /// No description provided for @lineStripShared.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Shared by the next {count} days: about {each} less each.}}'**
  String lineStripShared(int count, String each);

  /// No description provided for @lineStripSharedTomorrow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Shared by the next {count} days: about {each} less each, tomorrow about {next}.}}'**
  String lineStripSharedTomorrow(int count, String each, String next);

  /// No description provided for @lineShareSentence.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The overspend is shared by the next {count} day.} other{The overspend is shared by the next {count} days.}}'**
  String lineShareSentence(int count);

  /// No description provided for @lineShareSentenceTomorrow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The overspend is shared by the next {count} day, so tomorrow is about {next}.} other{The overspend is shared by the next {count} days, so tomorrow is about {next}.}}'**
  String lineShareSentenceTomorrow(int count, String next);

  /// No description provided for @lineStopEnd.
  ///
  /// In en, this message translates to:
  /// **'end'**
  String get lineStopEnd;

  /// No description provided for @lineStopNotSetAside.
  ///
  /// In en, this message translates to:
  /// **'{date}, not set aside'**
  String lineStopNotSetAside(String date);

  /// owner is the English possessive ("Ravi’s"); other languages use name.
  ///
  /// In en, this message translates to:
  /// **'{owner} tab'**
  String lineStopTab(String owner, String name);

  /// No description provided for @lineSheetEnd.
  ///
  /// In en, this message translates to:
  /// **'{date}, end of period'**
  String lineSheetEnd(String date);

  /// No description provided for @lineOfAmount.
  ///
  /// In en, this message translates to:
  /// **'of {amount}'**
  String lineOfAmount(String amount);

  /// No description provided for @addNeedsBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Expenses are saved to a budget'**
  String get addNeedsBudgetTitle;

  /// No description provided for @addNeedsBudget.
  ///
  /// In en, this message translates to:
  /// **'That’s how Monivo takes them off Today’s Safe Spending. Set one up on Today first: the money you have and when you’re paid next.'**
  String get addNeedsBudget;

  /// No description provided for @addSetUpOnToday.
  ///
  /// In en, this message translates to:
  /// **'Set up on Today'**
  String get addSetUpOnToday;

  /// No description provided for @addTitle.
  ///
  /// In en, this message translates to:
  /// **'New expense'**
  String get addTitle;

  /// No description provided for @addDescriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get addDescriptionLabel;

  /// No description provided for @addOptional.
  ///
  /// In en, this message translates to:
  /// **'(optional)'**
  String get addOptional;

  /// No description provided for @addNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'What was it?'**
  String get addNoteLabel;

  /// No description provided for @addClearDescription.
  ///
  /// In en, this message translates to:
  /// **'Clear description'**
  String get addClearDescription;

  /// No description provided for @addDescriptionCleared.
  ///
  /// In en, this message translates to:
  /// **'Description cleared'**
  String get addDescriptionCleared;

  /// No description provided for @addUsedBefore.
  ///
  /// In en, this message translates to:
  /// **'Used before'**
  String get addUsedBefore;

  /// No description provided for @addUsedBeforeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Descriptions you use often will show here.'**
  String get addUsedBeforeEmpty;

  /// No description provided for @addLoadingUsedBefore.
  ///
  /// In en, this message translates to:
  /// **'Loading descriptions used before'**
  String get addLoadingUsedBefore;

  /// No description provided for @addSuggestion.
  ///
  /// In en, this message translates to:
  /// **'{text}, {category}'**
  String addSuggestion(String text, String category);

  /// No description provided for @addSuggestionsShown.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} used before, under the box} other{{count} used before, under the box}}'**
  String addSuggestionsShown(int count);

  /// No description provided for @addAsLastTime.
  ///
  /// In en, this message translates to:
  /// **'{category}, as last time'**
  String addAsLastTime(String category);

  /// No description provided for @addClearedWords.
  ///
  /// In en, this message translates to:
  /// **'{category} cleared: the words changed'**
  String addClearedWords(String category);

  /// No description provided for @addClearedWithDescription.
  ///
  /// In en, this message translates to:
  /// **'{category} cleared with the description'**
  String addClearedWithDescription(String category);

  /// No description provided for @addUsually.
  ///
  /// In en, this message translates to:
  /// **'{text} is usually {category}.'**
  String addUsually(String text, String category);

  /// No description provided for @addSwitchTo.
  ///
  /// In en, this message translates to:
  /// **'Switch to {category}'**
  String addSwitchTo(String category);

  /// No description provided for @addCharacterLimit.
  ///
  /// In en, this message translates to:
  /// **'That’s the {max}-character limit'**
  String addCharacterLimit(int max);

  /// No description provided for @addCharactersLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} characters left}}'**
  String addCharactersLeft(int count);

  /// No description provided for @addTapToChangeAmount.
  ///
  /// In en, this message translates to:
  /// **'Tap to change the amount'**
  String get addTapToChangeAmount;

  /// No description provided for @addCategories.
  ///
  /// In en, this message translates to:
  /// **'Category, most used first'**
  String get addCategories;

  /// No description provided for @addMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get addMore;

  /// No description provided for @addAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get addAllCategories;

  /// No description provided for @addPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get addPaid;

  /// No description provided for @addPaidNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get addPaidNow;

  /// No description provided for @addPaidLater.
  ///
  /// In en, this message translates to:
  /// **'Pay later'**
  String get addPaidLater;

  /// No description provided for @addMoreDetails.
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get addMoreDetails;

  /// No description provided for @addPreviewLabel.
  ///
  /// In en, this message translates to:
  /// **'What this expense does'**
  String get addPreviewLabel;

  /// No description provided for @addTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get addTomorrow;

  /// No description provided for @addYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get addYesterday;

  /// No description provided for @addSpokenToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get addSpokenToday;

  /// No description provided for @addSpokenYesterday.
  ///
  /// In en, this message translates to:
  /// **'yesterday'**
  String get addSpokenYesterday;

  /// No description provided for @addDateChipLabel.
  ///
  /// In en, this message translates to:
  /// **'Date: {day}. Change date'**
  String addDateChipLabel(String day);

  /// No description provided for @addAmountEmpty.
  ///
  /// In en, this message translates to:
  /// **'Amount, empty'**
  String get addAmountEmpty;

  /// No description provided for @addAmountSpoken.
  ///
  /// In en, this message translates to:
  /// **'Amount {amount}'**
  String addAmountSpoken(String amount);

  /// No description provided for @addSave.
  ///
  /// In en, this message translates to:
  /// **'Add {amount}'**
  String addSave(String amount);

  /// No description provided for @addExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get addExpense;

  /// No description provided for @addWas.
  ///
  /// In en, this message translates to:
  /// **'was {amount}'**
  String addWas(String amount);

  /// No description provided for @addWasOver.
  ///
  /// In en, this message translates to:
  /// **'was {amount} over'**
  String addWasOver(String amount);

  /// No description provided for @addAbout.
  ///
  /// In en, this message translates to:
  /// **'About {amount}'**
  String addAbout(String amount);

  /// No description provided for @addPastToday.
  ///
  /// In en, this message translates to:
  /// **'Past today’s amount.'**
  String get addPastToday;

  /// No description provided for @addThisExpense.
  ///
  /// In en, this message translates to:
  /// **'this expense'**
  String get addThisExpense;

  /// No description provided for @addBackUnder.
  ///
  /// In en, this message translates to:
  /// **'Back within today’s amount.'**
  String get addBackUnder;

  /// No description provided for @addSpokenWords.
  ///
  /// In en, this message translates to:
  /// **'{figure} {words}.'**
  String addSpokenWords(String figure, String words);

  /// No description provided for @addSpokenWordsWas.
  ///
  /// In en, this message translates to:
  /// **'{figure} {words}, {was}.'**
  String addSpokenWordsWas(String figure, String words, String was);

  /// No description provided for @addSpokenTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow, about {amount}'**
  String addSpokenTomorrow(String amount);

  /// No description provided for @addAdded.
  ///
  /// In en, this message translates to:
  /// **'{amount} added'**
  String addAdded(String amount);

  /// No description provided for @addAddedTitled.
  ///
  /// In en, this message translates to:
  /// **'{title} {amount} added'**
  String addAddedTitled(String title, String amount);

  /// Between an added/moved notice and today’s figure (shown bold after it).
  ///
  /// In en, this message translates to:
  /// **'. Left today '**
  String get addThenLeftToday;

  /// No description provided for @addDeleted.
  ///
  /// In en, this message translates to:
  /// **'{amount} deleted'**
  String addDeleted(String amount);

  /// No description provided for @addDeletedTitled.
  ///
  /// In en, this message translates to:
  /// **'{title} {amount} deleted'**
  String addDeletedTitled(String title, String amount);

  /// No description provided for @addDeletedTwo.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second} deleted'**
  String addDeletedTwo(String first, String second);

  /// No description provided for @addDeletedTwoTotal.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second} {total} deleted'**
  String addDeletedTwoTotal(String first, String second, String total);

  /// No description provided for @addDeletedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} expenses deleted}}'**
  String addDeletedCount(int count);

  /// No description provided for @addDeletedCountTotal.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} expenses deleted, {total}}}'**
  String addDeletedCountTotal(int count, String total);

  /// No description provided for @addBackCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} expenses are back}}'**
  String addBackCount(int count);

  /// No description provided for @addBack.
  ///
  /// In en, this message translates to:
  /// **'{amount} is back'**
  String addBack(String amount);

  /// No description provided for @addBackTitled.
  ///
  /// In en, this message translates to:
  /// **'{title} {amount} is back'**
  String addBackTitled(String title, String amount);

  /// No description provided for @addMoved.
  ///
  /// In en, this message translates to:
  /// **'{amount} moved to {to}'**
  String addMoved(String amount, String to);

  /// No description provided for @addMovedTitled.
  ///
  /// In en, this message translates to:
  /// **'{title} {amount} moved to {to}'**
  String addMovedTitled(String title, String amount, String to);

  /// Before the budget’s name (bold) in "To December, 1 – 30 Dec".
  ///
  /// In en, this message translates to:
  /// **'To '**
  String get addSavesToLead;

  /// After the budget’s name in "To December, 1 – 30 Dec".
  ///
  /// In en, this message translates to:
  /// **', {dates}'**
  String addSavesToTail(String dates);

  /// No description provided for @addSavesToSpoken.
  ///
  /// In en, this message translates to:
  /// **'Saves to {budget}, {dates}'**
  String addSavesToSpoken(String budget, String dates);

  /// No description provided for @addChangeBudget.
  ///
  /// In en, this message translates to:
  /// **'Choose another budget'**
  String get addChangeBudget;

  /// No description provided for @addBudgetSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Save to which budget?'**
  String get addBudgetSheetTitle;

  /// No description provided for @addBudgetSheetSub.
  ///
  /// In en, this message translates to:
  /// **'Each budget is worked out on its own. These run today.'**
  String get addBudgetSheetSub;

  /// No description provided for @addEndedOn.
  ///
  /// In en, this message translates to:
  /// **'Your {budget} budget ended on {date}'**
  String addEndedOn(String budget, String date);

  /// No description provided for @addStartNewPeriod.
  ///
  /// In en, this message translates to:
  /// **'Start new budget period'**
  String get addStartNewPeriod;

  /// No description provided for @addToDayIn.
  ///
  /// In en, this message translates to:
  /// **'Add to a {budget} day'**
  String addToDayIn(String budget);

  /// No description provided for @addStartsOn.
  ///
  /// In en, this message translates to:
  /// **'{budget} starts on {date}'**
  String addStartsOn(String budget, String date);

  /// No description provided for @addStartToday.
  ///
  /// In en, this message translates to:
  /// **'Start {budget} today'**
  String addStartToday(String budget);

  /// No description provided for @addAddInstead.
  ///
  /// In en, this message translates to:
  /// **'Add to {budget} instead'**
  String addAddInstead(String budget);

  /// No description provided for @addAddElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Add to another budget instead'**
  String get addAddElsewhere;

  /// No description provided for @addWhereShouldGo.
  ///
  /// In en, this message translates to:
  /// **'Where should {amount} go?'**
  String addWhereShouldGo(String amount);

  /// No description provided for @addAboutADay.
  ///
  /// In en, this message translates to:
  /// **'About {daily} a day, to {date}'**
  String addAboutADay(String daily, String date);

  /// No description provided for @addDateHelp.
  ///
  /// In en, this message translates to:
  /// **'Expense date'**
  String get addDateHelp;

  /// No description provided for @addChooseTab.
  ///
  /// In en, this message translates to:
  /// **'Choose a tab for this purchase.'**
  String get addChooseTab;

  /// No description provided for @addDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this expense?'**
  String get addDiscardTitle;

  /// No description provided for @addDiscardMessage.
  ///
  /// In en, this message translates to:
  /// **'What you entered hasn\'t been saved.'**
  String get addDiscardMessage;

  /// No description provided for @addDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get addDiscard;

  /// No description provided for @addLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load'**
  String get addLoadFailedTitle;

  /// No description provided for @addLoadFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your budget and categories are still on this device. Try again.'**
  String get addLoadFailedMessage;

  /// No description provided for @addLoadingCategories.
  ///
  /// In en, this message translates to:
  /// **'Loading categories'**
  String get addLoadingCategories;

  /// No description provided for @addOnePoint.
  ///
  /// In en, this message translates to:
  /// **'One decimal point only'**
  String get addOnePoint;

  /// No description provided for @addDigitsOnly.
  ///
  /// In en, this message translates to:
  /// **'Digits only'**
  String get addDigitsOnly;

  /// No description provided for @addWholeDigitsAtMost.
  ///
  /// In en, this message translates to:
  /// **'{count} digits at most'**
  String addWholeDigitsAtMost(int count);

  /// No description provided for @addDecimalsAtMost.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} decimals at most}}'**
  String addDecimalsAtMost(int count);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'What stays on this phone'**
  String get settingsPrivacyTitle;

  /// No description provided for @settingsPrivacyWhat.
  ///
  /// In en, this message translates to:
  /// **'Your budgets, expenses, bills and settings are stored only on this device, and everything works without an internet connection.'**
  String get settingsPrivacyWhat;

  /// No description provided for @settingsPrivacyNotes.
  ///
  /// In en, this message translates to:
  /// **'• No account is needed\n• No personal or financial data is collected or sent anywhere\n• The app makes two kinds of network request, and neither carries any of your data: each time it opens, and when you tap \"Check for updates\", it asks GitHub for the latest release version; the currency converter fetches exchange rates from Frankfurter'**
  String get settingsPrivacyNotes;

  /// No description provided for @settingsCurrencyScope.
  ///
  /// In en, this message translates to:
  /// **'Default for new budgets and Pay later tabs'**
  String get settingsCurrencyScope;

  /// No description provided for @settingsCurrencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get settingsCurrencyTitle;

  /// No description provided for @settingsOpenExpenseFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this expense. Try again.'**
  String get settingsOpenExpenseFailed;

  /// No description provided for @settingsMoveExpenseFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t move this expense. Try again.'**
  String get settingsMoveExpenseFailed;

  /// No description provided for @settingsImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import this data file?'**
  String get settingsImportTitle;

  /// No description provided for @settingsImportMessage.
  ///
  /// In en, this message translates to:
  /// **'Its records join yours. Where both have a copy, the newer one is kept.'**
  String get settingsImportMessage;

  /// No description provided for @settingsImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get settingsImport;

  /// No description provided for @settingsLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load settings'**
  String get settingsLoadFailedTitle;

  /// No description provided for @settingsLoadFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your settings are still on this device. Try again in a moment.'**
  String get settingsLoadFailedMessage;

  /// No description provided for @settingsYourData.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get settingsYourData;

  /// No description provided for @settingsCheckRecords.
  ///
  /// In en, this message translates to:
  /// **'Check records for broken links'**
  String get settingsCheckRecords;

  /// No description provided for @settingsBackUp.
  ///
  /// In en, this message translates to:
  /// **'Back up'**
  String get settingsBackUp;

  /// No description provided for @settingsNeverBackedUp.
  ///
  /// In en, this message translates to:
  /// **'Never backed up'**
  String get settingsNeverBackedUp;

  /// No description provided for @settingsLastBackedUp.
  ///
  /// In en, this message translates to:
  /// **'Last backed up {when}'**
  String settingsLastBackedUp(String when);

  /// No description provided for @settingsBackUpSub.
  ///
  /// In en, this message translates to:
  /// **'Everything, in one file you keep'**
  String get settingsBackUpSub;

  /// No description provided for @settingsExport.
  ///
  /// In en, this message translates to:
  /// **'Export all data'**
  String get settingsExport;

  /// No description provided for @settingsExportSub.
  ///
  /// In en, this message translates to:
  /// **'A spreadsheet (CSV) or a data file (JSON)'**
  String get settingsExportSub;

  /// No description provided for @settingsImportOrRestore.
  ///
  /// In en, this message translates to:
  /// **'Import or restore'**
  String get settingsImportOrRestore;

  /// No description provided for @settingsImportOrRestoreSub.
  ///
  /// In en, this message translates to:
  /// **'Add data from a file, or restore a backup'**
  String get settingsImportOrRestoreSub;

  /// No description provided for @settingsReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get settingsReminders;

  /// No description provided for @settingsRemindersToggle.
  ///
  /// In en, this message translates to:
  /// **'Morning and evening reminders'**
  String get settingsRemindersToggle;

  /// No description provided for @settingsRemindersSub.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Safe Spending, then a look back at the day'**
  String get settingsRemindersSub;

  /// No description provided for @settingsMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get settingsMorning;

  /// No description provided for @settingsMorningSub.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Safe Spending for each running budget'**
  String get settingsMorningSub;

  /// No description provided for @settingsEvening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get settingsEvening;

  /// No description provided for @settingsEveningSub.
  ///
  /// In en, this message translates to:
  /// **'A nudge to review the day'**
  String get settingsEveningSub;

  /// No description provided for @settingsLookAndFeel.
  ///
  /// In en, this message translates to:
  /// **'Look and feel'**
  String get settingsLookAndFeel;

  /// No description provided for @settingsThemeAndPalette.
  ///
  /// In en, this message translates to:
  /// **'Theme and palette'**
  String get settingsThemeAndPalette;

  /// No description provided for @settingsThemeValue.
  ///
  /// In en, this message translates to:
  /// **'{theme}, {palette}'**
  String settingsThemeValue(String theme, String palette);

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsVibration.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get settingsVibration;

  /// No description provided for @settingsVibrationSub.
  ///
  /// In en, this message translates to:
  /// **'A light tap when you choose, save or reach the end of a list'**
  String get settingsVibrationSub;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageSystemSub.
  ///
  /// In en, this message translates to:
  /// **'This phone’s language'**
  String get settingsLanguageSystemSub;

  /// No description provided for @settingsLanguageSheetSub.
  ///
  /// In en, this message translates to:
  /// **'Amounts and dates keep their digits.'**
  String get settingsLanguageSheetSub;

  /// No description provided for @settingsLanguageChosen.
  ///
  /// In en, this message translates to:
  /// **'{language}, chosen'**
  String settingsLanguageChosen(String language);

  /// No description provided for @settingsMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get settingsMoney;

  /// No description provided for @settingsCurrencyRow.
  ///
  /// In en, this message translates to:
  /// **'Currency for new budgets'**
  String get settingsCurrencyRow;

  /// No description provided for @settingsCurrencyRowSub.
  ///
  /// In en, this message translates to:
  /// **'And new Pay later tabs'**
  String get settingsCurrencyRowSub;

  /// No description provided for @settingsCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get settingsCategories;

  /// No description provided for @settingsCategoriesSub.
  ///
  /// In en, this message translates to:
  /// **'Add your own, rename or archive'**
  String get settingsCategoriesSub;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get settingsPrivacy;

  /// No description provided for @settingsPrivacyRowSub.
  ///
  /// In en, this message translates to:
  /// **'All of it. None of your data is sent anywhere.'**
  String get settingsPrivacyRowSub;

  /// No description provided for @settingsTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get settingsTools;

  /// No description provided for @settingsConvertLastUsed.
  ///
  /// In en, this message translates to:
  /// **'Last used: {name}'**
  String settingsConvertLastUsed(String name);

  /// No description provided for @settingsConvertSub.
  ///
  /// In en, this message translates to:
  /// **'Any currency, at the day’s reference rate'**
  String get settingsConvertSub;

  /// No description provided for @settingsWidget.
  ///
  /// In en, this message translates to:
  /// **'Home-screen widget'**
  String get settingsWidget;

  /// No description provided for @settingsWidgetAdded.
  ///
  /// In en, this message translates to:
  /// **'On your home screen'**
  String get settingsWidgetAdded;

  /// No description provided for @settingsWidgetNotAdded.
  ///
  /// In en, this message translates to:
  /// **'Not added'**
  String get settingsWidgetNotAdded;

  /// No description provided for @settingsWidgetSub.
  ///
  /// In en, this message translates to:
  /// **'Today’s amount without opening Monivo'**
  String get settingsWidgetSub;

  /// No description provided for @settingsWidgetStepsTitle.
  ///
  /// In en, this message translates to:
  /// **'Add the widget'**
  String get settingsWidgetStepsTitle;

  /// No description provided for @settingsWidgetSteps.
  ///
  /// In en, this message translates to:
  /// **'Touch and hold your home screen, tap Add widget (iPhone: +), find Monivo.'**
  String get settingsWidgetSteps;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @settingsCheckUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get settingsCheckUpdates;

  /// No description provided for @settingsNoReleasePage.
  ///
  /// In en, this message translates to:
  /// **'This update has no release page.'**
  String get settingsNoReleasePage;

  /// No description provided for @settingsReleasePageFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the release page. Try again.'**
  String get settingsReleasePageFailed;

  /// No description provided for @settingsUpdateOut.
  ///
  /// In en, this message translates to:
  /// **'{version} is out. Nothing installs by itself.'**
  String settingsUpdateOut(String version);

  /// No description provided for @settingsCheckingUpdates.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates…'**
  String get settingsCheckingUpdates;

  /// No description provided for @settingsUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get settingsUpToDate;

  /// No description provided for @settingsCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check for updates'**
  String get settingsCheckFailed;

  /// No description provided for @settingsGetVersion.
  ///
  /// In en, this message translates to:
  /// **'Get {version}'**
  String settingsGetVersion(String version);

  /// No description provided for @settingsLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open source licenses'**
  String get settingsLicenses;

  /// No description provided for @settingsAuthenticating.
  ///
  /// In en, this message translates to:
  /// **'Authenticating...'**
  String get settingsAuthenticating;

  /// No description provided for @settingsAppLock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get settingsAppLock;

  /// No description provided for @settingsAppLockNoLock.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint, face or screen lock. This phone has none set up yet.'**
  String get settingsAppLockNoLock;

  /// No description provided for @settingsAppLockSub.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint, face or screen lock. Locks after {seconds} seconds away.'**
  String settingsAppLockSub(int seconds);

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get commonDiscard;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @commonYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get commonYesterday;

  /// No description provided for @commonTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get commonTomorrow;

  /// No description provided for @commonPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get commonPaid;

  /// No description provided for @commonBudget.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get commonBudget;

  /// No description provided for @commonCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get commonCategory;

  /// No description provided for @commonCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get commonCategories;

  /// No description provided for @commonBills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get commonBills;

  /// No description provided for @commonAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get commonAmount;

  /// No description provided for @commonDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get commonDate;

  /// No description provided for @commonNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get commonNote;

  /// No description provided for @commonDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get commonDescription;

  /// No description provided for @commonSpending.
  ///
  /// In en, this message translates to:
  /// **'Spending'**
  String get commonSpending;

  /// No description provided for @commonSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get commonSettings;

  /// No description provided for @commonPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get commonPlan;

  /// No description provided for @commonReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get commonReports;

  /// No description provided for @commonChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get commonChange;

  /// No description provided for @commonNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get commonNotNow;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get commonApply;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get commonAdd;

  /// No description provided for @commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @commonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get commonConfirm;

  /// No description provided for @commonLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get commonLater;

  /// No description provided for @commonKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get commonKeep;

  /// No description provided for @billCategoryRent.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get billCategoryRent;

  /// No description provided for @billCategoryUtilities.
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get billCategoryUtilities;

  /// No description provided for @billCategoryElectricity.
  ///
  /// In en, this message translates to:
  /// **'Electricity'**
  String get billCategoryElectricity;

  /// No description provided for @billCategoryWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get billCategoryWater;

  /// No description provided for @billCategoryInternet.
  ///
  /// In en, this message translates to:
  /// **'Internet'**
  String get billCategoryInternet;

  /// No description provided for @billCategoryPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get billCategoryPhone;

  /// No description provided for @billCategoryEmi.
  ///
  /// In en, this message translates to:
  /// **'EMI'**
  String get billCategoryEmi;

  /// No description provided for @billCategoryInsurance.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get billCategoryInsurance;

  /// No description provided for @billCategorySubscription.
  ///
  /// In en, this message translates to:
  /// **'Subscription'**
  String get billCategorySubscription;

  /// No description provided for @billCategoryEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get billCategoryEducation;

  /// No description provided for @billCategoryHealthcare.
  ///
  /// In en, this message translates to:
  /// **'Healthcare'**
  String get billCategoryHealthcare;

  /// No description provided for @billCategoryGovernment.
  ///
  /// In en, this message translates to:
  /// **'Government'**
  String get billCategoryGovernment;

  /// No description provided for @billCategoryCreditCard.
  ///
  /// In en, this message translates to:
  /// **'Credit Card'**
  String get billCategoryCreditCard;

  /// No description provided for @billCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get billCategoryOther;

  /// No description provided for @repeatOneTime.
  ///
  /// In en, this message translates to:
  /// **'One-time'**
  String get repeatOneTime;

  /// No description provided for @repeatWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get repeatWeekly;

  /// No description provided for @repeatMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get repeatMonthly;

  /// No description provided for @repeatYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get repeatYearly;

  /// No description provided for @billsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get billsFilterAll;

  /// No description provided for @billsFilterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get billsFilterOverdue;

  /// No description provided for @billsFilterDueSoon.
  ///
  /// In en, this message translates to:
  /// **'Due soon'**
  String get billsFilterDueSoon;

  /// No description provided for @billsFilterLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get billsFilterLater;

  /// No description provided for @billsFilterPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get billsFilterPaid;

  /// No description provided for @billsFilterRecurring.
  ///
  /// In en, this message translates to:
  /// **'Recurring'**
  String get billsFilterRecurring;

  /// No description provided for @billsFilterNotLinked.
  ///
  /// In en, this message translates to:
  /// **'Not linked'**
  String get billsFilterNotLinked;

  /// No description provided for @billStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get billStatusPaid;

  /// No description provided for @billStatusOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get billStatusOverdue;

  /// No description provided for @billStatusDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get billStatusDueToday;

  /// No description provided for @billStatusUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get billStatusUpcoming;

  /// No description provided for @billDueDateRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a due date.'**
  String get billDueDateRequired;

  /// No description provided for @billIntervalTooSmall.
  ///
  /// In en, this message translates to:
  /// **'Recurrence interval must be at least 1'**
  String get billIntervalTooSmall;

  /// No description provided for @billReminderOffsetNegative.
  ///
  /// In en, this message translates to:
  /// **'Reminder offset cannot be negative'**
  String get billReminderOffsetNegative;

  /// No description provided for @billNotFound.
  ///
  /// In en, this message translates to:
  /// **'Bill not found'**
  String get billNotFound;

  /// No description provided for @billIdEmpty.
  ///
  /// In en, this message translates to:
  /// **'Bill id cannot be empty'**
  String get billIdEmpty;

  /// No description provided for @billBudgetNotFound.
  ///
  /// In en, this message translates to:
  /// **'Budget not found'**
  String get billBudgetNotFound;

  /// No description provided for @billAlreadyPaid.
  ///
  /// In en, this message translates to:
  /// **'This bill is already paid'**
  String get billAlreadyPaid;

  /// No description provided for @billAmountAboveZero.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero'**
  String get billAmountAboveZero;

  /// No description provided for @billPaymentAfterToday.
  ///
  /// In en, this message translates to:
  /// **'A payment can\'t be dated after today'**
  String get billPaymentAfterToday;

  /// No description provided for @billNoRunningBudgetIn.
  ///
  /// In en, this message translates to:
  /// **'No running budget in {currency} to record this payment'**
  String billNoRunningBudgetIn(String currency);

  /// The note of the expense a bill payment records (saved with it).
  ///
  /// In en, this message translates to:
  /// **'Bill: {title}'**
  String billExpenseNote(String title);

  /// No description provided for @billReminderChannelName.
  ///
  /// In en, this message translates to:
  /// **'Bill Reminders'**
  String get billReminderChannelName;

  /// No description provided for @billReminderChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Reminders for upcoming and overdue bills'**
  String get billReminderChannelDescription;

  /// No description provided for @billMarkPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark paid'**
  String get billMarkPaid;

  /// No description provided for @billReminderDueTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Bill due today'**
  String get billReminderDueTodayTitle;

  /// No description provided for @billReminderDueTodayBody.
  ///
  /// In en, this message translates to:
  /// **'Your {title} bill of {amount} is due today.'**
  String billReminderDueTodayBody(String title, String amount);

  /// No description provided for @billReminderDueTomorrowTitle.
  ///
  /// In en, this message translates to:
  /// **'Bill due tomorrow'**
  String get billReminderDueTomorrowTitle;

  /// No description provided for @billReminderDueTomorrowBody.
  ///
  /// In en, this message translates to:
  /// **'{title} bill of {amount} is due tomorrow.'**
  String billReminderDueTomorrowBody(String title, String amount);

  /// No description provided for @billReminderUpcomingTitle.
  ///
  /// In en, this message translates to:
  /// **'Upcoming bill'**
  String get billReminderUpcomingTitle;

  /// No description provided for @billReminderUpcomingBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{title} bill of {amount} is due in {count} days.}}'**
  String billReminderUpcomingBody(int count, String title, String amount);

  /// No description provided for @billAdded.
  ///
  /// In en, this message translates to:
  /// **'Bill added'**
  String get billAdded;

  /// No description provided for @billUpdated.
  ///
  /// In en, this message translates to:
  /// **'Bill updated'**
  String get billUpdated;

  /// No description provided for @billDeleted.
  ///
  /// In en, this message translates to:
  /// **'Bill deleted'**
  String get billDeleted;

  /// No description provided for @billMarkedPaid.
  ///
  /// In en, this message translates to:
  /// **'Bill marked as paid'**
  String get billMarkedPaid;

  /// No description provided for @billMarkedUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Bill marked as unpaid'**
  String get billMarkedUnpaid;

  /// No description provided for @billSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the bill. Try again.'**
  String get billSaveFailed;

  /// No description provided for @billSaveChangesFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your changes. Try again.'**
  String get billSaveChangesFailed;

  /// No description provided for @billDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the bill. Try again.'**
  String get billDeleteFailed;

  /// No description provided for @billMarkPaidFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t mark the bill as paid. Try again.'**
  String get billMarkPaidFailed;

  /// No description provided for @billPayFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t pay the bill. Try again.'**
  String get billPayFailed;

  /// No description provided for @billMarkUnpaidFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t mark the bill as unpaid. Try again.'**
  String get billMarkUnpaidFailed;

  /// No description provided for @billUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t undo that. Try again.'**
  String get billUndoFailed;

  /// No description provided for @billsLoadFailedRetry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your bills. Try again.'**
  String get billsLoadFailedRetry;

  /// No description provided for @billOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this bill. Try again.'**
  String get billOpenFailed;

  /// No description provided for @billAddedStaysUnpaid.
  ///
  /// In en, this message translates to:
  /// **'{amount} added to {budget}. {title} stays unpaid.'**
  String billAddedStaysUnpaid(String amount, String budget, String title);

  /// No description provided for @billMarkedPaidExpenseAdded.
  ///
  /// In en, this message translates to:
  /// **'Marked paid. Expense added to {budget}.'**
  String billMarkedPaidExpenseAdded(String budget);

  /// Starts an Undo notice; today’s figure (bold) follows the space.
  ///
  /// In en, this message translates to:
  /// **'{title} {amount} added. '**
  String billAmountAddedHead(String title, String amount);

  /// Starts an Undo notice; today’s figure (bold) follows the space.
  ///
  /// In en, this message translates to:
  /// **'{title} paid, {amount}. '**
  String billPaidHead(String title, String amount);

  /// After the bold figure in a payment notice: “left today.”
  ///
  /// In en, this message translates to:
  /// **'{words}.'**
  String billPaidNoticeWords(String words);

  /// No description provided for @billIsBack.
  ///
  /// In en, this message translates to:
  /// **'{title} is back'**
  String billIsBack(String title);

  /// No description provided for @billPaymentUndone.
  ///
  /// In en, this message translates to:
  /// **'Payment undone'**
  String get billPaymentUndone;

  /// No description provided for @billDeletedSinceReminder.
  ///
  /// In en, this message translates to:
  /// **'This bill was deleted.'**
  String get billDeletedSinceReminder;

  /// No description provided for @categoryNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Name cannot be empty'**
  String get categoryNameEmpty;

  /// No description provided for @categoryNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Name must be {count} characters or fewer}}'**
  String categoryNameTooLong(int count);

  /// No description provided for @categoryChooseIcon.
  ///
  /// In en, this message translates to:
  /// **'Choose an icon'**
  String get categoryChooseIcon;

  /// No description provided for @categoryUnknownIcon.
  ///
  /// In en, this message translates to:
  /// **'Unknown icon'**
  String get categoryUnknownIcon;

  /// No description provided for @categoryChooseColour.
  ///
  /// In en, this message translates to:
  /// **'Choose a colour'**
  String get categoryChooseColour;

  /// No description provided for @categoryColourFormat.
  ///
  /// In en, this message translates to:
  /// **'Colour must be #RRGGBB'**
  String get categoryColourFormat;

  /// No description provided for @categoryNotFound.
  ///
  /// In en, this message translates to:
  /// **'Category not found'**
  String get categoryNotFound;

  /// No description provided for @categoryBuiltInNoDelete.
  ///
  /// In en, this message translates to:
  /// **'Built-in categories can be archived but not deleted'**
  String get categoryBuiltInNoDelete;

  /// No description provided for @categoryNameTaken.
  ///
  /// In en, this message translates to:
  /// **'A category with this name already exists'**
  String get categoryNameTaken;

  /// No description provided for @categoryKeepOne.
  ///
  /// In en, this message translates to:
  /// **'Keep at least one category available'**
  String get categoryKeepOne;

  /// No description provided for @categoryAddedNamed.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" added'**
  String categoryAddedNamed(String name);

  /// No description provided for @categoryUpdatedNamed.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" updated'**
  String categoryUpdatedNamed(String name);

  /// No description provided for @categoryArchivedQuoted.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" archived'**
  String categoryArchivedQuoted(String name);

  /// No description provided for @categoryUnarchived.
  ///
  /// In en, this message translates to:
  /// **'{name} unarchived'**
  String categoryUnarchived(String name);

  /// No description provided for @categoryArchived.
  ///
  /// In en, this message translates to:
  /// **'{name} archived'**
  String categoryArchived(String name);

  /// No description provided for @categoryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Category deleted'**
  String get categoryDeleted;

  /// No description provided for @categorySaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the category. Try again.'**
  String get categorySaveFailed;

  /// No description provided for @categoryChangeFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t change the category. Try again.'**
  String get categoryChangeFailed;

  /// No description provided for @categoryDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the category. Try again.'**
  String get categoryDeleteFailed;

  /// No description provided for @categoriesLoadFailedRetry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your categories. Try again.'**
  String get categoriesLoadFailedRetry;

  /// No description provided for @billNotLinked.
  ///
  /// In en, this message translates to:
  /// **'Not linked'**
  String get billNotLinked;

  /// No description provided for @billPickerHelper.
  ///
  /// In en, this message translates to:
  /// **'Set aside from this budget until it\'s paid'**
  String get billPickerHelper;

  /// No description provided for @billBudgetArchived.
  ///
  /// In en, this message translates to:
  /// **'{name} · archived'**
  String billBudgetArchived(String name);

  /// No description provided for @billBudgetEnded.
  ///
  /// In en, this message translates to:
  /// **'{name} · ended'**
  String billBudgetEnded(String name);

  /// No description provided for @billsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} bill} other{{count} bills}}'**
  String billsCount(int count);

  /// No description provided for @billsAmountUnpaid.
  ///
  /// In en, this message translates to:
  /// **'{amount} unpaid'**
  String billsAmountUnpaid(String amount);

  /// No description provided for @billsAmountPaid.
  ///
  /// In en, this message translates to:
  /// **'{amount} paid'**
  String billsAmountPaid(String amount);

  /// No description provided for @billPaidDate.
  ///
  /// In en, this message translates to:
  /// **'Paid {date}'**
  String billPaidDate(String date);

  /// No description provided for @billPaidToday.
  ///
  /// In en, this message translates to:
  /// **'Paid today'**
  String get billPaidToday;

  /// No description provided for @billDaysOverdue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day overdue} other{{count} days overdue}}'**
  String billDaysOverdue(int count);

  /// No description provided for @billDueTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Due tomorrow'**
  String get billDueTomorrow;

  /// No description provided for @billDueInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Due in {count} days}}'**
  String billDueInDays(int count);

  /// No description provided for @billDueInWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Due in {count} weeks}}'**
  String billDueInWeeks(int count);

  /// No description provided for @billDueOn.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String billDueOn(String date);

  /// No description provided for @billRowSetAside.
  ///
  /// In en, this message translates to:
  /// **'set aside'**
  String get billRowSetAside;

  /// No description provided for @billRowNotLinked.
  ///
  /// In en, this message translates to:
  /// **'not linked'**
  String get billRowNotLinked;

  /// No description provided for @billRowLinked.
  ///
  /// In en, this message translates to:
  /// **'linked'**
  String get billRowLinked;

  /// No description provided for @billRowNotSetAside.
  ///
  /// In en, this message translates to:
  /// **'not set aside'**
  String get billRowNotSetAside;

  /// No description provided for @billOverdueSince.
  ///
  /// In en, this message translates to:
  /// **'Overdue since {day}'**
  String billOverdueSince(String day);

  /// No description provided for @billTodayDay.
  ///
  /// In en, this message translates to:
  /// **'Today, {day}'**
  String billTodayDay(String day);

  /// No description provided for @billTomorrowDay.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow, {day}'**
  String billTomorrowDay(String day);

  /// No description provided for @billDayInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{day}, in {count} days}}'**
  String billDayInDays(int count, String day);

  /// No description provided for @billRowSpoken.
  ///
  /// In en, this message translates to:
  /// **'{title}, {amount}, {when}. Open bill'**
  String billRowSpoken(String title, String amount, String when);

  /// No description provided for @billRowSpokenWord.
  ///
  /// In en, this message translates to:
  /// **'{title}, {amount}, {when}, {word}. Open bill'**
  String billRowSpokenWord(
    String title,
    String amount,
    String when,
    String word,
  );

  /// No description provided for @billMarkPaidSpoken.
  ///
  /// In en, this message translates to:
  /// **'Mark paid: {title}, {amount}'**
  String billMarkPaidSpoken(String title, String amount);

  /// No description provided for @billMarkPaidTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark as paid?'**
  String get billMarkPaidTitle;

  /// repeat is weekly, monthly or yearly.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be marked paid and its due date moves to the next {repeat, select, weekly{weekly} monthly{monthly} yearly{yearly} other{one-time}} occurrence.'**
  String billMarkPaidRepeats(String title, String repeat);

  /// No description provided for @billMarkPaidOnce.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will be marked as paid.'**
  String billMarkPaidOnce(String title);

  /// repeat is weekly, monthly or yearly.
  ///
  /// In en, this message translates to:
  /// **'Its due date moves to the next {repeat, select, weekly{weekly} monthly{monthly} yearly{yearly} other{one-time}} occurrence.'**
  String billDueMovesNext(String repeat);

  /// No description provided for @billPaidOutsideTitle.
  ///
  /// In en, this message translates to:
  /// **'Paid outside {name}?'**
  String billPaidOutsideTitle(String name);

  /// No description provided for @billPaidOutsideMessage.
  ///
  /// In en, this message translates to:
  /// **'{title} won\'t be recorded as an expense. Use this only if the {amount} didn\'t come from {name}.'**
  String billPaidOutsideMessage(String title, String amount, String name);

  /// No description provided for @billPaidOutsideFallback.
  ///
  /// In en, this message translates to:
  /// **'Free to spend goes up by {amount} and today\'s amount rises with it.'**
  String billPaidOutsideFallback(String amount);

  /// No description provided for @billFreeToSpend.
  ///
  /// In en, this message translates to:
  /// **'Free to spend'**
  String get billFreeToSpend;

  /// No description provided for @billTodaysAmount.
  ///
  /// In en, this message translates to:
  /// **'Today’s amount'**
  String get billTodaysAmount;

  /// No description provided for @billNextDue.
  ///
  /// In en, this message translates to:
  /// **'Next due'**
  String get billNextDue;

  /// No description provided for @billNextDueOn.
  ///
  /// In en, this message translates to:
  /// **'Next due {day}'**
  String billNextDueOn(String day);

  /// No description provided for @billFactUnchanged.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}, unchanged'**
  String billFactUnchanged(String label, String value);

  /// No description provided for @billFactFromTo.
  ///
  /// In en, this message translates to:
  /// **'{label}: from {from} to {to}'**
  String billFactFromTo(String label, String from, String to);

  /// No description provided for @billMarkUnpaidTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark unpaid?'**
  String get billMarkUnpaidTitle;

  /// No description provided for @billMarkUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Mark unpaid'**
  String get billMarkUnpaid;

  /// No description provided for @billUnpaidUnknown.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will go back to unpaid. Any expense recorded when it was marked paid will be deleted.'**
  String billUnpaidUnknown(String title);

  /// No description provided for @billUnpaidKeeps.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will go back to unpaid. Expenses already recorded for it are kept.'**
  String billUnpaidKeeps(String title);

  /// No description provided for @billUnpaidOne.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" will go back to unpaid and the expense \"{note}\" ({amount}, {date}) recorded for it will be deleted.'**
  String billUnpaidOne(String title, String note, String amount, String date);

  /// No description provided for @billUnpaidMany.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{\"{title}\" will go back to unpaid and the {count} expenses recorded for it ({amount}) will be deleted.}}'**
  String billUnpaidMany(int count, String title, String amount);

  /// No description provided for @billTitle.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get billTitle;

  /// No description provided for @billEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit bill'**
  String get billEditTooltip;

  /// No description provided for @billBackToBillsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Back to Bills'**
  String get billBackToBillsTooltip;

  /// No description provided for @billBudgetGone.
  ///
  /// In en, this message translates to:
  /// **'A budget that no longer exists'**
  String get billBudgetGone;

  /// No description provided for @billBudgetUnnamed.
  ///
  /// In en, this message translates to:
  /// **'A budget'**
  String get billBudgetUnnamed;

  /// No description provided for @billDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this bill?'**
  String get billDeleteTitle;

  /// No description provided for @billDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" and its scheduled reminders will be removed. Expenses you already recorded are kept.'**
  String billDeleteMessage(String title);

  /// No description provided for @billUpdatedShort.
  ///
  /// In en, this message translates to:
  /// **'Updated'**
  String get billUpdatedShort;

  /// No description provided for @billFinishFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t finish that. Try again.'**
  String get billFinishFailed;

  /// No description provided for @billOpenFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this bill'**
  String get billOpenFailedTitle;

  /// No description provided for @billOpenFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'It\'s still on this device. Try again in a moment.'**
  String get billOpenFailedMessage;

  /// No description provided for @billMayBeDeleted.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted.'**
  String get billMayBeDeleted;

  /// No description provided for @billBackToBills.
  ///
  /// In en, this message translates to:
  /// **'Back to bills'**
  String get billBackToBills;

  /// No description provided for @billEffectNoExpense.
  ///
  /// In en, this message translates to:
  /// **'Marked paid, no expense recorded'**
  String get billEffectNoExpense;

  /// No description provided for @billEffectToday.
  ///
  /// In en, this message translates to:
  /// **'Came out of today: {figure} {words}'**
  String billEffectToday(String figure, String words);

  /// No description provided for @billEffectFromSetAside.
  ///
  /// In en, this message translates to:
  /// **'From what {budget} set aside'**
  String billEffectFromSetAside(String budget);

  /// No description provided for @billEffectFromSetAsideStays.
  ///
  /// In en, this message translates to:
  /// **'From what {budget} set aside. Today’s amount stays {amount}.'**
  String billEffectFromSetAsideStays(String budget, String amount);

  /// No description provided for @billEffectRecordedIn.
  ///
  /// In en, this message translates to:
  /// **'Recorded in {budget}'**
  String billEffectRecordedIn(String budget);

  /// No description provided for @billThenDate.
  ///
  /// In en, this message translates to:
  /// **'Then {date}'**
  String billThenDate(String date);

  /// No description provided for @billThenWords.
  ///
  /// In en, this message translates to:
  /// **'The next one appears when this is paid'**
  String get billThenWords;

  /// No description provided for @repeatOneTimeWord.
  ///
  /// In en, this message translates to:
  /// **'one-time'**
  String get repeatOneTimeWord;

  /// No description provided for @repeatWeeklyWord.
  ///
  /// In en, this message translates to:
  /// **'weekly'**
  String get repeatWeeklyWord;

  /// No description provided for @repeatMonthlyWord.
  ///
  /// In en, this message translates to:
  /// **'monthly'**
  String get repeatMonthlyWord;

  /// No description provided for @repeatYearlyWord.
  ///
  /// In en, this message translates to:
  /// **'yearly'**
  String get repeatYearlyWord;

  /// No description provided for @repeatEveryWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{every {count} weeks}}'**
  String repeatEveryWeeks(int count);

  /// No description provided for @repeatEveryMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{every {count} months}}'**
  String repeatEveryMonths(int count);

  /// No description provided for @repeatEveryYears.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{every {count} years}}'**
  String repeatEveryYears(int count);

  /// No description provided for @billDetailsSub.
  ///
  /// In en, this message translates to:
  /// **'{category}, {repeats}'**
  String billDetailsSub(String category, String repeats);

  /// No description provided for @billDetailsSubFrom.
  ///
  /// In en, this message translates to:
  /// **'{category}, {repeats} from {budget}'**
  String billDetailsSubFrom(String category, String repeats, String budget);

  /// No description provided for @billNotLinkedNotSetAside.
  ///
  /// In en, this message translates to:
  /// **'Not linked, so not set aside'**
  String get billNotLinkedNotSetAside;

  /// No description provided for @billDueAfterBudgetEnds.
  ///
  /// In en, this message translates to:
  /// **'Due after {budget} ends, so not set aside yet'**
  String billDueAfterBudgetEnds(String budget);

  /// No description provided for @billNotSetAside.
  ///
  /// In en, this message translates to:
  /// **'Not set aside'**
  String get billNotSetAside;

  /// No description provided for @billLineLabel.
  ///
  /// In en, this message translates to:
  /// **'Payments and the next due date'**
  String get billLineLabel;

  /// No description provided for @billHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load payment history.'**
  String get billHistoryFailed;

  /// No description provided for @billSetAsideUntilPaid.
  ///
  /// In en, this message translates to:
  /// **'Set aside from {budget} until it’s paid'**
  String billSetAsideUntilPaid(String budget);

  /// No description provided for @billNothingMoreDue.
  ///
  /// In en, this message translates to:
  /// **'Nothing more due'**
  String get billNothingMoreDue;

  /// No description provided for @billOneTimeBill.
  ///
  /// In en, this message translates to:
  /// **'A one-time bill'**
  String get billOneTimeBill;

  /// No description provided for @billPaidFrom.
  ///
  /// In en, this message translates to:
  /// **'Paid from'**
  String get billPaidFrom;

  /// No description provided for @billDueTime.
  ///
  /// In en, this message translates to:
  /// **'Due time'**
  String get billDueTime;

  /// No description provided for @billTheDefault.
  ///
  /// In en, this message translates to:
  /// **'the default'**
  String get billTheDefault;

  /// No description provided for @billReminder.
  ///
  /// In en, this message translates to:
  /// **'Reminder'**
  String get billReminder;

  /// No description provided for @billOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get billOff;

  /// No description provided for @billOnDueDate.
  ///
  /// In en, this message translates to:
  /// **'On the due date'**
  String get billOnDueDate;

  /// No description provided for @billDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day before} other{{count} days before}}'**
  String billDaysBefore(int count);

  /// No description provided for @billDeleteBill.
  ///
  /// In en, this message translates to:
  /// **'Delete bill'**
  String get billDeleteBill;

  /// No description provided for @billAddedOn.
  ///
  /// In en, this message translates to:
  /// **'Added {date}'**
  String billAddedOn(String date);

  /// No description provided for @billDueDayToday.
  ///
  /// In en, this message translates to:
  /// **'Due {day}, today'**
  String billDueDayToday(String day);

  /// No description provided for @billDueDayTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Due {day}, tomorrow'**
  String billDueDayTomorrow(String day);

  /// No description provided for @billDueDayInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Due {day}, in {count} days}}'**
  String billDueDayInDays(int count, String day);

  /// No description provided for @billPaidOutsideThisBudget.
  ///
  /// In en, this message translates to:
  /// **'Paid outside this budget'**
  String get billPaidOutsideThisBudget;

  /// No description provided for @billMarkPaidNoExpense.
  ///
  /// In en, this message translates to:
  /// **'Mark paid without an expense'**
  String get billMarkPaidNoExpense;

  /// No description provided for @billEarlierPayments.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} earlier payment} other{{count} earlier payments}}'**
  String billEarlierPayments(int count);

  /// No description provided for @billSinceDate.
  ///
  /// In en, this message translates to:
  /// **'Since {date}'**
  String billSinceDate(String date);

  /// No description provided for @billPayNoBudgetReason.
  ///
  /// In en, this message translates to:
  /// **'No running budget in {currency} can record it as an expense, so it\'s marked paid without one.'**
  String billPayNoBudgetReason(String currency);

  /// No description provided for @billPayTodayLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String billPayTodayLeft(String amount);

  /// No description provided for @billPayTodayOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} over'**
  String billPayTodayOver(String amount);

  /// No description provided for @billPaidOnHelp.
  ///
  /// In en, this message translates to:
  /// **'Paid on'**
  String get billPaidOnHelp;

  /// No description provided for @billPayNoBudgetCovers.
  ///
  /// In en, this message translates to:
  /// **'No budget in {currency} covers {day}. Pick another day.'**
  String billPayNoBudgetCovers(String currency, String day);

  /// No description provided for @billPayEnterAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter the amount paid.'**
  String get billPayEnterAmount;

  /// No description provided for @billPayTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That amount is too large.'**
  String get billPayTooLarge;

  /// No description provided for @billPayRecordFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t record it. Try again.'**
  String get billPayRecordFailed;

  /// No description provided for @billPayAddExpenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Add an expense'**
  String get billPayAddExpenseTitle;

  /// No description provided for @billPayTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay {title}'**
  String billPayTitle(String title);

  /// No description provided for @billPayRecordsAsExpense.
  ///
  /// In en, this message translates to:
  /// **'Records {amount} as an expense'**
  String billPayRecordsAsExpense(String amount);

  /// No description provided for @billStaysUnpaid.
  ///
  /// In en, this message translates to:
  /// **'{title} stays unpaid.'**
  String billStaysUnpaid(String title);

  /// No description provided for @billStaysUnpaidSetAside.
  ///
  /// In en, this message translates to:
  /// **'{title} stays unpaid and set aside.'**
  String billStaysUnpaidSetAside(String title);

  /// No description provided for @billStaysUnpaidOverdue.
  ///
  /// In en, this message translates to:
  /// **'{title} stays unpaid and overdue.'**
  String billStaysUnpaidOverdue(String title);

  /// No description provided for @billPayInstead.
  ///
  /// In en, this message translates to:
  /// **'Pay {title} instead'**
  String billPayInstead(String title);

  /// No description provided for @billPaysOverdueSince.
  ///
  /// In en, this message translates to:
  /// **'Pays {title}, overdue since {day}'**
  String billPaysOverdueSince(String title, String day);

  /// No description provided for @billPaysDue.
  ///
  /// In en, this message translates to:
  /// **'Pays {title}, due {day}'**
  String billPaysDue(String title, String day);

  /// No description provided for @billSetAsideIn.
  ///
  /// In en, this message translates to:
  /// **'Set aside in {budget} · {amount}'**
  String billSetAsideIn(String budget, String amount);

  /// No description provided for @billNotLinkedToBudget.
  ///
  /// In en, this message translates to:
  /// **'Not linked to a budget, so not set aside'**
  String get billNotLinkedToBudget;

  /// No description provided for @billLinkedNotSetAside.
  ///
  /// In en, this message translates to:
  /// **'Linked to {budget}, but not set aside there'**
  String billLinkedNotSetAside(String budget);

  /// No description provided for @billRecordPlainInstead.
  ///
  /// In en, this message translates to:
  /// **'Record as a plain expense instead'**
  String get billRecordPlainInstead;

  /// No description provided for @billThenPlainSpending.
  ///
  /// In en, this message translates to:
  /// **'{amount} is then plain spending; {stays}'**
  String billThenPlainSpending(String amount, String stays);

  /// No description provided for @billThenOutOfToday.
  ///
  /// In en, this message translates to:
  /// **'{amount} then comes out of today ({today}); {stays}'**
  String billThenOutOfToday(String amount, String today, String stays);

  /// No description provided for @billFromPlain.
  ///
  /// In en, this message translates to:
  /// **'as plain spending'**
  String get billFromPlain;

  /// No description provided for @billFromWhereSetAside.
  ///
  /// In en, this message translates to:
  /// **'where it’s set aside'**
  String get billFromWhereSetAside;

  /// No description provided for @billFromNotLinked.
  ///
  /// In en, this message translates to:
  /// **'not linked, so not set aside'**
  String get billFromNotLinked;

  /// No description provided for @billFromNotSetAsideThere.
  ///
  /// In en, this message translates to:
  /// **'not set aside there'**
  String get billFromNotSetAsideThere;

  /// No description provided for @billFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get billFrom;

  /// No description provided for @billChangeBudget.
  ///
  /// In en, this message translates to:
  /// **'Change budget'**
  String get billChangeBudget;

  /// No description provided for @billNoteSetAsideSame.
  ///
  /// In en, this message translates to:
  /// **'Paid from what {budget} set aside, so today’s amount stays {today}.'**
  String billNoteSetAsideSame(String budget, String today);

  /// No description provided for @billNoteMore.
  ///
  /// In en, this message translates to:
  /// **'The whole {amount} comes out of {budget}. Only the extra {extra} lowers today’s amount: {today}, was {was}.'**
  String billNoteMore(
    String amount,
    String budget,
    String extra,
    String today,
    String was,
  );

  /// No description provided for @billNoteLess.
  ///
  /// In en, this message translates to:
  /// **'The whole {amount} comes out of {budget}. The {spare} not needed raises today’s amount: {today}, was {was}.'**
  String billNoteLess(
    String amount,
    String budget,
    String spare,
    String today,
    String was,
  );

  /// No description provided for @billNotePastDay.
  ///
  /// In en, this message translates to:
  /// **'Paid on {day}, so it counts in {budget}’s spending but not in today’s: today’s amount is {today}.'**
  String billNotePastDay(String day, String budget, String today);

  /// After the bold figure: “left today, unchanged…”.
  ///
  /// In en, this message translates to:
  /// **'{words}, unchanged: it was set aside'**
  String billEffectUnchangedTail(String words);

  /// Before the bold figure.
  ///
  /// In en, this message translates to:
  /// **'{amount} more than set aside · '**
  String billEffectMore(String amount);

  /// Before the bold figure.
  ///
  /// In en, this message translates to:
  /// **'{amount} less than set aside · '**
  String billEffectLess(String amount);

  /// After the bold figure.
  ///
  /// In en, this message translates to:
  /// **'{words}: a plain expense'**
  String billEffectWhyPlain(String words);

  /// After the bold figure.
  ///
  /// In en, this message translates to:
  /// **'{words}: {title} isn’t linked'**
  String billEffectWhyNotLinked(String words, String title);

  /// After the bold figure.
  ///
  /// In en, this message translates to:
  /// **'{words}: not set aside in {budget}'**
  String billEffectWhyNotSetAside(String words, String budget);

  /// No description provided for @billPayAddAmount.
  ///
  /// In en, this message translates to:
  /// **'Add {amount}'**
  String billPayAddAmount(String amount);

  /// No description provided for @billPayMarkPaidAmount.
  ///
  /// In en, this message translates to:
  /// **'Mark paid {amount}'**
  String billPayMarkPaidAmount(String amount);

  /// No description provided for @billPayAmountChange.
  ///
  /// In en, this message translates to:
  /// **'{amount}. Change amount'**
  String billPayAmountChange(String amount);

  /// No description provided for @billPayTapToChange.
  ///
  /// In en, this message translates to:
  /// **'tap to change'**
  String get billPayTapToChange;

  /// No description provided for @billPreviewSpokenUnchanged.
  ///
  /// In en, this message translates to:
  /// **'What this payment does: {figure} {words}, unchanged.'**
  String billPreviewSpokenUnchanged(String figure, String words);

  /// No description provided for @billPreviewSpokenWas.
  ///
  /// In en, this message translates to:
  /// **'What this payment does: {figure} {words}, {was}.'**
  String billPreviewSpokenWas(String figure, String words, String was);

  /// No description provided for @billPreviewSpokenTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow, {about}.'**
  String billPreviewSpokenTomorrow(String about);

  /// No description provided for @billUnchanged.
  ///
  /// In en, this message translates to:
  /// **'unchanged'**
  String get billUnchanged;

  /// No description provided for @billThisPayment.
  ///
  /// In en, this message translates to:
  /// **'this payment'**
  String get billThisPayment;

  /// No description provided for @billNoteFromTodayPlain.
  ///
  /// In en, this message translates to:
  /// **'As it’s a plain expense, it comes out of today like any expense.'**
  String get billNoteFromTodayPlain;

  /// No description provided for @billNoteFromTodayNotLinked.
  ///
  /// In en, this message translates to:
  /// **'As {title} isn’t linked, it comes out of today like any expense.'**
  String billNoteFromTodayNotLinked(String title);

  /// No description provided for @billNoteFromTodayNotSetAside.
  ///
  /// In en, this message translates to:
  /// **'As {budget} didn’t set it aside, it comes out of today like any expense.'**
  String billNoteFromTodayNotSetAside(String budget);

  /// No description provided for @billPayFrom.
  ///
  /// In en, this message translates to:
  /// **'Pay from'**
  String get billPayFrom;

  /// No description provided for @billPayFromSetAside.
  ///
  /// In en, this message translates to:
  /// **'Where it’s set aside. Today’s amount only moves if you paid a different amount.'**
  String get billPayFromSetAside;

  /// No description provided for @billPayFromNotSetAside.
  ///
  /// In en, this message translates to:
  /// **'Not set aside there, so it counts as {budget}’s spending.'**
  String billPayFromNotSetAside(String budget);

  /// No description provided for @billsInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Bills & reminders'**
  String get billsInfoTitle;

  /// No description provided for @billsInfoWhat.
  ///
  /// In en, this message translates to:
  /// **'Payments you want to remember, such as rent, utilities or subscriptions. Link a bill to a budget and its amount is set aside from that budget until it\'s paid.'**
  String get billsInfoWhat;

  /// No description provided for @billsInfoHow.
  ///
  /// In en, this message translates to:
  /// **'Bills are listed by when they are due against your active budget:\nDue by its end: unpaid bills due on or before the day it ends, overdue ones first. The line under the heading adds up what is set aside and what isn\'t, per currency.\nAfter it: unpaid bills due after it ends. A budget only sets aside what is due within its dates, so these are not set aside yet.\nPaid: bills marked paid.\n\nEach bill says in words whether it is set aside, linked or not linked.'**
  String get billsInfoHow;

  /// No description provided for @billsInfoNotes.
  ///
  /// In en, this message translates to:
  /// **'• A bill due today is not overdue; it becomes overdue from the next day\n• Bills due within the next 7 days, and overdue ones, carry Mark paid. Paying a bill records it as an expense, like adding one: paid from the budget that set it aside, today\'s amount stays as it was unless you paid a different amount\n• Marking a recurring bill as paid moves its due date to the next occurrence\n• Right after a bill is marked paid or deleted, Undo puts it back as it was, and removes the expense the payment recorded\n• Reminders are optional per bill: a notification on the due date or a set number of days before. Notifications must be allowed on your device'**
  String get billsInfoNotes;

  /// No description provided for @billsLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your bills'**
  String get billsLoadFailedTitle;

  /// No description provided for @billsLoadFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your bills are still on this device. Try again in a moment.'**
  String get billsLoadFailedMessage;

  /// No description provided for @billsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No bills yet'**
  String get billsEmptyTitle;

  /// No description provided for @billsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add rent, utilities, subscriptions and other payments. New bills are linked to your active budget, so they are set aside before today\'s amount is worked out.'**
  String get billsEmptyMessage;

  /// No description provided for @billsNewBill.
  ///
  /// In en, this message translates to:
  /// **'New bill'**
  String get billsNewBill;

  /// No description provided for @billsAddBill.
  ///
  /// In en, this message translates to:
  /// **'Add bill'**
  String get billsAddBill;

  /// No description provided for @billsAddBillTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add a new bill'**
  String get billsAddBillTooltip;

  /// No description provided for @billsNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching bills'**
  String get billsNoMatchTitle;

  /// No description provided for @billsNoMatchMessage.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches \"{query}\".'**
  String billsNoMatchMessage(String query);

  /// No description provided for @billsClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get billsClearSearch;

  /// No description provided for @billsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search bills'**
  String get billsSearch;

  /// No description provided for @billsCloseSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get billsCloseSearch;

  /// No description provided for @billsSearchCount.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{shown} of {total} bill matches “{query}”} other{{shown} of {total} bills match “{query}”}}'**
  String billsSearchCount(int total, int shown, String query);

  /// No description provided for @billsSearchCountSplit.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{shown} of {total} bill matches “{query}”: {toPay} to pay, {paid} already paid} other{{shown} of {total} bills match “{query}”: {toPay} to pay, {paid} already paid}}'**
  String billsSearchCountSplit(
    int total,
    int shown,
    String query,
    int toPay,
    int paid,
  );

  /// No description provided for @billsSectionUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get billsSectionUnpaid;

  /// No description provided for @billsDueBy.
  ///
  /// In en, this message translates to:
  /// **'Due by {date}'**
  String billsDueBy(String date);

  /// No description provided for @billsAfterBudget.
  ///
  /// In en, this message translates to:
  /// **'After {budget}'**
  String billsAfterBudget(String budget);

  /// No description provided for @billsAfterLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked, but due after {date}, so not set aside yet.'**
  String billsAfterLinked(String date);

  /// No description provided for @billsAfterNotLinked.
  ///
  /// In en, this message translates to:
  /// **'Due after {date}, so not set aside yet.'**
  String billsAfterNotLinked(String date);

  /// No description provided for @billsPaidIn.
  ///
  /// In en, this message translates to:
  /// **'Paid in {budget}'**
  String billsPaidIn(String budget);

  /// No description provided for @billsPaidBefore.
  ///
  /// In en, this message translates to:
  /// **'Paid before'**
  String get billsPaidBefore;

  /// The amount is shown bold.
  ///
  /// In en, this message translates to:
  /// **'{amount} of it overdue'**
  String billsOfItOverdue(String amount);

  /// No description provided for @billsShowFewer.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get billsShowFewer;

  /// No description provided for @billsShowAllPaid.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Show all {count} paid}}'**
  String billsShowAllPaid(int count);

  /// No description provided for @billNextDueSentence.
  ///
  /// In en, this message translates to:
  /// **'Next due {day}.'**
  String billNextDueSentence(String day);

  /// No description provided for @billWhenFrom.
  ///
  /// In en, this message translates to:
  /// **'{when} · from {budget}'**
  String billWhenFrom(String when, String budget);

  /// No description provided for @billsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading bills'**
  String get billsLoading;

  /// No description provided for @billDiscardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get billDiscardChangesTitle;

  /// No description provided for @billDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this bill?'**
  String get billDiscardTitle;

  /// No description provided for @billChangesNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Your changes haven\'t been saved.'**
  String get billChangesNotSaved;

  /// No description provided for @billEntryNotSaved.
  ///
  /// In en, this message translates to:
  /// **'What you entered hasn\'t been saved.'**
  String get billEntryNotSaved;

  /// No description provided for @billAmountInCurrency.
  ///
  /// In en, this message translates to:
  /// **'Amount is in {currency}, the currency of {budget}'**
  String billAmountInCurrency(String currency, String budget);

  /// No description provided for @billChangeCurrencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Change this bill to {currency}?'**
  String billChangeCurrencyTitle(String currency);

  /// No description provided for @billChangeCurrencyEmpty.
  ///
  /// In en, this message translates to:
  /// **'A bill is set aside only from a budget in its own currency. Enter the amount in {currency}.'**
  String billChangeCurrencyEmpty(String currency);

  /// No description provided for @billChangeCurrencyAmount.
  ///
  /// In en, this message translates to:
  /// **'The amount {amount} will mean {currency} {amount}. Edit the amount if that\'s wrong.'**
  String billChangeCurrencyAmount(String amount, String currency);

  /// No description provided for @billChangeTo.
  ///
  /// In en, this message translates to:
  /// **'Change to {currency}'**
  String billChangeTo(String currency);

  /// No description provided for @billIntervalHint.
  ///
  /// In en, this message translates to:
  /// **'Enter how often it repeats, 1 or more.'**
  String get billIntervalHint;

  /// No description provided for @billDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get billDueDate;

  /// No description provided for @billSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get billSaved;

  /// No description provided for @billNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Bill name'**
  String get billNameLabel;

  /// No description provided for @billNameHint.
  ///
  /// In en, this message translates to:
  /// **'Rent, internet…'**
  String get billNameHint;

  /// No description provided for @billCurrencySubtitle.
  ///
  /// In en, this message translates to:
  /// **'The currency of this bill'**
  String get billCurrencySubtitle;

  /// No description provided for @billMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'Reminder, category and note'**
  String get billMoreOptions;

  /// No description provided for @billSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get billSaveChanges;

  /// No description provided for @billCommonBillsLabel.
  ///
  /// In en, this message translates to:
  /// **'Common bills: fills the name and category'**
  String get billCommonBillsLabel;

  /// No description provided for @billDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get billDue;

  /// No description provided for @billPickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get billPickDate;

  /// No description provided for @billRepeats.
  ///
  /// In en, this message translates to:
  /// **'Repeats'**
  String get billRepeats;

  /// No description provided for @repeatOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get repeatOnce;

  /// No description provided for @billPickDueToSeeNext.
  ///
  /// In en, this message translates to:
  /// **'Pick a due date to see the next ones.'**
  String get billPickDueToSeeNext;

  /// No description provided for @billPickDue.
  ///
  /// In en, this message translates to:
  /// **'Pick a due date.'**
  String get billPickDue;

  /// No description provided for @billOnceOn.
  ///
  /// In en, this message translates to:
  /// **'Once, on {date}.'**
  String billOnceOn(String date);

  /// No description provided for @billEveryWeekday.
  ///
  /// In en, this message translates to:
  /// **'Every {weekday}'**
  String billEveryWeekday(String weekday);

  /// ordinal is English only ("20th"); other languages use day ("20").
  ///
  /// In en, this message translates to:
  /// **'On the {ordinal}'**
  String billOnTheDayOfMonth(String ordinal, String day);

  /// No description provided for @billEveryDayMonth.
  ///
  /// In en, this message translates to:
  /// **'Every {date}'**
  String billEveryDayMonth(String date);

  /// No description provided for @billRepeatHint.
  ///
  /// In en, this message translates to:
  /// **'{lead}: {first}, then {second}, {third}.'**
  String billRepeatHint(String lead, String first, String second, String third);

  /// No description provided for @billSetAsideFromLabel.
  ///
  /// In en, this message translates to:
  /// **'Set aside from'**
  String get billSetAsideFromLabel;

  /// No description provided for @billLoadingBudgets.
  ///
  /// In en, this message translates to:
  /// **'Loading budgets'**
  String get billLoadingBudgets;

  /// No description provided for @billBudgetsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your budgets.'**
  String get billBudgetsLoadFailed;

  /// No description provided for @billBudgetsLoadFailedKeeps.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your budgets. The bill keeps its budget.'**
  String get billBudgetsLoadFailedKeeps;

  /// No description provided for @billNoBudgetToLink.
  ///
  /// In en, this message translates to:
  /// **'No budget to link'**
  String get billNoBudgetToLink;

  /// No description provided for @billNoBudgetToLinkMessage.
  ///
  /// In en, this message translates to:
  /// **'No budget is running or upcoming. You can link this bill later.'**
  String get billNoBudgetToLinkMessage;

  /// No description provided for @billBudgetsEndOn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} ends on {date}, before {who} is due.} other{{names} end on {date}, before {who} is due.}}'**
  String billBudgetsEndOn(int count, String names, String date, String who);

  /// No description provided for @billBudgetsEnd.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} ends, before {who} is due.} other{{names} end, before {who} is due.}}'**
  String billBudgetsEnd(int count, String names, String who);

  /// No description provided for @billTheBill.
  ///
  /// In en, this message translates to:
  /// **'the bill'**
  String get billTheBill;

  /// No description provided for @billNamesAnd.
  ///
  /// In en, this message translates to:
  /// **'{rest} and {last}'**
  String billNamesAnd(String rest, String last);

  /// No description provided for @billCurrencyMismatch.
  ///
  /// In en, this message translates to:
  /// **'{budget} uses {currency}, so this bill isn\'t set aside until it\'s in {currency}.'**
  String billCurrencyMismatch(String budget, String currency);

  /// No description provided for @billEffectEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add the amount and due date to see what this bill does to today\'s amount.'**
  String get billEffectEmpty;

  /// No description provided for @billNotSetAsideYet.
  ///
  /// In en, this message translates to:
  /// **'Not set aside yet.'**
  String get billNotSetAsideYet;

  /// No description provided for @billAfterEndCantHold.
  ///
  /// In en, this message translates to:
  /// **'{due} is after {budget} ends on {end}, so {budget} can’t hold it back.'**
  String billAfterEndCantHold(String due, String budget, String end);

  /// No description provided for @billTodayStays.
  ///
  /// In en, this message translates to:
  /// **'Today’s amount stays {amount}.'**
  String billTodayStays(String amount);

  /// No description provided for @billSetAsideFromLead.
  ///
  /// In en, this message translates to:
  /// **'Set aside from {budget}.'**
  String billSetAsideFromLead(String budget);

  /// No description provided for @billHeldFromStart.
  ///
  /// In en, this message translates to:
  /// **'{amount} is held back from {date}, when {budget} starts. Today’s amount doesn’t change.'**
  String billHeldFromStart(String amount, String date, String budget);

  /// No description provided for @billHeldUntilPaid.
  ///
  /// In en, this message translates to:
  /// **'{amount} is held back until it’s paid.'**
  String billHeldUntilPaid(String amount);

  /// No description provided for @billHeldPerDay.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{amount} is held back until it’s paid, {perDay} a day over the {count} day left.} other{{amount} is held back until it’s paid, {perDay} a day over the {count} days left.}}'**
  String billHeldPerDay(int count, String amount, String perDay);

  /// No description provided for @billNoBudgetCoversYet.
  ///
  /// In en, this message translates to:
  /// **'No budget covers {due} yet. When you start the next budget period, link {title} to it.'**
  String billNoBudgetCoversYet(String due, String title);

  /// No description provided for @billNoBudgetCoversYetIt.
  ///
  /// In en, this message translates to:
  /// **'No budget covers {due} yet. When you start the next budget period, link it to it.'**
  String billNoBudgetCoversYetIt(String due);

  /// No description provided for @billNoLongerSetAside.
  ///
  /// In en, this message translates to:
  /// **'No longer set aside.'**
  String get billNoLongerSetAside;

  /// No description provided for @billNotSetAsideDot.
  ///
  /// In en, this message translates to:
  /// **'Not set aside.'**
  String get billNotSetAsideDot;

  /// No description provided for @billStopsHolding.
  ///
  /// In en, this message translates to:
  /// **'{budget} stops holding back {amount}.'**
  String billStopsHolding(String budget, String amount);

  /// No description provided for @billNotHeldAnywhere.
  ///
  /// In en, this message translates to:
  /// **'{amount} isn’t held back from any budget, so it comes out of the day you pay it.'**
  String billNotHeldAnywhere(String amount);

  /// No description provided for @billOverToday.
  ///
  /// In en, this message translates to:
  /// **'Over today'**
  String get billOverToday;

  /// No description provided for @billLeftToday.
  ///
  /// In en, this message translates to:
  /// **'Left today'**
  String get billLeftToday;

  /// No description provided for @billAbout.
  ///
  /// In en, this message translates to:
  /// **'About {amount}'**
  String billAbout(String amount);

  /// No description provided for @billEffectBecomes.
  ///
  /// In en, this message translates to:
  /// **'{label}, {was}, becomes {now}'**
  String billEffectBecomes(String label, String was, String now);

  /// No description provided for @billNoReminder.
  ///
  /// In en, this message translates to:
  /// **'No reminder'**
  String get billNoReminder;

  /// No description provided for @billReminderAt.
  ///
  /// In en, this message translates to:
  /// **'Reminder {when} at {time}'**
  String billReminderAt(String when, String time);

  /// No description provided for @billReminderTimePassed.
  ///
  /// In en, this message translates to:
  /// **'Reminder time passed'**
  String get billReminderTimePassed;

  /// No description provided for @billDayTime.
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String billDayTime(String day, String time);

  /// No description provided for @billCategoryFromName.
  ///
  /// In en, this message translates to:
  /// **'category from the name'**
  String get billCategoryFromName;

  /// No description provided for @billRemindMe.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get billRemindMe;

  /// No description provided for @billDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get billDefault;

  /// No description provided for @billNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Account number, provider, anything useful'**
  String get billNoteHint;

  /// No description provided for @repeatUnitWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{week} other{weeks}}'**
  String repeatUnitWeeks(int count);

  /// No description provided for @repeatUnitMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{month} other{months}}'**
  String repeatUnitMonths(int count);

  /// No description provided for @repeatUnitYears.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{year} other{years}}'**
  String repeatUnitYears(int count);

  /// No description provided for @repeatEveryWeeksTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Every {count} weeks}}'**
  String repeatEveryWeeksTitle(int count);

  /// No description provided for @repeatEveryMonthsTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Every {count} months}}'**
  String repeatEveryMonthsTitle(int count);

  /// No description provided for @repeatEveryYearsTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Every {count} years}}'**
  String repeatEveryYearsTitle(int count);

  /// No description provided for @billTheDayBefore.
  ///
  /// In en, this message translates to:
  /// **'The day before'**
  String get billTheDayBefore;

  /// No description provided for @billOneWeekBefore.
  ///
  /// In en, this message translates to:
  /// **'1 week before'**
  String get billOneWeekBefore;

  /// No description provided for @billOnTheDay.
  ///
  /// In en, this message translates to:
  /// **'On the day'**
  String get billOnTheDay;

  /// No description provided for @billRepeatsEvery.
  ///
  /// In en, this message translates to:
  /// **'Repeats every'**
  String get billRepeatsEvery;

  /// No description provided for @billRepeatEveryLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat every … {unit}'**
  String billRepeatEveryLabel(String unit);

  /// No description provided for @billReminderPassed.
  ///
  /// In en, this message translates to:
  /// **'This reminder time has passed, so it won\'t be sent.'**
  String get billReminderPassed;

  /// No description provided for @categoriesInfoWhat.
  ///
  /// In en, this message translates to:
  /// **'Every expense has one category. The Add sheet and Spending’s By category use them.'**
  String get categoriesInfoWhat;

  /// No description provided for @categoriesInfoHow.
  ///
  /// In en, this message translates to:
  /// **'Built-in categories come with the app: rename them or change their icon, but they can’t be deleted. A category you add can be deleted while no expense uses it.'**
  String get categoriesInfoHow;

  /// No description provided for @categoriesInfoNotes.
  ///
  /// In en, this message translates to:
  /// **'• Archiving hides a category when adding. Its expenses keep it and still count in Spending\n• Unarchive an archived category at any time\n• At least one category always stays available'**
  String get categoriesInfoNotes;

  /// No description provided for @categoryDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String categoryDeleteTitle(String name);

  /// No description provided for @categoryDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'No expense uses it. This can’t be undone.'**
  String get categoryDeleteMessage;

  /// No description provided for @categoryDeleteDiscards.
  ///
  /// In en, this message translates to:
  /// **'Your unsaved changes go with it.'**
  String get categoryDeleteDiscards;

  /// No description provided for @categoriesLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading categories'**
  String get categoriesLoading;

  /// No description provided for @categoriesLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your categories'**
  String get categoriesLoadFailedTitle;

  /// No description provided for @categoriesLoadFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'They are still on this device. Try again in a moment.'**
  String get categoriesLoadFailedMessage;

  /// No description provided for @categoriesNew.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get categoriesNew;

  /// No description provided for @categoriesAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get categoriesAvailable;

  /// No description provided for @categoriesArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get categoriesArchived;

  /// No description provided for @categoriesArchivedNote.
  ///
  /// In en, this message translates to:
  /// **'Hidden when adding. Past expenses keep them.'**
  String get categoriesArchivedNote;

  /// No description provided for @categoryUnarchiveNamed.
  ///
  /// In en, this message translates to:
  /// **'Unarchive {name}'**
  String categoryUnarchiveNamed(String name);

  /// No description provided for @categoryUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get categoryUnarchive;

  /// No description provided for @categoryIconPreview.
  ///
  /// In en, this message translates to:
  /// **'How it will look in Spending'**
  String get categoryIconPreview;

  /// No description provided for @categoryIconYourCategory.
  ///
  /// In en, this message translates to:
  /// **'Your category'**
  String get categoryIconYourCategory;

  /// No description provided for @categoryIconChosen.
  ///
  /// In en, this message translates to:
  /// **'{icon} chosen. Pick another to change it.'**
  String categoryIconChosen(String icon);

  /// No description provided for @categoryIconLetterHint.
  ///
  /// In en, this message translates to:
  /// **'Until you choose an icon, it shows the first letter.'**
  String get categoryIconLetterHint;

  /// No description provided for @categoryIconTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Type a name and icons that fit it come first.'**
  String get categoryIconTypeHint;

  /// No description provided for @categoryIconFind.
  ///
  /// In en, this message translates to:
  /// **'Find an icon'**
  String get categoryIconFind;

  /// No description provided for @categoryIconClearFind.
  ///
  /// In en, this message translates to:
  /// **'Clear the search'**
  String get categoryIconClearFind;

  /// No description provided for @categoryIconFits.
  ///
  /// In en, this message translates to:
  /// **'Fits “{name}”'**
  String categoryIconFits(String name);

  /// No description provided for @categoryIconFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} of {total}}}'**
  String categoryIconFound(int count, int total);

  /// No description provided for @categoryIconNoneFound.
  ///
  /// In en, this message translates to:
  /// **'No icon for “{query}”'**
  String categoryIconNoneFound(String query);

  /// No description provided for @categoryIconKindTravel.
  ///
  /// In en, this message translates to:
  /// **'Getting around'**
  String get categoryIconKindTravel;

  /// No description provided for @categoryIconKindFood.
  ///
  /// In en, this message translates to:
  /// **'Food and drink'**
  String get categoryIconKindFood;

  /// No description provided for @categoryIconKindHome.
  ///
  /// In en, this message translates to:
  /// **'Home and bills'**
  String get categoryIconKindHome;

  /// No description provided for @categoryIconKindShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping and going out'**
  String get categoryIconKindShopping;

  /// No description provided for @categoryIconKindHealth.
  ///
  /// In en, this message translates to:
  /// **'Health and care'**
  String get categoryIconKindHealth;

  /// No description provided for @categoryIconKindMoney.
  ///
  /// In en, this message translates to:
  /// **'Money, work and study'**
  String get categoryIconKindMoney;

  /// No description provided for @categoryIconRoute.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get categoryIconRoute;

  /// No description provided for @categoryIconAutoRickshaw.
  ///
  /// In en, this message translates to:
  /// **'Auto-rickshaw'**
  String get categoryIconAutoRickshaw;

  /// No description provided for @categoryIconHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get categoryIconHealth;

  /// No description provided for @categoryIconAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} added. It’s now in New expense’s categories.'**
  String categoryIconAdded(String name);

  /// No description provided for @categoryDiscardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get categoryDiscardChangesTitle;

  /// No description provided for @categoryDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this category?'**
  String get categoryDiscardTitle;

  /// No description provided for @categoryChangesNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Your changes haven\'t been saved.'**
  String get categoryChangesNotSaved;

  /// No description provided for @categoryEntryNotSaved.
  ///
  /// In en, this message translates to:
  /// **'What you entered hasn\'t been saved.'**
  String get categoryEntryNotSaved;

  /// No description provided for @categoryArchiveUnderOldNameIcon.
  ///
  /// In en, this message translates to:
  /// **'{name} will be archived under its old name and icon.'**
  String categoryArchiveUnderOldNameIcon(String name);

  /// No description provided for @categoryArchiveUnderOldName.
  ///
  /// In en, this message translates to:
  /// **'{name} will be archived under its old name.'**
  String categoryArchiveUnderOldName(String name);

  /// No description provided for @categoryArchiveUnderOldIcon.
  ///
  /// In en, this message translates to:
  /// **'{name} will be archived under its old icon.'**
  String categoryArchiveUnderOldIcon(String name);

  /// No description provided for @categoryArchiveWithoutSaving.
  ///
  /// In en, this message translates to:
  /// **'Archive without saving?'**
  String get categoryArchiveWithoutSaving;

  /// No description provided for @categoryArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get categoryArchive;

  /// No description provided for @categoryCanDelete.
  ///
  /// In en, this message translates to:
  /// **'No expense uses {name}, so it can be deleted.'**
  String categoryCanDelete(String name);

  /// No description provided for @categoryBuiltInArchive.
  ///
  /// In en, this message translates to:
  /// **'Built-in categories can’t be deleted. Archive hides {name} when adding; its expenses keep it.'**
  String categoryBuiltInArchive(String name);

  /// No description provided for @categoryUsedArchive.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{name} has {count} expense, so it can’t be deleted. Archive hides it when adding; its expenses keep it.} other{{name} has {count} expenses, so it can’t be deleted. Archive hides it when adding; its expenses keep it.}}'**
  String categoryUsedArchive(int count, String name);

  /// No description provided for @categoryDeleteNamed.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String categoryDeleteNamed(String name);

  /// No description provided for @categoryArchiveNamed.
  ///
  /// In en, this message translates to:
  /// **'Archive {name}'**
  String categoryArchiveNamed(String name);

  /// No description provided for @categoryEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get categoryEdit;

  /// No description provided for @categoryName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get categoryName;

  /// No description provided for @categoryEditNameAndIcon.
  ///
  /// In en, this message translates to:
  /// **'Edit name and icon'**
  String get categoryEditNameAndIcon;

  /// No description provided for @categoryNameOf.
  ///
  /// In en, this message translates to:
  /// **'Name of {name}'**
  String categoryNameOf(String name);

  /// No description provided for @categoryIcon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get categoryIcon;

  /// No description provided for @categorySaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get categorySaveChanges;

  /// No description provided for @categoryAdd.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get categoryAdd;

  /// No description provided for @categoryNotUsedYet.
  ///
  /// In en, this message translates to:
  /// **'Not used yet'**
  String get categoryNotUsedYet;

  /// No description provided for @categoryUsedBy.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Used by {count} expense} other{Used by {count} expenses}}'**
  String categoryUsedBy(int count);

  /// No description provided for @categoryCustomSpoken.
  ///
  /// In en, this message translates to:
  /// **'custom'**
  String get categoryCustomSpoken;

  /// No description provided for @categoryCustomBadge.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get categoryCustomBadge;

  /// No description provided for @categoryInUse.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{\"{name}\" is used by {count} expense. Archive it instead.} other{\"{name}\" is used by {count} expenses. Archive it instead.}}'**
  String categoryInUse(int count, String name);

  /// Plan's third tab: purchases paid for later.
  ///
  /// In en, this message translates to:
  /// **'Pay later'**
  String get planTabPayLater;

  /// No description provided for @planActiveRange.
  ///
  /// In en, this message translates to:
  /// **'Active budget, {start} to {end}'**
  String planActiveRange(String start, String end);

  /// The budget's total under its name; the amount is drawn large.
  ///
  /// In en, this message translates to:
  /// **'{amount} budget'**
  String planBudgetAmount(String amount);

  /// No description provided for @planRecorded.
  ///
  /// In en, this message translates to:
  /// **'{title} {amount} recorded. Spent is now {spent} and Free to spend {free}. Today’s amount stays {daily}.'**
  String planRecorded(
    String title,
    String amount,
    String spent,
    String free,
    String daily,
  );

  /// No description provided for @planRecordedNoTitle.
  ///
  /// In en, this message translates to:
  /// **'{amount} recorded. Spent is now {spent} and Free to spend {free}. Today’s amount stays {daily}.'**
  String planRecordedNoTitle(
    String amount,
    String spent,
    String free,
    String daily,
  );

  /// No description provided for @planRecordedShort.
  ///
  /// In en, this message translates to:
  /// **'{title} {amount} recorded. Spent is now {spent} and Free to spend is {short} short. Today’s amount stays {daily}.'**
  String planRecordedShort(
    String title,
    String amount,
    String spent,
    String short,
    String daily,
  );

  /// No description provided for @planRecordedShortNoTitle.
  ///
  /// In en, this message translates to:
  /// **'{amount} recorded. Spent is now {spent} and Free to spend is {short} short. Today’s amount stays {daily}.'**
  String planRecordedShortNoTitle(
    String amount,
    String spent,
    String short,
    String daily,
  );

  /// Under the track; the amount is drawn large.
  ///
  /// In en, this message translates to:
  /// **'{amount} left in this budget'**
  String planLeftInBudget(String amount);

  /// No description provided for @planOverBudget.
  ///
  /// In en, this message translates to:
  /// **'{amount} over this budget'**
  String planOverBudget(String amount);

  /// No description provided for @planSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get planSpent;

  /// No description provided for @planBillsDue.
  ///
  /// In en, this message translates to:
  /// **'Bills due'**
  String get planBillsDue;

  /// No description provided for @planKeptAside.
  ///
  /// In en, this message translates to:
  /// **'Kept aside'**
  String get planKeptAside;

  /// No description provided for @planSavingsGoal.
  ///
  /// In en, this message translates to:
  /// **'Savings goal'**
  String get planSavingsGoal;

  /// No description provided for @planFreeToSpend.
  ///
  /// In en, this message translates to:
  /// **'Free to spend'**
  String get planFreeToSpend;

  /// No description provided for @planFreeToSpendNoBills.
  ///
  /// In en, this message translates to:
  /// **'Free to spend, bills not included'**
  String get planFreeToSpendNoBills;

  /// No description provided for @planUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get planUnavailable;

  /// No description provided for @planNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get planNone;

  /// No description provided for @planNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get planNotSet;

  /// Inside a sentence: bills due unavailable.
  ///
  /// In en, this message translates to:
  /// **'unavailable'**
  String get planUnavailableLower;

  /// Inside a sentence: bills due none.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get planNoneLower;

  /// Inside a sentence: kept aside not set.
  ///
  /// In en, this message translates to:
  /// **'not set'**
  String get planNotSetLower;

  /// No description provided for @planShort.
  ///
  /// In en, this message translates to:
  /// **'{amount} short'**
  String planShort(String amount);

  /// No description provided for @planTrackLabel.
  ///
  /// In en, this message translates to:
  /// **'Of {budget}: spent {spent}, bills due {bills}, kept aside {kept}, savings goal {savings}, free to spend {free}'**
  String planTrackLabel(
    String budget,
    String spent,
    String bills,
    String kept,
    String savings,
    String free,
  );

  /// No description provided for @planTrackLabelNoBills.
  ///
  /// In en, this message translates to:
  /// **'Of {budget}: spent {spent}, bills due {bills}, kept aside {kept}, savings goal {savings}, free to spend, bills not included {free}'**
  String planTrackLabelNoBills(
    String budget,
    String spent,
    String bills,
    String kept,
    String savings,
    String free,
  );

  /// No description provided for @planHowWorkedOut.
  ///
  /// In en, this message translates to:
  /// **'How it’s worked out'**
  String get planHowWorkedOut;

  /// No description provided for @planFreeToSpendADay.
  ///
  /// In en, this message translates to:
  /// **'Free to spend a day'**
  String get planFreeToSpendADay;

  /// No description provided for @planNotActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Not your active budget'**
  String get planNotActiveTitle;

  /// No description provided for @planNotActive.
  ///
  /// In en, this message translates to:
  /// **'Today and Spending follow {active}. Make {name} active to follow it there and add expenses to it.'**
  String planNotActive(String active, String name);

  /// No description provided for @planNotActiveNoActive.
  ///
  /// In en, this message translates to:
  /// **'Today and Spending follow the active budget. Make {name} active to follow it there and add expenses to it.'**
  String planNotActiveNoActive(String name);

  /// No description provided for @planDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day left, today included} other{{count} days left, today included}}'**
  String planDaysLeft(int count);

  /// No description provided for @planEditBudget.
  ///
  /// In en, this message translates to:
  /// **'Edit budget'**
  String get planEditBudget;

  /// No description provided for @planStartNewPeriod.
  ///
  /// In en, this message translates to:
  /// **'Start new budget period'**
  String get planStartNewPeriod;

  /// No description provided for @planPaidEarly.
  ///
  /// In en, this message translates to:
  /// **'Paid early? Start new budget period'**
  String get planPaidEarly;

  /// No description provided for @planOtherBudgets.
  ///
  /// In en, this message translates to:
  /// **'Other budgets'**
  String get planOtherBudgets;

  /// No description provided for @planAllBudgets.
  ///
  /// In en, this message translates to:
  /// **'All budgets'**
  String get planAllBudgets;

  /// No description provided for @planNoOtherBudgets.
  ///
  /// In en, this message translates to:
  /// **'No other budget is running or coming up.'**
  String get planNoOtherBudgets;

  /// No description provided for @planOtherAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount}, worked out on its own'**
  String planOtherAmount(String amount);

  /// No description provided for @planADay.
  ///
  /// In en, this message translates to:
  /// **'a day'**
  String get planADay;

  /// No description provided for @planAmountADay.
  ///
  /// In en, this message translates to:
  /// **'{amount} a day'**
  String planAmountADay(String amount);

  /// After the amount owed, which is drawn large: "₹2,600 owed on 3 tabs". Starts with a space.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{ owed on {count} tab} other{ owed on {count} tabs}}'**
  String planOwedOnTabs(int count);

  /// No description provided for @planMonthMeta.
  ///
  /// In en, this message translates to:
  /// **'In {month} you added {added} and paid {paid}. Nothing is overdue.'**
  String planMonthMeta(String month, String added, String paid);

  /// No description provided for @planMonthMetaOverdue.
  ///
  /// In en, this message translates to:
  /// **'In {month} you added {added} and paid {paid}. {overdue} is overdue.'**
  String planMonthMetaOverdue(
    String month,
    String added,
    String paid,
    String overdue,
  );

  /// No description provided for @planTabsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tabs'**
  String get planTabsLabel;

  /// No description provided for @planAlreadyCountedWhenBought.
  ///
  /// In en, this message translates to:
  /// **'Already counted when bought'**
  String get planAlreadyCountedWhenBought;

  /// No description provided for @planTabKind.
  ///
  /// In en, this message translates to:
  /// **'{category}, settles {rhythm}'**
  String planTabKind(String category, String rhythm);

  /// No description provided for @planTabFoodDining.
  ///
  /// In en, this message translates to:
  /// **'Food and dining'**
  String get planTabFoodDining;

  /// No description provided for @planTabGroceries.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get planTabGroceries;

  /// No description provided for @planTabShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get planTabShopping;

  /// No description provided for @planTabPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get planTabPersonal;

  /// No description provided for @planTabOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get planTabOther;

  /// No description provided for @planRhythmWhenAsked.
  ///
  /// In en, this message translates to:
  /// **'when asked'**
  String get planRhythmWhenAsked;

  /// No description provided for @planRhythmEveryDay.
  ///
  /// In en, this message translates to:
  /// **'every day'**
  String get planRhythmEveryDay;

  /// No description provided for @planRhythmEveryDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{every {count} day} other{every {count} days}}'**
  String planRhythmEveryDays(int count);

  /// No description provided for @planRhythmMonthly.
  ///
  /// In en, this message translates to:
  /// **'monthly'**
  String get planRhythmMonthly;

  /// No description provided for @planRhythmManual.
  ///
  /// In en, this message translates to:
  /// **'on a day you pick'**
  String get planRhythmManual;

  /// No description provided for @planBranchLabel.
  ///
  /// In en, this message translates to:
  /// **'{name}: what is owed, in date order, ending at its settle-up'**
  String planBranchLabel(String name);

  /// No description provided for @planFromBefore.
  ///
  /// In en, this message translates to:
  /// **'From before {month}'**
  String planFromBefore(String month);

  /// No description provided for @planOwedAtStart.
  ///
  /// In en, this message translates to:
  /// **'Owed when the period began'**
  String get planOwedAtStart;

  /// No description provided for @planPurchaseSub.
  ///
  /// In en, this message translates to:
  /// **'{day}, {category}'**
  String planPurchaseSub(String day, String category);

  /// No description provided for @planNoPurchases.
  ///
  /// In en, this message translates to:
  /// **'No purchases in {month}'**
  String planNoPurchases(String month);

  /// No description provided for @planNothingAdded.
  ///
  /// In en, this message translates to:
  /// **'Nothing added this period'**
  String get planNothingAdded;

  /// No description provided for @planSettleUp.
  ///
  /// In en, this message translates to:
  /// **'Settle up'**
  String get planSettleUp;

  /// No description provided for @planSettleUpFor.
  ///
  /// In en, this message translates to:
  /// **'Settle up, {tab}'**
  String planSettleUpFor(String tab);

  /// No description provided for @planSettleUpAmount.
  ///
  /// In en, this message translates to:
  /// **'Settle up {amount}'**
  String planSettleUpAmount(String amount);

  /// No description provided for @planSettleUpForAmount.
  ///
  /// In en, this message translates to:
  /// **'Settle up, {tab}, {amount}'**
  String planSettleUpForAmount(String tab, String amount);

  /// No description provided for @planSettledNotice.
  ///
  /// In en, this message translates to:
  /// **'{tab} settled, {amount}.'**
  String planSettledNotice(String tab, String amount);

  /// No description provided for @planPaidOff.
  ///
  /// In en, this message translates to:
  /// **'Paid off'**
  String get planPaidOff;

  /// No description provided for @planSettleToday.
  ///
  /// In en, this message translates to:
  /// **'{day}, today'**
  String planSettleToday(String day);

  /// No description provided for @planSettleTomorrow.
  ///
  /// In en, this message translates to:
  /// **'{day}, tomorrow'**
  String planSettleTomorrow(String day);

  /// No description provided for @planSettleInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{day}, in {count} day} other{{day}, in {count} days}}'**
  String planSettleInDays(int count, String day);

  /// No description provided for @planOverdue.
  ///
  /// In en, this message translates to:
  /// **'{amount} is overdue.'**
  String planOverdue(String amount);

  /// No description provided for @planNoDay.
  ///
  /// In en, this message translates to:
  /// **'Owed, no settle-up day'**
  String get planNoDay;

  /// No description provided for @planPayWhenAsked.
  ///
  /// In en, this message translates to:
  /// **'Pay when asked'**
  String get planPayWhenAsked;

  /// No description provided for @planSetDate.
  ///
  /// In en, this message translates to:
  /// **'Set your next settle-up date'**
  String get planSetDate;

  /// No description provided for @planInCredit.
  ///
  /// In en, this message translates to:
  /// **'In credit'**
  String get planInCredit;

  /// No description provided for @planPaidAhead.
  ///
  /// In en, this message translates to:
  /// **'Paid ahead'**
  String get planPaidAhead;

  /// No description provided for @planSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get planSettled;

  /// No description provided for @planNothingOwed.
  ///
  /// In en, this message translates to:
  /// **'Nothing owed'**
  String get planNothingOwed;

  /// No description provided for @planNewTab.
  ///
  /// In en, this message translates to:
  /// **'New tab'**
  String get planNewTab;

  /// No description provided for @budgetStillOnDevice.
  ///
  /// In en, this message translates to:
  /// **'It\'s still on this device. Try again in a moment.'**
  String get budgetStillOnDevice;

  /// A failure sentence ("Couldn't archive the budget.") followed by "Try again."
  ///
  /// In en, this message translates to:
  /// **'{message} Try again.'**
  String budgetFailedTryAgain(String message);

  /// No description provided for @budgetNowActive.
  ///
  /// In en, this message translates to:
  /// **'{name} is now your active budget'**
  String budgetNowActive(String name);

  /// No description provided for @budgetActivateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t make this budget active.'**
  String get budgetActivateFailed;

  /// No description provided for @budgetArchiveBillsLine.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} unpaid bill paid from it will no longer be set aside until you link it to another budget.} other{{count} unpaid bills paid from it will no longer be set aside until you link them to another budget.}}'**
  String budgetArchiveBillsLine(int count);

  /// No description provided for @budgetArchiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive this budget?'**
  String get budgetArchiveTitle;

  /// No description provided for @budgetArchiveMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be archived; its expenses are kept.'**
  String budgetArchiveMessage(String name);

  /// No description provided for @budgetArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get budgetArchive;

  /// No description provided for @budgetUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get budgetUnarchive;

  /// No description provided for @budgetArchived.
  ///
  /// In en, this message translates to:
  /// **'Budget archived'**
  String get budgetArchived;

  /// No description provided for @budgetArchivedSwitched.
  ///
  /// In en, this message translates to:
  /// **'Budget archived. {name} is now active.'**
  String budgetArchivedSwitched(String name);

  /// No description provided for @budgetArchiveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t archive the budget.'**
  String get budgetArchiveFailed;

  /// No description provided for @budgetUnarchived.
  ///
  /// In en, this message translates to:
  /// **'{name} unarchived'**
  String budgetUnarchived(String name);

  /// No description provided for @budgetUnarchiveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t unarchive the budget.'**
  String get budgetUnarchiveFailed;

  /// No description provided for @budgetCopyName.
  ///
  /// In en, this message translates to:
  /// **'{name} (Copy)'**
  String budgetCopyName(String name);

  /// No description provided for @budgetCreatedNamed.
  ///
  /// In en, this message translates to:
  /// **'Created \"{name}\"'**
  String budgetCreatedNamed(String name);

  /// No description provided for @budgetDuplicateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t duplicate the budget.'**
  String get budgetDuplicateFailed;

  /// No description provided for @budgetDeleteTabsLine.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} purchase on a Pay later tab will be removed from its tab; any money paid on it moves to other purchases or stays as credit.} other{{count} purchases on Pay later tabs will be removed from their tabs; any money paid on them moves to other purchases or stays as credit.}}'**
  String budgetDeleteTabsLine(int count);

  /// No description provided for @budgetDeleteBillsLine.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} bill paid from it will become not linked.} other{{count} bills paid from it will become not linked.}}'**
  String budgetDeleteBillsLine(int count);

  /// No description provided for @budgetDeleteNoNext.
  ///
  /// In en, this message translates to:
  /// **'Home will have no budget until you create one.'**
  String get budgetDeleteNoNext;

  /// No description provided for @budgetDeleteSwitchTo.
  ///
  /// In en, this message translates to:
  /// **'Home will switch to \"{name}\".'**
  String budgetDeleteSwitchTo(String name);

  /// No description provided for @budgetDeleted.
  ///
  /// In en, this message translates to:
  /// **'Budget deleted'**
  String get budgetDeleted;

  /// No description provided for @budgetDeletedSwitched.
  ///
  /// In en, this message translates to:
  /// **'Budget deleted. {name} is now active.'**
  String budgetDeletedSwitched(String name);

  /// No description provided for @budgetDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the budget.'**
  String get budgetDeleteFailed;

  /// No description provided for @budgetMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get budgetMoreActions;

  /// No description provided for @budgetDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get budgetDuplicate;

  /// A sample expense title, used only to measure the note under the track.
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get budgetReferenceTitle;

  /// No description provided for @budgetMakeActiveSpoken.
  ///
  /// In en, this message translates to:
  /// **'Make this the active budget'**
  String get budgetMakeActiveSpoken;

  /// No description provided for @budgetAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get budgetAddExpense;

  /// No description provided for @budgetLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this budget'**
  String get budgetLoadFailedTitle;

  /// No description provided for @budgetNotFound.
  ///
  /// In en, this message translates to:
  /// **'Budget not found'**
  String get budgetNotFound;

  /// No description provided for @budgetNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted.'**
  String get budgetNotFoundMessage;

  /// No description provided for @budgetBackToBudgets.
  ///
  /// In en, this message translates to:
  /// **'Back to budgets'**
  String get budgetBackToBudgets;

  /// No description provided for @budgetArchiveActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive your active budget?'**
  String get budgetArchiveActiveTitle;

  /// No description provided for @budgetArchiveActiveMessage.
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" will be archived; its expenses are kept. Today and Spending keep following it until you choose another budget, and Today shows no Today\'s Safe Spending for an archived budget.'**
  String budgetArchiveActiveMessage(String name);

  /// No description provided for @budgetArchiveAndSwitch.
  ///
  /// In en, this message translates to:
  /// **'Archive and switch to {name}'**
  String budgetArchiveAndSwitch(String name);

  /// No description provided for @budgetDuplicateTitle.
  ///
  /// In en, this message translates to:
  /// **'Duplicate budget'**
  String get budgetDuplicateTitle;

  /// No description provided for @budgetDuplicateNameLabel.
  ///
  /// In en, this message translates to:
  /// **'New budget name'**
  String get budgetDuplicateNameLabel;

  /// No description provided for @budgetDuplicateSameDates.
  ///
  /// In en, this message translates to:
  /// **'Same dates: {dates}. To carry on after it ends, use Start new budget period instead.'**
  String budgetDuplicateSameDates(String dates);

  /// No description provided for @budgetStartTodayInstead.
  ///
  /// In en, this message translates to:
  /// **'Start it today instead'**
  String get budgetStartTodayInstead;

  /// The amount is drawn large.
  ///
  /// In en, this message translates to:
  /// **'{amount} under at the close'**
  String budgetUnderAtClose(String amount);

  /// The amount is drawn large.
  ///
  /// In en, this message translates to:
  /// **'{amount} over at the close'**
  String budgetOverAtClose(String amount);

  /// No description provided for @budgetAverageADay.
  ///
  /// In en, this message translates to:
  /// **'Average a day'**
  String get budgetAverageADay;

  /// No description provided for @budgetNotLinked.
  ///
  /// In en, this message translates to:
  /// **'Not linked'**
  String get budgetNotLinked;

  /// No description provided for @budgetTodaysSafe.
  ///
  /// In en, this message translates to:
  /// **'Today’s Safe Spending'**
  String get budgetTodaysSafe;

  /// No description provided for @budgetRan.
  ///
  /// In en, this message translates to:
  /// **'Ran {dates}.'**
  String budgetRan(String dates);

  /// {when} is "today", "tomorrow" or "in 3 days".
  ///
  /// In en, this message translates to:
  /// **'Starts {when}. Runs {range}.'**
  String budgetStartsIn(String when, String range);

  /// {days} is "30 days".
  ///
  /// In en, this message translates to:
  /// **'over its {days}'**
  String budgetOverIts(String days);

  /// {owner} is the English possessive ("November’s"); other languages use {name}.
  ///
  /// In en, this message translates to:
  /// **'{next}: {amount}, with {owner} set-asides and unpaid bills.'**
  String budgetNextWithSetAsides(
    String next,
    String amount,
    String owner,
    String name,
  );

  /// {owner} is the English possessive ("November’s"); other languages use {name}.
  ///
  /// In en, this message translates to:
  /// **'{next}: {amount}, with {owner} unpaid bills.'**
  String budgetNextWithBills(
    String next,
    String amount,
    String owner,
    String name,
  );

  /// No description provided for @budgetStartsTodayUnless.
  ///
  /// In en, this message translates to:
  /// **'Starts today unless you pick another day.'**
  String get budgetStartsTodayUnless;

  /// No description provided for @budgetYouPickStart.
  ///
  /// In en, this message translates to:
  /// **'You pick when it starts.'**
  String get budgetYouPickStart;

  /// The amount is drawn large.
  ///
  /// In en, this message translates to:
  /// **'{amount} free to spend from {date}'**
  String budgetFreeFrom(String amount, String date);

  /// No description provided for @budgetTodayFollows.
  ///
  /// In en, this message translates to:
  /// **'Today follows {name} from {day}.'**
  String budgetTodayFollows(String name, String day);

  /// No description provided for @budgetStartsOn.
  ///
  /// In en, this message translates to:
  /// **'{name} starts {day}.'**
  String budgetStartsOn(String name, String day);

  /// No description provided for @budgetStaysUntilEnds.
  ///
  /// In en, this message translates to:
  /// **'{active} stays active until it ends. Today follows {name} from {day}.'**
  String budgetStaysUntilEnds(String active, String name, String day);

  /// No description provided for @budgetStaysActive.
  ///
  /// In en, this message translates to:
  /// **'{active} stays your active budget.'**
  String budgetStaysActive(String active);

  /// No description provided for @budgetBillOnDate.
  ///
  /// In en, this message translates to:
  /// **'{title} {date}'**
  String budgetBillOnDate(String title, String date);

  /// No description provided for @budgetNotLinkedSub.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} bill, not set aside} other{{count} bills, not set aside}}'**
  String budgetNotLinkedSub(int count);

  /// No description provided for @budgetFirstDaySub.
  ///
  /// In en, this message translates to:
  /// **'on {date}, if nothing changes before then'**
  String budgetFirstDaySub(String date);

  /// No description provided for @budgetClosedTrackOver.
  ///
  /// In en, this message translates to:
  /// **'Of {budget}: spent {spent}, then {left} over when {name} closed'**
  String budgetClosedTrackOver(
    String budget,
    String spent,
    String left,
    String name,
  );

  /// No description provided for @budgetClosedTrackLeft.
  ///
  /// In en, this message translates to:
  /// **'Of {budget}: spent {spent}, then {left} left when {name} closed'**
  String budgetClosedTrackLeft(
    String budget,
    String spent,
    String left,
    String name,
  );

  /// No description provided for @budgetNotStartedTrack.
  ///
  /// In en, this message translates to:
  /// **'Of {budget}, from {date}: bills due {bills}, kept aside {kept}, savings goal {savings}, then {free} free to spend, drawn dashed because it has not started'**
  String budgetNotStartedTrack(
    String budget,
    String date,
    String bills,
    String kept,
    String savings,
    String free,
  );

  /// No description provided for @budgetForecastNotRunning.
  ///
  /// In en, this message translates to:
  /// **'The forecast starts once the budget is running.'**
  String get budgetForecastNotRunning;

  /// No description provided for @budgetStartsDay.
  ///
  /// In en, this message translates to:
  /// **'Starts {date}'**
  String budgetStartsDay(String date);

  /// No description provided for @budgetEndedDay.
  ///
  /// In en, this message translates to:
  /// **'Ended {date}'**
  String budgetEndedDay(String date);

  /// No description provided for @budgetArchivedLabel.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get budgetArchivedLabel;

  /// No description provided for @budgetCantWorkOut.
  ///
  /// In en, this message translates to:
  /// **'Can’t be worked out'**
  String get budgetCantWorkOut;

  /// No description provided for @budgetSomeCant.
  ///
  /// In en, this message translates to:
  /// **'Some figures can’t be worked out'**
  String get budgetSomeCant;

  /// No description provided for @budgetTryingAgain.
  ///
  /// In en, this message translates to:
  /// **'Trying again…'**
  String get budgetTryingAgain;

  /// No description provided for @budgetTriedAt.
  ///
  /// In en, this message translates to:
  /// **'Tried again at {time}. Still can’t be worked out.'**
  String budgetTriedAt(String time);

  /// {owner} is the English possessive ("December’s"); other languages use {name}.
  ///
  /// In en, this message translates to:
  /// **'Bills due, Free to spend and Today’s Safe Spending need {owner} figures, and they couldn’t be read. The rest is what was recorded.'**
  String budgetCantWorkOutWhy(String owner, String name);

  /// No description provided for @budgetRanFromTo.
  ///
  /// In en, this message translates to:
  /// **'Ran {start} to {end}'**
  String budgetRanFromTo(String start, String end);

  /// No description provided for @budgetRunsFromTo.
  ///
  /// In en, this message translates to:
  /// **'Runs {start} to {end}'**
  String budgetRunsFromTo(String start, String end);

  /// No description provided for @budgetFromTo.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String budgetFromTo(String start, String end);

  /// No description provided for @budgetExpenseCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense} other{{count} expenses}}'**
  String budgetExpenseCount(int count);

  /// No description provided for @budgetNothingSetAside.
  ///
  /// In en, this message translates to:
  /// **'Nothing is set aside from it.'**
  String get budgetNothingSetAside;

  /// No description provided for @budgetExpensesKept.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Its {count} expense is kept and nothing is set aside from it.} other{Its {count} expenses are kept and nothing is set aside from it.}}'**
  String budgetExpensesKept(int count);

  /// No description provided for @budgetUnarchiveToRecord.
  ///
  /// In en, this message translates to:
  /// **'Unarchive it to record expenses again.'**
  String get budgetUnarchiveToRecord;

  /// No description provided for @budgetReportsKeepsIt.
  ///
  /// In en, this message translates to:
  /// **'Reports keeps it under Earlier budgets.'**
  String get budgetReportsKeepsIt;

  /// No description provided for @budgetUnarchiveName.
  ///
  /// In en, this message translates to:
  /// **'Unarchive {name}'**
  String budgetUnarchiveName(String name);

  /// No description provided for @budgetSeeInReports.
  ///
  /// In en, this message translates to:
  /// **'See {name} in Reports'**
  String budgetSeeInReports(String name);

  /// No description provided for @budgetTrackOver.
  ///
  /// In en, this message translates to:
  /// **'Of {budget}: spent {spent}, then {left} over'**
  String budgetTrackOver(String budget, String spent, String left);

  /// No description provided for @budgetTrackLeft.
  ///
  /// In en, this message translates to:
  /// **'Of {budget}: spent {spent}, then {left} left'**
  String budgetTrackLeft(String budget, String spent, String left);

  /// No description provided for @budgetUnknownTrack.
  ///
  /// In en, this message translates to:
  /// **'Of {budget}: spent {spent}, kept aside {kept}, savings goal {savings}. Bills due and free to spend can’t be worked out'**
  String budgetUnknownTrack(
    String budget,
    String spent,
    String kept,
    String savings,
  );

  /// No description provided for @budgetFormNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New budget'**
  String get budgetFormNewTitle;

  /// No description provided for @budgetFormNextTitle.
  ///
  /// In en, this message translates to:
  /// **'Next period'**
  String get budgetFormNextTitle;

  /// No description provided for @budgetFormName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get budgetFormName;

  /// No description provided for @budgetFormNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Personal, Trip, Wedding'**
  String get budgetFormNameHint;

  /// No description provided for @budgetFormTotal.
  ///
  /// In en, this message translates to:
  /// **'Total amount'**
  String get budgetFormTotal;

  /// No description provided for @budgetFormDaily.
  ///
  /// In en, this message translates to:
  /// **'Amount a day'**
  String get budgetFormDaily;

  /// No description provided for @budgetFormByDay.
  ///
  /// In en, this message translates to:
  /// **'Work it out from a daily amount'**
  String get budgetFormByDay;

  /// No description provided for @budgetFormByTotal.
  ///
  /// In en, this message translates to:
  /// **'Enter the total instead'**
  String get budgetFormByTotal;

  /// No description provided for @budgetFormSavedAsTotal.
  ///
  /// In en, this message translates to:
  /// **'Saved as the budget amount'**
  String get budgetFormSavedAsTotal;

  /// No description provided for @budgetFormDates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get budgetFormDates;

  /// No description provided for @budgetFormStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get budgetFormStarts;

  /// No description provided for @budgetFormEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get budgetFormEnds;

  /// Between the start and end date buttons.
  ///
  /// In en, this message translates to:
  /// **'to'**
  String get budgetFormTo;

  /// No description provided for @budgetFormSetAsideHint.
  ///
  /// In en, this message translates to:
  /// **'Both optional. Set aside first, so they aren’t in the daily amount.'**
  String get budgetFormSetAsideHint;

  /// No description provided for @budgetFormLook.
  ///
  /// In en, this message translates to:
  /// **'Look and notes'**
  String get budgetFormLook;

  /// No description provided for @budgetFormLookHint.
  ///
  /// In en, this message translates to:
  /// **'Optional. Helps you tell budgets apart in lists.'**
  String get budgetFormLookHint;

  /// No description provided for @budgetFormNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get budgetFormNotes;

  /// No description provided for @budgetFormNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Anything to remember about this budget'**
  String get budgetFormNotesHint;

  /// No description provided for @budgetFormCreate.
  ///
  /// In en, this message translates to:
  /// **'Create budget'**
  String get budgetFormCreate;

  /// No description provided for @budgetFormSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get budgetFormSave;

  /// No description provided for @budgetFormDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day} other{{count} days, the first and last included}}'**
  String budgetFormDays(int count);

  /// {days} is "30 days".
  ///
  /// In en, this message translates to:
  /// **'{days}, like {name}'**
  String budgetFormDaysLike(String days, String name);

  /// No description provided for @budgetFormRestartedSame.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{From today, as long as {name}: {count} days. Its next dates, {passed}, have passed.}}'**
  String budgetFormRestartedSame(int count, String name, String passed);

  /// No description provided for @budgetFormRestartedMonth.
  ///
  /// In en, this message translates to:
  /// **'From today, a month, like {name}. Its next dates, {passed}, have passed.'**
  String budgetFormRestartedMonth(String name, String passed);

  /// No description provided for @budgetFormCopiedFrom.
  ///
  /// In en, this message translates to:
  /// **'Copied from {name}: the amount, currency, set-asides and look. The dates carry on from its end.'**
  String budgetFormCopiedFrom(String name);

  /// No description provided for @budgetFormCopiedFromToday.
  ///
  /// In en, this message translates to:
  /// **'Copied from {name}: the amount, currency, set-asides and look. The dates start today.'**
  String budgetFormCopiedFromToday(String name);

  /// No description provided for @budgetFormIconName.
  ///
  /// In en, this message translates to:
  /// **'{name} icon'**
  String budgetFormIconName(String name);

  /// No description provided for @budgetFormColourName.
  ///
  /// In en, this message translates to:
  /// **'{name} colour'**
  String budgetFormColourName(String name);

  /// No description provided for @budgetFormANote.
  ///
  /// In en, this message translates to:
  /// **'a note'**
  String get budgetFormANote;

  /// No description provided for @budgetFormLookNothing.
  ///
  /// In en, this message translates to:
  /// **'No icon, colour or note'**
  String get budgetFormLookNothing;

  /// No description provided for @budgetFormSameAs.
  ///
  /// In en, this message translates to:
  /// **'Same as {name}: {what}'**
  String budgetFormSameAs(String name, String what);

  /// No description provided for @budgetFormRegionLabel.
  ///
  /// In en, this message translates to:
  /// **'What this budget gives'**
  String get budgetFormRegionLabel;

  /// No description provided for @budgetFormKickerAfter.
  ///
  /// In en, this message translates to:
  /// **'Today’s Safe Spending after saving'**
  String get budgetFormKickerAfter;

  /// No description provided for @budgetFormKickerFirstDay.
  ///
  /// In en, this message translates to:
  /// **'Its first day’s Safe Spending'**
  String get budgetFormKickerFirstDay;

  /// After the figure: "₹868 today".
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get budgetFormTodayWord;

  /// No description provided for @budgetFormFigureToday.
  ///
  /// In en, this message translates to:
  /// **'{amount} today'**
  String budgetFormFigureToday(String amount);

  /// No description provided for @budgetFormLeftToday.
  ///
  /// In en, this message translates to:
  /// **'Left today'**
  String get budgetFormLeftToday;

  /// No description provided for @budgetFormAbout.
  ///
  /// In en, this message translates to:
  /// **'About {amount}'**
  String budgetFormAbout(String amount);

  /// No description provided for @budgetFormWas.
  ///
  /// In en, this message translates to:
  /// **'was {amount}'**
  String budgetFormWas(String amount);

  /// No description provided for @budgetFormWaitAmount.
  ///
  /// In en, this message translates to:
  /// **'Add the amount to see what this budget gives a day.'**
  String get budgetFormWaitAmount;

  /// No description provided for @budgetFormWaitDates.
  ///
  /// In en, this message translates to:
  /// **'Pick an end after the start to see it.'**
  String get budgetFormWaitDates;

  /// No description provided for @budgetFormWaitCurrency.
  ///
  /// In en, this message translates to:
  /// **'Shown once the currency can be saved.'**
  String get budgetFormWaitCurrency;

  /// No description provided for @budgetFormCantWorkOut.
  ///
  /// In en, this message translates to:
  /// **'Today’s Safe Spending can’t be worked out for this budget right now.'**
  String get budgetFormCantWorkOut;

  /// No description provided for @budgetFormBillsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Bills couldn’t be read, so none are set aside here yet.'**
  String get budgetFormBillsUnavailable;

  /// The amount is drawn large; {days} is "10 days".
  ///
  /// In en, this message translates to:
  /// **'{amount} free to spend over {days}'**
  String budgetFormFreeOver(String amount, String days);

  /// No description provided for @budgetFormDraftTrack.
  ///
  /// In en, this message translates to:
  /// **'{track}, over {days}, one mark a day'**
  String budgetFormDraftTrack(String track, String days);

  /// No description provided for @budgetFormArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived, so it has no Today’s Safe Spending. Unarchive it to record expenses again.'**
  String get budgetFormArchived;

  /// No description provided for @budgetFormEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended {date}, so it has no Today’s Safe Spending.'**
  String budgetFormEnded(String date);

  /// {bill} is "Rent ₹12,000", shown in bold.
  ///
  /// In en, this message translates to:
  /// **'{bill}, due {date}, isn’t set aside by any budget. Link it in Plan → Bills if this budget should pay it.'**
  String budgetFormNotLinkedOne(String bill, String date);

  /// {bills} is "Rent ₹12,000 and Gym ₹1,500", shown in bold.
  ///
  /// In en, this message translates to:
  /// **'{bills} fall in its dates. No budget sets them aside yet, so they aren’t taken from this amount.'**
  String budgetFormNotLinkedMany(String bills);

  /// No description provided for @budgetFormStartsTodayActive.
  ///
  /// In en, this message translates to:
  /// **'Starts today, so it becomes your active budget.'**
  String get budgetFormStartsTodayActive;

  /// No description provided for @budgetFormRunsTodayActive.
  ///
  /// In en, this message translates to:
  /// **'Runs today, so it becomes your active budget.'**
  String get budgetFormRunsTodayActive;

  /// No description provided for @budgetFormNoneRunsActive.
  ///
  /// In en, this message translates to:
  /// **'No budget runs today, so it becomes your active budget.'**
  String get budgetFormNoneRunsActive;

  /// No description provided for @budgetFormStaysForNow.
  ///
  /// In en, this message translates to:
  /// **'Starts {day}, so {active} stays your active budget for now.'**
  String budgetFormStaysForNow(String day, String active);

  /// No description provided for @budgetFormStaysThisBudget.
  ///
  /// In en, this message translates to:
  /// **'Starts {day}, so {active} stays your active budget. You can make this budget active then.'**
  String budgetFormStaysThisBudget(String day, String active);

  /// No description provided for @budgetFormStaysMakeActive.
  ///
  /// In en, this message translates to:
  /// **'Starts {day}, so {active} stays your active budget. You can make {name} active then.'**
  String budgetFormStaysMakeActive(String day, String active, String name);

  /// No description provided for @budgetFormCurrencyLocked.
  ///
  /// In en, this message translates to:
  /// **'Currency can’t change'**
  String get budgetFormCurrencyLocked;

  /// No description provided for @budgetFormRelabelTitle.
  ///
  /// In en, this message translates to:
  /// **'Expenses keep their amounts'**
  String get budgetFormRelabelTitle;

  /// No description provided for @budgetFormBillsLeftOut.
  ///
  /// In en, this message translates to:
  /// **'Some bills left out'**
  String get budgetFormBillsLeftOut;

  /// No description provided for @budgetFormNotTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'This budget won’t run today'**
  String get budgetFormNotTodayTitle;

  /// No description provided for @budgetFormNotTodayBody.
  ///
  /// In en, this message translates to:
  /// **'It’s your active budget, so Home will have no Today’s Safe Spending until a budget runs today.'**
  String get budgetFormNotTodayBody;

  /// No description provided for @budgetFormExcludedBody.
  ///
  /// In en, this message translates to:
  /// **'They stay in this budget but won’t count toward Spent, Left in this budget or Today’s Safe Spending.'**
  String get budgetFormExcludedBody;

  /// No description provided for @budgetFormDateSpoken.
  ///
  /// In en, this message translates to:
  /// **'{label} {date}. Change'**
  String budgetFormDateSpoken(String label, String date);

  /// No description provided for @budgetFormDateSpokenError.
  ///
  /// In en, this message translates to:
  /// **'{label} {date}. {error} Change'**
  String budgetFormDateSpokenError(String label, String date, String error);

  /// No description provided for @budgetFormDiscardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get budgetFormDiscardChanges;

  /// No description provided for @budgetFormDiscardNew.
  ///
  /// In en, this message translates to:
  /// **'Discard this budget?'**
  String get budgetFormDiscardNew;

  /// No description provided for @budgetFormChangesNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Your changes haven\'t been saved.'**
  String get budgetFormChangesNotSaved;

  /// No description provided for @budgetFormEntryNotSaved.
  ///
  /// In en, this message translates to:
  /// **'What you entered hasn\'t been saved.'**
  String get budgetFormEntryNotSaved;

  /// No description provided for @budgetFormRelabelAll.
  ///
  /// In en, this message translates to:
  /// **'The expenses in this budget keep their amounts and will be counted in {currency}. Nothing is converted.'**
  String budgetFormRelabelAll(String currency);

  /// No description provided for @budgetFormRelabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The {count} expense in this budget keep their amounts and will be counted in {currency}. Nothing is converted.} other{The {count} expenses in this budget keep their amounts and will be counted in {currency}. Nothing is converted.}}'**
  String budgetFormRelabel(int count, String currency);

  /// No description provided for @budgetFormChangeCurrencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Change currency to {currency}?'**
  String budgetFormChangeCurrencyTitle(String currency);

  /// No description provided for @budgetFormChangeCurrencyMessage.
  ///
  /// In en, this message translates to:
  /// **'{relabel} An expense of {example} will read {after}. To keep these amounts in {from}, start a new budget in {currency} instead.'**
  String budgetFormChangeCurrencyMessage(
    String relabel,
    String example,
    String after,
    String from,
    String currency,
  );

  /// No description provided for @budgetFormChangeCurrency.
  ///
  /// In en, this message translates to:
  /// **'Change currency'**
  String get budgetFormChangeCurrency;

  /// No description provided for @budgetFormKeepCurrency.
  ///
  /// In en, this message translates to:
  /// **'Keep {currency}'**
  String budgetFormKeepCurrency(String currency);

  /// No description provided for @budgetFormSumDaily.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{amount} a day × {count} day} other{{amount} a day × {count} days}}'**
  String budgetFormSumDaily(int count, String amount);

  /// No description provided for @budgetFormSumKept.
  ///
  /// In en, this message translates to:
  /// **'{amount} kept aside'**
  String budgetFormSumKept(String amount);

  /// No description provided for @budgetFormSumSavings.
  ///
  /// In en, this message translates to:
  /// **'{amount} savings'**
  String budgetFormSumSavings(String amount);

  /// No description provided for @budgetFormOutsideDates.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense falls outside these dates} other{{count} expenses fall outside these dates}}'**
  String budgetFormOutsideDates(int count);

  /// No description provided for @budgetFormSetAsideAll.
  ///
  /// In en, this message translates to:
  /// **'Together these set aside {total} of {of}, so nothing will be free to spend.'**
  String budgetFormSetAsideAll(String total, String of);

  /// No description provided for @budgetFormBillsOtherCurrency.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} linked bill is in {codes} and won\'t be counted until you update it.} other{{count} linked bills are in {codes} and won\'t be counted until you update them.}}'**
  String budgetFormBillsOtherCurrency(int count, String codes);

  /// No description provided for @budgetFormStartDateHelp.
  ///
  /// In en, this message translates to:
  /// **'Budget start date'**
  String get budgetFormStartDateHelp;

  /// No description provided for @budgetFormEndDateHelp.
  ///
  /// In en, this message translates to:
  /// **'Budget end date'**
  String get budgetFormEndDateHelp;

  /// No description provided for @budgetFormKeepCurrencyToSave.
  ///
  /// In en, this message translates to:
  /// **'Keep this budget in {currency} to save.'**
  String budgetFormKeepCurrencyToSave(String currency);

  /// No description provided for @budgetFormCreatedActive.
  ///
  /// In en, this message translates to:
  /// **'Budget created and made active'**
  String get budgetFormCreatedActive;

  /// No description provided for @budgetFormUpdated.
  ///
  /// In en, this message translates to:
  /// **'Budget updated'**
  String get budgetFormUpdated;

  /// No description provided for @budgetFormCreated.
  ///
  /// In en, this message translates to:
  /// **'Budget created'**
  String get budgetFormCreated;

  /// No description provided for @budgetFormSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your changes. Try again.'**
  String get budgetFormSaveFailed;

  /// No description provided for @budgetFormCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create the budget. Try again.'**
  String get budgetFormCreateFailed;

  /// No description provided for @budgetFormActivateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t make {name} active. Try again from its details.'**
  String budgetFormActivateFailed(String name);

  /// No description provided for @budgetFormOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this budget'**
  String get budgetFormOpenFailed;

  /// No description provided for @budgetFormStartBudget.
  ///
  /// In en, this message translates to:
  /// **'Start budget'**
  String get budgetFormStartBudget;

  /// No description provided for @budgetFormStartNamed.
  ///
  /// In en, this message translates to:
  /// **'Start {name}'**
  String budgetFormStartNamed(String name);

  /// No description provided for @budgetFormCurrencySheet.
  ///
  /// In en, this message translates to:
  /// **'The currency of this budget'**
  String get budgetFormCurrencySheet;

  /// No description provided for @budgetFormNothingFree.
  ///
  /// In en, this message translates to:
  /// **'Nothing free to spend'**
  String get budgetFormNothingFree;

  /// No description provided for @budgetNewChangeAmount.
  ///
  /// In en, this message translates to:
  /// **'Change amount or set-asides'**
  String get budgetNewChangeAmount;

  /// No description provided for @budgetNewBillsSetAside.
  ///
  /// In en, this message translates to:
  /// **'Bills set aside'**
  String get budgetNewBillsSetAside;

  /// No description provided for @budgetNewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t work out the new period. Try again in a moment.'**
  String get budgetNewUnavailable;

  /// No description provided for @budgetNewAskStarts.
  ///
  /// In en, this message translates to:
  /// **'{name} starts {date}. When does the new period start?'**
  String budgetNewAskStarts(String name, String date);

  /// No description provided for @budgetNewAskEnded.
  ///
  /// In en, this message translates to:
  /// **'{name} ended {date}. When does the new period start?'**
  String budgetNewAskEnded(String name, String date);

  /// No description provided for @budgetNewAskRuns.
  ///
  /// In en, this message translates to:
  /// **'{name} runs until {date}. When does the new period start?'**
  String budgetNewAskRuns(String name, String date);

  /// No description provided for @budgetNewAfter.
  ///
  /// In en, this message translates to:
  /// **'After {name}, {date}'**
  String budgetNewAfter(String name, String date);

  /// No description provided for @budgetNewToday.
  ///
  /// In en, this message translates to:
  /// **'Today, {date}'**
  String budgetNewToday(String date);

  /// No description provided for @budgetNewFromDayAfter.
  ///
  /// In en, this message translates to:
  /// **'From {date}, the day after {name}'**
  String budgetNewFromDayAfter(String date, String name);

  /// No description provided for @budgetNewAsPlanned.
  ///
  /// In en, this message translates to:
  /// **'On {date}, as planned'**
  String budgetNewAsPlanned(String date);

  /// No description provided for @budgetNewKeepsLast.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{name} keeps its last day.} other{{name} keeps its last {count} days.}}'**
  String budgetNewKeepsLast(int count, String name);

  /// No description provided for @budgetNewEndsEarly.
  ///
  /// In en, this message translates to:
  /// **'{name} ends {date}. Anything you add today goes to {next}.'**
  String budgetNewEndsEarly(String name, String date, String next);

  /// No description provided for @budgetNewEndsEarlyLeft.
  ///
  /// In en, this message translates to:
  /// **'{name} ends {date} with {left} left. Anything you add today goes to {next}.'**
  String budgetNewEndsEarlyLeft(
    String name,
    String date,
    String left,
    String next,
  );

  /// No description provided for @budgetNewEndsEarlyOver.
  ///
  /// In en, this message translates to:
  /// **'{name} ends {date} with {left} over. Anything you add today goes to {next}.'**
  String budgetNewEndsEarlyOver(
    String name,
    String date,
    String left,
    String next,
  );

  /// No description provided for @budgetNewCoversSince.
  ///
  /// In en, this message translates to:
  /// **'It covers the days since {name} ended.'**
  String budgetNewCoversSince(String name);

  /// No description provided for @budgetNewRuns.
  ///
  /// In en, this message translates to:
  /// **'It runs {start} – {end}.'**
  String budgetNewRuns(String start, String end);

  /// No description provided for @budgetNewNothingChanges.
  ///
  /// In en, this message translates to:
  /// **'Nothing changes. It starts {date}.'**
  String budgetNewNothingChanges(String date);

  /// No description provided for @budgetNewDayAfterEnded.
  ///
  /// In en, this message translates to:
  /// **'The day after {name} ended.'**
  String budgetNewDayAfterEnded(String name);

  /// No description provided for @budgetNewSetUpFor.
  ///
  /// In en, this message translates to:
  /// **'Set up {name} for {date}'**
  String budgetNewSetUpFor(String name, String date);

  /// No description provided for @budgetNewStartToday.
  ///
  /// In en, this message translates to:
  /// **'Start {name} today'**
  String budgetNewStartToday(String name);

  /// No description provided for @budgetNewKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep {date}'**
  String budgetNewKeep(String date);

  /// No description provided for @budgetNewMonthAfter.
  ///
  /// In en, this message translates to:
  /// **'the month after {name}'**
  String budgetNewMonthAfter(String name);

  /// No description provided for @budgetNewSameSetAsides.
  ///
  /// In en, this message translates to:
  /// **'same set-asides as {name}'**
  String budgetNewSameSetAsides(String name);

  /// No description provided for @budgetNewSameAs.
  ///
  /// In en, this message translates to:
  /// **'same as {name}'**
  String budgetNewSameAs(String name);

  /// No description provided for @budgetNewSpan.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String budgetNewSpan(String start, String end);

  /// After the figure: "₹868 on Thu 31 Dec".
  ///
  /// In en, this message translates to:
  /// **'on {date}'**
  String budgetNewOnDay(String date);

  /// "Today’s Safe Spending ₹868 today", said by a screen reader.
  ///
  /// In en, this message translates to:
  /// **'{label} {figure} {when}'**
  String budgetNewFigureSpoken(String label, String figure, String when);

  /// No description provided for @budgetNewSetUp.
  ///
  /// In en, this message translates to:
  /// **'{name} is set up for {date}.'**
  String budgetNewSetUp(String name, String date);

  /// No description provided for @budgetTargetAboveZero.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero.'**
  String get budgetTargetAboveZero;

  /// No description provided for @budgetTargetBelowMax.
  ///
  /// In en, this message translates to:
  /// **'Budget amount must be less than {max}.'**
  String budgetTargetBelowMax(String max);

  /// No description provided for @budgetTargetZeroOrMore.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount of zero or more.'**
  String get budgetTargetZeroOrMore;

  /// No description provided for @budgetTargetNotAboveBudget.
  ///
  /// In en, this message translates to:
  /// **'Can\'t be more than the budget amount, {amount}.'**
  String budgetTargetNotAboveBudget(String amount);

  /// No description provided for @budgetTargetSaved.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Safe Spending updated.'**
  String get budgetTargetSaved;

  /// No description provided for @budgetTargetSavedToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Safe Spending updated. Today {today}.'**
  String budgetTargetSavedToday(String today);

  /// No description provided for @budgetTargetSavedTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Safe Spending updated. Today {today}, from tomorrow about {tomorrow}.'**
  String budgetTargetSavedTomorrow(String today, String tomorrow);

  /// No description provided for @budgetTargetNoChange.
  ///
  /// In en, this message translates to:
  /// **'No change'**
  String get budgetTargetNoChange;

  /// No description provided for @budgetTargetUpADay.
  ///
  /// In en, this message translates to:
  /// **'+{amount} a day'**
  String budgetTargetUpADay(String amount);

  /// No description provided for @budgetTargetDownADay.
  ///
  /// In en, this message translates to:
  /// **'−{amount} a day'**
  String budgetTargetDownADay(String amount);

  /// No description provided for @budgetTargetMoreFromTomorrow.
  ///
  /// In en, this message translates to:
  /// **'{amount} more a day from tomorrow'**
  String budgetTargetMoreFromTomorrow(String amount);

  /// No description provided for @budgetTargetLessFromTomorrow.
  ///
  /// In en, this message translates to:
  /// **'{amount} less a day from tomorrow'**
  String budgetTargetLessFromTomorrow(String amount);

  /// No description provided for @budgetTargetSavingsHelp.
  ///
  /// In en, this message translates to:
  /// **'Money you want left unspent at the end'**
  String get budgetTargetSavingsHelp;

  /// No description provided for @budgetTargetKeptHelp.
  ///
  /// In en, this message translates to:
  /// **'Money in this budget you don\'t want counted'**
  String get budgetTargetKeptHelp;

  /// No description provided for @budgetTargetAmount.
  ///
  /// In en, this message translates to:
  /// **'Budget amount'**
  String get budgetTargetAmount;

  /// No description provided for @budgetTargetWas.
  ///
  /// In en, this message translates to:
  /// **'Was {amount}'**
  String budgetTargetWas(String amount);

  /// No description provided for @budgetTargetEndDate.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get budgetTargetEndDate;

  /// No description provided for @budgetTargetEndWas.
  ///
  /// In en, this message translates to:
  /// **'{date}, was {was}'**
  String budgetTargetEndWas(String date, String was);

  /// No description provided for @budgetTargetEndMoreDays.
  ///
  /// In en, this message translates to:
  /// **'{date} · More days lower today\'s amount'**
  String budgetTargetEndMoreDays(String date);

  /// No description provided for @budgetTargetSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the change'**
  String get budgetTargetSaveFailed;

  /// No description provided for @budgetTargetNumbersKept.
  ///
  /// In en, this message translates to:
  /// **'Your numbers are still here. Try again.'**
  String get budgetTargetNumbersKept;

  /// No description provided for @budgetTargetApplying.
  ///
  /// In en, this message translates to:
  /// **'Applying…'**
  String get budgetTargetApplying;

  /// No description provided for @budgetTargetTitle.
  ///
  /// In en, this message translates to:
  /// **'Change Today\'s Safe Spending'**
  String get budgetTargetTitle;

  /// After the new figure: "₹800 → ₹750, Over budget". Starts with a comma.
  ///
  /// In en, this message translates to:
  /// **', Over budget'**
  String get budgetTargetOverBudgetTail;

  /// No description provided for @budgetTargetRowSame.
  ///
  /// In en, this message translates to:
  /// **'{label}: {amount}, unchanged'**
  String budgetTargetRowSame(String label, String amount);

  /// No description provided for @budgetTargetRowChange.
  ///
  /// In en, this message translates to:
  /// **'{label}: from {from} to {to}'**
  String budgetTargetRowChange(String label, String from, String to);

  /// No description provided for @budgetTargetRowChangeOver.
  ///
  /// In en, this message translates to:
  /// **'{label}: from {from} to {to}, Over budget'**
  String budgetTargetRowChangeOver(String label, String from, String to);

  /// No description provided for @budgetTargetFromTomorrow.
  ///
  /// In en, this message translates to:
  /// **'From tomorrow'**
  String get budgetTargetFromTomorrow;

  /// No description provided for @budgetTargetADay.
  ///
  /// In en, this message translates to:
  /// **'A day'**
  String get budgetTargetADay;

  /// No description provided for @budgetIconPersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal'**
  String get budgetIconPersonal;

  /// No description provided for @budgetIconFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get budgetIconFamily;

  /// No description provided for @budgetIconVacation.
  ///
  /// In en, this message translates to:
  /// **'Vacation'**
  String get budgetIconVacation;

  /// No description provided for @budgetIconWedding.
  ///
  /// In en, this message translates to:
  /// **'Wedding'**
  String get budgetIconWedding;

  /// No description provided for @budgetIconBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get budgetIconBusiness;

  /// No description provided for @budgetIconTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get budgetIconTravel;

  /// No description provided for @budgetIconHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get budgetIconHome;

  /// No description provided for @budgetColourPlum.
  ///
  /// In en, this message translates to:
  /// **'Plum'**
  String get budgetColourPlum;

  /// No description provided for @budgetColourBerry.
  ///
  /// In en, this message translates to:
  /// **'Berry'**
  String get budgetColourBerry;

  /// No description provided for @budgetColourBrown.
  ///
  /// In en, this message translates to:
  /// **'Brown'**
  String get budgetColourBrown;

  /// No description provided for @budgetColourMoss.
  ///
  /// In en, this message translates to:
  /// **'Moss'**
  String get budgetColourMoss;

  /// No description provided for @budgetColourPetrol.
  ///
  /// In en, this message translates to:
  /// **'Petrol'**
  String get budgetColourPetrol;

  /// No description provided for @budgetColourSlate.
  ///
  /// In en, this message translates to:
  /// **'Slate'**
  String get budgetColourSlate;

  /// No description provided for @budgetLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last day'**
  String get budgetLastDay;

  /// Beside “22 days left”: what each of those days gained when the budget was raised, “+₹136.36 each”.
  ///
  /// In en, this message translates to:
  /// **'+{amount} each'**
  String budgetDaysMoreEach(String amount);

  /// Beside “22 days left”: what each of those days lost when the budget was lowered.
  ///
  /// In en, this message translates to:
  /// **'−{amount} each'**
  String budgetDaysLessEach(String amount);

  /// No description provided for @budgetDaysMoreEachSpoken.
  ///
  /// In en, this message translates to:
  /// **'{amount} more each day'**
  String budgetDaysMoreEachSpoken(String amount);

  /// No description provided for @budgetDaysLessEachSpoken.
  ///
  /// In en, this message translates to:
  /// **'{amount} less each day'**
  String budgetDaysLessEachSpoken(String amount);

  /// No description provided for @budgetDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day left} other{{count} days left}}'**
  String budgetDaysLeft(int count);

  /// No description provided for @budgetAlreadyRunning.
  ///
  /// In en, this message translates to:
  /// **'{name} is already running, {dates}.'**
  String budgetAlreadyRunning(String name, String dates);

  /// No description provided for @budgetCarriesOn.
  ///
  /// In en, this message translates to:
  /// **'{name} carries on from it, {dates}.'**
  String budgetCarriesOn(String name, String dates);

  /// No description provided for @budgetOpenNamed.
  ///
  /// In en, this message translates to:
  /// **'Open {name}'**
  String budgetOpenNamed(String name);

  /// No description provided for @budgetOverOf.
  ///
  /// In en, this message translates to:
  /// **'{amount} over {total}'**
  String budgetOverOf(String amount, String total);

  /// No description provided for @budgetLeftOf.
  ///
  /// In en, this message translates to:
  /// **'{amount} left of {total}'**
  String budgetLeftOf(String amount, String total);

  /// No description provided for @budgetCarryOnHint.
  ///
  /// In en, this message translates to:
  /// **'Start a new budget period to carry on with the same amount and set-asides.'**
  String get budgetCarryOnHint;

  /// No description provided for @budgetEndedOn.
  ///
  /// In en, this message translates to:
  /// **'{name} ended {date}'**
  String budgetEndedOn(String name, String date);

  /// No description provided for @budgetNoSafeUntilRuns.
  ///
  /// In en, this message translates to:
  /// **'Today shows no Today\'s Safe Spending until a budget runs today.'**
  String get budgetNoSafeUntilRuns;

  /// Under a budget's figure in the list.
  ///
  /// In en, this message translates to:
  /// **'to spend'**
  String get budgetRowToSpend;

  /// Under a budget's figure in the list.
  ///
  /// In en, this message translates to:
  /// **'over'**
  String get budgetRowOver;

  /// Under a budget's figure in the list.
  ///
  /// In en, this message translates to:
  /// **'left'**
  String get budgetRowLeft;

  /// No description provided for @budgetRowToSpendSpoken.
  ///
  /// In en, this message translates to:
  /// **'{amount} to spend'**
  String budgetRowToSpendSpoken(String amount);

  /// No description provided for @budgetRowOverSpoken.
  ///
  /// In en, this message translates to:
  /// **'{amount} over'**
  String budgetRowOverSpoken(String amount);

  /// No description provided for @budgetRowLeftSpoken.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String budgetRowLeftSpoken(String amount);

  /// No description provided for @budgetActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get budgetActive;

  /// No description provided for @budgetActiveNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Active, not started'**
  String get budgetActiveNotStarted;

  /// No description provided for @budgetActiveEnded.
  ///
  /// In en, this message translates to:
  /// **'Active, ended'**
  String get budgetActiveEnded;

  /// No description provided for @budgetActiveArchived.
  ///
  /// In en, this message translates to:
  /// **'Active, archived'**
  String get budgetActiveArchived;

  /// No description provided for @budgetRowMeta.
  ///
  /// In en, this message translates to:
  /// **'{dates}, {when}'**
  String budgetRowMeta(String dates, String when);

  /// No description provided for @budgetListStillOnDevice.
  ///
  /// In en, this message translates to:
  /// **'They\'re still on this device. Try again in a moment.'**
  String get budgetListStillOnDevice;

  /// No description provided for @budgetLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading budgets'**
  String get budgetLoading;

  /// No description provided for @budgetListLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your budgets'**
  String get budgetListLoadFailed;

  /// No description provided for @budgetListEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No budgets yet'**
  String get budgetListEmptyTitle;

  /// No description provided for @budgetListEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'A budget has its own amount and dates. Create one to start tracking your spending.'**
  String get budgetListEmptyMessage;

  /// No description provided for @budgetListRunningToday.
  ///
  /// In en, this message translates to:
  /// **'Running today'**
  String get budgetListRunningToday;

  /// No description provided for @budgetListStartingLater.
  ///
  /// In en, this message translates to:
  /// **'Starting later'**
  String get budgetListStartingLater;

  /// No description provided for @budgetListEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get budgetListEnded;

  /// No description provided for @budgetCreateNewSpoken.
  ///
  /// In en, this message translates to:
  /// **'Create a new budget'**
  String get budgetCreateNewSpoken;

  /// No description provided for @budgetListArchivedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Archived budgets ({count})}}'**
  String budgetListArchivedCount(int count);

  /// No description provided for @budgetListShowAll.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Show all {count}}}'**
  String budgetListShowAll(int count);

  /// No description provided for @budgetStartMonthFrom.
  ///
  /// In en, this message translates to:
  /// **'Start {month} from {name}'**
  String budgetStartMonthFrom(String month, String name);

  /// No description provided for @budgetSwitchTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch budget'**
  String get budgetSwitchTitle;

  /// No description provided for @budgetSwitchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Today and Spending follow the active budget.'**
  String get budgetSwitchSubtitle;

  /// No description provided for @budgetManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get budgetManage;

  /// No description provided for @budgetSelectorFailedSpoken.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your budget. Tap to try again'**
  String get budgetSelectorFailedSpoken;

  /// No description provided for @budgetChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a budget'**
  String get budgetChoose;

  /// No description provided for @budgetSelectorSpoken.
  ///
  /// In en, this message translates to:
  /// **'Active budget {name}, {dates}. Tap to switch budget'**
  String budgetSelectorSpoken(String name, String dates);

  /// No description provided for @budgetSelectorFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your budget'**
  String get budgetSelectorFailed;

  /// No description provided for @budgetTapToRetry.
  ///
  /// In en, this message translates to:
  /// **'Tap to try again'**
  String get budgetTapToRetry;

  /// No description provided for @budgetNoneSelected.
  ///
  /// In en, this message translates to:
  /// **'No active budget selected'**
  String get budgetNoneSelected;

  /// No description provided for @budgetArchiveInstead.
  ///
  /// In en, this message translates to:
  /// **'Archive instead'**
  String get budgetArchiveInstead;

  /// No description provided for @budgetArchiveWhy.
  ///
  /// In en, this message translates to:
  /// **'Archive keeps every expense and has Undo.'**
  String get budgetArchiveWhy;

  /// No description provided for @budgetDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String budgetDeleteTitle(String name);

  /// No description provided for @budgetDeleteTitleExpenses.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete {name} and its {count} expense?} other{Delete {name} and its {count} expenses?}}'**
  String budgetDeleteTitleExpenses(int count, String name);

  /// Between two dates in the delete question: "1 to 30 Nov". Spaces on both sides.
  ///
  /// In en, this message translates to:
  /// **' to '**
  String get budgetDeleteRangeTo;

  /// The amount is drawn in bold.
  ///
  /// In en, this message translates to:
  /// **'{amount} spent from {dates}. Reports lose this period. This can\'t be undone.'**
  String budgetDeleteSpent(String amount, String dates);

  /// No description provided for @budgetTabLoadFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your budgets and expenses are still on this device. Try again in a moment.'**
  String get budgetTabLoadFailedMessage;

  /// No description provided for @budgetTabEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your first budget'**
  String get budgetTabEmptyTitle;

  /// No description provided for @budgetTabEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'A budget works out Today\'s Safe Spending and keeps every expense in context.'**
  String get budgetTabEmptyMessage;

  /// No description provided for @budgetPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have no budgets yet.'**
  String get budgetPickerEmpty;

  /// No description provided for @budgetNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get budgetNotStarted;

  /// No description provided for @budgetDetailsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Budget details'**
  String get budgetDetailsTooltip;

  /// No description provided for @budgetMoneyMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Where the {amount} is'**
  String budgetMoneyMapTitle(String amount);

  /// No description provided for @budgetUndoRefused.
  ///
  /// In en, this message translates to:
  /// **'You’ve added expenses to it. Delete the budget from Plan if you need to.'**
  String get budgetUndoRefused;

  /// No description provided for @budgetCurrencyLocked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} purchase in this budget is on a Pay later tab in {currency}. Move it to another {currency} budget or take it off its tab first.} other{{count} purchases in this budget are on Pay later tabs in {currency}. Move them to another {currency} budget or take them off their tab first.}}'**
  String budgetCurrencyLocked(int count, String currency);

  /// No description provided for @budgetNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Budget name cannot be empty.'**
  String get budgetNameEmpty;

  /// No description provided for @budgetAmountNotPositive.
  ///
  /// In en, this message translates to:
  /// **'Budget amount must be greater than zero.'**
  String get budgetAmountNotPositive;

  /// No description provided for @budgetEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'End date must be after the start date.'**
  String get budgetEndBeforeStart;

  /// No description provided for @budgetSetAsideNegative.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be negative.'**
  String get budgetSetAsideNegative;

  /// No description provided for @budgetSetAsideTooBig.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be more than the budget amount.'**
  String get budgetSetAsideTooBig;

  /// A length: "31 days".
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day} other{{count} days}}'**
  String onboardingDays(int count);

  /// No description provided for @onboardingRange.
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String onboardingRange(String start, String end);

  /// No description provided for @onboardingRangeFromToday.
  ///
  /// In en, this message translates to:
  /// **'Today to {end}'**
  String onboardingRangeFromToday(String end);

  /// The same range inside a sentence (lower case in English).
  ///
  /// In en, this message translates to:
  /// **'today to {end}'**
  String onboardingRangeFromTodayInSentence(String end);

  /// The end date and the length: "Mon 4 Jan, 31 days".
  ///
  /// In en, this message translates to:
  /// **'{date}, {days}'**
  String onboardingEndValue(String date, String days);

  /// After an amount: "₹1,000 a day".
  ///
  /// In en, this message translates to:
  /// **'a day'**
  String get onboardingADay;

  /// After an amount: "₹30,000 in total".
  ///
  /// In en, this message translates to:
  /// **'in total'**
  String get onboardingInTotal;

  /// After an amount: "₹967 left today".
  ///
  /// In en, this message translates to:
  /// **'left today'**
  String get onboardingLeftToday;

  /// After an amount: "₹967 a day from Thu 5 Nov".
  ///
  /// In en, this message translates to:
  /// **'a day from {date}'**
  String onboardingADayFrom(String date);

  /// No description provided for @onboardingFigureADay.
  ///
  /// In en, this message translates to:
  /// **'{amount} a day'**
  String onboardingFigureADay(String amount);

  /// No description provided for @onboardingFigureInTotal.
  ///
  /// In en, this message translates to:
  /// **'{amount} in total'**
  String onboardingFigureInTotal(String amount);

  /// No description provided for @onboardingFigureLeftToday.
  ///
  /// In en, this message translates to:
  /// **'{amount} left today'**
  String onboardingFigureLeftToday(String amount);

  /// No description provided for @onboardingFigureADayFrom.
  ///
  /// In en, this message translates to:
  /// **'{amount} a day from {date}'**
  String onboardingFigureADayFrom(String amount, String date);

  /// A phrase ended as a sentence.
  ///
  /// In en, this message translates to:
  /// **'{text}.'**
  String onboardingSentence(String text);

  /// Three spoken parts read one after another.
  ///
  /// In en, this message translates to:
  /// **'{first}. {second}. {third}'**
  String onboardingSpokenParts(String first, String second, String third);

  /// No description provided for @onboardingBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get onboardingBack;

  /// No description provided for @onboardingProgressLabel.
  ///
  /// In en, this message translates to:
  /// **'Setting up your budget'**
  String get onboardingProgressLabel;

  /// No description provided for @onboardingStepOf.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {count}'**
  String onboardingStepOf(int step, int count);

  /// No description provided for @onboardingStepShort.
  ///
  /// In en, this message translates to:
  /// **'{step} of {count}'**
  String onboardingStepShort(int step, int count);

  /// No description provided for @onboardingWelcomeHeadline.
  ///
  /// In en, this message translates to:
  /// **'See what you can spend today.'**
  String get onboardingWelcomeHeadline;

  /// No description provided for @onboardingWelcomeDescription.
  ///
  /// In en, this message translates to:
  /// **'Monivo splits your budget evenly across its days. What you don’t spend moves on to the days after.'**
  String get onboardingWelcomeDescription;

  /// No description provided for @onboardingWelcomePrivate.
  ///
  /// In en, this message translates to:
  /// **'No account needed. It all stays on this phone.'**
  String get onboardingWelcomePrivate;

  /// No description provided for @onboardingWelcomeSampleLabel.
  ///
  /// In en, this message translates to:
  /// **'Today’s share of a sample budget'**
  String get onboardingWelcomeSampleLabel;

  /// No description provided for @onboardingWelcomeImage.
  ///
  /// In en, this message translates to:
  /// **'Say you have {total} for {days}, drawn as a tangerine cut into days. Today’s share is taken out and drawn as today’s bar: {total} divided by {days} is {daily}, all of it left today.'**
  String onboardingWelcomeImage(String total, String days, String daily);

  /// No description provided for @onboardingWelcomeSum.
  ///
  /// In en, this message translates to:
  /// **'Say you have {total} for {days}.'**
  String onboardingWelcomeSum(String total, String days);

  /// No description provided for @onboardingPlayAgain.
  ///
  /// In en, this message translates to:
  /// **'Play again'**
  String get onboardingPlayAgain;

  /// No description provided for @onboardingSetUpMyBudget.
  ///
  /// In en, this message translates to:
  /// **'Set up my budget'**
  String get onboardingSetUpMyBudget;

  /// No description provided for @onboardingRestoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring…'**
  String get onboardingRestoring;

  /// No description provided for @onboardingRestoreFromBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get onboardingRestoreFromBackup;

  /// No description provided for @onboardingAmountHeading.
  ///
  /// In en, this message translates to:
  /// **'How much is your budget?'**
  String get onboardingAmountHeading;

  /// No description provided for @onboardingAmountModeGroup.
  ///
  /// In en, this message translates to:
  /// **'The amount is'**
  String get onboardingAmountModeGroup;

  /// No description provided for @onboardingAmountInTotal.
  ///
  /// In en, this message translates to:
  /// **'In total'**
  String get onboardingAmountInTotal;

  /// No description provided for @onboardingAmountADay.
  ///
  /// In en, this message translates to:
  /// **'A day'**
  String get onboardingAmountADay;

  /// No description provided for @onboardingNoAmount.
  ///
  /// In en, this message translates to:
  /// **'No amount yet'**
  String get onboardingNoAmount;

  /// No description provided for @onboardingAmountHintTotal.
  ///
  /// In en, this message translates to:
  /// **'Type the whole amount for the budget.'**
  String get onboardingAmountHintTotal;

  /// No description provided for @onboardingAmountHintDay.
  ///
  /// In en, this message translates to:
  /// **'Type what you can spend each day.'**
  String get onboardingAmountHintDay;

  /// No description provided for @onboardingAmountHintFix.
  ///
  /// In en, this message translates to:
  /// **'Fix the amount above to see what’s left today.'**
  String get onboardingAmountHintFix;

  /// No description provided for @onboardingAmountBarEmpty.
  ///
  /// In en, this message translates to:
  /// **'Home’s bar, empty until there is an amount.'**
  String get onboardingAmountBarEmpty;

  /// No description provided for @onboardingAmountBarDrawn.
  ///
  /// In en, this message translates to:
  /// **'{bar}, drawn as Home will show it.'**
  String onboardingAmountBarDrawn(String bar);

  /// No description provided for @onboardingAmountChooseNext.
  ///
  /// In en, this message translates to:
  /// **'You choose the days next.'**
  String get onboardingAmountChooseNext;

  /// No description provided for @onboardingAmountChangeNext.
  ///
  /// In en, this message translates to:
  /// **'You can change the days next.'**
  String get onboardingAmountChangeNext;

  /// No description provided for @onboardingAmountFallbackCurrency.
  ///
  /// In en, this message translates to:
  /// **'Showing Indian rupees. Tap {symbol} to pick yours.'**
  String onboardingAmountFallbackCurrency(String symbol);

  /// No description provided for @onboardingAmountOnePoint.
  ///
  /// In en, this message translates to:
  /// **'One decimal point only'**
  String get onboardingAmountOnePoint;

  /// No description provided for @onboardingAmountTwelveDigits.
  ///
  /// In en, this message translates to:
  /// **'12 digits at most'**
  String get onboardingAmountTwelveDigits;

  /// No description provided for @onboardingAmountDigitsOnly.
  ///
  /// In en, this message translates to:
  /// **'Digits only'**
  String get onboardingAmountDigitsOnly;

  /// No description provided for @onboardingAmountDecimalsAtMost.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} decimals at most}}'**
  String onboardingAmountDecimalsAtMost(int count);

  /// No description provided for @onboardingAmountHoldHint.
  ///
  /// In en, this message translates to:
  /// **'Hold delete to clear the whole amount.'**
  String get onboardingAmountHoldHint;

  /// No description provided for @onboardingAmountCurrencyKey.
  ///
  /// In en, this message translates to:
  /// **'Currency: {name}. Change'**
  String onboardingAmountCurrencyKey(String name);

  /// No description provided for @onboardingAmountTooSmall.
  ///
  /// In en, this message translates to:
  /// **'That’s less than {minor} a day. Enter a larger amount.'**
  String onboardingAmountTooSmall(String minor);

  /// No description provided for @onboardingCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get onboardingCurrency;

  /// No description provided for @onboardingAmountSubByDayPast.
  ///
  /// In en, this message translates to:
  /// **'{typed} a day from {start} makes {total}, spread over the {left} left.'**
  String onboardingAmountSubByDayPast(
    String typed,
    String start,
    String total,
    String left,
  );

  /// No description provided for @onboardingAmountSubPast.
  ///
  /// In en, this message translates to:
  /// **'{total} over the {left} left, to {end}.'**
  String onboardingAmountSubPast(String total, String left, String end);

  /// No description provided for @onboardingAmountSubTotal.
  ///
  /// In en, this message translates to:
  /// **'{total} for {days}, {range}.'**
  String onboardingAmountSubTotal(String total, String days, String range);

  /// No description provided for @onboardingAmountSubTotalByDay.
  ///
  /// In en, this message translates to:
  /// **'{total} in total for {days}, {range}.'**
  String onboardingAmountSubTotalByDay(String total, String days, String range);

  /// No description provided for @onboardingDatesHeading.
  ///
  /// In en, this message translates to:
  /// **'When does it end?'**
  String get onboardingDatesHeading;

  /// No description provided for @onboardingDatesMovedBoth.
  ///
  /// In en, this message translates to:
  /// **'Start and end moved a day at midnight.'**
  String get onboardingDatesMovedBoth;

  /// No description provided for @onboardingDatesMovedStart.
  ///
  /// In en, this message translates to:
  /// **'Start moved a day at midnight.'**
  String get onboardingDatesMovedStart;

  /// No description provided for @onboardingDatesSetAmountFirst.
  ///
  /// In en, this message translates to:
  /// **'Go back and set an amount first.'**
  String get onboardingDatesSetAmountFirst;

  /// No description provided for @onboardingDatesByDayPast.
  ///
  /// In en, this message translates to:
  /// **'{per} a day for {days}. With {left} left, that’s {daily} a day from today.'**
  String onboardingDatesByDayPast(
    String per,
    String days,
    String left,
    String daily,
  );

  /// No description provided for @onboardingDatesByDay.
  ///
  /// In en, this message translates to:
  /// **'{per} a day for {days}'**
  String onboardingDatesByDay(String per, String days);

  /// No description provided for @onboardingDatesSpreadFrom.
  ///
  /// In en, this message translates to:
  /// **'{total} spread over {days} from {start}'**
  String onboardingDatesSpreadFrom(String total, String days, String start);

  /// No description provided for @onboardingDatesSpreadLeft.
  ///
  /// In en, this message translates to:
  /// **'{total} spread over the {left} left, today included'**
  String onboardingDatesSpreadLeft(String total, String left);

  /// No description provided for @onboardingDatesSpread.
  ///
  /// In en, this message translates to:
  /// **'{total} spread over {days}, today included'**
  String onboardingDatesSpread(String total, String days);

  /// No description provided for @onboardingDatesOnlyToday.
  ///
  /// In en, this message translates to:
  /// **'Only today is left, so all of it is today’s.'**
  String get onboardingDatesOnlyToday;

  /// No description provided for @onboardingDatesOnlyLeft.
  ///
  /// In en, this message translates to:
  /// **'Only {left} of {count} are left.'**
  String onboardingDatesOnlyLeft(String left, int count);

  /// No description provided for @onboardingDatesSpeechTotal.
  ///
  /// In en, this message translates to:
  /// **'{figure} in total. {range}.'**
  String onboardingDatesSpeechTotal(String figure, String range);

  /// No description provided for @onboardingDatesSpeechDay.
  ///
  /// In en, this message translates to:
  /// **'{figure} a day. {range}.'**
  String onboardingDatesSpeechDay(String figure, String range);

  /// No description provided for @onboardingEndOfMonth.
  ///
  /// In en, this message translates to:
  /// **'End of {month}'**
  String onboardingEndOfMonth(String month);

  /// No description provided for @onboardingWeeksExactly.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} week exactly} other{{count} weeks exactly}}'**
  String onboardingWeeksExactly(int count);

  /// No description provided for @onboardingWeeksAndDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} week and {days}} other{{count} weeks and {days}}}'**
  String onboardingWeeksAndDays(int count, String days);

  /// No description provided for @onboardingStartsToday.
  ///
  /// In en, this message translates to:
  /// **'Starts today'**
  String get onboardingStartsToday;

  /// No description provided for @onboardingStartsTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Starts tomorrow'**
  String get onboardingStartsTomorrow;

  /// No description provided for @onboardingStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get onboardingStarts;

  /// No description provided for @onboardingStartedYesterday.
  ///
  /// In en, this message translates to:
  /// **'Started yesterday'**
  String get onboardingStartedYesterday;

  /// No description provided for @onboardingStarted.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get onboardingStarted;

  /// "Starts today, Mon 4 Jan".
  ///
  /// In en, this message translates to:
  /// **'{lead}, {date}'**
  String onboardingStartLineRelative(String lead, String date);

  /// "Starts Mon 4 Jan".
  ///
  /// In en, this message translates to:
  /// **'{lead} {date}'**
  String onboardingStartLine(String lead, String date);

  /// No description provided for @onboardingChangeStart.
  ///
  /// In en, this message translates to:
  /// **'Change the start date, {lead} {date}'**
  String onboardingChangeStart(String lead, String date);

  /// No description provided for @onboardingDayEarlier.
  ///
  /// In en, this message translates to:
  /// **'A day earlier'**
  String get onboardingDayEarlier;

  /// No description provided for @onboardingDayLater.
  ///
  /// In en, this message translates to:
  /// **'A day later'**
  String get onboardingDayLater;

  /// No description provided for @onboardingEndsLabel.
  ///
  /// In en, this message translates to:
  /// **'Pick an end, or drag the line'**
  String get onboardingEndsLabel;

  /// No description provided for @onboardingEndAMonth.
  ///
  /// In en, this message translates to:
  /// **'A month'**
  String get onboardingEndAMonth;

  /// No description provided for @onboardingEndThreeMonths.
  ///
  /// In en, this message translates to:
  /// **'Three months'**
  String get onboardingEndThreeMonths;

  /// No description provided for @onboardingEndDayBeforePayday.
  ///
  /// In en, this message translates to:
  /// **'Day before payday'**
  String get onboardingEndDayBeforePayday;

  /// No description provided for @onboardingChangePayday.
  ///
  /// In en, this message translates to:
  /// **'Change payday'**
  String get onboardingChangePayday;

  /// No description provided for @onboardingSetPayday.
  ///
  /// In en, this message translates to:
  /// **'Set payday'**
  String get onboardingSetPayday;

  /// No description provided for @onboardingSetPaydayLabel.
  ///
  /// In en, this message translates to:
  /// **'Day before payday, set your payday'**
  String get onboardingSetPaydayLabel;

  /// No description provided for @onboardingOpensSheet.
  ///
  /// In en, this message translates to:
  /// **'Opens a sheet'**
  String get onboardingOpensSheet;

  /// No description provided for @onboardingEndMeta.
  ///
  /// In en, this message translates to:
  /// **'{date} · {days}'**
  String onboardingEndMeta(String date, String days);

  /// No description provided for @onboardingEndDate.
  ///
  /// In en, this message translates to:
  /// **'End date'**
  String get onboardingEndDate;

  /// No description provided for @onboardingPaidOnLastWorkingDay.
  ///
  /// In en, this message translates to:
  /// **'Paid on the last working day'**
  String get onboardingPaidOnLastWorkingDay;

  /// "Paid on the 7th": the day of the month, an ordinal in English.
  ///
  /// In en, this message translates to:
  /// **'Paid on the {ordinal}'**
  String onboardingPaidOn(String ordinal);

  /// No description provided for @onboardingPaydaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Which day does your pay usually arrive? The budget ends the day before.'**
  String get onboardingPaydaySubtitle;

  /// No description provided for @onboardingPayDay.
  ///
  /// In en, this message translates to:
  /// **'Pay day'**
  String get onboardingPayDay;

  /// No description provided for @onboardingLastWorkingDay.
  ///
  /// In en, this message translates to:
  /// **'Last working day'**
  String get onboardingLastWorkingDay;

  /// No description provided for @onboardingEndOn.
  ///
  /// In en, this message translates to:
  /// **'End on {date}'**
  String onboardingEndOn(String date);

  /// No description provided for @onboardingPaydayLengthFigure.
  ///
  /// In en, this message translates to:
  /// **'{days}, {figure} {word}'**
  String onboardingPaydayLengthFigure(String days, String figure, String word);

  /// No description provided for @onboardingPaydaySkippedAfterStart.
  ///
  /// In en, this message translates to:
  /// **'{payday} is the day after the start, too soon for a budget, so it runs to the payday after: ends {end}, {length}.'**
  String onboardingPaydaySkippedAfterStart(
    String payday,
    String end,
    String length,
  );

  /// No description provided for @onboardingPaydaySkippedTomorrow.
  ///
  /// In en, this message translates to:
  /// **'{payday} is tomorrow, too soon for a budget, so it runs to the payday after: ends {end}, {length}.'**
  String onboardingPaydaySkippedTomorrow(
    String payday,
    String end,
    String length,
  );

  /// No description provided for @onboardingPaydaySkippedIn.
  ///
  /// In en, this message translates to:
  /// **'{payday} is in {away}, too soon for a budget, so it runs to the payday after: ends {end}, {length}.'**
  String onboardingPaydaySkippedIn(
    String payday,
    String away,
    String end,
    String length,
  );

  /// No description provided for @onboardingPaydayNext.
  ///
  /// In en, this message translates to:
  /// **'Next payday {payday}. Ends {end}, {length}.'**
  String onboardingPaydayNext(String payday, String end, String length);

  /// No description provided for @onboardingPaydayNextLastWorking.
  ///
  /// In en, this message translates to:
  /// **'Next payday {payday}, the last working day of {month}. Ends {end}, {length}. Holidays aren’t known, so check it.'**
  String onboardingPaydayNextLastWorking(
    String payday,
    String month,
    String end,
    String length,
  );

  /// No description provided for @onboardingStartDateTitle.
  ///
  /// In en, this message translates to:
  /// **'Start date'**
  String get onboardingStartDateTitle;

  /// No description provided for @onboardingStartDateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick the first day. The end moves with it.'**
  String get onboardingStartDateSubtitle;

  /// No description provided for @onboardingStartOn.
  ///
  /// In en, this message translates to:
  /// **'Start on {date}'**
  String onboardingStartOn(String date);

  /// No description provided for @onboardingCalendarToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get onboardingCalendarToday;

  /// No description provided for @onboardingCalendarStart.
  ///
  /// In en, this message translates to:
  /// **'start'**
  String get onboardingCalendarStart;

  /// No description provided for @onboardingCalendarEnd.
  ///
  /// In en, this message translates to:
  /// **'end'**
  String get onboardingCalendarEnd;

  /// No description provided for @onboardingCalendarNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'not available'**
  String get onboardingCalendarNotAvailable;

  /// No description provided for @onboardingReadyHeading.
  ///
  /// In en, this message translates to:
  /// **'Check your budget, then create it'**
  String get onboardingReadyHeading;

  /// No description provided for @onboardingReadyAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get onboardingReadyAmount;

  /// No description provided for @onboardingReadyDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get onboardingReadyDays;

  /// No description provided for @onboardingReadyName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get onboardingReadyName;

  /// No description provided for @onboardingCreateBudget.
  ///
  /// In en, this message translates to:
  /// **'Create budget'**
  String get onboardingCreateBudget;

  /// No description provided for @onboardingReadyNoAmountLine.
  ///
  /// In en, this message translates to:
  /// **'Add an amount to see today’s figure.'**
  String get onboardingReadyNoAmountLine;

  /// No description provided for @onboardingReadyAmountReason.
  ///
  /// In en, this message translates to:
  /// **'Add an amount first: tap Amount to add one.'**
  String get onboardingReadyAmountReason;

  /// No description provided for @onboardingReadyDaysReason.
  ///
  /// In en, this message translates to:
  /// **'A budget needs at least 2 days: tap Days to change them.'**
  String get onboardingReadyDaysReason;

  /// No description provided for @onboardingReadyFixedNotStarted.
  ///
  /// In en, this message translates to:
  /// **'From {date}, fixed each day until midnight'**
  String onboardingReadyFixedNotStarted(String date);

  /// No description provided for @onboardingReadyHeroToday.
  ///
  /// In en, this message translates to:
  /// **'Today’s Safe Spending: {amount} today'**
  String onboardingReadyHeroToday(String amount);

  /// No description provided for @onboardingReadyAmountByDay.
  ///
  /// In en, this message translates to:
  /// **'{day} a day, {total} in total'**
  String onboardingReadyAmountByDay(String day, String total);

  /// No description provided for @onboardingReadyDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{left} of {count} days left'**
  String onboardingReadyDaysLeft(int left, int count);

  /// No description provided for @onboardingReadyDaysWords.
  ///
  /// In en, this message translates to:
  /// **'{count}, {start} to {end}'**
  String onboardingReadyDaysWords(String count, String start, String end);

  /// No description provided for @onboardingReadyCurrencyWords.
  ///
  /// In en, this message translates to:
  /// **'{name} ({code})'**
  String onboardingReadyCurrencyWords(String name, String code);

  /// No description provided for @onboardingReadyCreatedNotStarted.
  ///
  /// In en, this message translates to:
  /// **'{name} created. {amount} a day from {date}.'**
  String onboardingReadyCreatedNotStarted(
    String name,
    String amount,
    String date,
  );

  /// No description provided for @onboardingReadyCreated.
  ///
  /// In en, this message translates to:
  /// **'{name} created. Today’s Safe Spending is {amount}.'**
  String onboardingReadyCreated(String name, String amount);

  /// No description provided for @onboardingReadyRowLabel.
  ///
  /// In en, this message translates to:
  /// **'{term}: {value}. Change'**
  String onboardingReadyRowLabel(String term, String value);

  /// No description provided for @onboardingReadyNameHint.
  ///
  /// In en, this message translates to:
  /// **'If you leave it empty, it’s called “{name}”.'**
  String onboardingReadyNameHint(String name);

  /// No description provided for @onboardingCompleteDetails.
  ///
  /// In en, this message translates to:
  /// **'Please complete all budget details'**
  String get onboardingCompleteDetails;

  /// No description provided for @onboardingCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create your budget. Try again.'**
  String get onboardingCreateFailed;

  /// No description provided for @onboardingRestoreFinishFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup restored, but couldn\'t finish setting up. Try again.'**
  String get onboardingRestoreFinishFailed;

  /// No description provided for @onboardingEndTooSoon.
  ///
  /// In en, this message translates to:
  /// **'The end has to be at least a day after the start.'**
  String get onboardingEndTooSoon;

  /// No description provided for @onboardingYearLongest.
  ///
  /// In en, this message translates to:
  /// **'A year is the longest.'**
  String get onboardingYearLongest;

  /// No description provided for @onboardingAlreadyOver.
  ///
  /// In en, this message translates to:
  /// **'These dates are already over. Pick an end from today on.'**
  String get onboardingAlreadyOver;

  /// No description provided for @onboardingStartOutOfRange.
  ///
  /// In en, this message translates to:
  /// **'Pick a start from a month ago to a year ahead.'**
  String get onboardingStartOutOfRange;

  /// No description provided for @onboardingShortestNote.
  ///
  /// In en, this message translates to:
  /// **'2 days is the shortest.'**
  String get onboardingShortestNote;

  /// No description provided for @onboardingBeforeTodayNote.
  ///
  /// In en, this message translates to:
  /// **'It can’t end before today.'**
  String get onboardingBeforeTodayNote;

  /// No description provided for @lockHeading.
  ///
  /// In en, this message translates to:
  /// **'Monivo is locked'**
  String get lockHeading;

  /// No description provided for @lockWithFingerprint.
  ///
  /// In en, this message translates to:
  /// **'Unlock with your fingerprint to see today’s amount.'**
  String get lockWithFingerprint;

  /// No description provided for @lockWithFace.
  ///
  /// In en, this message translates to:
  /// **'Unlock with your face to see today’s amount.'**
  String get lockWithFace;

  /// No description provided for @lockWithBiometrics.
  ///
  /// In en, this message translates to:
  /// **'Unlock with your fingerprint or face to see today’s amount.'**
  String get lockWithBiometrics;

  /// No description provided for @lockWithPasscode.
  ///
  /// In en, this message translates to:
  /// **'Unlock with your passcode to see today’s amount.'**
  String get lockWithPasscode;

  /// No description provided for @lockWithScreenLock.
  ///
  /// In en, this message translates to:
  /// **'Unlock with your phone’s screen lock (PIN, pattern or password) to see today’s amount.'**
  String get lockWithScreenLock;

  /// No description provided for @lockUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get lockUnlock;

  /// No description provided for @lockNotUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Not unlocked. Tap Unlock to try again.'**
  String get lockNotUnlocked;

  /// No description provided for @lockNoScreenLock.
  ///
  /// In en, this message translates to:
  /// **'This phone has no screen lock or fingerprint set up, so Monivo can\'t confirm it\'s you. Set up a screen lock in your phone\'s settings, then tap Unlock.'**
  String get lockNoScreenLock;

  /// No description provided for @lockLockedOut.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Unlock your phone with its PIN or password, then tap Unlock.'**
  String get lockLockedOut;

  /// No description provided for @lockCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t confirm it\'s you. Tap Unlock to try again.'**
  String get lockCheckFailed;

  /// No description provided for @navMain.
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get navMain;

  /// No description provided for @navDragHint.
  ///
  /// In en, this message translates to:
  /// **'Drag along the dock to switch'**
  String get navDragHint;

  /// No description provided for @navAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get navAddExpense;

  /// No description provided for @coreLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get coreLoading;

  /// No description provided for @coreLoadingHome.
  ///
  /// In en, this message translates to:
  /// **'Loading Home'**
  String get coreLoadingHome;

  /// No description provided for @coreLoadingExpenses.
  ///
  /// In en, this message translates to:
  /// **'Loading expenses'**
  String get coreLoadingExpenses;

  /// No description provided for @coreSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get coreSaved;

  /// No description provided for @coreClearAmount.
  ///
  /// In en, this message translates to:
  /// **'Clear amount'**
  String get coreClearAmount;

  /// No description provided for @coreDecimalPoint.
  ///
  /// In en, this message translates to:
  /// **'Decimal point'**
  String get coreDecimalPoint;

  /// No description provided for @coreDeleteDigit.
  ///
  /// In en, this message translates to:
  /// **'Delete digit'**
  String get coreDeleteDigit;

  /// No description provided for @coreDeleteHold.
  ///
  /// In en, this message translates to:
  /// **'Delete (hold to clear)'**
  String get coreDeleteHold;

  /// No description provided for @coreUndone.
  ///
  /// In en, this message translates to:
  /// **'Undone'**
  String get coreUndone;

  /// No description provided for @coreAboutThing.
  ///
  /// In en, this message translates to:
  /// **'About {title}'**
  String coreAboutThing(String title);

  /// No description provided for @coreInfoWhat.
  ///
  /// In en, this message translates to:
  /// **'What is this?'**
  String get coreInfoWhat;

  /// No description provided for @coreInfoHow.
  ///
  /// In en, this message translates to:
  /// **'How is it calculated?'**
  String get coreInfoHow;

  /// No description provided for @coreInfoExample.
  ///
  /// In en, this message translates to:
  /// **'Example'**
  String get coreInfoExample;

  /// No description provided for @coreInfoGoodToKnow.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get coreInfoGoodToKnow;

  /// No description provided for @coreNotificationsOn.
  ///
  /// In en, this message translates to:
  /// **'Notifications are on. Reminders will arrive.'**
  String get coreNotificationsOn;

  /// No description provided for @coreNotificationsBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked for Monivo'**
  String get coreNotificationsBlocked;

  /// No description provided for @coreRemindersNeedOn.
  ///
  /// In en, this message translates to:
  /// **'Reminders won\'t arrive until notifications are on.'**
  String get coreRemindersNeedOn;

  /// No description provided for @coreRemindersNeedAllow.
  ///
  /// In en, this message translates to:
  /// **'Reminders won\'t arrive until you allow notifications.'**
  String get coreRemindersNeedAllow;

  /// No description provided for @coreOpenNotificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Open notification settings'**
  String get coreOpenNotificationSettings;

  /// No description provided for @coreAllowNotifications.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get coreAllowNotifications;

  /// No description provided for @coreSetUpScreenLock.
  ///
  /// In en, this message translates to:
  /// **'Set up screen lock'**
  String get coreSetUpScreenLock;

  /// No description provided for @coreOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get coreOpenSettings;

  /// No description provided for @corePasscodeHint.
  ///
  /// In en, this message translates to:
  /// **'Turn on a passcode in Settings, Face ID & Passcode.'**
  String get corePasscodeHint;

  /// No description provided for @coreCurrencyDollars.
  ///
  /// In en, this message translates to:
  /// **'dollars'**
  String get coreCurrencyDollars;

  /// No description provided for @coreCurrencyEuros.
  ///
  /// In en, this message translates to:
  /// **'euros'**
  String get coreCurrencyEuros;

  /// No description provided for @coreCurrencyPounds.
  ///
  /// In en, this message translates to:
  /// **'pounds'**
  String get coreCurrencyPounds;

  /// No description provided for @coreCurrencyYen.
  ///
  /// In en, this message translates to:
  /// **'yen'**
  String get coreCurrencyYen;

  /// No description provided for @coreCurrencyRupees.
  ///
  /// In en, this message translates to:
  /// **'rupees'**
  String get coreCurrencyRupees;

  /// The yen named at the start of a sentence ("Yen has no decimals.").
  ///
  /// In en, this message translates to:
  /// **'Yen'**
  String get coreCurrencyYenName;

  /// No description provided for @termsRemainingBudget.
  ///
  /// In en, this message translates to:
  /// **'Remaining budget'**
  String get termsRemainingBudget;

  /// No description provided for @termsNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get termsNotStarted;

  /// No description provided for @termsMakeActive.
  ///
  /// In en, this message translates to:
  /// **'Make active'**
  String get termsMakeActive;

  /// No description provided for @validationAmountEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount.'**
  String get validationAmountEmpty;

  /// No description provided for @validationAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number.'**
  String get validationAmountInvalid;

  /// No description provided for @validationAmountNotPositive.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than zero.'**
  String get validationAmountNotPositive;

  /// No description provided for @validationAmountTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount less than {max}.'**
  String validationAmountTooLarge(String max);

  /// No description provided for @validationTooManyDecimals.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Use up to {count} decimal place.} other{Use up to {count} decimal places.}}'**
  String validationTooManyDecimals(int count);

  /// No description provided for @validationNoDecimals.
  ///
  /// In en, this message translates to:
  /// **'{currency} has no decimals.'**
  String validationNoDecimals(String currency);

  /// No description provided for @validationPastedWhole.
  ///
  /// In en, this message translates to:
  /// **'{currency} has no decimals, so it’s {figure}.'**
  String validationPastedWhole(String currency, String figure);

  /// No description provided for @validationPastedNothing.
  ///
  /// In en, this message translates to:
  /// **'No amount in that text.'**
  String get validationPastedNothing;

  /// No description provided for @validationPastedTooMany.
  ///
  /// In en, this message translates to:
  /// **'Copy just the amount.'**
  String get validationPastedTooMany;

  /// No description provided for @validationPastedOtherCurrency.
  ///
  /// In en, this message translates to:
  /// **'That’s in {name}. Type it in {own}.'**
  String validationPastedOtherCurrency(String name, String own);

  /// No description provided for @validationPastedOtherCurrencyOr.
  ///
  /// In en, this message translates to:
  /// **'That’s in {name}. Type it in {own}, or'**
  String validationPastedOtherCurrencyOr(String name, String own);

  /// No description provided for @validationConvertIt.
  ///
  /// In en, this message translates to:
  /// **'convert it'**
  String get validationConvertIt;

  /// No description provided for @validationConvertItLabel.
  ///
  /// In en, this message translates to:
  /// **'Convert {digits} {name}'**
  String validationConvertItLabel(String digits, String name);

  /// No description provided for @validationBudgetNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Give your budget a name.'**
  String get validationBudgetNameEmpty;

  /// No description provided for @validationBillNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Give the bill a name.'**
  String get validationBillNameEmpty;

  /// No description provided for @validationNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'{max, plural, other{Keep the name under {max} characters.}}'**
  String validationNameTooLong(int max);

  /// No description provided for @validationNoteTooLong.
  ///
  /// In en, this message translates to:
  /// **'{max, plural, other{Keep the note under {max} characters.}}'**
  String validationNoteTooLong(int max);

  /// No description provided for @validationEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The end date must be after the start date.'**
  String get validationEndBeforeStart;

  /// No description provided for @validationCategoryMissing.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get validationCategoryMissing;

  /// No description provided for @validationDateMissing.
  ///
  /// In en, this message translates to:
  /// **'Choose a date.'**
  String get validationDateMissing;

  /// No description provided for @validationDateInFuture.
  ///
  /// In en, this message translates to:
  /// **'The date can\'t be in the future.'**
  String get validationDateInFuture;

  /// The end of a list said in a sentence ("Rent, Gym and Water"): items are the earlier ones, joined with commonListSeparator.
  ///
  /// In en, this message translates to:
  /// **'{items} and {last}'**
  String homeListAnd(String items, String last);

  /// Dates: "1 to 31 Dec", "15 Nov to 14 Dec".
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String homeRange(String start, String end);

  /// No description provided for @homeRangeStatus.
  ///
  /// In en, this message translates to:
  /// **'{range}, {status}'**
  String homeRangeStatus(String range, String status);

  /// No description provided for @homeWhenTomorrow.
  ///
  /// In en, this message translates to:
  /// **'tomorrow'**
  String get homeWhenTomorrow;

  /// No description provided for @homeInNDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{in {count} days}}'**
  String homeInNDays(int count);

  /// No description provided for @homeCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t create the budget. Try again.'**
  String get homeCreateFailed;

  /// No description provided for @homeStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t start the budget. Try again.'**
  String get homeStartFailed;

  /// No description provided for @homeUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t undo that. Try again.'**
  String get homeUndoFailed;

  /// No description provided for @homeRunningToday.
  ///
  /// In en, this message translates to:
  /// **'Running today'**
  String get homeRunningToday;

  /// No description provided for @homeOwnAmount.
  ///
  /// In en, this message translates to:
  /// **'Its own amount'**
  String get homeOwnAmount;

  /// No description provided for @homeADay.
  ///
  /// In en, this message translates to:
  /// **'a day'**
  String get homeADay;

  /// No description provided for @homeRunningSpoken.
  ///
  /// In en, this message translates to:
  /// **'{name} runs today: {amount} safe today. {action}.'**
  String homeRunningSpoken(String name, String amount, String action);

  /// No description provided for @homeRunningSpokenStatus.
  ///
  /// In en, this message translates to:
  /// **'{name} runs today: {amount} safe today, {status}. {action}.'**
  String homeRunningSpokenStatus(
    String name,
    String amount,
    String status,
    String action,
  );

  /// No description provided for @homeMakeItActive.
  ///
  /// In en, this message translates to:
  /// **'Make it your active budget'**
  String get homeMakeItActive;

  /// No description provided for @homeNoBudget.
  ///
  /// In en, this message translates to:
  /// **'No budget yet'**
  String get homeNoBudget;

  /// No description provided for @homeNoneActive.
  ///
  /// In en, this message translates to:
  /// **'No active budget'**
  String get homeNoneActive;

  /// No description provided for @homeNoneActiveSpoken.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{No active budget. {names} runs today. Switch budget} other{No active budget. {names} run today. Switch budget}}'**
  String homeNoneActiveSpoken(int count, String names);

  /// No description provided for @homeWouldBeKicker.
  ///
  /// In en, this message translates to:
  /// **'Today’s Safe Spending would be'**
  String get homeWouldBeKicker;

  /// No description provided for @homeEnterAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount to see Today’s Safe Spending here.'**
  String get homeEnterAmount;

  /// No description provided for @homeWorkedOutFrom.
  ///
  /// In en, this message translates to:
  /// **'Worked out from what you have and the days until your next pay.'**
  String get homeWorkedOutFrom;

  /// No description provided for @homeHowMuch.
  ///
  /// In en, this message translates to:
  /// **'How much do you have until your next pay?'**
  String get homeHowMuch;

  /// No description provided for @homeAmountHint.
  ///
  /// In en, this message translates to:
  /// **'Money you have now'**
  String get homeAmountHint;

  /// No description provided for @homeAddMoneyFirst.
  ///
  /// In en, this message translates to:
  /// **'Add the money you have first'**
  String get homeAddMoneyFirst;

  /// No description provided for @homeTooMuch.
  ///
  /// In en, this message translates to:
  /// **'That’s more than Monivo can hold'**
  String get homeTooMuch;

  /// No description provided for @homeNextPay.
  ///
  /// In en, this message translates to:
  /// **'Next pay arrives'**
  String get homeNextPay;

  /// No description provided for @homePaydaySetsEnd.
  ///
  /// In en, this message translates to:
  /// **'The budget starts today and ends the day before your pay.'**
  String get homePaydaySetsEnd;

  /// No description provided for @homePickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get homePickDate;

  /// No description provided for @homeWhenPaid.
  ///
  /// In en, this message translates to:
  /// **'When does your next pay arrive?'**
  String get homeWhenPaid;

  /// No description provided for @homeStartBudget.
  ///
  /// In en, this message translates to:
  /// **'Start budget'**
  String get homeStartBudget;

  /// No description provided for @homeMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get homeMoreOptions;

  /// No description provided for @homeRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup'**
  String get homeRestore;

  /// No description provided for @homeRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t restore that backup.'**
  String get homeRestoreFailed;

  /// No description provided for @homeUseOne.
  ///
  /// In en, this message translates to:
  /// **'Or use a budget you have'**
  String get homeUseOne;

  /// No description provided for @homeOverDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{total} over {count} day, today to {end}. Bills, money kept aside and a savings goal can be added next.} other{{total} over {count} days, today to {end}. Bills, money kept aside and a savings goal can be added next.}}'**
  String homeOverDays(int count, String total, String end);

  /// No description provided for @homeLessBills.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{total} less {bills} of bills, over {count} day, today to {end}.} other{{total} less {bills} of bills, over {count} days, today to {end}.}}'**
  String homeLessBills(int count, String total, String bills, String end);

  /// No description provided for @homeFromArchived.
  ///
  /// In en, this message translates to:
  /// **'From {name}, now archived.'**
  String homeFromArchived(String name);

  /// No description provided for @homeArchivedBillsMove.
  ///
  /// In en, this message translates to:
  /// **'Its unpaid bills move to the new budget: {bills}.'**
  String homeArchivedBillsMove(String bills);

  /// No description provided for @homeNotLinkedNotSetAside.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} isn’t linked, so it isn’t set aside.} other{{names} aren’t linked, so they aren’t set aside.}}'**
  String homeNotLinkedNotSetAside(int count, String names);

  /// No description provided for @homeWouldBe.
  ///
  /// In en, this message translates to:
  /// **'Today’s Safe Spending would be {figure}, fixed until midnight.'**
  String homeWouldBe(String figure);

  /// No description provided for @homeBudgetStarted.
  ///
  /// In en, this message translates to:
  /// **'{name} budget started.'**
  String homeBudgetStarted(String name);

  /// No description provided for @homeStartsFrom.
  ///
  /// In en, this message translates to:
  /// **'From {date}, if nothing changes. Not for today.'**
  String homeStartsFrom(String date);

  /// No description provided for @homeFirstDaySpoken.
  ///
  /// In en, this message translates to:
  /// **'Not started. {name} starts {date}, {when}. Its first day’s Safe Spending: {figure}, if nothing changes. Not for today. Show how it’s worked out.'**
  String homeFirstDaySpoken(
    String name,
    String date,
    String when,
    String figure,
  );

  /// No description provided for @homeFreeToSpendLower.
  ///
  /// In en, this message translates to:
  /// **'free to spend'**
  String get homeFreeToSpendLower;

  /// No description provided for @homeNoneRunsToday.
  ///
  /// In en, this message translates to:
  /// **'No budget runs today.'**
  String get homeNoneRunsToday;

  /// No description provided for @homeNotCounted.
  ///
  /// In en, this message translates to:
  /// **'What you spend before {date} isn’t counted in {name}.'**
  String homeNotCounted(String date, String name);

  /// No description provided for @homeStartTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Start it today instead?'**
  String get homeStartTodayTitle;

  /// No description provided for @homeStartTodayWhy.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{From today it runs {count} day, at about {daily} a day. Spending from today would count in it.} other{From today it runs {count} days, at about {daily} a day. Spending from today would count in it.}}'**
  String homeStartTodayWhy(int count, String daily);

  /// No description provided for @homeSeeWhatChanges.
  ///
  /// In en, this message translates to:
  /// **'See what changes'**
  String get homeSeeWhatChanges;

  /// No description provided for @homeStartTodaySheet.
  ///
  /// In en, this message translates to:
  /// **'Start {name} today?'**
  String homeStartTodaySheet(String name);

  /// No description provided for @homeAsPlanned.
  ///
  /// In en, this message translates to:
  /// **'As planned'**
  String get homeAsPlanned;

  /// No description provided for @homeFromToday.
  ///
  /// In en, this message translates to:
  /// **'From today'**
  String get homeFromToday;

  /// No description provided for @homeAbout.
  ///
  /// In en, this message translates to:
  /// **'about {amount}'**
  String homeAbout(String amount);

  /// No description provided for @homeCountsFromToday.
  ///
  /// In en, this message translates to:
  /// **'What you spend from today counts in {name}. The amount stays the same, over more days.'**
  String homeCountsFromToday(String name);

  /// No description provided for @homeStartNamedToday.
  ///
  /// In en, this message translates to:
  /// **'Start {name} today'**
  String homeStartNamedToday(String name);

  /// No description provided for @homeKeepStart.
  ///
  /// In en, this message translates to:
  /// **'Keep {date}'**
  String homeKeepStart(String date);

  /// No description provided for @homeStartsToday.
  ///
  /// In en, this message translates to:
  /// **'{name} starts today.'**
  String homeStartsToday(String name);

  /// No description provided for @homeStartsOn.
  ///
  /// In en, this message translates to:
  /// **'{name} starts {date}'**
  String homeStartsOn(String name, String date);

  /// No description provided for @homeADayFromThen.
  ///
  /// In en, this message translates to:
  /// **'{figure} a day from then, if nothing changes. Not for today.'**
  String homeADayFromThen(String figure);

  /// No description provided for @homeRunsToday.
  ///
  /// In en, this message translates to:
  /// **'{name} runs today: {figure} safe today.'**
  String homeRunsToday(String name, String figure);

  /// No description provided for @homeRunsStarting.
  ///
  /// In en, this message translates to:
  /// **'{name} runs {start} to {end}, starting {when}.'**
  String homeRunsStarting(String name, String start, String end, String when);

  /// No description provided for @homeEndedOn.
  ///
  /// In en, this message translates to:
  /// **'{name} ended {date}'**
  String homeEndedOn(String name, String date);

  /// No description provided for @homeEndedLeft.
  ///
  /// In en, this message translates to:
  /// **'{left} left'**
  String homeEndedLeft(String left);

  /// No description provided for @homeEndedLeftMet.
  ///
  /// In en, this message translates to:
  /// **'{left} left, savings goal met'**
  String homeEndedLeftMet(String left);

  /// No description provided for @homeEndedOver.
  ///
  /// In en, this message translates to:
  /// **'{over} over'**
  String homeEndedOver(String over);

  /// No description provided for @homeEndedSpoken.
  ///
  /// In en, this message translates to:
  /// **'{title}, {result}. Show how it went.'**
  String homeEndedSpoken(String title, String result);

  /// No description provided for @homeHowItWent.
  ///
  /// In en, this message translates to:
  /// **'How {name} went'**
  String homeHowItWent(String name);

  /// No description provided for @homeSpent.
  ///
  /// In en, this message translates to:
  /// **'Spent'**
  String get homeSpent;

  /// No description provided for @homeStillThere.
  ///
  /// In en, this message translates to:
  /// **'Still there'**
  String get homeStillThere;

  /// No description provided for @homeMet.
  ///
  /// In en, this message translates to:
  /// **'Met'**
  String get homeMet;

  /// No description provided for @homeNotSpent.
  ///
  /// In en, this message translates to:
  /// **'Not spent'**
  String get homeNotSpent;

  /// No description provided for @homeOver.
  ///
  /// In en, this message translates to:
  /// **'Over'**
  String get homeOver;

  /// No description provided for @homeOverWhy.
  ///
  /// In en, this message translates to:
  /// **'Kept aside and the savings goal were spent too'**
  String get homeOverWhy;

  /// No description provided for @homeReadyToStart.
  ///
  /// In en, this message translates to:
  /// **'{name} is ready to start'**
  String homeReadyToStart(String name);

  /// No description provided for @homeSameAgain.
  ///
  /// In en, this message translates to:
  /// **'{ended} again, from the day after it ended. One tap starts it, with Undo.'**
  String homeSameAgain(String ended);

  /// No description provided for @homeSameAgainOver.
  ///
  /// In en, this message translates to:
  /// **'{ended} ran {over} over. This is {ended} again; change the amount first if you need to.'**
  String homeSameAgainOver(String ended, String over);

  /// No description provided for @homeDates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get homeDates;

  /// No description provided for @homeBillsSetAside.
  ///
  /// In en, this message translates to:
  /// **'Bills set aside'**
  String get homeBillsSetAside;

  /// No description provided for @homeKeptAndSavings.
  ///
  /// In en, this message translates to:
  /// **'Kept aside, savings goal'**
  String get homeKeptAndSavings;

  /// No description provided for @homeWouldStart.
  ///
  /// In en, this message translates to:
  /// **'{name} would start at {figure} a day.'**
  String homeWouldStart(String name, String figure);

  /// No description provided for @homeWouldStartBills.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{name} would start at {figure} a day, with its bill set aside.} other{{name} would start at {figure} a day, with its {count} bills set aside.}}'**
  String homeWouldStartBills(int count, String name, String figure);

  /// No description provided for @homeBillsFirst.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} ({sum}) is due in {month}, so it’s set aside first.} other{{names} ({sum}) are due in {month}, so they’re set aside first.}}'**
  String homeBillsFirst(int count, String names, String sum, String month);

  /// No description provided for @homeTabCounted.
  ///
  /// In en, this message translates to:
  /// **'{tab} settles up {date} and is already counted.'**
  String homeTabCounted(String tab, String date);

  /// No description provided for @homeStart.
  ///
  /// In en, this message translates to:
  /// **'Start {name}'**
  String homeStart(String name);

  /// No description provided for @homeStartAsItIs.
  ///
  /// In en, this message translates to:
  /// **'Start {name} as it is'**
  String homeStartAsItIs(String name);

  /// No description provided for @homeStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting {name}…'**
  String homeStarting(String name);

  /// No description provided for @homeChangeFirst.
  ///
  /// In en, this message translates to:
  /// **'Change something first'**
  String get homeChangeFirst;

  /// No description provided for @homeChangeAmountFirst.
  ///
  /// In en, this message translates to:
  /// **'Change the amount first'**
  String get homeChangeAmountFirst;

  /// No description provided for @homeStarted.
  ///
  /// In en, this message translates to:
  /// **'{name} started.'**
  String homeStarted(String name);

  /// No description provided for @homeNextLineSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name}’s line, {start} to {end}.'**
  String homeNextLineSemantics(String name, String start, String end);

  /// No description provided for @homeStartNewPeriod.
  ///
  /// In en, this message translates to:
  /// **'Start new budget period'**
  String get homeStartNewPeriod;

  /// No description provided for @homeReasonBillsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Bills couldn\'t be loaded, so they aren\'t included. Today\'s amount may be too high.'**
  String get homeReasonBillsUnavailable;

  /// No description provided for @homeReasonOverBudget.
  ///
  /// In en, this message translates to:
  /// **'You\'ve spent {amount} more than this budget\'s amount.'**
  String homeReasonOverBudget(String amount);

  /// No description provided for @homeReasonOvercommitted.
  ///
  /// In en, this message translates to:
  /// **'Bills and money set aside are {amount} more than what\'s left in this budget.'**
  String homeReasonOvercommitted(String amount);

  /// No description provided for @homeReasonOverToday.
  ///
  /// In en, this message translates to:
  /// **'You\'ve spent {amount} more than today\'s safe amount. Tomorrow\'s amount will be lower.'**
  String homeReasonOverToday(String amount);

  /// No description provided for @homeReasonNothingFreeAfter.
  ///
  /// In en, this message translates to:
  /// **'Nothing is free to spend after bills and money set aside.'**
  String get homeReasonNothingFreeAfter;

  /// No description provided for @homeReasonNothingLeft.
  ///
  /// In en, this message translates to:
  /// **'Nothing is left to spend in this budget.'**
  String get homeReasonNothingLeft;

  /// No description provided for @homeReasonReduced.
  ///
  /// In en, this message translates to:
  /// **'Today\'s amount is {amount} lower because of bills and money set aside.'**
  String homeReasonReduced(String amount);

  /// No description provided for @homeAtRiskShort.
  ///
  /// In en, this message translates to:
  /// **'At your average so far ({average} a day, not counting bill payments or today), this budget would end about {short} short.'**
  String homeAtRiskShort(String average, String short);

  /// No description provided for @homeAtRiskKeptAndSavings.
  ///
  /// In en, this message translates to:
  /// **'At your average so far ({average} a day, not counting bill payments or today), you\'d use about {amount} of the money kept aside and your savings goal.'**
  String homeAtRiskKeptAndSavings(String average, String amount);

  /// No description provided for @homeAtRiskSavings.
  ///
  /// In en, this message translates to:
  /// **'At your average so far ({average} a day, not counting bill payments or today), you\'d use about {amount} of your savings goal.'**
  String homeAtRiskSavings(String average, String amount);

  /// No description provided for @homeAtRiskKept.
  ///
  /// In en, this message translates to:
  /// **'At your average so far ({average} a day, not counting bill payments or today), you\'d use about {amount} of the money kept aside.'**
  String homeAtRiskKept(String average, String amount);

  /// No description provided for @homeLessThanUnitAfter.
  ///
  /// In en, this message translates to:
  /// **'Less than {unit} a day is left after bills and money set aside.'**
  String homeLessThanUnitAfter(String unit);

  /// No description provided for @homeLessThanUnit.
  ///
  /// In en, this message translates to:
  /// **'Less than {unit} a day is left in this budget.'**
  String homeLessThanUnit(String unit);

  /// No description provided for @homeBillPaymentsToday.
  ///
  /// In en, this message translates to:
  /// **'Bill payments today ({amount}) are already counted in your bills and don\'t use today\'s amount.'**
  String homeBillPaymentsToday(String amount);

  /// No description provided for @homeUnlinkedBills.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} upcoming bill ({total}) isn\'t linked to a budget, so nothing is set aside for it.} other{{count} upcoming bills ({total}) aren\'t linked to a budget, so nothing is set aside for them.}}'**
  String homeUnlinkedBills(int count, String total);

  /// No description provided for @homeCurrencyExcluded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} linked bill in {codes} isn\'t included because this budget uses {currency}.} other{{count} linked bills in {codes} aren\'t included because this budget uses {currency}.}}'**
  String homeCurrencyExcluded(int count, String codes, String currency);

  /// No description provided for @homeHeroSemanticsLeft.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Safe Spending, {amount}. {status}. {budget}, until {date}. Spent today {spent}, left today {left}.'**
  String homeHeroSemanticsLeft(
    String amount,
    String status,
    String budget,
    String date,
    String spent,
    String left,
  );

  /// No description provided for @homeHeroSemanticsOver.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Safe Spending, {amount}. {status}. {budget}, until {date}. Spent today {spent}, over today {over}.'**
  String homeHeroSemanticsOver(
    String amount,
    String status,
    String budget,
    String date,
    String spent,
    String over,
  );

  /// No description provided for @homeTodayUsed.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of today\'s amount used'**
  String homeTodayUsed(String percent);

  /// No description provided for @homeDayOfPeriod.
  ///
  /// In en, this message translates to:
  /// **'Day {day} of {total}'**
  String homeDayOfPeriod(String day, String total);

  /// No description provided for @homeDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} days left}}'**
  String homeDaysLeft(int count);

  /// No description provided for @homeDaysLeftInclToday.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} days left, incl. today}}'**
  String homeDaysLeftInclToday(int count);

  /// No description provided for @homeAmountOverTotal.
  ///
  /// In en, this message translates to:
  /// **'{amount} over {total}'**
  String homeAmountOverTotal(String amount, String total);

  /// No description provided for @homeAmountLeftOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{amount} left of {total}'**
  String homeAmountLeftOfTotal(String amount, String total);

  /// No description provided for @homeOverSpread.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{That\'s about {amount} less on each of the next {count} day.} other{That\'s about {amount} less on each of the next {count} days.}}'**
  String homeOverSpread(int count, String amount);

  /// No description provided for @homeTomorrowPreview.
  ///
  /// In en, this message translates to:
  /// **'Spend nothing more today and tomorrow\'s amount is about {amount}.'**
  String homeTomorrowPreview(String amount);

  /// No description provided for @homeBillsNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'Bills couldn\'t be loaded'**
  String get homeBillsNotLoaded;

  /// No description provided for @homePartBills.
  ///
  /// In en, this message translates to:
  /// **'{amount} in bills'**
  String homePartBills(String amount);

  /// No description provided for @homePartKept.
  ///
  /// In en, this message translates to:
  /// **'{amount} kept aside'**
  String homePartKept(String amount);

  /// No description provided for @homePartSavings.
  ///
  /// In en, this message translates to:
  /// **'a {amount} savings goal'**
  String homePartSavings(String amount);

  /// No description provided for @homeNothingSetAside.
  ///
  /// In en, this message translates to:
  /// **'Nothing is set aside from this budget'**
  String get homeNothingSetAside;

  /// No description provided for @homeAfterParts.
  ///
  /// In en, this message translates to:
  /// **'After {parts}'**
  String homeAfterParts(String parts);

  /// No description provided for @homeUntilAfter.
  ///
  /// In en, this message translates to:
  /// **'Until {date}, {after}'**
  String homeUntilAfter(String date, String after);

  /// No description provided for @homeReadyAfterFirst.
  ///
  /// In en, this message translates to:
  /// **'Ready after your first expense in this budget.'**
  String get homeReadyAfterFirst;

  /// No description provided for @homeNeedsFirstAndDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Needs your first expense and {count} more day.} other{Needs your first expense and {count} more days.}}'**
  String homeNeedsFirstAndDays(int count);

  /// No description provided for @homeReadyTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Ready tomorrow.'**
  String get homeReadyTomorrow;

  /// No description provided for @homeReadyInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Ready in {count} more days.}}'**
  String homeReadyInDays(int count);

  /// No description provided for @homeAmountShort.
  ///
  /// In en, this message translates to:
  /// **'{amount} short'**
  String homeAmountShort(String amount);

  /// No description provided for @homeBillsNotIncluded.
  ///
  /// In en, this message translates to:
  /// **'Bills not included'**
  String get homeBillsNotIncluded;

  /// No description provided for @homeBillsOtherCurrency.
  ///
  /// In en, this message translates to:
  /// **'Bills in another currency'**
  String get homeBillsOtherCurrency;

  /// No description provided for @homePrimingTitleMorning.
  ///
  /// In en, this message translates to:
  /// **'Get Today\'s Safe Spending each morning'**
  String get homePrimingTitleMorning;

  /// No description provided for @homePrimingTitle.
  ///
  /// In en, this message translates to:
  /// **'Get reminders from Monivo'**
  String get homePrimingTitle;

  /// No description provided for @homePrimingMessageMorning.
  ///
  /// In en, this message translates to:
  /// **'Monivo sends it at {time} and reminds you before bills are due. Allow notifications to get them.'**
  String homePrimingMessageMorning(String time);

  /// No description provided for @homePrimingMessage.
  ///
  /// In en, this message translates to:
  /// **'Monivo reminds you before bills are due. Allow notifications to get them.'**
  String get homePrimingMessage;

  /// No description provided for @homePrimingAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get homePrimingAllow;

  /// No description provided for @homePaceEven.
  ///
  /// In en, this message translates to:
  /// **'Right on an even pace so far'**
  String get homePaceEven;

  /// No description provided for @homePaceMore.
  ///
  /// In en, this message translates to:
  /// **'About {gap} more than an even pace by today'**
  String homePaceMore(String gap);

  /// No description provided for @homePaceLess.
  ///
  /// In en, this message translates to:
  /// **'About {gap} less than an even pace by today'**
  String homePaceLess(String gap);

  /// No description provided for @homePaceSemantics.
  ///
  /// In en, this message translates to:
  /// **'Spending pace. {caption}. Spent {spent} by day {day} of {total}; an even pace would be {planned} by today.'**
  String homePaceSemantics(
    String caption,
    String spent,
    String day,
    String total,
    String planned,
  );

  /// No description provided for @homePaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Spending pace'**
  String get homePaceTitle;

  /// No description provided for @homePaceEvenKey.
  ///
  /// In en, this message translates to:
  /// **'Even pace'**
  String get homePaceEvenKey;

  /// No description provided for @lineSpentPiece.
  ///
  /// In en, this message translates to:
  /// **'spent {amount}'**
  String lineSpentPiece(String amount);

  /// No description provided for @lineThisExpense.
  ///
  /// In en, this message translates to:
  /// **'this expense {amount}'**
  String lineThisExpense(String amount);

  /// No description provided for @lineAmountLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String lineAmountLeft(String amount);

  /// No description provided for @lineDrawnToScale.
  ///
  /// In en, this message translates to:
  /// **'Today’s {safe} drawn to scale'**
  String lineDrawnToScale(String safe);

  /// No description provided for @lineDrawnToScaleRow.
  ///
  /// In en, this message translates to:
  /// **'Today’s {safe} drawn to scale as the platform at the start of the line'**
  String lineDrawnToScaleRow(String safe);

  /// No description provided for @lineNothingSpentYet.
  ///
  /// In en, this message translates to:
  /// **'{head}, nothing spent yet'**
  String lineNothingSpentYet(String head);

  /// No description provided for @lineThenOver.
  ///
  /// In en, this message translates to:
  /// **'then {amount} over, past the end of today’s amount'**
  String lineThenOver(String amount);

  /// No description provided for @linePastEnd.
  ///
  /// In en, this message translates to:
  /// **'past the end of today’s amount'**
  String get linePastEnd;

  /// No description provided for @lineThenDaysDaily.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Then {count} day to {date}, one mark per day} other{Then {count} days to {date}, one mark per day}}'**
  String lineThenDaysDaily(int count, String date);

  /// No description provided for @lineThenDaysWeekly.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Then {count} day to {date}, one mark per week} other{Then {count} days to {date}, one mark per week}}'**
  String lineThenDaysWeekly(int count, String date);

  /// No description provided for @lineTomorrowTakesAll.
  ///
  /// In en, this message translates to:
  /// **'tomorrow takes all of the overspend'**
  String get lineTomorrowTakesAll;

  /// No description provided for @lineSharedByAll.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{the overspend is shared by all {count} of them}}'**
  String lineSharedByAll(int count);

  /// No description provided for @lineLastDayOfPeriod.
  ///
  /// In en, this message translates to:
  /// **'Today is the last day of the period'**
  String get lineLastDayOfPeriod;

  /// No description provided for @lineStripCompressed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{over} over today cut into {count} piece of about {each}, one for each day after today, shortened to fit, not to scale} other{{over} over today cut into {count} pieces of about {each}, one for each day after today, shortened to fit, not to scale}}'**
  String lineStripCompressed(int count, String over, String each);

  /// No description provided for @lineStripScaled.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{over} over today cut into {count} piece of about {each}, one for each day after today, drawn at {magnify} times the platform’s scale} other{{over} over today cut into {count} pieces of about {each}, one for each day after today, drawn at {magnify} times the platform’s scale}}'**
  String lineStripScaled(int count, String over, String each, String magnify);

  /// No description provided for @lineListboxLabel.
  ///
  /// In en, this message translates to:
  /// **'Today’s expenses on the platform'**
  String get lineListboxLabel;

  /// No description provided for @lineStopBillPart.
  ///
  /// In en, this message translates to:
  /// **'{title} {amount}, set aside'**
  String lineStopBillPart(String title, String amount);

  /// No description provided for @lineStopNotLinkedPart.
  ///
  /// In en, this message translates to:
  /// **'{title} {amount}, not set aside'**
  String lineStopNotLinkedPart(String title, String amount);

  /// No description provided for @lineStopTabPart.
  ///
  /// In en, this message translates to:
  /// **'{title} settle-up, already counted'**
  String lineStopTabPart(String title);

  /// owner is the English possessive ("Ravi’s"); other languages use name.
  ///
  /// In en, this message translates to:
  /// **'{owner} settle-up, already counted'**
  String lineStopTabList(String owner, String name);

  /// No description provided for @lineEndOfPeriod.
  ///
  /// In en, this message translates to:
  /// **'end of the period'**
  String get lineEndOfPeriod;

  /// No description provided for @lineListAndOxford.
  ///
  /// In en, this message translates to:
  /// **'{items}, and {last}'**
  String lineListAndOxford(String items, String last);

  /// No description provided for @lineStopEndSemantics.
  ///
  /// In en, this message translates to:
  /// **'{date}, end of the period. Open details'**
  String lineStopEndSemantics(String date);

  /// No description provided for @lineStopEndWithSemantics.
  ///
  /// In en, this message translates to:
  /// **'{date}, end of the period: {stops}. Open details'**
  String lineStopEndWithSemantics(String date, String stops);

  /// No description provided for @lineStopSemantics.
  ///
  /// In en, this message translates to:
  /// **'{date}: {stops}. Open details'**
  String lineStopSemantics(String date, String stops);

  /// No description provided for @closeSavingsMet.
  ///
  /// In en, this message translates to:
  /// **'Savings goal met'**
  String get closeSavingsMet;

  /// No description provided for @closeSavingsShort.
  ///
  /// In en, this message translates to:
  /// **'Savings goal {amount} short'**
  String closeSavingsShort(String amount);

  /// No description provided for @closeClosedUnder.
  ///
  /// In en, this message translates to:
  /// **'{name} closed {amount} under'**
  String closeClosedUnder(String name, String amount);

  /// No description provided for @closeRanOver.
  ///
  /// In en, this message translates to:
  /// **'{name} ran {amount} over'**
  String closeRanOver(String name, String amount);

  /// No description provided for @closeResultSavingsMet.
  ///
  /// In en, this message translates to:
  /// **'savings goal met'**
  String get closeResultSavingsMet;

  /// No description provided for @closeResultSavingsShort.
  ///
  /// In en, this message translates to:
  /// **'savings goal {amount} short'**
  String closeResultSavingsShort(String amount);

  /// No description provided for @closeResultUnder.
  ///
  /// In en, this message translates to:
  /// **'closed {amount} under'**
  String closeResultUnder(String amount);

  /// No description provided for @closeResultOver.
  ///
  /// In en, this message translates to:
  /// **'ran {amount} over'**
  String closeResultOver(String amount);

  /// No description provided for @closeRow.
  ///
  /// In en, this message translates to:
  /// **'{name}: {result}'**
  String closeRow(String name, String result);

  /// No description provided for @closeRowSub.
  ///
  /// In en, this message translates to:
  /// **'Ended {date}. Here until midnight, then in Reports.'**
  String closeRowSub(String date);

  /// No description provided for @closeRowSpoken.
  ///
  /// In en, this message translates to:
  /// **'{name} ended {date}: {result}. See how it went'**
  String closeRowSpoken(String name, String date, String result);

  /// No description provided for @closeSeeDays.
  ///
  /// In en, this message translates to:
  /// **'See day by day'**
  String get closeSeeDays;

  /// No description provided for @closeLeftAtClose.
  ///
  /// In en, this message translates to:
  /// **'left at the close'**
  String get closeLeftAtClose;

  /// No description provided for @closeMoreNotSpent.
  ///
  /// In en, this message translates to:
  /// **'more not spent'**
  String get closeMoreNotSpent;

  /// No description provided for @closeKeptAside.
  ///
  /// In en, this message translates to:
  /// **'kept aside'**
  String get closeKeptAside;

  /// No description provided for @closeSavingsGoal.
  ///
  /// In en, this message translates to:
  /// **'savings goal'**
  String get closeSavingsGoal;

  /// No description provided for @closeSpent.
  ///
  /// In en, this message translates to:
  /// **'spent'**
  String get closeSpent;

  /// No description provided for @closeUnpaid.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} ({sum}) wasn’t marked paid, so it counts as left.} other{{names} ({sum}) weren’t marked paid, so they count as left.}}'**
  String closeUnpaid(int count, String names, String sum);

  /// No description provided for @closeUnpaidOwed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It’s still owed, so {next} sets it aside.} other{They’re still owed, so {next} sets them aside.}}'**
  String closeUnpaidOwed(int count, String next);

  /// No description provided for @closeBillsInSpent.
  ///
  /// In en, this message translates to:
  /// **'{amount} of it bills set aside'**
  String closeBillsInSpent(String amount);

  /// No description provided for @closeSavingsSpentToo.
  ///
  /// In en, this message translates to:
  /// **'The savings goal was spent too'**
  String get closeSavingsSpentToo;

  /// No description provided for @closeKeptSpentToo.
  ///
  /// In en, this message translates to:
  /// **'Kept aside was spent too'**
  String get closeKeptSpentToo;

  /// No description provided for @closeBarWhole.
  ///
  /// In en, this message translates to:
  /// **'{name}’s {amount} drawn to scale'**
  String closeBarWhole(String name, String amount);

  /// No description provided for @closeBarOver.
  ///
  /// In en, this message translates to:
  /// **'{whole}: all of it spent, then {over} over past the end'**
  String closeBarOver(String whole, String over);

  /// No description provided for @closeBarParts.
  ///
  /// In en, this message translates to:
  /// **'{whole}: {parts}'**
  String closeBarParts(String whole, String parts);

  /// No description provided for @closeMoreNotSpentAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} more not spent'**
  String closeMoreNotSpentAmount(String amount);

  /// No description provided for @closeNotSpentAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} not spent'**
  String closeNotSpentAmount(String amount);

  /// No description provided for @closeGoalByEnd.
  ///
  /// In en, this message translates to:
  /// **'the {goal} savings goal by the end'**
  String closeGoalByEnd(String goal);

  /// No description provided for @closeGoalPartByEnd.
  ///
  /// In en, this message translates to:
  /// **'{part} of the {goal} savings goal by the end'**
  String closeGoalPartByEnd(String part, String goal);

  /// No description provided for @closeMonthGoalShort.
  ///
  /// In en, this message translates to:
  /// **'{name}’s {goal} savings goal, enlarged: {spent} of it spent'**
  String closeMonthGoalShort(String name, String goal, String spent);

  /// No description provided for @closeMonthLeftByStop.
  ///
  /// In en, this message translates to:
  /// **'{amount} of it left by the stop'**
  String closeMonthLeftByStop(String amount);

  /// No description provided for @closeMonthWhatLeft.
  ///
  /// In en, this message translates to:
  /// **'What {name} left, enlarged'**
  String closeMonthWhatLeft(String name);

  /// No description provided for @closeMonthThenGoal.
  ///
  /// In en, this message translates to:
  /// **'then the {goal} savings goal by the stop'**
  String closeMonthThenGoal(String goal);

  /// No description provided for @closeDayUnder.
  ///
  /// In en, this message translates to:
  /// **'{day} closed {amount} under'**
  String closeDayUnder(String day, String amount);

  /// No description provided for @closeDayOver.
  ///
  /// In en, this message translates to:
  /// **'{day} closed {amount} over'**
  String closeDayOver(String day, String amount);

  /// No description provided for @closeYesterdayUnder.
  ///
  /// In en, this message translates to:
  /// **'Yesterday closed {amount} under'**
  String closeYesterdayUnder(String amount);

  /// No description provided for @closeYesterdayOver.
  ///
  /// In en, this message translates to:
  /// **'Yesterday closed {amount} over'**
  String closeYesterdayOver(String amount);

  /// No description provided for @closeTodaySame.
  ///
  /// In en, this message translates to:
  /// **'So today is the same.'**
  String get closeTodaySame;

  /// No description provided for @closeTodayMore.
  ///
  /// In en, this message translates to:
  /// **'So today is {amount} more.'**
  String closeTodayMore(String amount);

  /// No description provided for @closeTodayLess.
  ///
  /// In en, this message translates to:
  /// **'So today is {amount} less.'**
  String closeTodayLess(String amount);

  /// No description provided for @closeSince.
  ///
  /// In en, this message translates to:
  /// **'Since you last looked, {date}'**
  String closeSince(String date);

  /// No description provided for @closeSpentOf.
  ///
  /// In en, this message translates to:
  /// **'{spent} of {target}'**
  String closeSpentOf(String spent, String target);

  /// No description provided for @closeQuietDay.
  ///
  /// In en, this message translates to:
  /// **'{weekday} {day}'**
  String closeQuietDay(String weekday, String day);

  /// No description provided for @closeQuietDayMonth.
  ///
  /// In en, this message translates to:
  /// **'{weekday} {day} {month}'**
  String closeQuietDayMonth(String weekday, String day, String month);

  /// No description provided for @closeQuietSub.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Nothing recorded, so it closed with nothing spent.} other{Nothing recorded, so each closed with nothing spent.}}'**
  String closeQuietSub(int count);

  /// No description provided for @closeAddForgotten.
  ///
  /// In en, this message translates to:
  /// **'Add an expense from those days'**
  String get closeAddForgotten;

  /// No description provided for @closeGoesNote.
  ///
  /// In en, this message translates to:
  /// **'These go once you record today’s first expense.'**
  String get closeGoesNote;

  /// No description provided for @closeReviewDone.
  ///
  /// In en, this message translates to:
  /// **'Today closes itself at midnight. Your first look tomorrow shows how it ended.'**
  String get closeReviewDone;

  /// No description provided for @reviewLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load today'**
  String get reviewLoadFailedTitle;

  /// No description provided for @reviewLoadFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your budget and expenses are still on this device. Try again in a moment.'**
  String get reviewLoadFailedMessage;

  /// No description provided for @reviewNoneTitle.
  ///
  /// In en, this message translates to:
  /// **'No budget is running today'**
  String get reviewNoneTitle;

  /// No description provided for @reviewNoneMessage.
  ///
  /// In en, this message translates to:
  /// **'The review follows the active budget while it runs.'**
  String get reviewNoneMessage;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Today, reviewed'**
  String get reviewTitle;

  /// No description provided for @reviewDateTime.
  ///
  /// In en, this message translates to:
  /// **'{date}, {time}'**
  String reviewDateTime(String date, String time);

  /// No description provided for @reviewOverShared.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Today\'s {amount} over comes out of the next {count} day, so each gets a little less.} other{Today\'s {amount} over comes out of the next {count} days, so each gets a little less.}}'**
  String reviewOverShared(int count, String amount);

  /// No description provided for @reviewLeftShared.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Today\'s {amount} is shared by the next {count} day, so each gets a little more.} other{Today\'s {amount} is shared by the next {count} days, so each gets a little more.}}'**
  String reviewLeftShared(int count, String amount);

  /// No description provided for @reviewToday.
  ///
  /// In en, this message translates to:
  /// **'Today {amount}'**
  String reviewToday(String amount);

  /// No description provided for @reviewAbout.
  ///
  /// In en, this message translates to:
  /// **'About {amount}'**
  String reviewAbout(String amount);

  /// No description provided for @reviewOutlinedEnd.
  ///
  /// In en, this message translates to:
  /// **'the outlined end'**
  String get reviewOutlinedEnd;

  /// No description provided for @reviewForgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Anything you forgot?'**
  String get reviewForgotTitle;

  /// No description provided for @reviewAddFromToday.
  ///
  /// In en, this message translates to:
  /// **'Add an expense from today'**
  String get reviewAddFromToday;

  /// No description provided for @reviewNothingSpent.
  ///
  /// In en, this message translates to:
  /// **'Nothing spent today.'**
  String get reviewNothingSpent;

  /// No description provided for @reviewBarOver.
  ///
  /// In en, this message translates to:
  /// **'Today: {spent} spent, {over} over {today}'**
  String reviewBarOver(String spent, String over, String today);

  /// No description provided for @reviewBarLeft.
  ///
  /// In en, this message translates to:
  /// **'Today: {spent} spent, {left} left of {today}'**
  String reviewBarLeft(String spent, String left, String today);

  /// No description provided for @reviewFigureOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} over'**
  String reviewFigureOver(String amount);

  /// No description provided for @reviewFigureLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String reviewFigureLeft(String amount);

  /// No description provided for @reviewTomorrowMore.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow about {amount}, {change} more than today'**
  String reviewTomorrowMore(String amount, String change);

  /// No description provided for @reviewTomorrowLess.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow about {amount}, {change} less than today'**
  String reviewTomorrowLess(String amount, String change);

  /// No description provided for @reviewTomorrowTitle.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow, if nothing more is spent today'**
  String get reviewTomorrowTitle;

  /// No description provided for @insightWorthKnowing.
  ///
  /// In en, this message translates to:
  /// **'Worth knowing'**
  String get insightWorthKnowing;

  /// No description provided for @insightNoBudget.
  ///
  /// In en, this message translates to:
  /// **'Set a budget amount to unlock spending insights for this period.'**
  String get insightNoBudget;

  /// No description provided for @insightGeneral.
  ///
  /// In en, this message translates to:
  /// **'You\'ve spent {spent} of your {total} budget.'**
  String insightGeneral(String spent, String total);

  /// No description provided for @insightBudgetOver.
  ///
  /// In en, this message translates to:
  /// **'{name}: you\'ve spent {amount} over Today\'s Safe Spending.'**
  String insightBudgetOver(String name, String amount);

  /// No description provided for @insightBudgetNear.
  ///
  /// In en, this message translates to:
  /// **'{name} is at {percent}% of Today\'s Safe Spending ({left} left today).'**
  String insightBudgetNear(String name, String percent, String left);

  /// No description provided for @insightBudgetWeeklyOver.
  ///
  /// In en, this message translates to:
  /// **'{name}: this week\'s spending is {amount} over its weekly share of the budget.'**
  String insightBudgetWeeklyOver(String name, String amount);

  /// No description provided for @insightBudgetProgress.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{name} has used {percent}% of its {total} budget with {count} day remaining.} other{{name} has used {percent}% of its {total} budget with {count} days remaining.}}'**
  String insightBudgetProgress(
    int count,
    String name,
    String percent,
    String total,
  );

  /// No description provided for @insightOverBudget.
  ///
  /// In en, this message translates to:
  /// **'You\'ve spent {amount} more than this budget\'s total amount. There is no safe amount left to spend for the rest of this period.'**
  String insightOverBudget(String amount);

  /// No description provided for @insightProgress.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You\'ve used {percent}% of this budget with {count} day left in its period.} other{You\'ve used {percent}% of this budget with {count} days left in its period.}}'**
  String insightProgress(int count, String percent);

  /// No description provided for @insightForecastShort.
  ///
  /// In en, this message translates to:
  /// **'At your recent pace of about {average} a day, this budget may end its period {amount} short.'**
  String insightForecastShort(String average, String amount);

  /// No description provided for @insightForecastShortProtected.
  ///
  /// In en, this message translates to:
  /// **'At your recent pace of about {average} a day, this budget may end its period {amount} short of what it needs for bills and money set aside.'**
  String insightForecastShortProtected(String average, String amount);

  /// No description provided for @insightForecastOk.
  ///
  /// In en, this message translates to:
  /// **'At your recent pace of about {average} a day, this budget should end its period with about {amount} free to spend.'**
  String insightForecastOk(String average, String amount);

  /// No description provided for @insightForecastOkProtected.
  ///
  /// In en, this message translates to:
  /// **'At your recent pace of about {average} a day, this budget should end its period with about {amount} free to spend after bills and money set aside.'**
  String insightForecastOkProtected(String average, String amount);

  /// No description provided for @insightWithin.
  ///
  /// In en, this message translates to:
  /// **'You\'re within this budget. Keep it up!'**
  String get insightWithin;

  /// No description provided for @linkBillsLoadBudgetFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this budget. Try again.'**
  String get linkBillsLoadBudgetFailed;

  /// No description provided for @linkBillsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your bills. Try again.'**
  String get linkBillsLoadFailed;

  /// No description provided for @linkBillsAllSetAside.
  ///
  /// In en, this message translates to:
  /// **'Every upcoming bill is already set aside.'**
  String get linkBillsAllSetAside;

  /// No description provided for @linkBillsLinked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Linked {count} bill to {budget}.} other{Linked {count} bills to {budget}.}}'**
  String linkBillsLinked(int count, String budget);

  /// No description provided for @linkBillsFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t link the bills. Try again.'**
  String get linkBillsFailed;

  /// No description provided for @linkBillsDue.
  ///
  /// In en, this message translates to:
  /// **'Due {date} · {amount}'**
  String linkBillsDue(String date, String amount);

  /// No description provided for @linkBillsTitle.
  ///
  /// In en, this message translates to:
  /// **'Link bills to {budget}'**
  String linkBillsTitle(String budget);

  /// No description provided for @linkBillsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Linked bills are set aside from this budget until they\'re paid.'**
  String get linkBillsSubtitle;

  /// No description provided for @linkBillsOtherCurrency.
  ///
  /// In en, this message translates to:
  /// **'In {currency} · this budget uses {budgetCurrency}'**
  String linkBillsOtherCurrency(String currency, String budgetCurrency);

  /// No description provided for @linkBillsSelect.
  ///
  /// In en, this message translates to:
  /// **'Select bills to link'**
  String get linkBillsSelect;

  /// No description provided for @linkBillsLinkCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Link {count} bill} other{Link {count} bills}}'**
  String linkBillsLinkCount(int count);

  /// The last two items of a list: "#a, #b and #c".
  ///
  /// In en, this message translates to:
  /// **'{list} and {last}'**
  String activityAndList(String list, String last);

  /// The last two items of a list: "#a, #b or #c".
  ///
  /// In en, this message translates to:
  /// **'{list} or {last}'**
  String activityOrList(String list, String last);

  /// No description provided for @activitySearch.
  ///
  /// In en, this message translates to:
  /// **'Search expenses'**
  String get activitySearch;

  /// No description provided for @activitySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Name, category, #tag or amount'**
  String get activitySearchHint;

  /// No description provided for @activityCloseSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get activityCloseSearch;

  /// No description provided for @activitySortAndFilter.
  ///
  /// In en, this message translates to:
  /// **'Sort and filter'**
  String get activitySortAndFilter;

  /// No description provided for @activitySortAndFilterOn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Sort and filter, {count} on}}'**
  String activitySortAndFilterOn(int count);

  /// No description provided for @activityFilterByCategory.
  ///
  /// In en, this message translates to:
  /// **'Filter by category'**
  String get activityFilterByCategory;

  /// No description provided for @activityActiveFilters.
  ///
  /// In en, this message translates to:
  /// **'Active filters'**
  String get activityActiveFilters;

  /// No description provided for @activityAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get activityAll;

  /// No description provided for @activityFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get activityFilter;

  /// No description provided for @activityMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get activityMoreOptions;

  /// No description provided for @activityRemoveFilter.
  ///
  /// In en, this message translates to:
  /// **'Remove filter: {name}'**
  String activityRemoveFilter(String name);

  /// No description provided for @activityFiltersSet.
  ///
  /// In en, this message translates to:
  /// **'Filters set in Sort and filter'**
  String get activityFiltersSet;

  /// No description provided for @activityKindExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get activityKindExpenses;

  /// No description provided for @activityKindPayLater.
  ///
  /// In en, this message translates to:
  /// **'Pay later'**
  String get activityKindPayLater;

  /// No description provided for @activityKindBudgets.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get activityKindBudgets;

  /// No description provided for @activityThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get activityThisWeek;

  /// No description provided for @activityLastWeek.
  ///
  /// In en, this message translates to:
  /// **'Last week'**
  String get activityLastWeek;

  /// No description provided for @activityThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get activityThisMonth;

  /// No description provided for @activityLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get activityLastMonth;

  /// No description provided for @activityThisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get activityThisYear;

  /// No description provided for @activityEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get activityEarlier;

  /// No description provided for @spendingByDay.
  ///
  /// In en, this message translates to:
  /// **'By day'**
  String get spendingByDay;

  /// No description provided for @spendingByCategory.
  ///
  /// In en, this message translates to:
  /// **'By category'**
  String get spendingByCategory;

  /// No description provided for @activitySince.
  ///
  /// In en, this message translates to:
  /// **'Since {date}'**
  String activitySince(String date);

  /// No description provided for @activityUpTo.
  ///
  /// In en, this message translates to:
  /// **'Up to {value}'**
  String activityUpTo(String value);

  /// No description provided for @activityOrMore.
  ///
  /// In en, this message translates to:
  /// **'{amount} or more'**
  String activityOrMore(String amount);

  /// No description provided for @activityFromDate.
  ///
  /// In en, this message translates to:
  /// **'From {date}'**
  String activityFromDate(String date);

  /// No description provided for @activityToDate.
  ///
  /// In en, this message translates to:
  /// **'To {date}'**
  String activityToDate(String date);

  /// No description provided for @activityMin.
  ///
  /// In en, this message translates to:
  /// **'Min {amount}'**
  String activityMin(String amount);

  /// No description provided for @activityMax.
  ///
  /// In en, this message translates to:
  /// **'Max {amount}'**
  String activityMax(String amount);

  /// No description provided for @activityWithReceipt.
  ///
  /// In en, this message translates to:
  /// **'With a receipt'**
  String get activityWithReceipt;

  /// No description provided for @activityHasReceipt.
  ///
  /// In en, this message translates to:
  /// **'Has receipt'**
  String get activityHasReceipt;

  /// No description provided for @activityChipCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{label}, {count} expense} other{{label}, {count} expenses}}'**
  String activityChipCount(int count, String label);

  /// The status line as a screen reader says it: the count line, then the sort.
  ///
  /// In en, this message translates to:
  /// **'{count}. {sort}'**
  String activityStatusLabel(String count, String sort);

  /// No description provided for @activityExpenseCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense} other{{count} expenses}}'**
  String activityExpenseCount(int count);

  /// No description provided for @activityCountShownOf.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{shown} of {total} expense} other{{shown} of {total} expenses}}'**
  String activityCountShownOf(int total, int shown);

  /// No description provided for @activityCountShownOfAmount.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{shown} of {total} expense, {amount}} other{{shown} of {total} expenses, {amount}}}'**
  String activityCountShownOfAmount(int total, int shown, String amount);

  /// No description provided for @activityCountTagged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense tagged {tags}} other{{count} expenses tagged {tags}}}'**
  String activityCountTagged(int count, String tags);

  /// No description provided for @activityCountTaggedAmount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense tagged {tags}, {amount}} other{{count} expenses tagged {tags}, {amount}}}'**
  String activityCountTaggedAmount(int count, String tags, String amount);

  /// A search for an amount: "2 expenses of ₹120".
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense of {amount}} other{{count} expenses of {amount}}}'**
  String activityCountOf(int count, String amount);

  /// A search for an amount with the total: "2 expenses of ₹120, ₹240 in all".
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense of {amount}, {total}} other{{count} expenses of {amount}, {total} in all}}'**
  String activityCountOfAmount(int count, String amount, String total);

  /// No description provided for @activityCountMatch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense matches “{query}”} other{{count} expenses match “{query}”}}'**
  String activityCountMatch(int count, String query);

  /// No description provided for @activityCountMatchAmount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense matches “{query}”, {amount}} other{{count} expenses match “{query}”, {amount}}}'**
  String activityCountMatchAmount(int count, String query, String amount);

  /// No description provided for @activityCountOnly.
  ///
  /// In en, this message translates to:
  /// **'The only expense'**
  String get activityCountOnly;

  /// No description provided for @activityCountOnlyAmount.
  ///
  /// In en, this message translates to:
  /// **'The only expense, {amount}'**
  String activityCountOnlyAmount(String amount);

  /// No description provided for @activityCountAll.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{All {count} expenses}}'**
  String activityCountAll(int count);

  /// No description provided for @activityCountAllAmount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{All {count} expenses, {amount}}}'**
  String activityCountAllAmount(int count, String amount);

  /// No description provided for @activitySortEveryDay.
  ///
  /// In en, this message translates to:
  /// **'{sort}, every day together'**
  String activitySortEveryDay(String sort);

  /// No description provided for @activitySortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get activitySortNewest;

  /// No description provided for @activitySortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get activitySortOldest;

  /// No description provided for @activitySortHighest.
  ///
  /// In en, this message translates to:
  /// **'Highest amount'**
  String get activitySortHighest;

  /// No description provided for @activitySortLowest.
  ///
  /// In en, this message translates to:
  /// **'Lowest amount'**
  String get activitySortLowest;

  /// No description provided for @activitySortAToZ.
  ///
  /// In en, this message translates to:
  /// **'A to Z'**
  String get activitySortAToZ;

  /// No description provided for @activitySortNewestHint.
  ///
  /// In en, this message translates to:
  /// **'Days newest first'**
  String get activitySortNewestHint;

  /// No description provided for @activitySortOldestHint.
  ///
  /// In en, this message translates to:
  /// **'Days oldest first'**
  String get activitySortOldestHint;

  /// No description provided for @activitySortHighestHint.
  ///
  /// In en, this message translates to:
  /// **'One list, largest first'**
  String get activitySortHighestHint;

  /// No description provided for @activitySortLowestHint.
  ///
  /// In en, this message translates to:
  /// **'One list, smallest first'**
  String get activitySortLowestHint;

  /// No description provided for @activityShowNone.
  ///
  /// In en, this message translates to:
  /// **'No expenses match'**
  String get activityShowNone;

  /// No description provided for @activityShowCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show {count} expense} other{Show {count} expenses}}'**
  String activityShowCount(int count);

  /// No description provided for @activitySearchFiltersEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'{filters, plural, =1{Nothing matches “{query}” with this filter} other{Nothing matches “{query}” with these filters}}'**
  String activitySearchFiltersEmptyTitle(int filters, String query);

  /// No description provided for @activityNothingMatches.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches “{query}”.'**
  String activityNothingMatches(String query);

  /// No description provided for @activityNothingMatchesIn.
  ///
  /// In en, this message translates to:
  /// **'Nothing in {budget} matches “{query}”.'**
  String activityNothingMatchesIn(String budget, String query);

  /// No description provided for @activityMatchWithoutFilter.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} matches without this filter.} other{{count} match without this filter.}}'**
  String activityMatchWithoutFilter(int count);

  /// No description provided for @activityMatchWithoutFilters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} matches without these filters.} other{{count} match without these filters.}}'**
  String activityMatchWithoutFilters(int count);

  /// No description provided for @activityLeadSpent.
  ///
  /// In en, this message translates to:
  /// **'{amount} spent'**
  String activityLeadSpent(String amount);

  /// Under the budget name: the budget’s spending over the days so far.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{amount} spent in {count} day} other{{amount} spent in {count} days}}'**
  String activityLeadSpentIn(int count, String amount);

  /// "Today" is the Today tab.
  ///
  /// In en, this message translates to:
  /// **'Not the active budget. Today follows {budget}.'**
  String activityNotActive(String budget);

  /// No description provided for @activityEachKeepsBudget.
  ///
  /// In en, this message translates to:
  /// **'Each expense keeps its own budget'**
  String get activityEachKeepsBudget;

  /// No description provided for @activityBudgetShown.
  ///
  /// In en, this message translates to:
  /// **'Budget shown: {name}. Change budget'**
  String activityBudgetShown(String name);

  /// No description provided for @activityMenuBudgetShown.
  ///
  /// In en, this message translates to:
  /// **'Budget shown: {name}. Change budgets'**
  String activityMenuBudgetShown(String name);

  /// No description provided for @activityMenuBudgetsShown.
  ///
  /// In en, this message translates to:
  /// **'Budgets shown: {names}. Change budgets'**
  String activityMenuBudgetsShown(String names);

  /// No description provided for @activityChooseBudgets.
  ///
  /// In en, this message translates to:
  /// **'Choose budgets'**
  String get activityChooseBudgets;

  /// No description provided for @activityNoActiveBudget.
  ///
  /// In en, this message translates to:
  /// **'No active budget'**
  String get activityNoActiveBudget;

  /// No description provided for @activityNowActive.
  ///
  /// In en, this message translates to:
  /// **'{name} is now active. Today follows it.'**
  String activityNowActive(String name);

  /// No description provided for @activityShowingOnly.
  ///
  /// In en, this message translates to:
  /// **'Showing {name} only.'**
  String activityShowingOnly(String name);

  /// No description provided for @activityAcross.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Across {count} budgets}}'**
  String activityAcross(int count);

  /// No description provided for @activitySummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get activitySummary;

  /// No description provided for @activitySummaryCountAverage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense · {average} avg each} other{{count} expenses · {average} avg each}}'**
  String activitySummaryCountAverage(int count, String average);

  /// No description provided for @activityBudgetsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your budgets. Try again.'**
  String get activityBudgetsLoadFailed;

  /// No description provided for @activityRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh expenses. Try again in a moment.'**
  String get activityRefreshFailed;

  /// No description provided for @activityLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load expenses'**
  String get activityLoadFailedTitle;

  /// No description provided for @activityLoadFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your expenses are still on this device. Try again in a moment.'**
  String get activityLoadFailedMessage;

  /// No description provided for @activitySelectOneBudget.
  ///
  /// In en, this message translates to:
  /// **'Select at least one budget to combine.'**
  String get activitySelectOneBudget;

  /// No description provided for @activityDayTitleToday.
  ///
  /// In en, this message translates to:
  /// **'Today, {date}'**
  String activityDayTitleToday(String date);

  /// What a day spent of its amount.
  ///
  /// In en, this message translates to:
  /// **'{spent} of {target}'**
  String activityDayOf(String spent, String target);

  /// A day with a filter or search on.
  ///
  /// In en, this message translates to:
  /// **'{shown} shown of {spent} spent'**
  String activityDayShownOf(String shown, String spent);

  /// No description provided for @activityDayLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String activityDayLeft(String amount);

  /// No description provided for @activityDayUnder.
  ///
  /// In en, this message translates to:
  /// **'{amount} under'**
  String activityDayUnder(String amount);

  /// No description provided for @activityDayOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} over'**
  String activityDayOver(String amount);

  /// No description provided for @activitySpentAmount.
  ///
  /// In en, this message translates to:
  /// **'Spent {amount}'**
  String activitySpentAmount(String amount);

  /// No description provided for @activityItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} item} other{{count} items}}'**
  String activityItems(int count);

  /// No description provided for @activityUncategorised.
  ///
  /// In en, this message translates to:
  /// **'Uncategorised'**
  String get activityUncategorised;

  /// No description provided for @activityOnTab.
  ///
  /// In en, this message translates to:
  /// **'Pay later, {tab}'**
  String activityOnTab(String tab);

  /// No description provided for @activityAddedWhileLocked.
  ///
  /// In en, this message translates to:
  /// **'Added while locked'**
  String get activityAddedWhileLocked;

  /// No description provided for @activityRowLocked.
  ///
  /// In en, this message translates to:
  /// **'added while locked'**
  String get activityRowLocked;

  /// No description provided for @activityInfoAction.
  ///
  /// In en, this message translates to:
  /// **'Expense and budget details'**
  String get activityInfoAction;

  /// No description provided for @activityMoreActions.
  ///
  /// In en, this message translates to:
  /// **'more actions'**
  String get activityMoreActions;

  /// No description provided for @activityCategoryAndTime.
  ///
  /// In en, this message translates to:
  /// **'{category}, {time}'**
  String activityCategoryAndTime(String category, String time);

  /// No description provided for @activityRowBudget.
  ///
  /// In en, this message translates to:
  /// **'budget {name}'**
  String activityRowBudget(String name);

  /// No description provided for @activityRowTag.
  ///
  /// In en, this message translates to:
  /// **'tag {tag}'**
  String activityRowTag(String tag);

  /// No description provided for @activityRowReceipt.
  ///
  /// In en, this message translates to:
  /// **'receipt attached'**
  String get activityRowReceipt;

  /// No description provided for @activityPaidTab.
  ///
  /// In en, this message translates to:
  /// **'Paid {tab}'**
  String activityPaidTab(String tab);

  /// No description provided for @activityPayLaterPayment.
  ///
  /// In en, this message translates to:
  /// **'Pay later payment'**
  String get activityPayLaterPayment;

  /// No description provided for @activityPayLaterPaymentAt.
  ///
  /// In en, this message translates to:
  /// **'Pay later payment · {time}'**
  String activityPayLaterPaymentAt(String time);

  /// No description provided for @activityNotSpending.
  ///
  /// In en, this message translates to:
  /// **'not spending'**
  String get activityNotSpending;

  /// No description provided for @activityPaidTabLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid {tab}, {amount}, a Pay later payment, not spending'**
  String activityPaidTabLabel(String tab, String amount);

  /// No description provided for @activityPaidTabLabelAt.
  ///
  /// In en, this message translates to:
  /// **'Paid {tab}, {amount}, {time}, a Pay later payment, not spending'**
  String activityPaidTabLabelAt(String tab, String amount, String time);

  /// No description provided for @activityBudgetStarted.
  ///
  /// In en, this message translates to:
  /// **'{name} started'**
  String activityBudgetStarted(String name);

  /// No description provided for @activityBudgetEnded.
  ///
  /// In en, this message translates to:
  /// **'{name} ended'**
  String activityBudgetEnded(String name);

  /// No description provided for @activityBudgetMarkerDetail.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{amount} · {count} day} other{{amount} · {count} days}}'**
  String activityBudgetMarkerDetail(int count, String amount);

  /// No description provided for @activityClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get activityClearFilters;

  /// No description provided for @activityClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get activityClearSearch;

  /// No description provided for @activityNoExpensesTitle.
  ///
  /// In en, this message translates to:
  /// **'No expenses yet'**
  String get activityNoExpensesTitle;

  /// No description provided for @activityNoExpensesMessage.
  ///
  /// In en, this message translates to:
  /// **'Record what you spend and it will show up here, grouped by day.'**
  String get activityNoExpensesMessage;

  /// No description provided for @activityAddFirst.
  ///
  /// In en, this message translates to:
  /// **'Add your first expense'**
  String get activityAddFirst;

  /// No description provided for @activityNothingToShow.
  ///
  /// In en, this message translates to:
  /// **'Nothing to show'**
  String get activityNothingToShow;

  /// No description provided for @activityNothingToShowMessage.
  ///
  /// In en, this message translates to:
  /// **'Your expenses will appear here.'**
  String get activityNothingToShowMessage;

  /// No description provided for @activityEmptySearch.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches this search'**
  String get activityEmptySearch;

  /// No description provided for @activityEmptySearchFilter.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches the search and filter'**
  String get activityEmptySearchFilter;

  /// No description provided for @activityEmptySearchFilters.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches the search and filters'**
  String get activityEmptySearchFilters;

  /// No description provided for @activityEmptyFilter.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches this filter'**
  String get activityEmptyFilter;

  /// No description provided for @activityEmptyFilters.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches these filters'**
  String get activityEmptyFilters;

  /// Inside activityHides…: the budget the list is of.
  ///
  /// In en, this message translates to:
  /// **' in {budget}'**
  String activityInBudget(String budget);

  /// Inside activityHides…: budgets viewed together.
  ///
  /// In en, this message translates to:
  /// **' in these budgets'**
  String get activityInTheseBudgets;

  /// No description provided for @activityHidesSearch.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This search hides the only expense{where}.} other{This search hides all {count} expenses{where}.}}'**
  String activityHidesSearch(int count, String where);

  /// No description provided for @activityHidesSearchFilter.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The search and filter hide the only expense{where}.} other{The search and filter hide all {count} expenses{where}.}}'**
  String activityHidesSearchFilter(int count, String where);

  /// No description provided for @activityHidesSearchFilters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The search and filters hide the only expense{where}.} other{The search and filters hide all {count} expenses{where}.}}'**
  String activityHidesSearchFilters(int count, String where);

  /// No description provided for @activityHidesFilter.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This filter hides the only expense{where}.} other{This filter hides all {count} expenses{where}.}}'**
  String activityHidesFilter(int count, String where);

  /// No description provided for @activityHidesFilters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{These filters hide the only expense{where}.} other{These filters hide all {count} expenses{where}.}}'**
  String activityHidesFilters(int count, String where);

  /// No description provided for @activityBudgetsAlone.
  ///
  /// In en, this message translates to:
  /// **'Budget starts and ends show only when no other filter or search is on.'**
  String get activityBudgetsAlone;

  /// No description provided for @activityNoBudgetMarkers.
  ///
  /// In en, this message translates to:
  /// **'No budget started or ended.'**
  String get activityNoBudgetMarkers;

  /// No description provided for @activityWhatNoExpense.
  ///
  /// In en, this message translates to:
  /// **'No expense'**
  String get activityWhatNoExpense;

  /// No description provided for @activityWhatNoBill.
  ///
  /// In en, this message translates to:
  /// **'No bill payment'**
  String get activityWhatNoBill;

  /// No description provided for @activityWhatNoCategoryExpense.
  ///
  /// In en, this message translates to:
  /// **'No {category} expense'**
  String activityWhatNoCategoryExpense(String category);

  /// No description provided for @activityWhatNoCategoryBill.
  ///
  /// In en, this message translates to:
  /// **'No {category} bill payment'**
  String activityWhatNoCategoryBill(String category);

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' between {min} and {max}'**
  String activityWhatBetween(String min, String max);

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' of {amount} or more'**
  String activityWhatAtLeast(String amount);

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' of {amount} or less'**
  String activityWhatAtMost(String amount);

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' matching “{query}”'**
  String activityWhatMatching(String query);

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' tagged {tags}'**
  String activityWhatTagged(String tags);

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' with a receipt'**
  String get activityWhatReceipt;

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' was paid later'**
  String get activityWhatPaidLater;

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' today'**
  String get activityWhatToday;

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' yesterday'**
  String get activityWhatYesterday;

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' this week'**
  String get activityWhatThisWeek;

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' last week'**
  String get activityWhatLastWeek;

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' this month'**
  String get activityWhatThisMonth;

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' last month'**
  String get activityWhatLastMonth;

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' this year'**
  String get activityWhatThisYear;

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' on {date}'**
  String activityWhatOn(String date);

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' in {dates}'**
  String activityWhatIn(String dates);

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' since {date}'**
  String activityWhatSince(String date);

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **' up to {date}'**
  String activityWhatUpTo(String date);

  /// A part of the empty state’s first sentence ("No Fuel expense of ₹500 or more this week."); keep the leading space or comma.
  ///
  /// In en, this message translates to:
  /// **', not counting bill payments'**
  String get activityWhatNotBills;

  /// The full stop after the parts.
  ///
  /// In en, this message translates to:
  /// **'.'**
  String get activityWhatEnd;

  /// No description provided for @activityInfoCombinedTitle.
  ///
  /// In en, this message translates to:
  /// **'Combined expenses'**
  String get activityInfoCombinedTitle;

  /// No description provided for @activityInfoCombinedWhat.
  ///
  /// In en, this message translates to:
  /// **'One list showing the expenses of every budget you selected, so you can compare or review them together. Your budgets themselves are not merged: each keeps its own amount, period and Today\'s Safe Spending.'**
  String get activityInfoCombinedWhat;

  /// No description provided for @activityInfoCombinedHow.
  ///
  /// In en, this message translates to:
  /// **'Expenses from the selected budgets are loaded into a single list, grouped by day and sorted the way you choose. The line under the chips counts and totals the expenses shown after search and filters.'**
  String get activityInfoCombinedHow;

  /// No description provided for @activityInfoCombinedNotes.
  ///
  /// In en, this message translates to:
  /// **'• Every expense still belongs to its original budget. The tag on each row shows which one\n• Tap the info icon on a row to see the expense\'s budget, category, amount, date and time\n• Only budgets that are not archived can be selected\n• Search, filters and sorting work across all selected budgets\n• Open the budget menu under the title to change the budgets or go back to your active budget'**
  String get activityInfoCombinedNotes;

  /// No description provided for @activityInfoWhat.
  ///
  /// In en, this message translates to:
  /// **'Every expense in your active budget. By day puts them one day at a time on the line: each day says what was spent against that day’s amount and whether it ended under or over. By category ranks where the money went. Tap the budget’s name under the title to switch budget or view budgets together.'**
  String get activityInfoWhat;

  /// No description provided for @activityInfoHow.
  ///
  /// In en, this message translates to:
  /// **'A day’s amount is that day’s Safe Spending: what was free to spend that morning shared over the days left. Under or over is that amount minus what the day spent. With a filter or search on, each day says how much of its spending is shown.'**
  String get activityInfoHow;

  /// No description provided for @activityInfoNotes.
  ///
  /// In en, this message translates to:
  /// **'• The category chips and Sort and filter narrow the list; the line under the chips says how many expenses are shown, and Clear filters ends it\n• Highest and lowest amount rank one list across every day\n• Each expense belongs to one budget and counts toward that budget’s Today’s Safe Spending\n• Swipe an expense left to delete it: it asks first, and Undo is offered for 4 seconds after\n• Press and hold an expense to edit, duplicate, move or delete it'**
  String get activityInfoNotes;

  /// No description provided for @spendingMixedCurrencies.
  ///
  /// In en, this message translates to:
  /// **'These budgets are in different currencies, so their categories can’t be added up together.'**
  String get spendingMixedCurrencies;

  /// No description provided for @spendingViewOne.
  ///
  /// In en, this message translates to:
  /// **'View one budget'**
  String get spendingViewOne;

  /// No description provided for @spendingShowsByDay.
  ///
  /// In en, this message translates to:
  /// **'Shows them by day'**
  String get spendingShowsByDay;

  /// No description provided for @spendingNotOverYet.
  ///
  /// In en, this message translates to:
  /// **'Not over on any day so far'**
  String get spendingNotOverYet;

  /// No description provided for @spendingOverOnDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Over on {count} days}}'**
  String spendingOverOnDays(int count);

  /// No description provided for @spendingOverOn.
  ///
  /// In en, this message translates to:
  /// **'Over on {days}'**
  String spendingOverOn(String days);

  /// No description provided for @spendingDayByDay.
  ///
  /// In en, this message translates to:
  /// **'Day by day'**
  String get spendingDayByDay;

  /// No description provided for @spendingDayByDayLabel.
  ///
  /// In en, this message translates to:
  /// **'Day by day, {summary}'**
  String spendingDayByDayLabel(String summary);

  /// No description provided for @activityInfoSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Expense information'**
  String get activityInfoSheetTitle;

  /// No description provided for @activityInfoSheetSub.
  ///
  /// In en, this message translates to:
  /// **'This expense belongs to one budget only.'**
  String get activityInfoSheetSub;

  /// No description provided for @activityUnknownBudget.
  ///
  /// In en, this message translates to:
  /// **'Unknown budget'**
  String get activityUnknownBudget;

  /// No description provided for @activityTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get activityTime;

  /// No description provided for @activityNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get activityNotSet;

  /// No description provided for @activityMenuArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get activityMenuArchived;

  /// No description provided for @activityMenuDayOf.
  ///
  /// In en, this message translates to:
  /// **'Day {day} of {total}, ends {date}'**
  String activityMenuDayOf(String day, String total, String date);

  /// No description provided for @activityMenuStarts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Starts {date}, runs {count} day} other{Starts {date}, runs {count} days}}'**
  String activityMenuStarts(int count, String date);

  /// No description provided for @activityMenuEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended {date}'**
  String activityMenuEnded(String date);

  /// No description provided for @activityMenuAbout.
  ///
  /// In en, this message translates to:
  /// **'About budgets and this list'**
  String get activityMenuAbout;

  /// No description provided for @activityMenuShownTitle.
  ///
  /// In en, this message translates to:
  /// **'Shown on Spending'**
  String get activityMenuShownTitle;

  /// No description provided for @activityMenuActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Active budget'**
  String get activityMenuActiveTitle;

  /// No description provided for @activityMenuShowsAll.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =2{Spending shows both. Today follows {name}.} other{Spending shows all {count}. Today follows {name}.}}'**
  String activityMenuShowsAll(int count, String name);

  /// No description provided for @activityMenuFollowIt.
  ///
  /// In en, this message translates to:
  /// **'Today and Spending follow it.'**
  String get activityMenuFollowIt;

  /// No description provided for @activityMenuOneList.
  ///
  /// In en, this message translates to:
  /// **'One list on Spending'**
  String get activityMenuOneList;

  /// No description provided for @activityMenuShowOne.
  ///
  /// In en, this message translates to:
  /// **'Show one only. Today follows that one.'**
  String get activityMenuShowOne;

  /// No description provided for @activityMenuLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your budgets…'**
  String get activityMenuLoading;

  /// No description provided for @activityMenuNeedsBudgets.
  ///
  /// In en, this message translates to:
  /// **'Needs your budgets loaded'**
  String get activityMenuNeedsBudgets;

  /// No description provided for @activityMenuChange.
  ///
  /// In en, this message translates to:
  /// **'Change budgets'**
  String get activityMenuChange;

  /// No description provided for @activityMenuTogether.
  ///
  /// In en, this message translates to:
  /// **'View budgets together'**
  String get activityMenuTogether;

  /// No description provided for @activityMenuAddRemove.
  ///
  /// In en, this message translates to:
  /// **'Add or remove a budget'**
  String get activityMenuAddRemove;

  /// No description provided for @activityMenuTwoOrMore.
  ///
  /// In en, this message translates to:
  /// **'One list from two or more'**
  String get activityMenuTwoOrMore;

  /// No description provided for @activityMenuPeriods.
  ///
  /// In en, this message translates to:
  /// **'Earlier periods and other dates'**
  String get activityMenuPeriods;

  /// No description provided for @activityMenuPeriodsLine.
  ///
  /// In en, this message translates to:
  /// **'Look back without changing Today'**
  String get activityMenuPeriodsLine;

  /// No description provided for @activityMenuManage.
  ///
  /// In en, this message translates to:
  /// **'Manage budgets'**
  String get activityMenuManage;

  /// No description provided for @activityMenuManageLine.
  ///
  /// In en, this message translates to:
  /// **'Add, edit or archive'**
  String get activityMenuManageLine;

  /// No description provided for @activityMenuTickOne.
  ///
  /// In en, this message translates to:
  /// **'Tick one more budget'**
  String get activityMenuTickOne;

  /// No description provided for @activityMenuShowingThese.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Showing these {count} now}}'**
  String activityMenuShowingThese(int count);

  /// No description provided for @activityMenuShowTogether.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Show {count} budgets together}}'**
  String activityMenuShowTogether(int count);

  /// No description provided for @activityMenuTogetherTitle.
  ///
  /// In en, this message translates to:
  /// **'View together'**
  String get activityMenuTogetherTitle;

  /// No description provided for @activityMenuTogetherSub.
  ///
  /// In en, this message translates to:
  /// **'Tick two or more. Each budget keeps its own amount and dates.'**
  String get activityMenuTogetherSub;

  /// No description provided for @activityMenuLoadingBudgets.
  ///
  /// In en, this message translates to:
  /// **'Loading budgets'**
  String get activityMenuLoadingBudgets;

  /// No description provided for @activityMenuLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your budgets. Nothing has changed.'**
  String get activityMenuLoadFailed;

  /// No description provided for @activitySheetShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get activitySheetShow;

  /// No description provided for @activitySheetWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get activitySheetWhen;

  /// No description provided for @activitySheetThisBudget.
  ///
  /// In en, this message translates to:
  /// **'This budget'**
  String get activitySheetThisBudget;

  /// No description provided for @activitySheetDates.
  ///
  /// In en, this message translates to:
  /// **'Dates…'**
  String get activitySheetDates;

  /// No description provided for @activitySheetDatesChange.
  ///
  /// In en, this message translates to:
  /// **'Dates: {range}. Change'**
  String activitySheetDatesChange(String range);

  /// No description provided for @activitySheetChooseDates.
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get activitySheetChooseDates;

  /// No description provided for @activitySheetAllCategories.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get activitySheetAllCategories;

  /// No description provided for @activitySheetCategoryChange.
  ///
  /// In en, this message translates to:
  /// **'Category: {name}. Change'**
  String activitySheetCategoryChange(String name);

  /// No description provided for @activitySheetSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get activitySheetSort;

  /// No description provided for @activitySheetMoreFilters.
  ///
  /// In en, this message translates to:
  /// **'More filters'**
  String get activitySheetMoreFilters;

  /// No description provided for @activitySheetMoreFiltersValue.
  ///
  /// In en, this message translates to:
  /// **'Amount, tags, receipt'**
  String get activitySheetMoreFiltersValue;

  /// No description provided for @activitySheetAtLeast.
  ///
  /// In en, this message translates to:
  /// **'At least'**
  String get activitySheetAtLeast;

  /// No description provided for @activitySheetAtMost.
  ///
  /// In en, this message translates to:
  /// **'At most'**
  String get activitySheetAtMost;

  /// No description provided for @activitySheetTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get activitySheetTags;

  /// No description provided for @activitySheetReceiptOnly.
  ///
  /// In en, this message translates to:
  /// **'Only with a receipt'**
  String get activitySheetReceiptOnly;

  /// No description provided for @activitySheetLineLabel.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}'**
  String activitySheetLineLabel(String label, String value);

  /// No description provided for @activityDatesTapFirst.
  ///
  /// In en, this message translates to:
  /// **'Tap the first day, then the last.'**
  String get activityDatesTapFirst;

  /// No description provided for @activityDatesNone.
  ///
  /// In en, this message translates to:
  /// **'{days} · no expenses'**
  String activityDatesNone(String days);

  /// No description provided for @activityDatesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{days} · {count} expense} other{{days} · {count} expenses}}'**
  String activityDatesCount(int count, String days);

  /// No description provided for @activityDatesHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap the first day, then the last. Days after today have no expenses yet.'**
  String get activityDatesHelp;

  /// No description provided for @activityDatesNoExpenses.
  ///
  /// In en, this message translates to:
  /// **'No expenses on these days'**
  String get activityDatesNoExpenses;

  /// No description provided for @activityDatesDayToday.
  ///
  /// In en, this message translates to:
  /// **'{day}, today'**
  String activityDatesDayToday(String day);

  /// No description provided for @activityDatesDayLater.
  ///
  /// In en, this message translates to:
  /// **'{day}, no expenses yet'**
  String activityDatesDayLater(String day);

  /// No description provided for @activityFilterFromDate.
  ///
  /// In en, this message translates to:
  /// **'From date'**
  String get activityFilterFromDate;

  /// No description provided for @activityFilterToDate.
  ///
  /// In en, this message translates to:
  /// **'To date'**
  String get activityFilterToDate;

  /// No description provided for @activityFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get activityFilterTitle;

  /// No description provided for @activityFilterReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get activityFilterReset;

  /// No description provided for @activityFilterDateRange.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get activityFilterDateRange;

  /// No description provided for @activityFilterFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get activityFilterFrom;

  /// No description provided for @activityFilterTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get activityFilterTo;

  /// No description provided for @activityFilterClearStart.
  ///
  /// In en, this message translates to:
  /// **'Clear start date'**
  String get activityFilterClearStart;

  /// No description provided for @activityFilterClearEnd.
  ///
  /// In en, this message translates to:
  /// **'Clear end date'**
  String get activityFilterClearEnd;

  /// No description provided for @activityFilterAmountRange.
  ///
  /// In en, this message translates to:
  /// **'Amount range'**
  String get activityFilterAmountRange;

  /// No description provided for @activityFilterMin.
  ///
  /// In en, this message translates to:
  /// **'Min'**
  String get activityFilterMin;

  /// No description provided for @activityFilterMax.
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get activityFilterMax;

  /// No description provided for @activityFilterTagHint.
  ///
  /// In en, this message translates to:
  /// **'Add a tag, e.g. lunch'**
  String get activityFilterTagHint;

  /// No description provided for @activityFilterAddTag.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get activityFilterAddTag;

  /// No description provided for @activityFilterReceiptOnly.
  ///
  /// In en, this message translates to:
  /// **'Only expenses with a receipt'**
  String get activityFilterReceiptOnly;

  /// No description provided for @expenseOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this expense. Try again.'**
  String get expenseOpenFailed;

  /// No description provided for @expenseChooseBudgetFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a budget for this expense first.'**
  String get expenseChooseBudgetFirst;

  /// No description provided for @expenseAdded.
  ///
  /// In en, this message translates to:
  /// **'Expense added'**
  String get expenseAdded;

  /// No description provided for @expenseSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the expense. Try again.'**
  String get expenseSaveFailed;

  /// No description provided for @expenseUpdated.
  ///
  /// In en, this message translates to:
  /// **'Expense updated'**
  String get expenseUpdated;

  /// No description provided for @expenseChangesFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your changes. Try again.'**
  String get expenseChangesFailed;

  /// No description provided for @expenseDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the expense. Try again.'**
  String get expenseDeleteFailed;

  /// No description provided for @expenseDeleted.
  ///
  /// In en, this message translates to:
  /// **'Expense deleted'**
  String get expenseDeleted;

  /// No description provided for @expenseBack.
  ///
  /// In en, this message translates to:
  /// **'Expense is back'**
  String get expenseBack;

  /// No description provided for @expenseRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore the expense. Try again.'**
  String get expenseRestoreFailed;

  /// No description provided for @expenseNotFound.
  ///
  /// In en, this message translates to:
  /// **'Expense not found'**
  String get expenseNotFound;

  /// No description provided for @expenseIdEmpty.
  ///
  /// In en, this message translates to:
  /// **'Expense id cannot be empty'**
  String get expenseIdEmpty;

  /// No description provided for @expenseInvalidReceipt.
  ///
  /// In en, this message translates to:
  /// **'Invalid receipt path'**
  String get expenseInvalidReceipt;

  /// No description provided for @expenseTooManyTags.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Cannot add more than {count} tags}}'**
  String expenseTooManyTags(int count);

  /// No description provided for @expenseTagTooLong.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Tags can be up to {count} characters}}'**
  String expenseTagTooLong(int count);

  /// No description provided for @expenseTagLimit.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{You can add up to {count} tags}}'**
  String expenseTagLimit(int count);

  /// No description provided for @expenseTagAlready.
  ///
  /// In en, this message translates to:
  /// **'Already added as {tag}'**
  String expenseTagAlready(String tag);

  /// No description provided for @expenseRemoveTag.
  ///
  /// In en, this message translates to:
  /// **'Remove tag {tag}'**
  String expenseRemoveTag(String tag);

  /// No description provided for @expenseAddTagHint.
  ///
  /// In en, this message translates to:
  /// **'Add a tag'**
  String get expenseAddTagHint;

  /// No description provided for @expenseFinishFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t finish that. Try again.'**
  String get expenseFinishFailed;

  /// No description provided for @expenseEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit expense'**
  String get expenseEditTitle;

  /// No description provided for @expenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expenseTitle;

  /// No description provided for @expenseBackToSpending.
  ///
  /// In en, this message translates to:
  /// **'Back to Spending'**
  String get expenseBackToSpending;

  /// No description provided for @expenseOpenFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this expense'**
  String get expenseOpenFailedTitle;

  /// No description provided for @expenseOpenFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'It\'s still on this device. Try again in a moment.'**
  String get expenseOpenFailedMessage;

  /// No description provided for @expenseNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted on another screen.'**
  String get expenseNotFoundMessage;

  /// No description provided for @expenseBackToExpenses.
  ///
  /// In en, this message translates to:
  /// **'Back to expenses'**
  String get expenseBackToExpenses;

  /// No description provided for @expenseFromBudget.
  ///
  /// In en, this message translates to:
  /// **'From {budget}'**
  String expenseFromBudget(String budget);

  /// No description provided for @expenseCategoryFromBudget.
  ///
  /// In en, this message translates to:
  /// **'{category}, from {budget}'**
  String expenseCategoryFromBudget(String category, String budget);

  /// No description provided for @expenseShareOfDay.
  ///
  /// In en, this message translates to:
  /// **'Share of the day'**
  String get expenseShareOfDay;

  /// No description provided for @expenseShareValue.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of {amount}'**
  String expenseShareValue(String percent, String amount);

  /// No description provided for @expenseReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get expenseReceipt;

  /// No description provided for @expensePaidBill.
  ///
  /// In en, this message translates to:
  /// **'Paid bill'**
  String get expensePaidBill;

  /// No description provided for @expenseOnTab.
  ///
  /// In en, this message translates to:
  /// **'On {tab}'**
  String expenseOnTab(String tab);

  /// No description provided for @expenseTabPaidOf.
  ///
  /// In en, this message translates to:
  /// **'paid {paid} of {amount}'**
  String expenseTabPaidOf(String paid, String amount);

  /// No description provided for @expenseDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get expenseDuplicate;

  /// No description provided for @expenseMoveToBudget.
  ///
  /// In en, this message translates to:
  /// **'Move to another budget'**
  String get expenseMoveToBudget;

  /// No description provided for @expenseDeleteExpense.
  ///
  /// In en, this message translates to:
  /// **'Delete expense'**
  String get expenseDeleteExpense;

  /// No description provided for @expenseAddedOn.
  ///
  /// In en, this message translates to:
  /// **'Added {date}'**
  String expenseAddedOn(String date);

  /// No description provided for @expenseAddedEdited.
  ///
  /// In en, this message translates to:
  /// **'Added {date}, edited {edited}'**
  String expenseAddedEdited(String date, String edited);

  /// No description provided for @expenseOpenPhoto.
  ///
  /// In en, this message translates to:
  /// **'Open photo'**
  String get expenseOpenPhoto;

  /// No description provided for @expenseNotOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Not on this phone'**
  String get expenseNotOnPhone;

  /// No description provided for @expenseReceiptUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Receipt unavailable'**
  String get expenseReceiptUnavailable;

  /// No description provided for @expenseDuplicateHint.
  ///
  /// In en, this message translates to:
  /// **'Start a new expense with the same details'**
  String get expenseDuplicateHint;

  /// No description provided for @expenseUndoHint.
  ///
  /// In en, this message translates to:
  /// **'You can undo for a few seconds'**
  String get expenseUndoHint;

  /// No description provided for @expenseDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String expenseDeleteTitle(String name);

  /// No description provided for @expenseDeleteTitleUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Delete this expense?'**
  String get expenseDeleteTitleUnnamed;

  /// No description provided for @expenseEffectTodaysAmount.
  ///
  /// In en, this message translates to:
  /// **'Today’s amount becomes {amount}.'**
  String expenseEffectTodaysAmount(String amount);

  /// No description provided for @expenseEffectOverToday.
  ///
  /// In en, this message translates to:
  /// **'Over today becomes {amount}.'**
  String expenseEffectOverToday(String amount);

  /// No description provided for @expenseEffectLeftToday.
  ///
  /// In en, this message translates to:
  /// **'Left today becomes {amount}.'**
  String expenseEffectLeftToday(String amount);

  /// The delete dialog: "₹120, today." {when} is today, yesterday or a day.
  ///
  /// In en, this message translates to:
  /// **'{amount}, {when}.'**
  String expenseFacts(String amount, String when);

  /// No description provided for @expenseFactsTime.
  ///
  /// In en, this message translates to:
  /// **'{amount}, {when} at {time}.'**
  String expenseFactsTime(String amount, String when, String time);

  /// No description provided for @expenseFactsCategory.
  ///
  /// In en, this message translates to:
  /// **'{amount} for {category}, {when}.'**
  String expenseFactsCategory(String amount, String category, String when);

  /// No description provided for @expenseFactsCategoryTime.
  ///
  /// In en, this message translates to:
  /// **'{amount} for {category}, {when} at {time}.'**
  String expenseFactsCategoryTime(
    String amount,
    String category,
    String when,
    String time,
  );

  /// No description provided for @expenseNoOtherBudget.
  ///
  /// In en, this message translates to:
  /// **'There is no other budget to move to.'**
  String get expenseNoOtherBudget;

  /// No description provided for @expenseMoveCurrency.
  ///
  /// In en, this message translates to:
  /// **'Uses {currency}. Amounts aren\'t converted, so this expense can\'t move here.'**
  String expenseMoveCurrency(String currency);

  /// No description provided for @expenseMoveOutside.
  ///
  /// In en, this message translates to:
  /// **'This expense is dated {date}, outside this period.'**
  String expenseMoveOutside(String date);

  /// No description provided for @expenseMoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Move to budget'**
  String get expenseMoveTitle;

  /// No description provided for @expenseMoveRule.
  ///
  /// In en, this message translates to:
  /// **'The expense date must fall inside the budget period, and the budget must use the same currency.'**
  String get expenseMoveRule;

  /// No description provided for @expensePaidBillMoveHint.
  ///
  /// In en, this message translates to:
  /// **'Paid bill: {title}. Moving it unlinks it from the bill.'**
  String expensePaidBillMoveHint(String title);

  /// No description provided for @expensePaidBillMoveRowHint.
  ///
  /// In en, this message translates to:
  /// **'Unlinks the bill. Can’t be undone.'**
  String get expensePaidBillMoveRowHint;

  /// No description provided for @expenseBillStaysPaidIf.
  ///
  /// In en, this message translates to:
  /// **'If you delete or move this expense, {title} stays paid.'**
  String expenseBillStaysPaidIf(String title);

  /// No description provided for @expenseBillBackTodaysAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} goes back to Free to spend and today’s amount becomes {figure}.'**
  String expenseBillBackTodaysAmount(String amount, String figure);

  /// No description provided for @expenseBillBackOverToday.
  ///
  /// In en, this message translates to:
  /// **'{amount} goes back to Free to spend and over today becomes {figure}.'**
  String expenseBillBackOverToday(String amount, String figure);

  /// No description provided for @expenseBillBackLeftToday.
  ///
  /// In en, this message translates to:
  /// **'{amount} goes back to Free to spend and left today becomes {figure}.'**
  String expenseBillBackLeftToday(String amount, String figure);

  /// No description provided for @expenseBillStaysPaid.
  ///
  /// In en, this message translates to:
  /// **'{title} stays paid.'**
  String expenseBillStaysPaid(String title);

  /// No description provided for @expenseDateHelp.
  ///
  /// In en, this message translates to:
  /// **'Expense date'**
  String get expenseDateHelp;

  /// No description provided for @expenseSelectDate.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get expenseSelectDate;

  /// No description provided for @expenseDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date, {value}'**
  String expenseDateLabel(String value);

  /// No description provided for @expenseDateLabelError.
  ///
  /// In en, this message translates to:
  /// **'Date, {value}, {error}'**
  String expenseDateLabelError(String value, String error);

  /// No description provided for @expenseTimeHelp.
  ///
  /// In en, this message translates to:
  /// **'Expense time'**
  String get expenseTimeHelp;

  /// No description provided for @expenseSelectTime.
  ///
  /// In en, this message translates to:
  /// **'Select time'**
  String get expenseSelectTime;

  /// No description provided for @expenseTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time, {value}'**
  String expenseTimeLabel(String value);

  /// No description provided for @expenseOutsidePeriod.
  ///
  /// In en, this message translates to:
  /// **'Outside the {budget} budget period ({dates}).'**
  String expenseOutsidePeriod(String budget, String dates);

  /// No description provided for @expenseCameraFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the camera. Check Monivo can use it.'**
  String get expenseCameraFailed;

  /// No description provided for @expenseImageFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t attach that image. Try another.'**
  String get expenseImageFailed;

  /// No description provided for @expenseAttachReceipt.
  ///
  /// In en, this message translates to:
  /// **'Attach a receipt'**
  String get expenseAttachReceipt;

  /// No description provided for @expenseTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get expenseTakePhoto;

  /// No description provided for @expenseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get expenseFromGallery;

  /// No description provided for @expenseAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get expenseAddPhoto;

  /// No description provided for @expenseKeptOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Kept on this phone only.'**
  String get expenseKeptOnPhone;

  /// No description provided for @expenseReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get expenseReplace;

  /// No description provided for @expenseReceiptMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'This photo isn’t on this phone'**
  String get expenseReceiptMissingTitle;

  /// No description provided for @expenseReceiptMissingMessage.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted, or it came from another phone’s backup.'**
  String get expenseReceiptMissingMessage;

  /// No description provided for @expenseRemoveReceipt.
  ///
  /// In en, this message translates to:
  /// **'Remove receipt'**
  String get expenseRemoveReceipt;

  /// No description provided for @expenseChooseAnother.
  ///
  /// In en, this message translates to:
  /// **'Choose another'**
  String get expenseChooseAnother;

  /// No description provided for @expenseReceiptRemoved.
  ///
  /// In en, this message translates to:
  /// **'Receipt removed'**
  String get expenseReceiptRemoved;

  /// No description provided for @expenseReceiptPhoto.
  ///
  /// In en, this message translates to:
  /// **'Receipt photo'**
  String get expenseReceiptPhoto;

  /// No description provided for @expenseChooseCategory.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get expenseChooseCategory;

  /// No description provided for @expenseFindCategory.
  ///
  /// In en, this message translates to:
  /// **'Find a category'**
  String get expenseFindCategory;

  /// No description provided for @expenseNotUsedYet.
  ///
  /// In en, this message translates to:
  /// **'Not used yet'**
  String get expenseNotUsedYet;

  /// No description provided for @expenseCategoryCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} category} other{{count} categories}}'**
  String expenseCategoryCount(int count);

  /// No description provided for @expenseCategoryCountRanked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} category, most used first} other{{count} categories, most used first}}'**
  String expenseCategoryCountRanked(int count);

  /// No description provided for @expenseNoCategoryMatch.
  ///
  /// In en, this message translates to:
  /// **'No category matches “{query}”'**
  String expenseNoCategoryMatch(String query);

  /// No description provided for @expenseDiscardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get expenseDiscardChangesTitle;

  /// No description provided for @expenseDiscardChangesMessage.
  ///
  /// In en, this message translates to:
  /// **'Your changes haven\'t been saved.'**
  String get expenseDiscardChangesMessage;

  /// No description provided for @expenseTabCurrency.
  ///
  /// In en, this message translates to:
  /// **'{tab} is in {currency}. Pick a budget in {currency}, or another tab.'**
  String expenseTabCurrency(String tab, String currency);

  /// No description provided for @expenseCountInTitle.
  ///
  /// In en, this message translates to:
  /// **'Count this in {currency}?'**
  String expenseCountInTitle(String currency);

  /// No description provided for @expenseCountInMessage.
  ///
  /// In en, this message translates to:
  /// **'{budget} uses {currency}, so this expense will be counted as {amount} there. The amount is not converted; check it is in {currency} before saving.'**
  String expenseCountInMessage(String budget, String currency, String amount);

  /// No description provided for @expenseSaveIn.
  ///
  /// In en, this message translates to:
  /// **'Save in {currency}'**
  String expenseSaveIn(String currency);

  /// No description provided for @expenseGoBack.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get expenseGoBack;

  /// No description provided for @expenseChooseCategoryError.
  ///
  /// In en, this message translates to:
  /// **'Choose a category for this expense.'**
  String get expenseChooseCategoryError;

  /// No description provided for @expenseChooseBudgetError.
  ///
  /// In en, this message translates to:
  /// **'Choose the budget this expense belongs to.'**
  String get expenseChooseBudgetError;

  /// No description provided for @expenseChangesSaved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved'**
  String get expenseChangesSaved;

  /// No description provided for @expenseSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get expenseSaveChanges;

  /// No description provided for @expenseDayTime.
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String expenseDayTime(String day, String time);

  /// No description provided for @expenseWhenNoTime.
  ///
  /// In en, this message translates to:
  /// **'Date: {day}, no time. Change'**
  String expenseWhenNoTime(String day);

  /// No description provided for @expenseWhenLabel.
  ///
  /// In en, this message translates to:
  /// **'Date and time: {value}. Change'**
  String expenseWhenLabel(String value);

  /// No description provided for @expenseDateAndTime.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get expenseDateAndTime;

  /// No description provided for @expenseNoTime.
  ///
  /// In en, this message translates to:
  /// **'No time'**
  String get expenseNoTime;

  /// No description provided for @expenseTapToChange.
  ///
  /// In en, this message translates to:
  /// **'tap to change'**
  String get expenseTapToChange;

  /// No description provided for @expenseWasTapToChange.
  ///
  /// In en, this message translates to:
  /// **'was {amount} · tap to change'**
  String expenseWasTapToChange(String amount);

  /// No description provided for @expenseCategoriesFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load categories.'**
  String get expenseCategoriesFailed;

  /// No description provided for @expenseDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get expenseDetails;

  /// No description provided for @expenseBudgetsFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your budgets.'**
  String get expenseBudgetsFailed;

  /// No description provided for @expenseCreateBudgetFirst.
  ///
  /// In en, this message translates to:
  /// **'Create a budget before adding expenses.'**
  String get expenseCreateBudgetFirst;

  /// No description provided for @expenseCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get expenseCreate;

  /// No description provided for @expenseBudgetDates.
  ///
  /// In en, this message translates to:
  /// **'{dates}. Each budget is worked out on its own.'**
  String expenseBudgetDates(String dates);

  /// No description provided for @expenseDifferentCurrency.
  ///
  /// In en, this message translates to:
  /// **'Different currency'**
  String get expenseDifferentCurrency;

  /// No description provided for @expenseDifferentCurrencyMessage.
  ///
  /// In en, this message translates to:
  /// **'{budget} uses {currency}. The amount is not converted, so enter it in {currency}.'**
  String expenseDifferentCurrencyMessage(String budget, String currency);

  /// No description provided for @expenseBillNoTab.
  ///
  /// In en, this message translates to:
  /// **'Bill payments can\'t go on a tab.'**
  String get expenseBillNoTab;

  /// No description provided for @expenseWhichTab.
  ///
  /// In en, this message translates to:
  /// **'Which tab'**
  String get expenseWhichTab;

  /// No description provided for @expenseEarlierStays.
  ///
  /// In en, this message translates to:
  /// **'Spending on {day} comes out of what’s left for the rest of {budget}, so today’s amount stays {amount}.'**
  String expenseEarlierStays(String day, String budget, String amount);

  /// No description provided for @expenseEarlierDrops.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Spending on {day} comes out of what’s left for the rest of {budget}, so today’s amount drops by {by} ({change} over the {count} day left).} other{Spending on {day} comes out of what’s left for the rest of {budget}, so today’s amount drops by {by} ({change} over the {count} days left).}}'**
  String expenseEarlierDrops(
    int count,
    String day,
    String budget,
    String by,
    String change,
  );

  /// No description provided for @expenseEarlierRises.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Spending on {day} comes out of what’s left for the rest of {budget}, so today’s amount rises by {by} ({change} over the {count} day left).} other{Spending on {day} comes out of what’s left for the rest of {budget}, so today’s amount rises by {by} ({change} over the {count} days left).}}'**
  String expenseEarlierRises(
    int count,
    String day,
    String budget,
    String by,
    String change,
  );

  /// No description provided for @expenseTodaysAmount.
  ///
  /// In en, this message translates to:
  /// **'Today’s amount'**
  String get expenseTodaysAmount;

  /// No description provided for @expenseOverToday.
  ///
  /// In en, this message translates to:
  /// **'Over today'**
  String get expenseOverToday;

  /// No description provided for @expenseLeftToday.
  ///
  /// In en, this message translates to:
  /// **'Left today'**
  String get expenseLeftToday;

  /// No description provided for @expenseEarlierDay.
  ///
  /// In en, this message translates to:
  /// **'An earlier day'**
  String get expenseEarlierDay;

  /// An earlier figure before the new one; the arrow points to the new one.
  ///
  /// In en, this message translates to:
  /// **'{amount} →'**
  String expenseWasArrow(String amount);

  /// No description provided for @expenseWasNow.
  ///
  /// In en, this message translates to:
  /// **'was {amount}, now'**
  String expenseWasNow(String amount);

  /// No description provided for @expenseIconRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get expenseIconRestaurant;

  /// No description provided for @expenseIconFastFood.
  ///
  /// In en, this message translates to:
  /// **'Fast food'**
  String get expenseIconFastFood;

  /// No description provided for @expenseIconCafe.
  ///
  /// In en, this message translates to:
  /// **'Café'**
  String get expenseIconCafe;

  /// No description provided for @expenseIconGroceries.
  ///
  /// In en, this message translates to:
  /// **'Groceries'**
  String get expenseIconGroceries;

  /// No description provided for @expenseIconShoppingCart.
  ///
  /// In en, this message translates to:
  /// **'Shopping cart'**
  String get expenseIconShoppingCart;

  /// No description provided for @expenseIconShoppingBag.
  ///
  /// In en, this message translates to:
  /// **'Shopping bag'**
  String get expenseIconShoppingBag;

  /// No description provided for @expenseIconClothes.
  ///
  /// In en, this message translates to:
  /// **'Clothes'**
  String get expenseIconClothes;

  /// No description provided for @expenseIconFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get expenseIconFuel;

  /// No description provided for @expenseIconCar.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get expenseIconCar;

  /// No description provided for @expenseIconBus.
  ///
  /// In en, this message translates to:
  /// **'Bus'**
  String get expenseIconBus;

  /// No description provided for @expenseIconTrain.
  ///
  /// In en, this message translates to:
  /// **'Train'**
  String get expenseIconTrain;

  /// No description provided for @expenseIconFlights.
  ///
  /// In en, this message translates to:
  /// **'Flights'**
  String get expenseIconFlights;

  /// No description provided for @expenseIconHotel.
  ///
  /// In en, this message translates to:
  /// **'Hotel'**
  String get expenseIconHotel;

  /// No description provided for @expenseIconHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get expenseIconHome;

  /// No description provided for @expenseIconElectricity.
  ///
  /// In en, this message translates to:
  /// **'Electricity'**
  String get expenseIconElectricity;

  /// No description provided for @expenseIconWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get expenseIconWater;

  /// No description provided for @expenseIconInternet.
  ///
  /// In en, this message translates to:
  /// **'Internet'**
  String get expenseIconInternet;

  /// No description provided for @expenseIconPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get expenseIconPhone;

  /// No description provided for @expenseIconLaptop.
  ///
  /// In en, this message translates to:
  /// **'Laptop'**
  String get expenseIconLaptop;

  /// No description provided for @expenseIconSubscriptions.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get expenseIconSubscriptions;

  /// No description provided for @expenseIconMovies.
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get expenseIconMovies;

  /// No description provided for @expenseIconMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get expenseIconMusic;

  /// No description provided for @expenseIconGames.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get expenseIconGames;

  /// No description provided for @expenseIconFitness.
  ///
  /// In en, this message translates to:
  /// **'Fitness'**
  String get expenseIconFitness;

  /// No description provided for @expenseIconSpa.
  ///
  /// In en, this message translates to:
  /// **'Spa'**
  String get expenseIconSpa;

  /// No description provided for @expenseIconHospital.
  ///
  /// In en, this message translates to:
  /// **'Hospital'**
  String get expenseIconHospital;

  /// No description provided for @expenseIconMedicine.
  ///
  /// In en, this message translates to:
  /// **'Medicine'**
  String get expenseIconMedicine;

  /// No description provided for @expenseIconEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get expenseIconEducation;

  /// No description provided for @expenseIconChildcare.
  ///
  /// In en, this message translates to:
  /// **'Childcare'**
  String get expenseIconChildcare;

  /// No description provided for @expenseIconPets.
  ///
  /// In en, this message translates to:
  /// **'Pets'**
  String get expenseIconPets;

  /// No description provided for @expenseIconGifts.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get expenseIconGifts;

  /// No description provided for @expenseIconCelebration.
  ///
  /// In en, this message translates to:
  /// **'Celebration'**
  String get expenseIconCelebration;

  /// No description provided for @expenseIconCharity.
  ///
  /// In en, this message translates to:
  /// **'Charity'**
  String get expenseIconCharity;

  /// No description provided for @expenseIconRepairs.
  ///
  /// In en, this message translates to:
  /// **'Repairs'**
  String get expenseIconRepairs;

  /// No description provided for @expenseIconCleaning.
  ///
  /// In en, this message translates to:
  /// **'Cleaning'**
  String get expenseIconCleaning;

  /// No description provided for @expenseIconPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get expenseIconPayments;

  /// No description provided for @expenseIconReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get expenseIconReceipt;

  /// No description provided for @expenseIconWallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get expenseIconWallet;

  /// No description provided for @expenseIconSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get expenseIconSavings;

  /// No description provided for @expenseIconWork.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get expenseIconWork;

  /// No description provided for @expenseIconOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get expenseIconOther;

  /// No description provided for @expenseIconGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get expenseIconGeneral;

  /// No description provided for @outsideWidgetEmpty.
  ///
  /// In en, this message translates to:
  /// **'What you buy on two days or more shows here.'**
  String get outsideWidgetEmpty;

  /// An item while App lock is on: its amount and category, never its name.
  ///
  /// In en, this message translates to:
  /// **'{amount} {category}'**
  String outsideLockedItem(String amount, String category);

  /// No description provided for @outsideRecordAgainSpokenLocked.
  ///
  /// In en, this message translates to:
  /// **'Record again, {item}'**
  String outsideRecordAgainSpokenLocked(String item);

  /// No description provided for @outsideRecordAgainSpoken.
  ///
  /// In en, this message translates to:
  /// **'Record again, {title}, {amount}'**
  String outsideRecordAgainSpoken(String title, String amount);

  /// No description provided for @outsideRecordAgainSpokenTab.
  ///
  /// In en, this message translates to:
  /// **'Record again, {title}, {amount}, on the {tab} tab'**
  String outsideRecordAgainSpokenTab(String title, String amount, String tab);

  /// No description provided for @outsideRecordAgainSpokenToday.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Record again, {title}, {amount}. Already recorded {count} today}}'**
  String outsideRecordAgainSpokenToday(String title, String amount, int count);

  /// No description provided for @outsideRecordAgainSpokenTabToday.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Record again, {title}, {amount}, on the {tab} tab. Already recorded {count} today}}'**
  String outsideRecordAgainSpokenTabToday(
    String title,
    String amount,
    String tab,
    int count,
  );

  /// item: "Lunch ₹120", or the amount alone.
  ///
  /// In en, this message translates to:
  /// **'{item} added'**
  String outsideAdded(String item);

  /// No description provided for @outsideAddedOnTab.
  ///
  /// In en, this message translates to:
  /// **'{item} added, on {tab} tab'**
  String outsideAddedOnTab(String item, String tab);

  /// No description provided for @outsideAddedIn.
  ///
  /// In en, this message translates to:
  /// **'{item} added, in {category}'**
  String outsideAddedIn(String item, String category);

  /// No description provided for @outsideLockedAdded.
  ///
  /// In en, this message translates to:
  /// **'{amount} added.'**
  String outsideLockedAdded(String amount);

  /// No description provided for @outsideAddedAgain.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{title} {amount} added again ({count} today)}}'**
  String outsideAddedAgain(String title, String amount, int count);

  /// No description provided for @outsideAgain.
  ///
  /// In en, this message translates to:
  /// **'{title} again'**
  String outsideAgain(String title);

  /// No description provided for @outsideUndoSpokenLocked.
  ///
  /// In en, this message translates to:
  /// **'Undo {item}'**
  String outsideUndoSpokenLocked(String item);

  /// No description provided for @outsideUndoSpoken.
  ///
  /// In en, this message translates to:
  /// **'Undo {title} {amount}'**
  String outsideUndoSpoken(String title, String amount);

  /// No description provided for @outsideNamesHidden.
  ///
  /// In en, this message translates to:
  /// **'names hidden'**
  String get outsideNamesHidden;

  /// No description provided for @outsideRemoved.
  ///
  /// In en, this message translates to:
  /// **'{title} {amount} removed'**
  String outsideRemoved(String title, String amount);

  /// No description provided for @outsideRemovedAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} removed'**
  String outsideRemovedAmount(String amount);

  /// Ends a sentence that has no full stop of its own.
  ///
  /// In en, this message translates to:
  /// **'{sentence}.'**
  String outsideSentenceEnd(String sentence);

  /// Where a save went when more than one budget runs ("To December").
  ///
  /// In en, this message translates to:
  /// **'To {name}'**
  String outsideToBudget(String name);

  /// No description provided for @outsideLeftToday.
  ///
  /// In en, this message translates to:
  /// **'{amount} left today'**
  String outsideLeftToday(String amount);

  /// No description provided for @outsideOverToday.
  ///
  /// In en, this message translates to:
  /// **'{amount} over today'**
  String outsideOverToday(String amount);

  /// No description provided for @outsideLeftWas.
  ///
  /// In en, this message translates to:
  /// **'{left}, was {before}'**
  String outsideLeftWas(String left, String before);

  /// No description provided for @outsideOverTitle.
  ///
  /// In en, this message translates to:
  /// **'Over today’s amount'**
  String get outsideOverTitle;

  /// No description provided for @outsideStaysToday.
  ///
  /// In en, this message translates to:
  /// **'Today’s amount stays {amount}'**
  String outsideStaysToday(String amount);

  /// No description provided for @outsideAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get outsideAddExpense;

  /// No description provided for @outsideLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get outsideLocked;

  /// No description provided for @outsideSafeSpendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Safe Spending'**
  String get outsideSafeSpendingTitle;

  /// No description provided for @outsideOpenToSee.
  ///
  /// In en, this message translates to:
  /// **'Open Monivo to see today\'s safe spending.'**
  String get outsideOpenToSee;

  /// No description provided for @outsideLockScreenAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add from the lock screen'**
  String get outsideLockScreenAddTitle;

  /// No description provided for @outsideLockScreenAddOn.
  ///
  /// In en, this message translates to:
  /// **'The Monivo tile adds without unlocking. It shows today’s figure only, never your history.'**
  String get outsideLockScreenAddOn;

  /// No description provided for @outsideLockScreenAddOff.
  ///
  /// In en, this message translates to:
  /// **'The Monivo tile asks you to unlock first'**
  String get outsideLockScreenAddOff;

  /// No description provided for @outsideLockScreenAddBlocked.
  ///
  /// In en, this message translates to:
  /// **'Turn App lock off to use this'**
  String get outsideLockScreenAddBlocked;

  /// No description provided for @outsideAdding.
  ///
  /// In en, this message translates to:
  /// **'Adding {item}…'**
  String outsideAdding(String item);

  /// No description provided for @outsideNotAdded.
  ///
  /// In en, this message translates to:
  /// **'{item} wasn’t added'**
  String outsideNotAdded(String item);

  /// No description provided for @outsideWindowNoBudget.
  ///
  /// In en, this message translates to:
  /// **'No budget is running. Set one up in Monivo.'**
  String get outsideWindowNoBudget;

  /// No description provided for @outsideWindowEnded.
  ///
  /// In en, this message translates to:
  /// **'{name} ended on {date}. Start its next period in Monivo.'**
  String outsideWindowEnded(String name, String date);

  /// No description provided for @outsideWindowNotStarted.
  ///
  /// In en, this message translates to:
  /// **'{name} starts on {date}.'**
  String outsideWindowNotStarted(String name, String date);

  /// No description provided for @outsideStaleDay.
  ///
  /// In en, this message translates to:
  /// **'This shortcut was for another day. Open Monivo to add it today.'**
  String get outsideStaleDay;

  /// No description provided for @outsideOpenMonivo.
  ///
  /// In en, this message translates to:
  /// **'Open Monivo'**
  String get outsideOpenMonivo;

  /// No description provided for @outsideTabNow.
  ///
  /// In en, this message translates to:
  /// **'{tab} now {amount}'**
  String outsideTabNow(String tab, String amount);

  /// share: how the overspend is shared, without its full stop.
  ///
  /// In en, this message translates to:
  /// **'{share}, so tomorrow is about {amount}.'**
  String outsideOverNote(String share, String amount);

  /// No description provided for @outsideUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t take it back. Try again.'**
  String get outsideUndoFailed;

  /// No description provided for @outsideUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get outsideUnlock;

  /// No description provided for @outsideSaveNoBudget.
  ///
  /// In en, this message translates to:
  /// **'No budget is running today to save this to.'**
  String get outsideSaveNoBudget;

  /// No description provided for @tileOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} over'**
  String tileOver(String amount);

  /// No description provided for @tileLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String tileLeft(String amount);

  /// No description provided for @tileTapToAdd.
  ///
  /// In en, this message translates to:
  /// **'Tap to add'**
  String get tileTapToAdd;

  /// No description provided for @tileSpoken.
  ///
  /// In en, this message translates to:
  /// **'Monivo: {rest}. Add an expense'**
  String tileSpoken(String rest);

  /// No description provided for @tileUnlockToAdd.
  ///
  /// In en, this message translates to:
  /// **'Unlock to add'**
  String get tileUnlockToAdd;

  /// No description provided for @tileLockedSpoken.
  ///
  /// In en, this message translates to:
  /// **'Monivo: add an expense. Unlocks first'**
  String get tileLockedSpoken;

  /// No description provided for @tileStale.
  ///
  /// In en, this message translates to:
  /// **'Tap to update'**
  String get tileStale;

  /// No description provided for @tileError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load'**
  String get tileError;

  /// No description provided for @tileTapToOpen.
  ///
  /// In en, this message translates to:
  /// **'Tap to open'**
  String get tileTapToOpen;

  /// No description provided for @tileErrorSpoken.
  ///
  /// In en, this message translates to:
  /// **'Monivo: Couldn’t load. Opens Monivo'**
  String get tileErrorSpoken;

  /// No description provided for @tileNoBudget.
  ///
  /// In en, this message translates to:
  /// **'No budget'**
  String get tileNoBudget;

  /// No description provided for @tileTapToSetUp.
  ///
  /// In en, this message translates to:
  /// **'Tap to set up'**
  String get tileTapToSetUp;

  /// No description provided for @tileNoBudgetSpoken.
  ///
  /// In en, this message translates to:
  /// **'Monivo: no budget running. Opens Monivo to set one up'**
  String get tileNoBudgetSpoken;

  /// No description provided for @tileStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts {date}'**
  String tileStarts(String date);

  /// No description provided for @tileStartsShort.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get tileStartsShort;

  /// No description provided for @tileStartsSpoken.
  ///
  /// In en, this message translates to:
  /// **'Monivo: {name} starts {date}. Opens Monivo'**
  String tileStartsSpoken(String name, String date);

  /// No description provided for @tileEnded.
  ///
  /// In en, this message translates to:
  /// **'Budget ended'**
  String get tileEnded;

  /// No description provided for @tileEndedShort.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get tileEndedShort;

  /// No description provided for @tileTapToStart.
  ///
  /// In en, this message translates to:
  /// **'Tap to start'**
  String get tileTapToStart;

  /// No description provided for @tileEndedSpoken.
  ///
  /// In en, this message translates to:
  /// **'Monivo: {name} ended. Opens Monivo'**
  String tileEndedSpoken(String name);

  /// No description provided for @tileLockedOpenSpoken.
  ///
  /// In en, this message translates to:
  /// **'Monivo: add an expense'**
  String get tileLockedOpenSpoken;

  /// No description provided for @tileStaleSpoken.
  ///
  /// In en, this message translates to:
  /// **'Monivo: add an expense. Today’s figure shows after the app updates'**
  String get tileStaleSpoken;

  /// No description provided for @shortcutAdd.
  ///
  /// In en, this message translates to:
  /// **'Add {title} {amount}'**
  String shortcutAdd(String title, String amount);

  /// No description provided for @shortcutNewExpense.
  ///
  /// In en, this message translates to:
  /// **'New expense'**
  String get shortcutNewExpense;

  /// No description provided for @shortcutPinnedGone.
  ///
  /// In en, this message translates to:
  /// **'Not in Monivo any more'**
  String get shortcutPinnedGone;

  /// No description provided for @shortcutLockedPinMessage.
  ///
  /// In en, this message translates to:
  /// **'App lock is on. Open Monivo to add.'**
  String get shortcutLockedPinMessage;

  /// No description provided for @shortcutNotAdded.
  ///
  /// In en, this message translates to:
  /// **'{title} wasn’t added.'**
  String shortcutNotAdded(String title);

  /// No description provided for @shortcutNotRunning.
  ///
  /// In en, this message translates to:
  /// **'Its budget isn’t running today.'**
  String get shortcutNotRunning;

  /// No description provided for @notifyTypedHint.
  ///
  /// In en, this message translates to:
  /// **'Amount, then what'**
  String get notifyTypedHint;

  /// No description provided for @notifyNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get notifyNew;

  /// No description provided for @notifyConvert.
  ///
  /// In en, this message translates to:
  /// **'Convert'**
  String get notifyConvert;

  /// No description provided for @notifyCheck.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get notifyCheck;

  /// No description provided for @notifyOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get notifyOther;

  /// No description provided for @notifyPressToUndo.
  ///
  /// In en, this message translates to:
  /// **'Press and hold to undo.'**
  String get notifyPressToUndo;

  /// No description provided for @notifyStatusNothing.
  ///
  /// In en, this message translates to:
  /// **'{budget} · nothing spent yet.'**
  String notifyStatusNothing(String budget);

  /// No description provided for @notifyStatusSpent.
  ///
  /// In en, this message translates to:
  /// **'{budget} · {spent} spent of {amount}.'**
  String notifyStatusSpent(String budget, String spent, String amount);

  /// No description provided for @notifyTitleSeveral.
  ///
  /// In en, this message translates to:
  /// **'{budget}: {rest}'**
  String notifyTitleSeveral(String budget, String rest);

  /// No description provided for @notifyAdded.
  ///
  /// In en, this message translates to:
  /// **'{item} added.'**
  String notifyAdded(String item);

  /// No description provided for @notifyAddedOnTab.
  ///
  /// In en, this message translates to:
  /// **'{item} added, on {tab} tab.'**
  String notifyAddedOnTab(String item, String tab);

  /// No description provided for @notifyAddedIn.
  ///
  /// In en, this message translates to:
  /// **'{item} added, in {category}.'**
  String notifyAddedIn(String item, String category);

  /// No description provided for @notifyAddedTo.
  ///
  /// In en, this message translates to:
  /// **'{item} added to {budget}.'**
  String notifyAddedTo(String item, String budget);

  /// No description provided for @notifyAddedToOnTab.
  ///
  /// In en, this message translates to:
  /// **'{item} added to {budget}, on {tab} tab.'**
  String notifyAddedToOnTab(String item, String budget, String tab);

  /// No description provided for @notifyAddedToIn.
  ///
  /// In en, this message translates to:
  /// **'{item} added to {budget}, in {category}.'**
  String notifyAddedToIn(String item, String budget, String category);

  /// No description provided for @notifyTomorrowAbout.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow about {amount}.'**
  String notifyTomorrowAbout(String amount);

  /// No description provided for @notifyAskCategory.
  ///
  /// In en, this message translates to:
  /// **'{item} isn’t saved yet: which category?'**
  String notifyAskCategory(String item);

  /// No description provided for @notifyNoAmount.
  ///
  /// In en, this message translates to:
  /// **'Nothing added: “{typed}” has no amount. Reply like “120 lunch”.'**
  String notifyNoAmount(String typed);

  /// No description provided for @notifyOtherCurrency.
  ///
  /// In en, this message translates to:
  /// **'Nothing added: {budget} is in {currency} and “{typed}” is {typedCurrency}. Reply in {sign}, or convert it in Monivo.'**
  String notifyOtherCurrency(
    String budget,
    String currency,
    String typed,
    String typedCurrency,
    String sign,
  );

  /// No description provided for @notifyTwoNumbers.
  ///
  /// In en, this message translates to:
  /// **'Nothing added: “{typed}” has two numbers. Check it in Quick add.'**
  String notifyTwoNumbers(String typed);

  /// No description provided for @notifyNoDecimals.
  ///
  /// In en, this message translates to:
  /// **'Nothing added: amounts in {currency} have no decimals.'**
  String notifyNoDecimals(String currency);

  /// No description provided for @notifyTooPrecise.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Nothing added: amounts in {currency} have at most {count} decimals.}}'**
  String notifyTooPrecise(String currency, int count);

  /// No description provided for @notifyCurrencyInr.
  ///
  /// In en, this message translates to:
  /// **'rupees'**
  String get notifyCurrencyInr;

  /// No description provided for @notifyCurrencyUsd.
  ///
  /// In en, this message translates to:
  /// **'dollars'**
  String get notifyCurrencyUsd;

  /// No description provided for @notifyCurrencyEur.
  ///
  /// In en, this message translates to:
  /// **'euros'**
  String get notifyCurrencyEur;

  /// No description provided for @notifyCurrencyGbp.
  ///
  /// In en, this message translates to:
  /// **'pounds'**
  String get notifyCurrencyGbp;

  /// No description provided for @notifyCurrencyJpy.
  ///
  /// In en, this message translates to:
  /// **'yen'**
  String get notifyCurrencyJpy;

  /// No description provided for @notifyCurrencyAed.
  ///
  /// In en, this message translates to:
  /// **'dirhams'**
  String get notifyCurrencyAed;

  /// No description provided for @notifyCurrencyOmr.
  ///
  /// In en, this message translates to:
  /// **'rials'**
  String get notifyCurrencyOmr;

  /// No description provided for @notifyCurrencyAud.
  ///
  /// In en, this message translates to:
  /// **'Australian dollars'**
  String get notifyCurrencyAud;

  /// No description provided for @notifyCurrencyCad.
  ///
  /// In en, this message translates to:
  /// **'Canadian dollars'**
  String get notifyCurrencyCad;

  /// No description provided for @notifyCurrencySgd.
  ///
  /// In en, this message translates to:
  /// **'Singapore dollars'**
  String get notifyCurrencySgd;

  /// No description provided for @notifyTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today’s Safe Spending'**
  String get notifyTodayTitle;

  /// No description provided for @notifyNoBudgetBody.
  ///
  /// In en, this message translates to:
  /// **'No budget is running today. Open the app to check your budgets.'**
  String get notifyNoBudgetBody;

  /// No description provided for @notifyNotStarted.
  ///
  /// In en, this message translates to:
  /// **'No budget is running today. {name} starts on {date}; a tap shows it.'**
  String notifyNotStarted(String name, String date);

  /// No description provided for @notifyEndedTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} ended'**
  String notifyEndedTitle(String name);

  /// No description provided for @notifyEndedBody.
  ///
  /// In en, this message translates to:
  /// **'{next} is ready to start. Tap to open Today and start it.'**
  String notifyEndedBody(String next);

  /// No description provided for @notifyUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Open Monivo to see today’s safe spending.'**
  String get notifyUnavailableBody;

  /// No description provided for @notifyChannelName.
  ///
  /// In en, this message translates to:
  /// **'Budget Reminders'**
  String get notifyChannelName;

  /// No description provided for @notifyChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Daily Today\'s Safe Spending reminder and evening summary'**
  String get notifyChannelDescription;

  /// No description provided for @notifyEveningTitle.
  ///
  /// In en, this message translates to:
  /// **'Evening summary'**
  String get notifyEveningTitle;

  /// No description provided for @notifyEveningUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Open Monivo to review today.'**
  String get notifyEveningUnavailable;

  /// No description provided for @notifyBillsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Bills unavailable: amount may be high.'**
  String get notifyBillsUnavailable;

  /// No description provided for @notifyNoBudgetToday.
  ///
  /// In en, this message translates to:
  /// **'No budget is running today.'**
  String get notifyNoBudgetToday;

  /// No description provided for @notifyEveningSpent.
  ///
  /// In en, this message translates to:
  /// **'{budget}: spent {spent} of {amount}.'**
  String notifyEveningSpent(String budget, String spent, String amount);

  /// No description provided for @notifyEveningNothing.
  ///
  /// In en, this message translates to:
  /// **'{budget}: nothing spent today.'**
  String notifyEveningNothing(String budget);

  /// No description provided for @notifyEndsAtMidnight.
  ///
  /// In en, this message translates to:
  /// **'{budget} ends at midnight.'**
  String notifyEndsAtMidnight(String budget);

  /// One budget’s line in a notification listing several.
  ///
  /// In en, this message translates to:
  /// **'{budget}: {value}'**
  String notifyBudgetLine(String budget, String value);

  /// No description provided for @notifyBudgetLineMayBeHigh.
  ///
  /// In en, this message translates to:
  /// **'{budget}: {value} (may be high)'**
  String notifyBudgetLineMayBeHigh(String budget, String value);

  /// No description provided for @notifyMorningSame.
  ///
  /// In en, this message translates to:
  /// **'{budget} · same as yesterday.'**
  String notifyMorningSame(String budget);

  /// No description provided for @notifyMorningDown.
  ///
  /// In en, this message translates to:
  /// **'{budget} · down from {amount} yesterday.'**
  String notifyMorningDown(String budget, String amount);

  /// No description provided for @notifyMorningUp.
  ///
  /// In en, this message translates to:
  /// **'{budget} · up from {amount} yesterday.'**
  String notifyMorningUp(String budget, String amount);

  /// No description provided for @notifyPerBudget.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Safe Spending per budget'**
  String get notifyPerBudget;

  /// Joins budget names: "November and Personal". Keep the spaces.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get notifyAnd;

  /// No description provided for @notifyEndedSeveral.
  ///
  /// In en, this message translates to:
  /// **'{names} ended'**
  String notifyEndedSeveral(String names);

  /// No description provided for @notifyEndedSavingsMet.
  ///
  /// In en, this message translates to:
  /// **'{name} ended: savings goal met'**
  String notifyEndedSavingsMet(String name);

  /// No description provided for @notifyEndedSavingsShort.
  ///
  /// In en, this message translates to:
  /// **'{name} ended: savings goal {amount} short'**
  String notifyEndedSavingsShort(String name, String amount);

  /// No description provided for @notifyEndedUnder.
  ///
  /// In en, this message translates to:
  /// **'{name} ended {amount} under'**
  String notifyEndedUnder(String name, String amount);

  /// No description provided for @notifyEndedOver.
  ///
  /// In en, this message translates to:
  /// **'{name} ended {amount} over'**
  String notifyEndedOver(String name, String amount);

  /// No description provided for @notifyReadyToStart.
  ///
  /// In en, this message translates to:
  /// **'{next} is ready to start.'**
  String notifyReadyToStart(String next);

  /// No description provided for @notifyOneTapOnToday.
  ///
  /// In en, this message translates to:
  /// **'One tap on Today.'**
  String get notifyOneTapOnToday;

  /// No description provided for @notifyMorningTitle.
  ///
  /// In en, this message translates to:
  /// **'Today you can spend {amount}'**
  String notifyMorningTitle(String amount);

  /// No description provided for @notifyOverBudget.
  ///
  /// In en, this message translates to:
  /// **'{budget}: you\'ve spent {amount} more than this budget\'s amount. Nothing is free to spend today.'**
  String notifyOverBudget(String budget, String amount);

  /// No description provided for @notifyOvercommitted.
  ///
  /// In en, this message translates to:
  /// **'{budget}: bills and money set aside are {amount} more than what\'s left. Nothing is free to spend today.'**
  String notifyOvercommitted(String budget, String amount);

  /// No description provided for @notifyNothingFreeAfter.
  ///
  /// In en, this message translates to:
  /// **'{budget}: nothing is free to spend today after bills and money set aside.'**
  String notifyNothingFreeAfter(String budget);

  /// No description provided for @notifyNothingFree.
  ///
  /// In en, this message translates to:
  /// **'{budget}: nothing is free to spend today.'**
  String notifyNothingFree(String budget);

  /// No description provided for @notifyOverBudgetShort.
  ///
  /// In en, this message translates to:
  /// **'{amount} over budget'**
  String notifyOverBudgetShort(String amount);

  /// No description provided for @notifyShortBy.
  ///
  /// In en, this message translates to:
  /// **'{amount} short'**
  String notifyShortBy(String amount);

  /// No description provided for @notifyNothingFreeShort.
  ///
  /// In en, this message translates to:
  /// **'nothing free to spend'**
  String get notifyNothingFreeShort;

  /// No description provided for @widgetMayBeHigh.
  ///
  /// In en, this message translates to:
  /// **'Amount may be high'**
  String get widgetMayBeHigh;

  /// No description provided for @widgetBillsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Bills unavailable, so today\'s amount may be high.'**
  String get widgetBillsUnavailable;

  /// What a screen reader says for the widget: the figure, the budget left, the days left.
  ///
  /// In en, this message translates to:
  /// **'{hero} {left}, {days}.'**
  String widgetSummary(String hero, String left, String days);

  /// No description provided for @widgetSafeToday.
  ///
  /// In en, this message translates to:
  /// **'Safe today'**
  String get widgetSafeToday;

  /// No description provided for @widgetSpentToday.
  ///
  /// In en, this message translates to:
  /// **'Spent today'**
  String get widgetSpentToday;

  /// No description provided for @widgetOverToday.
  ///
  /// In en, this message translates to:
  /// **'Over today'**
  String get widgetOverToday;

  /// No description provided for @widgetLeftToday.
  ///
  /// In en, this message translates to:
  /// **'Left today'**
  String get widgetLeftToday;

  /// No description provided for @widgetNoBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'No budget running'**
  String get widgetNoBudgetTitle;

  /// No description provided for @widgetNoBudgetBody.
  ///
  /// In en, this message translates to:
  /// **'Open Monivo to start or choose a budget.'**
  String get widgetNoBudgetBody;

  /// No description provided for @widgetStart.
  ///
  /// In en, this message translates to:
  /// **'Start {name}'**
  String widgetStart(String name);

  /// No description provided for @widgetErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your budget'**
  String get widgetErrorTitle;

  /// No description provided for @widgetErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Open Monivo and try again.'**
  String get widgetErrorBody;

  /// No description provided for @widgetErrorShort.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load'**
  String get widgetErrorShort;

  /// No description provided for @reportBudgetLine.
  ///
  /// In en, this message translates to:
  /// **'{name} budget'**
  String reportBudgetLine(String name);

  /// No description provided for @reportSwitchBudget.
  ///
  /// In en, this message translates to:
  /// **'Switch budget'**
  String get reportSwitchBudget;

  /// No description provided for @reportMakeActive.
  ///
  /// In en, this message translates to:
  /// **'Make {name} active'**
  String reportMakeActive(String name);

  /// No description provided for @reportNowActive.
  ///
  /// In en, this message translates to:
  /// **'{name} is now your active budget. Today follows it.'**
  String reportNowActive(String name);

  /// No description provided for @reportBudgetPeriods.
  ///
  /// In en, this message translates to:
  /// **'Budget period'**
  String get reportBudgetPeriods;

  /// No description provided for @reportEndedOn.
  ///
  /// In en, this message translates to:
  /// **'Ended {date}'**
  String reportEndedOn(String date);

  /// No description provided for @reportStartsOnDate.
  ///
  /// In en, this message translates to:
  /// **'Starts {date}'**
  String reportStartsOnDate(String date);

  /// No description provided for @reportDayOf.
  ///
  /// In en, this message translates to:
  /// **'Day {day} of {total}'**
  String reportDayOf(String day, String total);

  /// No description provided for @reportOtherDates.
  ///
  /// In en, this message translates to:
  /// **'Other dates'**
  String get reportOtherDates;

  /// No description provided for @reportOtherDatesShowing.
  ///
  /// In en, this message translates to:
  /// **'Other dates: {what}'**
  String reportOtherDatesShowing(String what);

  /// No description provided for @reportOtherDatesIntro.
  ///
  /// In en, this message translates to:
  /// **'Reports follow your budgets. Pick any other stretch of days here.'**
  String get reportOtherDatesIntro;

  /// No description provided for @reportThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get reportThisWeek;

  /// No description provided for @reportLast30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get reportLast30Days;

  /// No description provided for @reportThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get reportThisMonth;

  /// No description provided for @reportEarlierBudgets.
  ///
  /// In en, this message translates to:
  /// **'Earlier budgets'**
  String get reportEarlierBudgets;

  /// No description provided for @reportEarlierBudgetsSub.
  ///
  /// In en, this message translates to:
  /// **'{name} and before, one at a time'**
  String reportEarlierBudgetsSub(String name);

  /// No description provided for @reportCustomDates.
  ///
  /// In en, this message translates to:
  /// **'Custom dates…'**
  String get reportCustomDates;

  /// No description provided for @reportCustomDatesSub.
  ///
  /// In en, this message translates to:
  /// **'Any start and end'**
  String get reportCustomDatesSub;

  /// No description provided for @reportCustomShort.
  ///
  /// In en, this message translates to:
  /// **'Custom dates'**
  String get reportCustomShort;

  /// No description provided for @reportStretchSpent.
  ///
  /// In en, this message translates to:
  /// **'{dates} · {spent} spent'**
  String reportStretchSpent(String dates, String spent);

  /// The big line of an ended budget; {amount} is drawn large.
  ///
  /// In en, this message translates to:
  /// **'{name} closed {amount} under'**
  String reportClosedUnder(String name, String amount);

  /// The big line of an ended budget; {amount} is drawn large.
  ///
  /// In en, this message translates to:
  /// **'{name} closed {amount} over'**
  String reportClosedOver(String name, String amount);

  /// No description provided for @reportSpentAmount.
  ///
  /// In en, this message translates to:
  /// **'Spent {amount}'**
  String reportSpentAmount(String amount);

  /// No description provided for @reportResultUnder.
  ///
  /// In en, this message translates to:
  /// **'{amount} under'**
  String reportResultUnder(String amount);

  /// No description provided for @reportResultOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} over'**
  String reportResultOver(String amount);

  /// No description provided for @reportResultLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String reportResultLeft(String amount);

  /// No description provided for @reportSpentOf.
  ///
  /// In en, this message translates to:
  /// **'Spent of {budget}'**
  String reportSpentOf(String budget);

  /// No description provided for @reportDays.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get reportDays;

  /// Counts of days under and over.
  ///
  /// In en, this message translates to:
  /// **'{under} under, {over} over'**
  String reportDaysSplit(String under, String over);

  /// No description provided for @reportAverageWithoutBills.
  ///
  /// In en, this message translates to:
  /// **'bills set aside ({bills}) not counted'**
  String reportAverageWithoutBills(String bills);

  /// No description provided for @reportDaysItWentOver.
  ///
  /// In en, this message translates to:
  /// **'The days it went over'**
  String get reportDaysItWentOver;

  /// No description provided for @reportNoDayOver.
  ///
  /// In en, this message translates to:
  /// **'No day went over'**
  String get reportNoDayOver;

  /// No description provided for @reportEveryDayWithin.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Every one of the {count} days stayed within its Safe Spending.}}'**
  String reportEveryDayWithin(int count);

  /// No description provided for @reportDaysOverIntro.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{over} of {total} day went over.} other{{over} of {total} days went over.}}'**
  String reportDaysOverIntro(int total, String over);

  /// More days went over than the three listed (the three by the most).
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{over} of {total} day went over; these three by the most.} other{{over} of {total} days went over; these three by the most.}}'**
  String reportDaysOverIntroTop(int total, String over);

  /// No description provided for @reportSeeAllDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{See all {count} days}}'**
  String reportSeeAllDays(int count);

  /// No description provided for @reportShowAllDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Show all {count} days}}'**
  String reportShowAllDays(int count);

  /// No description provided for @reportIsRunning.
  ///
  /// In en, this message translates to:
  /// **'{name} is running'**
  String reportIsRunning(String name);

  /// No description provided for @reportHandOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} to {date}.'**
  String reportHandOver(String amount, String date);

  /// No description provided for @reportHandOverUnder.
  ///
  /// In en, this message translates to:
  /// **'{amount} to {date}. Today’s Safe Spending is {today}, worked out from {active} alone; {ended}’s {result} isn’t added.'**
  String reportHandOverUnder(
    String amount,
    String date,
    String today,
    String active,
    String ended,
    String result,
  );

  /// No description provided for @reportHandOverOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} to {date}. Today’s Safe Spending is {today}, worked out from {active} alone; {ended}’s {result} over isn’t taken off.'**
  String reportHandOverOver(
    String amount,
    String date,
    String today,
    String active,
    String ended,
    String result,
  );

  /// No description provided for @reportSee.
  ///
  /// In en, this message translates to:
  /// **'See {name}'**
  String reportSee(String name);

  /// No description provided for @reportStartsOn.
  ///
  /// In en, this message translates to:
  /// **'{name} starts {date}'**
  String reportStartsOn(String name, String date);

  /// No description provided for @reportNotStartedMessage.
  ///
  /// In en, this message translates to:
  /// **'{amount} to {date}, {daily} a day. Day by day and Where it went fill in from then.'**
  String reportNotStartedMessage(String amount, String date, String daily);

  /// No description provided for @reportHandOverToStartUnder.
  ///
  /// In en, this message translates to:
  /// **'{amount} to {date}, {daily} a day from then. {ended}’s {result} isn’t added.'**
  String reportHandOverToStartUnder(
    String amount,
    String date,
    String daily,
    String ended,
    String result,
  );

  /// No description provided for @reportHandOverToStartOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} to {date}, {daily} a day from then. {ended}’s {result} over isn’t taken off.'**
  String reportHandOverToStartOver(
    String amount,
    String date,
    String daily,
    String ended,
    String result,
  );

  /// The big line of a running budget; {amount} is drawn large.
  ///
  /// In en, this message translates to:
  /// **'{amount} spent of {budget} so far'**
  String reportSpentOfSoFar(String amount, String budget);

  /// Spoken: the budget track, then its pieces as a list.
  ///
  /// In en, this message translates to:
  /// **'Of {budget}: {parts}'**
  String reportTrackSpoken(String budget, String parts);

  /// No description provided for @reportOutcomeSpoken.
  ///
  /// In en, this message translates to:
  /// **'Of {budget}: spent {spent}, {left}'**
  String reportOutcomeSpoken(String budget, String spent, String left);

  /// No description provided for @reportOpenDayHint.
  ///
  /// In en, this message translates to:
  /// **'Opens the day’s expenses'**
  String get reportOpenDayHint;

  /// A table row’s day: "Wed 9".
  ///
  /// In en, this message translates to:
  /// **'{weekday} {day}'**
  String reportRowDay(String weekday, String day);

  /// No description provided for @reportAmountOf.
  ///
  /// In en, this message translates to:
  /// **'{spent} of {target}'**
  String reportAmountOf(String spent, String target);

  /// No description provided for @reportDaySub.
  ///
  /// In en, this message translates to:
  /// **'{spent} of {target} · {result}'**
  String reportDaySub(String spent, String target, String result);

  /// No description provided for @reportNothingThatDay.
  ///
  /// In en, this message translates to:
  /// **'Nothing was recorded that day.'**
  String get reportNothingThatDay;

  /// {kind} is CSV or PDF.
  ///
  /// In en, this message translates to:
  /// **'Making the {kind}…'**
  String reportMaking(String kind);

  /// No description provided for @reportEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No expenses in {span}'**
  String reportEmptyTitle(String span);

  /// No description provided for @reportEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Day by day and Where it went fill in as you add expenses.'**
  String get reportEmptyMessage;

  /// No description provided for @reportAddExpense.
  ///
  /// In en, this message translates to:
  /// **'Add expense'**
  String get reportAddExpense;

  /// No description provided for @reportNoBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'No active budget'**
  String get reportNoBudgetTitle;

  /// No description provided for @reportNoBudgetMessage.
  ///
  /// In en, this message translates to:
  /// **'Reports follow your budgets. Choose or create one to see where its money went.'**
  String get reportNoBudgetMessage;

  /// No description provided for @reportChooseBudget.
  ///
  /// In en, this message translates to:
  /// **'Choose a budget'**
  String get reportChooseBudget;

  /// No description provided for @reportShowThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Show this month'**
  String get reportShowThisMonth;

  /// No description provided for @reportLoadFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Your expenses are still on this device. Try again in a moment.'**
  String get reportLoadFailedMessage;

  /// No description provided for @reportBudgetUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your budget. Try again.'**
  String get reportBudgetUnreadable;

  /// No description provided for @reportStaleBudget.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your budget'**
  String get reportStaleBudget;

  /// No description provided for @reportStaleReport.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the report'**
  String get reportStaleReport;

  /// No description provided for @reportStaleMessage.
  ///
  /// In en, this message translates to:
  /// **'This is the last report that loaded.'**
  String get reportStaleMessage;

  /// No description provided for @reportLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading reports'**
  String get reportLoading;

  /// No description provided for @reportBuildFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t build this report'**
  String get reportBuildFailed;

  /// No description provided for @reportExportShared.
  ///
  /// In en, this message translates to:
  /// **'{kind} report shared.'**
  String reportExportShared(String kind);

  /// No description provided for @reportExportSaved.
  ///
  /// In en, this message translates to:
  /// **'{kind} report saved.'**
  String reportExportSaved(String kind);

  /// No description provided for @reportExportHandedOff.
  ///
  /// In en, this message translates to:
  /// **'{kind} report sent to the share sheet.'**
  String reportExportHandedOff(String kind);

  /// No description provided for @reportExportCancelled.
  ///
  /// In en, this message translates to:
  /// **'{kind} report not shared.'**
  String reportExportCancelled(String kind);

  /// No description provided for @reportExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t export the {kind} report. Try again.'**
  String reportExportFailed(String kind);

  /// No description provided for @reportExport.
  ///
  /// In en, this message translates to:
  /// **'Export CSV or PDF'**
  String get reportExport;

  /// No description provided for @reportExportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get reportExportCsv;

  /// No description provided for @reportExportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get reportExportPdf;

  /// No description provided for @reportRecordedOver.
  ///
  /// In en, this message translates to:
  /// **'{what} recorded. Today is {over} over its amount, which stays {target}.'**
  String reportRecordedOver(String what, String over, String target);

  /// No description provided for @reportRecordedLeft.
  ///
  /// In en, this message translates to:
  /// **'{what} recorded. Today has {left} left of its amount, which stays {target}.'**
  String reportRecordedLeft(String what, String left, String target);

  /// {amount} is drawn large.
  ///
  /// In en, this message translates to:
  /// **'{amount} spent, {dates}'**
  String reportSpentIn(String amount, String dates);

  /// No description provided for @reportDailyAverage.
  ///
  /// In en, this message translates to:
  /// **'Daily average'**
  String get reportDailyAverage;

  /// No description provided for @reportAverageOverFinished.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Daily average {amount} over {count} finished day.} other{Daily average {amount} over {count} finished days.}}'**
  String reportAverageOverFinished(int count, String amount);

  /// No description provided for @reportAverageOverDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Daily average {amount} over {count} day.} other{Daily average {amount} over {count} days.}}'**
  String reportAverageOverDays(int count, String amount);

  /// No description provided for @reportAverageOverDaysToday.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Daily average {amount} over {count} day, today included.} other{Daily average {amount} over {count} days, today included.}}'**
  String reportAverageOverDaysToday(int count, String amount);

  /// No description provided for @reportExpensesIn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense in {budget}.} other{{count} expenses in {budget}.}}'**
  String reportExpensesIn(int count, String budget);

  /// No description provided for @reportExpensesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense.} other{{count} expenses.}}'**
  String reportExpensesCount(int count);

  /// No description provided for @reportSameAs.
  ///
  /// In en, this message translates to:
  /// **'The same as {previous}'**
  String reportSameAs(String previous);

  /// No description provided for @reportLessThan.
  ///
  /// In en, this message translates to:
  /// **'{amount} less than {previous}'**
  String reportLessThan(String amount, String previous);

  /// No description provided for @reportMoreThan.
  ///
  /// In en, this message translates to:
  /// **'{amount} more than {previous}'**
  String reportMoreThan(String amount, String previous);

  /// No description provided for @reportSameAsLine.
  ///
  /// In en, this message translates to:
  /// **'The same as {previous}.'**
  String reportSameAsLine(String previous);

  /// No description provided for @reportLessThanLine.
  ///
  /// In en, this message translates to:
  /// **'{amount} less than {previous}.'**
  String reportLessThanLine(String amount, String previous);

  /// No description provided for @reportMoreThanLine.
  ///
  /// In en, this message translates to:
  /// **'{amount} more than {previous}.'**
  String reportMoreThanLine(String amount, String previous);

  /// No description provided for @reportFellMost.
  ///
  /// In en, this message translates to:
  /// **'{name} fell the most, {amount} less.'**
  String reportFellMost(String name, String amount);

  /// No description provided for @reportRoseMost.
  ///
  /// In en, this message translates to:
  /// **'{name} rose the most, {amount} more.'**
  String reportRoseMost(String name, String amount);

  /// No description provided for @reportDayByDay.
  ///
  /// In en, this message translates to:
  /// **'Day by day'**
  String get reportDayByDay;

  /// No description provided for @reportLegendTarget.
  ///
  /// In en, this message translates to:
  /// **'That day’s Safe Spending'**
  String get reportLegendTarget;

  /// No description provided for @reportLegendUnder.
  ///
  /// In en, this message translates to:
  /// **'Under'**
  String get reportLegendUnder;

  /// No description provided for @reportLegendOver.
  ///
  /// In en, this message translates to:
  /// **'Over'**
  String get reportLegendOver;

  /// No description provided for @reportLegendToday.
  ///
  /// In en, this message translates to:
  /// **'Today, so far'**
  String get reportLegendToday;

  /// No description provided for @reportThatDaysAmount.
  ///
  /// In en, this message translates to:
  /// **'That day’s amount'**
  String get reportThatDaysAmount;

  /// No description provided for @reportTableKeyOver.
  ///
  /// In en, this message translates to:
  /// **'Past it: over'**
  String get reportTableKeyOver;

  /// No description provided for @reportTableLabel.
  ///
  /// In en, this message translates to:
  /// **'Day by day: spent, that day\'s amount and the result'**
  String get reportTableLabel;

  /// No description provided for @reportTableDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get reportTableDay;

  /// No description provided for @reportTableSpentOf.
  ///
  /// In en, this message translates to:
  /// **'Spent of that day’s amount'**
  String get reportTableSpentOf;

  /// No description provided for @reportTableResult.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get reportTableResult;

  /// The chart’s day axis: "Day of December".
  ///
  /// In en, this message translates to:
  /// **'Day of {month}'**
  String reportDayOfMonth(String month);

  /// Spoken: the chart. {middle} is one of reportChart….
  ///
  /// In en, this message translates to:
  /// **'Spent each day against that day\'s Safe Spending. {middle}. The table below lists every value.'**
  String reportChartLabel(String middle);

  /// No description provided for @reportChartLabelPlain.
  ///
  /// In en, this message translates to:
  /// **'Spent each day against that day\'s Safe Spending. The table below lists every value.'**
  String get reportChartLabelPlain;

  /// Spoken: the chart when no table lists its days. {middle} is one of reportChart….
  ///
  /// In en, this message translates to:
  /// **'Spent each day against that day\'s Safe Spending. {middle}.'**
  String reportChartLabelShort(String middle);

  /// Spoken after the chart’s label: the budget it is set beside.
  ///
  /// In en, this message translates to:
  /// **'{name} is the grey line behind it.'**
  String reportChartBehind(String name);

  /// The grey line’s name when its budget is still running: "December so far".
  ///
  /// In en, this message translates to:
  /// **'{name} so far'**
  String reportSoFar(String name);

  /// No description provided for @reportDayOfBudget.
  ///
  /// In en, this message translates to:
  /// **'Day of the budget'**
  String get reportDayOfBudget;

  /// No description provided for @reportChartOverUnder.
  ///
  /// In en, this message translates to:
  /// **'Over on {days}, under on the other finished days'**
  String reportChartOverUnder(String days);

  /// No description provided for @reportChartOver.
  ///
  /// In en, this message translates to:
  /// **'Over on {days}'**
  String reportChartOver(String days);

  /// No description provided for @reportChartUnderAll.
  ///
  /// In en, this message translates to:
  /// **'Under on every finished day'**
  String get reportChartUnderAll;

  /// No description provided for @reportChartToday.
  ///
  /// In en, this message translates to:
  /// **'Today in progress'**
  String get reportChartToday;

  /// No description provided for @reportChartWithToday.
  ///
  /// In en, this message translates to:
  /// **'{clause}; today in progress'**
  String reportChartWithToday(String clause);

  /// The last two items of a list: "1, 3 and 5".
  ///
  /// In en, this message translates to:
  /// **'{list} and {last}'**
  String reportListAnd(String list, String last);

  /// Days of one month: "1 and 3 December".
  ///
  /// In en, this message translates to:
  /// **'{days} {month}'**
  String reportDaysInMonth(String days, String month);

  /// {amount} is drawn large.
  ///
  /// In en, this message translates to:
  /// **'About {amount} free on {date}'**
  String reportAboutFree(String amount, String date);

  /// {amount} is drawn large.
  ///
  /// In en, this message translates to:
  /// **'About {amount} short on {date}'**
  String reportAboutShort(String amount, String date);

  /// No description provided for @reportForecastNote.
  ///
  /// In en, this message translates to:
  /// **'if you keep your average of {average} a day.'**
  String reportForecastNote(String average);

  /// No description provided for @reportWhereItWent.
  ///
  /// In en, this message translates to:
  /// **'Where it went'**
  String get reportWhereItWent;

  /// No description provided for @reportShowTop.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Show the top {count}}}'**
  String reportShowTop(int count);

  /// No description provided for @reportShowAllCategories.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{Show all {count} categories}}'**
  String reportShowAllCategories(int count);

  /// No description provided for @reportShowsTheseExpenses.
  ///
  /// In en, this message translates to:
  /// **'Shows these expenses'**
  String get reportShowsTheseExpenses;

  /// No description provided for @reportRankSemantics.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{rank}, {name}, {amount}, {percent}% of spending, {count} expense} other{{rank}, {name}, {amount}, {percent}% of spending, {count} expenses}}'**
  String reportRankSemantics(
    int count,
    String rank,
    String name,
    String amount,
    String percent,
  );

  /// No description provided for @reportRankSemanticsChange.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{rank}, {name}, {amount}, {percent}% of spending, {count} expense, {change}} other{{rank}, {name}, {amount}, {percent}% of spending, {count} expenses, {change}}}'**
  String reportRankSemanticsChange(
    int count,
    String rank,
    String name,
    String amount,
    String percent,
    String change,
  );

  /// No description provided for @reportCategorySheetSub.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{amount} · {count} expense} other{{amount} · {count} expenses}}'**
  String reportCategorySheetSub(int count, String amount);

  /// No description provided for @reportNoSpendingYet.
  ///
  /// In en, this message translates to:
  /// **'No spending in this period yet'**
  String get reportNoSpendingYet;

  /// No description provided for @reportHighest.
  ///
  /// In en, this message translates to:
  /// **'Highest {date} · {amount}'**
  String reportHighest(String date, String amount);

  /// No description provided for @reportDailySpendingLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Daily spending over {count} day, average {average} a day} other{Daily spending over {count} days, average {average} a day}}'**
  String reportDailySpendingLabel(int count, String average);

  /// No description provided for @reportDailySpendingLabelHighest.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Daily spending over {count} day, average {average} a day, highest {date}, {amount}} other{Daily spending over {count} days, average {average} a day, highest {date}, {amount}}}'**
  String reportDailySpendingLabelHighest(
    int count,
    String average,
    String date,
    String amount,
  );

  /// No description provided for @reportNoDayChosen.
  ///
  /// In en, this message translates to:
  /// **'No day chosen'**
  String get reportNoDayChosen;

  /// No description provided for @reportAverageLabel.
  ///
  /// In en, this message translates to:
  /// **'Average {amount}'**
  String reportAverageLabel(String amount);

  /// No description provided for @reportAverageADay.
  ///
  /// In en, this message translates to:
  /// **'Average {amount} a day'**
  String reportAverageADay(String amount);

  /// A key entry under the budget track: its name, then its amount.
  ///
  /// In en, this message translates to:
  /// **'{label} {value}'**
  String reportKeyEntry(String label, String value);

  /// No description provided for @settingsDataExpenses.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense} other{{count} expenses}}'**
  String settingsDataExpenses(int count);

  /// No description provided for @settingsDataBills.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} bill} other{{count} bills}}'**
  String settingsDataBills(int count);

  /// No description provided for @settingsDataBudgets.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} budget} other{{count} budgets}}'**
  String settingsDataBudgets(int count);

  /// No description provided for @settingsDataPayLaterTabs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} Pay later tab} other{{count} Pay later tabs}}'**
  String settingsDataPayLaterTabs(int count);

  /// No description provided for @settingsDataTabs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} tab} other{{count} tabs}}'**
  String settingsDataTabs(int count);

  /// No description provided for @settingsDataCategories.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} category} other{{count} categories}}'**
  String settingsDataCategories(int count);

  /// No description provided for @settingsDataRowCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} row} other{{count} rows}}'**
  String settingsDataRowCount(int count);

  /// The last item of a list said in a sentence: "Rent, Gym and Tea". rest is already joined with commonListSeparator.
  ///
  /// In en, this message translates to:
  /// **'{rest} and {last}'**
  String settingsDataAnd(String rest, String last);

  /// Two days: "Fri 4 and Sat 5 Dec".
  ///
  /// In en, this message translates to:
  /// **'{start} and {end}'**
  String settingsDataDaysTwo(String start, String end);

  /// Several days: "Wed 2 to Tue 8 Dec".
  ///
  /// In en, this message translates to:
  /// **'{start} to {end}'**
  String settingsDataDaysRange(String start, String end);

  /// A spreadsheet row number.
  ///
  /// In en, this message translates to:
  /// **'row {number}'**
  String settingsDataRow(String number);

  /// "rows 4 and 9".
  ///
  /// In en, this message translates to:
  /// **'rows {list}'**
  String settingsDataRows(String list);

  /// "rows 4, 7, 9, 11, 12 and 3 more".
  ///
  /// In en, this message translates to:
  /// **'rows {list} and {count} more'**
  String settingsDataRowsMore(String list, int count);

  /// No description provided for @settingsKindBudgets.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get settingsKindBudgets;

  /// No description provided for @settingsKindExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get settingsKindExpenses;

  /// No description provided for @settingsKindPayLaterTabs.
  ///
  /// In en, this message translates to:
  /// **'Pay later tabs'**
  String get settingsKindPayLaterTabs;

  /// No description provided for @restoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get restoreTitle;

  /// No description provided for @restoreBackUpFirst.
  ///
  /// In en, this message translates to:
  /// **'Back up this phone first'**
  String get restoreBackUpFirst;

  /// No description provided for @restoreWithoutBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore without a backup'**
  String get restoreWithoutBackup;

  /// No description provided for @restoreReplaces.
  ///
  /// In en, this message translates to:
  /// **'It replaces everything, settings too, except App lock.'**
  String get restoreReplaces;

  /// No description provided for @restoreNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup not saved. Your data on this phone hasn’t changed.'**
  String get restoreNotSaved;

  /// No description provided for @restoreRestoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring…'**
  String get restoreRestoring;

  /// No description provided for @restoreReplacingHead.
  ///
  /// In en, this message translates to:
  /// **'Replacing…'**
  String get restoreReplacingHead;

  /// No description provided for @restoreKeepOpen.
  ///
  /// In en, this message translates to:
  /// **'Keep Monivo open.'**
  String get restoreKeepOpen;

  /// No description provided for @restoreStepSpoken.
  ///
  /// In en, this message translates to:
  /// **'{stage}. Keep Monivo open.'**
  String restoreStepSpoken(String stage);

  /// No description provided for @restoreRestoredTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get restoreRestoredTitle;

  /// No description provided for @restoreFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t restore this backup'**
  String get restoreFailedTitle;

  /// No description provided for @restoreAppLockKept.
  ///
  /// In en, this message translates to:
  /// **'App lock stayed as it was.'**
  String get restoreAppLockKept;

  /// No description provided for @restoreNothingChanged.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this phone changed.'**
  String get restoreNothingChanged;

  /// No description provided for @restoreStillHas.
  ///
  /// In en, this message translates to:
  /// **'It still has {holds}.'**
  String restoreStillHas(String holds);

  /// No description provided for @restoreOpenToday.
  ///
  /// In en, this message translates to:
  /// **'Open Today'**
  String get restoreOpenToday;

  /// No description provided for @restoreChooseAgain.
  ///
  /// In en, this message translates to:
  /// **'Choose the file again'**
  String get restoreChooseAgain;

  /// No description provided for @restoreRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreRestore;

  /// No description provided for @restoreStageReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the backup'**
  String get restoreStageReading;

  /// No description provided for @restoreStageReplacing.
  ///
  /// In en, this message translates to:
  /// **'Replacing your data'**
  String get restoreStageReplacing;

  /// No description provided for @restoreStageFigures.
  ///
  /// In en, this message translates to:
  /// **'Working out today’s figures'**
  String get restoreStageFigures;

  /// What a restore would lose: "181 expenses, 1 bill and 3 budgets."
  ///
  /// In en, this message translates to:
  /// **'{list}.'**
  String restoreLostList(String list);

  /// No description provided for @restoreCouldntWrite.
  ///
  /// In en, this message translates to:
  /// **'This phone couldn’t write the backup’s data.'**
  String get restoreCouldntWrite;

  /// No description provided for @restoreCouldntRead.
  ///
  /// In en, this message translates to:
  /// **'The file couldn’t be read. It may have moved, or not finished downloading.'**
  String get restoreCouldntRead;

  /// Must equal the last sentence of backupIsExport in every language.
  ///
  /// In en, this message translates to:
  /// **'Nothing was changed.'**
  String get restoreNothingWasChanged;

  /// No description provided for @restoreBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t create the backup. Try again.'**
  String get restoreBackupFailed;

  /// No description provided for @restoreNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get restoreNone;

  /// No description provided for @restoreDateTime.
  ///
  /// In en, this message translates to:
  /// **'{date}, {time}'**
  String restoreDateTime(String date, String time);

  /// No description provided for @restoreFrom.
  ///
  /// In en, this message translates to:
  /// **'From {from}.'**
  String restoreFrom(String from);

  /// No description provided for @restoreNowHolds.
  ///
  /// In en, this message translates to:
  /// **'This phone now holds the backup.'**
  String get restoreNowHolds;

  /// No description provided for @restoreNowMatches.
  ///
  /// In en, this message translates to:
  /// **'This phone now matches the backup.'**
  String get restoreNowMatches;

  /// No description provided for @restoreNowHoldsFrom.
  ///
  /// In en, this message translates to:
  /// **'This phone now holds the backup from {from}.'**
  String restoreNowHoldsFrom(String from);

  /// No description provided for @restoreNowMatchesFrom.
  ///
  /// In en, this message translates to:
  /// **'This phone now matches the backup from {from}.'**
  String restoreNowMatchesFrom(String from);

  /// No description provided for @restoreHeadBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get restoreHeadBefore;

  /// No description provided for @restoreHeadPhone.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get restoreHeadPhone;

  /// No description provided for @restoreHeadBackup.
  ///
  /// In en, this message translates to:
  /// **'In the backup'**
  String get restoreHeadBackup;

  /// No description provided for @restoreNewestExpense.
  ///
  /// In en, this message translates to:
  /// **'Newest expense'**
  String get restoreNewestExpense;

  /// No description provided for @restoreRowSpoken.
  ///
  /// In en, this message translates to:
  /// **'{label}: {shown} on this phone, {backup} in the backup'**
  String restoreRowSpoken(String label, String shown, String backup);

  /// No description provided for @restoreRowSpokenSame.
  ///
  /// In en, this message translates to:
  /// **'{label}: {shown} on this phone, was {before}. Same as the backup'**
  String restoreRowSpokenSame(String label, String shown, String before);

  /// No description provided for @restoreRowSpokenTurned.
  ///
  /// In en, this message translates to:
  /// **'{label}: {shown} on this phone, was {before}. {backup} in the backup'**
  String restoreRowSpokenTurned(
    String label,
    String shown,
    String before,
    String backup,
  );

  /// No description provided for @restoreOnlyHereLost.
  ///
  /// In en, this message translates to:
  /// **'What is only on this phone would be lost'**
  String get restoreOnlyHereLost;

  /// No description provided for @restoreAddedAfterLost.
  ///
  /// In en, this message translates to:
  /// **'Everything added after {day} would be lost'**
  String restoreAddedAfterLost(String day);

  /// No description provided for @restoreBackupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved.'**
  String get restoreBackupSaved;

  /// No description provided for @restoreBackupHandedOff.
  ///
  /// In en, this message translates to:
  /// **'Backup sent to the share sheet.'**
  String get restoreBackupHandedOff;

  /// No description provided for @restoreBackupShared.
  ///
  /// In en, this message translates to:
  /// **'Backup shared.'**
  String get restoreBackupShared;

  /// No description provided for @restoreBackupSavedMessage.
  ///
  /// In en, this message translates to:
  /// **'Restore can open it from where you saved it.'**
  String get restoreBackupSavedMessage;

  /// No description provided for @restoreBackupHandedOffMessage.
  ///
  /// In en, this message translates to:
  /// **'Check it arrived where you sent it.'**
  String get restoreBackupHandedOffMessage;

  /// No description provided for @restoreBackupSharedMessage.
  ///
  /// In en, this message translates to:
  /// **'Today’s data can come back from that file.'**
  String get restoreBackupSharedMessage;

  /// No description provided for @restoreProgress.
  ///
  /// In en, this message translates to:
  /// **'Restoring your backup… Keep Monivo open.'**
  String get restoreProgress;

  /// No description provided for @restoreRefusedNewerTitle.
  ///
  /// In en, this message translates to:
  /// **'This backup needs a newer Monivo'**
  String get restoreRefusedNewerTitle;

  /// No description provided for @restoreRefusedExportTitle.
  ///
  /// In en, this message translates to:
  /// **'This is an export, not a backup'**
  String get restoreRefusedExportTitle;

  /// No description provided for @restoreRefusedDamagedTitle.
  ///
  /// In en, this message translates to:
  /// **'This file can’t be restored'**
  String get restoreRefusedDamagedTitle;

  /// No description provided for @restoreRefusedDamaged.
  ///
  /// In en, this message translates to:
  /// **'It isn\'t a Monivo backup, or it is damaged.'**
  String get restoreRefusedDamaged;

  /// No description provided for @restoreRefusedReadTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read this backup'**
  String get restoreRefusedReadTitle;

  /// No description provided for @restoreRefusedTryLater.
  ///
  /// In en, this message translates to:
  /// **'Try again in a moment.'**
  String get restoreRefusedTryLater;

  /// No description provided for @restoreUpdateMonivo.
  ///
  /// In en, this message translates to:
  /// **'Update Monivo'**
  String get restoreUpdateMonivo;

  /// No description provided for @backupNewerPlain.
  ///
  /// In en, this message translates to:
  /// **'This backup is from a newer version of Monivo. Update Monivo, then restore it.'**
  String get backupNewerPlain;

  /// No description provided for @backupNewerVersions.
  ///
  /// In en, this message translates to:
  /// **'It was made with Monivo {made}. This phone has {here}. Update Monivo, then restore it.'**
  String backupNewerVersions(String made, String here);

  /// Ends with restoreNothingWasChanged, which the dialog shows on its own line.
  ///
  /// In en, this message translates to:
  /// **'This is a Monivo export, not a backup, so it can\'t replace your data. To add its records, use Import instead. Nothing was changed.'**
  String get backupIsExport;

  /// No description provided for @backupShareText.
  ///
  /// In en, this message translates to:
  /// **'Monivo backup'**
  String get backupShareText;

  /// No description provided for @exportShareText.
  ///
  /// In en, this message translates to:
  /// **'Monivo export'**
  String get exportShareText;

  /// No description provided for @settingsRecordsCheckUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The records check is unavailable.'**
  String get settingsRecordsCheckUnavailable;

  /// No description provided for @settingsRecordsCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check your records. Try again.'**
  String get settingsRecordsCheckFailed;

  /// No description provided for @settingsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your settings. Try again.'**
  String get settingsLoadFailed;

  /// No description provided for @currencySaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the currency. Try again.'**
  String get currencySaveFailed;

  /// No description provided for @currencyCodeEmpty.
  ///
  /// In en, this message translates to:
  /// **'Currency code cannot be empty.'**
  String get currencyCodeEmpty;

  /// No description provided for @settingsRemindersSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your notification settings. Try again.'**
  String get settingsRemindersSaveFailed;

  /// No description provided for @settingsRemindersNotScheduled.
  ///
  /// In en, this message translates to:
  /// **'Settings saved, but reminders couldn\'t be scheduled. Check that Monivo may send notifications in your device settings.'**
  String get settingsRemindersNotScheduled;

  /// No description provided for @settingsRemindersUpdated.
  ///
  /// In en, this message translates to:
  /// **'Notifications updated.'**
  String get settingsRemindersUpdated;

  /// No description provided for @settingsUnlockMonivo.
  ///
  /// In en, this message translates to:
  /// **'Unlock Monivo'**
  String get settingsUnlockMonivo;

  /// No description provided for @settingsLockConfirmOn.
  ///
  /// In en, this message translates to:
  /// **'Confirm to enable biometric lock'**
  String get settingsLockConfirmOn;

  /// No description provided for @settingsLockConfirmOff.
  ///
  /// In en, this message translates to:
  /// **'Confirm to disable biometric lock'**
  String get settingsLockConfirmOff;

  /// No description provided for @settingsLockStillOff.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed, so the app lock is still off.'**
  String get settingsLockStillOff;

  /// No description provided for @settingsLockStillOn.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed, so the app lock is still on.'**
  String get settingsLockStillOn;

  /// No description provided for @settingsLockSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the app lock setting. Try again.'**
  String get settingsLockSaveFailed;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t export your data. Try again.'**
  String get exportFailed;

  /// No description provided for @exportCsvSaved.
  ///
  /// In en, this message translates to:
  /// **'Spreadsheet saved.'**
  String get exportCsvSaved;

  /// No description provided for @exportCsvShared.
  ///
  /// In en, this message translates to:
  /// **'Spreadsheet shared.'**
  String get exportCsvShared;

  /// No description provided for @exportCsvHandedOff.
  ///
  /// In en, this message translates to:
  /// **'Spreadsheet sent to the share sheet. Check it arrived where you sent it.'**
  String get exportCsvHandedOff;

  /// No description provided for @exportCsvCancelled.
  ///
  /// In en, this message translates to:
  /// **'Spreadsheet not sent. Nothing was kept on this phone.'**
  String get exportCsvCancelled;

  /// No description provided for @exportJsonSaved.
  ///
  /// In en, this message translates to:
  /// **'Data file saved.'**
  String get exportJsonSaved;

  /// No description provided for @exportJsonShared.
  ///
  /// In en, this message translates to:
  /// **'Data file shared.'**
  String get exportJsonShared;

  /// No description provided for @exportJsonHandedOff.
  ///
  /// In en, this message translates to:
  /// **'Data file sent to the share sheet. Check it arrived where you sent it.'**
  String get exportJsonHandedOff;

  /// No description provided for @exportJsonCancelled.
  ///
  /// In en, this message translates to:
  /// **'Data file not sent. Nothing was kept on this phone.'**
  String get exportJsonCancelled;

  /// No description provided for @settingsImportUndone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Import undone. {count} expense taken back out.} other{Import undone. {count} expenses taken back out.}}'**
  String settingsImportUndone(int count);

  /// No description provided for @settingsImportUndoFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t undo the import. Try again.'**
  String get settingsImportUndoFailed;

  /// No description provided for @settingsImportInvalid.
  ///
  /// In en, this message translates to:
  /// **'This file couldn\'t be imported. Use a CSV with date, amount and category columns, or a JSON file exported from Monivo.'**
  String get settingsImportInvalid;

  /// No description provided for @settingsImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t import the file. Try again.'**
  String get settingsImportFailed;

  /// No description provided for @backupSavedInfo.
  ///
  /// In en, this message translates to:
  /// **'Backup saved. Restore can open it from where you saved it.'**
  String get backupSavedInfo;

  /// No description provided for @backupHandedOffInfo.
  ///
  /// In en, this message translates to:
  /// **'Backup sent to the share sheet. Check it arrived where you sent it.'**
  String get backupHandedOffInfo;

  /// No description provided for @backupNotSavedInfo.
  ///
  /// In en, this message translates to:
  /// **'Backup not saved. Nothing was kept on this phone.'**
  String get backupNotSavedInfo;

  /// No description provided for @backupCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create the backup. Try again.'**
  String get backupCreateFailed;

  /// No description provided for @restoreDoneInfo.
  ///
  /// In en, this message translates to:
  /// **'Backup restored.'**
  String get restoreDoneInfo;

  /// No description provided for @restoreInvalidFile.
  ///
  /// In en, this message translates to:
  /// **'This file isn\'t a Monivo backup, or it is damaged. Nothing was changed.'**
  String get restoreInvalidFile;

  /// No description provided for @restoreFailedInfo.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore the backup. Try again.'**
  String get restoreFailedInfo;

  /// No description provided for @settingsBudgetAmountUpdated.
  ///
  /// In en, this message translates to:
  /// **'Budget amount updated.'**
  String get settingsBudgetAmountUpdated;

  /// No description provided for @settingsBudgetAmountFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t change the budget amount. Try again.'**
  String get settingsBudgetAmountFailed;

  /// No description provided for @settingsBudgetAmountZero.
  ///
  /// In en, this message translates to:
  /// **'Budget amount must be greater than zero.'**
  String get settingsBudgetAmountZero;

  /// No description provided for @settingsBudgetAmountTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Budget amount must be less than {max}.'**
  String settingsBudgetAmountTooLarge(String max);

  /// No description provided for @settingsNewPeriodStarted.
  ///
  /// In en, this message translates to:
  /// **'New budget period started.'**
  String get settingsNewPeriodStarted;

  /// No description provided for @settingsNewPeriodFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start a new budget period. Try again.'**
  String get settingsNewPeriodFailed;

  /// No description provided for @settingsImportData.
  ///
  /// In en, this message translates to:
  /// **'Import data'**
  String get settingsImportData;

  /// No description provided for @settingsImportDataDetail.
  ///
  /// In en, this message translates to:
  /// **'From a spreadsheet (CSV) or data file (JSON). Adds to what is here.'**
  String get settingsImportDataDetail;

  /// No description provided for @restoreFromBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get restoreFromBackup;

  /// No description provided for @restoreFromBackupDetail.
  ///
  /// In en, this message translates to:
  /// **'Replaces everything on this phone. You see what is in it first.'**
  String get restoreFromBackupDetail;

  /// No description provided for @exportTitle.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportTitle;

  /// No description provided for @exportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Creates a file to share, keep or open in another app.'**
  String get exportSubtitle;

  /// No description provided for @exportCsvTitle.
  ///
  /// In en, this message translates to:
  /// **'Spreadsheet (CSV)'**
  String get exportCsvTitle;

  /// No description provided for @exportCsvDetail.
  ///
  /// In en, this message translates to:
  /// **'Your expenses, one row each, with date, time, amount, category, budget and note. Opens in Excel, Numbers or Google Sheets.'**
  String get exportCsvDetail;

  /// No description provided for @exportJsonTitle.
  ///
  /// In en, this message translates to:
  /// **'Data file (JSON)'**
  String get exportJsonTitle;

  /// No description provided for @exportJsonDetail.
  ///
  /// In en, this message translates to:
  /// **'All your data in one file: budgets, expenses, bills and Pay later tabs. Settings stay on this phone. Import adds it to what is on a phone; to replace everything, use Back up and Restore.'**
  String get exportJsonDetail;

  /// No description provided for @backupSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One file with all your budgets, expenses, bills and settings. Keep it somewhere safe.'**
  String get backupSheetSubtitle;

  /// No description provided for @backupToDevice.
  ///
  /// In en, this message translates to:
  /// **'Save to this device'**
  String get backupToDevice;

  /// No description provided for @backupToDeviceDetail.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder, such as Downloads or Files. Restore can open it from there.'**
  String get backupToDeviceDetail;

  /// No description provided for @backupShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get backupShare;

  /// No description provided for @backupShareDetail.
  ///
  /// In en, this message translates to:
  /// **'Send it to Google Drive, email or another app, to keep a copy off this phone.'**
  String get backupShareDetail;

  /// No description provided for @settingsCsvTitle.
  ///
  /// In en, this message translates to:
  /// **'Import this file?'**
  String get settingsCsvTitle;

  /// No description provided for @settingsCsvSkipAlready.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} is already in Monivo ({rows}).} other{{count} are already in Monivo ({rows}).}}'**
  String settingsCsvSkipAlready(int count, String rows);

  /// No description provided for @settingsCsvSkipNoAmount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} has no amount ({rows}).} other{{count} have no amount ({rows}).}}'**
  String settingsCsvSkipNoAmount(int count, String rows);

  /// No description provided for @settingsCsvSkipUnreadable.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} couldn’t be read ({rows}).} other{{count} couldn’t be read ({rows}).}}'**
  String settingsCsvSkipUnreadable(int count, String rows);

  /// No description provided for @settingsCsvSkipCurrency.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} is in a currency none of your budgets use ({rows}). Amounts are never converted.} other{{count} are in a currency none of your budgets use ({rows}). Amounts are never converted.}}'**
  String settingsCsvSkipCurrency(int count, String rows);

  /// No description provided for @settingsCsvNothingNew.
  ///
  /// In en, this message translates to:
  /// **'Nothing new to import'**
  String get settingsCsvNothingNew;

  /// No description provided for @settingsCsvSpanTotal.
  ///
  /// In en, this message translates to:
  /// **'{days}, {total} in all'**
  String settingsCsvSpanTotal(String days, String total);

  /// No description provided for @settingsCsvInto.
  ///
  /// In en, this message translates to:
  /// **'Into'**
  String get settingsCsvInto;

  /// No description provided for @settingsCsvRowsWontCome.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} row won’t come in} other{{count} rows won’t come in}}'**
  String settingsCsvRowsWontCome(int count);

  /// No description provided for @settingsCsvRowsSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} row will be skipped} other{{count} rows will be skipped}}'**
  String settingsCsvRowsSkipped(int count);

  /// No description provided for @settingsCsvRowsOutside.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} row outside its budget’s dates} other{{count} rows outside its budget’s dates}}'**
  String settingsCsvRowsOutside(int count);

  /// rows is "Row 4" or "Rows 4 and 9".
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{rows}: kept, but no budget counts it.} other{{rows}: kept, but no budget counts them.}}'**
  String settingsCsvOutsideKept(int count, String rows);

  /// No description provided for @settingsCsvImportButton.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Import {count} expense} other{Import {count} expenses}}'**
  String settingsCsvImportButton(int count);

  /// No description provided for @settingsCsvNewBudget.
  ///
  /// In en, this message translates to:
  /// **'A new budget'**
  String get settingsCsvNewBudget;

  /// No description provided for @settingsCsvSomeBudget.
  ///
  /// In en, this message translates to:
  /// **'A budget'**
  String get settingsCsvSomeBudget;

  /// Ends a sentence made of a phrase: "1 added, Goa trip."
  ///
  /// In en, this message translates to:
  /// **'{text}.'**
  String settingsSentenceEnd(String text);

  /// No description provided for @settingsCsvCoverAll.
  ///
  /// In en, this message translates to:
  /// **'Its dates cover every row.'**
  String get settingsCsvCoverAll;

  /// No description provided for @settingsCsvCoverSome.
  ///
  /// In en, this message translates to:
  /// **'Its dates cover {covered} of {count} rows.'**
  String settingsCsvCoverSome(int covered, int count);

  /// No description provided for @settingsCsvInBudget.
  ///
  /// In en, this message translates to:
  /// **'{count} in {name}'**
  String settingsCsvInBudget(int count, String name);

  /// No description provided for @settingsCsvAsFileSays.
  ///
  /// In en, this message translates to:
  /// **'{list}, as the file says.'**
  String settingsCsvAsFileSays(String list);

  /// No description provided for @settingsCsvMadeForThese.
  ///
  /// In en, this message translates to:
  /// **'Made for these expenses, this month.'**
  String get settingsCsvMadeForThese;

  /// No description provided for @settingsCsvIntoChange.
  ///
  /// In en, this message translates to:
  /// **'Into {title}. Change budget'**
  String settingsCsvIntoChange(String title);

  /// No description provided for @settingsCsvIntoDetail.
  ///
  /// In en, this message translates to:
  /// **'Into {title}. {detail}'**
  String settingsCsvIntoDetail(String title, String detail);

  /// No description provided for @settingsCsvBudgetLine.
  ///
  /// In en, this message translates to:
  /// **'{amount} · {span}'**
  String settingsCsvBudgetLine(String amount, String span);

  /// Replaces the dash in a budget's dates: "1 to 30 Dec". Keep the spaces.
  ///
  /// In en, this message translates to:
  /// **' to '**
  String get settingsCsvDashTo;

  /// No description provided for @settingsCsvLeftMoves.
  ///
  /// In en, this message translates to:
  /// **'Left today goes from {from} to {to}.'**
  String settingsCsvLeftMoves(String from, String to);

  /// No description provided for @settingsCsvDayBeforeOver.
  ///
  /// In en, this message translates to:
  /// **'They’re dated before today, so Today’s Safe Spending goes from {from} to {to}, and today is {over} over.'**
  String settingsCsvDayBeforeOver(String from, String to, String over);

  /// No description provided for @settingsCsvDayBeforeLeft.
  ///
  /// In en, this message translates to:
  /// **'They’re dated before today, so Today’s Safe Spending goes from {from} to {to}, leaving {left} for today.'**
  String settingsCsvDayBeforeLeft(String from, String to, String left);

  /// No description provided for @settingsCsvDayOver.
  ///
  /// In en, this message translates to:
  /// **'Today’s Safe Spending goes from {from} to {to}, and today is {over} over.'**
  String settingsCsvDayOver(String from, String to, String over);

  /// No description provided for @settingsCsvDayLeft.
  ///
  /// In en, this message translates to:
  /// **'Today’s Safe Spending goes from {from} to {to}, leaving {left} for today.'**
  String settingsCsvDayLeft(String from, String to, String left);

  /// No description provided for @settingsCsvImportInto.
  ///
  /// In en, this message translates to:
  /// **'Import into'**
  String get settingsCsvImportInto;

  /// No description provided for @settingsCsvNeverConverted.
  ///
  /// In en, this message translates to:
  /// **'Amounts are never converted.'**
  String get settingsCsvNeverConverted;

  /// No description provided for @settingsCsvTargetLine.
  ///
  /// In en, this message translates to:
  /// **'{line}. Its dates cover {covered} of {count}.'**
  String settingsCsvTargetLine(String line, int covered, int count);

  /// No description provided for @settingsImportNothingNew.
  ///
  /// In en, this message translates to:
  /// **'Nothing new to import.'**
  String get settingsImportNothingNew;

  /// No description provided for @settingsImportNewerKept.
  ///
  /// In en, this message translates to:
  /// **'Where both had a copy, the newer one was kept.'**
  String get settingsImportNewerKept;

  /// No description provided for @settingsImportExpensesImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense imported} other{{count} expenses imported}}'**
  String settingsImportExpensesImported(int count);

  /// No description provided for @settingsImportExpensesTotal.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense {total} imported} other{{count} expenses {total} imported}}'**
  String settingsImportExpensesTotal(int count, String total);

  /// No description provided for @settingsImportExpensesUpdated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} expense updated} other{{count} expenses updated}}'**
  String settingsImportExpensesUpdated(int count);

  /// "1 budget, 2 bills and 1 tab added".
  ///
  /// In en, this message translates to:
  /// **'{list} added'**
  String settingsImportAdded(String list);

  /// No description provided for @settingsImportUpdated.
  ///
  /// In en, this message translates to:
  /// **'{list} updated'**
  String settingsImportUpdated(String list);

  /// No description provided for @settingsImportKindAdded.
  ///
  /// In en, this message translates to:
  /// **'{count} added, {names}.'**
  String settingsImportKindAdded(int count, String names);

  /// No description provided for @settingsImportKindUpdated.
  ///
  /// In en, this message translates to:
  /// **'{count} updated to a newer copy, {names}.'**
  String settingsImportKindUpdated(int count, String names);

  /// No description provided for @settingsImportNamesMore.
  ///
  /// In en, this message translates to:
  /// **'{list} and {count} more'**
  String settingsImportNamesMore(String list, int count);

  /// No description provided for @settingsImportGroupWords.
  ///
  /// In en, this message translates to:
  /// **'{days}, {amount}'**
  String settingsImportGroupWords(String days, String amount);

  /// No description provided for @settingsImportAlready.
  ///
  /// In en, this message translates to:
  /// **'{count} already in Monivo'**
  String settingsImportAlready(int count);

  /// No description provided for @settingsImportAlreadyNoneNew.
  ///
  /// In en, this message translates to:
  /// **'{count} already in Monivo, none new'**
  String settingsImportAlreadyNoneNew(int count);

  /// No description provided for @settingsImportUnreadable.
  ///
  /// In en, this message translates to:
  /// **'{count} couldn’t be read'**
  String settingsImportUnreadable(int count);

  /// No description provided for @settingsImportOtherCurrency.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} is in a currency their budget doesn’t use} other{{count} are in a currency their budget doesn’t use}}'**
  String settingsImportOtherCurrency(int count);

  /// No description provided for @settingsImportUpdatedNewer.
  ///
  /// In en, this message translates to:
  /// **'{count} updated to a newer copy'**
  String settingsImportUpdatedNewer(int count);

  /// No description provided for @settingsImportNewerDetail.
  ///
  /// In en, this message translates to:
  /// **'The file’s copy was newer than yours.'**
  String get settingsImportNewerDetail;

  /// No description provided for @settingsImportSameDetail.
  ///
  /// In en, this message translates to:
  /// **'The same as yours, so they were left as they were.'**
  String get settingsImportSameDetail;

  /// No description provided for @settingsImportSetAside.
  ///
  /// In en, this message translates to:
  /// **'{bill} {amount} is set aside from {budget}.'**
  String settingsImportSetAside(String bill, String amount, String budget);

  /// No description provided for @settingsImportExpensesAdded.
  ///
  /// In en, this message translates to:
  /// **'{count} added.'**
  String settingsImportExpensesAdded(int count);

  /// No description provided for @settingsImportExpensesAddedInto.
  ///
  /// In en, this message translates to:
  /// **'{count} added, {list}.'**
  String settingsImportExpensesAddedInto(int count, String list);

  /// No description provided for @settingsImportCategoriesReplaced.
  ///
  /// In en, this message translates to:
  /// **'Replaced by the file’s list. {words}'**
  String settingsImportCategoriesReplaced(String words);

  /// No description provided for @settingsImportNotImported.
  ///
  /// In en, this message translates to:
  /// **'{count} not imported'**
  String settingsImportNotImported(int count);

  /// No description provided for @settingsImportFrom.
  ///
  /// In en, this message translates to:
  /// **'From {file}'**
  String settingsImportFrom(String file);

  /// No description provided for @settingsImportFromNewer.
  ///
  /// In en, this message translates to:
  /// **'From {file}. Where both had a copy, the newer one was kept.'**
  String settingsImportFromNewer(String file);

  /// No description provided for @settingsImportUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo this import'**
  String get settingsImportUndo;

  /// No description provided for @settingsImportWhyDated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It is dated before today, so it changed at once.} other{The {count} are dated before today, so it changed at once.}}'**
  String settingsImportWhyDated(int count);

  /// No description provided for @settingsImportWhyBill.
  ///
  /// In en, this message translates to:
  /// **'{bill} is now set aside, so it changed at once.'**
  String settingsImportWhyBill(String bill);

  /// No description provided for @settingsImportWhyFile.
  ///
  /// In en, this message translates to:
  /// **'The file changed it at once.'**
  String get settingsImportWhyFile;

  /// No description provided for @settingsImportTodayOver.
  ///
  /// In en, this message translates to:
  /// **'Today is {amount} over.'**
  String settingsImportTodayOver(String amount);

  /// No description provided for @settingsImportLeftToday.
  ///
  /// In en, this message translates to:
  /// **'{amount} is left today.'**
  String settingsImportLeftToday(String amount);

  /// No description provided for @settingsImportTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today’s Safe Spending {from} → {to}'**
  String settingsImportTodayTitle(String from, String to);

  /// No description provided for @settingsImportTodaySpoken.
  ///
  /// In en, this message translates to:
  /// **'Today’s Safe Spending went from {from} to {to}. {detail}'**
  String settingsImportTodaySpoken(String from, String to, String detail);

  /// No description provided for @settingsIntegrityTitle.
  ///
  /// In en, this message translates to:
  /// **'Records check'**
  String get settingsIntegrityTitle;

  /// No description provided for @settingsIntegrityAnExpense.
  ///
  /// In en, this message translates to:
  /// **'An expense'**
  String get settingsIntegrityAnExpense;

  /// No description provided for @settingsIntegrityABill.
  ///
  /// In en, this message translates to:
  /// **'A bill'**
  String get settingsIntegrityABill;

  /// No description provided for @settingsIntegrityABillPayment.
  ///
  /// In en, this message translates to:
  /// **'A bill payment'**
  String get settingsIntegrityABillPayment;

  /// No description provided for @settingsIntegrityARepeat.
  ///
  /// In en, this message translates to:
  /// **'A repeat'**
  String get settingsIntegrityARepeat;

  /// No description provided for @settingsIntegrityARecord.
  ///
  /// In en, this message translates to:
  /// **'A record'**
  String get settingsIntegrityARecord;

  /// No description provided for @settingsIntegrityDated.
  ///
  /// In en, this message translates to:
  /// **'{name}, {date}'**
  String settingsIntegrityDated(String name, String date);

  /// No description provided for @settingsIntegrityBillName.
  ///
  /// In en, this message translates to:
  /// **'{name}, bill'**
  String settingsIntegrityBillName(String name);

  /// No description provided for @settingsIntegrityBudgetName.
  ///
  /// In en, this message translates to:
  /// **'{name}, budget'**
  String settingsIntegrityBudgetName(String name);

  /// No description provided for @settingsIntegrityRepeatName.
  ///
  /// In en, this message translates to:
  /// **'{name}, repeating expense'**
  String settingsIntegrityRepeatName(String name);

  /// No description provided for @settingsIntegrityExpenseBudgetGone.
  ///
  /// In en, this message translates to:
  /// **'Its budget was deleted, so no budget counts it.'**
  String get settingsIntegrityExpenseBudgetGone;

  /// No description provided for @settingsIntegrityExpenseCategoryGone.
  ///
  /// In en, this message translates to:
  /// **'Its category was deleted. Choose another in the expense.'**
  String get settingsIntegrityExpenseCategoryGone;

  /// No description provided for @settingsIntegrityExpenseAmount.
  ///
  /// In en, this message translates to:
  /// **'Its amount isn’t above zero, so totals can’t count it.'**
  String get settingsIntegrityExpenseAmount;

  /// No description provided for @settingsIntegrityBudgetDates.
  ///
  /// In en, this message translates to:
  /// **'It ends before it starts.'**
  String get settingsIntegrityBudgetDates;

  /// No description provided for @settingsIntegrityBudgetAmount.
  ///
  /// In en, this message translates to:
  /// **'Its amount can’t be read.'**
  String get settingsIntegrityBudgetAmount;

  /// No description provided for @settingsIntegrityBudgetSetAside.
  ///
  /// In en, this message translates to:
  /// **'Its set-aside or savings goal is below zero.'**
  String get settingsIntegrityBudgetSetAside;

  /// No description provided for @settingsIntegrityBillAmount.
  ///
  /// In en, this message translates to:
  /// **'Its amount isn’t above zero.'**
  String get settingsIntegrityBillAmount;

  /// No description provided for @settingsIntegrityBillBudgetGone.
  ///
  /// In en, this message translates to:
  /// **'Linked to a budget that was deleted, so it isn’t set aside.'**
  String get settingsIntegrityBillBudgetGone;

  /// No description provided for @settingsIntegrityBillCurrency.
  ///
  /// In en, this message translates to:
  /// **'Its currency isn’t its budget’s, so it can’t be set aside.'**
  String get settingsIntegrityBillCurrency;

  /// No description provided for @settingsIntegrityBillPaymentLeft.
  ///
  /// In en, this message translates to:
  /// **'It’s marked unpaid, but its payment is still recorded.'**
  String get settingsIntegrityBillPaymentLeft;

  /// No description provided for @settingsIntegrityPaymentBillGone.
  ///
  /// In en, this message translates to:
  /// **'Its bill was deleted. The payment stays in your history.'**
  String get settingsIntegrityPaymentBillGone;

  /// No description provided for @settingsIntegrityRepeatingCategoryGone.
  ///
  /// In en, this message translates to:
  /// **'Its category was deleted.'**
  String get settingsIntegrityRepeatingCategoryGone;

  /// No description provided for @settingsIntegrityUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something in it doesn’t match the rest of your records.'**
  String get settingsIntegrityUnknown;

  /// No description provided for @settingsIntegrityBackupNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup not saved. Nothing has changed.'**
  String get settingsIntegrityBackupNotSaved;

  /// No description provided for @settingsIntegrityBackedUp.
  ///
  /// In en, this message translates to:
  /// **'Backed up just now'**
  String get settingsIntegrityBackedUp;

  /// No description provided for @settingsIntegrityChecked.
  ///
  /// In en, this message translates to:
  /// **'Checked just now'**
  String get settingsIntegrityChecked;

  /// No description provided for @settingsIntegrityPassedTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything looks good'**
  String get settingsIntegrityPassedTitle;

  /// No description provided for @settingsIntegrityPassed.
  ///
  /// In en, this message translates to:
  /// **'Budgets, expenses, bills and their links are all consistent.'**
  String get settingsIntegrityPassed;

  /// No description provided for @settingsIntegrityIssues.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} record needs a look} other{{count} records need a look}}'**
  String settingsIntegrityIssues(int count);

  /// No description provided for @settingsIntegrityBackUpFirst.
  ///
  /// In en, this message translates to:
  /// **'Back up before you fix them, so nothing is lost.'**
  String get settingsIntegrityBackUpFirst;

  /// No description provided for @settingsIntegrityMore.
  ///
  /// In en, this message translates to:
  /// **'…and {count} more'**
  String settingsIntegrityMore(int count);

  /// No description provided for @settingsIntegrityMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved. A budget counts it now.'**
  String get settingsIntegrityMoved;

  /// No description provided for @settingsIntegrityBackingUp.
  ///
  /// In en, this message translates to:
  /// **'Backing up…'**
  String get settingsIntegrityBackingUp;

  /// No description provided for @settingsIntegrityBackUpNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get settingsIntegrityBackUpNow;

  /// No description provided for @settingsIntegrityMove.
  ///
  /// In en, this message translates to:
  /// **'Move to a budget'**
  String get settingsIntegrityMove;

  /// No description provided for @settingsIntegrityOpenExpense.
  ///
  /// In en, this message translates to:
  /// **'Open expense'**
  String get settingsIntegrityOpenExpense;

  /// No description provided for @settingsIntegrityOpenBudget.
  ///
  /// In en, this message translates to:
  /// **'Open budget'**
  String get settingsIntegrityOpenBudget;

  /// No description provided for @settingsIntegrityOpenBill.
  ///
  /// In en, this message translates to:
  /// **'Open bill'**
  String get settingsIntegrityOpenBill;

  /// No description provided for @themeSystemDetail.
  ///
  /// In en, this message translates to:
  /// **'Follow device theme'**
  String get themeSystemDetail;

  /// No description provided for @themeLightDetail.
  ///
  /// In en, this message translates to:
  /// **'Always use light theme'**
  String get themeLightDetail;

  /// No description provided for @themeDarkDetail.
  ///
  /// In en, this message translates to:
  /// **'Always use dark theme'**
  String get themeDarkDetail;

  /// No description provided for @paletteDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get paletteDefault;

  /// No description provided for @paletteDefaultDetail.
  ///
  /// In en, this message translates to:
  /// **'Tangerine & navy'**
  String get paletteDefaultDetail;

  /// A palette name: the page is pale purple.
  ///
  /// In en, this message translates to:
  /// **'Lilac'**
  String get paletteLilac;

  /// No description provided for @paletteLilacDetail.
  ///
  /// In en, this message translates to:
  /// **'Leaf green on lilac'**
  String get paletteLilacDetail;

  /// A palette name: the page is the yellow of butter.
  ///
  /// In en, this message translates to:
  /// **'Butter'**
  String get paletteButter;

  /// No description provided for @paletteButterDetail.
  ///
  /// In en, this message translates to:
  /// **'Ultramarine on butter'**
  String get paletteButterDetail;

  /// A palette name: a swimming pool; the page is light blue.
  ///
  /// In en, this message translates to:
  /// **'Pool'**
  String get palettePool;

  /// No description provided for @palettePoolDetail.
  ///
  /// In en, this message translates to:
  /// **'Grape on pool blue'**
  String get palettePoolDetail;

  /// A palette name: the page is pale green.
  ///
  /// In en, this message translates to:
  /// **'Pistachio'**
  String get palettePistachio;

  /// No description provided for @palettePistachioDetail.
  ///
  /// In en, this message translates to:
  /// **'Raspberry on pistachio'**
  String get palettePistachioDetail;

  /// A palette name: the page is pink.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get paletteRose;

  /// No description provided for @paletteRoseDetail.
  ///
  /// In en, this message translates to:
  /// **'Bottle green on rose'**
  String get paletteRoseDetail;

  /// No description provided for @paletteTitle.
  ///
  /// In en, this message translates to:
  /// **'Colour palette'**
  String get paletteTitle;

  /// No description provided for @paletteUsePalette.
  ///
  /// In en, this message translates to:
  /// **'Use {name}'**
  String paletteUsePalette(String name);

  /// No description provided for @paletteIsOn.
  ///
  /// In en, this message translates to:
  /// **'{name} is on'**
  String paletteIsOn(String name);

  /// No description provided for @paletteUseTheme.
  ///
  /// In en, this message translates to:
  /// **'Use this theme'**
  String get paletteUseTheme;

  /// No description provided for @paletteHeading.
  ///
  /// In en, this message translates to:
  /// **'Palette'**
  String get paletteHeading;

  /// No description provided for @themeHeading.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get themeHeading;

  /// The theme now: "Follows your phone, light now."
  ///
  /// In en, this message translates to:
  /// **'light'**
  String get themeLightWord;

  /// No description provided for @themeDarkWord.
  ///
  /// In en, this message translates to:
  /// **'dark'**
  String get themeDarkWord;

  /// No description provided for @themeFollowsPhone.
  ///
  /// In en, this message translates to:
  /// **'Follows your phone, {mode} now.'**
  String themeFollowsPhone(String mode);

  /// No description provided for @paletteChipInUseSpoken.
  ///
  /// In en, this message translates to:
  /// **'{name} palette, {description}, in use'**
  String paletteChipInUseSpoken(String name, String description);

  /// No description provided for @paletteChipSpoken.
  ///
  /// In en, this message translates to:
  /// **'{name} palette, {description}'**
  String paletteChipSpoken(String name, String description);

  /// No description provided for @palettePreviewSpoken.
  ///
  /// In en, this message translates to:
  /// **'Preview of Today in {name}, {mode}: {daily} today, {spent} spent and {left} left on the line, {bill} {billAmount} set aside, and This budget: {periodSpent} spent, bills {bills}, kept aside {kept}, savings goal {savings}. Nothing changes until you tap Use'**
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
  );

  /// No description provided for @palettePreviewBand.
  ///
  /// In en, this message translates to:
  /// **'Preview, until you tap Use'**
  String get palettePreviewBand;

  /// No description provided for @paletteYoursNow.
  ///
  /// In en, this message translates to:
  /// **'{name}, yours now'**
  String paletteYoursNow(String name);

  /// No description provided for @paletteCompareSpoken.
  ///
  /// In en, this message translates to:
  /// **'Compare with {name}, your palette now'**
  String paletteCompareSpoken(String name);

  /// No description provided for @paletteCompareValue.
  ///
  /// In en, this message translates to:
  /// **'{percent}% {tried}, the rest {yours}'**
  String paletteCompareValue(int percent, String tried, String yours);

  /// No description provided for @paletteTodayWord.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get paletteTodayWord;

  /// No description provided for @paletteThisBudget.
  ///
  /// In en, this message translates to:
  /// **'This budget'**
  String get paletteThisBudget;

  /// A sample bill in the palette preview.
  ///
  /// In en, this message translates to:
  /// **'Electricity'**
  String get paletteSampleElectricity;

  /// A sample bill in the palette preview.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get paletteSampleWater;

  /// A sample budget name in the palette preview.
  ///
  /// In en, this message translates to:
  /// **'December'**
  String get paletteSampleBudget;

  /// A sample expense in the palette preview.
  ///
  /// In en, this message translates to:
  /// **'Tea'**
  String get paletteSampleTea;

  /// A sample expense in the palette preview.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get paletteSampleLunch;

  /// A sample expense in the palette preview: an auto rickshaw ride.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get paletteSampleAuto;

  /// No description provided for @paletteColourSpent.
  ///
  /// In en, this message translates to:
  /// **'spent'**
  String get paletteColourSpent;

  /// No description provided for @paletteColourBills.
  ///
  /// In en, this message translates to:
  /// **'bills'**
  String get paletteColourBills;

  /// No description provided for @paletteColourKept.
  ///
  /// In en, this message translates to:
  /// **'kept aside'**
  String get paletteColourKept;

  /// No description provided for @paletteColourSavings.
  ///
  /// In en, this message translates to:
  /// **'savings goal'**
  String get paletteColourSavings;

  /// No description provided for @paletteColourOver.
  ///
  /// In en, this message translates to:
  /// **'over'**
  String get paletteColourOver;

  /// No description provided for @paletteShapeSpent.
  ///
  /// In en, this message translates to:
  /// **'The ring still marks where spent ends.'**
  String get paletteShapeSpent;

  /// No description provided for @paletteShapeBills.
  ///
  /// In en, this message translates to:
  /// **'Bills still show as squares.'**
  String get paletteShapeBills;

  /// No description provided for @paletteShapeKept.
  ///
  /// In en, this message translates to:
  /// **'Kept aside still shows as a diamond.'**
  String get paletteShapeKept;

  /// No description provided for @paletteShapeSavings.
  ///
  /// In en, this message translates to:
  /// **'The savings goal still shows as a ring.'**
  String get paletteShapeSavings;

  /// No description provided for @paletteShapeOver.
  ///
  /// In en, this message translates to:
  /// **'Over still shows with a cross.'**
  String get paletteShapeOver;

  /// No description provided for @paletteCloseNote.
  ///
  /// In en, this message translates to:
  /// **'In {mode}, {name}’s line is close to the {colour} colour. {shape}'**
  String paletteCloseNote(
    String mode,
    String name,
    String colour,
    String shape,
  );

  /// No description provided for @currencySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name or code'**
  String get currencySearchHint;

  /// No description provided for @currencyNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No currency matches \"{query}\"'**
  String currencyNoMatch(String query);

  /// No description provided for @currencyNotChosen.
  ///
  /// In en, this message translates to:
  /// **'Not chosen'**
  String get currencyNotChosen;

  /// No description provided for @currencyChange.
  ///
  /// In en, this message translates to:
  /// **'Change currency'**
  String get currencyChange;

  /// No description provided for @updateOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the release page. Tap Update to try again.'**
  String get updateOpenFailed;

  /// No description provided for @updateInvalidLink.
  ///
  /// In en, this message translates to:
  /// **'This update\'s link isn\'t valid.'**
  String get updateInvalidLink;

  /// No description provided for @updateCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get updateCopyLink;

  /// No description provided for @updateLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get updateLinkCopied;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailableTitle;

  /// No description provided for @updateAvailableBody.
  ///
  /// In en, this message translates to:
  /// **'A newer release is on GitHub. Update opens its page in your browser, where you can download and install it. Nothing is installed automatically.'**
  String get updateAvailableBody;

  /// No description provided for @updateCurrentVersion.
  ///
  /// In en, this message translates to:
  /// **'Current version'**
  String get updateCurrentVersion;

  /// No description provided for @updateLatestVersion.
  ///
  /// In en, this message translates to:
  /// **'Latest version'**
  String get updateLatestVersion;

  /// No description provided for @updateWhatsNew.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get updateWhatsNew;

  /// No description provided for @updateUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateUpdate;

  /// No description provided for @updateSkipVersion.
  ///
  /// In en, this message translates to:
  /// **'Skip this version'**
  String get updateSkipVersion;

  /// No description provided for @converterTitle.
  ///
  /// In en, this message translates to:
  /// **'Convert a price'**
  String get converterTitle;

  /// No description provided for @converterConvert.
  ///
  /// In en, this message translates to:
  /// **'Convert'**
  String get converterConvert;

  /// No description provided for @converterUseInExpense.
  ///
  /// In en, this message translates to:
  /// **'Use {answer} in a new expense'**
  String converterUseInExpense(String answer);

  /// No description provided for @converterUse.
  ///
  /// In en, this message translates to:
  /// **'Use {answer}'**
  String converterUse(String answer);

  /// No description provided for @converterFrom.
  ///
  /// In en, this message translates to:
  /// **'Convert from'**
  String get converterFrom;

  /// No description provided for @converterTo.
  ///
  /// In en, this message translates to:
  /// **'Convert to'**
  String get converterTo;

  /// No description provided for @converterListPartial.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to see every currency.'**
  String get converterListPartial;

  /// No description provided for @converterCurrencyCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} currencies}}'**
  String converterCurrencyCount(int count);

  /// The note of an expense made from a conversion: "$5 at ₹88.42".
  ///
  /// In en, this message translates to:
  /// **'{source} at {rate}'**
  String converterExpenseNote(String source, String rate);

  /// No description provided for @converterAmountSpoken.
  ///
  /// In en, this message translates to:
  /// **'Amount {amount}, {name}'**
  String converterAmountSpoken(String amount, String name);

  /// No description provided for @converterCurrencySpoken.
  ///
  /// In en, this message translates to:
  /// **'Currency: {name}. Change'**
  String converterCurrencySpoken(String name);

  /// No description provided for @converterSwapSpoken.
  ///
  /// In en, this message translates to:
  /// **'Swap: convert from {from} to {to}'**
  String converterSwapSpoken(String from, String to);

  /// No description provided for @converterIntoSpoken.
  ///
  /// In en, this message translates to:
  /// **'Into: {name}. Change'**
  String converterIntoSpoken(String name);

  /// No description provided for @converterIntoBudgetSpoken.
  ///
  /// In en, this message translates to:
  /// **'Into: {name}, your budget’s currency. Change'**
  String converterIntoBudgetSpoken(String name);

  /// No description provided for @converterGettingRate.
  ///
  /// In en, this message translates to:
  /// **'Getting today\'s rate…'**
  String get converterGettingRate;

  /// No description provided for @converterGetRate.
  ///
  /// In en, this message translates to:
  /// **'Get today\'s rate'**
  String get converterGetRate;

  /// No description provided for @converterTypeAmount.
  ///
  /// In en, this message translates to:
  /// **'Type an amount'**
  String get converterTypeAmount;

  /// No description provided for @converterIsAboutSpoken.
  ///
  /// In en, this message translates to:
  /// **'{source} is about {answer}'**
  String converterIsAboutSpoken(String source, String answer);

  /// No description provided for @converterIsAbout.
  ///
  /// In en, this message translates to:
  /// **'is about'**
  String get converterIsAbout;

  /// words/word are currency words ("Dollars", "rupee") in English, the currency code in other languages.
  ///
  /// In en, this message translates to:
  /// **'{words} can’t go into a {word} budget.'**
  String converterCantGoInto(String words, String word);

  /// No description provided for @converterBudgetIsIn.
  ///
  /// In en, this message translates to:
  /// **'Your budget is in {words}, so a {word} answer can’t be added as an expense.'**
  String converterBudgetIsIn(String words, String word);

  /// No description provided for @converterShowIn.
  ///
  /// In en, this message translates to:
  /// **'Show in {words}'**
  String converterShowIn(String words);

  /// "₹88.42 for $1".
  ///
  /// In en, this message translates to:
  /// **'{rate} for {one}'**
  String converterRateFor(String rate, String one);

  /// No description provided for @converterNoConnection.
  ///
  /// In en, this message translates to:
  /// **'An internet connection is required to get the exchange rate for this currency pair.'**
  String get converterNoConnection;

  /// No description provided for @converterTimeout.
  ///
  /// In en, this message translates to:
  /// **'The exchange-rate service took too long to respond. Check your connection and try again.'**
  String get converterTimeout;

  /// No description provided for @converterUnsupported.
  ///
  /// In en, this message translates to:
  /// **'The rate provider doesn\'t publish a rate for {base} → {quote}. Try a different currency.'**
  String converterUnsupported(String base, String quote);

  /// No description provided for @converterServiceDown.
  ///
  /// In en, this message translates to:
  /// **'The exchange-rate service is temporarily unavailable. Please try again in a few minutes.'**
  String get converterServiceDown;

  /// No description provided for @converterBadResponse.
  ///
  /// In en, this message translates to:
  /// **'The exchange-rate service sent an unexpected response. Please try again later.'**
  String get converterBadResponse;

  /// No description provided for @converterOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get converterOfflineTitle;

  /// No description provided for @converterFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get the rate'**
  String get converterFailedTitle;

  /// No description provided for @converterFetchedAt.
  ///
  /// In en, this message translates to:
  /// **'Fetched {day}, {time}'**
  String converterFetchedAt(String day, String time);

  /// No description provided for @converterSavedAt.
  ///
  /// In en, this message translates to:
  /// **'Saved {day}, {time}'**
  String converterSavedAt(String day, String time);

  /// "today 12:00 PM".
  ///
  /// In en, this message translates to:
  /// **'{day} {time}'**
  String converterDayTime(String day, String time);

  /// No description provided for @converterToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get converterToday;

  /// No description provided for @converterYesterday.
  ///
  /// In en, this message translates to:
  /// **'yesterday'**
  String get converterYesterday;

  /// No description provided for @converterSameCurrency.
  ///
  /// In en, this message translates to:
  /// **'Same currency.'**
  String get converterSameCurrency;

  /// No description provided for @converterLeadOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get converterLeadOffline;

  /// No description provided for @converterLeadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update'**
  String get converterLeadFailed;

  /// No description provided for @converterSavedShort.
  ///
  /// In en, this message translates to:
  /// **'Saved rate, {day}.'**
  String converterSavedShort(String day);

  /// No description provided for @converterSavedShortOld.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Saved rate, {day}, {count} day old.} other{Saved rate, {day}, {count} days old.}}'**
  String converterSavedShortOld(int count, String day);

  /// No description provided for @converterSavedLong.
  ///
  /// In en, this message translates to:
  /// **'{lead}. Saved rate of {day}: {rate}. Not a bank rate.'**
  String converterSavedLong(String lead, String day, String rate);

  /// No description provided for @converterSavedLongOld.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{lead}. Saved rate of {day}, {count} day old: {rate}. Not a bank rate.} other{{lead}. Saved rate of {day}, {count} days old: {rate}. Not a bank rate.}}'**
  String converterSavedLongOld(int count, String lead, String day, String rate);

  /// No description provided for @converterRateShort.
  ///
  /// In en, this message translates to:
  /// **'Rate of {day}. Not a bank rate.'**
  String converterRateShort(String day);

  /// No description provided for @converterRateLong.
  ///
  /// In en, this message translates to:
  /// **'{rate}. Reference rate of {day}, checked {when}. Not a bank rate.'**
  String converterRateLong(String rate, String day, String when);

  /// No description provided for @converterNoRateTitle.
  ///
  /// In en, this message translates to:
  /// **'No {word} rate on this phone yet'**
  String converterNoRateTitle(String word);

  /// No description provided for @converterNoRateBody.
  ///
  /// In en, this message translates to:
  /// **'Connect once to get today\'s rate. It is kept for when you are offline; an older rate shows its date.'**
  String get converterNoRateBody;

  /// No description provided for @tabletHomeShowMap.
  ///
  /// In en, this message translates to:
  /// **'Show the budget’s map'**
  String get tabletHomeShowMap;

  /// No description provided for @tabletHomeHideMap.
  ///
  /// In en, this message translates to:
  /// **'Hide the budget’s map'**
  String get tabletHomeHideMap;

  /// No description provided for @tabletHomeDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get tabletHomeDetails;

  /// No description provided for @payLaterToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get payLaterToday;

  /// No description provided for @payLaterTomorrow.
  ///
  /// In en, this message translates to:
  /// **'tomorrow'**
  String get payLaterTomorrow;

  /// No description provided for @payLaterSettleUpWhen.
  ///
  /// In en, this message translates to:
  /// **'Settle up {when}'**
  String payLaterSettleUpWhen(String when);

  /// No description provided for @payLaterArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get payLaterArchived;

  /// No description provided for @payLaterAmountOverdue.
  ///
  /// In en, this message translates to:
  /// **'{amount} overdue'**
  String payLaterAmountOverdue(String amount);

  /// No description provided for @payLaterOwesSpoken.
  ///
  /// In en, this message translates to:
  /// **'owes {amount}'**
  String payLaterOwesSpoken(String amount);

  /// No description provided for @payLaterInCreditAmount.
  ///
  /// In en, this message translates to:
  /// **'In credit {amount}'**
  String payLaterInCreditAmount(String amount);

  /// No description provided for @payLaterInCreditSpoken.
  ///
  /// In en, this message translates to:
  /// **'in credit {amount}'**
  String payLaterInCreditSpoken(String amount);

  /// No description provided for @payLaterNothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet'**
  String get payLaterNothingYet;

  /// No description provided for @payLaterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get payLaterOverdue;

  /// No description provided for @payLaterPayWhenYouLike.
  ///
  /// In en, this message translates to:
  /// **'Pay when you like'**
  String get payLaterPayWhenYouLike;

  /// No description provided for @payLaterSomethingOverdue.
  ///
  /// In en, this message translates to:
  /// **'Something is overdue'**
  String get payLaterSomethingOverdue;

  /// No description provided for @payLaterHomeNothingOwedSpoken.
  ///
  /// In en, this message translates to:
  /// **'Pay later, nothing owed. Your tabs are settled'**
  String get payLaterHomeNothingOwedSpoken;

  /// No description provided for @payLaterTabsSettled.
  ///
  /// In en, this message translates to:
  /// **'Your tabs are settled'**
  String get payLaterTabsSettled;

  /// No description provided for @payLaterNextSettleUp.
  ///
  /// In en, this message translates to:
  /// **'Next settle-up {when}'**
  String payLaterNextSettleUp(String when);

  /// No description provided for @payLaterHomeOwedSpoken.
  ///
  /// In en, this message translates to:
  /// **'Pay later, owed {amount}'**
  String payLaterHomeOwedSpoken(String amount);

  /// No description provided for @payLaterYouOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe'**
  String get payLaterYouOwe;

  /// No description provided for @payLaterPurchase.
  ///
  /// In en, this message translates to:
  /// **'Purchase'**
  String get payLaterPurchase;

  /// No description provided for @payLaterCouldntLoadTabs.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your tabs.'**
  String get payLaterCouldntLoadTabs;

  /// No description provided for @payLaterLoadingTabs.
  ///
  /// In en, this message translates to:
  /// **'Loading tabs'**
  String get payLaterLoadingTabs;

  /// No description provided for @payLaterSelectorEmpty.
  ///
  /// In en, this message translates to:
  /// **'A tab keeps track of what you owe a place that lets you pay later.'**
  String get payLaterSelectorEmpty;

  /// No description provided for @payLaterCreateFirstTab.
  ///
  /// In en, this message translates to:
  /// **'Create your first tab'**
  String get payLaterCreateFirstTab;

  /// No description provided for @payLaterTab.
  ///
  /// In en, this message translates to:
  /// **'Tab'**
  String get payLaterTab;

  /// No description provided for @payLaterTabInCurrency.
  ///
  /// In en, this message translates to:
  /// **'{tab} · In {currency}'**
  String payLaterTabInCurrency(String tab, String currency);

  /// No description provided for @payLaterCouldntSettle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t settle up. Try again.'**
  String get payLaterCouldntSettle;

  /// No description provided for @payLaterCouldntUndo.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t undo. Try again.'**
  String get payLaterCouldntUndo;

  /// No description provided for @payLaterSentences.
  ///
  /// In en, this message translates to:
  /// **'{first}. {second}'**
  String payLaterSentences(String first, String second);

  /// No description provided for @payLaterKindArchived.
  ///
  /// In en, this message translates to:
  /// **'{kind}, archived'**
  String payLaterKindArchived(String kind);

  /// No description provided for @payLaterNothingOwedIn.
  ///
  /// In en, this message translates to:
  /// **'Nothing owed in {currency}'**
  String payLaterNothingOwedIn(String currency);

  /// No description provided for @payLaterOwedAfter.
  ///
  /// In en, this message translates to:
  /// **'Owed after: {amount}'**
  String payLaterOwedAfter(String amount);

  /// No description provided for @payLaterInCreditAfter.
  ///
  /// In en, this message translates to:
  /// **'In credit after: {amount}'**
  String payLaterInCreditAfter(String amount);

  /// No description provided for @payLaterTabUnarchived.
  ///
  /// In en, this message translates to:
  /// **'{tab} unarchived'**
  String payLaterTabUnarchived(String tab);

  /// No description provided for @payLaterCouldntUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t unarchive the tab. Try again.'**
  String get payLaterCouldntUnarchive;

  /// No description provided for @payLaterTabNotFound.
  ///
  /// In en, this message translates to:
  /// **'Tab not found'**
  String get payLaterTabNotFound;

  /// No description provided for @payLaterMayBeDeleted.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted.'**
  String get payLaterMayBeDeleted;

  /// No description provided for @payLaterBackToPayLater.
  ///
  /// In en, this message translates to:
  /// **'Back to Pay later'**
  String get payLaterBackToPayLater;

  /// No description provided for @payLaterEditTab.
  ///
  /// In en, this message translates to:
  /// **'Edit tab'**
  String get payLaterEditTab;

  /// No description provided for @payLaterMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get payLaterMore;

  /// No description provided for @payLaterUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get payLaterUnarchive;

  /// No description provided for @payLaterArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get payLaterArchive;

  /// No description provided for @payLaterDeleteTab.
  ///
  /// In en, this message translates to:
  /// **'Delete tab'**
  String get payLaterDeleteTab;

  /// No description provided for @payLaterSettleDatePassed.
  ///
  /// In en, this message translates to:
  /// **'The last settle-up date has passed. Purchases since then aren\'t part of any settle-up until you pick the next date.'**
  String get payLaterSettleDatePassed;

  /// No description provided for @payLaterSetDate.
  ///
  /// In en, this message translates to:
  /// **'Set date'**
  String get payLaterSetDate;

  /// No description provided for @payLaterArchivedOwes.
  ///
  /// In en, this message translates to:
  /// **'This tab is archived but still owes money. It counts in your totals until settled.'**
  String get payLaterArchivedOwes;

  /// No description provided for @payLaterArchivedCredit.
  ///
  /// In en, this message translates to:
  /// **'This tab is archived but holds credit.'**
  String get payLaterArchivedCredit;

  /// No description provided for @payLaterArchivedNoPurchases.
  ///
  /// In en, this message translates to:
  /// **'Archived tabs can\'t take new purchases.'**
  String get payLaterArchivedNoPurchases;

  /// No description provided for @payLaterAddToTab.
  ///
  /// In en, this message translates to:
  /// **'Add to tab'**
  String get payLaterAddToTab;

  /// No description provided for @payLaterRecordPartPayment.
  ///
  /// In en, this message translates to:
  /// **'Record a part payment'**
  String get payLaterRecordPartPayment;

  /// No description provided for @payLaterPaymentOf.
  ///
  /// In en, this message translates to:
  /// **'Payment of {amount}'**
  String payLaterPaymentOf(String amount);

  /// No description provided for @payLaterPaidOn.
  ///
  /// In en, this message translates to:
  /// **'Paid {day}'**
  String payLaterPaidOn(String day);

  /// No description provided for @payLaterEditPayment.
  ///
  /// In en, this message translates to:
  /// **'Edit payment'**
  String get payLaterEditPayment;

  /// No description provided for @payLaterDeletePayment.
  ///
  /// In en, this message translates to:
  /// **'Delete payment'**
  String get payLaterDeletePayment;

  /// No description provided for @payLaterDeletePaymentTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this payment?'**
  String get payLaterDeletePaymentTitle;

  /// No description provided for @payLaterOwedAgain.
  ///
  /// In en, this message translates to:
  /// **'{amount} will be owed again on {tab}.'**
  String payLaterOwedAgain(String amount, String tab);

  /// No description provided for @payLaterNothingOwedAgain.
  ///
  /// In en, this message translates to:
  /// **'Nothing will be owed again.'**
  String get payLaterNothingOwedAgain;

  /// No description provided for @payLaterCreditGoesDown.
  ///
  /// In en, this message translates to:
  /// **'{tab}\'s credit goes down by {amount}.'**
  String payLaterCreditGoesDown(String tab, String amount);

  /// No description provided for @payLaterStillOwes.
  ///
  /// In en, this message translates to:
  /// **'{tab} still owes {amount}. Settle it first, then archive it.'**
  String payLaterStillOwes(String tab, String amount);

  /// No description provided for @payLaterHoldsCredit.
  ///
  /// In en, this message translates to:
  /// **'{tab} holds {amount} in credit. Add a purchase to use it, or lower the payment that left it, then archive the tab.'**
  String payLaterHoldsCredit(String tab, String amount);

  /// No description provided for @payLaterCantArchiveYet.
  ///
  /// In en, this message translates to:
  /// **'Can\'t archive yet'**
  String get payLaterCantArchiveYet;

  /// No description provided for @payLaterDeleteTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this tab?'**
  String get payLaterDeleteTabTitle;

  /// No description provided for @payLaterDeleteTabBody.
  ///
  /// In en, this message translates to:
  /// **'\"{tab}\" has no purchases or payments, so nothing else changes.'**
  String payLaterDeleteTabBody(String tab);

  /// No description provided for @payLaterOwedWord.
  ///
  /// In en, this message translates to:
  /// **'owed'**
  String get payLaterOwedWord;

  /// No description provided for @payLaterInCreditWord.
  ///
  /// In en, this message translates to:
  /// **'in credit'**
  String get payLaterInCreditWord;

  /// No description provided for @payLaterCouldntOpenTab.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this tab.'**
  String get payLaterCouldntOpenTab;

  /// No description provided for @payLaterDiscardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get payLaterDiscardChanges;

  /// No description provided for @payLaterDiscardPayment.
  ///
  /// In en, this message translates to:
  /// **'Discard this payment?'**
  String get payLaterDiscardPayment;

  /// No description provided for @payLaterChangesNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Your changes haven\'t been saved.'**
  String get payLaterChangesNotSaved;

  /// No description provided for @payLaterEnteredNotSaved.
  ///
  /// In en, this message translates to:
  /// **'What you entered hasn\'t been saved.'**
  String get payLaterEnteredNotSaved;

  /// No description provided for @payLaterEnterAmountAboveZero.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero.'**
  String get payLaterEnterAmountAboveZero;

  /// No description provided for @payLaterPaymentUpTo.
  ///
  /// In en, this message translates to:
  /// **'This payment can be up to {amount}.'**
  String payLaterPaymentUpTo(String amount);

  /// No description provided for @payLaterYouOweOnTab.
  ///
  /// In en, this message translates to:
  /// **'You owe {amount} on this tab.'**
  String payLaterYouOweOnTab(String amount);

  /// No description provided for @payLaterPaidOnHelp.
  ///
  /// In en, this message translates to:
  /// **'Paid on'**
  String get payLaterPaidOnHelp;

  /// No description provided for @payLaterPaymentUpdated.
  ///
  /// In en, this message translates to:
  /// **'Payment updated'**
  String get payLaterPaymentUpdated;

  /// No description provided for @payLaterTabSettled.
  ///
  /// In en, this message translates to:
  /// **'Tab settled'**
  String get payLaterTabSettled;

  /// No description provided for @payLaterPaymentRecorded.
  ///
  /// In en, this message translates to:
  /// **'Payment recorded'**
  String get payLaterPaymentRecorded;

  /// No description provided for @payLaterCouldntSavePayment.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the payment. Try again.'**
  String get payLaterCouldntSavePayment;

  /// No description provided for @payLaterCouldntRecordPayment.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t record the payment. Try again.'**
  String get payLaterCouldntRecordPayment;

  /// No description provided for @payLaterRecordPayment.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get payLaterRecordPayment;

  /// No description provided for @payLaterTabYouOwe.
  ///
  /// In en, this message translates to:
  /// **'{tab} · You owe {amount}'**
  String payLaterTabYouOwe(String tab, String amount);

  /// No description provided for @payLaterPaidToday.
  ///
  /// In en, this message translates to:
  /// **'Paid today'**
  String get payLaterPaidToday;

  /// No description provided for @payLaterNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get payLaterNoteOptional;

  /// No description provided for @payLaterChooseWhatThisPays.
  ///
  /// In en, this message translates to:
  /// **'Choose what this pays'**
  String get payLaterChooseWhatThisPays;

  /// No description provided for @payLaterOldestFirst.
  ///
  /// In en, this message translates to:
  /// **'Otherwise the oldest purchases are paid first'**
  String get payLaterOldestFirst;

  /// No description provided for @payLaterChosen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} chosen} other{{count} chosen}}'**
  String payLaterChosen(int count);

  /// No description provided for @payLaterSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get payLaterSaveChanges;

  /// No description provided for @payLaterDayOwes.
  ///
  /// In en, this message translates to:
  /// **'{day} · owes {amount}'**
  String payLaterDayOwes(String day, String amount);

  /// No description provided for @payLaterChargeLink.
  ///
  /// In en, this message translates to:
  /// **'Total is different?'**
  String get payLaterChargeLink;

  /// No description provided for @payLaterChargeTitle.
  ///
  /// In en, this message translates to:
  /// **'Check the total'**
  String get payLaterChargeTitle;

  /// No description provided for @payLaterChargeFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'What they say you owe'**
  String get payLaterChargeFieldLabel;

  /// No description provided for @payLaterChargeThisTab.
  ///
  /// In en, this message translates to:
  /// **'This tab {amount}'**
  String payLaterChargeThisTab(String amount);

  /// No description provided for @payLaterChargeDifference.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get payLaterChargeDifference;

  /// No description provided for @payLaterChargeEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Type the total they gave you.'**
  String get payLaterChargeEmptyHint;

  /// No description provided for @payLaterChargeAddDifference.
  ///
  /// In en, this message translates to:
  /// **'Add the difference'**
  String get payLaterChargeAddDifference;

  /// No description provided for @payLaterChargeCounted.
  ///
  /// In en, this message translates to:
  /// **'Counted as {category} spending {day}.'**
  String payLaterChargeCounted(String category, String day);

  /// No description provided for @payLaterChargeOnDay.
  ///
  /// In en, this message translates to:
  /// **'on {day}'**
  String payLaterChargeOnDay(String day);

  /// No description provided for @payLaterChargeChangeDate.
  ///
  /// In en, this message translates to:
  /// **'Change the date'**
  String get payLaterChargeChangeDate;

  /// No description provided for @payLaterChargeDateHelp.
  ///
  /// In en, this message translates to:
  /// **'Charged on'**
  String get payLaterChargeDateHelp;

  /// No description provided for @payLaterChargeAlreadyOver.
  ///
  /// In en, this message translates to:
  /// **'You\'re already over today: {before} becomes {after}.'**
  String payLaterChargeAlreadyOver(String before, String after);

  /// No description provided for @payLaterChargeGoesOver.
  ///
  /// In en, this message translates to:
  /// **'Left today goes to {zero}, and you\'re {over} over today.'**
  String payLaterChargeGoesOver(String zero, String over);

  /// No description provided for @payLaterChargeLeftToday.
  ///
  /// In en, this message translates to:
  /// **'Left today goes from {before} to {after}.'**
  String payLaterChargeLeftToday(String before, String after);

  /// No description provided for @payLaterChargeNoBudget.
  ///
  /// In en, this message translates to:
  /// **'This charge needs a budget in the same currency as the tab.'**
  String get payLaterChargeNoBudget;

  /// No description provided for @payLaterChargeReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'What\'s it for? (optional)'**
  String get payLaterChargeReasonLabel;

  /// No description provided for @payLaterChargeDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get payLaterChargeDelivery;

  /// No description provided for @payLaterChargeService.
  ///
  /// In en, this message translates to:
  /// **'Service charge'**
  String get payLaterChargeService;

  /// No description provided for @payLaterChargeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get payLaterChargeOther;

  /// No description provided for @payLaterChargeExtra.
  ///
  /// In en, this message translates to:
  /// **'Extra charge'**
  String get payLaterChargeExtra;

  /// No description provided for @payLaterChargeAdd.
  ///
  /// In en, this message translates to:
  /// **'Add {amount} charge'**
  String payLaterChargeAdd(String amount);

  /// No description provided for @payLaterChargeAddAndSettle.
  ///
  /// In en, this message translates to:
  /// **'Add and settle up {total}'**
  String payLaterChargeAddAndSettle(String total);

  /// No description provided for @payLaterChargeBigWarning.
  ///
  /// In en, this message translates to:
  /// **'That\'s more than double the tab. Check the total.'**
  String get payLaterChargeBigWarning;

  /// No description provided for @payLaterChargeTotalIsRight.
  ///
  /// In en, this message translates to:
  /// **'The total is right'**
  String get payLaterChargeTotalIsRight;

  /// No description provided for @payLaterChargeCheckAmount.
  ///
  /// In en, this message translates to:
  /// **'Check the amount'**
  String get payLaterChargeCheckAmount;

  /// No description provided for @payLaterChargeBigChecked.
  ///
  /// In en, this message translates to:
  /// **'More than double the tab. You\'ve checked it.'**
  String get payLaterChargeBigChecked;

  /// No description provided for @payLaterChargeLess.
  ///
  /// In en, this message translates to:
  /// **'{amount} less than the tab. A purchase may be wrong, or a payment wasn\'t recorded. Tap the wrong one to fix it.'**
  String payLaterChargeLess(String amount);

  /// No description provided for @payLaterChargeShowPurchases.
  ///
  /// In en, this message translates to:
  /// **'Show the purchases'**
  String get payLaterChargeShowPurchases;

  /// No description provided for @payLaterChargeRecordPayment.
  ///
  /// In en, this message translates to:
  /// **'Record a {amount} payment'**
  String payLaterChargeRecordPayment(String amount);

  /// No description provided for @payLaterChargeKeepAsIs.
  ///
  /// In en, this message translates to:
  /// **'Keep the tab as it is'**
  String get payLaterChargeKeepAsIs;

  /// No description provided for @payLaterChargeSame.
  ///
  /// In en, this message translates to:
  /// **'Same as the tab. Nothing to change.'**
  String get payLaterChargeSame;

  /// No description provided for @payLaterChargeAdding.
  ///
  /// In en, this message translates to:
  /// **'Adding…'**
  String get payLaterChargeAdding;

  /// No description provided for @payLaterChargeSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add the charge. The tab hasn\'t changed. Try again.'**
  String get payLaterChargeSaveFailed;

  /// No description provided for @payLaterChargeAdded.
  ///
  /// In en, this message translates to:
  /// **'{note} added. {tab} now owes {owed}.'**
  String payLaterChargeAdded(String note, String tab, String owed);

  /// No description provided for @payLaterChargeAddedAndSettled.
  ///
  /// In en, this message translates to:
  /// **'{note} added and {tab} settled: {paid}. Undo takes back both.'**
  String payLaterChargeAddedAndSettled(String note, String tab, String paid);

  /// No description provided for @payLaterChargeSettleFailed.
  ///
  /// In en, this message translates to:
  /// **'{note} added, but settling up didn\'t work. Try Settle up again.'**
  String payLaterChargeSettleFailed(String note);

  /// No description provided for @payLaterChargeBridge.
  ///
  /// In en, this message translates to:
  /// **'{extra} more than this tab. If something was added, add it as a charge first.'**
  String payLaterChargeBridge(String extra);

  /// No description provided for @payLaterChargePayOnly.
  ///
  /// In en, this message translates to:
  /// **'Pay {owed} only'**
  String payLaterChargePayOnly(String owed);

  /// No description provided for @payLaterNoTabsYet.
  ///
  /// In en, this message translates to:
  /// **'No tabs yet'**
  String get payLaterNoTabsYet;

  /// No description provided for @payLaterEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A tab keeps track of what you owe a place that lets you pay later, like a cafeteria or a corner shop.'**
  String get payLaterEmptyBody;

  /// No description provided for @payLaterCreateTab.
  ///
  /// In en, this message translates to:
  /// **'Create a tab'**
  String get payLaterCreateTab;

  /// No description provided for @payLaterArchivedHasBalance.
  ///
  /// In en, this message translates to:
  /// **'Archived, has a balance'**
  String get payLaterArchivedHasBalance;

  /// No description provided for @payLaterArchivedTabs.
  ///
  /// In en, this message translates to:
  /// **'Archived tabs'**
  String get payLaterArchivedTabs;

  /// No description provided for @payLaterArchivedNothingOwed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} tab with nothing owed} other{{count} tabs with nothing owed}}'**
  String payLaterArchivedNothingOwed(int count);

  /// No description provided for @payLaterArchivedStillOwe.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} is archived but still owes money. It counts in your totals until settled.} other{{names} are archived but still owe money. They count in your totals until settled.}}'**
  String payLaterArchivedStillOwe(int count, String names);

  /// No description provided for @payLaterArchivedHoldCredit.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{names} is archived but holds credit, so it stays listed here.} other{{names} are archived but hold credit, so they stay listed here.}}'**
  String payLaterArchivedHoldCredit(int count, String names);

  /// No description provided for @payLaterNamesTwo.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String payLaterNamesTwo(String first, String second);

  /// No description provided for @payLaterLoadingYourTabs.
  ///
  /// In en, this message translates to:
  /// **'Loading your tabs'**
  String get payLaterLoadingYourTabs;

  /// No description provided for @payLaterWhenAskedSub.
  ///
  /// In en, this message translates to:
  /// **'No settle-up day, never overdue'**
  String get payLaterWhenAskedSub;

  /// No description provided for @payLaterMoreSubNew.
  ///
  /// In en, this message translates to:
  /// **'Other days, another day of the month, or dates you pick'**
  String get payLaterMoreSubNew;

  /// No description provided for @payLaterMoreSubEdit.
  ///
  /// In en, this message translates to:
  /// **'Other days or dates you pick'**
  String get payLaterMoreSubEdit;

  /// No description provided for @payLaterMoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get payLaterMoreTitle;

  /// No description provided for @payLaterSectionSub.
  ///
  /// In en, this message translates to:
  /// **'Each date is when something bought today is due.'**
  String get payLaterSectionSub;

  /// No description provided for @payLaterRhythmWhenAsked.
  ///
  /// In en, this message translates to:
  /// **'When asked'**
  String get payLaterRhythmWhenAsked;

  /// No description provided for @payLaterRhythmEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get payLaterRhythmEveryDay;

  /// No description provided for @payLaterRhythmEveryWeek.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get payLaterRhythmEveryWeek;

  /// No description provided for @payLaterRhythmEveryDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every {count} day} other{Every {count} days}}'**
  String payLaterRhythmEveryDays(int count);

  /// No description provided for @payLaterRhythmMonthlyOn.
  ///
  /// In en, this message translates to:
  /// **'Every month on the {ordinal}'**
  String payLaterRhythmMonthlyOn(String ordinal);

  /// No description provided for @payLaterRhythmManual.
  ///
  /// In en, this message translates to:
  /// **'On a date you pick'**
  String get payLaterRhythmManual;

  /// No description provided for @payLaterUseThisDate.
  ///
  /// In en, this message translates to:
  /// **'Use this date'**
  String get payLaterUseThisDate;

  /// No description provided for @payLaterUseRhythm.
  ///
  /// In en, this message translates to:
  /// **'Use {rhythm}'**
  String payLaterUseRhythm(String rhythm);

  /// No description provided for @payLaterOverdueUpTo.
  ///
  /// In en, this message translates to:
  /// **'Purchases up to {to} would be overdue since {since}.'**
  String payLaterOverdueUpTo(String to, String since);

  /// No description provided for @payLaterOverdueOn.
  ///
  /// In en, this message translates to:
  /// **'Purchases on {to} would be overdue since {since}.'**
  String payLaterOverdueOn(String to, String since);

  /// No description provided for @payLaterOverdueFromTo.
  ///
  /// In en, this message translates to:
  /// **'Purchases from {from} to {to} would be overdue since {since}.'**
  String payLaterOverdueFromTo(String from, String to, String since);

  /// No description provided for @payLaterOffsetOnTheDay.
  ///
  /// In en, this message translates to:
  /// **'on the day'**
  String get payLaterOffsetOnTheDay;

  /// No description provided for @payLaterOffsetDayBefore.
  ///
  /// In en, this message translates to:
  /// **'the day before'**
  String get payLaterOffsetDayBefore;

  /// No description provided for @payLaterOffsetWeekBefore.
  ///
  /// In en, this message translates to:
  /// **'a week before'**
  String get payLaterOffsetWeekBefore;

  /// No description provided for @payLaterOffsetDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day before} other{{count} days before}}'**
  String payLaterOffsetDaysBefore(int count);

  /// No description provided for @payLaterOffsetLabelOnTheDay.
  ///
  /// In en, this message translates to:
  /// **'On the day'**
  String get payLaterOffsetLabelOnTheDay;

  /// No description provided for @payLaterOffsetLabelDayBefore.
  ///
  /// In en, this message translates to:
  /// **'1 day before'**
  String get payLaterOffsetLabelDayBefore;

  /// No description provided for @payLaterOffsetLabelWeekBefore.
  ///
  /// In en, this message translates to:
  /// **'1 week before'**
  String get payLaterOffsetLabelWeekBefore;

  /// No description provided for @payLaterOffsetLabelDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day before} other{{count} days before}}'**
  String payLaterOffsetLabelDaysBefore(int count);

  /// No description provided for @payLaterDiscardTab.
  ///
  /// In en, this message translates to:
  /// **'Discard this tab?'**
  String get payLaterDiscardTab;

  /// No description provided for @payLaterTabSaved.
  ///
  /// In en, this message translates to:
  /// **'Tab saved'**
  String get payLaterTabSaved;

  /// No description provided for @payLaterTabAdded.
  ///
  /// In en, this message translates to:
  /// **'Tab added'**
  String get payLaterTabAdded;

  /// No description provided for @payLaterNoSettleDateSet.
  ///
  /// In en, this message translates to:
  /// **'No settle-up date set'**
  String get payLaterNoSettleDateSet;

  /// No description provided for @payLaterNextWhen.
  ///
  /// In en, this message translates to:
  /// **'Next: {when}'**
  String payLaterNextWhen(String when);

  /// No description provided for @payLaterAsNow.
  ///
  /// In en, this message translates to:
  /// **'{text}, as now'**
  String payLaterAsNow(String text);

  /// No description provided for @payLaterNoReminderWhenAsked.
  ///
  /// In en, this message translates to:
  /// **'No settle-up day, so nothing to remind you about.'**
  String get payLaterNoReminderWhenAsked;

  /// No description provided for @payLaterPickDateForReminder.
  ///
  /// In en, this message translates to:
  /// **'Pick a settle-up date under Something else to get a reminder.'**
  String get payLaterPickDateForReminder;

  /// No description provided for @payLaterBeforeSettleDay.
  ///
  /// In en, this message translates to:
  /// **'Before the settle-up day'**
  String get payLaterBeforeSettleDay;

  /// No description provided for @payLaterReminderSub.
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}, {offset}'**
  String payLaterReminderSub(String day, String time, String offset);

  /// No description provided for @payLaterNoDefaultCategory.
  ///
  /// In en, this message translates to:
  /// **'no default category'**
  String get payLaterNoDefaultCategory;

  /// No description provided for @payLaterNewPurchasesGoTo.
  ///
  /// In en, this message translates to:
  /// **'new purchases go to {category}'**
  String payLaterNewPurchasesGoTo(String category);

  /// No description provided for @payLaterNoContact.
  ///
  /// In en, this message translates to:
  /// **'no contact'**
  String get payLaterNoContact;

  /// No description provided for @payLaterContactSaved.
  ///
  /// In en, this message translates to:
  /// **'contact saved'**
  String get payLaterContactSaved;

  /// No description provided for @payLaterNoteSaved.
  ///
  /// In en, this message translates to:
  /// **'note saved'**
  String get payLaterNoteSaved;

  /// No description provided for @payLaterFixedPurchases.
  ///
  /// In en, this message translates to:
  /// **'Fixed: this tab has purchases.'**
  String get payLaterFixedPurchases;

  /// No description provided for @payLaterFixedPayments.
  ///
  /// In en, this message translates to:
  /// **'Fixed: this tab has payments.'**
  String get payLaterFixedPayments;

  /// No description provided for @payLaterFixedBoth.
  ///
  /// In en, this message translates to:
  /// **'Fixed: this tab has purchases and payments.'**
  String get payLaterFixedBoth;

  /// No description provided for @payLaterNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a name of 1 to 100 characters.'**
  String get payLaterNameError;

  /// No description provided for @payLaterCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get payLaterCurrency;

  /// No description provided for @payLaterCurrencyFixedOnce.
  ///
  /// In en, this message translates to:
  /// **'Fixed once the tab has purchases or payments.'**
  String get payLaterCurrencyFixedOnce;

  /// No description provided for @payLaterTabName.
  ///
  /// In en, this message translates to:
  /// **'Tab name'**
  String get payLaterTabName;

  /// No description provided for @payLaterTabNameHint.
  ///
  /// In en, this message translates to:
  /// **'Office canteen, corner shop, a friend…'**
  String get payLaterTabNameHint;

  /// No description provided for @payLaterType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get payLaterType;

  /// No description provided for @payLaterMoreFold.
  ///
  /// In en, this message translates to:
  /// **'Contact, note and defaults'**
  String get payLaterMoreFold;

  /// No description provided for @payLaterAddTab.
  ///
  /// In en, this message translates to:
  /// **'Add tab'**
  String get payLaterAddTab;

  /// No description provided for @payLaterNewPurchasesGoToLabel.
  ///
  /// In en, this message translates to:
  /// **'New purchases go to'**
  String get payLaterNewPurchasesGoToLabel;

  /// No description provided for @payLaterNoDefaultCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'No default category'**
  String get payLaterNoDefaultCategoryLabel;

  /// No description provided for @payLaterContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get payLaterContact;

  /// No description provided for @payLaterContactHint.
  ///
  /// In en, this message translates to:
  /// **'Phone, person or place'**
  String get payLaterContactHint;

  /// No description provided for @payLaterNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get payLaterNote;

  /// No description provided for @payLaterReminderComes.
  ///
  /// In en, this message translates to:
  /// **'Reminder comes'**
  String get payLaterReminderComes;

  /// No description provided for @payLaterKindEveryFewDays.
  ///
  /// In en, this message translates to:
  /// **'Every few days'**
  String get payLaterKindEveryFewDays;

  /// No description provided for @payLaterKindMonthDay.
  ///
  /// In en, this message translates to:
  /// **'A day each month'**
  String get payLaterKindMonthDay;

  /// No description provided for @payLaterKindPickDates.
  ///
  /// In en, this message translates to:
  /// **'Dates I pick'**
  String get payLaterKindPickDates;

  /// No description provided for @payLaterKindOfRhythm.
  ///
  /// In en, this message translates to:
  /// **'Kind of rhythm'**
  String get payLaterKindOfRhythm;

  /// No description provided for @payLaterUse.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get payLaterUse;

  /// No description provided for @payLaterDaysError.
  ///
  /// In en, this message translates to:
  /// **'Enter a number of days from 1 to 365.'**
  String get payLaterDaysError;

  /// No description provided for @payLaterEvery.
  ///
  /// In en, this message translates to:
  /// **'Every'**
  String get payLaterEvery;

  /// No description provided for @payLaterDaysSuffix.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get payLaterDaysSuffix;

  /// No description provided for @payLaterStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get payLaterStarting;

  /// No description provided for @payLaterMonthDayError.
  ///
  /// In en, this message translates to:
  /// **'Choose a day of the month from 1 to 31.'**
  String get payLaterMonthDayError;

  /// No description provided for @payLaterDayOfMonth.
  ///
  /// In en, this message translates to:
  /// **'Day of the month'**
  String get payLaterDayOfMonth;

  /// No description provided for @payLaterSettleDate.
  ///
  /// In en, this message translates to:
  /// **'Settle-up date'**
  String get payLaterSettleDate;

  /// No description provided for @payLaterPickADate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get payLaterPickADate;

  /// No description provided for @payLaterHintDays.
  ///
  /// In en, this message translates to:
  /// **'From 1 to 365.'**
  String get payLaterHintDays;

  /// No description provided for @payLaterHintMonth.
  ///
  /// In en, this message translates to:
  /// **'From 1 to 31. Days 29 to 31 fall on the last day of shorter months.'**
  String get payLaterHintMonth;

  /// No description provided for @payLaterHintPick.
  ///
  /// In en, this message translates to:
  /// **'Nothing repeats: you pick each settle-up date.'**
  String get payLaterHintPick;

  /// No description provided for @payLaterHintNext.
  ///
  /// In en, this message translates to:
  /// **'{lead} Next settle-up: '**
  String payLaterHintNext(String lead);

  /// No description provided for @payLaterHintThen.
  ///
  /// In en, this message translates to:
  /// **', then {day}'**
  String payLaterHintThen(String day);

  /// No description provided for @payLaterHintJoins.
  ///
  /// In en, this message translates to:
  /// **'. It joins the list as “{rhythm}”, selected.'**
  String payLaterHintJoins(String rhythm);

  /// No description provided for @payLaterPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview: {name}, {kind}. {title}, {sub}'**
  String payLaterPreview(String name, String kind, String title, String sub);

  /// No description provided for @payLaterPreviewValue.
  ///
  /// In en, this message translates to:
  /// **'Preview: {name}, {kind}. {title}, {sub}, {value}'**
  String payLaterPreviewValue(
    String name,
    String kind,
    String title,
    String sub,
    String value,
  );

  /// No description provided for @payLaterRemindMe.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get payLaterRemindMe;

  /// No description provided for @payLaterImpactCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check this purchase\'s payments. Try again.'**
  String get payLaterImpactCheckFailed;

  /// No description provided for @payLaterImpactDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the expense. Try again.'**
  String get payLaterImpactDeleteFailed;

  /// No description provided for @payLaterImpactSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save your changes. Try again.'**
  String get payLaterImpactSaveFailed;

  /// No description provided for @payLaterImpactDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this purchase?'**
  String get payLaterImpactDeleteTitle;

  /// No description provided for @payLaterImpactSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Save this change?'**
  String get payLaterImpactSaveTitle;

  /// No description provided for @payLaterImpactPaid.
  ///
  /// In en, this message translates to:
  /// **'{amount} already paid on this purchase'**
  String payLaterImpactPaid(String amount);

  /// No description provided for @payLaterImpactStays.
  ///
  /// In en, this message translates to:
  /// **'{amount} stays paid'**
  String payLaterImpactStays(String amount);

  /// No description provided for @payLaterImpactKeepCredit.
  ///
  /// In en, this message translates to:
  /// **'{paid}: {stays}, and {amount} will stay on the tab as credit.'**
  String payLaterImpactKeepCredit(String paid, String stays, String amount);

  /// No description provided for @payLaterImpactKeepMove.
  ///
  /// In en, this message translates to:
  /// **'{paid}: {stays}, and {amount} will go towards {towards}.'**
  String payLaterImpactKeepMove(
    String paid,
    String stays,
    String amount,
    String towards,
  );

  /// No description provided for @payLaterImpactKeepMoveCredit.
  ///
  /// In en, this message translates to:
  /// **'{paid}: {stays}, {moved} will go towards {towards}, and {credit} will stay on the tab as credit.'**
  String payLaterImpactKeepMoveCredit(
    String paid,
    String stays,
    String moved,
    String towards,
    String credit,
  );

  /// No description provided for @payLaterImpactCreditOnly.
  ///
  /// In en, this message translates to:
  /// **'{paid} will stay on the tab as credit.'**
  String payLaterImpactCreditOnly(String paid);

  /// No description provided for @payLaterImpactMoveOnly.
  ///
  /// In en, this message translates to:
  /// **'{paid} will go towards {towards}.'**
  String payLaterImpactMoveOnly(String paid, String towards);

  /// No description provided for @payLaterImpactMoveCredit.
  ///
  /// In en, this message translates to:
  /// **'{paid}: {moved} will go towards {towards}, and {credit} will stay on the tab as credit.'**
  String payLaterImpactMoveCredit(
    String paid,
    String moved,
    String towards,
    String credit,
  );

  /// No description provided for @payLaterImpactNoUndo.
  ///
  /// In en, this message translates to:
  /// **'{outcome} You can\'t undo this.'**
  String payLaterImpactNoUndo(String outcome);

  /// No description provided for @payLaterTargetsMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{first} and {count} other purchase} other{{first} and {count} other purchases}}'**
  String payLaterTargetsMore(String first, int count);

  /// No description provided for @payLaterYourDayPurchases.
  ///
  /// In en, this message translates to:
  /// **'your {day} purchases'**
  String payLaterYourDayPurchases(String day);

  /// No description provided for @payLaterYourDayPurchase.
  ///
  /// In en, this message translates to:
  /// **'your {day} purchase'**
  String payLaterYourDayPurchase(String day);

  /// No description provided for @payLaterYourNotePurchases.
  ///
  /// In en, this message translates to:
  /// **'your \"{note}\" purchases on {day}'**
  String payLaterYourNotePurchases(String note, String day);

  /// No description provided for @payLaterNoteOn.
  ///
  /// In en, this message translates to:
  /// **'\"{note}\" on {day}'**
  String payLaterNoteOn(String note, String day);

  /// No description provided for @payLaterTabsStillHere.
  ///
  /// In en, this message translates to:
  /// **'Your tabs are still on this device. Try again in a moment.'**
  String get payLaterTabsStillHere;

  /// No description provided for @payLaterTabStillHere.
  ///
  /// In en, this message translates to:
  /// **'It\'s still on this device. Try again in a moment.'**
  String get payLaterTabStillHere;

  /// No description provided for @payLaterTabArchived.
  ///
  /// In en, this message translates to:
  /// **'{tab} archived'**
  String payLaterTabArchived(String tab);

  /// No description provided for @payLaterCouldntArchive.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t archive the tab. Try again.'**
  String get payLaterCouldntArchive;

  /// No description provided for @payLaterTabDeleted.
  ///
  /// In en, this message translates to:
  /// **'Tab deleted'**
  String get payLaterTabDeleted;

  /// No description provided for @payLaterCouldntDeleteTab.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the tab. Try again.'**
  String get payLaterCouldntDeleteTab;

  /// No description provided for @payLaterPaymentDeleted.
  ///
  /// In en, this message translates to:
  /// **'Payment deleted'**
  String get payLaterPaymentDeleted;

  /// No description provided for @payLaterCouldntDeletePayment.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete the payment. Try again.'**
  String get payLaterCouldntDeletePayment;

  /// No description provided for @payLaterCouldntSaveTab.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the tab. Try again.'**
  String get payLaterCouldntSaveTab;

  /// No description provided for @payLaterCouldntOpenTabTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this tab'**
  String get payLaterCouldntOpenTabTitle;

  /// No description provided for @payLaterChooseCurrency.
  ///
  /// In en, this message translates to:
  /// **'Choose a currency.'**
  String get payLaterChooseCurrency;

  /// No description provided for @payLaterSettleDateNotPast.
  ///
  /// In en, this message translates to:
  /// **'Choose a settle-up date that is today or later.'**
  String get payLaterSettleDateNotPast;

  /// No description provided for @payLaterReminderRange.
  ///
  /// In en, this message translates to:
  /// **'Choose a reminder from 0 to 7 days before.'**
  String get payLaterReminderRange;

  /// No description provided for @payLaterOtherCurrency.
  ///
  /// In en, this message translates to:
  /// **'This tab\'s figures are in another currency.'**
  String get payLaterOtherCurrency;

  /// No description provided for @payLaterCurrencyCantChange.
  ///
  /// In en, this message translates to:
  /// **'This tab already has purchases or payments, so its currency can\'t change.'**
  String get payLaterCurrencyCantChange;

  /// No description provided for @payLaterSettleBeforeArchive.
  ///
  /// In en, this message translates to:
  /// **'Settle this tab before archiving it. It still owes money or holds credit.'**
  String get payLaterSettleBeforeArchive;

  /// No description provided for @payLaterCantDeleteUsed.
  ///
  /// In en, this message translates to:
  /// **'This tab has purchases or payments, so it can\'t be deleted. Archive it instead.'**
  String get payLaterCantDeleteUsed;

  /// No description provided for @payLaterChosenNotOnTab.
  ///
  /// In en, this message translates to:
  /// **'Some chosen purchases are not on this tab.'**
  String get payLaterChosenNotOnTab;

  /// No description provided for @payLaterPaymentCantMove.
  ///
  /// In en, this message translates to:
  /// **'A payment can\'t move to another tab.'**
  String get payLaterPaymentCantMove;

  /// No description provided for @payLaterPaymentOtherTab.
  ///
  /// In en, this message translates to:
  /// **'This payment belongs to another tab.'**
  String get payLaterPaymentOtherTab;

  /// No description provided for @payLaterPaymentNotFound.
  ///
  /// In en, this message translates to:
  /// **'Payment not found'**
  String get payLaterPaymentNotFound;

  /// No description provided for @payLaterPaymentFutureDate.
  ///
  /// In en, this message translates to:
  /// **'The payment date can\'t be after today.'**
  String get payLaterPaymentFutureDate;

  /// No description provided for @payLaterMoreThanOwed.
  ///
  /// In en, this message translates to:
  /// **'That\'s more than this tab owes.'**
  String get payLaterMoreThanOwed;

  /// No description provided for @payLaterTabArchivedPickAnother.
  ///
  /// In en, this message translates to:
  /// **'This tab is archived. Pick another tab.'**
  String get payLaterTabArchivedPickAnother;

  /// No description provided for @payLaterBudgetNotFound.
  ///
  /// In en, this message translates to:
  /// **'Budget not found'**
  String get payLaterBudgetNotFound;

  /// No description provided for @payLaterTabInOtherCurrency.
  ///
  /// In en, this message translates to:
  /// **'This tab is in {currency}. Pick a budget in {currency}.'**
  String payLaterTabInOtherCurrency(String currency);

  /// No description provided for @payLaterBillNotOnTab.
  ///
  /// In en, this message translates to:
  /// **'A bill payment can\'t go on a Pay later tab.'**
  String get payLaterBillNotOnTab;

  /// No description provided for @payLaterExpenseNotFound.
  ///
  /// In en, this message translates to:
  /// **'Expense not found'**
  String get payLaterExpenseNotFound;

  /// No description provided for @payLaterReminderChannelName.
  ///
  /// In en, this message translates to:
  /// **'Pay later reminders'**
  String get payLaterReminderChannelName;

  /// No description provided for @payLaterReminderChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'Reminders before a tab\'s settle-up day'**
  String get payLaterReminderChannelDescription;

  /// No description provided for @payLaterReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Settle-up reminder'**
  String get payLaterReminderTitle;

  /// No description provided for @payLaterReminderToday.
  ///
  /// In en, this message translates to:
  /// **'{tab}: settle-up day'**
  String payLaterReminderToday(String tab);

  /// No description provided for @payLaterReminderInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{tab}: settle-up in {count} day} other{{tab}: settle-up in {count} days}}'**
  String payLaterReminderInDays(String tab, int count);

  /// No description provided for @loanNotFound.
  ///
  /// In en, this message translates to:
  /// **'This loan is no longer here.'**
  String get loanNotFound;

  /// No description provided for @loanEnterAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero.'**
  String get loanEnterAmount;

  /// No description provided for @loanNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a name of up to 100 characters.'**
  String get loanNameError;

  /// No description provided for @loanDateInFuture.
  ///
  /// In en, this message translates to:
  /// **'The date can’t be in the future.'**
  String get loanDateInFuture;

  /// No description provided for @loanDueBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'The due date can’t be before the loan.'**
  String get loanDueBeforeStart;

  /// No description provided for @loanNothingOwed.
  ///
  /// In en, this message translates to:
  /// **'Nothing is owed on this loan.'**
  String get loanNothingOwed;

  /// No description provided for @loanTooMuch.
  ///
  /// In en, this message translates to:
  /// **'Only {amount} is still owed.'**
  String loanTooMuch(String amount);

  /// No description provided for @loanBelowRepaid.
  ///
  /// In en, this message translates to:
  /// **'{amount} is already repaid or let go, so the loan can’t be less than that.'**
  String loanBelowRepaid(String amount);

  /// No description provided for @loanRepaymentBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'A repayment can’t be before the loan itself, on {date}.'**
  String loanRepaymentBeforeStart(String date);

  /// No description provided for @loanStartAfterRepayment.
  ///
  /// In en, this message translates to:
  /// **'The first repayment was on {date}, so the loan can’t be later than that.'**
  String loanStartAfterRepayment(String date);

  /// No description provided for @loanLockedByRepayments.
  ///
  /// In en, this message translates to:
  /// **'This can’t change once something was repaid.'**
  String get loanLockedByRepayments;

  /// No description provided for @loanCantDeleteRepaid.
  ///
  /// In en, this message translates to:
  /// **'This loan has repayments, so it can’t be deleted. Cancel it instead.'**
  String get loanCantDeleteRepaid;

  /// No description provided for @loanIsCancelled.
  ///
  /// In en, this message translates to:
  /// **'This loan is cancelled. Bring it back first.'**
  String get loanIsCancelled;

  /// No description provided for @loanBudgetGone.
  ///
  /// In en, this message translates to:
  /// **'That budget is no longer here.'**
  String get loanBudgetGone;

  /// No description provided for @loanBudgetCurrency.
  ///
  /// In en, this message translates to:
  /// **'{budget} uses another currency.'**
  String loanBudgetCurrency(String budget);

  /// No description provided for @loanBudgetDates.
  ///
  /// In en, this message translates to:
  /// **'{date} is outside {budget}, which runs {range}.'**
  String loanBudgetDates(String date, String budget, String range);

  /// No description provided for @loanSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save this. Try again.'**
  String get loanSaveFailed;

  /// No description provided for @budgetLoanCurrencyLocked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} loan movement in this budget is in {currency}, so its currency can\'t change.} other{{count} loan movements in this budget are in {currency}, so its currency can\'t change.}}'**
  String budgetLoanCurrencyLocked(int count, String currency);

  /// No description provided for @budgetDeleteLoansLine.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} payment for money lent or borrowed stays on its loan, no longer from a budget.} other{{count} payments for money lent or borrowed stay on their loans, no longer from a budget.}}'**
  String budgetDeleteLoansLine(int count);

  /// No description provided for @closeClosedLeft.
  ///
  /// In en, this message translates to:
  /// **'{name} closed with {amount} left'**
  String closeClosedLeft(String name, String amount);

  /// No description provided for @closeClosedShort.
  ///
  /// In en, this message translates to:
  /// **'{name} closed {amount} short'**
  String closeClosedShort(String name, String amount);

  /// No description provided for @closeResultLeft.
  ///
  /// In en, this message translates to:
  /// **'closed with {amount} left'**
  String closeResultLeft(String amount);

  /// No description provided for @closeResultShort.
  ///
  /// In en, this message translates to:
  /// **'closed {amount} short'**
  String closeResultShort(String amount);

  /// No description provided for @lineStopLoanPart.
  ///
  /// In en, this message translates to:
  /// **'pay {title} back {amount}, set aside'**
  String lineStopLoanPart(String title, String amount);

  /// No description provided for @homeReasonLoansShort.
  ///
  /// In en, this message translates to:
  /// **'After money lent and paid back, this budget is {amount} short.'**
  String homeReasonLoansShort(String amount);

  /// No description provided for @homeAmountLeftBorrowed.
  ///
  /// In en, this message translates to:
  /// **'{amount} left, with borrowed money'**
  String homeAmountLeftBorrowed(String amount);

  /// No description provided for @homePartLoans.
  ///
  /// In en, this message translates to:
  /// **'{amount} to pay back'**
  String homePartLoans(String amount);

  /// No description provided for @homeLentAndBorrowed.
  ///
  /// In en, this message translates to:
  /// **'Lent and borrowed'**
  String get homeLentAndBorrowed;

  /// No description provided for @homeToPayBack.
  ///
  /// In en, this message translates to:
  /// **'To pay back'**
  String get homeToPayBack;

  /// No description provided for @homeOpenLoan.
  ///
  /// In en, this message translates to:
  /// **'Open loan'**
  String get homeOpenLoan;

  /// No description provided for @homeLoanSub.
  ///
  /// In en, this message translates to:
  /// **'Money you borrowed. Set aside, so today’s amount already allows for it'**
  String get homeLoanSub;

  /// No description provided for @homePayBackLine.
  ///
  /// In en, this message translates to:
  /// **'Pay {title} back, {date}'**
  String homePayBackLine(String title, String date);

  /// No description provided for @notifyLoansShort.
  ///
  /// In en, this message translates to:
  /// **'{budget} is {amount} short after money lent and paid back. Nothing is free to spend today.'**
  String notifyLoansShort(String budget, String amount);

  /// No description provided for @notifyEndedLeft.
  ///
  /// In en, this message translates to:
  /// **'{name} ended with {amount} left'**
  String notifyEndedLeft(String name, String amount);

  /// No description provided for @notifyEndedShort.
  ///
  /// In en, this message translates to:
  /// **'{name} ended {amount} short'**
  String notifyEndedShort(String name, String amount);

  /// No description provided for @planTrackLent.
  ///
  /// In en, this message translates to:
  /// **'{label}, lent out {amount}'**
  String planTrackLent(String label, String amount);

  /// No description provided for @budgetLeftAtClose.
  ///
  /// In en, this message translates to:
  /// **'{amount} left at the close'**
  String budgetLeftAtClose(String amount);

  /// No description provided for @budgetShortAtClose.
  ///
  /// In en, this message translates to:
  /// **'{amount} short at the close'**
  String budgetShortAtClose(String amount);

  /// No description provided for @budgetClosedTrackShort.
  ///
  /// In en, this message translates to:
  /// **'Of {budget}: spent {spent}, then {left} short when {name} closed'**
  String budgetClosedTrackShort(
    String budget,
    String spent,
    String left,
    String name,
  );

  /// No description provided for @budgetNewEndsEarlyShort.
  ///
  /// In en, this message translates to:
  /// **'{name} ends {date}, {left} short. Anything you add today goes to {next}.'**
  String budgetNewEndsEarlyShort(
    String name,
    String date,
    String left,
    String next,
  );

  /// No description provided for @reportHandOverShort.
  ///
  /// In en, this message translates to:
  /// **'{amount} to {date}. Today’s Safe Spending is {today}, worked out from {active} alone; the {result} {ended} was short isn’t taken off.'**
  String reportHandOverShort(
    String amount,
    String date,
    String today,
    String active,
    String ended,
    String result,
  );

  /// No description provided for @reportHandOverToStartShort.
  ///
  /// In en, this message translates to:
  /// **'{amount} to {date}, {daily} a day from then. The {result} {ended} was short isn’t taken off.'**
  String reportHandOverToStartShort(
    String amount,
    String date,
    String daily,
    String ended,
    String result,
  );

  /// No description provided for @budgetRowShort.
  ///
  /// In en, this message translates to:
  /// **'short'**
  String get budgetRowShort;

  /// No description provided for @budgetRowShortSpoken.
  ///
  /// In en, this message translates to:
  /// **'{amount} short'**
  String budgetRowShortSpoken(String amount);

  /// No description provided for @settingsDataLoans.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} loan} other{{count} loans}}'**
  String settingsDataLoans(int count);

  /// No description provided for @settingsKindLoans.
  ///
  /// In en, this message translates to:
  /// **'Loans'**
  String get settingsKindLoans;

  /// No description provided for @settingsImportLoansKept.
  ///
  /// In en, this message translates to:
  /// **'{names} stayed as it was: with the file’s repayments, more would be repaid than was lent.'**
  String settingsImportLoansKept(String names);

  /// No description provided for @loansTab.
  ///
  /// In en, this message translates to:
  /// **'Loans'**
  String get loansTab;

  /// No description provided for @loansOwedToYou.
  ///
  /// In en, this message translates to:
  /// **'Owed to you'**
  String get loansOwedToYou;

  /// No description provided for @loansYouOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe'**
  String get loansYouOwe;

  /// No description provided for @loansOfLent.
  ///
  /// In en, this message translates to:
  /// **'of {amount} lent'**
  String loansOfLent(String amount);

  /// No description provided for @loansOfBorrowed.
  ///
  /// In en, this message translates to:
  /// **'of {amount} borrowed'**
  String loansOfBorrowed(String amount);

  /// No description provided for @loansOverdueAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} overdue'**
  String loansOverdueAmount(String amount);

  /// No description provided for @loansNext.
  ///
  /// In en, this message translates to:
  /// **'Next {day}'**
  String loansNext(String day);

  /// No description provided for @loansNextToday.
  ///
  /// In en, this message translates to:
  /// **'Next is today'**
  String get loansNextToday;

  /// No description provided for @loansNothingSoon.
  ///
  /// In en, this message translates to:
  /// **'Nothing due soon'**
  String get loansNothingSoon;

  /// No description provided for @loansWhichSide.
  ///
  /// In en, this message translates to:
  /// **'Money lent or borrowed'**
  String get loansWhichSide;

  /// No description provided for @loansMoneyLent.
  ///
  /// In en, this message translates to:
  /// **'Money lent'**
  String get loansMoneyLent;

  /// No description provided for @loansMoneyBorrowed.
  ///
  /// In en, this message translates to:
  /// **'Money borrowed'**
  String get loansMoneyBorrowed;

  /// No description provided for @loansLend.
  ///
  /// In en, this message translates to:
  /// **'Lend'**
  String get loansLend;

  /// No description provided for @loansBorrow.
  ///
  /// In en, this message translates to:
  /// **'Borrow'**
  String get loansBorrow;

  /// No description provided for @loansAnd.
  ///
  /// In en, this message translates to:
  /// **'{first} and {second}'**
  String loansAnd(String first, String second);

  /// No description provided for @loansFilterShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get loansFilterShow;

  /// No description provided for @loansFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get loansFilterAll;

  /// No description provided for @loansFilterActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get loansFilterActive;

  /// No description provided for @loansFilterOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get loansFilterOverdue;

  /// No description provided for @loansFilterSettled.
  ///
  /// In en, this message translates to:
  /// **'Settled'**
  String get loansFilterSettled;

  /// No description provided for @loansFilterSpoken.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{filter}, {count} loan} other{{filter}, {count} loans}}'**
  String loansFilterSpoken(int count, String filter);

  /// No description provided for @loanLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String loanLeft(String amount);

  /// No description provided for @loanRepaidAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} repaid'**
  String loanRepaidAmount(String amount);

  /// No description provided for @loanLetGoAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} let go'**
  String loanLetGoAmount(String amount);

  /// No description provided for @loanNotCounted.
  ///
  /// In en, this message translates to:
  /// **'not counted'**
  String get loanNotCounted;

  /// No description provided for @loanDaysLate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day late} other{{count} days late}}'**
  String loanDaysLate(int count);

  /// No description provided for @loanLateDue.
  ///
  /// In en, this message translates to:
  /// **'{late}, due {day}'**
  String loanLateDue(String late, String day);

  /// No description provided for @loanDueInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Due {day}, in {count} day} other{Due {day}, in {count} days}}'**
  String loanDueInDays(int count, String day);

  /// No description provided for @loanDue.
  ///
  /// In en, this message translates to:
  /// **'Due {day}'**
  String loanDue(String day);

  /// No description provided for @loanDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get loanDueToday;

  /// No description provided for @loanAlsoSetAside.
  ///
  /// In en, this message translates to:
  /// **'{due} · set aside'**
  String loanAlsoSetAside(String due);

  /// No description provided for @loanNoDueDate.
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get loanNoDueDate;

  /// No description provided for @loanSettledOn.
  ///
  /// In en, this message translates to:
  /// **'Settled {day}'**
  String loanSettledOn(String day);

  /// No description provided for @loanCancelledOn.
  ///
  /// In en, this message translates to:
  /// **'Cancelled {day}'**
  String loanCancelledOn(String day);

  /// No description provided for @loanOfRepaid.
  ///
  /// In en, this message translates to:
  /// **'{repaid} of {original} repaid'**
  String loanOfRepaid(String repaid, String original);

  /// No description provided for @loanRecordRepayment.
  ///
  /// In en, this message translates to:
  /// **'Record repayment'**
  String get loanRecordRepayment;

  /// No description provided for @loanRecordRepaymentFor.
  ///
  /// In en, this message translates to:
  /// **'Record repayment, {name}'**
  String loanRecordRepaymentFor(String name);

  /// No description provided for @loansTodayStop.
  ///
  /// In en, this message translates to:
  /// **'Today, {day}'**
  String loansTodayStop(String day);

  /// No description provided for @loansFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get loansFinished;

  /// No description provided for @loansNoneOverdue.
  ///
  /// In en, this message translates to:
  /// **'Nothing is overdue.'**
  String get loansNoneOverdue;

  /// No description provided for @loansNoneSettled.
  ///
  /// In en, this message translates to:
  /// **'Nothing settled yet.'**
  String get loansNoneSettled;

  /// No description provided for @loansNoneOwesYou.
  ///
  /// In en, this message translates to:
  /// **'Nobody owes you anything.'**
  String get loansNoneOwesYou;

  /// No description provided for @loansNoneYouOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe nothing.'**
  String get loansNoneYouOwe;

  /// No description provided for @loansNoneLent.
  ///
  /// In en, this message translates to:
  /// **'You haven’t lent anything.'**
  String get loansNoneLent;

  /// No description provided for @loansNoneBorrowed.
  ///
  /// In en, this message translates to:
  /// **'You haven’t borrowed anything.'**
  String get loansNoneBorrowed;

  /// No description provided for @loansSearch.
  ///
  /// In en, this message translates to:
  /// **'Search loans by name'**
  String get loansSearch;

  /// No description provided for @loansSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name'**
  String get loansSearchHint;

  /// No description provided for @loansNoOne.
  ///
  /// In en, this message translates to:
  /// **'No one called “{query}”.'**
  String loansNoOne(String query);

  /// No description provided for @loansNoOneHere.
  ///
  /// In en, this message translates to:
  /// **'No one called “{query}” here.'**
  String loansNoOneHere(String query);

  /// No description provided for @loansClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get loansClearSearch;

  /// No description provided for @loansEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing lent or borrowed yet'**
  String get loansEmptyTitle;

  /// No description provided for @loansEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Keep track of money between you and someone else. It never counts as spending or income, but it does change what’s left in your budget.'**
  String get loansEmptyBody;

  /// No description provided for @loansILentMoney.
  ///
  /// In en, this message translates to:
  /// **'I lent money'**
  String get loansILentMoney;

  /// No description provided for @loansIBorrowedMoney.
  ///
  /// In en, this message translates to:
  /// **'I borrowed money'**
  String get loansIBorrowedMoney;

  /// No description provided for @loansErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Your loans didn’t open'**
  String get loansErrorTitle;

  /// No description provided for @loansErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing is lost: they’re saved on this phone. Your budget figures still count them.'**
  String get loansErrorBody;

  /// No description provided for @loansLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your loans'**
  String get loansLoading;

  /// No description provided for @loanStillToComeBack.
  ///
  /// In en, this message translates to:
  /// **'still to come back'**
  String get loanStillToComeBack;

  /// No description provided for @loanStillToPayBack.
  ///
  /// In en, this message translates to:
  /// **'still to pay back'**
  String get loanStillToPayBack;

  /// No description provided for @loanRepaidWord.
  ///
  /// In en, this message translates to:
  /// **'repaid'**
  String get loanRepaidWord;

  /// No description provided for @loanLetGoWord.
  ///
  /// In en, this message translates to:
  /// **'let go'**
  String get loanLetGoWord;

  /// No description provided for @loanLentCancelled.
  ///
  /// In en, this message translates to:
  /// **'lent, then cancelled'**
  String get loanLentCancelled;

  /// No description provided for @loanBorrowedCancelled.
  ///
  /// In en, this message translates to:
  /// **'borrowed, then cancelled'**
  String get loanBorrowedCancelled;

  /// No description provided for @loanGiveMoreTime.
  ///
  /// In en, this message translates to:
  /// **'Give more time'**
  String get loanGiveMoreTime;

  /// No description provided for @loanChangeDate.
  ///
  /// In en, this message translates to:
  /// **'Change the date'**
  String get loanChangeDate;

  /// No description provided for @loanNewDueDate.
  ///
  /// In en, this message translates to:
  /// **'New due date'**
  String get loanNewDueDate;

  /// No description provided for @loanLeftOut.
  ///
  /// In en, this message translates to:
  /// **'Left out of every total'**
  String get loanLeftOut;

  /// No description provided for @loanYouLent.
  ///
  /// In en, this message translates to:
  /// **'You lent'**
  String get loanYouLent;

  /// No description provided for @loanYouBorrowed.
  ///
  /// In en, this message translates to:
  /// **'You borrowed'**
  String get loanYouBorrowed;

  /// No description provided for @loanDayFrom.
  ///
  /// In en, this message translates to:
  /// **'{day}, from {budget}'**
  String loanDayFrom(String day, String budget);

  /// No description provided for @loanDayInto.
  ///
  /// In en, this message translates to:
  /// **'{day}, into {budget}'**
  String loanDayInto(String day, String budget);

  /// No description provided for @loanDayNoBudget.
  ///
  /// In en, this message translates to:
  /// **'{day}, no budget'**
  String loanDayNoBudget(String day);

  /// No description provided for @loanTheyRepaid.
  ///
  /// In en, this message translates to:
  /// **'{name} repaid'**
  String loanTheyRepaid(String name);

  /// No description provided for @loanYouRepaid.
  ///
  /// In en, this message translates to:
  /// **'You repaid'**
  String get loanYouRepaid;

  /// No description provided for @loanNothingLeft.
  ///
  /// In en, this message translates to:
  /// **'Nothing left'**
  String get loanNothingLeft;

  /// No description provided for @loanEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier repayments'**
  String get loanEarlier;

  /// No description provided for @loanSpan.
  ///
  /// In en, this message translates to:
  /// **'{first} to {last}'**
  String loanSpan(String first, String last);

  /// No description provided for @loanLetGo.
  ///
  /// In en, this message translates to:
  /// **'Let go'**
  String get loanLetGo;

  /// No description provided for @loanNoMoneyMoved.
  ///
  /// In en, this message translates to:
  /// **'{day}, no money moved'**
  String loanNoMoneyMoved(String day);

  /// No description provided for @loanDueBack.
  ///
  /// In en, this message translates to:
  /// **'Due back {day}'**
  String loanDueBack(String day);

  /// No description provided for @loanPayBackBy.
  ///
  /// In en, this message translates to:
  /// **'Pay back by {day}'**
  String loanPayBackBy(String day);

  /// No description provided for @loanWasDue.
  ///
  /// In en, this message translates to:
  /// **'Was due {day}'**
  String loanWasDue(String day);

  /// No description provided for @loanInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{In {count} day} other{In {count} days}}'**
  String loanInDays(int count);

  /// No description provided for @loanThatsToday.
  ///
  /// In en, this message translates to:
  /// **'That’s today'**
  String get loanThatsToday;

  /// No description provided for @loanWheneverSuits.
  ///
  /// In en, this message translates to:
  /// **'Repaid whenever suits'**
  String get loanWheneverSuits;

  /// No description provided for @loanWhenAsked.
  ///
  /// In en, this message translates to:
  /// **'Pay back when asked'**
  String get loanWhenAsked;

  /// No description provided for @loanSetAsideIn.
  ///
  /// In en, this message translates to:
  /// **'{amount} set aside in {budget}'**
  String loanSetAsideIn(String amount, String budget);

  /// No description provided for @loanRepaymentsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} repayment} other{{count} repayments}}'**
  String loanRepaymentsCount(int count);

  /// No description provided for @loanDaysAfterLent.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day after you lent it} other{{count} days after you lent it}}'**
  String loanDaysAfterLent(int count);

  /// No description provided for @loanDaysAfterBorrowed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} day after you borrowed it} other{{count} days after you borrowed it}}'**
  String loanDaysAfterBorrowed(int count);

  /// No description provided for @loanSameDay.
  ///
  /// In en, this message translates to:
  /// **'the same day'**
  String get loanSameDay;

  /// No description provided for @loanRecordLeft.
  ///
  /// In en, this message translates to:
  /// **'Record repayment, {amount} left'**
  String loanRecordLeft(String amount);

  /// No description provided for @loanReminderAt.
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String loanReminderAt(String day, String time);

  /// No description provided for @loanReminderOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get loanReminderOff;

  /// No description provided for @loanLastReminder.
  ///
  /// In en, this message translates to:
  /// **'Last one sent {day}'**
  String loanLastReminder(String day);

  /// No description provided for @loanContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get loanContact;

  /// No description provided for @loanCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get loanCopied;

  /// No description provided for @loanAlsoOwesYou.
  ///
  /// In en, this message translates to:
  /// **'{name} also owes you {amount}'**
  String loanAlsoOwesYou(String name, String amount);

  /// No description provided for @loanYouAlsoOwe.
  ///
  /// In en, this message translates to:
  /// **'You also owe {name} {amount}'**
  String loanYouAlsoOwe(String name, String amount);

  /// No description provided for @loanEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit loan'**
  String get loanEdit;

  /// No description provided for @loanMarkSettled.
  ///
  /// In en, this message translates to:
  /// **'Mark as settled'**
  String get loanMarkSettled;

  /// No description provided for @loanCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel loan'**
  String get loanCancel;

  /// No description provided for @loanCancelHint.
  ///
  /// In en, this message translates to:
  /// **'Stops counting it, keeps the history'**
  String get loanCancelHint;

  /// No description provided for @loanDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete loan'**
  String get loanDelete;

  /// No description provided for @loanDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'Added by mistake? This removes it'**
  String get loanDeleteHint;

  /// No description provided for @loanBringBack.
  ///
  /// In en, this message translates to:
  /// **'Bring it back'**
  String get loanBringBack;

  /// No description provided for @loanBringBackHint.
  ///
  /// In en, this message translates to:
  /// **'It counts in your budgets again'**
  String get loanBringBackHint;

  /// No description provided for @loanMore.
  ///
  /// In en, this message translates to:
  /// **'More for this loan'**
  String get loanMore;

  /// No description provided for @loanBackToLoans.
  ///
  /// In en, this message translates to:
  /// **'Back to loans'**
  String get loanBackToLoans;

  /// No description provided for @loanGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Loan not found'**
  String get loanGoneTitle;

  /// No description provided for @loanGoneBody.
  ///
  /// In en, this message translates to:
  /// **'It may have been deleted.'**
  String get loanGoneBody;

  /// No description provided for @loanTodaysAmount.
  ///
  /// In en, this message translates to:
  /// **'Today’s amount'**
  String get loanTodaysAmount;

  /// No description provided for @loanTodaysAmountIn.
  ///
  /// In en, this message translates to:
  /// **'Today’s amount in {budget}'**
  String loanTodaysAmountIn(String budget);

  /// No description provided for @loanNoChange.
  ///
  /// In en, this message translates to:
  /// **'no change'**
  String get loanNoChange;

  /// No description provided for @loanBecomes.
  ///
  /// In en, this message translates to:
  /// **'{label}: {before} becomes {after}'**
  String loanBecomes(String label, String before, String after);

  /// No description provided for @loanStays.
  ///
  /// In en, this message translates to:
  /// **'{label}: stays {amount}'**
  String loanStays(String label, String amount);

  /// No description provided for @loanWillBeShort.
  ///
  /// In en, this message translates to:
  /// **'{budget} will be {amount} short.'**
  String loanWillBeShort(String budget, String amount);

  /// No description provided for @loanCanStillSave.
  ///
  /// In en, this message translates to:
  /// **'You can still save this.'**
  String get loanCanStillSave;

  /// No description provided for @loanCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this loan?'**
  String get loanCancelTitle;

  /// No description provided for @loanCancelBody.
  ///
  /// In en, this message translates to:
  /// **'It stays in your list with its full history, but nothing on it counts. You can bring it back.'**
  String get loanCancelBody;

  /// No description provided for @loanKeepIt.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get loanKeepIt;

  /// No description provided for @loanEndedRecord.
  ///
  /// In en, this message translates to:
  /// **'Its record changes. It has ended'**
  String get loanEndedRecord;

  /// No description provided for @loanCountAgainTitle.
  ///
  /// In en, this message translates to:
  /// **'Count it again?'**
  String get loanCountAgainTitle;

  /// No description provided for @loanOwesAgain.
  ///
  /// In en, this message translates to:
  /// **'{name} will owe you {amount} again.'**
  String loanOwesAgain(String name, String amount);

  /// No description provided for @loanYouOweAgain.
  ///
  /// In en, this message translates to:
  /// **'You’ll owe {name} {amount} again.'**
  String loanYouOweAgain(String name, String amount);

  /// No description provided for @loanLeaveIt.
  ///
  /// In en, this message translates to:
  /// **'Leave it'**
  String get loanLeaveIt;

  /// No description provided for @loanCountAgain.
  ///
  /// In en, this message translates to:
  /// **'Count it again'**
  String get loanCountAgain;

  /// No description provided for @loanNew.
  ///
  /// In en, this message translates to:
  /// **'New loan'**
  String get loanNew;

  /// No description provided for @loanILent.
  ///
  /// In en, this message translates to:
  /// **'I lent'**
  String get loanILent;

  /// No description provided for @loanIBorrowed.
  ///
  /// In en, this message translates to:
  /// **'I borrowed'**
  String get loanIBorrowed;

  /// No description provided for @loanWhichWay.
  ///
  /// In en, this message translates to:
  /// **'Which way the money went'**
  String get loanWhichWay;

  /// No description provided for @loanYouLentThis.
  ///
  /// In en, this message translates to:
  /// **'You lent this'**
  String get loanYouLentThis;

  /// No description provided for @loanYouBorrowedThis.
  ///
  /// In en, this message translates to:
  /// **'You borrowed this'**
  String get loanYouBorrowedThis;

  /// No description provided for @loanFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed, because part of it is settled'**
  String get loanFixed;

  /// No description provided for @loanCashOnly.
  ///
  /// In en, this message translates to:
  /// **'Cash only. A purchase to pay off goes in Pay later.'**
  String get loanCashOnly;

  /// No description provided for @loanFromBudget.
  ///
  /// In en, this message translates to:
  /// **'From {budget}'**
  String loanFromBudget(String budget);

  /// No description provided for @loanIntoBudget.
  ///
  /// In en, this message translates to:
  /// **'Into {budget}'**
  String loanIntoBudget(String budget);

  /// No description provided for @loanNoBudget.
  ///
  /// In en, this message translates to:
  /// **'No budget'**
  String get loanNoBudget;

  /// No description provided for @loanOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get loanOn;

  /// No description provided for @loanLentTo.
  ///
  /// In en, this message translates to:
  /// **'Lent to'**
  String get loanLentTo;

  /// No description provided for @loanBorrowedFrom.
  ///
  /// In en, this message translates to:
  /// **'Borrowed from'**
  String get loanBorrowedFrom;

  /// No description provided for @loanPeople.
  ///
  /// In en, this message translates to:
  /// **'People you’ve used before'**
  String get loanPeople;

  /// No description provided for @loanEffectLeaves.
  ///
  /// In en, this message translates to:
  /// **'It leaves {budget}, but it isn’t spending.'**
  String loanEffectLeaves(String budget);

  /// No description provided for @loanEffectAdds.
  ///
  /// In en, this message translates to:
  /// **'It adds to {budget}, but it isn’t income.'**
  String loanEffectAdds(String budget);

  /// No description provided for @loanEffectNone.
  ///
  /// In en, this message translates to:
  /// **'No budget changes. The loan is still tracked here.'**
  String get loanEffectNone;

  /// No description provided for @loanEffectEnded.
  ///
  /// In en, this message translates to:
  /// **'{budget} has ended. Only its record changes; today’s amount stays as it is.'**
  String loanEffectEnded(String budget);

  /// No description provided for @loanEffectNoChange.
  ///
  /// In en, this message translates to:
  /// **'No budget changes.'**
  String get loanEffectNoChange;

  /// No description provided for @loanInAWeek.
  ///
  /// In en, this message translates to:
  /// **'In a week'**
  String get loanInAWeek;

  /// No description provided for @loanInAMonth.
  ///
  /// In en, this message translates to:
  /// **'In a month'**
  String get loanInAMonth;

  /// No description provided for @loanEndOf.
  ///
  /// In en, this message translates to:
  /// **'End of {budget}'**
  String loanEndOf(String budget);

  /// No description provided for @loanDueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get loanDueDate;

  /// No description provided for @loanSetItAside.
  ///
  /// In en, this message translates to:
  /// **'Set it aside to repay'**
  String get loanSetItAside;

  /// No description provided for @loanSetItAsideSub.
  ///
  /// In en, this message translates to:
  /// **'Held back in {budget} until {day}, like a bill'**
  String loanSetItAsideSub(String budget, String day);

  /// No description provided for @loanMoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder, contact and note'**
  String get loanMoreTitle;

  /// No description provided for @loanReminderOn.
  ///
  /// In en, this message translates to:
  /// **'Reminder {day}'**
  String loanReminderOn(String day);

  /// No description provided for @loanRemindSub.
  ///
  /// In en, this message translates to:
  /// **'Before it’s due, on the day, and once more if it’s late'**
  String get loanRemindSub;

  /// No description provided for @loanRemindNeedsDate.
  ///
  /// In en, this message translates to:
  /// **'Add a due date to get a reminder.'**
  String get loanRemindNeedsDate;

  /// No description provided for @loanContactLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone or email (optional)'**
  String get loanContactLabel;

  /// No description provided for @loanNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get loanNoteLabel;

  /// No description provided for @loanSaveLent.
  ///
  /// In en, this message translates to:
  /// **'Save as lent'**
  String get loanSaveLent;

  /// No description provided for @loanSaveBorrowed.
  ///
  /// In en, this message translates to:
  /// **'Save as borrowed'**
  String get loanSaveBorrowed;

  /// No description provided for @loanSaveLentAmount.
  ///
  /// In en, this message translates to:
  /// **'Save {amount} as lent'**
  String loanSaveLentAmount(String amount);

  /// No description provided for @loanSaveBorrowedAmount.
  ///
  /// In en, this message translates to:
  /// **'Save {amount} as borrowed'**
  String loanSaveBorrowedAmount(String amount);

  /// No description provided for @loanSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get loanSaveChanges;

  /// No description provided for @loanAddName.
  ///
  /// In en, this message translates to:
  /// **'Add a name.'**
  String get loanAddName;

  /// No description provided for @loanAddAmount.
  ///
  /// In en, this message translates to:
  /// **'Add an amount.'**
  String get loanAddAmount;

  /// No description provided for @loanMinSettled.
  ///
  /// In en, this message translates to:
  /// **'{amount} of it is already settled, so it can’t be less.'**
  String loanMinSettled(String amount);

  /// No description provided for @loanDiscardNew.
  ///
  /// In en, this message translates to:
  /// **'Discard this loan?'**
  String get loanDiscardNew;

  /// No description provided for @loanFormFailed.
  ///
  /// In en, this message translates to:
  /// **'This didn’t open'**
  String get loanFormFailed;

  /// No description provided for @loanFormFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing is lost. Try again.'**
  String get loanFormFailedBody;

  /// No description provided for @loanNameRepays.
  ///
  /// In en, this message translates to:
  /// **'{name} repays'**
  String loanNameRepays(String name);

  /// No description provided for @loanRepayName.
  ///
  /// In en, this message translates to:
  /// **'Repay {name}'**
  String loanRepayName(String name);

  /// No description provided for @loanEditRepayment.
  ///
  /// In en, this message translates to:
  /// **'Edit repayment'**
  String get loanEditRepayment;

  /// No description provided for @loanNameOwes.
  ///
  /// In en, this message translates to:
  /// **'{name} owes'**
  String loanNameOwes(String name);

  /// No description provided for @loanStillOwed.
  ///
  /// In en, this message translates to:
  /// **'Still owed'**
  String get loanStillOwed;

  /// No description provided for @loanLetRestGo.
  ///
  /// In en, this message translates to:
  /// **'Let the rest go'**
  String get loanLetRestGo;

  /// No description provided for @loanTooMuchThey.
  ///
  /// In en, this message translates to:
  /// **'That’s {amount} more than {name} still owes.'**
  String loanTooMuchThey(String amount, String name);

  /// No description provided for @loanTooMuchYou.
  ///
  /// In en, this message translates to:
  /// **'That’s {amount} more than you still owe {name}.'**
  String loanTooMuchYou(String amount, String name);

  /// No description provided for @loanUse.
  ///
  /// In en, this message translates to:
  /// **'Use {amount}'**
  String loanUse(String amount);

  /// No description provided for @loanOnlyOwed.
  ///
  /// In en, this message translates to:
  /// **'Only {amount} was owed.'**
  String loanOnlyOwed(String amount);

  /// No description provided for @loanWhyOwnMoney.
  ///
  /// In en, this message translates to:
  /// **'Not income: it’s your own money coming back.'**
  String get loanWhyOwnMoney;

  /// No description provided for @loanWhyFromSetAside.
  ///
  /// In en, this message translates to:
  /// **'Paid from what {budget} set aside. Not spending.'**
  String loanWhyFromSetAside(String budget);

  /// No description provided for @loanWhyOtherPays.
  ///
  /// In en, this message translates to:
  /// **'Paid by {budget}, so {holder} no longer holds it back.'**
  String loanWhyOtherPays(String budget, String holder);

  /// No description provided for @loanWhyGivingBack.
  ///
  /// In en, this message translates to:
  /// **'Not spending: you’re giving back what you borrowed.'**
  String get loanWhyGivingBack;

  /// No description provided for @loanWhyNoBudgetHeld.
  ///
  /// In en, this message translates to:
  /// **'No budget pays this. {holder} no longer holds it back.'**
  String loanWhyNoBudgetHeld(String holder);

  /// No description provided for @loanWhyEnded.
  ///
  /// In en, this message translates to:
  /// **'{budget} has ended, so today’s amount stays as it is.'**
  String loanWhyEnded(String budget);

  /// No description provided for @loanWhyEndedHeld.
  ///
  /// In en, this message translates to:
  /// **'{budget} has ended, so only its record changes. {holder} no longer holds it back.'**
  String loanWhyEndedHeld(String budget, String holder);

  /// No description provided for @loanWhyNoMoney.
  ///
  /// In en, this message translates to:
  /// **'No money moves. The history stays.'**
  String get loanWhyNoMoney;

  /// No description provided for @loanWhyNoMoneyHeld.
  ///
  /// In en, this message translates to:
  /// **'No money moves. {holder} no longer holds {amount} back.'**
  String loanWhyNoMoneyHeld(String holder, String amount);

  /// No description provided for @loanRecordAmount.
  ///
  /// In en, this message translates to:
  /// **'Record {amount}'**
  String loanRecordAmount(String amount);

  /// No description provided for @loanRecordAndLetGo.
  ///
  /// In en, this message translates to:
  /// **'Record {amount}, let {rest} go'**
  String loanRecordAndLetGo(String amount, String rest);

  /// No description provided for @loanLetAmountGo.
  ///
  /// In en, this message translates to:
  /// **'Let {amount} go'**
  String loanLetAmountGo(String amount);

  /// No description provided for @loanRemoveRepayment.
  ///
  /// In en, this message translates to:
  /// **'Remove this repayment'**
  String get loanRemoveRepayment;

  /// No description provided for @loanPaidOnHelp.
  ///
  /// In en, this message translates to:
  /// **'Repaid on'**
  String get loanPaidOnHelp;

  /// No description provided for @loanDiscardRepayment.
  ///
  /// In en, this message translates to:
  /// **'Discard this repayment?'**
  String get loanDiscardRepayment;

  /// No description provided for @loanSettleTitle.
  ///
  /// In en, this message translates to:
  /// **'Settle this loan'**
  String get loanSettleTitle;

  /// No description provided for @loanWhatHappened.
  ///
  /// In en, this message translates to:
  /// **'What happened'**
  String get loanWhatHappened;

  /// No description provided for @loanTheyRepaidRest.
  ///
  /// In en, this message translates to:
  /// **'{name} repaid the rest'**
  String loanTheyRepaidRest(String name);

  /// No description provided for @loanIRepaidRest.
  ///
  /// In en, this message translates to:
  /// **'I repaid the rest'**
  String get loanIRepaidRest;

  /// No description provided for @loanRecordedAsRepayment.
  ///
  /// In en, this message translates to:
  /// **'It’s recorded as a repayment'**
  String get loanRecordedAsRepayment;

  /// No description provided for @loanILetGo.
  ///
  /// In en, this message translates to:
  /// **'I’m letting the rest go'**
  String get loanILetGo;

  /// No description provided for @loanTheyLetGo.
  ///
  /// In en, this message translates to:
  /// **'{name} let the rest go'**
  String loanTheyLetGo(String name);

  /// No description provided for @loanSettledNoMoney.
  ///
  /// In en, this message translates to:
  /// **'Settled without money moving'**
  String get loanSettledNoMoney;

  /// No description provided for @loanWhichBudgetLeave.
  ///
  /// In en, this message translates to:
  /// **'Which budget did it leave?'**
  String get loanWhichBudgetLeave;

  /// No description provided for @loanWhichBudgetInto.
  ///
  /// In en, this message translates to:
  /// **'Which budget did it go into?'**
  String get loanWhichBudgetInto;

  /// No description provided for @loanADayFor.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{amount} a day for {count} day} other{{amount} a day for {count} days}}'**
  String loanADayFor(int count, String amount);

  /// No description provided for @loanBudgetEnded.
  ///
  /// In en, this message translates to:
  /// **'This budget has ended'**
  String get loanBudgetEnded;

  /// No description provided for @loanMoneyElsewhere.
  ///
  /// In en, this message translates to:
  /// **'Money from somewhere else. Nothing changes.'**
  String get loanMoneyElsewhere;

  /// No description provided for @loanRecorded.
  ///
  /// In en, this message translates to:
  /// **'{amount} recorded. {left} left.'**
  String loanRecorded(String amount, String left);

  /// No description provided for @loanRepaidFullThey.
  ///
  /// In en, this message translates to:
  /// **'{name} has repaid this loan in full.'**
  String loanRepaidFullThey(String name);

  /// No description provided for @loanRepaidFullYou.
  ///
  /// In en, this message translates to:
  /// **'You’ve repaid this loan in full.'**
  String get loanRepaidFullYou;

  /// No description provided for @loanSettledLetGo.
  ///
  /// In en, this message translates to:
  /// **'Settled. {amount} let go.'**
  String loanSettledLetGo(String amount);

  /// No description provided for @loanSettledBoth.
  ///
  /// In en, this message translates to:
  /// **'Settled. {amount} repaid, {rest} let go.'**
  String loanSettledBoth(String amount, String rest);

  /// No description provided for @loanRepaymentChanged.
  ///
  /// In en, this message translates to:
  /// **'Repayment changed.'**
  String get loanRepaymentChanged;

  /// No description provided for @loanRepaymentRemoved.
  ///
  /// In en, this message translates to:
  /// **'Repayment removed.'**
  String get loanRepaymentRemoved;

  /// No description provided for @loanCancelledNotice.
  ///
  /// In en, this message translates to:
  /// **'Loan cancelled. Its history is kept.'**
  String get loanCancelledNotice;

  /// No description provided for @loanCountingAgain.
  ///
  /// In en, this message translates to:
  /// **'Counting it again.'**
  String get loanCountingAgain;

  /// No description provided for @loanDeleted.
  ///
  /// In en, this message translates to:
  /// **'Loan deleted.'**
  String get loanDeleted;

  /// No description provided for @loanLentNotice.
  ///
  /// In en, this message translates to:
  /// **'{amount} lent to {name}.'**
  String loanLentNotice(String amount, String name);

  /// No description provided for @loanBorrowedNotice.
  ///
  /// In en, this message translates to:
  /// **'{amount} borrowed from {name}.'**
  String loanBorrowedNotice(String amount, String name);

  /// No description provided for @loanChangesSaved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved.'**
  String get loanChangesSaved;

  /// No description provided for @loanNowDue.
  ///
  /// In en, this message translates to:
  /// **'Now due {day}.'**
  String loanNowDue(String day);

  /// No description provided for @loanTailToday.
  ///
  /// In en, this message translates to:
  /// **'Today’s amount is {amount}.'**
  String loanTailToday(String amount);

  /// No description provided for @loanTailBudget.
  ///
  /// In en, this message translates to:
  /// **'{budget} is {amount} a day.'**
  String loanTailBudget(String budget, String amount);

  /// No description provided for @loanTailShort.
  ///
  /// In en, this message translates to:
  /// **'{budget} is {amount} short.'**
  String loanTailShort(String budget, String amount);

  /// No description provided for @loanPayoffMore.
  ///
  /// In en, this message translates to:
  /// **'{amount} more a day, to {day}'**
  String loanPayoffMore(String amount, String day);

  /// No description provided for @loanPayoffLess.
  ///
  /// In en, this message translates to:
  /// **'{amount} less a day, to {day}'**
  String loanPayoffLess(String amount, String day);

  /// No description provided for @loanPayoffMoreIn.
  ///
  /// In en, this message translates to:
  /// **'{amount} more a day in {budget}, to {day}'**
  String loanPayoffMoreIn(String amount, String budget, String day);

  /// No description provided for @loanPayoffLessIn.
  ///
  /// In en, this message translates to:
  /// **'{amount} less a day in {budget}, to {day}'**
  String loanPayoffLessIn(String amount, String budget, String day);

  /// No description provided for @loanReminderChannelName.
  ///
  /// In en, this message translates to:
  /// **'Loan reminders'**
  String get loanReminderChannelName;

  /// No description provided for @loanReminderChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'When money you lent or borrowed is due'**
  String get loanReminderChannelDescription;

  /// No description provided for @loanRemindBackTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Due back tomorrow: {name}'**
  String loanRemindBackTomorrow(String name);

  /// No description provided for @loanRemindBackToday.
  ///
  /// In en, this message translates to:
  /// **'Due back today: {name}'**
  String loanRemindBackToday(String name);

  /// No description provided for @loanRemindPayTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Pay back tomorrow: {name}'**
  String loanRemindPayTomorrow(String name);

  /// No description provided for @loanRemindPayToday.
  ///
  /// In en, this message translates to:
  /// **'Pay back today: {name}'**
  String loanRemindPayToday(String name);

  /// No description provided for @loanRemindLate.
  ///
  /// In en, this message translates to:
  /// **'One day late: {name}'**
  String loanRemindLate(String name);

  /// No description provided for @loanRemindBodyLent.
  ///
  /// In en, this message translates to:
  /// **'Repaid already? Record it. Or give more time.'**
  String get loanRemindBodyLent;

  /// No description provided for @loanRemindBodyBorrowed.
  ///
  /// In en, this message translates to:
  /// **'Paid it back? Record it in Monivo.'**
  String get loanRemindBodyBorrowed;

  /// No description provided for @homeLessSetAside.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{total} less {amount} for bills and money to pay back, over {count} day, today to {end}.} other{{total} less {amount} for bills and money to pay back, over {count} days, today to {end}.}}'**
  String homeLessSetAside(int count, String total, String amount, String end);

  /// No description provided for @planTrackPayBack.
  ///
  /// In en, this message translates to:
  /// **'{label}, to pay back {amount}'**
  String planTrackPayBack(String label, String amount);

  /// No description provided for @loanOpenPayLater.
  ///
  /// In en, this message translates to:
  /// **'Open Pay later'**
  String get loanOpenPayLater;

  /// No description provided for @loanOwesInAll.
  ///
  /// In en, this message translates to:
  /// **'{name} owes you {amount} in all'**
  String loanOwesInAll(String name, String amount);

  /// No description provided for @loanYouOweInAll.
  ///
  /// In en, this message translates to:
  /// **'You owe {name} {amount} in all'**
  String loanYouOweInAll(String name, String amount);

  /// No description provided for @loanWhyMoved.
  ///
  /// In en, this message translates to:
  /// **'{wanted} doesn’t cover this date, so {budget} is used.'**
  String loanWhyMoved(String wanted, String budget);

  /// No description provided for @budgetFormOutsideLoans.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} payment for money lent or borrowed falls outside these dates, so it no longer counts here} other{{count} payments for money lent or borrowed fall outside these dates, so they no longer count here}}'**
  String budgetFormOutsideLoans(int count);

  /// No description provided for @budgetDeleteAsideLine.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It stops keeping money aside for {count} loan you owe.} other{It stops keeping money aside for {count} loans you owe.}}'**
  String budgetDeleteAsideLine(int count);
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
      <String>['ar', 'en', 'hi'].contains(locale.languageCode);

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
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
