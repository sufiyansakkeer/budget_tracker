import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/constants/app_copy.dart';
import 'package:monivo/core/currency/currency_provider.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_event.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_state.dart';
import 'package:monivo/features/settings/domain/usecases/load_settings_usecase.dart';

import '../onboarding_fakes.dart';

/// "Today" in these tests: Sat 5 Dec 2026.
final _today = DateTime(2026, 12, 5);

void main() {
  late FakeOnboardingRepository onboardingRepository;
  late FakeBudgetRepository budgetRepository;
  late FakeSettingsRepository settingsRepository;
  late CurrencyProvider currencyProvider;

  setUp(() {
    onboardingRepository = FakeOnboardingRepository();
    budgetRepository = FakeBudgetRepository();
    settingsRepository = FakeSettingsRepository();
    currencyProvider = CurrencyProvider(
      loadSettingsUseCase: LoadSettingsUseCase(repository: settingsRepository),
    );
  });

  OnboardingBloc buildBloc() => buildOnboardingBloc(
    onboardingRepository: onboardingRepository,
    budgetRepository: budgetRepository,
    settingsRepository: settingsRepository,
    currencyProvider: currencyProvider,
    // Mid-morning, so dates are taken without their time of day.
    clock: () => DateTime(2026, 12, 5, 10, 30),
  );

  group('Budget input INVALID -> VALID transition', () {
    blocTest<OnboardingBloc, OnboardingState>(
      'entering a valid budget enables continue',
      build: buildBloc,
      act: (bloc) => bloc.add(const OnboardingBudgetInputChangedEvent('30000')),
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.parsedBudget, 'parsedBudget', 30000.0)
            .having((s) => s.budgetValidationError, 'error', isNull)
            .having((s) => s.isBudgetValid, 'isBudgetValid', isTrue),
      ],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'clearing input sets error and disables continue',
      build: buildBloc,
      act: (bloc) {
        bloc.add(const OnboardingBudgetInputChangedEvent('30000'));
        bloc.add(const OnboardingBudgetInputChangedEvent(''));
      },
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.parsedBudget, 'parsedBudget', 30000.0)
            .having((s) => s.isBudgetValid, 'isBudgetValid', isTrue),
        isA<OnboardingState>()
            .having((s) => s.parsedBudget, 'parsedBudget', isNull)
            .having((s) => s.isBudgetValid, 'isBudgetValid', isFalse)
            .having((s) => s.budgetValidationError, 'error', isNotEmpty),
      ],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      're-entering a valid budget after clearing clears error and re-enables continue',
      build: buildBloc,
      act: (bloc) {
        bloc.add(const OnboardingBudgetInputChangedEvent('30000'));
        bloc.add(const OnboardingBudgetInputChangedEvent(''));
        bloc.add(const OnboardingBudgetInputChangedEvent('30000'));
      },
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.parsedBudget, 'parsedBudget', 30000.0)
            .having((s) => s.isBudgetValid, 'isBudgetValid', isTrue),
        isA<OnboardingState>()
            .having((s) => s.parsedBudget, 'parsedBudget', isNull)
            .having((s) => s.isBudgetValid, 'isBudgetValid', isFalse),
        isA<OnboardingState>()
            .having((s) => s.parsedBudget, 'parsedBudget', 30000.0)
            .having((s) => s.budgetValidationError, 'error', isNull)
            .having((s) => s.isBudgetValid, 'isBudgetValid', isTrue),
      ],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      're-entering a different valid budget after clearing re-enables continue',
      build: buildBloc,
      act: (bloc) {
        bloc.add(const OnboardingBudgetInputChangedEvent('30000'));
        bloc.add(const OnboardingBudgetInputChangedEvent(''));
        bloc.add(const OnboardingBudgetInputChangedEvent('50000'));
      },
      expect: () => [
        isA<OnboardingState>().having(
          (s) => s.parsedBudget,
          'parsedBudget',
          30000.0,
        ),
        isA<OnboardingState>()
            .having((s) => s.parsedBudget, 'parsedBudget', isNull)
            .having((s) => s.isBudgetValid, 'isBudgetValid', isFalse),
        isA<OnboardingState>()
            .having((s) => s.parsedBudget, 'parsedBudget', 50000.0)
            .having((s) => s.budgetValidationError, 'error', isNull)
            .having((s) => s.isBudgetValid, 'isBudgetValid', isTrue),
      ],
    );
  });

  group('the name (Ready): never in the way', () {
    blocTest<OnboardingBloc, OnboardingState>(
      'an empty name is valid',
      build: buildBloc,
      seed: () => OnboardingState(
        startDate: _today,
        endDate: _today.add(const Duration(days: 30)),
        monthlyBudgetInput: '30000',
        parsedBudget: 30000,
      ),
      act: (bloc) => bloc.add(const OnboardingBudgetNameChangedEvent(' ')),
      verify: (bloc) {
        expect(bloc.state.budgetNameInput, ' ');
        expect(bloc.state.isAllValid, isTrue);
        expect(bloc.state.budgetName, 'December');
      },
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'a name is cut at ${OnboardingState.nameMaxLength} characters',
      build: buildBloc,
      act: (bloc) => bloc.add(OnboardingBudgetNameChangedEvent('a' * 45)),
      verify: (bloc) => expect(
        bloc.state.budgetNameInput,
        'a' * OnboardingState.nameMaxLength,
      ),
    );

    test('budgetName is the typed name, trimmed, or the suggestion', () {
      final draft = OnboardingState(
        startDate: _today,
        endDate: DateTime(2027, 1, 4),
      );
      expect(draft.budgetName, 'December');
      expect(draft.copyWith(budgetNameInput: '   ').budgetName, 'December');
      expect(
        draft.copyWith(budgetNameInput: '  Trip to Goa ').budgetName,
        'Trip to Goa',
      );
    });

    blocTest<OnboardingBloc, OnboardingState>(
      'an empty name saves the suggestion',
      build: buildBloc,
      seed: () => OnboardingState(
        startDate: _today,
        endDate: DateTime(2027, 1, 4),
        monthlyBudgetInput: '30000',
        parsedBudget: 30000,
      ),
      act: (bloc) => bloc.add(const OnboardingSubmittedEvent()),
      verify: (bloc) =>
          expect(onboardingRepository.createdBudget!.name, 'December'),
    );
  });

  group('suggestedName (the spec, §4.3)', () {
    String suggest(DateTime start, DateTime end) =>
        OnboardingState(startDate: start, endDate: end).suggestedName;

    test('1: start and end in the same month and year: that month', () {
      expect(
        suggest(DateTime(2026, 12, 1), DateTime(2026, 12, 31)),
        'December',
      );
      // The same month a year apart is not the same month.
      expect(suggest(DateTime(2026, 12, 1), DateTime(2027, 12, 1)), 'Personal');
    });

    test('2: 35 days or less ending by the 7th: the start\'s month', () {
      // The default, today to today + 30.
      expect(suggest(_today, DateTime(2027, 1, 4)), 'December');
      // Exactly 35 days apart, ending on the 7th.
      expect(suggest(DateTime(2026, 12, 3), DateTime(2027, 1, 7)), 'December');
    });

    test('3: 35 days or less ending later: both months, short', () {
      expect(suggest(DateTime(2026, 12, 20), DateTime(2027, 1, 20)), 'Dec–Jan');
      expect(suggest(DateTime(2026, 12, 4), DateTime(2027, 1, 8)), 'Dec–Jan');
    });

    test('4: longer than 35 days: "Personal"', () {
      expect(suggest(DateTime(2026, 12, 2), DateTime(2027, 1, 7)), 'Personal');
      expect(suggest(_today, DateTime(2027, 3, 5)), 'Personal');
    });
  });

  group('date limits (the spec, §2.3 and §4.3)', () {
    String? error(DateTime start, DateTime end) =>
        OnboardingState.dateErrorFor(start, end, _today);
    DateTime day(int offset) => DateTime(2026, 12, 5 + offset);

    test('2 to 366 days, both ends counted', () {
      expect(error(day(0), day(1)), isNull);
      expect(error(day(0), day(0)), OnboardingDateCopy.endTooSoon);
      expect(error(day(0), day(-3)), OnboardingDateCopy.endTooSoon);
      expect(error(day(0), day(365)), isNull);
      expect(error(day(0), day(366)), OnboardingDateCopy.tooLong);
    });

    test('the start runs from today − 31 to today + 365', () {
      expect(error(day(-31), day(5)), isNull);
      expect(error(day(-32), day(5)), OnboardingDateCopy.startOutOfRange);
      expect(error(day(365), day(400)), isNull);
      expect(error(day(366), day(400)), OnboardingDateCopy.startOutOfRange);
    });

    test('the end can\'t be before today', () {
      expect(error(day(-10), day(0)), isNull);
      expect(error(day(-10), day(-1)), OnboardingDateCopy.alreadyOver);
    });

    test('the shortest period reaches today from a start that has passed', () {
      OnboardingState from(int offset) =>
          OnboardingState(startDate: day(offset), endDate: day(offset + 30));
      expect(from(0).shortestDaysOn(_today), 2);
      expect(from(-1).shortestDaysOn(_today), 2);
      expect(from(-4).shortestDaysOn(_today), 5);
      expect(from(3).shortestDaysOn(_today), 2);
    });

    blocTest<OnboardingBloc, OnboardingState>(
      'an end set past a limit is refused with the limit\'s words',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(OnboardingEndDateChangedEvent(day(366)))
        ..add(OnboardingEndDateChangedEvent(day(365))),
      expect: () => [
        isA<OnboardingState>()
            .having(
              (s) => s.dateValidationError,
              'error',
              OnboardingDateCopy.tooLong,
            )
            .having((s) => s.isDateRangeValid, 'valid', isFalse),
        isA<OnboardingState>()
            .having((s) => s.dateValidationError, 'error', isNull)
            .having((s) => s.periodDays, 'days', 366),
      ],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'a length is clamped to 2 … 366 days',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const OnboardingPeriodLengthChangedEvent(1))
        ..add(const OnboardingPeriodLengthChangedEvent(400))
        ..add(const OnboardingPeriodLengthChangedEvent(31)),
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.endDate, 'end', day(1))
            .having((s) => s.dateValidationError, 'error', isNull),
        isA<OnboardingState>()
            .having((s) => s.endDate, 'end', day(365))
            .having((s) => s.periodDays, 'days', 366),
        isA<OnboardingState>()
            .having((s) => s.endDate, 'end', DateTime(2027, 1, 4))
            .having((s) => s.periodDays, 'days', 31),
      ],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'with a start that has passed, the shortest length ends today',
      build: buildBloc,
      seed: () => OnboardingState(startDate: day(-4), endDate: day(26)),
      act: (bloc) => bloc.add(const OnboardingPeriodLengthChangedEvent(2)),
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.endDate, 'end', day(0))
            .having((s) => s.dateValidationError, 'error', isNull),
      ],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'moving the start back keeps the length, but never ends before today',
      build: buildBloc,
      seed: () => OnboardingState(startDate: day(0), endDate: day(9)),
      act: (bloc) => bloc.add(OnboardingStartDateChangedEvent(day(-20))),
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.startDate, 'start', day(-20))
            // −20 + 9 would end 11 days ago: the end is kept at today.
            .having((s) => s.endDate, 'end', day(0))
            .having((s) => s.dateValidationError, 'error', isNull),
      ],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'moving the start keeps a length over a year at the longest',
      build: buildBloc,
      // A longer draft than the limits allow (seeded, as no event makes
      // one).
      seed: () => OnboardingState(startDate: day(0), endDate: day(400)),
      act: (bloc) => bloc.add(OnboardingStartDateChangedEvent(day(1))),
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.endDate, 'end', day(366))
            .having((s) => s.periodDays, 'days', 366),
      ],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'a start out of range is refused',
      build: buildBloc,
      act: (bloc) => bloc.add(OnboardingStartDateChangedEvent(day(-40))),
      expect: () => [
        isA<OnboardingState>().having(
          (s) => s.dateValidationError,
          'error',
          OnboardingDateCopy.startOutOfRange,
        ),
      ],
    );
  });

  group('Date input INVALID -> VALID transition', () {
    blocTest<OnboardingBloc, OnboardingState>(
      'invalid end date sets error and a later end date clears it',
      build: buildBloc,
      act: (bloc) {
        bloc.add(OnboardingStartDateChangedEvent(_today));
        bloc.add(OnboardingEndDateChangedEvent(_today));
        bloc.add(OnboardingEndDateChangedEvent(DateTime(2027, 1, 4)));
      },
      expect: () => [
        isA<OnboardingState>().having(
          (s) => s.isDateRangeValid,
          'isDateRangeValid',
          isTrue,
        ),
        isA<OnboardingState>()
            .having((s) => s.isDateRangeValid, 'isDateRangeValid', isFalse)
            .having(
              (s) => s.dateValidationError,
              'error',
              OnboardingDateCopy.endTooSoon,
            ),
        isA<OnboardingState>()
            .having((s) => s.isDateRangeValid, 'isDateRangeValid', isTrue)
            .having((s) => s.dateValidationError, 'error', isNull),
      ],
    );
  });

  group('Submit', () {
    test('Amount opens on "In total"', () {
      final bloc = buildBloc();
      addTearDown(bloc.close);
      expect(bloc.state.amountByDay, isFalse);
    });

    blocTest<OnboardingBloc, OnboardingState>(
      'by the day, the budget amount is the daily target times the days',
      build: buildBloc,
      seed: () => OnboardingState(
        startDate: DateTime(2026, 8, 1),
        endDate: DateTime(2026, 8, 31),
        budgetNameInput: 'Personal',
        monthlyBudgetInput: '1000',
        parsedBudget: 1000.0,
        amountByDay: true,
      ),
      act: (bloc) => bloc.add(const OnboardingSubmittedEvent()),
      verify: (bloc) {
        expect(onboardingRepository.createdBudget!.monthlyAmount, 31000.0);
      },
    );

    blocTest<OnboardingBloc, OnboardingState>(
      '"A day" is one tap away',
      build: buildBloc,
      act: (bloc) => bloc.add(const OnboardingAmountModeChangedEvent(true)),
      verify: (bloc) => expect(bloc.state.amountByDay, isTrue),
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'valid form proceeds to success and persists budget',
      build: buildBloc,
      seed: () => OnboardingState(
        startDate: DateTime(2026, 8, 1),
        endDate: DateTime(2026, 8, 31),
        budgetNameInput: 'Personal',
        monthlyBudgetInput: '30000',
        parsedBudget: 30000.0,
      ),
      act: (bloc) => bloc.add(const OnboardingSubmittedEvent()),
      expect: () => [
        isA<OnboardingState>().having(
          (s) => s.status,
          'status',
          OnboardingStatus.loading,
        ),
        isA<OnboardingState>().having(
          (s) => s.status,
          'status',
          OnboardingStatus.success,
        ),
      ],
      verify: (bloc) {
        expect(onboardingRepository.createdBudget, isNotNull);
        expect(onboardingRepository.createdBudget!.monthlyAmount, 30000.0);
        expect(onboardingRepository.isFirstLaunch, isFalse);
      },
    );

    test('a failed step leaves onboarding open, and a retry makes no second '
        'budget', () async {
      budgetRepository.failActivations = 1;
      final bloc = buildBloc()
        ..emit(
          OnboardingState(
            startDate: DateTime(2026, 8, 1),
            endDate: DateTime(2026, 8, 31),
            budgetNameInput: 'Personal',
            monthlyBudgetInput: '30000',
            parsedBudget: 30000.0,
          ),
        );

      bloc.add(const OnboardingSubmittedEvent());
      await bloc.stream.firstWhere((s) => s.status == OnboardingStatus.failure);
      // Not marked done: the app would leave onboarding with no active
      // budget.
      expect(onboardingRepository.isFirstLaunch, isTrue);

      bloc.add(const OnboardingSubmittedEvent());
      await bloc.stream.firstWhere((s) => s.status == OnboardingStatus.success);

      expect(onboardingRepository.createdIds, hasLength(1));
      expect(budgetRepository.activeId, onboardingRepository.createdIds.single);
      expect(onboardingRepository.isFirstLaunch, isFalse);
      await bloc.close();
    });

    test('the chosen currency becomes the app default (UX-016)', () async {
      // Let the provider's first settings read land before the submit.
      await Future<void>.delayed(Duration.zero);
      final bloc = buildBloc()
        ..emit(
          OnboardingState(
            startDate: DateTime(2026, 8, 1),
            endDate: DateTime(2026, 8, 31),
            budgetNameInput: 'Personal',
            monthlyBudgetInput: '30',
            parsedBudget: 30.0,
          ),
        )
        ..add(const OnboardingCurrencySelectedEvent(code: 'OMR', symbol: 'OMR'))
        ..add(const OnboardingSubmittedEvent());
      await bloc.stream.firstWhere((s) => s.status == OnboardingStatus.success);

      expect(onboardingRepository.createdBudget!.currency, 'OMR');
      expect(settingsRepository.savedCode, 'OMR');
      expect(currencyProvider.currencyCode, 'OMR');
      await bloc.close();
    });

    blocTest<OnboardingBloc, OnboardingState>(
      'invalid form does not proceed',
      build: buildBloc,
      seed: () => OnboardingState(
        startDate: DateTime(2026, 8, 1),
        endDate: DateTime(2026, 8, 31),
        budgetNameInput: 'Personal',
        monthlyBudgetInput: '30000',
        parsedBudget: 30000.0,
        budgetValidationError: 'Budget amount cannot be empty',
      ),
      act: (bloc) => bloc.add(const OnboardingSubmittedEvent()),
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.status, 'status', OnboardingStatus.failure)
            .having((s) => s.errorMessage, 'error', isNotNull),
      ],
      verify: (bloc) {
        expect(onboardingRepository.createdBudget, isNull);
      },
    );
  });

  group('dates are calendar dates (review: the first budget stored the '
      'moment onboarding ran)', () {
    bool isDateOnly(DateTime d) => d == DateTime(d.year, d.month, d.day);

    test(
      'the default period is today plus 30 calendar days, no time of day',
      () async {
        final bloc = buildBloc();
        addTearDown(bloc.close);
        bloc.add(const OnboardingInitEvent());
        final state = await bloc.stream.first;

        expect(isDateOnly(state.startDate), isTrue);
        expect(isDateOnly(state.endDate), isTrue);
        expect(state.startDate, _today);
        expect(state.endDate, DateTime(2027, 1, 4));
        expect(state.periodDays, 31);
      },
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'picked dates are stored without their time of day',
      build: buildBloc,
      act: (bloc) {
        bloc.add(
          OnboardingStartDateChangedEvent(DateTime(2026, 12, 8, 11, 20)),
        );
        bloc.add(OnboardingEndDateChangedEvent(DateTime(2026, 12, 31, 18, 5)));
      },
      skip: 1,
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.startDate, 'startDate', DateTime(2026, 12, 8))
            .having((s) => s.endDate, 'endDate', DateTime(2026, 12, 31)),
      ],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'a start after the end keeps the period length (UX-044)',
      build: buildBloc,
      seed: () => OnboardingState(
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 5),
      ),
      act: (bloc) =>
          bloc.add(OnboardingStartDateChangedEvent(DateTime(2026, 12, 7, 23))),
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.startDate, 'startDate', DateTime(2026, 12, 7))
            .having((s) => s.endDate, 'endDate', DateTime(2026, 12, 11)),
      ],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'moving the start later keeps the period length, not the end '
      '(UX-044)',
      // The audit's repro, moved to this month: 10 Dec to 9 Jan, start
      // moved to 1 Jan, gave a 9-day budget.
      build: buildBloc,
      seed: () => OnboardingState(
        startDate: DateTime(2026, 12, 10),
        endDate: DateTime(2027, 1, 9),
      ),
      act: (bloc) =>
          bloc.add(OnboardingStartDateChangedEvent(DateTime(2027, 1, 1))),
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.startDate, 'startDate', DateTime(2027, 1, 1))
            .having((s) => s.endDate, 'endDate', DateTime(2027, 1, 31)),
      ],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'a start moved after an invalid end gives a one-day-long period',
      build: buildBloc,
      seed: () => OnboardingState(
        startDate: DateTime(2026, 12, 15),
        endDate: DateTime(2026, 12, 12),
        dateValidationError: 'End date must be after start date',
      ),
      act: (bloc) =>
          bloc.add(OnboardingStartDateChangedEvent(DateTime(2026, 12, 16))),
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.endDate, 'endDate', DateTime(2026, 12, 17))
            .having((s) => s.dateValidationError, 'error', isNull),
      ],
    );
  });

  group('UX-042: a backup restored on Welcome finishes onboarding', () {
    test('onboarding is marked done and leaves for Home, with no budget '
        'made', () async {
      final bloc = buildBloc();
      addTearDown(bloc.close);

      bloc.add(const OnboardingRestoredEvent());
      final done = await bloc.stream.firstWhere(
        (s) => s.status == OnboardingStatus.success,
      );

      expect(done.status, OnboardingStatus.success);
      expect(onboardingRepository.isFirstLaunch, isFalse);
      expect(onboardingRepository.createdBudget, isNull);
    });
  });

  group('the amount follows the budget rules', () {
    test('an amount past the limit is refused, not taken on', () async {
      final bloc = buildBloc();
      addTearDown(bloc.close);
      bloc.add(
        const OnboardingCurrencySelectedEvent(code: 'OMR', symbol: 'OMR'),
      );
      bloc.add(const OnboardingBudgetInputChangedEvent('10000000000000'));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.parsedBudget, isNull);
      expect(bloc.state.budgetValidationError, isNotNull);
    });

    test('changing the currency checks the amount again', () async {
      // 12.125 is fine in OMR (three decimals) but not in INR (two).
      final bloc = buildBloc();
      addTearDown(bloc.close);
      bloc.add(
        const OnboardingCurrencySelectedEvent(code: 'OMR', symbol: 'OMR'),
      );
      bloc.add(const OnboardingBudgetInputChangedEvent('12.125'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state.parsedBudget, 12.125);

      bloc.add(const OnboardingCurrencySelectedEvent(code: 'INR', symbol: '₹'));
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.parsedBudget, isNull);
      expect(bloc.state.budgetValidationError, isNotNull);
    });
  });

  group('UX-092: the same words as the other forms', () {
    blocTest<OnboardingBloc, OnboardingState>(
      'an empty, a zero and a too-large amount',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const OnboardingBudgetInputChangedEvent(''))
        ..add(const OnboardingBudgetInputChangedEvent('0'))
        ..add(const OnboardingBudgetInputChangedEvent('1000000000000')),
      expect: () => [
        isA<OnboardingState>().having(
          (s) => s.budgetValidationError,
          'error',
          ValidationCopy.amountEmpty,
        ),
        isA<OnboardingState>().having(
          (s) => s.budgetValidationError,
          'error',
          ValidationCopy.amountNotPositive,
        ),
        isA<OnboardingState>().having(
          (s) => s.budgetValidationError,
          'error',
          ValidationCopy.amountTooLarge,
        ),
      ],
    );
  });

  group('named ends (the spec, T-04): a pick sets a real end', () {
    test('a new draft is "A month": 31 days', () {
      final bloc = buildBloc();
      addTearDown(bloc.close);
      expect(bloc.state.endPick, OnboardingEnd.month);
      expect(bloc.state.periodDays, 31);
    });

    blocTest<OnboardingBloc, OnboardingState>(
      '"Three months" ends Thu 4 Mar 2027; − / + clears the pick',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const OnboardingEndPickedEvent(OnboardingEnd.threeMonths))
        ..add(const OnboardingPeriodLengthChangedEvent(91)),
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.endDate, 'end', DateTime(2027, 3, 4))
            .having((s) => s.periodDays, 'days', 90)
            .having((s) => s.endPick, 'pick', OnboardingEnd.threeMonths),
        isA<OnboardingState>()
            .having((s) => s.periodDays, 'days', 91)
            .having((s) => s.endPick, 'pick', isNull),
      ],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'a payday keeps the draft\'s payday and ends the day before it',
      build: buildBloc,
      act: (bloc) =>
          bloc.add(const OnboardingPaydaySetEvent(OnboardingPayday.on(7))),
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.payday, 'payday', const OnboardingPayday.on(7))
            .having((s) => s.endPick, 'pick', OnboardingEnd.payday)
            .having((s) => s.endDate, 'end', DateTime(2026, 12, 6))
            .having((s) => s.periodDays, 'days', 2),
      ],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      '"Day before payday" without a payday does nothing',
      build: buildBloc,
      act: (bloc) =>
          bloc.add(const OnboardingEndPickedEvent(OnboardingEnd.payday)),
      expect: () => <OnboardingState>[],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'a new start keeps a named end named: "End of December" stays 31 Dec',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const OnboardingEndPickedEvent(OnboardingEnd.monthEnd))
        ..add(OnboardingStartDateChangedEvent(DateTime(2026, 12, 10))),
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.endDate, 'end', DateTime(2026, 12, 31))
            .having((s) => s.endPick, 'pick', OnboardingEnd.monthEnd),
        isA<OnboardingState>()
            .having((s) => s.startDate, 'start', DateTime(2026, 12, 10))
            .having((s) => s.endDate, 'end', DateTime(2026, 12, 31))
            .having((s) => s.endPick, 'pick', OnboardingEnd.monthEnd),
      ],
    );

    blocTest<OnboardingBloc, OnboardingState>(
      'an end set by date keeps the pick only when it is the pick\'s end',
      build: buildBloc,
      act: (bloc) => bloc
        ..add(const OnboardingEndPickedEvent(OnboardingEnd.monthEnd))
        ..add(OnboardingEndDateChangedEvent(DateTime(2027, 1, 4)))
        ..add(OnboardingEndDateChangedEvent(DateTime(2026, 12, 31))),
      expect: () => [
        isA<OnboardingState>()
            .having((s) => s.endDate, 'end', DateTime(2026, 12, 31))
            .having((s) => s.endPick, 'pick', OnboardingEnd.monthEnd),
        isA<OnboardingState>()
            .having((s) => s.endDate, 'end', DateTime(2027, 1, 4))
            .having((s) => s.endPick, 'pick', isNull),
        isA<OnboardingState>()
            .having((s) => s.endDate, 'end', DateTime(2026, 12, 31))
            .having((s) => s.endPick, 'pick', isNull),
      ],
    );
  });

  group('the currency comes from the phone\'s region', () {
    Future<OnboardingState> initIn(String? country) async {
      final bloc = buildBloc();
      addTearDown(bloc.close);
      bloc.add(OnboardingInitEvent(localeCountryCode: country));
      return bloc.stream.first;
    }

    test('India is rupees, said as is', () async {
      final state = await initIn('IN');
      expect(state.selectedCurrency.code, 'INR');
      expect(state.currencyIsFallback, isFalse);
    });

    test('a eurozone region is euros', () async {
      for (final country in ['DE', 'FR', 'ie', 'BG']) {
        final state = await initIn(country);
        expect(state.selectedCurrency.code, 'EUR', reason: country);
        expect(state.currencyIsFallback, isFalse);
      }
    });

    test('a region with none of the currencies falls back to rupees and '
        'says so until one is picked', () async {
      final bloc = buildBloc();
      addTearDown(bloc.close);
      bloc.add(const OnboardingInitEvent(localeCountryCode: 'BR'));
      final state = await bloc.stream.first;
      expect(state.selectedCurrency.code, 'INR');
      expect(state.currencyIsFallback, isTrue);

      bloc.add(const OnboardingCurrencySelectedEvent(code: 'INR', symbol: '₹'));
      final picked = await bloc.stream.first;
      expect(picked.currencyIsFallback, isFalse);
    });

    test('no region at all falls back too', () async {
      final state = await initIn(null);
      expect(state.selectedCurrency.code, 'INR');
      expect(state.currencyIsFallback, isTrue);
    });
  });

  group('left open past midnight', () {
    late DateTime now;
    OnboardingBloc buildAt() => buildOnboardingBloc(
      onboardingRepository: onboardingRepository,
      budgetRepository: budgetRepository,
      settingsRepository: settingsRepository,
      currencyProvider: currencyProvider,
      clock: () => now,
    );

    Future<OnboardingState> nextDay(OnboardingBloc bloc) async {
      now = DateTime(2026, 12, 6, 0, 20);
      RefreshBuses.day.notifyChanged();
      return bloc.stream.firstWhere((s) => s.startDate != _today);
    }

    test('an untouched start moves to the new today and "A month" moves '
        'with it', () async {
      now = DateTime(2026, 12, 5, 23, 50);
      final bloc = buildAt();
      addTearDown(bloc.close);
      bloc.add(const OnboardingInitEvent(localeCountryCode: 'IN'));
      bloc.add(const OnboardingAmountModeChangedEvent(true));
      bloc.add(const OnboardingBudgetInputChangedEvent('1000'));
      await bloc.stream.firstWhere((s) => s.parsedBudget == 1000);
      expect(bloc.state.budgetAmount, 31000);

      final moved = await nextDay(bloc);
      expect(moved.startDate, DateTime(2026, 12, 6));
      expect(moved.endDate, DateTime(2027, 1, 5));
      expect(moved.periodDays, 31);
      expect(moved.budgetAmount, 31000);
      expect(moved.startMoved, OnboardingStartMoved.startAndEnd);
      // Home's first figure is the one typed.
      expect(
        moved.safeToSpendPreview(now)!.dailySafeToSpend,
        closeTo(1000, 0.001),
      );
    });

    test('a named end stays, and only the start is said to move', () async {
      now = DateTime(2026, 12, 5, 23, 50);
      final bloc = buildAt();
      addTearDown(bloc.close);
      bloc.add(const OnboardingInitEvent());
      bloc.add(const OnboardingEndPickedEvent(OnboardingEnd.monthEnd));
      await bloc.stream.firstWhere((s) => s.endPick == OnboardingEnd.monthEnd);

      final moved = await nextDay(bloc);
      expect(moved.startDate, DateTime(2026, 12, 6));
      expect(moved.endDate, DateTime(2026, 12, 31));
      expect(moved.startMoved, OnboardingStartMoved.start);
    });

    test('a start the person picked stays put', () async {
      now = DateTime(2026, 12, 5, 23, 50);
      final bloc = buildAt();
      addTearDown(bloc.close);
      bloc.add(const OnboardingInitEvent());
      bloc.add(OnboardingStartDateChangedEvent(DateTime(2026, 12, 5)));
      await bloc.stream.firstWhere((s) => s.endPick != null);

      now = DateTime(2026, 12, 6, 0, 20);
      RefreshBuses.day.notifyChanged();
      await pumpEventQueue();
      expect(bloc.state.startDate, DateTime(2026, 12, 5));
      expect(bloc.state.startMoved, isNull);
    });
  });
}
