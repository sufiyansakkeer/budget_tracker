import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/core/widgets/money_shape.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/entities/bill_failure.dart';
import 'package:monivo/features/bills/domain/usecases/pay_bill_usecase.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_bloc.dart';
import 'package:monivo/features/bills/presentation/pages/bill_widgets.dart';
import 'package:monivo/features/bills/presentation/pages/bills_list_screen.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up.dart';

import '../../../../helpers/bill_payment_fakes.dart';
import '../../../../helpers/bill_ui_fakes.dart';
import '../../../../helpers/haptics_recorder.dart';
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
  String currency = 'INR',
  String? budgetId,
  DateTime? paidOn,
  bool recurring = false,
}) => BillEntity(
  id: id,
  title: title,
  amount: amount,
  currency: currency,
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
  _bill('power', 'Electricity', 1850, _day(15), budgetId: 'december'),
  _bill('netflix', 'Netflix', 649, _day(18)),
  _bill('water', 'Water', 350, _day(20), budgetId: 'december'),
  _bill('rent', 'Rent', 12000, DateTime(2027, 1, 1), budgetId: 'december'),
  _bill('internet', 'Internet', 999, _day(19), paidOn: _day(3)),
];

void main() {
  late DateTime Function() clock;
  late SafeSpendFakeBillRepository repository;

  void budgets(List<BudgetEntity> list, [String? active]) {
    if (getIt.isRegistered<ManageBudgetUseCase>()) {
      getIt.unregister<ManageBudgetUseCase>();
    }
    getIt.registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: ListBudgetRepository(list, active),
        reconcileTabs: FakeReconcileTabUseCase(),
      ),
    );
  }

  setUp(() async {
    await getIt.reset();
    clock = BillsListScreen.clock;
    BillsListScreen.clock = () => _now;
    budgets([_december], 'december');
    // No budget can take a payment here, so Mark paid falls back to the
    // plain confirmation (the pay sheet has its own tests).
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
    double textScale = 1,
    List<BillEntity>? only,
    bool embedded = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    repository = SafeSpendFakeBillRepository(only ?? _world);
    final bloc = buildTestBillBloc(repository);
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: BlocProvider<BillBloc>.value(
            value: bloc,
            child: BillsListScreen(embedded: embedded),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder section(String id) => find.byKey(ValueKey('section_$id'));

  /// A section's totals line as read: each amount is a rolling figure in
  /// its own span.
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

  String? overdueOf(WidgetTester tester, String id) {
    final line = find.byKey(ValueKey('billsOverdue_$id'));
    if (line.evaluate().isEmpty) return null;
    return tester.widget<Text>(line).textSpan!.toPlainText();
  }

  Finder row(String id) => find.byKey(ValueKey('bill_$id'));
  Finder payOn(String id) => find.descendant(
    of: row(id),
    matching: find.byKey(const ValueKey('markPaid')),
  );

  group('Plan → Bills', () {
    testWidgets('"New bill" is an outline button at the top, beside '
        'search, with no floating button and no filter chips', (tester) async {
      await pump(tester);

      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(FilterChip), findsNothing);
      final add = find.byKey(const Key('billsAddButton'));
      expect(
        find.descendant(
          of: add,
          matching: find.byWidgetPredicate((w) => w is OutlinedButton),
        ),
        findsOneWidget,
      );
      expect(find.text('New bill'), findsOneWidget);
      expect(tester.getSize(add).height, greaterThanOrEqualTo(48));
      expect(find.byKey(const Key('billsSearchButton')), findsOneWidget);
      // Search is a tap away, not a field on screen.
      expect(find.byType(TextField), findsNothing);
      expect(
        tester.getTopLeft(add).dy,
        lessThan(tester.getTopLeft(section('due')).dy),
      );
    });

    testWidgets('with no bills, "New bill" is an outline button (the '
        "dock's + stays the one filled action)", (tester) async {
      await pump(tester, only: const []);

      expect(find.text('No bills yet'), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);
      expect(
        find.ancestor(
          of: find.text('New bill'),
          matching: find.byWidgetPredicate((w) => w is OutlinedButton),
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('one list in due order, split by the running budget\'s end: '
      'due by 30 Dec, after December, paid in December', (tester) async {
    await pump(tester);

    expect(find.text('Due by 30 Dec'), findsOneWidget);
    expect(find.text('After December'), findsOneWidget);
    expect(find.text('Paid in December'), findsOneWidget);
    double y(Finder f) => tester.getTopLeft(f).dy;
    expect(y(section('due')), lessThan(y(section('after'))));
    expect(y(section('after')), lessThan(y(section('paid'))));

    // Due order inside the section: overdue first.
    final order = ['phone', 'power', 'netflix', 'water'].map(row).map(y);
    expect(order.toList(), orderedEquals(order.toList()..sort()));
    expect(
      find.descendant(of: section('after'), matching: row('rent')),
      findsOneWidget,
    );
    expect(
      find.text('Linked, but due after 30 Dec, so not set aside yet.'),
      findsOneWidget,
    );
  });

  testWidgets('the section says what is set aside, what is not, and what '
      'is overdue, in amounts', (tester) async {
    await pump(tester);

    expect(totalsOf(tester, 'due'), '₹2,200 set aside · ₹1,048 not linked');
    expect(overdueOf(tester, 'due'), '₹399 of it overdue');
  });

  testWidgets('kept mounted across midnight, the list moves to the new day '
      'when the day changes', (tester) async {
    await pump(tester, only: [_bill('gas', 'Gas', 400, _day(10))]);
    Finder says(String text) => find.descendant(
      of: row('gas'),
      matching: find.textContaining(text, findRichText: true),
    );
    expect(says('Tomorrow, Thu 10 Dec'), findsOneWidget);

    // Two days on (the tab stayed alive off screen).
    BillsListScreen.clock = () => DateTime(2026, 12, 11, 0, 1);
    RefreshBuses.day.notifyChanged();
    await tester.pumpAndSettle();
    expect(says('Overdue since Thu 10 Dec'), findsOneWidget);
    expect(says('Tomorrow'), findsNothing);
  });

  testWidgets('each row carries its shape and its word', (tester) async {
    await pump(tester);

    MoneyShapeKind shapeOf(String id) => tester
        .widget<MoneyShape>(
          find.descendant(of: row(id), matching: find.byType(MoneyShape)),
        )
        .kind;
    expect(shapeOf('power'), MoneyShapeKind.bill);
    expect(shapeOf('phone'), MoneyShapeKind.branch);
    expect(
      find.descendant(
        of: row('phone'),
        matching: find.textContaining(
          'Overdue since Sat 5 Dec · not linked',
          findRichText: true,
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row('power'),
        matching: find.textContaining('set aside', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row('internet'),
        matching: find.textContaining('Paid Thu 3 Dec', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('Mark paid shows only where it is next: overdue or due '
      'within 7 days', (tester) async {
    await pump(tester);

    expect(payOn('phone'), findsOneWidget);
    expect(payOn('power'), findsOneWidget);
    expect(payOn('netflix'), findsNothing);
    expect(payOn('water'), findsNothing);
    expect(payOn('rent'), findsNothing);
    expect(payOn('internet'), findsNothing);
    expect(tester.getSize(payOn('power')).height, greaterThanOrEqualTo(48));
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('with no running budget the list is just unpaid, then paid', (
    tester,
  ) async {
    budgets(const []);
    await pump(tester);

    expect(section('unpaid'), findsOneWidget);
    expect(section('paid'), findsOneWidget);
    expect(find.text('Unpaid'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.textContaining('Due by'), findsNothing);
  });

  testWidgets('totals stay per currency', (tester) async {
    await pump(
      tester,
      only: [
        _bill('phone', 'Phone', 399, _day(5)),
        _bill('visa', 'Visa', 12.5, _day(12), currency: 'OMR'),
      ],
    );
    expect(
      totalsOf(tester, 'due'),
      startsWith('₹399 + ${AppMoney.format(12.5, currency: 'OMR')} not linked'),
    );
    expect(find.textContaining('411'), findsNothing);
  });

  testWidgets('search narrows the list and says how many match', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.byKey(const Key('billsSearchButton')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('billsSearchField')), 'net');
    await tester.pumpAndSettle();

    expect(row('netflix'), findsOneWidget);
    expect(row('internet'), findsOneWidget);
    expect(row('phone'), findsNothing);
    expect(
      find.text('2 of 6 bills match “net”: 1 to pay, 1 already paid'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('billsSearchClose')));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(row('phone'), findsOneWidget);
  });

  testWidgets('more than five paid bills fold behind "Show all"', (
    tester,
  ) async {
    await pump(
      tester,
      only: [
        for (var i = 1; i <= 7; i++)
          _bill('p$i', 'Paid $i', 100, _day(i), paidOn: _day(i)),
      ],
    );
    expect(find.byKey(const ValueKey('markPaid')), findsNothing);
    expect(find.byType(BillListRow), findsNWidgets(5));
    await tester.tap(find.byKey(const Key('billsShowAllPaid')));
    await tester.pumpAndSettle();
    expect(find.byType(BillListRow), findsNWidgets(7));
  });

  group('"Show all N paid" unfolds the rest in place', () {
    final sevenPaid = [
      for (var i = 1; i <= 7; i++)
        _bill('p$i', 'Paid $i', 100, _day(i), paidOn: _day(i)),
    ];
    final link = find.byKey(const Key('billsShowAllPaid'));
    double linkTop(WidgetTester tester) => tester.getTopLeft(link).dy;

    testWidgets('the link moves down with the opening space, then the '
        'rest stays put; Show fewer folds them away', (tester) async {
      await pump(tester, only: sevenPaid);
      final closed = linkTop(tester);

      await tester.tap(link);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 60));
      final mid = linkTop(tester);
      await tester.pumpAndSettle();
      final open = linkTop(tester);

      expect(find.byType(BillListRow), findsNWidgets(7));
      expect(find.text('Show fewer'), findsOneWidget);
      expect(open, greaterThan(closed));
      expect(mid, greaterThan(closed), reason: 'unfolding, not at rest');
      expect(mid, lessThan(open), reason: 'the rest unfolds, no jump');

      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.byType(BillListRow), findsNWidgets(5));
      expect(linkTop(tester), closed);
    });

    testWidgets('with reduced motion the rest is there at once', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(
            disableAnimations: true,
            reduceMotion: true,
          );
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pump(tester, only: sevenPaid);
      await tester.pumpAndSettle();
      final closed = linkTop(tester);

      await tester.tap(link);
      await tester.pump();
      expect(find.byType(BillListRow), findsNWidgets(7));
      final open = linkTop(tester);
      expect(open, greaterThan(closed));
      await tester.pumpAndSettle();
      expect(linkTop(tester), open);
    });
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('fits at ${width.toInt()}dp with 200% text', (tester) async {
      await pump(tester, size: Size(width, 3000), textScale: 2);
      expect(tester.takeException(), isNull);
    });
  }

  test('totals add each currency exactly and never across currencies', () {
    final totals = BillVisuals.totalsByCurrency([
      _bill('a', 'A', 0.1, _day(10)),
      _bill('b', 'B', 0.2, _day(10)),
      _bill('c', 'C', 1.005, _day(10), currency: 'OMR'),
    ]);
    expect(totals, {'INR': 0.3, 'OMR': 1.005});
  });

  group('marking paid with no budget to record it in', () {
    Future<void> markPaid(WidgetTester tester, String id) async {
      await tester.tap(payOn(id));
      await tester.pumpAndSettle();
      expect(find.text('Mark as paid?'), findsOneWidget);
      await tester.tap(find.text('Mark paid').last);
      // The paid ending, then its notice (pumpAndSettle would run the
      // notice's 4 s countdown out).
      for (var i = 0; i < 16; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('a one-time bill offers Undo, which puts it back', (
      tester,
    ) async {
      await pump(tester, only: [_bill('gym', 'Gym', 300, _day(12))]);
      final original = repository.store['gym'];

      await markPaid(tester, 'gym');
      expect(repository.store['gym']!.isPaid, isTrue);
      expect(repository.payments, hasLength(1));

      await tester.tap(find.byKey(const Key('billPaidUndoAction')));
      await tester.pumpAndSettle();
      expect(repository.store['gym'], original);
      expect(repository.payments, isEmpty);
      expect(find.text('Payment undone'), findsOneWidget);
    });

    testWidgets('it confirms with a haptic', (tester) async {
      await pump(tester, only: [_bill('gym', 'Gym', 300, _day(12))]);
      final haptics = recordHaptics(tester);

      await tester.tap(payOn('gym'));
      await tester.pumpAndSettle();
      expect(haptics, isEmpty);
      await tester.tap(find.text('Mark paid').last);
      await tester.pumpAndSettle();
      expect(repository.store['gym']!.isPaid, isTrue);
      expect(haptics, [confirmHaptic]);
    });

    testWidgets('a recurring bill moves to its next date, and Undo moves '
        'it back and removes the payment', (tester) async {
      await pump(
        tester,
        only: [_bill('gym', 'Gym', 300, _day(12), recurring: true)],
      );
      final original = repository.store['gym']!;

      await markPaid(tester, 'gym');
      expect(repository.store['gym']!.dueDate, original.nextDueDate);
      expect(repository.payments, hasLength(1));

      await tester.tap(find.byKey(const Key('billPaidUndoAction')));
      await tester.pumpAndSettle();
      expect(repository.store['gym'], original);
      expect(repository.payments, isEmpty);
    });
  });
}
