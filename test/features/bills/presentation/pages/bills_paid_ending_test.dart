import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/change_motion.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/entities/bill_failure.dart';
import 'package:monivo/features/bills/domain/usecases/pay_bill_usecase.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_bloc.dart';
import 'package:monivo/features/bills/presentation/pages/bills_list_screen.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up.dart';

import '../../../../helpers/bill_payment_fakes.dart';
import '../../../../helpers/bill_ui_fakes.dart';
import '../../../../helpers/pay_later_fakes.dart';
import '../../../../helpers/safe_to_spend_fakes.dart';

// The spec's world: today Wed 9 Dec 2026, December runs 1–30 Dec.
final _now = DateTime(2026, 12, 9, 10);
DateTime _day(int d) => DateTime(2026, 12, d);

final _december = BudgetEntity(
  id: 'december',
  name: 'December',
  monthlyAmount: 30000,
  remainingAmount: 24000,
  currency: 'INR',
  startDate: _day(1),
  endDate: _day(30),
  createdAt: _day(1),
  updatedAt: _day(1),
);

BillEntity _bill(
  String id,
  String title,
  double amount,
  DateTime due, {
  String? budgetId,
  DateTime? paidOn,
  bool recurring = false,
}) => BillEntity(
  id: id,
  title: title,
  amount: amount,
  currency: 'INR',
  category: BillCategory.other,
  dueDate: due,
  budgetId: budgetId,
  isPaid: paidOn != null,
  paidDate: paidOn,
  isRecurring: recurring,
  recurrenceType: recurring ? RecurrenceType.monthly : RecurrenceType.none,
  reminderEnabled: false,
  createdAt: _day(1),
  updatedAt: _day(1),
);

final _world = [
  _bill('phone', 'Phone', 399, _day(5)),
  _bill(
    'power',
    'Electricity',
    1850,
    _day(15),
    budgetId: 'december',
    recurring: true,
  ),
  _bill('netflix', 'Netflix', 649, _day(18)),
  _bill('water', 'Water', 350, _day(20), budgetId: 'december'),
  _bill('rent', 'Rent', 12000, DateTime(2027, 1, 1), budgetId: 'december'),
  _bill('internet', 'Internet', 999, _day(19), paidOn: _day(3)),
];

/// Keeps a paid date to the second, as the database does, and can be slow
/// to read the list back.
class _DbLikeRepository extends SafeSpendFakeBillRepository {
  _DbLikeRepository(super.bills);

  Duration readDelay = Duration.zero;

  static DateTime? _second(DateTime? d) => d == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(
          d.millisecondsSinceEpoch ~/ 1000 * 1000,
        );

  @override
  Future<void> updateBill(BillEntity bill) => super.updateBill(
    bill.paidDate == null
        ? bill
        : bill.copyWith(paidDate: _second(bill.paidDate)),
  );

  @override
  Future<List<BillEntity>> getBills() async {
    if (readDelay > Duration.zero) await Future<void>.delayed(readDelay);
    return super.getBills();
  }
}

void main() {
  late DateTime Function() clock;
  late _DbLikeRepository repository;

  setUp(() async {
    await getIt.reset();
    clock = BillsListScreen.clock;
    BillsListScreen.clock = () => _now;
    getIt.registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: ListBudgetRepository([_december], 'december'),
        reconcileTabs: FakeReconcileTabUseCase(),
      ),
    );
    // No budget takes the payment: Mark paid asks once, then marks it.
    getIt.registerSingleton<PayBillUseCase>(
      FakePayBillUseCase(
        const BillError(
          BillFailure(type: BillErrorType.invalidInput, message: 'unused'),
        ),
      ),
    );
  });
  tearDown(() async {
    BillsListScreen.clock = clock;
    await getIt.reset();
  });

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(400, 1600),
    List<BillEntity>? only,
    GlobalKey<NavigatorState>? pushedOn,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    repository = _DbLikeRepository(only ?? _world);
    final bloc = buildTestBillBloc(repository, clock: () => _now);
    addTearDown(bloc.close);
    Widget list() => BlocProvider<BillBloc>.value(
      value: bloc,
      child: const BillsListScreen(embedded: true),
    );
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: pushedOn,
        theme: AppTheme.lightTheme,
        home: pushedOn == null
            ? list()
            : const Scaffold(body: SizedBox.expand()),
      ),
    );
    pushedOn?.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => Scaffold(body: list())),
    );
    await tester.pumpAndSettle();
  }

  void reduceMotion(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  Finder section(String id) => find.byKey(ValueKey('section_$id'));
  Finder row(String id) => find.byKey(ValueKey('bill_$id'));
  Finder payOn(String id) => find.descendant(
    of: row(id),
    matching: find.byKey(const ValueKey('markPaid')),
  );
  bool inSection(String bill, String id) => find
      .descendant(of: section(id), matching: row(bill))
      .evaluate()
      .isNotEmpty;
  bool paidLook(String bill) => find
      .descendant(
        of: row(bill),
        matching: find.byKey(const Key('billPaidRing')),
      )
      .evaluate()
      .isNotEmpty;
  Finder notice(String text) => find.textContaining(text, findRichText: true);

  /// A section's totals line as read, its rolling figures at their values.
  String totalsOf(WidgetTester tester, String id) {
    final line = find.byKey(ValueKey('billsTotals_$id'));
    final figures = tester
        .widgetList<RollingText>(
          find.descendant(of: line, matching: find.byType(RollingText)),
        )
        .map((f) => f.text)
        .iterator;
    final out = StringBuffer();
    tester.widget<Text>(line).textSpan!.visitChildren((span) {
      if (span is WidgetSpan) {
        figures.moveNext();
        out.write(figures.current);
      } else if (span is TextSpan && span.text != null) {
        out.write(span.text);
      }
      return true;
    });
    return out.toString();
  }

  bool focused(WidgetTester tester, String bill) => tester
      .widgetList<InkWell>(
        find.descendant(of: row(bill), matching: find.byType(InkWell)),
      )
      .any((w) => w.focusNode?.hasFocus ?? false);

  /// Asks and confirms; the paid ending starts with the next frames.
  Future<void> confirmPaid(WidgetTester tester, String id) async {
    await tester.tap(payOn(id));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark paid').last);
    await tester.pump();
    await tester.pump();
  }

  /// Fixed steps: pumpAndSettle would run the notice's 4 s countdown out.
  Future<void> run(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('a monthly bill ticks where it stands, then moves on to its '
      'next date after December, and focus follows it', (tester) async {
    await pump(tester);

    await confirmPaid(tester, 'power');
    await run(tester, 200);
    // The dwell: paid, where it was.
    expect(inSection('power', 'due'), isTrue);
    expect(paidLook('power'), isTrue);

    await run(tester, 1400);
    expect(inSection('power', 'after'), isTrue);
    expect(paidLook('power'), isFalse);
    expect(totalsOf(tester, 'due'), '₹350 set aside · ₹1,048 not linked');
    expect(
      notice('Electricity paid, ₹1,850. Next due Fri 15 Jan.'),
      findsOneWidget,
    );
    expect(focused(tester, 'power'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a one-time bill goes to "Paid in December", and the overdue '
      'line leaves with it', (tester) async {
    await pump(tester);
    expect(find.byKey(const ValueKey('billsOverdue_due')), findsOneWidget);

    await confirmPaid(tester, 'phone');
    await run(tester, 1600);

    expect(inSection('phone', 'paid'), isTrue);
    expect(find.byKey(const ValueKey('billsOverdue_due')), findsNothing);
    expect(totalsOf(tester, 'due'), '₹2,200 set aside · ₹649 not linked');
    expect(notice('Phone paid, ₹399.'), findsOneWidget);
    expect(notice('Next due'), findsNothing);
  });

  testWidgets('the tick waits for what is dropping (the pay sheet) to go', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(payOn('power'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark paid').last);
    MotionHold.hold(const Duration(milliseconds: 400));
    await run(tester, 300);
    expect(paidLook('power'), isFalse);
    expect(inSection('power', 'due'), isTrue);

    await run(tester, 200);
    expect(paidLook('power'), isTrue);
    await run(tester, 1600);
    expect(inSection('power', 'after'), isTrue);
  });

  testWidgets('with reduced motion it ticks at once, keeps a 400 ms dwell, '
      'then jumps to its end', (tester) async {
    reduceMotion(tester);
    await pump(tester);

    await confirmPaid(tester, 'power');
    expect(paidLook('power'), isTrue);
    await run(tester, 350);
    expect(inSection('power', 'due'), isTrue);

    await run(tester, 100);
    expect(inSection('power', 'after'), isTrue);
    expect(paidLook('power'), isFalse);
    expect(find.byKey(const Key('billsTravel')), findsNothing);
    expect(notice('Next due Fri 15 Jan.'), findsOneWidget);
  });

  testWidgets('another Mark paid mid-ending settles the first at once', (
    tester,
  ) async {
    await pump(tester);

    await confirmPaid(tester, 'power');
    await run(tester, 200);
    expect(inSection('power', 'due'), isTrue);

    await tester.tap(payOn('phone'));
    await tester.pump();
    expect(inSection('power', 'after'), isTrue);
    expect(notice('Electricity paid'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Mark as paid?'), findsOneWidget);
    // Closed, so the next test can open it.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('a scroll mid-ending settles it at once', (tester) async {
    await pump(tester, size: const Size(400, 700));

    await confirmPaid(tester, 'power');
    await run(tester, 200);
    expect(paidLook('power'), isTrue);

    await tester.drag(
      find.byType(Scrollable).first,
      const Offset(0, -40),
      touchSlopY: 0,
    );
    await tester.pump();
    expect(paidLook('power'), isFalse);
    expect(inSection('power', 'after'), isTrue);
    expect(notice('Electricity paid'), findsOneWidget);
  });

  testWidgets('Undo sends the bill back the same way, with the totals and '
      'focus', (tester) async {
    await pump(tester);

    await confirmPaid(tester, 'power');
    await run(tester, 1600);
    expect(inSection('power', 'after'), isTrue);

    await tester.tap(find.byKey(const Key('billPaidUndoAction')));
    await run(tester, 800);

    expect(inSection('power', 'due'), isTrue);
    expect(payOn('power'), findsOneWidget);
    expect(totalsOf(tester, 'due'), '₹2,200 set aside · ₹1,048 not linked');
    expect(find.text('Payment undone'), findsOneWidget);
    expect(focused(tester, 'power'), isTrue);
    expect(repository.payments, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Undo of a one-time bill holds the row back in its place '
      'until the list is read again', (tester) async {
    await pump(tester, only: [_bill('gym', 'Gym', 300, _day(12))]);
    final original = repository.store['gym'];

    await confirmPaid(tester, 'gym');
    await run(tester, 1600);
    expect(inSection('gym', 'paid'), isTrue);

    repository.readDelay = const Duration(milliseconds: 300);
    await tester.tap(find.byKey(const Key('billPaidUndoAction')));
    await run(tester, 100);
    expect(inSection('gym', 'due'), isTrue);
    await run(tester, 600);
    expect(inSection('gym', 'due'), isTrue);
    expect(repository.store['gym'], original);
  });

  testWidgets('left before its notice was due, the notice and its Undo '
      'still come', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await pump(tester, pushedOn: navigator);

    await confirmPaid(tester, 'power');
    await run(tester, 200);
    navigator.currentState!.pop();
    await run(tester, 400);
    expect(find.byType(BillsListScreen), findsNothing);
    expect(tester.takeException(), isNull);
    expect(
      notice('Electricity paid, ₹1,850. Next due Fri 15 Jan.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('billPaidUndoAction')));
    await run(tester, 400);
    expect(tester.takeException(), isNull);
    expect(repository.store['power']!.dueDate, _day(15));
    expect(repository.payments, isEmpty);
  });
}
