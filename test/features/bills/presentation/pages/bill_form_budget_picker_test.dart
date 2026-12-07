import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/currency/currency_formatter.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/app_tone.dart';
import 'package:monivo/core/widgets/app_notice.dart';
import 'package:monivo/core/widgets/primary_button.dart';
import 'package:monivo/features/bills/domain/entities/bill_entity.dart';
import 'package:monivo/features/bills/domain/entities/bill_enums.dart';
import 'package:monivo/features/bills/presentation/bloc/bill_bloc.dart';
import 'package:monivo/features/bills/presentation/pages/bill_form_screen.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';

import '../../../../helpers/bill_ui_fakes.dart';
import '../../../../helpers/safe_to_spend_fakes.dart';
import '../../../../helpers/pay_later_fakes.dart';
import 'package:monivo/features/bills/presentation/widgets/bill_parts.dart';
import 'package:monivo/features/bills/presentation/pages/bill_widgets.dart';
import 'package:monivo/features/settings/presentation/widgets/currency_selector.dart';

// Fixed dates far from any real "today": 2020 has ended, 2099 has not.
BudgetEntity budget(
  String id,
  String name, {
  required DateTime start,
  required DateTime end,
  String currency = 'INR',
  bool archived = false,
}) => BudgetEntity(
  id: id,
  name: name,
  monthlyAmount: 30000,
  remainingAmount: 30000,
  currency: currency,
  startDate: start,
  endDate: end,
  isArchived: archived,
  createdAt: start,
  updatedAt: start,
);

final household = budget(
  'running',
  'Household',
  start: DateTime(2026, 1, 1),
  end: DateTime(2099, 12, 31),
  currency: 'OMR',
);
final nextYear = budget(
  'upcoming',
  'Next year',
  start: DateTime(2098, 1, 1),
  end: DateTime(2098, 12, 31),
);
final summer = budget(
  'ended',
  'Summer 2020',
  start: DateTime(2020, 6, 1),
  end: DateTime(2020, 8, 31),
);
final oldTrip = budget(
  'archived',
  'Old trip',
  start: DateTime(2026, 1, 1),
  end: DateTime(2099, 12, 31),
  archived: true,
);

BillEntity linkedBill() => BillEntity(
  id: 'rent',
  title: 'Rent',
  amount: 100,
  currency: 'INR',
  category: BillCategory.rent,
  dueDate: DateTime(2026, 8, 5),
  budgetId: 'ended',
  reminderEnabled: false,
  createdAt: DateTime(2026, 8, 1),
  updatedAt: DateTime(2026, 8, 1),
);

void main() {
  late SafeSpendFakeBillRepository bills;
  late BillBloc bloc;
  late DateTime Function() clock;
  // The form's today: Wed 9 Dec 2026.
  final today = DateTime(2026, 12, 9, 10);

  setUp(() async {
    await getIt.reset();
    bills = SafeSpendFakeBillRepository();
    clock = BillFormScreen.clock;
    BillFormScreen.clock = () => today;
  });

  tearDown(() async {
    BillFormScreen.clock = clock;
    await bloc.close();
    await getIt.reset();
  });

  Future<void> pumpForm(
    WidgetTester tester, {
    List<BudgetEntity>? budgets,
    String? activeId,
    String? billId,
    bool use24h = false,
  }) async {
    getIt.registerSingleton<ManageBudgetUseCase>(
      ManageBudgetUseCase(
        repository: ListBudgetRepository(
          budgets ?? [household, nextYear, summer, oldTrip],
          activeId,
        ),
        reconcileTabs: FakeReconcileTabUseCase(),
      ),
    );
    bloc = buildTestBillBloc(bills);
    final router = GoRouter(
      initialLocation: '/form',
      routes: [
        GoRoute(
          path: '/form',
          builder: (_, _) => BlocProvider.value(
            value: bloc,
            child: BillFormScreen(billId: billId),
          ),
        ),
        GoRoute(
          path: '/app/bills',
          builder: (_, _) => const Scaffold(body: Text('Bills list')),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: use24h),
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder setAsideFrom() => find.byKey(const Key('billSetAsideFrom'));

  /// The budget "Set aside from" has selected (null: Not linked).
  String? linkedTo(WidgetTester tester) => tester
      .widget<BillChoice<String?>>(
        find.descendant(
          of: setAsideFrom(),
          matching: find.byWidgetPredicate((w) => w is BillChoice<String?>),
        ),
      )
      .selected;

  Future<void> pick(WidgetTester tester, String label) async {
    final answer = find.descendant(
      of: setAsideFrom(),
      matching: find.text(label),
    );
    await tester.ensureVisible(answer);
    await tester.pumpAndSettle();
    await tester.tap(answer);
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String label, String text) async {
    final field = find.widgetWithText(TextField, label, skipOffstage: false);
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, text);
  }

  /// Picks [day] of December 2026 as the due date.
  Future<void> pickDue(WidgetTester tester, int day) async {
    final field = find.byKey(const Key('billDueField'));
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.text('$day'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  Future<void> openFold(WidgetTester tester) async {
    final fold = find.text('Reminder, category and note', skipOffstage: false);
    await tester.ensureVisible(fold);
    await tester.pumpAndSettle();
    await tester.tap(fold);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(PrimaryButton),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a bill due long ago can still have its date changed', (
    tester,
  ) async {
    // Its due date is before the picker's usual first year; the picker used
    // to assert (debug) or open on a month that couldn't be chosen.
    bills.store['rent'] = linkedBill().copyWith(dueDate: DateTime(2020, 1, 6));
    await pumpForm(tester, billId: 'rent');

    final due = find.byKey(const Key('billDueField'));
    await tester.ensureVisible(due);
    await tester.tap(due);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });

  testWidgets('a new bill has no due date until one is picked, and asks '
      'for one on save', (tester) async {
    await pumpForm(tester);

    expect(find.text('Pick a date'), findsOneWidget);
    await enter(tester, 'Bill name', 'Gym');
    await enter(tester, 'Amount', '40');
    await save(tester, 'Add bill');
    expect(bills.store, isEmpty);
    expect(find.text('Bills list'), findsNothing);
  });

  testWidgets('UX-093: the default due time follows the 24-hour setting', (
    tester,
  ) async {
    await pumpForm(tester, use24h: true);
    await openFold(tester);

    final context = tester.element(find.byType(BillFormScreen));
    final shown = BillVisuals.defaultDueTime.format(context);
    expect(shown, isNot(contains('AM')));
    expect(find.text(shown, skipOffstage: false), findsWidgets);
    expect(find.text('9:00 AM', skipOffstage: false), findsNothing);
  });

  testWidgets('an empty repeat interval is not saved silently', (tester) async {
    bills.store['rent'] = linkedBill().copyWith(
      isRecurring: true,
      recurrenceType: RecurrenceType.monthly,
      recurrenceInterval: 2,
    );
    await pumpForm(tester, billId: 'rent');
    await openFold(tester);

    final interval = find.widgetWithText(TextField, '2', skipOffstage: false);
    await tester.ensureVisible(interval);
    await tester.enterText(interval, '');
    await save(tester, 'Save changes');

    expect(find.text('Enter how often it repeats, 1 or more.'), findsOneWidget);
    expect(bills.store['rent']!.recurrenceInterval, 2);
    expect(find.text('Bills list'), findsNothing);
  });

  testWidgets('Repeats is on the form, Monthly chosen', (tester) async {
    await pumpForm(tester);

    expect(find.text('Repeats'), findsOneWidget);
    for (final answer in ['Once', 'Weekly', 'Monthly', 'Yearly']) {
      expect(find.text(answer), findsOneWidget);
    }
    await enter(tester, 'Bill name', 'Gym');
    await enter(tester, 'Amount', '40');
    await pickDue(tester, 20);
    expect(
      find.text('On the 20th: Sun 20 Dec, then 20 Jan 2027, 20 Feb 2027.'),
      findsOneWidget,
    );
    await save(tester, 'Add bill');

    final saved = bills.store.values.single;
    expect(saved.isRecurring, isTrue);
    expect(saved.recurrenceType, RecurrenceType.monthly);
  });

  testWidgets('a new bill is set aside from the active budget by default', (
    tester,
  ) async {
    await pumpForm(tester, activeId: 'running');

    expect(linkedTo(tester), 'running');
    expect(find.byKey(const Key('billCurrencyPicker')), findsNothing);
    await enter(tester, 'Bill name', 'Gym');
    await enter(tester, 'Amount', '12');
    await pickDue(tester, 20);
    await save(tester, 'Add bill');

    final saved = bills.store.values.single;
    expect(saved.budgetId, 'running');
    expect(saved.currency, 'OMR');
  });

  testWidgets('with no active budget a new bill starts not linked, and the '
      'answers are running and upcoming budgets only', (tester) async {
    await pumpForm(tester);

    expect(linkedTo(tester), isNull);
    Finder answer(String text) => find.descendant(
      of: setAsideFrom(),
      matching: find.textContaining(text),
    );
    expect(answer('Household'), findsOneWidget);
    expect(answer('Next year'), findsOneWidget);
    expect(answer('Not linked'), findsOneWidget);
    expect(answer('Summer 2020'), findsNothing);
    expect(answer('Old trip'), findsNothing);

    await enter(tester, 'Bill name', 'Gym');
    await enter(tester, 'Amount', '40');
    await pickDue(tester, 20);
    await save(tester, 'Add bill');

    final saved = bills.store.values.single;
    expect(saved.budgetId, isNull);
    expect(saved.currency, 'INR');
  });

  testWidgets('a budget that ends before the bill is due can\'t be picked, '
      'and says why', (tester) async {
    final december = budget(
      'december',
      'December',
      start: DateTime(2026, 12, 1),
      end: DateTime(2026, 12, 30),
    );
    await pumpForm(tester, budgets: [december], activeId: 'december');
    expect(linkedTo(tester), 'december');

    await enter(tester, 'Bill name', 'Rent');
    await enter(tester, 'Amount', '900');
    final due = find.byKey(const Key('billDueField'));
    await tester.ensureVisible(due);
    await tester.tap(due);
    await tester.pumpAndSettle();
    // Into January.
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(linkedTo(tester), isNull);
    expect(
      find.text('December ends on 30 Dec, before Rent is due.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('billEffectNoBudget')), findsOneWidget);
  });

  testWidgets('picking a budget in another currency on create switches the '
      'currency without asking', (tester) async {
    await pumpForm(tester);

    await pick(tester, 'Household');

    expect(find.byType(AlertDialog), findsNothing);
    expect(
      find.text('Amount is in OMR, the currency of Household'),
      findsOneWidget,
    );
    final amountField = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Amount', skipOffstage: false),
    );
    expect(
      amountField.decoration!.prefixText,
      '${CurrencyFormatter.symbolFor('OMR')} ',
      reason: 'the amount prefix follows the budget currency',
    );

    await enter(tester, 'Bill name', 'Gym');
    await enter(tester, 'Amount', '12');
    await pickDue(tester, 20);
    await save(tester, 'Add bill');

    final saved = bills.store.values.single;
    expect(saved.budgetId, 'running');
    expect(saved.currency, 'OMR');
  });

  testWidgets('linking a new bill shows what it does to today\'s amount', (
    tester,
  ) async {
    getIt.registerSingleton<GetSafeToSpendUseCase>(_ThirtyDays(today));
    // The same 30 days as the input: a monthly bill due 20 Dec is set
    // aside once (20 Jan is after the end).
    final month = budget(
      'running',
      'Household',
      start: DateTime(2026, 12, 9),
      end: DateTime(2027, 1, 7),
      currency: 'OMR',
    );
    await pumpForm(tester, budgets: [month], activeId: 'running');
    expect(find.byKey(const ValueKey('billEffectEmpty')), findsOneWidget);

    await enter(tester, 'Amount', '300');
    await pickDue(tester, 20);

    // 3,000 over 30 days is 100 a day; holding 300 back leaves 90.
    String omr(double v) => AppMoney.format(v, currency: 'OMR');
    expect(find.byKey(const ValueKey('billEffectSetAside')), findsOneWidget);
    expect(
      find.textContaining(
        '${omr(300)} is held back until it’s paid, ${omr(10)} a day over '
        'the 30 days left.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(find.text('Today’s amount'), findsOneWidget);
  });

  testWidgets('a bill linked to no budget says it isn\'t set aside', (
    tester,
  ) async {
    getIt.registerSingleton<GetSafeToSpendUseCase>(_ThirtyDays(today));
    await pumpForm(tester);
    await enter(tester, 'Amount', '300');
    await pickDue(tester, 20);
    expect(find.byKey(const ValueKey('billEffectSetAside')), findsNothing);
  });

  testWidgets('editing keeps a link to an ended budget, labelled ended', (
    tester,
  ) async {
    bills.store['rent'] = linkedBill();
    await pumpForm(tester, billId: 'rent');

    expect(linkedTo(tester), 'ended');
    expect(
      find.descendant(
        of: setAsideFrom(),
        matching: find.text('Summer 2020 · ended'),
      ),
      findsOneWidget,
    );

    await save(tester, 'Save changes');

    expect(bills.store['rent']!.budgetId, 'ended');
    expect(bills.store['rent']!.currency, 'INR');
  });

  testWidgets('editing asks before switching currency; cancel keeps the '
      'link and currency', (tester) async {
    bills.store['rent'] = linkedBill();
    await pumpForm(tester, billId: 'rent');

    await pick(tester, 'Household');
    expect(find.text('Change this bill to OMR?'), findsOneWidget);
    expect(
      find.text(
        "The amount 100 will mean OMR 100. Edit the amount if that's wrong.",
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(linkedTo(tester), 'ended');

    await pick(tester, 'Household');
    await tester.tap(find.text('Change to OMR'));
    await tester.pumpAndSettle();
    expect(linkedTo(tester), 'running');

    await save(tester, 'Save changes');
    expect(bills.store['rent']!.budgetId, 'running');
    expect(bills.store['rent']!.currency, 'OMR');
    expect(bills.store['rent']!.amount, 100);
  });

  testWidgets('choosing "Not linked" on edit removes the link', (tester) async {
    bills.store['rent'] = linkedBill();
    await pumpForm(tester, billId: 'rent');

    await pick(tester, 'Not linked');
    await save(tester, 'Save changes');

    expect(bills.store['rent']!.budgetId, isNull);
  });

  testWidgets('no running or upcoming budget shows an info note, not an '
      'error', (tester) async {
    await pumpForm(tester, budgets: [summer, oldTrip]);

    expect(setAsideFrom(), findsNothing);
    final notice = tester.widget<AppNotice>(
      find.byKey(const ValueKey('billBudgetPickerEmpty')),
    );
    expect(notice.tone, AppTone.info);
    expect(
      notice.message,
      'No budget is running or upcoming. You can link this bill later.',
    );
  });

  testWidgets('reminder, category and note are folded on a new bill, with '
      'their current values in the summary', (tester) async {
    await pumpForm(tester);
    expect(find.text('Remind me', skipOffstage: false), findsNothing);
    // No due date yet, so the summary promises no reminder time that has
    // passed (P-09).
    expect(
      find.text(
        'Reminder the day before at 9:00 AM · category from the name',
        skipOffstage: false,
      ),
      findsOneWidget,
    );

    await enter(tester, 'Bill name', 'Internet');
    await pickDue(tester, 20);
    expect(
      find.text('Sat 19 Dec, 9:00 AM · Internet', skipOffstage: false),
      findsOneWidget,
    );

    await openFold(tester);
    expect(find.text('Remind me', skipOffstage: false), findsOneWidget);
  });

  testWidgets('a bill in OMR takes its amount to the fils', (tester) async {
    await pumpForm(tester);
    await pick(tester, 'Household');
    await enter(tester, 'Bill name', 'Visa');
    await enter(tester, 'Amount', '12.1259');
    expect(find.text('12.125', skipOffstage: false), findsOneWidget);
    await pickDue(tester, 20);
    await save(tester, 'Add bill');

    final saved = bills.store.values.single;
    expect(saved.currency, 'OMR');
    expect(saved.amount, 12.125);
  });

  group('UX-067 · repeat, clear and currency', () {
    Finder interval() => find.byKey(const Key('billIntervalField'));

    testWidgets('the repeat interval is labelled and checked as typed', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      bills.store['rent'] = linkedBill().copyWith(
        isRecurring: true,
        recurrenceType: RecurrenceType.monthly,
        recurrenceInterval: 2,
      );
      await pumpForm(tester, billId: 'rent');
      await openFold(tester);
      await tester.ensureVisible(interval());

      expect(
        find.bySemanticsLabel(RegExp(r'^Repeat every … months')),
        findsOneWidget,
      );

      await tester.enterText(
        find.descendant(of: interval(), matching: find.byType(TextField)),
        '0',
      );
      await tester.pump();
      expect(find.text('Enter how often it repeats, 1 or more.'), findsOne);
      handle.dispose();
    });

    testWidgets('the time field speaks its error and offers Clear', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      bills.store['rent'] = linkedBill().copyWith(
        dueTime: DateTime(2026, 8, 5, 18, 30),
      );
      await pumpForm(tester, billId: 'rent');
      await openFold(tester);

      final time = find.bySemanticsLabel(RegExp(r'^Due time, 6:30'));
      expect(time, findsOneWidget);
      final node = tester.getSemantics(time);
      final clear = CustomSemanticsAction.getIdentifier(
        const CustomSemanticsAction(label: 'Clear'),
      );
      expect(node.getSemanticsData().customSemanticsActionIds, [clear]);

      node.owner!.performAction(node.id, SemanticsAction.customAction, clear);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp(r'^Due time, 9:00 AM')), findsOne);
      handle.dispose();
    });

    testWidgets('a bill not linked to a budget can choose its currency', (
      tester,
    ) async {
      await pumpForm(tester);

      final currency = find.byKey(const Key('billCurrencyPicker'));
      expect(currency, findsOneWidget);
      await tester.ensureVisible(currency);
      await tester.tap(currency);
      await tester.pumpAndSettle();
      // The app's currency picker (UX-110), a sheet that scrolls.
      final omr = find.widgetWithText(CurrencyListTile, 'OMR');
      await tester.ensureVisible(omr);
      await tester.pumpAndSettle();
      await tester.tap(omr);
      await tester.pumpAndSettle();

      final amountField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Amount', skipOffstage: false),
      );
      expect(
        amountField.decoration!.prefixText,
        '${CurrencyFormatter.symbolFor('OMR')} ',
      );
      await enter(tester, 'Bill name', 'Visa');
      await enter(tester, 'Amount', '12.125');
      await pickDue(tester, 20);
      await save(tester, 'Add bill');
      expect(bills.store.values.single.currency, 'OMR');
    });

    testWidgets('a linked bill takes its budget\'s currency, no picker', (
      tester,
    ) async {
      await pumpForm(tester);
      await pick(tester, 'Household');

      expect(find.byKey(const Key('billCurrencyPicker')), findsNothing);
    });
  });
}

/// 3,000 OMR over 30 days from [now], nothing spent: 100 a day.
class _ThirtyDays implements GetSafeToSpendUseCase {
  final DateTime now;
  _ThirtyDays(this.now);

  @override
  Future<SafeToSpendInput?> inputFor({
    required String budgetId,
    DateTime? referenceDate,
  }) async {
    final today = DateTime(now.year, now.month, now.day);
    return SafeToSpendInput(
      budgetId: budgetId,
      budgetName: 'Household',
      currency: 'OMR',
      startDate: today,
      endDate: DateTime(today.year, today.month, today.day + 29),
      today: today,
      budgetAmount: 3000,
      periodSpent: 0,
      todaySpent: 0,
      commitments: const [],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
