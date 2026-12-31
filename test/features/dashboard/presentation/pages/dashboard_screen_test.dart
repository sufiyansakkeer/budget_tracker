import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/presentation/widgets/money_map.dart';
import 'package:monivo/features/dashboard/domain/entities/recent_expense_entity.dart';
import 'package:monivo/features/dashboard/domain/entities/today_expense.dart';
import 'package:monivo/features/dashboard/presentation/line/line_stop.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/notifications/notification_permission_notice.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/fade_slide_in.dart';
import 'package:monivo/features/budget/domain/entities/budget_status.dart';
import 'package:monivo/features/budget/domain/entities/budget_summary_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up.dart';
import 'package:monivo/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:monivo/features/pay_later/presentation/bloc/pay_later_summary_cubit.dart';
import 'package:monivo/features/settings/domain/entities/app_settings.dart';
import 'package:monivo/features/settings/domain/repository/settings_repository.dart';
import 'package:monivo/features/settings/domain/usecases/load_settings_usecase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/safe_to_spend_fixtures.dart';
import '../../../pay_later/presentation/fake_pay_later_summary_cubit.dart';

/// A DashboardBloc that only holds a given state; events are ignored.
class _StaticDashboardBloc extends Bloc<DashboardEvent, DashboardState>
    implements DashboardBloc {
  final List<DashboardEvent> received = [];

  _StaticDashboardBloc(super.initialState) {
    on<DashboardEvent>((event, _) => received.add(event));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Enough of ManageBudgetUseCase for the ActiveBudgetSelector.
class _FakeManageBudget implements ManageBudgetUseCase {
  @override
  Future<BudgetEntity?> getActive() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Saved settings at their defaults: reminders on.
class _DefaultSettings implements SettingsRepository {
  @override
  Future<AppSettings> loadSettings() async => const AppSettings();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() async {
    await getIt.reset();
    getIt.registerSingleton<ManageBudgetUseCase>(_FakeManageBudget());
  });

  tearDown(() async {
    await getIt.reset();
  });

  Future<_StaticDashboardBloc> pump(
    WidgetTester tester,
    DashboardState state, {
    double width = 540,
    double height = 2000,
  }) async {
    final bloc = _StaticDashboardBloc(state);
    addTearDown(bloc.close);
    final payLater = FakePayLaterSummaryCubit();
    addTearDown(payLater.close);
    tester.view.physicalSize = Size(width * 2, height * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<DashboardBloc>.value(value: bloc),
            BlocProvider<PayLaterSummaryCubit>.value(value: payLater),
          ],
          child: const DashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return bloc;
  }

  BudgetSummaryEntity summaryFor(String currency) => BudgetSummaryEntity(
    monthlyAmount: 22000,
    remainingBudget: 22000,
    totalSpent: 0,
    todaySpending: 0,
    remainingDays: 22,
    daysPassed: 10,
    dailySafeSpending: 1000,
    budgetUtilization: 0,
    spendingPercentage: 0,
    remainingPercentage: 100,
    averageDailySpending: 0,
    expectedPeriodEndSpending: 0,
    expectedSavings: 0,
    expectedOverspending: 0,
    todayOverspending: 0,
    status: BudgetStatus.underBudget,
    currency: currency,
    startDate: DateTime(2026, 8, 1),
    endDate: DateTime(2026, 8, 31),
  );

  testWidgets('Home offers notifications once while they are blocked', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    getIt.registerSingleton<NotificationPermission>(
      NotificationPermission(
        isAllowed: () async => false,
        request: () async => false,
      ),
    );
    getIt.registerSingleton<LoadSettingsUseCase>(
      LoadSettingsUseCase(repository: _DefaultSettings()),
    );
    final entity = safeToSpend();
    await pump(
      tester,
      DashboardLoaded(
        budgetSummary: summaryFor('INR'),
        recentExpenses: const [],
        insights: const [],
        budgetDailyLimits: [limitFor(entity)],
        activeBudgetId: 'b1',
      ),
    );

    expect(find.text("Get Today's Safe Spending each morning"), findsOneWidget);
  });

  testWidgets('a not-started active budget previews its first day, not '
      'for today', (tester) async {
    final entity = safeToSpend(
      today: DateTime(2026, 7, 25),
      commitments: [bill('rent', 12000, DateTime(2026, 8, 5), title: 'Rent')],
    );
    await pump(
      tester,
      DashboardNotRunning(activeBudgetId: 'b1', safeToSpend: entity),
    );

    expect(find.byKey(const ValueKey('paused_b1')), findsOneWidget);
    expect(find.text('Not started'), findsOneWidget);
    expect(find.text('in 7 days'), findsOneWidget);
    // (22,000 − 12,000) ÷ 31 days, floored.
    expect(find.text('₹322.58'), findsNothing, reason: 'drawn in parts');
    expect(
      find.bySemanticsLabel(RegExp(r'first day’s Safe Spending: ₹322\.58')),
      findsOneWidget,
    );
    expect(find.textContaining('₹10,000'), findsOneWidget);
    // No other budget runs today: said, so spending now isn't lost.
    expect(find.byKey(const Key('noBudgetToday')), findsOneWidget);
    expect(find.text('Start it today instead?'), findsOneWidget);
    // The old card and breakdown are gone.
    expect(find.text('Couldn’t load Today'), findsNothing);
  });

  testWidgets('on a tablet Coming up moves into a second column', (
    tester,
  ) async {
    final entity = safeToSpend(today: DateTime(2026, 7, 25));
    final state = DashboardNotRunning(
      activeBudgetId: 'b1',
      safeToSpend: entity,
    );

    await pump(tester, state, width: 1000);
    final hero = tester.getRect(find.byKey(const ValueKey('paused_b1')));
    final coming = tester.getRect(find.text('Coming up'));
    expect(coming.left, greaterThan(hero.right), reason: 'beside the hero');
    expect(coming.top, lessThan(hero.bottom), reason: 'level with it');

    await pump(tester, state);
    final phoneHero = tester.getRect(find.byKey(const ValueKey('paused_b1')));
    final phoneComing = tester.getRect(find.text('Coming up'));
    expect(phoneComing.top, greaterThan(phoneHero.bottom), reason: 'below');
  });

  testWidgets('an ended active budget says how it went; without a plan the '
      'prefilled form starts the next period', (tester) async {
    final entity = safeToSpend(today: DateTime(2026, 9, 5), periodSpent: 20000);
    await pump(
      tester,
      DashboardNotRunning(activeBudgetId: 'b1', safeToSpend: entity),
    );

    expect(find.text('Groceries ended Mon 31 Aug'), findsOneWidget);
    expect(find.text('Groceries closed ₹2,000 under'), findsOneWidget);
    expect(find.text('Start new budget period'), findsOneWidget);
  });

  // A bill no budget sets aside is a stop on the line (with "Link bills"
  // in its sheet), not a notice under the figure.
  testWidgets('a running budget shows today, then how it’s worked out; a '
      'bill not linked is a stop on the line, not a notice', (tester) async {
    final entity = safeToSpend(
      unlinked: const UnlinkedCommitmentSummary(count: 1, total: 800),
    );
    await pump(
      tester,
      DashboardLoaded(
        budgetSummary: summaryFor('INR'),
        recentExpenses: const [],
        insights: const [],
        budgetDailyLimits: [limitFor(entity)],
        activeBudgetId: 'b1',
        lineStops: [
          LineStop(
            day: DateTime(2026, 8, 20),
            kind: LineStopKind.notLinked,
            title: 'Netflix',
            amount: 800,
            id: 'netflix',
          ),
          LineStop(
            day: DateTime(2026, 8, 31),
            kind: LineStopKind.end,
            title: '',
          ),
        ],
      ),
    );

    final hero = find.byKey(const ValueKey('hero_b1'));
    final why = find.byKey(const Key('whyTarget'));
    expect(hero, findsOneWidget);
    expect(why, findsOneWidget);
    expect(find.text('How it’s worked out'), findsOneWidget);
    expect(tester.getTopLeft(hero).dy, lessThan(tester.getTopLeft(why).dy));
    expect(find.text('Bills not linked'), findsNothing);
    // The budget is the chip at the top, said once.
    expect(find.text('Groceries'), findsOneWidget);
    // The full working is one tap away, not always open on the page.

    final row = find.byKey(const Key('comingUp_notLinked_netflix_2026-08-20'));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    // The row's date, and the sheet's.
    expect(find.text('Thu 20 Aug, in 10 days'), findsNWidgets(2));
    expect(
      find.text(
        'Not linked to a budget, so it is not set aside. Paying it will come '
        'out of what you spend that day',
      ),
      findsOneWidget,
    );
    expect(find.text('Link Netflix to Groceries'), findsOneWidget);
  });

  testWidgets('"How it’s worked out" opens the working down to today\'s '
      'amount (spec §3.1)', (tester) async {
    final entity = safeToSpend(periodSpent: 250, todaySpent: 250);
    await pump(
      tester,
      DashboardLoaded(
        budgetSummary: summaryFor('INR'),
        recentExpenses: const [],
        insights: const [],
        budgetDailyLimits: [limitFor(entity)],
        activeBudgetId: 'b1',
      ),
    );

    await tester.ensureVisible(find.byKey(const Key('whyTarget')));
    await tester.tap(find.byKey(const Key('whyTarget')));
    await tester.pumpAndSettle();

    // The sheet is titled by the link.
    expect(find.text('How it’s worked out'), findsNWidgets(2));
    expect(find.text('Groceries budget'), findsOneWidget);
    expect(find.text('Spent so far'), findsOneWidget);
    expect(find.text('Left in this budget'), findsOneWidget);
    // Once in the budget's map at the top of the sheet, once in the
    // working.
    expect(find.byKey(const Key('workingMoneyMap')), findsOneWidget);
    expect(find.text('Free to spend'), findsNWidgets(2));
    expect(
      find.text('Spent today (added back, so today’s amount stays fixed)'),
      findsOneWidget,
    );
    expect(find.text('22 days left, today included'), findsOneWidget);
    expect(find.text('22 days'), findsOneWidget);
    // (21,750 + 250) ÷ 22 days = ₹1,000.00, today's figure.
    expect(
      find.descendant(
        of: find.byKey(const Key('workingTodaysSafe')),
        matching: find.text('₹1,000.00'),
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Today’s amount is fixed until midnight. Spending today moves Left '
        'today and tomorrow’s amount.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a running budget without figures never claims it ended', (
    tester,
  ) async {
    final bloc = await pump(
      tester,
      DashboardLoaded(
        budgetSummary: summaryFor('INR'),
        recentExpenses: const [],
        insights: const [],
        activeBudgetId: 'b1',
      ),
    );

    expect(find.byKey(const ValueKey('paused_b1')), findsOneWidget);
    expect(find.textContaining('ended'), findsNothing);
    expect(find.text('Can’t be worked out right now'), findsOneWidget);

    await tester.tap(find.byKey(const Key('todayTryAgain')));
    await tester.pump();
    expect(bloc.received.single, isA<DashboardRefresh>());
    expect(find.text('Trying again…'), findsOneWidget);
  });

  testWidgets('figures that come back land in place even when the budget '
      'could not be named (the title bar keeps its slot)', (tester) async {
    final bloc = await pump(
      tester,
      DashboardLoaded(
        budgetSummary: summaryFor('INR'),
        recentExpenses: const [],
        insights: const [],
        activeBudgetId: 'b1',
        spentToday: 0,
      ),
    );
    expect(find.byKey(const ValueKey('paused_b1')), findsOneWidget);

    // ignore: invalid_use_of_protected_member
    bloc.emit(
      DashboardLoaded(
        budgetSummary: summaryFor('INR'),
        recentExpenses: const [],
        insights: const [],
        budgetDailyLimits: [limitFor(safeToSpend())],
        activeBudgetId: 'b1',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    // The same slot: the message is still leaving as the figure arrives.
    expect(find.byKey(const ValueKey('paused_b1')), findsOneWidget);
    expect(find.byKey(const ValueKey('hero_b1')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('paused_b1')), findsNothing);
  });

  testWidgets('without figures, what is known still shows: the budget, '
      'Spent today and its rows; never ₹0', (tester) async {
    final lunch = RecentExpenseEntity(
      id: 'lunch',
      amount: 180,
      categoryId: 'food',
      categoryName: 'Food',
      categoryIcon: 'restaurant',
      categoryColorHex: '#FF7043',
      note: 'Lunch',
      date: DateTime(2026, 12, 9, 12, 40),
      createdAt: DateTime(2026, 12, 9, 12, 40),
    );
    await pump(
      tester,
      DashboardLoaded(
        budgetSummary: summaryFor('INR'),
        recentExpenses: [lunch],
        todayExpenses: [TodayExpense(expense: lunch)],
        spentToday: 180,
        insights: const [],
        activeBudgetId: 'b1',
        activeBudget: BudgetEntity(
          id: 'b1',
          name: 'December',
          monthlyAmount: 30000,
          remainingAmount: 24000,
          currency: 'INR',
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2026, 12, 30),
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
        ),
        today: DateTime(2026, 12, 9),
      ),
    );

    expect(find.text('December'), findsOneWidget);
    expect(find.textContaining('December’s figures'), findsOneWidget);
    expect(find.text('Spent today'), findsOneWidget);
    expect(
      tester.widget<RollingText>(find.byKey(const Key('spentTodayAside'))).text,
      '₹180',
    );
    expect(find.byKey(const ValueKey('recent_lunch')), findsOneWidget);
    expect(find.text('₹0'), findsNothing);
  });
  group('first load and the add button (UX-105, UX-073)', () {
    DashboardLoaded loaded() => DashboardLoaded(
      budgetSummary: summaryFor('INR'),
      recentExpenses: const [],
      insights: const [],
      budgetDailyLimits: [limitFor(safeToSpend())],
      activeBudgetId: 'b1',
    );

    // Nothing on Home cascades in; the platform carries the motion
    // (Task 10).
    testWidgets('Home has no entrance cascade', (tester) async {
      await pump(tester, loaded());
      expect(find.byType(FadeSlideIn), findsNothing);
      expect(find.byKey(const ValueKey('hero_b1')), findsOneWidget);
    });

    // Blueprint: adding moved to the bar's + (AppShell), so Home has no
    // floating button covering its amounts.
    testWidgets('Home has no add button of its own', (tester) async {
      await pump(tester, loaded(), width: 360, height: 640);
      expect(find.byType(FloatingActionButton), findsNothing);
    });
  });

  group('Today', () {
    RecentExpenseEntity expense(String id, DateTime date) =>
        RecentExpenseEntity(
          id: id,
          amount: 180,
          categoryId: 'food',
          categoryName: 'Food',
          categoryIcon: 'restaurant',
          categoryColorHex: '#FF7043',
          note: 'Expense $id',
          date: date,
          createdAt: date,
        );

    DashboardLoaded loaded({
      List<RecentExpenseEntity> recent = const [],
      List<TodayExpense> today = const [],
      double spentToday = 250,
      bool twoBudgets = false,
    }) => DashboardLoaded(
      budgetSummary: summaryFor('INR'),
      recentExpenses: recent,
      todayExpenses: today,
      insights: const [],
      budgetDailyLimits: [
        limitFor(safeToSpend(periodSpent: spentToday, todaySpent: spentToday)),
        if (twoBudgets)
          limitFor(
            safeToSpend(budgetId: 'b2', name: 'Personal', amount: 11000),
          ),
      ],
      activeBudgetId: 'b1',
    );

    testWidgets("one map, then tomorrow's amount ends the page", (
      tester,
    ) async {
      await pump(tester, loaded());
      // The platform and line replace the bar and the ring; the budget's
      // map is in how it's worked out, so Home has one map.
      expect(find.byKey(const Key('lineRow')), findsOneWidget);
      expect(find.byType(MoneyMap), findsNothing);
      final tomorrow = find.text('Tomorrow and every day after, about');
      expect(tomorrow, findsOneWidget);
      expect(
        tester.getTopLeft(tomorrow).dy,
        greaterThan(tester.getTopLeft(find.byKey(const Key('comingUp'))).dy),
      );
      expect(
        tester.getTopLeft(tomorrow).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('whyTarget'))).dy),
      );
    });

    testWidgets('the figure opens how it\'s worked out, with the budget '
        'map', (tester) async {
      await pump(tester, loaded());
      await tester.tap(find.byKey(const Key('todayHeader')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('workingMoneyMap')), findsOneWidget);
      expect(find.byKey(const Key('workingTodaysSafe')), findsOneWidget);
    });

    testWidgets('the title bar heads the screen: the budget, how many, '
        'and the date', (tester) async {
      await pump(tester, loaded());
      final bar = find.byKey(const Key('homeTitleBar'));
      expect(bar, findsOneWidget);
      // It is the screen's title: nothing above it.
      expect(
        tester.getTopLeft(bar).dy,
        lessThan(tester.getTopLeft(find.byKey(const ValueKey('hero_b1'))).dy),
      );
      expect(find.text('Groceries'), findsOneWidget);
      expect(find.text('Mon 10 Aug'), findsOneWidget);
      // One budget: no count.
      expect(find.textContaining('budgets'), findsNothing);
      expect(find.textContaining('Good '), findsNothing);

      await pump(tester, loaded(twoBudgets: true));
      expect(find.text('2 budgets'), findsOneWidget);
      // The switcher lists the others; there's no "Other budgets today".
      expect(find.text('Other budgets today'), findsNothing);
      expect(find.text('Personal'), findsNothing);
    });

    testWidgets("the rows are today's expenses only", (tester) async {
      final lunch = expense('lunch', DateTime(2026, 8, 10, 12, 40));
      await pump(
        tester,
        loaded(
          recent: [lunch, expense('older', DateTime(2026, 8, 9, 19))],
          today: [TodayExpense(expense: lunch)],
          spentToday: 180,
        ),
      );
      expect(find.byKey(const ValueKey('recent_lunch')), findsOneWidget);
      expect(find.byKey(const ValueKey('recent_older')), findsNothing);
      // No section title or count: the rows sit under the platform.
      expect(find.text('Recent'), findsNothing);
      expect(find.text('1 expense · ₹180'), findsNothing);
    });

    testWidgets("without today's list, today's recent expenses stand in", (
      tester,
    ) async {
      await pump(
        tester,
        loaded(
          recent: [
            expense('lunch', DateTime(2026, 8, 10, 12, 40)),
            expense('older', DateTime(2026, 8, 9, 19)),
          ],
          spentToday: 180,
        ),
      );
      expect(find.byKey(const ValueKey('recent_lunch')), findsOneWidget);
      expect(find.byKey(const ValueKey('recent_older')), findsNothing);
    });

    testWidgets('nothing today yet says so', (tester) async {
      await pump(
        tester,
        loaded(
          recent: [expense('older', DateTime(2026, 8, 9, 19))],
          spentToday: 0,
        ),
      );
      expect(find.text('Spent today'), findsOneWidget);
      expect(find.text('Nothing yet'), findsOneWidget);
      expect(find.text('All of it left today'), findsNothing);
    });

    testWidgets('how it\'s worked out: the money map names every part', (
      tester,
    ) async {
      await pump(tester, loaded());
      expect(find.text('This budget'), findsNothing);
      await tester.tap(find.byKey(const Key('todayHeader')));
      await tester.pumpAndSettle();
      final map = find.byType(MoneyMap);
      // 22,000 − 250 spent; nothing set aside, so all of it is free.
      for (final label in [
        'Spent',
        'Bills due',
        'Kept aside',
        'Savings goal',
        'Free to spend',
      ]) {
        expect(
          find.descendant(of: map, matching: find.text(label)),
          findsOneWidget,
          reason: label,
        );
      }
      expect(
        find.descendant(of: map, matching: find.text('₹21,750')),
        findsWidgets,
      );
    });
  });

  testWidgets('no budget: Home asks how much and when the next pay arrives', (
    tester,
  ) async {
    await pump(tester, DashboardEmpty(today: DateTime(2026, 12, 9)));

    expect(find.text('Today’s Safe Spending'), findsOneWidget);
    expect(
      find.text('How much do you have until your next pay?'),
      findsOneWidget,
    );
    expect(find.text('Next pay arrives'), findsOneWidget);
    expect(find.text('Fri 1 Jan'), findsOneWidget);
    expect(find.text('Thu 31 Dec'), findsOneWidget);
    expect(find.text('Pick a date'), findsOneWidget);
    expect(find.text('Start budget'), findsOneWidget);
    expect(find.text('More options'), findsOneWidget);
    expect(find.text('Restore from a backup'), findsOneWidget);
  });
}
