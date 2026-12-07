import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/domain/entities/bill_failure.dart';
import 'package:monivo/features/bills/domain/repository/bill_repository.dart';
import 'package:monivo/features/bills/domain/usecases/pay_bill_usecase.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_bloc.dart';
import 'package:monivo/features/bills/presentation/pages/bill_details_screen.dart';
import 'package:monivo/features/bills/presentation/pages/bill_widgets.dart';
import 'package:monivo/features/bills/presentation/pages/bills_list_screen.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';

import '../../../../helpers/bill_payment_fakes.dart';
import '../../../../helpers/bill_ui_fakes.dart';
import '../../../../helpers/pay_later_fakes.dart';
import '../../../../helpers/safe_to_spend_fakes.dart';

// Plan → Bills on a wide window (the spec's list and details), in the
// spec's world: today Wed 9 Dec 2026, December runs 1–30 Dec.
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
}) => BillEntity(
  id: id,
  title: title,
  amount: amount,
  currency: 'INR',
  category: BillCategory.other,
  dueDate: due,
  budgetId: budgetId,
  reminderEnabled: false,
  createdAt: _day(1),
  updatedAt: _day(1),
);

final _world = [
  _bill('phone', 'Phone', 399, _day(5)),
  _bill('power', 'Electricity', 1850, _day(15), budgetId: 'december'),
  _bill('netflix', 'Netflix', 649, _day(18)),
];

void main() {
  late DateTime Function() listClock;
  late DateTime Function() detailsClock;
  late SafeSpendFakeBillRepository repository;

  setUp(() async {
    await getIt.reset();
    listClock = BillsListScreen.clock;
    detailsClock = BillDetailsScreen.clock;
    BillsListScreen.clock = () => _now;
    BillDetailsScreen.clock = () => _now;
    repository = SafeSpendFakeBillRepository(_world);
    getIt
      ..registerSingleton<BillRepository>(repository)
      ..registerSingleton<ManageBudgetUseCase>(
        ManageBudgetUseCase(
          repository: ListBudgetRepository([_december], 'december'),
          reconcileTabs: FakeReconcileTabUseCase(),
        ),
      )
      ..registerSingleton<PayBillUseCase>(
        FakePayBillUseCase(
          const BillError(
            BillFailure(type: BillErrorType.invalidInput, message: 'unused'),
          ),
        ),
      );
  });
  tearDown(() async {
    BillsListScreen.clock = listClock;
    BillDetailsScreen.clock = detailsClock;
    await getIt.reset();
  });

  /// The list at [size], inside a router so a phone's tap can open the
  /// bill's own screen.
  Future<void> pump(
    WidgetTester tester,
    Size size, {
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bloc = buildTestBillBloc(repository);
    addTearDown(bloc.close);
    final router = GoRouter(
      initialLocation: '/app/bills',
      routes: [
        GoRoute(
          path: '/app/bills',
          builder: (_, _) => BlocProvider<BillBloc>.value(
            value: bloc,
            child: BillsListScreen(
              embedded: true,
              createDetailsBloc: () => buildTestBillBloc(repository),
            ),
          ),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, state) =>
                  Text('Bill screen ${state.pathParameters['id']}'),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder row(String id) => find.byKey(ValueKey('bill_$id'));
  Finder pane() => find.byType(BillDetailsScreen);
  Finder inPane(Finder f) => find.descendant(of: pane(), matching: f);
  bool? selectedOf(WidgetTester tester, String id) => tester
      .widget<BillListRow>(
        find.descendant(of: row(id), matching: find.byType(BillListRow)),
      )
      .selected;

  group('two panes (840 dp and wider, under 1.5× text)', () {
    testWidgets('the overdue bill is picked on arrival and its details '
        'fill the pane beside the list', (tester) async {
      await pump(tester, const Size(1200, 800));

      expect(pane(), findsOneWidget);
      expect(inPane(find.text('Phone')), findsOneWidget);
      expect(inPane(find.text('Bill')), findsOneWidget);
      expect(selectedOf(tester, 'phone'), isTrue);
      expect(selectedOf(tester, 'power'), isFalse);
      expect(find.byKey(const Key('billRowPicked')), findsOneWidget);
      // Paying is the pane's; the rows only pick.
      expect(find.byKey(const ValueKey('markPaid')), findsNothing);
      expect(inPane(find.byKey(const Key('billDetailsMarkPaid'))), findsOne);
      // The list is the 400 dp pane.
      expect(tester.getSize(row('phone')).width, lessThanOrEqualTo(400));
    });

    testWidgets('the picked row is announced as selected', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, const Size(1200, 800));

      final picked = tester.getSemantics(
        find.descendant(of: row('phone'), matching: find.byType(BillListRow)),
      );
      expect(picked.hasFlag(SemanticsFlag.isSelected), isTrue);
      handle.dispose();
    });

    testWidgets('tapping a row picks it, without opening a screen', (
      tester,
    ) async {
      await pump(tester, const Size(1200, 800));

      await tester.tap(find.text('Electricity'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Bill screen'), findsNothing);
      expect(selectedOf(tester, 'power'), isTrue);
      expect(selectedOf(tester, 'phone'), isFalse);
      expect(inPane(find.text('Electricity')), findsOneWidget);
      expect(inPane(find.text('Phone')), findsNothing);
    });

    testWidgets('the details content stops at 480 dp', (tester) async {
      await pump(tester, const Size(1600, 800));

      final title = tester.getRect(inPane(find.text('Phone')));
      final paneLeft = tester.getTopLeft(pane()).dx;
      expect(title.left - paneLeft, 32);
      final facts = tester.getRect(
        inPane(find.byKey(const ValueKey('paidFrom'))),
      );
      expect(facts.width, lessThanOrEqualTo(480));
    });
  });

  group('one pane', () {
    testWidgets('at 1.5× text a wide window keeps one pane: nothing is '
        'picked and rows keep Mark paid', (tester) async {
      await pump(tester, const Size(1200, 800), textScale: 1.5);

      expect(pane(), findsNothing);
      expect(selectedOf(tester, 'phone'), isNull);
      expect(find.byKey(const ValueKey('markPaid')), findsWidgets);
    });

    testWidgets('beside the rail a tapped row\'s details replace the list; '
        'Back brings the list back', (tester) async {
      await pump(tester, const Size(720, 1000));
      expect(pane(), findsNothing);

      await tester.tap(find.text('Electricity'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Bill screen'), findsNothing);
      expect(inPane(find.text('Electricity')), findsOneWidget);
      expect(row('phone'), findsNothing);

      await tester.tap(find.byKey(const Key('billPaneBack')));
      await tester.pumpAndSettle();
      expect(pane(), findsNothing);
      expect(row('phone'), findsOneWidget);

      // The system Back closes the details first, too.
      await tester.tap(find.text('Netflix'));
      await tester.pumpAndSettle();
      expect(pane(), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(pane(), findsNothing);
      expect(row('netflix'), findsOneWidget);
    });

    testWidgets('on a phone a row opens the bill\'s own screen', (
      tester,
    ) async {
      await pump(tester, const Size(400, 900));

      await tester.tap(find.text('Electricity'));
      await tester.pumpAndSettle();
      expect(find.text('Bill screen power'), findsOneWidget);
    });
  });

  testWidgets('a bill deleted in the pane lets go: the next is picked', (
    tester,
  ) async {
    await pump(tester, const Size(1200, 800));

    final delete = inPane(find.text('Delete bill'));
    await tester.ensureVisible(delete);
    await tester.pumpAndSettle();
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(repository.store.containsKey('phone'), isFalse);
    expect(row('phone'), findsNothing);
    expect(selectedOf(tester, 'power'), isTrue);
    expect(inPane(find.text('Electricity')), findsOneWidget);
  });
}
