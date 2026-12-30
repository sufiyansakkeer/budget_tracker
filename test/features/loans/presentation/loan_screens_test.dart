import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/widgets/app_amount_pad.dart';
import 'package:monivo/features/loans/domain/entities/loan.dart';
import 'package:monivo/features/loans/domain/services/loan_ledger.dart';
import 'package:monivo/features/loans/presentation/loan_routes.dart';
import 'package:monivo/features/plan/presentation/plan_tab.dart';

import '../loans_ui_harness.dart';

Finder key(String k) => find.byKey(Key(k));

void main() {
  Future<LoansUi> open(WidgetTester tester, [String? at]) => LoansUi.open(
    tester,
    seed: LoansUi.everything,
    location: at,
    // Tall enough that nothing scrolls away while it is checked.
    size: const Size(360, 1200),
  );

  Future<void> tap(WidgetTester tester, String k) async {
    await tester.ensureVisible(key(k));
    await tester.pumpAndSettle();
    await tester.tap(key(k));
    await tester.pumpAndSettle();
  }

  /// Taps what writes: settling would also run the notice's time out.
  Future<void> act(WidgetTester tester, String k) async {
    await tester.ensureVisible(key(k));
    await tester.pump();
    await tester.tap(key(k));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<LoanLedger> loan(LoansUi ui, String id) async =>
      (await ui.data.getLoans(
        referenceDate: ui.data.now,
      )).firstWhere((l) => l.loan.id == id);

  /// Every text inside [of], in order.
  List<String> texts(WidgetTester tester, Finder of) => [
    for (final t in tester.widgetList<RichText>(
      find.descendant(of: of, matching: find.byType(RichText)),
    ))
      t.text.toPlainText(),
  ];

  group('the Loans tab', () {
    testWidgets('one side at a time, each with its sums', (tester) async {
      await open(tester);
      expect(texts(tester, key('loanSide_lent')), contains('₹5,300'));
      expect(texts(tester, key('loanSide_lent')), contains('of ₹6,900 lent'));
      expect(texts(tester, key('loanSide_borrowed')), contains('₹5,000'));
      expect(find.text('Money lent'), findsOneWidget);
      expect(find.text('Ahmed Khan'), findsOneWidget);
      expect(find.text('Dad'), findsNothing);

      await tap(tester, 'loanSide_borrowed');
      expect(find.text('Money borrowed'), findsOneWidget);
      expect(find.text('Dad'), findsOneWidget);
      expect(find.text('Ahmed Khan'), findsNothing);
    });

    testWidgets('filters', (tester) async {
      await open(tester);
      await tap(tester, 'loanFilter_overdue');
      expect(find.text('Ahmed Khan'), findsOneWidget);
      expect(find.text('Rahul Menon'), findsNothing);
      await tap(tester, 'loanFilter_settled');
      expect(find.text('Priya'), findsOneWidget);
      expect(find.text('Ahmed Khan'), findsNothing);
      await tap(tester, 'loanSide_borrowed');
      expect(find.text('Nothing settled yet.'), findsOneWidget);
    });

    testWidgets('empty: starts either way', (tester) async {
      final ui = await LoansUi.open(tester);
      expect(find.text('Nothing lent or borrowed yet'), findsOneWidget);
      expect(key('loansSearch'), findsNothing);
      await tap(tester, 'loansStart_borrowed');
      expect(find.text('You borrowed'), findsOneWidget);
      expect(ui.router.canPop(), isTrue);
    });

    testWidgets('a row opens the loan', (tester) async {
      await open(tester);
      await tap(tester, 'loanRow_rahul');
      expect(key('loanFigure'), findsOneWidget);
      expect(find.text('₹1,000 of ₹4,000 repaid'), findsOneWidget);
    });

    // The switch is a column at large text, with nothing to slide: leaving
    // it used to throw.
    testWidgets('can be left at large text, with motion on', (tester) async {
      final ui = await LoansUi.open(
        tester,
        seed: LoansUi.everything,
        size: const Size(360, 1500),
        textScale: 2,
        reduced: false,
      );
      ui.router.go('${LoanRoutes.path}/rahul');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(key('loanFigure'), findsOneWidget);
    });
  });

  group('recording a repayment', () {
    Future<void> type(WidgetTester tester, String digits) async {
      for (final d in digits.split('')) {
        await tester.tap(
          find.descendant(
            of: find.byType(AppAmountPad),
            matching: find.text(d),
          ),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    testWidgets('from the list, then Undo', (tester) async {
      final ui = await open(tester);
      await tap(tester, 'loanRecord_ahmed');
      // It starts at everything owed.
      expect(find.text('Record ₹1,500'), findsOneWidget);
      await type(tester, '500');
      expect(texts(tester, key('repaymentLeft')).join(), contains('1,000'));
      await act(tester, 'repaymentSave');

      expect(key('repaymentSave'), findsNothing);
      expect((await loan(ui, 'ahmed')).outstanding, 1000);
      expect(
        find.textContaining('₹500 recorded. ₹1,000 left.', findRichText: true),
        findsWidgets,
      );
      expect(texts(tester, key('loanSide_lent')), contains('₹4,800'));

      await act(tester, 'loanUndo');
      await tester.pumpAndSettle();
      expect((await loan(ui, 'ahmed')).outstanding, 1500);
      expect(texts(tester, key('loanSide_lent')), contains('₹5,300'));
    });

    testWidgets('typing what is left works out what was repaid', (
      tester,
    ) async {
      await open(tester, '/app/loans/rahul');
      await tap(tester, 'loanRecordRepayment');
      await tap(tester, 'repaymentLeft');
      await type(tester, '1200');
      expect(find.text('Record ₹1,800'), findsOneWidget);
    });

    testWidgets('more than is owed is refused and says by how much', (
      tester,
    ) async {
      final ui = await open(tester, '/app/loans/rahul');
      await tap(tester, 'loanRecordRepayment');
      await type(tester, '3500');
      expect(
        find.textContaining('That’s ₹500 more than Rahul still owes.'),
        findsOneWidget,
      );
      await tester.tap(key('repaymentSave'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect((await loan(ui, 'rahul')).outstanding, 3000);

      await tap(tester, 'repaymentUseAll');
      await act(tester, 'repaymentSave');
      expect((await loan(ui, 'rahul')).status, LoanStatus.settled);
      expect(
        find.textContaining(
          'Rahul has repaid this loan in full.',
          findRichText: true,
        ),
        findsWidgets,
      );
    });

    testWidgets('letting the rest go settles it, and says so', (tester) async {
      final ui = await open(tester, '/app/loans/rahul');
      await tap(tester, 'loanRecordRepayment');
      await type(tester, '1000');
      await tap(tester, 'repaymentRest');
      expect(find.text('Record ₹1,000, let ₹2,000 go'), findsOneWidget);
      await act(tester, 'repaymentSave');
      final l = await loan(ui, 'rahul');
      expect((l.status, l.writtenOff), (LoanStatus.settled, 2000));
      expect(find.text('Let go'), findsOneWidget);
    });

    testWidgets('a repayment can be changed or removed', (tester) async {
      final ui = await open(tester, '/app/loans/rahul');
      await tap(tester, 'loanEntry_rahul1');
      await type(tester, '1500');
      await act(tester, 'repaymentSave');
      expect((await loan(ui, 'rahul')).outstanding, 2500);
      await tap(tester, 'loanEntry_rahul1');
      await act(tester, 'repaymentRemove');
      expect((await loan(ui, 'rahul')).outstanding, 4000);
      await act(tester, 'loanUndo');
      await tester.pumpAndSettle();
      expect((await loan(ui, 'rahul')).outstanding, 2500);
    });
  });

  group('one loan', () {
    testWidgets('a second tap opens one sheet', (tester) async {
      final ui = await open(tester);
      await ui.data.lend(500, id: 'x1');
      ui.router.push(LoanRoutes.loan('x1'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(key('loanSettle'));
      await tester.pumpAndSettle();
      final at = tester.getCenter(key('loanSettle'));
      await tester.tapAt(at);
      await tester.tapAt(at);
      await tester.pumpAndSettle();
      expect(key('settleSave'), findsOneWidget);
    });

    testWidgets('two loans with one person are added up', (tester) async {
      final ui = await open(tester);
      for (final (id, amount) in [('x1', 500.0), ('x2', 250.0)]) {
        await ui.data.ok(
          ui.data.manage.create(
            ui.data.draft(id: id, amount: amount, person: 'Zara'),
          ),
        );
      }
      ui.router.push(LoanRoutes.loan('x1'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Zara owes you ₹750 in all', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('a repayment dated outside its budget says which is used', (
      tester,
    ) async {
      final ui = await open(tester);
      await ui.data.lend(500, id: 'x1');
      ui.data.now = DateTime(2026, 9, 3, 12);
      ui.router.push(LoanRoutes.loan('x1'));
      await tester.pumpAndSettle();
      await tap(tester, 'loanRecordRepayment');
      expect(
        find.text('August doesn’t cover this date, so September is used.'),
        findsOneWidget,
      );
    });

    testWidgets('typed amounts are said once the keys stop', (tester) async {
      final said = <String>[];
      tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
        SystemChannels.accessibility,
        (message) async {
          final m = message! as Map;
          if (m['type'] == 'announce') said.add((m['data'] as Map)['message']);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler(SystemChannels.accessibility, null),
      );
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final ui = await open(tester);
      await ui.data.lend(500, id: 'x1');
      ui.router.push(LoanRoutes.loan('x1'));
      await tester.pumpAndSettle();
      await tap(tester, 'loanRecordRepayment');
      said.clear();
      for (final d in ['2', '0', '0']) {
        await tester.tap(
          find.descendant(
            of: find.byType(AppAmountPad),
            matching: find.text(d),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(said, isEmpty);
      await tester.pump(const Duration(milliseconds: 800));
      expect(said, hasLength(1));
      expect(said.single, contains('200'));
      expect(said.single, contains('300'));
    });

    testWidgets('settled without money moving, with Undo', (tester) async {
      final ui = await open(tester, '/app/loans/dad');
      final before = (await ui.data.figures()).freeToSpend;
      await tap(tester, 'loanSettle');
      await tap(tester, 'settleLetGo');
      await act(tester, 'settleSave');
      final l = await loan(ui, 'dad');
      expect((l.status, l.repaid, l.writtenOff), (LoanStatus.settled, 0, 5000));
      // What was held back to repay is free again.
      expect((await ui.data.figures()).freeToSpend, before + 5000);
      await act(tester, 'loanUndo');
      await tester.pumpAndSettle();
      expect((await loan(ui, 'dad')).outstanding, 5000);
      expect((await ui.data.figures()).freeToSpend, before);
    });

    testWidgets('cancelling asks first, keeps the history, and can be '
        'brought back', (tester) async {
      final ui = await open(tester, '/app/loans/rahul');
      await tap(tester, 'loanMore');
      // It has a repayment, so deleting isn't offered.
      expect(key('loanMenu_delete'), findsNothing);
      await tap(tester, 'loanMenu_cancel');
      await tap(tester, 'loanSheetKeep');
      expect((await loan(ui, 'rahul')).status, LoanStatus.active);

      await tap(tester, 'loanMore');
      await tap(tester, 'loanMenu_cancel');
      await tap(tester, 'loanSheetGo');
      final l = await loan(ui, 'rahul');
      expect((l.status, l.entries.length), (LoanStatus.cancelled, 2));
      expect(key('loanRecordRepayment'), findsNothing);

      await tap(tester, 'loanBringBack');
      expect((await loan(ui, 'rahul')).status, LoanStatus.active);
    });

    testWidgets('deleting leaves the page, and Undo puts it back', (
      tester,
    ) async {
      final ui = await open(tester);
      await tap(tester, 'loanRow_joseph');
      await tap(tester, 'loanMore');
      await act(tester, 'loanMenu_delete');
      expect(find.text('Joseph Mathew'), findsNothing);
      expect(find.text('Money lent'), findsOneWidget);
      await act(tester, 'loanUndo');
      await tester.pumpAndSettle();
      expect((await loan(ui, 'joseph')).outstanding, 800);
      expect(find.text('Joseph Mathew'), findsOneWidget);
    });

    testWidgets('its contact copies', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await open(tester, '/app/loans/rahul');
      await tester.ensureVisible(key('loanContact'));
      await tester.tap(key('loanContact'));
      await tester.pump();
      expect(copied, '98470 12345');
      expect(find.text('Copied'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('98470 12345'), findsOneWidget);
    });

    testWidgets('one that is gone says so', (tester) async {
      await open(tester, '/app/loans/nope');
      expect(find.text('Loan not found'), findsOneWidget);
    });
  });

  group('the form', () {
    testWidgets('asks for the amount, then the name', (tester) async {
      final ui = await open(tester, '${LoanRoutes.path}/new?side=lent');
      await tap(tester, 'loanSave');
      expect(find.text('Add an amount.'), findsOneWidget);
      await tester.enterText(key('loanAmount'), '2000');
      await tap(tester, 'loanSave');
      expect(find.text('Add a name.'), findsOneWidget);
      expect(await ui.data.getLoans(referenceDate: ui.data.now), hasLength(5));
    });

    testWidgets('saves borrowed money, set aside, and lands on its side', (
      tester,
    ) async {
      final ui = await open(tester);
      await tap(tester, 'loansAdd');
      await tap(tester, 'loanWay_borrowed');
      await tester.enterText(key('loanAmount'), '2000');
      await tester.enterText(key('loanName'), 'Meera');
      await tap(tester, 'loanDue_end');
      expect(key('loanSetAside'), findsOneWidget);
      await act(tester, 'loanSave');

      expect(find.text('Money borrowed'), findsOneWidget);
      expect(find.text('Meera'), findsOneWidget);
      final l = (await ui.data.getLoans(
        referenceDate: ui.data.now,
      )).firstWhere((l) => l.loan.person.name == 'Meera');
      expect(l.loan.direction, LoanDirection.borrowed);
      expect(l.loan.dueDate, DateTime(2026, 8, 31));
      expect(l.loan.setAsideBudgetId, 'aug');

      await act(tester, 'loanUndo');
      await tester.pumpAndSettle();
      expect(find.text('Meera'), findsNothing);
    });

    testWidgets('leaving with something typed asks first', (tester) async {
      await open(tester);
      await tap(tester, 'loansAdd');
      await tester.enterText(key('loanAmount'), '2000');
      await tap(tester, 'loanFormClose');
      expect(find.text('Discard this loan?'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('Money lent'), findsOneWidget);
    });

    testWidgets('moving it to someone known shows and keeps their contact', (
      tester,
    ) async {
      final ui = await open(tester);
      await ui.data.ok(
        ui.data.manage.create(
          ui.data.draft(id: 'c1', person: 'Zara', contact: '111'),
        ),
      );
      await ui.data.ok(
        ui.data.manage.create(
          ui.data.draft(id: 'c2', person: 'Omar', contact: '222'),
        ),
      );
      ui.router.push('${LoanRoutes.path}/c2/edit');
      await tester.pumpAndSettle();
      await tester.enterText(key('loanName'), 'Omar K');
      await tester.pumpAndSettle();
      await tester.enterText(key('loanName'), 'Zara');
      await tester.pumpAndSettle();
      await act(tester, 'loanSave');
      expect((await loan(ui, 'c2')).loan.person.contact, '111');
      expect((await loan(ui, 'c1')).loan.person.contact, '111');
    });

    testWidgets('the reminder comes as many days before as chosen', (
      tester,
    ) async {
      final ui = await open(tester);
      await ui.data.ok(
        ui.data.manage.create(
          ui.data.draft(id: 'c1', person: 'Zara', due: DateTime(2026, 8, 25)),
        ),
      );
      ui.router.push('${LoanRoutes.path}/c1/edit');
      await tester.pumpAndSettle();
      await tap(tester, 'loanMoreFold');
      expect(key('loanRemindDays'), findsNothing);
      await tap(tester, 'loanRemind');
      await tap(tester, 'loanRemindDays');
      await tester.tap(find.text('3 days before').last);
      await tester.pumpAndSettle();
      await act(tester, 'loanSave');
      final saved = (await loan(ui, 'c1')).loan;
      expect(saved.reminderEnabled, isTrue);
      expect(saved.reminderOffsetDays, 3);
    });

    testWidgets('a purchase is sent to Pay later', (tester) async {
      await open(tester, '${LoanRoutes.path}/new?side=borrowed');
      await tap(tester, 'loanOpenPayLater');
      expect(find.text('body payLater'), findsOneWidget);
    });

    testWidgets('editing keeps what a repayment settled', (tester) async {
      final ui = await open(tester, '/app/loans/rahul/edit');
      expect(key('loanWay_borrowed'), findsNothing);
      await tester.enterText(key('loanAmount'), '900');
      await tap(tester, 'loanSave');
      expect(
        find.text('₹1,000 of it is already settled, so it can’t be less.'),
        findsOneWidget,
      );
      await tester.enterText(key('loanAmount'), '5000');
      await tap(tester, 'loanSave');
      expect((await loan(ui, 'rahul')).outstanding, 4000);
    });
  });

  testWidgets('search finds a name on both sides', (tester) async {
    await open(tester);
    await tap(tester, 'loansSearch');
    await tester.enterText(key('loansSearchField'), 'DA');
    await tester.pumpAndSettle();
    expect(find.text('Dad'), findsOneWidget);
    expect(find.text('Ahmed Khan'), findsNothing);
    await tester.enterText(key('loansSearchField'), 'zz');
    await tester.pumpAndSettle();
    expect(find.text('No one called “zz”.'), findsOneWidget);
    await tap(tester, 'loansSearchReset');
    expect(find.text('Ahmed Khan'), findsOneWidget);
  });

  group('on a small phone at large text', () {
    for (final (name, at) in [
      ('the tab', PlanTab.loans.location),
      ('a loan', '${LoanRoutes.path}/ahmed'),
      ('the form', '${LoanRoutes.path}/dad/edit'),
      ('search', '${LoanRoutes.path}/search'),
    ]) {
      for (final locale in ['en', 'ar', 'hi']) {
        testWidgets('$name fits in $locale, labelled and big enough to tap', (
          tester,
        ) async {
          final handle = tester.ensureSemantics();
          await LoansUi.open(
            tester,
            seed: LoansUi.everything,
            location: at,
            size: const Size(320, 640),
            textScale: 1.6,
            locale: Locale(locale),
          );
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          handle.dispose();
        });
      }
    }
  });
}
