import 'package:equatable/equatable.dart';

import 'onboarding_ends.dart';

abstract class OnboardingEvent extends Equatable {
  const OnboardingEvent();

  @override
  List<Object?> get props => [];
}

class OnboardingInitEvent extends OnboardingEvent {
  final String? localeCountryCode;

  const OnboardingInitEvent({this.localeCountryCode});

  @override
  List<Object?> get props => [localeCountryCode];
}

/// The calendar day changed while onboarding was open.
class OnboardingDayChangedEvent extends OnboardingEvent {
  const OnboardingDayChangedEvent();
}

/// The screen moved to step [pageIndex] (0 Welcome … 3 Ready).
class OnboardingPageChangedEvent extends OnboardingEvent {
  final int pageIndex;

  const OnboardingPageChangedEvent(this.pageIndex);

  @override
  List<Object?> get props => [pageIndex];
}

/// The name typed on Ready; capped at `OnboardingState.nameMaxLength`
/// characters. Empty is fine: the suggestion is saved.
class OnboardingBudgetNameChangedEvent extends OnboardingEvent {
  final String name;

  const OnboardingBudgetNameChangedEvent(this.name);

  @override
  List<Object?> get props => [name];
}

class OnboardingBudgetInputChangedEvent extends OnboardingEvent {
  final String budgetInput;

  const OnboardingBudgetInputChangedEvent(this.budgetInput);

  @override
  List<Object?> get props => [budgetInput];
}

class OnboardingCurrencySelectedEvent extends OnboardingEvent {
  final String code;
  final String symbol;

  const OnboardingCurrencySelectedEvent({
    required this.code,
    required this.symbol,
  });

  @override
  List<Object?> get props => [code, symbol];
}

/// A new start: the end keeps the period's length, clamped to the limits.
class OnboardingStartDateChangedEvent extends OnboardingEvent {
  final DateTime date;

  const OnboardingStartDateChangedEvent(this.date);

  @override
  List<Object?> get props => [date];
}

class OnboardingEndDateChangedEvent extends OnboardingEvent {
  final DateTime date;

  const OnboardingEndDateChangedEvent(this.date);

  @override
  List<Object?> get props => [date];
}

/// The period's length in days, both ends counted (the Dates ruler): the
/// end moves to start + [days] − 1, clamped to the shortest (2 days, or to
/// today for a start that has passed) and the longest (366).
class OnboardingPeriodLengthChangedEvent extends OnboardingEvent {
  final int days;

  const OnboardingPeriodLengthChangedEvent(this.days);

  @override
  List<Object?> get props => [days];
}

/// A named end was picked on the Dates step: the end moves to the one
/// [end] sets from the start ([OnboardingEnds.endFor]). Ignored when it
/// can't be set (no payday yet, or outside the limits).
class OnboardingEndPickedEvent extends OnboardingEvent {
  final OnboardingEnd end;

  const OnboardingEndPickedEvent(this.end);

  @override
  List<Object?> get props => [end];
}

/// The payday sheet's "End on …": keeps [payday] on the draft and picks
/// the day before it as the end.
class OnboardingPaydaySetEvent extends OnboardingEvent {
  final OnboardingPayday payday;

  const OnboardingPaydaySetEvent(this.payday);

  @override
  List<Object?> get props => [payday];
}

class OnboardingSubmittedEvent extends OnboardingEvent {
  const OnboardingSubmittedEvent();
}

/// A backup was restored from Welcome: it brought its own budgets, so
/// onboarding ends without making one.
class OnboardingRestoredEvent extends OnboardingEvent {
  const OnboardingRestoredEvent();
}

/// "A day" or "In total" for the amount.
class OnboardingAmountModeChangedEvent extends OnboardingEvent {
  final bool byDay;

  const OnboardingAmountModeChangedEvent(this.byDay);

  @override
  List<Object?> get props => [byDay];
}
