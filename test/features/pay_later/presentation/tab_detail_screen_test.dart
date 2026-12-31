import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/core/router/app_router.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/core/widgets/app_notice.dart';
import 'package:monivo/features/dashboard/presentation/line/the_sum.dart';
import 'package:monivo/core/widgets/line_outline_button.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_failure.dart';
import 'package:monivo/features/expenses/domain/usecases/get_categories_usecase.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_failure.dart';
import 'package:monivo/features/pay_later/domain/entities/settle_rhythm.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_ledger.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_payment.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_pay_later_analytics_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_tab_ledger_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_tabs_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/manage_tab_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/reconcile_tab_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_charge_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_payment_usecase.dart';
import 'package:monivo/features/pay_later/presentation/bloc/tab_detail_bloc.dart';
import 'package:monivo/features/pay_later/presentation/pages/tab_detail_screen.dart';
import 'package:monivo/features/pay_later/presentation/tab_charge_copy.dart';
import 'package:monivo/features/pay_later/presentation/widgets/tab_branch_line.dart';

import '../../../helpers/pay_later_fixtures.dart';
import '../../../helpers/haptics_recorder.dart';
import '../../../helpers/pay_later_memory_repository.dart';

class _FakeCategories implements GetCategoriesUseCase {
  @override
  Future<ExpenseResult<List<ExpenseCategory>>> call() async =>
      const ExpenseSuccess([
        ExpenseCategory(
          id: 'cat',
          name: 'Meals',
          icon: 'restaurant',
          colorHex: '#FF0000',
        ),
        ExpenseCategory(
          id: 'drinks',
          name: 'Drinks',
          icon: 'local_cafe',
          colorHex: '#00FF00',
        ),
      ]);

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

ExpenseEntity purchase(
  String id,
  double amount,
  DateTime date, {
  String? note,
  String categoryId = 'cat',
}) => payLaterExpense(id, amount: amount).copyWith(
  date: date,
  time: DateTime(date.year, date.month, date.day, 12),
  note: note,
  categoryId: categoryId,
);

TabPayment payment(String id, double amount, DateTime paidDate) => TabPayment(
  id: id,
  tabId: 't1',
  amount: amount,
  paidDate: paidDate,
  createdAt: paidDate,
  updatedAt: paidDate,
);

String omr(double amount) => AppMoney.format(amount, currency: 'OMR');

/// Adds a charge straight to the memory repository as a purchase, as the
/// real use case would through the database; records Undo.
class _MemoryCharges implements TabChargeUseCase {
  _MemoryCharges(this.repo);

  final MemoryPayLaterRepository repo;
  final List<String> undone = [];

  @override
  Future<TabChargeTarget?> targetFor(TabLedger ledger) async =>
      const TabChargeTarget(budgetId: 'b1', categoryId: 'cat');

  @override
  Future<({SafeToSpendEntity before, SafeToSpendEntity after})?> preview(
    TabChargeTarget target, {
    required double amount,
    required DateTime date,
  }) async => null;

  @override
  Future<ExpenseResult<ExpenseEntity>> add({
    required String tabId,
    required TabChargeTarget target,
    required double amount,
    required DateTime date,
    required String note,
    String? expenseId,
  }) async {
    final charge = purchase('charge', amount, date, note: note);
    repo.addPurchase(tabId, charge);
    await ReconcileTabUseCase(repository: repo)(tabId);
    return ExpenseSuccess(charge);
  }

  @override
  Future<PayLaterResult<double>> settle(
    String tabId, {
    required String paymentId,
  }) async => throw UnimplementedError();

  @override
  Future<bool> undo({required String expenseId, String? paymentId}) async {
    undone.add(expenseId);
    return true;
  }
}

void main() {
  /// 2 Nov 2026, 10:00.
  final now = DateTime(2026, 11, 2, 10);
  DateTime clock() => now;

  late MemoryPayLaterRepository repo;

  setUp(() => repo = MemoryPayLaterRepository());

  /// Allocations as a reconciled database holds them.
  Future<void> reconcile() => ReconcileTabUseCase(repository: repo)('t1');

  Future<TabDetailBloc> pump(
    WidgetTester tester, {
    String tabId = 't1',
    TabChargeUseCase? charges,
  }) async {
    final getLedger = GetTabLedgerUseCase(repository: repo, clock: clock);
    final bloc = TabDetailBloc(
      getLedger: getLedger,
      charges: charges,
      payments: TabPaymentUseCase(
        repository: repo,
        reconcileTab: ReconcileTabUseCase(repository: repo),
        clock: clock,
      ),
      manageTab: ManageTabUseCase(repository: repo, clock: clock),
      getAnalytics: GetPayLaterAnalyticsUseCase(
        getTabs: GetTabsUseCase(repository: repo),
        getLedger: getLedger,
        clock: clock,
      ),
      getCategories: _FakeCategories(),
      clock: clock,
    );
    addTearDown(bloc.close);
    final router = GoRouter(
      initialLocation: AppRouter.payLaterPath,
      routes: [
        GoRoute(
          path: AppRouter.payLaterPath,
          builder: (context, _) => Scaffold(
            body: Column(
              children: [
                const Text('Overview'),
                TextButton(
                  onPressed: () =>
                      context.push('${AppRouter.payLaterPath}/$tabId'),
                  child: const Text('Open tab'),
                ),
              ],
            ),
          ),
          routes: [
            GoRoute(
              path: ':id/edit',
              builder: (_, state) => Scaffold(
                body: Text('Edit tab ${state.pathParameters['id']}'),
              ),
            ),
            GoRoute(
              path: ':id',
              builder: (_, state) => BlocProvider.value(
                value: bloc,
                child: TabDetailScreen(tabId: state.pathParameters['id']!),
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/app/expenses/add',
          builder: (_, state) => Scaffold(
            body: Text('Add expense ${state.uri.queryParameters['tab']}'),
          ),
        ),
        GoRoute(
          path: '/app/expenses/:id',
          builder: (_, state) =>
              Scaffold(body: Text('Expense ${state.pathParameters['id']}')),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open tab'));
    await tester.pumpAndSettle();
    return bloc;
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openMenu(WidgetTester tester, String item) async {
    await tester.tap(find.byKey(const Key('tabMoreMenu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item).last);
    await tester.pumpAndSettle();
  }

  /// Archive from the menu, stopping while its Undo notice is still up
  /// (settling would run its countdown out).
  Future<void> archiveFromMenu(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('tabMoreMenu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive').last);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  Finder branch() => find.byType(TabBranch);
  Finder balance() => find.byKey(const Key('tabBalance'));
  Finder purchaseRow(String id) => find.byKey(Key('tabPurchase_$id'));
  Finder paymentTile(String id) => find.byKey(Key('tabPayment_$id'));

  testWidgets('their higher total adds the difference as a charge, with '
      'Undo', (tester) async {
    repo
      ..addTab(payLaterTab('t1', name: 'Book club'))
      ..addPurchase('t1', purchase('e1', 7, DateTime(2026, 11, 1)));
    final charges = _MemoryCharges(repo);
    await pump(tester, charges: charges);

    await tapVisible(tester, find.byKey(const Key('tabCheckTotalLink')));
    expect(find.text(TabChargeCopy.title), findsOneWidget);
    await tester.enterText(find.byKey(const Key('checkTotalField')), '7.6');
    await tester.pump();
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('checkTotalMain')));
    // The sheet drops, then the charge lands and Undo rises.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 300));

    expect(purchaseRow('charge'), findsOneWidget);
    expect(
      find.descendant(of: balance(), matching: find.textContaining('7.6')),
      findsWidgets,
    );
    expect(
      find.text(
        TabChargeCopy.added(TabChargeCopy.extraCharge, 'Book club', omr(7.6)),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('tabChargeUndo')));
    await tester.pump();
    expect(charges.undone, ['charge']);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('an archived tab offers no total check', (tester) async {
    repo
      ..addTab(payLaterTab('t1').copyWith(isArchived: true))
      ..addPurchase('t1', purchase('e1', 7, DateTime(2026, 11, 1)));
    await pump(tester, charges: _MemoryCharges(repo));
    expect(find.byKey(const Key('tabCheckTotalLink')), findsNothing);
  });

  // The spec: "Settle up OMR 3.500" settles the whole amount today in one
  // tap, ticks what it paid off, ends "Settled", and offers Undo.
  testWidgets('settle up pays the whole amount in one tap, with Undo', (
    tester,
  ) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 1.5, DateTime(2026, 10, 30)))
      ..addPurchase('t1', purchase('e2', 2, DateTime(2026, 11, 1)));

    await pump(tester);
    final haptics = recordHaptics(tester);

    expect(
      find.descendant(of: balance(), matching: find.text(omr(3.5))),
      findsOneWidget,
    );
    // Under what it owes: "Already counted when bought".
    final counted = find.byKey(const Key('tabAlreadyCounted'));
    expect(
      find.descendant(
        of: counted,
        matching: find.text('Already counted when bought'),
      ),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(counted).dy,
      greaterThan(tester.getTopLeft(balance()).dy),
    );
    final settle = find.byKey(const Key('tabSettleAllButton'));
    expect(
      find.descendant(of: settle, matching: find.text('Settle up ${omr(3.5)}')),
      findsOneWidget,
    );

    await tester.ensureVisible(settle);
    await tester.pumpAndSettle();
    await tester.tap(settle);
    await tester.pump();
    await tester.pump();

    // No sheet: the payment is recorded at once, dated today.
    expect(find.byKey(const Key('paymentAmountField')), findsNothing);
    final recorded = repo.payments.values.single;
    expect(recorded.amount, 3.5);
    expect(recorded.paidDate, DateTime(2026, 11, 2));
    expect(haptics, [confirmHaptic]);

    // The purchases tick oldest first, before the branch takes the payment.
    await tester.pump(const Duration(milliseconds: 300));
    expect(paymentTile(recorded.id), findsNothing);
    final ticked = tester
        .widgetList<BranchDot>(
          find.descendant(of: branch(), matching: find.byType(BranchDot)),
        )
        .where((d) => d.paidOff);
    expect(ticked, hasLength(2));

    // Then the payment row, "Settled", and Undo (not pumpAndSettle: the
    // notice's 4 s countdown would run out).
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.descendant(
        of: paymentTile(recorded.id),
        matching: find.text('Paid'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: balance(), matching: find.text('Settled')),
      findsOneWidget,
    );
    expect(
      find
          .descendant(of: branch(), matching: find.byType(BranchDot))
          .evaluate()
          .map((e) => (e.widget as BranchDot).mark),
      contains(BranchMark.settled),
    );
    expect(find.byKey(const Key('tabSettleAllButton')), findsNothing);
    // Focus moves to the settled stop; the label stays where it was.
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Settled stop');
    expect(find.byKey(const Key('tabAlreadyCounted')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      find.text('Cafeteria settled, ${omr(3.5)}.', findRichText: true),
      findsOneWidget,
    );

    // Undo deletes the payment: it is owed again.
    await tester.tap(find.byKey(const Key('settleUpUndo')));
    await tester.pumpAndSettle();
    expect(repo.payments, isEmpty);
    expect(
      find.descendant(of: balance(), matching: find.text(omr(3.5))),
      findsOneWidget,
    );
    expect(find.byKey(const Key('tabSettleAllButton')), findsOneWidget);
  });

  Iterable<BranchDot> dots(WidgetTester tester) => tester.widgetList<BranchDot>(
    find.descendant(of: branch(), matching: find.byType(BranchDot)),
  );
  double settleOpacity(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find
            .ancestor(
              of: find.byKey(const Key('tabSettleAllButton')),
              matching: find.byType(FadeTransition),
            )
            .first,
      )
      .opacity
      .value;

  testWidgets('a refused settle-up says why, un-ticks and brings the button '
      'back', (tester) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 1.5, DateTime(2026, 10, 30)))
      ..addPurchase('t1', purchase('e2', 2, DateTime(2026, 11, 1)));
    await pump(tester);

    // Paid elsewhere and not yet heard of here: the tab owes less than the
    // button says, so the use case refuses.
    repo.payments['px'] = payment('px', 1, DateTime(2026, 11, 2));
    await reconcile();

    final settle = find.byKey(const Key('tabSettleAllButton'));
    await tester.ensureVisible(settle);
    await tester.pumpAndSettle();
    await tester.tap(settle);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(repo.payments.keys, ['px']);
    expect(find.text("That's more than this tab owes."), findsOneWidget);
    expect(dots(tester).where((d) => d.paidOff), isEmpty);
    expect(
      find.descendant(of: balance(), matching: find.text('Settled')),
      findsNothing,
    );
    expect(settle, findsOneWidget);
    expect(settleOpacity(tester), 1);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a purchase landing while it settles: the tab shows what it '
      'owes again, with its button', (tester) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 1.5, DateTime(2026, 10, 30)))
      ..addPurchase('t1', purchase('e2', 2, DateTime(2026, 11, 1)));
    await pump(tester);

    final settle = find.byKey(const Key('tabSettleAllButton'));
    await tester.ensureVisible(settle);
    await tester.pumpAndSettle();
    await tester.tap(settle);
    await tester.pump();
    await tester.pump();
    expect(repo.payments, hasLength(1));

    // Before the branch takes the payment, a purchase lands on the tab.
    repo.addPurchase('t1', purchase('e3', 1, DateTime(2026, 11, 2)));
    RefreshBuses.expenses.notifyChanged();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    expect(
      find.descendant(of: balance(), matching: find.text(omr(1))),
      findsOneWidget,
    );
    expect(
      dots(tester).where((d) => d.mark == BranchMark.purchase && !d.paidOff),
      isNotEmpty,
    );
    expect(settle, findsOneWidget);
    expect(settleOpacity(tester), 1);
    await tester.pump(const Duration(seconds: 5));
  });

  /// Opens "Record a part payment", types [amount] and saves.
  Future<void> recordPart(WidgetTester tester, String amount) async {
    await tapVisible(tester, find.byKey(const Key('tabRecordPaymentButton')));
    await tester.enterText(find.byKey(const Key('paymentAmountField')), amount);
    await tester.pump();
    final save = find.byKey(const Key('paymentSaveButton'));
    await tester.ensureVisible(save);
    await tester.pump();
    await tester.tap(save, warnIfMissed: false);
    await tester.pump();
    await tester.pump();
  }

  /// Tall enough for the whole page, so nothing scrolls under a test.
  void tallScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  void reduceMotion(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  group('a part payment that pays the tab off', () {
    setUp(() {
      repo
        ..addTab(payLaterTab('t1'))
        ..addPurchase('t1', purchase('e1', 1.5, DateTime(2026, 10, 30)))
        ..addPurchase('t1', purchase('e2', 2, DateTime(2026, 11, 1)));
    });

    testWidgets('ends as Settle up does: ticks, the ring fills, then Undo', (
      tester,
    ) async {
      await pump(tester);
      final haptics = recordHaptics(tester);
      await recordPart(tester, '3.5');

      final recorded = repo.payments.values.single;
      expect(recorded.amount, 3.5);
      expect(haptics, [confirmHaptic]);
      // No plain notice: the settle-up's ending says it.
      expect(find.text('Payment recorded'), findsNothing);
      expect(find.text('Tab settled'), findsNothing);

      // While the sheet drops the screen still shows the old ledger: its
      // actions wait, so a quick Settle up can't pay it twice.
      final settle = find.byKey(const Key('tabSettleAllButton'));
      expect(tester.widget<LineOutlineButton>(settle).onPressed, isNull);
      expect(
        tester
            .widget<LineTextLink>(
              find.byKey(const Key('tabRecordPaymentButton')),
            )
            .onTap,
        isNull,
      );
      await tester.tap(settle, warnIfMissed: false);
      await tester.pump();
      expect(repo.payments, hasLength(1));
      expect(find.text("Couldn't settle up. Try again."), findsNothing);

      // Once the sheet has dropped, the purchases tick before the branch
      // takes the payment.
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 250));
      expect(dots(tester).where((d) => d.paidOff), hasLength(2));
      expect(paymentTile(recorded.id), findsNothing);
      expect(
        find.descendant(of: balance(), matching: find.text(omr(3.5))),
        findsOneWidget,
      );

      // Then the payment row, "Settled" and the filled ring.
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(paymentTile(recorded.id), findsOneWidget);
      expect(
        find.descendant(of: balance(), matching: find.text('Settled')),
        findsOneWidget,
      );
      expect(dots(tester).map((d) => d.mark), contains(BranchMark.settled));
      expect(find.byKey(const Key('tabSettleAllButton')), findsNothing);

      // Then Undo, which deletes the payment.
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        find.text('Cafeteria settled, ${omr(3.5)}.', findRichText: true),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('settleUpUndo')));
      await tester.pumpAndSettle();
      expect(repo.payments, isEmpty);
      expect(find.byKey(const Key('tabSettleAllButton')), findsOneWidget);
    });

    testWidgets('with reduced motion it settles at once', (tester) async {
      reduceMotion(tester);
      await pump(tester);
      await recordPart(tester, '3.5');
      await tester.pump();
      await tester.pump();

      expect(
        find.descendant(of: balance(), matching: find.text('Settled')),
        findsOneWidget,
      );
      expect(
        find.text('Cafeteria settled, ${omr(3.5)}.', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Payment recorded'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('a part payment that leaves some owed', () {
    setUp(() {
      repo
        ..addTab(payLaterTab('t1'))
        ..addPurchase('t1', purchase('e1', 1.5, DateTime(2026, 10, 30)))
        ..addPurchase('t1', purchase('e2', 2, DateTime(2026, 11, 1)));
    });

    Finder settleLabel(double owed) => find.descendant(
      of: find.byKey(const Key('tabSettleAllButton')),
      matching: find.text('Settle up ${omr(owed)}'),
    );

    testWidgets('keeps its notice; the settle-up figure cross-fades', (
      tester,
    ) async {
      await pump(tester);
      await recordPart(tester, '1');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 60));

      expect(find.text('Payment recorded'), findsOneWidget);
      // Mid-fade: the old figure leaving over the new one.
      expect(settleLabel(3.5), findsOneWidget);
      expect(settleLabel(2.5), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 200));
      expect(settleLabel(3.5), findsNothing);
      expect(settleLabel(2.5), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('with reduced motion the figure changes at once', (
      tester,
    ) async {
      reduceMotion(tester);
      await pump(tester);
      await recordPart(tester, '1');
      await tester.pump();
      await tester.pump();

      expect(settleLabel(3.5), findsNothing);
      expect(settleLabel(2.5), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('what sits under the branch, as a payment lengthens it', () {
    setUp(() {
      repo
        ..addTab(payLaterTab('t1'))
        ..addPurchase('t1', purchase('e1', 1.5, DateTime(2026, 10, 30)))
        ..addPurchase('t1', purchase('e2', 2, DateTime(2026, 11, 1)));
    });

    double addTop(WidgetTester tester) =>
        tester.getTopLeft(find.byKey(const Key('tabAddButton'))).dy;

    /// Pumps short frames until the payment's row is on the branch.
    Future<void> untilRecorded(WidgetTester tester) async {
      final row = paymentTile(repo.payments.values.single.id);
      for (var i = 0; i < 60 && row.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 8));
      }
      expect(row, findsOneWidget);
    }

    testWidgets('glides to its new place', (tester) async {
      tallScreen(tester);
      await pump(tester);
      final before = addTop(tester);
      await recordPart(tester, '1');
      await untilRecorded(tester);

      // The row is there, and the button hasn't jumped.
      expect(addTop(tester), moreOrLessEquals(before, epsilon: 8));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 70));
      final mid = addTop(tester);
      await tester.pumpAndSettle();
      final after = addTop(tester);
      expect(after, greaterThan(before + 20));
      expect(mid, inExclusiveRange(before, after));
    });

    testWidgets('can be left mid-glide', (tester) async {
      tallScreen(tester);
      await pump(tester);
      await recordPart(tester, '1');
      await untilRecorded(tester);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('is there at once with reduced motion', (tester) async {
      tallScreen(tester);
      reduceMotion(tester);
      await pump(tester);
      final before = addTop(tester);
      await recordPart(tester, '1');
      await untilRecorded(tester);

      final at = addTop(tester);
      expect(at, greaterThan(before + 20));
      await tester.pumpAndSettle();
      expect(addTop(tester), at);
    });
  });

  testWidgets('a paid-off purchase gets the filled mark with a tick', (
    tester,
  ) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 1.5, DateTime(2026, 10, 20)))
      ..addPurchase('t1', purchase('e2', 2, DateTime(2026, 10, 25)));
    repo.payments['p1'] = payment('p1', 1.5, DateTime(2026, 10, 28));
    await reconcile();
    await pump(tester);

    BranchDot dot(String id) => tester.widget<BranchDot>(
      find.descendant(of: purchaseRow(id), matching: find.byType(BranchDot)),
    );
    expect(dot('e1').paidOff, isTrue);
    expect(dot('e2').paidOff, isFalse);
  });

  testWidgets('deleting a payment asks and names the amount owed again', (
    tester,
  ) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 2, DateTime(2026, 10, 20)))
      ..addPurchase('t1', purchase('e2', 1, DateTime(2026, 10, 25)));
    repo.payments['p1'] = payment('p1', 1.5, DateTime(2026, 10, 28));
    await reconcile();

    await pump(tester);
    expect(
      find.descendant(of: balance(), matching: find.text(omr(1.5))),
      findsOneWidget,
    );

    await tapVisible(tester, paymentTile('p1'));
    await tester.tap(find.text('Delete payment'));
    await tester.pumpAndSettle();

    expect(find.text('Delete this payment?'), findsOneWidget);
    expect(
      find.text('${omr(1.5)} will be owed again on Cafeteria.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(repo.payments, isEmpty);
    expect(find.text('Payment deleted'), findsOneWidget);
    expect(
      find.descendant(of: balance(), matching: find.text(omr(3))),
      findsOneWidget,
    );
  });

  testWidgets('cancelling the payment delete keeps it', (tester) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 2, DateTime(2026, 10, 20)));
    repo.payments['p1'] = payment('p1', 1, DateTime(2026, 10, 28));
    await reconcile();

    await pump(tester);
    await tapVisible(tester, paymentTile('p1'));
    await tester.tap(find.text('Delete payment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(repo.payments.keys, ['p1']);
  });

  testWidgets('archive refused while owing explains why', (tester) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 2, DateTime(2026, 10, 20)));

    await pump(tester);
    await openMenu(tester, 'Archive');

    expect(find.text("Can't archive yet"), findsOneWidget);
    expect(
      find.text(
        'Cafeteria still owes ${omr(2)}. Settle it first, then archive it.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(repo.tabs['t1']!.isArchived, isFalse);
  });

  testWidgets('archive refused while in credit explains why', (tester) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 1, DateTime(2026, 10, 20)));
    repo.payments['p1'] = payment('p1', 1.5, DateTime(2026, 10, 28));
    await reconcile();

    await pump(tester);
    await openMenu(tester, 'Archive');

    expect(
      find.text(
        'Cafeteria holds ${omr(0.5)} in credit. Add a purchase to use it, '
        'or lower the payment that left it, then archive the tab.',
      ),
      findsOneWidget,
    );
    expect(repo.tabs['t1']!.isArchived, isFalse);
  });

  testWidgets('a settled tab archives, then hides add to tab and unarchives', (
    tester,
  ) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 1, DateTime(2026, 10, 20)));
    repo.payments['p1'] = payment('p1', 1, DateTime(2026, 10, 28));
    await reconcile();

    await pump(tester);
    expect(find.byKey(const Key('tabAddButton')), findsOneWidget);
    await archiveFromMenu(tester);

    expect(repo.tabs['t1']!.isArchived, isTrue);
    expect(
      find.text('${repo.tabs['t1']!.name} archived', findRichText: true),
      findsOneWidget,
    );
    expect(find.byKey(const Key('tabAddButton')), findsNothing);

    await openMenu(tester, 'Unarchive');
    expect(repo.tabs['t1']!.isArchived, isFalse);
    // The notice names what came back.
    expect(find.text('${repo.tabs['t1']!.name} unarchived'), findsOneWidget);
    expect(find.byKey(const Key('tabAddButton')), findsOneWidget);
  });

  testWidgets('the archived notice offers Undo, and Undo brings the tab '
      'back', (tester) async {
    repo.addTab(payLaterTab('t1'));

    await pump(tester);
    await archiveFromMenu(tester);
    expect(repo.tabs['t1']!.isArchived, isTrue);

    await tester.tap(find.byKey(const Key('tabArchivedUndoAction')));
    await tester.pumpAndSettle();
    expect(repo.tabs['t1']!.isArchived, isFalse);
    expect(find.byKey(const Key('tabAddButton')), findsOneWidget);
  });

  testWidgets('an archived tab says it takes no new purchases, with '
      'Unarchive on the notice', (tester) async {
    repo.addTab(payLaterTab('t1').copyWith(isArchived: true));

    await pump(tester);
    expect(
      find.text("Archived tabs can't take new purchases."),
      findsOneWidget,
    );
    await tapVisible(tester, find.byKey(const Key('tabNoticeUnarchive')));
    expect(repo.tabs['t1']!.isArchived, isFalse);
    expect(find.byKey(const Key('tabAddButton')), findsOneWidget);
  });

  testWidgets('add to tab opens the expense form on this tab', (tester) async {
    repo.addTab(payLaterTab('t1'));

    await pump(tester);
    await tapVisible(tester, find.byKey(const Key('tabAddButton')));

    expect(find.text('Add expense t1'), findsOneWidget);
  });

  testWidgets('edit opens the tab form', (tester) async {
    repo.addTab(payLaterTab('t1'));

    await pump(tester);
    await tester.tap(find.byTooltip('Edit tab'));
    await tester.pumpAndSettle();

    expect(find.text('Edit tab t1'), findsOneWidget);
  });

  testWidgets('tapping a purchase opens the expense', (tester) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 2, DateTime(2026, 10, 20)));

    await pump(tester);
    await tapVisible(tester, purchaseRow('e1'));

    expect(find.text('Expense e1'), findsOneWidget);
  });

  testWidgets('the settle-up stop shows the next day and what is overdue', (
    tester,
  ) async {
    final weekly = EveryDays(days: 7, anchor: DateTime(2026, 10, 1));
    repo
      ..addTab(payLaterTab('t1', rhythm: weekly))
      // 1–7 Oct, settled up 8 Oct: overdue.
      ..addPurchase('t1', purchase('old', 3, DateTime(2026, 10, 2)))
      // 29 Oct – 4 Nov, settles up 5 Nov.
      ..addPurchase('t1', purchase('new', 1.25, DateTime(2026, 11, 1)));

    await pump(tester);

    expect(
      find.descendant(
        of: branch(),
        matching: find.textContaining('${omr(3)} is overdue.'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: branch(),
        matching: find.textContaining('5 Nov, in 3 days'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: balance(), matching: find.text(omr(4.25))),
      findsOneWidget,
    );
  });

  testWidgets('a settle-up day that is today says today', (tester) async {
    // Periods start on the 2nd of each week from 26 Oct: 2 Nov is a
    // settle-up day.
    final weekly = EveryDays(days: 7, anchor: DateTime(2026, 10, 26));
    repo
      ..addTab(payLaterTab('t1', rhythm: weekly))
      ..addPurchase('t1', purchase('a', 1, DateTime(2026, 10, 27)));

    await pump(tester);

    expect(
      find.descendant(of: branch(), matching: find.textContaining(', today')),
      findsOneWidget,
    );
  });

  testWidgets('a settle-up day that is tomorrow says tomorrow', (tester) async {
    final weekly = EveryDays(days: 7, anchor: DateTime(2026, 10, 27));
    repo
      ..addTab(payLaterTab('t1', rhythm: weekly))
      ..addPurchase('t1', purchase('a', 1, DateTime(2026, 11, 1)));

    await pump(tester);

    expect(
      find.descendant(
        of: branch(),
        matching: find.textContaining(', tomorrow'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a tab in credit or settled shows no settle-up day (QA F4)', (
    tester,
  ) async {
    final weekly = EveryDays(days: 7, anchor: DateTime(2026, 10, 26));
    repo
      ..addTab(payLaterTab('t1', rhythm: weekly))
      ..addPurchase('t1', purchase('a', 1, DateTime(2026, 10, 27)));
    repo.payments['p1'] = payment('p1', 1.5, DateTime(2026, 10, 28));
    await reconcile();

    await pump(tester);

    expect(
      find.descendant(of: branch(), matching: find.text('In credit')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('tabSettleAllButton')), findsNothing);
  });

  testWidgets('a payment that leaves credit says in credit after (T12)', (
    tester,
  ) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 1, DateTime(2026, 10, 20)));
    repo.payments['p1'] = payment('p1', 1.5, DateTime(2026, 10, 28));
    await reconcile();

    await pump(tester);

    expect(
      find.descendant(
        of: paymentTile('p1'),
        matching: find.textContaining('In credit after: ${omr(0.5)}'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a tab in credit says so', (tester) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 1, DateTime(2026, 10, 20)));
    repo.payments['p1'] = payment('p1', 1.5, DateTime(2026, 10, 28));
    await reconcile();

    await pump(tester);

    expect(
      find.descendant(of: balance(), matching: find.text('in credit')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: balance(), matching: find.text(omr(0.5))),
      findsOneWidget,
    );
    expect(find.byKey(const Key('tabRecordPaymentButton')), findsNothing);
  });

  testWidgets('a passed manual date asks for the next one; earlier is named', (
    tester,
  ) async {
    repo
      ..addTab(
        payLaterTab(
          't1',
          rhythm: ManualDate(
            nextSettleDate: DateTime(2026, 10, 20),
            anchor: DateTime(2026, 10, 1),
          ),
        ),
      )
      // Before the anchor: the "earlier" period.
      ..addPurchase('t1', purchase('e0', 1, DateTime(2026, 9, 25)))
      // 1–19 Oct, settled up 20 Oct.
      ..addPurchase('t1', purchase('e1', 2, DateTime(2026, 10, 10)))
      // After the passed date: open, no settle-up day.
      ..addPurchase('t1', purchase('e2', 3, DateTime(2026, 10, 25)));

    await pump(tester);

    expect(
      find.descendant(
        of: find.byType(AppNotice),
        matching: find.text('Set your next settle-up date'),
      ),
      findsOneWidget,
    );
    // Every purchase is on the branch, the earliest too.
    for (final id in ['e0', 'e1', 'e2']) {
      expect(purchaseRow(id), findsOneWidget);
    }
    await tester.ensureVisible(find.text('Owed, no settle-up day'));
    expect(find.text('Owed, no settle-up day'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Set date'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapVisible(tester, find.text('Set date'));
    expect(find.text('Edit tab t1'), findsOneWidget);
  });

  testWidgets('a new pick-a-date tab does not file today under Earlier', (
    tester,
  ) async {
    // No anchor yet: the current period has no first day.
    repo
      ..addTab(
        payLaterTab(
          't1',
          rhythm: ManualDate(nextSettleDate: DateTime(2026, 11, 20)),
        ),
      )
      ..addPurchase('t1', purchase('e1', 2, DateTime(2026, 11, 2)));

    await pump(tester);

    expect(
      find.descendant(
        of: branch(),
        matching: find.textContaining('20 Nov, in 18 days'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a pick-a-date tab with no date yet is not scheduled', (
    tester,
  ) async {
    repo
      ..addTab(payLaterTab('t1', rhythm: const ManualDate()))
      ..addPurchase('t1', purchase('e1', 2, DateTime(2026, 11, 2)));

    await pump(tester);

    await tester.ensureVisible(find.text('Owed, no settle-up day'));
    expect(find.text('Owed, no settle-up day'), findsOneWidget);
  });

  testWidgets('payments show the balance after them', (tester) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase(
        't1',
        purchase('e1', 2, DateTime(2026, 10, 20), note: 'Lunch'),
      )
      ..addPurchase(
        't1',
        purchase('e2', 1, DateTime(2026, 10, 25), note: 'Coffee'),
      );
    final payments = TabPaymentUseCase(
      repository: repo,
      reconcileTab: ReconcileTabUseCase(repository: repo),
      clock: clock,
    );
    // Chosen: the coffee first, then the rest FIFO.
    await payments.record(
      paymentId: 'p1',
      tabId: 't1',
      amount: 1.5,
      paidDate: DateTime(2026, 10, 28),
      chosenExpenseIds: {'e2'},
    );
    await payments.record(
      paymentId: 'p2',
      tabId: 't1',
      amount: 1.5,
      paidDate: DateTime(2026, 10, 30),
    );

    await pump(tester);

    expect(
      find.descendant(
        of: paymentTile('p1'),
        matching: find.textContaining('Owed after: ${omr(1.5)}'),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(paymentTile('p2'));
    expect(
      find.descendant(
        of: paymentTile('p2'),
        matching: find.textContaining('Settled'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a payment is edited from its row', (tester) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 2, DateTime(2026, 10, 20)));
    repo.payments['p1'] = payment('p1', 1, DateTime(2026, 10, 28));
    await reconcile();

    await pump(tester);
    await tapVisible(tester, paymentTile('p1'));
    await tester.tap(find.text('Edit payment'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('paymentAmountField')), '1.25');
    await tester.pump();
    await tapVisible(tester, find.byKey(const Key('paymentSaveButton')));

    expect(repo.payments['p1']!.amount, 1.25);
    expect(find.text('Payment updated'), findsOneWidget);
    expect(
      find.descendant(of: balance(), matching: find.text(omr(0.75))),
      findsOneWidget,
    );
  });

  testWidgets('an unused tab can be deleted after confirming', (tester) async {
    repo.addTab(payLaterTab('t1'));

    await pump(tester);
    await openMenu(tester, 'Delete tab');
    expect(find.text('Delete this tab?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(repo.tabs, isEmpty);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Tab deleted'), findsOneWidget);
  });

  testWidgets('a used tab offers no delete', (tester) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 1, DateTime(2026, 10, 20)));

    await pump(tester);
    await tester.tap(find.byKey(const Key('tabMoreMenu')));
    await tester.pumpAndSettle();

    expect(find.text('Delete tab'), findsNothing);
    expect(find.text('Archive'), findsOneWidget);
  });

  testWidgets('a failed load shows the error with try again', (tester) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..readError = StateError('disk I/O');

    await pump(tester);

    expect(find.text("Couldn't open this tab."), findsOneWidget);
    expect(find.textContaining('disk I/O'), findsNothing);
    expect(find.textContaining('Failed to'), findsNothing);

    repo.readError = null;
    await tapVisible(tester, find.text('Try again'));
    expect(balance(), findsOneWidget);
  });

  testWidgets('a missing tab says so', (tester) async {
    await pump(tester, tabId: 'gone');

    expect(find.text('Tab not found'), findsOneWidget);
  });

  testWidgets('another screen changing the tab reloads it', (tester) async {
    repo
      ..addTab(payLaterTab('t1'))
      ..addPurchase('t1', purchase('e1', 2, DateTime(2026, 10, 20)));

    await pump(tester);
    repo.addPurchase('t1', purchase('e2', 1, DateTime(2026, 10, 21)));
    RefreshBuses.expenses.notifyChanged();
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: balance(), matching: find.text(omr(3))),
      findsOneWidget,
    );
  });
}
