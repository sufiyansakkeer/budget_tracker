import 'dart:math' as math;

import 'package:equatable/equatable.dart';

import '../../../../core/currency/money_math.dart';

import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import '../../../budget/domain/services/budget_calculation_service.dart';
import '../../../budget/domain/services/budget_names.dart';
import '../../../budget/domain/services/safe_to_spend_calculator.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../settings/domain/entities/currency_entity.dart';
import 'onboarding_ends.dart';

export 'onboarding_ends.dart';

enum OnboardingStatus { initial, loading, success, failure }

/// What a new day moved while onboarding was open: the start alone (a
/// named end stayed), or the start and its end.
enum OnboardingStartMoved { start, startAndEnd }

/// The four steps, as [OnboardingState.currentPageIndex] counts them.
abstract final class OnboardingStep {
  static const int welcome = 0;
  static const int amount = 1;
  static const int dates = 2;
  static const int ready = 3;

  /// How many steps there are.
  static const int count = 4;
}

/// The words for the onboarding date limits (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.3). The app's shared
/// `ValidationCopy` has none for these.
abstract final class OnboardingDateCopy {
  /// Shorter than 2 days, or the end before the start.
  static const String endTooSoon =
      'The end has to be at least a day after the start.';

  /// Longer than [OnboardingState.longestDays].
  static const String tooLong = 'A year is the longest.';

  /// The end is before today.
  static const String alreadyOver =
      'These dates are already over. Pick an end from today on.';

  /// The start is outside today − 31 … today + 365. The start sheet never
  /// offers such a day, so this is a guard; the spec has no words for it.
  static const String startOutOfRange =
      'Pick a start from a month ago to a year ahead.';

  /// The limits as notes beside the ruler's − and + (spoken too).
  static const String longestNote = 'A year is the longest.';
  static const String shortestNote = '2 days is the shortest.';
  static const String beforeTodayNote = 'It can’t end before today.';
}

class OnboardingState extends Equatable {
  /// The step on screen: 0 Welcome, 1 Amount, 2 Dates, 3 Ready.
  final int currentPageIndex;

  /// The name as typed on Ready; empty means [suggestedName] is used.
  final String budgetNameInput;
  final String monthlyBudgetInput;
  final double? parsedBudget;
  final String? budgetValidationError;
  final String? dateValidationError;
  final CurrencyEntity selectedCurrency;
  final DateTime startDate;
  final DateTime endDate;
  final OnboardingStatus status;
  final String? errorMessage;

  /// "A day": [parsedBudget] is the daily target and the budget amount
  /// follows ([budgetAmount]). False ("In total", the default): it is the
  /// total.
  final bool amountByDay;

  /// The named end the dates came from (the Dates step's rows), or null
  /// once a drag or − / + moved the end off it.
  final OnboardingEnd? endPick;

  /// The day pay usually arrives, once set on the Dates step (the draft
  /// only; nothing stores it).
  final OnboardingPayday? payday;

  /// The phone's region has none of the app's currencies, so
  /// [selectedCurrency] is the default (rupees) until one is picked.
  final bool currencyIsFallback;

  /// Set when midnight moved the dates the person hadn't touched; cleared
  /// by the next change to the dates.
  final OnboardingStartMoved? startMoved;

  /// The longest name Ready takes (the spec's cap).
  static const int nameMaxLength = 40;

  /// The shortest and longest period, both ends counted.
  static const int shortestDays = 2;
  static const int longestDays = 366;

  /// How far before and after today the start may be.
  static const int startDaysBefore = 31;
  static const int startDaysAfter = 365;

  const OnboardingState({
    this.currentPageIndex = 0,
    this.budgetNameInput = '',
    this.monthlyBudgetInput = '',
    this.parsedBudget,
    this.budgetValidationError,
    this.dateValidationError,
    this.selectedCurrency = const CurrencyEntity(
      code: 'INR',
      symbol: '₹',
      name: 'Indian Rupee',
    ),
    required this.startDate,
    required this.endDate,
    this.status = OnboardingStatus.initial,
    this.errorMessage,
    this.amountByDay = false,
    this.endPick,
    this.payday,
    this.currencyIsFallback = false,
    this.startMoved,
  });

  /// Days in the period, both ends counted.
  int get periodDays => calendarDaysBetween(startDate, endDate) + 1;

  /// The budget amount to save: the daily target over the days, or the
  /// total as typed.
  double? get budgetAmount {
    final typed = parsedBudget;
    if (typed == null) return null;
    if (!amountByDay) return typed;
    final money = MoneyMath.forCurrency(selectedCurrency.code);
    return money.toAmount(money.toUnits(typed) * periodDays);
  }

  bool get isBudgetValid =>
      parsedBudget != null &&
      parsedBudget! > 0 &&
      budgetValidationError == null;

  bool get isDateRangeValid =>
      endDate.isAfter(startDate) && dateValidationError == null;

  /// The name is never in the way: an empty one saves [suggestedName].
  bool get isAllValid => isBudgetValid && isDateRangeValid;

  /// A name from the dates ([BudgetNames.forPeriod], the spec §4.3).
  String get suggestedName => BudgetNames.forPeriod(startDate, endDate);

  /// The name the budget is saved with: the typed name, or the suggestion
  /// when it is empty.
  String get budgetName {
    final typed = budgetNameInput.trim();
    return typed.isEmpty ? suggestedName : typed;
  }

  /// The shortest period from this start: 2 days, or from a start that has
  /// passed to [today] (the end can't be before today).
  int shortestDaysOn(DateTime today) => math.max(
    shortestDays,
    calendarDaysBetween(startDate.dateOnly, today.dateOnly) + 1,
  );

  /// The date limits (the spec, §2.3 and §4.3) for [start] to [end] seen on
  /// [today], or null when they hold: 2 to [longestDays] days, the end not
  /// before today, the start from today − [startDaysBefore] to today +
  /// [startDaysAfter].
  static String? dateErrorFor(DateTime start, DateTime end, DateTime today) {
    final s = start.dateOnly;
    final e = end.dateOnly;
    final t = today.dateOnly;
    final days = calendarDaysBetween(s, e) + 1;
    if (days < shortestDays) return OnboardingDateCopy.endTooSoon;
    if (days > longestDays) return OnboardingDateCopy.tooLong;
    if (e.isBefore(t)) return OnboardingDateCopy.alreadyOver;
    if (s.isBefore(t.addDays(-startDaysBefore)) ||
        s.isAfter(t.addDays(startDaysAfter))) {
      return OnboardingDateCopy.startOutOfRange;
    }
    return null;
  }

  static final SafeToSpendCalculator _safeToSpend = SafeToSpendCalculator(
    BudgetCalculationService(),
  );

  /// The draft budget before anything is spent, on the first day the
  /// dashboard will show it: [today], or the start if that is later. From
  /// the same engine the dashboard uses, so the preview's daily amount and
  /// day counts are the dashboard's own. Null while the dates are invalid.
  SafeToSpendEntity? safeToSpendPreview(DateTime today) {
    if (!isDateRangeValid) return null;
    final start = startDate.dateOnly;
    final day = today.dateOnly.isAfter(start) ? today.dateOnly : start;
    return _safeToSpend.calculate(
      SafeToSpendInput(
        budgetId: '',
        budgetName: budgetName,
        currency: selectedCurrency.code,
        startDate: startDate,
        endDate: endDate,
        today: day,
        budgetAmount: isBudgetValid ? budgetAmount! : 0,
        periodSpent: 0,
        todaySpent: 0,
        // A new budget has no bills linked to it yet.
        commitments: const [],
      ),
    );
  }

  OnboardingState copyWith({
    int? currentPageIndex,
    String? budgetNameInput,
    String? monthlyBudgetInput,
    double? parsedBudget,
    bool clearParsedBudget = false,
    String? budgetValidationError,
    bool clearBudgetValidationError = false,
    String? dateValidationError,
    bool clearDateValidationError = false,
    CurrencyEntity? selectedCurrency,
    DateTime? startDate,
    DateTime? endDate,
    OnboardingStatus? status,
    String? errorMessage,
    bool? amountByDay,
    bool clearErrorMessage = false,
    OnboardingEnd? endPick,
    bool clearEndPick = false,
    OnboardingPayday? payday,
    bool? currencyIsFallback,
    OnboardingStartMoved? startMoved,
    bool clearStartMoved = false,
  }) {
    return OnboardingState(
      currentPageIndex: currentPageIndex ?? this.currentPageIndex,
      budgetNameInput: budgetNameInput ?? this.budgetNameInput,
      monthlyBudgetInput: monthlyBudgetInput ?? this.monthlyBudgetInput,
      parsedBudget: clearParsedBudget
          ? null
          : (parsedBudget ?? this.parsedBudget),
      budgetValidationError: clearBudgetValidationError
          ? null
          : (budgetValidationError ?? this.budgetValidationError),
      dateValidationError: clearDateValidationError
          ? null
          : (dateValidationError ?? this.dateValidationError),
      selectedCurrency: selectedCurrency ?? this.selectedCurrency,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      amountByDay: amountByDay ?? this.amountByDay,
      endPick: clearEndPick ? null : (endPick ?? this.endPick),
      payday: payday ?? this.payday,
      currencyIsFallback: currencyIsFallback ?? this.currencyIsFallback,
      startMoved: clearStartMoved ? null : (startMoved ?? this.startMoved),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    currentPageIndex,
    budgetNameInput,
    monthlyBudgetInput,
    parsedBudget,
    budgetValidationError,
    dateValidationError,
    selectedCurrency,
    startDate,
    endDate,
    status,
    errorMessage,
    amountByDay,
    endPick,
    payday,
    currencyIsFallback,
    startMoved,
  ];
}
