import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/core/router/app_router.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_failure.dart';
import 'package:monivo/features/pay_later/domain/entities/pay_later_tab.dart';
import 'package:monivo/features/pay_later/domain/entities/settle_rhythm.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_ledger.dart';
import 'package:monivo/features/pay_later/domain/repository/pay_later_repository.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_tab_ledger_usecase.dart';
import 'package:monivo/features/pay_later/domain/usecases/manage_tab_usecase.dart';
import 'package:monivo/features/pay_later/presentation/bloc/tab_form_cubit.dart';
import 'package:monivo/features/pay_later/presentation/pages/tab_form_screen.dart';
import 'package:monivo/features/pay_later/presentation/widgets/tab_form_parts.dart';

import '../../../helpers/pay_later_fixtures.dart';
import 'pay_later_fixture.dart';
import 'tab_form_fakes.dart';

/// The spec's today, Wed 9 Dec 2026.
final _today = DateTime(2026, 12, 9);

/// Just enough repository for the real [ManageTabUseCase.update].
class _MemoryTabRepository implements PayLaterRepository {
  PayLaterTab tab;
  _MemoryTabRepository(this.tab);

  @override
  Future<PayLaterTab?> getTab(String id) async => tab;

  @override
  Future<bool> tabHasActivity(String id) async => false;

  @override
  Future<void> updateTab(PayLaterTab updated) async => tab = updated;

  /// Tab writes check and write in one transaction; nothing to roll back.
  @override
  Future<T> transaction<T>(Future<T> Function() action) => action();

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _FakeLedger implements GetTabLedgerUseCase {
  final PayLaterTab? tab;
  final bool used;
  _FakeLedger({this.tab, this.used = false});

  @override
  Future<PayLaterResult<TabLedger>> call(String tabId) async {
    final t = tab;
    if (t == null) {
      return const PayLaterError(
        PayLaterFailure(
          type: PayLaterErrorType.notFound,
          message: 'Tab not found',
        ),
      );
    }
    return PayLaterSuccess(
      TabLedger(
        tab: t,
        purchases: used
            ? [
                PurchaseLine(
                  expense: payLaterExpense('e1'),
                  paid: 0,
                  owes: 5,
                  status: PurchaseStatus.unpaid,
                  period: null,
                ),
              ]
            : const [],
        payments: const [],
        periods: const [],
        owed: 0,
        credit: 0,
        overdue: 0,
        nextSettleUp: null,
        totalAdded: 0,
        totalPaid: 0,
        asOf: DateTime(2026, 11, 2),
      ),
    );
  }
}

/// Fails with a database error until [fail] is cleared.
class _FlakyLedger extends _FakeLedger {
  bool fail = true;
  int calls = 0;
  _FlakyLedger({super.tab});

  @override
  Future<PayLaterResult<TabLedger>> call(String tabId) async {
    calls++;
    if (fail) {
      return const PayLaterError(
        PayLaterFailure(
          type: PayLaterErrorType.databaseFailure,
          message: 'database is locked',
        ),
      );
    }
    return super.call(tabId);
  }
}

BudgetEntity _budget(String currency) => BudgetEntity(
  id: 'b1',
  name: 'Household',
  monthlyAmount: 100,
  remainingAmount: 100,
  currency: currency,
  startDate: DateTime(2026, 1, 1),
  endDate: DateTime(2099, 12, 31),
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

void main() {
  late FakeManageTab manage;

  setUp(() => manage = FakeManageTab());

  Future<TabFormCubit> pump(
    WidgetTester tester, {
    String? tabId,
    String? currency,
    PayLaterTab? existing,
    ManageTabUseCase? manageTab,
    GetTabLedgerUseCase? getLedger,
    bool used = false,
    List<BudgetEntity> budgets = const [],
  }) async {
    // Tall enough that the whole form stays built (it is a lazy list).
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = tabFormCubit(
      manageTab: manageTab ?? manage,
      getLedger: getLedger ?? _FakeLedger(tab: existing, used: used),
      budgets: budgets,
    );
    addTearDown(c.close);
    final router = GoRouter(
      initialLocation: '/form',
      routes: [
        GoRoute(
          path: '/form',
          builder: (_, _) => BlocProvider.value(
            value: c,
            child: TabFormScreen(
              tabId: tabId,
              currency: currency,
              today: _today,
            ),
          ),
        ),
        GoRoute(
          path: AppRouter.payLaterPath,
          builder: (_, _) => const Scaffold(body: Text('Pay later')),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    );
    await tester.pumpAndSettle();
    return c;
  }

  Finder row(String id) => find.byKey(Key('tabRhythm_$id'));

  bool checked(WidgetTester tester, String id) =>
      tester.widget<SettleRhythmRow>(row(id)).selected;

  Future<void> tapRow(WidgetTester tester, String id) async {
    await tester.ensureVisible(row(id));
    await tester.tap(row(id));
    await tester.pumpAndSettle();
  }

  Future<void> openFold(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Contact, note and defaults'));
    await tester.tap(find.text('Contact, note and defaults'));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('tabSaveButton')));
    await tester.pumpAndSettle();
  }

  SwitchListTile reminder(WidgetTester tester) =>
      tester.widget<SwitchListTile>(find.byKey(const Key('tabReminderSwitch')));

  group('settle up list (the spec: common rhythms, with their dates)', () {
    testWidgets('a new tab starts on When asked: dashed stop, no reminder', (
      tester,
    ) async {
      await pump(tester);
      expect(checked(tester, 'onDemand'), isTrue);
      expect(checked(tester, 'every7'), isFalse);
      expect(find.text('Every week'), findsOneWidget);
      expect(find.text('Next: Wed 16 Dec'), findsOneWidget);
      expect(find.text('Every 15 days'), findsOneWidget);
      expect(find.text('Next: Thu 24 Dec'), findsOneWidget);
      expect(find.text('Every month on the 9th'), findsOneWidget);
      expect(find.text('Owed, no settle-up day'), findsOneWidget);
      expect(find.text('Pay when asked'), findsOneWidget);
      expect(reminder(tester).onChanged, isNull);
      expect(
        find.text('No settle-up day, so nothing to remind you about.'),
        findsOneWidget,
      );

      await tester.enterText(find.byKey(const Key('tabNameField')), ' Anil ');
      await save(tester);
      expect(manage.created.single.name, 'Anil');
      expect(manage.created.single.rhythm, const OnDemand());
      expect(manage.created.single.reminderEnabled, isFalse);
    });

    testWidgets('every 15 days: one tap, the branch and reminder name the '
        'day, saved anchored today', (tester) async {
      await pump(tester);
      await tester.enterText(find.byKey(const Key('tabNameField')), 'Cafe');
      await tapRow(tester, 'every15');

      expect(checked(tester, 'every15'), isTrue);
      expect(checked(tester, 'onDemand'), isFalse);
      // The selected answer says how far off; the branch agrees.
      expect(find.text('Next: Thu 24 Dec, in 15 days'), findsOneWidget);
      expect(find.text('Thu 24 Dec, in 15 days'), findsOneWidget);
      expect(find.text('Other, settles every 15 days'), findsOneWidget);
      expect(reminder(tester).onChanged, isNotNull);
      expect(find.textContaining('Thu 24 Dec, 9:00'), findsOneWidget);
      expect(find.textContaining('on the day'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tabReminderSwitch')));
      await tester.pumpAndSettle();
      await save(tester);
      final tab = manage.created.single;
      expect(tab.rhythm, EveryDays(days: 15, anchor: _today));
      expect(tab.reminderEnabled, isTrue);
      expect(tab.reminderOffsetDays, 0);
    });

    testWidgets('a reminder that can never fire is not saved as on', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(find.byKey(const Key('tabNameField')), 'Cafe');
      await tapRow(tester, 'every7');
      await tester.tap(find.byKey(const Key('tabReminderSwitch')));
      await tester.pumpAndSettle();
      expect(reminder(tester).value, isTrue);

      await tapRow(tester, 'onDemand');
      expect(reminder(tester).value, isFalse);
      await save(tester);

      expect(manage.created.single.reminderEnabled, isFalse);
    });

    testWidgets('the reminder offset lives in the fold and names its day', (
      tester,
    ) async {
      await pump(tester);
      await tapRow(tester, 'every15');
      await openFold(tester);
      await tester.ensureVisible(find.byKey(const Key('tabReminderOffset')));
      await tester.tap(find.byKey(const Key('tabReminderOffset')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1 day before').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Wed 23 Dec, 9:00'), findsOneWidget);
      expect(find.textContaining('the day before'), findsOneWidget);
    });
  });

  group('something else', () {
    Future<void> openMore(WidgetTester tester) async {
      await tapRow(tester, 'more');
      expect(find.text('Something else'), findsWidgets);
    }

    Future<void> use(WidgetTester tester) async {
      await tester.ensureVisible(find.byKey(const Key('tabRhythmUse')));
      await tester.tap(find.byKey(const Key('tabRhythmUse')));
      await tester.pumpAndSettle();
    }

    testWidgets('every 10 days: states the next two dates, then joins the '
        'list selected', (tester) async {
      await pump(tester);
      await tester.enterText(find.byKey(const Key('tabNameField')), 'Shop');
      await openMore(tester);
      expect(
        find.textContaining(
          'Next settle-up: Sat 19 Dec, then Tue 29 Dec. It joins the list '
          'as “Every 10 days”, selected.',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(find.text('Use every 10 days'), findsOneWidget);

      await use(tester);
      expect(find.text('Every 10 days'), findsOneWidget);
      expect(checked(tester, 'custom'), isTrue);
      expect(checked(tester, 'onDemand'), isFalse);
      await save(tester);
      expect(manage.created.single.rhythm, EveryDays(days: 10, anchor: _today));
    });

    testWidgets('days outside 1 to 365 are refused before use', (tester) async {
      await pump(tester);
      await openMore(tester);
      for (final bad in ['0', '366']) {
        await tester.enterText(
          find.byKey(const Key('tabCustomDaysField')),
          bad,
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Enter a number of days from 1 to 365.'),
          findsOneWidget,
        );
        final button = find.byKey(const Key('tabRhythmUse'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
        // Still open: nothing was used.
        expect(find.byKey(const Key('tabCustomDaysField')), findsOneWidget);
      }
      await tester.enterText(
        find.byKey(const Key('tabCustomDaysField')),
        '365',
      );
      await tester.pumpAndSettle();
      await use(tester);
      expect(find.text('Every 365 days'), findsOneWidget);
    });

    testWidgets('a day each month', (tester) async {
      await pump(tester);
      await tester.enterText(find.byKey(const Key('tabNameField')), 'Shop');
      await openMore(tester);
      await tester.tap(find.byKey(const Key('tabRhythmKind_monthDay')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('tabMonthlyDayField')), '31');
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          'Next settle-up: Thu 31 Dec, then Sun 31 Jan',
          findRichText: true,
        ),
        findsOneWidget,
      );
      await use(tester);
      expect(find.text('Every month on the 31st'), findsOneWidget);
      await save(tester);
      expect(manage.created.single.rhythm, const MonthlyDay(day: 31));
    });

    testWidgets('closing the sheet changes nothing', (tester) async {
      await pump(tester);
      await openMore(tester);
      await tester.tap(find.byKey(const Key('sheetClose')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tabCustomDaysField')), findsNothing);
      expect(checked(tester, 'onDemand'), isTrue);
    });
  });

  group("editing Ravi's canteen (the spec's tab)", () {
    Future<void> pumpRavi(WidgetTester tester) =>
        pump(tester, tabId: 'ravi', getLedger: fixturePayLaterFakes().ledger);

    testWidgets('dates worked out from its periods, "as now", what a switch '
        'would make overdue, the branch and the locked currency', (
      tester,
    ) async {
      await pumpRavi(tester);
      expect(checked(tester, 'every15'), isTrue);
      expect(find.text('Next: Tue 15 Dec, in 6 days, as now'), findsOneWidget);
      expect(
        find.text(
          'Next: Mon 14 Dec. Purchases from 30 Nov to 6 Dec would be '
          'overdue since Mon 7 Dec.',
        ),
        findsOneWidget,
      );
      expect(find.text('Every month on the 15th'), findsOneWidget);
      expect(find.text('Next: Tue 15 Dec'), findsOneWidget);
      expect(find.text('Other days or dates you pick'), findsOneWidget);
      expect(
        find.text('Food and dining, settles every 15 days'),
        findsOneWidget,
      );
      expect(find.text('Tue 15 Dec, in 6 days'), findsOneWidget);
      expect(find.text('₹1,240'), findsOneWidget);
      expect(find.byKey(const Key('tabCurrencyLocked')), findsOneWidget);
      expect(find.byKey(const Key('tabCurrencyField')), findsNothing);
      expect(
        find.text(
          '₹ Indian Rupee. Fixed: this tab has purchases and payments.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('switching to weekly keeps its anchor and shows the overdue '
        'on the branch', (tester) async {
      await pumpRavi(tester);
      await tapRow(tester, 'every7');
      expect(find.textContaining('is overdue.'), findsOneWidget);
      await save(tester);
      expect(
        manage.updated.single.rhythm,
        EveryDays(days: 7, anchor: DateTime(2026, 11, 30)),
      );
    });

    testWidgets('saving untouched keeps the rhythm', (tester) async {
      await pumpRavi(tester);
      await save(tester);
      expect(
        manage.updated.single.rhythm,
        EveryDays(days: 15, anchor: DateTime(2026, 11, 30)),
      );
      expect(manage.updated.single.id, 'ravi');
    });
  });

  testWidgets('an empty name is refused before saving', (tester) async {
    await pump(tester);
    await save(tester);
    expect(find.text('Enter a name of 1 to 100 characters.'), findsOneWidget);
    expect(manage.created, isEmpty);
  });

  testWidgets('currency defaults to the query', (tester) async {
    await pump(tester, currency: 'GBP', budgets: [_budget('OMR')]);
    expect(find.textContaining('GBP'), findsOneWidget);
  });

  testWidgets('currency defaults to the active budget', (tester) async {
    await pump(tester, budgets: [_budget('OMR')]);
    expect(find.textContaining('OMR'), findsOneWidget);
  });

  testWidgets('currency falls back to the app currency', (tester) async {
    await pump(tester);
    expect(find.textContaining('USD'), findsOneWidget);
  });

  testWidgets('currency locked for a used tab', (tester) async {
    await pump(tester, tabId: 't1', existing: payLaterTab('t1'), used: true);
    expect(find.byKey(const Key('tabCurrencyLocked')), findsOneWidget);
    expect(
      find.textContaining('Fixed: this tab has purchases.'),
      findsOneWidget,
    );
    await openFold(tester);
    expect(find.byKey(const Key('tabCurrencyField')), findsNothing);
  });

  testWidgets('currency can change for an unused tab', (tester) async {
    await pump(tester, tabId: 't1', existing: payLaterTab('t1'));
    expect(find.byKey(const Key('tabCurrencyLocked')), findsNothing);
    await openFold(tester);
    await tester.tap(find.byKey(const Key('tabCurrencyField')));
    await tester.pumpAndSettle();
    expect(find.text('Search by name or code'), findsOneWidget);
  });

  // The form is pushed on top of another page, as in the app: picking a
  // currency must close only the sheet, never the form under it.
  group('currency picker on a pushed form', () {
    Future<TabFormCubit> pumpPushed(
      WidgetTester tester, {
      String? tabId,
      PayLaterTab? existing,
      ThemeData? theme,
    }) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final c = tabFormCubit(
        manageTab: manage,
        getLedger: _FakeLedger(tab: existing),
      );
      addTearDown(c.close);
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => context.push('/form'),
                child: const Text('Open'),
              ),
            ),
          ),
          GoRoute(
            path: '/form',
            builder: (_, _) => BlocProvider.value(
              value: c,
              child: TabFormScreen(tabId: tabId, today: _today),
            ),
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp.router(
          theme: theme ?? AppTheme.lightTheme,
          routerConfig: router,
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      return c;
    }

    Future<void> openPicker(WidgetTester tester) async {
      await tester.ensureVisible(find.byKey(const Key('tabCurrencyField')));
      await tester.tap(find.byKey(const Key('tabCurrencyField')));
      await tester.pumpAndSettle();
    }

    Future<void> pickCurrency(WidgetTester tester, String name) async {
      await openPicker(tester);
      expect(find.text('Search by name or code'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, name);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, name));
      await tester.pumpAndSettle();
    }

    Future<void> fillEverything(WidgetTester tester) async {
      await tester.enterText(find.byKey(const Key('tabNameField')), 'Grocer');
      await tester.tap(find.byKey(const Key('tabCategory_groceries')));
      await tester.pumpAndSettle();
      await tapRow(tester, 'every15');
      await tester.ensureVisible(find.byKey(const Key('tabReminderSwitch')));
      await tester.tap(find.byKey(const Key('tabReminderSwitch')));
      await tester.pumpAndSettle();
      await openFold(tester);
      await tester.ensureVisible(find.byKey(const Key('tabDefaultCategory')));
      await tester.tap(find.byKey(const Key('tabDefaultCategory')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('tabContactField')),
        'Ali, 9123',
      );
      await tester.enterText(find.byKey(const Key('tabNoteField')), 'Shop 4');
      await tester.pumpAndSettle();
    }

    void expectEverythingKept(WidgetTester tester) {
      expect(find.text('New tab'), findsOneWidget);
      expect(find.text('Grocer'), findsWidgets);
      expect(
        tester
            .widget<ChoiceChip>(find.byKey(const Key('tabCategory_groceries')))
            .selected,
        isTrue,
      );
      expect(checked(tester, 'every15'), isTrue);
      expect(reminder(tester).value, isTrue);
      expect(find.text('Food'), findsWidgets);
      expect(find.text('Ali, 9123'), findsOneWidget);
      expect(find.text('Shop 4'), findsOneWidget);
    }

    for (final (label, theme) in [
      ('light', AppTheme.lightTheme),
      ('dark', AppTheme.darkTheme),
    ]) {
      testWidgets('picking a currency keeps the form open and filled '
          '($label)', (tester) async {
        await pumpPushed(tester, theme: theme);
        await fillEverything(tester);

        await pickCurrency(tester, 'Euro');

        expect(find.text('Search by name or code'), findsNothing);
        expect(find.byKey(const Key('tabCurrencyField')), findsOneWidget);
        expect(find.textContaining('EUR'), findsOneWidget);
        expect(find.text('Open'), findsNothing);
        expectEverythingKept(tester);

        await save(tester);
        final tab = manage.created.single;
        expect(tab.currency, 'EUR');
        expect(tab.name, 'Grocer');
        expect(tab.category, PayLaterTabCategory.groceries);
        expect(tab.rhythm, EveryDays(days: 15, anchor: _today));
        expect(tab.reminderEnabled, isTrue);
        expect(tab.defaultCategoryId, 'food');
        expect(tab.contact, 'Ali, 9123');
        expect(tab.note, 'Shop 4');
        // Saving pops the form, back to the page it was opened from.
        expect(find.text('Open'), findsOneWidget);
      });
    }

    testWidgets('closing the picker without choosing changes nothing', (
      tester,
    ) async {
      await pumpPushed(tester);
      await fillEverything(tester);
      expect(find.textContaining('USD'), findsOneWidget);

      await openPicker(tester);
      await tester.tapAt(const Offset(20, 20)); // the scrim above the sheet
      await tester.pumpAndSettle();

      expect(find.text('Search by name or code'), findsNothing);
      expect(find.textContaining('USD'), findsOneWidget);
      expectEverythingKept(tester);
    });

    testWidgets('edit tab: picking a currency keeps the form open', (
      tester,
    ) async {
      await pumpPushed(
        tester,
        tabId: 't1',
        existing: payLaterTab('t1', name: 'Old'),
      );
      await openFold(tester);

      await pickCurrency(tester, 'Euro');

      expect(find.text('Edit tab'), findsOneWidget);
      expect(find.textContaining('EUR'), findsOneWidget);
      expect(find.text('Old'), findsWidgets);
      await save(tester);
      expect(manage.updated.single.currency, 'EUR');
      expect(manage.updated.single.id, 't1');
    });
  });

  testWidgets('editing keeps the tab id and its monthly day', (tester) async {
    await pump(
      tester,
      tabId: 't1',
      existing: payLaterTab(
        't1',
        rhythm: const MonthlyDay(day: 5),
        name: 'Old',
      ),
    );
    expect(find.text('Old'), findsWidgets);
    expect(checked(tester, 'monthly'), isTrue);
    expect(find.text('Every month on the 5th'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('tabNameField')), 'New');
    await save(tester);
    expect(manage.updated.single.id, 't1');
    expect(manage.updated.single.name, 'New');
    expect(manage.updated.single.rhythm, const MonthlyDay(day: 5));
  });

  testWidgets('an edited tab on a rhythm outside the list keeps it as a row', (
    tester,
  ) async {
    await pump(
      tester,
      tabId: 't1',
      existing: payLaterTab(
        't1',
        rhythm: EveryDays(days: 21, anchor: DateTime(2026, 12, 1)),
      ),
    );
    expect(find.text('Every 21 days'), findsOneWidget);
    expect(checked(tester, 'current'), isTrue);
    expect(find.text('Next: Tue 22 Dec, in 13 days, as now'), findsOneWidget);
  });

  testWidgets('editing a passed pick-a-date tab to a new date saves the old '
      'date as the anchor', (tester) async {
    final old = DateTime(2026, 11, 29);
    final stored = payLaterTab(
      't1',
      rhythm: ManualDate(nextSettleDate: old, anchor: DateTime(2020, 1, 1)),
    );
    final repo = _MemoryTabRepository(stored);
    await pump(
      tester,
      tabId: 't1',
      existing: stored,
      manageTab: ManageTabUseCase(repository: repo),
    );
    expect(find.text('On a date you pick'), findsOneWidget);
    expect(
      find.text(
        'Pick a settle-up date under Something else to get a reminder.',
      ),
      findsOneWidget,
    );
    await tapRow(tester, 'more');
    await tester.tap(find.byKey(const Key('tabSettleDateField')));
    await tester.pumpAndSettle();
    // The picker opens on the old date; choose the day after it.
    await tester.tap(find.text('30').first);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tabRhythmUse')));
    await tester.pumpAndSettle();
    await save(tester);

    final saved = repo.tab.rhythm as ManualDate;
    expect(saved.nextSettleDate, DateTime(2026, 11, 30));
    expect(saved.anchor, old);
  });

  testWidgets('a missing tab says so', (tester) async {
    await pump(tester, tabId: 'gone');
    expect(find.text('Tab not found'), findsOneWidget);
    // The way out is on the page, not only in the bar.
    await tester.tap(find.text('Back to Pay later'));
    await tester.pumpAndSettle();
    expect(find.text('Pay later'), findsOneWidget);
  });

  testWidgets('a tab that fails to load says it is still on the device, '
      'and Try again loads it', (tester) async {
    final ledger = _FlakyLedger(tab: payLaterTab('t1'));
    await pump(tester, tabId: 't1', getLedger: ledger);

    expect(find.text(TabFormCubit.loadFailedTitle), findsOneWidget);
    expect(find.text(TabFormCubit.loadFailedMessage), findsOneWidget);
    expect(find.byKey(const Key('tabNameField')), findsNothing);

    ledger.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(ledger.calls, 2);
    expect(find.byKey(const Key('tabNameField')), findsOneWidget);
  });

  group('leaving with unsaved changes', () {
    /// The form pushed over a page, as the app opens it.
    Future<void> pumpPushed(
      WidgetTester tester, {
      PayLaterTab? existing,
    }) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final c = tabFormCubit(
        manageTab: manage,
        getLedger: _FakeLedger(tab: existing),
      );
      addTearDown(c.close);
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => context.push('/form'),
                child: const Text('Open'),
              ),
            ),
          ),
          GoRoute(
            path: '/form',
            builder: (_, _) => BlocProvider.value(
              value: c,
              child: TabFormScreen(tabId: existing?.id, today: _today),
            ),
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    Future<void> close(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
    }

    testWidgets('an untouched form closes at once', (tester) async {
      await pumpPushed(tester);
      await close(tester);
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('Close asks before dropping a typed name; Keep editing '
        'keeps it, Discard leaves', (tester) async {
      await pumpPushed(tester);
      await tester.enterText(find.byKey(const Key('tabNameField')), 'Shop');
      await close(tester);

      expect(find.text('Discard this tab?'), findsOneWidget);
      expect(find.text("What you entered hasn't been saved."), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text('Discard this tab?'), findsNothing);
      expect(find.text('Shop'), findsWidgets);

      await close(tester);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
      expect(manage.created, isEmpty);
    });

    testWidgets('system back asks too', (tester) async {
      await pumpPushed(tester);
      await tester.enterText(find.byKey(const Key('tabNameField')), 'Shop');
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard this tab?'), findsOneWidget);
    });

    testWidgets('an edited tab asks "Discard changes?"', (tester) async {
      await pumpPushed(tester, existing: payLaterTab('t1'));
      await tester.enterText(find.byKey(const Key('tabNameField')), 'Renamed');
      await close(tester);
      expect(find.text('Discard changes?'), findsOneWidget);
      expect(find.text("Your changes haven't been saved."), findsOneWidget);
    });
  });

  testWidgets('a failed save shows calm copy, never the raw error', (
    tester,
  ) async {
    manage.failWith = const PayLaterFailure(
      type: PayLaterErrorType.databaseFailure,
      message: 'Failed to create tab: SqliteException(1)',
    );
    await pump(tester);
    await tester.enterText(find.byKey(const Key('tabNameField')), 'Shop');
    await save(tester);
    expect(find.text(TabFormCubit.saveFailedMessage), findsOneWidget);
    expect(find.textContaining('Sqlite'), findsNothing);
  });

  testWidgets('a successful save notifies the pay later bus', (tester) async {
    var notified = 0;
    final sub = RefreshBuses.payLater.changes.listen((_) => notified++);
    addTearDown(sub.cancel);
    await pump(tester);
    await tester.enterText(find.byKey(const Key('tabNameField')), 'Shop');
    await save(tester);
    expect(notified, 1);
  });

  testWidgets('new route pops the created id', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = tabFormCubit(manageTab: manage, getLedger: _FakeLedger());
    addTearDown(c.close);
    String? result = 'unset';
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () async => result = await context.push<String>(
                '${AppRouter.payLaterPath}/new?currency=OMR',
              ),
              child: const Text('Open'),
            ),
          ),
        ),
        GoRoute(
          path: '${AppRouter.payLaterPath}/new',
          builder: (_, state) => BlocProvider.value(
            value: c,
            child: TabFormScreen(
              currency: state.uri.queryParameters['currency'],
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.textContaining('OMR'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('tabNameField')), 'Shop');
    await save(tester);
    expect(result, manage.created.single.id);
  });
}
