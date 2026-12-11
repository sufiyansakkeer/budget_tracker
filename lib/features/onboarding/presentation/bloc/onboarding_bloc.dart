import 'dart:async';

import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../budget/domain/repository/budget_repository.dart';
import '../../../../core/currency/currency_provider.dart';
import '../../../../core/domain/entities/budget_entity.dart';
import '../../domain/usecases/create_budget_usecase.dart';
import 'onboarding_event.dart';
import '../../../settings/domain/entities/currency_entity.dart';
import '../../../settings/domain/entities/settings_failure.dart';
import '../../../settings/domain/usecases/update_currency_usecase.dart';
import 'onboarding_state.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/currency/money_input.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/errors/user_facing_error.dart';
import '../../../../core/constants/app_copy.dart';
import '../../../../core/events/refresh_bus.dart';

class OnboardingBloc extends Bloc<OnboardingEvent, OnboardingState> {
  final CreateBudgetUseCase createBudgetUseCase;
  final BudgetRepository budgetRepository;
  final UpdateCurrencyUseCase updateCurrencyUseCase;
  final CurrencyProvider currencyProvider;

  /// One id for every submit, so a retry rewrites the same budget.
  final String _budgetId = const Uuid().v4();

  /// "Now", for today's date in the limits; replaced in tests.
  final DateTime Function() _clock;

  /// The day the dates were last laid out on: a new day moves a start
  /// the person never touched ([RefreshBuses.day]).
  DateTime _laidOutOn;

  /// Whether the person picked the start themselves (the start sheet).
  bool _startPicked = false;

  StreamSubscription<void>? _daySubscription;

  OnboardingBloc({
    required this.createBudgetUseCase,
    required this.budgetRepository,
    required this.updateCurrencyUseCase,
    required this.currencyProvider,
    DateTime Function() clock = DateTime.now,
  }) : _clock = clock,
       _laidOutOn = clock().dateOnly,
       super(
         OnboardingState(
           startDate: clock().dateOnly,
           endDate: clock().dateOnly.addDays(30),
           endPick: OnboardingEnd.month,
         ),
       ) {
    on<OnboardingInitEvent>(_onInit);
    on<OnboardingPageChangedEvent>(_onPageChanged);
    on<OnboardingBudgetNameChangedEvent>(_onBudgetNameChanged);
    on<OnboardingBudgetInputChangedEvent>(_onBudgetInputChanged);
    on<OnboardingCurrencySelectedEvent>(_onCurrencySelected);
    on<OnboardingStartDateChangedEvent>(_onStartDateChanged);
    on<OnboardingEndDateChangedEvent>(_onEndDateChanged);
    on<OnboardingPeriodLengthChangedEvent>(_onPeriodLengthChanged);
    on<OnboardingEndPickedEvent>(_onEndPicked);
    on<OnboardingPaydaySetEvent>(_onPaydaySet);
    on<OnboardingSubmittedEvent>(_onSubmitted);
    on<OnboardingRestoredEvent>(_onRestored);
    on<OnboardingAmountModeChangedEvent>(
      (event, emit) => emit(state.copyWith(amountByDay: event.byDay)),
    );
    on<OnboardingDayChangedEvent>(_onDayChanged);

    // Left open past midnight, "today" moves on with the rest of the app.
    _daySubscription = RefreshBuses.day.changes.listen((_) {
      if (!isClosed) add(const OnboardingDayChangedEvent());
    });
  }

  @override
  Future<void> close() {
    _daySubscription?.cancel();
    return super.close();
  }

  void _onInit(OnboardingInitEvent event, Emitter<OnboardingState> emit) {
    final today = _today();
    _laidOutOn = today;
    _startPicked = false;
    final region = currencyForRegion(event.localeCountryCode);
    emit(
      state.copyWith(
        startDate: today,
        endDate: today.addDays(30),
        endPick: OnboardingEnd.month,
        clearDateValidationError: true,
        clearStartMoved: true,
        selectedCurrency: region ?? availableCurrencies.first,
        currencyIsFallback: region == null,
      ),
    );
  }

  /// The currency of the phone's region ([countryCode], "IN"), or null
  /// when the region has none of the app's currencies.
  static CurrencyEntity? currencyForRegion(String? countryCode) {
    if (countryCode == null) return null;
    final region = countryCode.toUpperCase();
    final code = _euroRegions.contains(region)
        ? 'EUR'
        : _regionCurrency[region];
    for (final currency in availableCurrencies) {
      if (currency.code == code) return currency;
    }
    return null;
  }

  static const Map<String, String> _regionCurrency = {
    'IN': 'INR',
    'US': 'USD',
    'AE': 'AED',
    'OM': 'OMR',
    'GB': 'GBP',
    'CA': 'CAD',
    'AU': 'AUD',
    'JP': 'JPY',
    'SG': 'SGD',
  };

  /// Regions that pay in euros: the eurozone and the places that use it.
  static const Set<String> _euroRegions = {
    'AT', 'BE', 'BG', 'HR', 'CY', 'EE', 'FI', 'FR', 'DE', 'GR', 'IE', //
    'IT', 'LV', 'LT', 'LU', 'MT', 'NL', 'PT', 'SK', 'SI', 'ES', //
    'AD', 'MC', 'SM', 'VA', 'ME', 'XK',
  };

  /// A new day while onboarding is open. A start the person never touched
  /// moves to the new today, and an end that counts from it moves with it
  /// (a named end, such as the end of the month, stays). A start they
  /// picked stays put.
  void _onDayChanged(
    OnboardingDayChangedEvent event,
    Emitter<OnboardingState> emit,
  ) {
    final today = _today();
    final before = _laidOutOn;
    if (!today.isAfter(before)) return;
    _laidOutOn = today;
    if (_startPicked || state.startDate != before) {
      // Only the limits move: the dates themselves stay.
      return _emitDates(
        state.startDate,
        state.endDate,
        today,
        emit,
        state.endPick,
      );
    }
    _moveStart(today, today, emit, atMidnight: true);
  }

  void _onPageChanged(
    OnboardingPageChangedEvent event,
    Emitter<OnboardingState> emit,
  ) {
    emit(state.copyWith(currentPageIndex: event.pageIndex));
  }

  void _onBudgetNameChanged(
    OnboardingBudgetNameChangedEvent event,
    Emitter<OnboardingState> emit,
  ) {
    // An empty name is fine (the suggestion is saved); a long one is cut
    // at the cap, counted in characters as the field counts them.
    final name = event.name.characters
        .take(OnboardingState.nameMaxLength)
        .toString();
    emit(state.copyWith(budgetNameInput: name));
  }

  void _onBudgetInputChanged(
    OnboardingBudgetInputChangedEvent event,
    Emitter<OnboardingState> emit,
  ) {
    _applyBudgetInput(event.budgetInput, emit);
  }

  /// Checks [rawInput] against the budget rules for the chosen currency and
  /// stores it. Run again when the currency changes: 12.125 is fine in OMR
  /// but not in INR.
  void _applyBudgetInput(String rawInput, Emitter<OnboardingState> emit) {
    final input = rawInput.trim();
    final value = double.tryParse(input);
    final error = input.isEmpty
        ? ValidationCopy.amountEmpty
        : value == null
        ? ValidationCopy.amountInvalid
        : value <= 0
        ? ValidationCopy.amountNotPositive
        : !MoneyMath.isWithinLimit(value)
        ? ValidationCopy.amountTooLarge
        : MoneyInput.decimalsError(input, state.selectedCurrency.code);
    if (error != null) {
      emit(
        state.copyWith(
          monthlyBudgetInput: input,
          clearParsedBudget: true,
          budgetValidationError: error,
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        monthlyBudgetInput: input,
        parsedBudget: value,
        clearBudgetValidationError: true,
      ),
    );
  }

  void _onCurrencySelected(
    OnboardingCurrencySelectedEvent event,
    Emitter<OnboardingState> emit,
  ) {
    final found = availableCurrencies.firstWhere(
      (c) => c.code == event.code,
      orElse: () => CurrencyEntity(
        code: event.code,
        symbol: event.symbol,
        name: event.code,
      ),
    );
    emit(state.copyWith(selectedCurrency: found, currencyIsFallback: false));
    if (state.monthlyBudgetInput.isNotEmpty) {
      _applyBudgetInput(state.monthlyBudgetInput, emit);
    }
  }

  void _onStartDateChanged(
    OnboardingStartDateChangedEvent event,
    Emitter<OnboardingState> emit,
  ) {
    _startPicked = true;
    _moveStart(event.date.dateOnly, _today(), emit);
  }

  /// Moves the start to [newStart], keeping a named end named, else the
  /// length. [atMidnight]: a new day moved it, which the state says.
  void _moveStart(
    DateTime newStart,
    DateTime today,
    Emitter<OnboardingState> emit, {
    bool atMidnight = false,
  }) {
    OnboardingStartMoved? moved(DateTime end) => !atMidnight
        ? null
        : end == state.endDate
        ? OnboardingStartMoved.start
        : OnboardingStartMoved.startAndEnd;
    // A named end stays named: "End of December" stays the 31st, a payday
    // the day before it, when the new start allows it.
    final pick = state.endPick;
    if (pick != null) {
      final end = OnboardingEnds.endFor(
        pick,
        newStart,
        today,
        payday: state.payday,
      );
      if (end != null) {
        return _emitDates(newStart, end, today, emit, pick, moved(end));
      }
    }
    // Keep the same number of days when the start moves, as the budget
    // form does: keeping the end shortened the period without saying so.
    // Then keep the end within the limits: at least a day after the start,
    // not before today, at most a year on.
    final length = calendarDaysBetween(state.startDate, state.endDate);
    var newEnd = newStart.addDays(length < 1 ? 1 : length);
    final earliest = _later(newStart.addDays(1), today);
    final latest = newStart.addDays(OnboardingState.longestDays - 1);
    if (newEnd.isBefore(earliest)) newEnd = earliest;
    if (newEnd.isAfter(latest)) newEnd = latest;
    _emitDates(newStart, newEnd, today, emit, null, moved(newEnd));
  }

  void _onEndDateChanged(
    OnboardingEndDateChangedEvent event,
    Emitter<OnboardingState> emit,
  ) {
    final today = _today();
    final end = event.date.dateOnly;
    // The pick stays only while the end is still the one it sets.
    final pick = state.endPick;
    final kept =
        pick != null &&
        OnboardingEnds.endFor(
              pick,
              state.startDate,
              today,
              payday: state.payday,
            ) ==
            end;
    _emitDates(state.startDate, end, today, emit, kept ? pick : null);
  }

  void _onPeriodLengthChanged(
    OnboardingPeriodLengthChangedEvent event,
    Emitter<OnboardingState> emit,
  ) {
    final today = _today();
    final days = event.days.clamp(
      state.shortestDaysOn(today),
      OnboardingState.longestDays,
    );
    // A drag or − / + leaves any named end: the rows never claim a length
    // the line doesn't have.
    _emitDates(state.startDate, state.startDate.addDays(days - 1), today, emit);
  }

  void _onEndPicked(
    OnboardingEndPickedEvent event,
    Emitter<OnboardingState> emit,
  ) {
    final today = _today();
    final end = OnboardingEnds.endFor(
      event.end,
      state.startDate,
      today,
      payday: state.payday,
    );
    if (end == null) return;
    _emitDates(state.startDate, end, today, emit, event.end);
  }

  void _onPaydaySet(
    OnboardingPaydaySetEvent event,
    Emitter<OnboardingState> emit,
  ) {
    final today = _today();
    final end = OnboardingEnds.endFor(
      OnboardingEnd.payday,
      state.startDate,
      today,
      payday: event.payday,
    );
    if (end == null) return;
    emit(
      state.copyWith(
        endDate: end,
        payday: event.payday,
        endPick: OnboardingEnd.payday,
        clearDateValidationError: true,
        clearStartMoved: true,
      ),
    );
  }

  void _emitDates(
    DateTime start,
    DateTime end,
    DateTime today,
    Emitter<OnboardingState> emit, [
    OnboardingEnd? pick,
    OnboardingStartMoved? moved,
  ]) {
    final error = OnboardingState.dateErrorFor(start, end, today);
    emit(
      state.copyWith(
        startDate: start,
        endDate: end,
        endPick: pick,
        clearEndPick: pick == null,
        dateValidationError: error,
        clearDateValidationError: error == null,
        startMoved: moved,
        clearStartMoved: moved == null,
      ),
    );
  }

  static DateTime _later(DateTime a, DateTime b) => a.isAfter(b) ? a : b;

  Future<void> _onSubmitted(
    OnboardingSubmittedEvent event,
    Emitter<OnboardingState> emit,
  ) async {
    if (!state.isAllValid) {
      emit(
        state.copyWith(
          status: OnboardingStatus.failure,
          errorMessage:
              state.budgetValidationError ??
              state.dateValidationError ??
              'Please complete all budget details',
        ),
      );
      return;
    }

    emit(
      state.copyWith(status: OnboardingStatus.loading, clearErrorMessage: true),
    );

    try {
      final now = DateTime.now();
      final budgetEntity = BudgetEntity(
        id: _budgetId,
        name: state.budgetName,
        monthlyAmount: state.budgetAmount!,
        remainingAmount: state.budgetAmount!,
        currency: state.selectedCurrency.code,
        startDate: state.startDate,
        endDate: state.endDate,
        createdAt: now,
        updatedAt: now,
      );

      // Budget, then active budget, then default currency, then
      // "onboarding done": the app leaves onboarding only once the budget is
      // in place. Preferences and the database can't share a transaction,
      // so a failed step is retried from the start, and the fixed id keeps
      // that to one budget.
      final currency = state.selectedCurrency;
      await createBudgetUseCase(budgetEntity);
      await budgetRepository.setActiveBudgetId(budgetEntity.id);
      // The chosen currency is also the default for later budgets.
      final saved = await updateCurrencyUseCase(currency.code, currency.symbol);
      if (saved case SettingsError(:final failure)) throw failure.message;
      currencyProvider.updateCurrency(currency.code, currency.symbol);
      await createBudgetUseCase.finishOnboarding();

      emit(state.copyWith(status: OnboardingStatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: OnboardingStatus.failure,
          errorMessage: userFacingError(
            '$e',
            forPeople: false,
            fallback: "Couldn't create your budget. Try again.",
          ),
        ),
      );
    }
  }

  Future<void> _onRestored(
    OnboardingRestoredEvent event,
    Emitter<OnboardingState> emit,
  ) async {
    emit(
      state.copyWith(status: OnboardingStatus.loading, clearErrorMessage: true),
    );
    try {
      await createBudgetUseCase.finishOnboarding();
      emit(state.copyWith(status: OnboardingStatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: OnboardingStatus.failure,
          errorMessage: userFacingError(
            '$e',
            forPeople: false,
            fallback:
                "Backup restored, but couldn't finish setting up. Try "
                'again.',
          ),
        ),
      );
    }
  }

  // Budget periods are calendar dates. Storing the moment onboarding ran
  // gave the first budget a time of day, which day counts done on raw
  // timestamps (week share, "Day X of N", this preview) got wrong by one.
  DateTime _today() => _clock().dateOnly;
}
