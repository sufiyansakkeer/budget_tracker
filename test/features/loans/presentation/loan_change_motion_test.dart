import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/database/app_database.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/core/widgets/app_amount_pad.dart';
import 'package:monivo/features/loans/domain/services/loan_ledger.dart';
import 'package:monivo/features/loans/presentation/widgets/loan_change_motion.dart';
import 'package:monivo/features/loans/presentation/widgets/loan_figure.dart';

import '../../../goldens/golden_harness.dart' show loadAppFonts;
import '../loans_harness.dart';
import '../loans_ui_harness.dart';

Finder key(String k) => find.byKey(Key(k));

/// What moves on a loan's page when a repayment is recorded: the end stop
/// travels down the line, the figure rolls and, when it settles the loan,
/// the tick fills the stop and what it did to today's amount rises last.
void main() {
  Future<LoansUi> open(
    WidgetTester tester,
    String id, {
    bool reduced = false,
    Size size = const Size(360, 1000),
    double textScale = 1,
    Locale locale = const Locale('en'),
    Future<void> Function(LoansHarness h)? seed,
  }) => LoansUi.open(
    tester,
    seed: seed ?? LoansUi.everything,
    location: '/app/loans/$id',
    size: size,
    textScale: textScale,
    reduced: reduced,
    locale: locale,
  );

  /// Opens the repayment sheet, types [amount] (all of it when null) and
  /// records it, up to the first frame the page has the loan as it is now.
  Future<void> repay(WidgetTester tester, {String? amount}) async {
    await tester.tap(key('loanRecordRepayment'));
    await tester.pumpAndSettle();
    for (final digit in (amount ?? '').split('')) {
      if (digit.isEmpty) continue;
      await tester.tap(
        find.descendant(
          of: find.byType(AppAmountPad),
          matching: find.text(digit),
        ),
      );
      await tester.pumpAndSettle();
    }
    (String, String) figure() {
      final shown = tester.widget<LoanFigure>(key('loanFigure'));
      return (shown.figure, shown.word);
    }

    final before = figure();
    await tester.tap(key('repaymentSave'));
    // The sheet drops, then the page hears of it.
    for (var i = 0; i < 60 && figure() == before; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  Future<void> ms(WidgetTester tester, int ms) async {
    for (var i = 0; i < ms; i += 10) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  double opacityOf(WidgetTester tester, Finder of) => tester
      .widgetList<FadeTransition>(
        find.ancestor(of: of, matching: find.byType(FadeTransition)),
      )
      .fold(1, (shown, fade) => shown * fade.opacity.value);

  double topOf(WidgetTester tester, String k) => tester.getTopLeft(key(k)).dy;

  String said(WidgetTester tester) =>
      tester.getSemantics(key('loanFigure')).label;

  Future<LoanStatus> status(LoansUi ui, String id) async =>
      (await ui.data.getLoans(
        referenceDate: ui.data.now,
      )).firstWhere((l) => l.loan.id == id).status;

  testWidgets('a repayment that pushes the button out of view brings the '
      'pinned one', (tester) async {
    await open(tester, 'rahul', size: const Size(360, 580));
    bool pinned() =>
        tester
            .widget<AnimatedSlide>(
              find
                  .ancestor(
                    of: key('loanRecordPinned'),
                    matching: find.byType(AnimatedSlide),
                  )
                  .first,
            )
            .offset ==
        Offset.zero;
    expect(pinned(), isFalse);

    await repay(tester, amount: '500');
    await tester.pumpAndSettle();
    expect(
      tester.getRect(key('loanRecordRepayment')).bottom,
      greaterThan(580),
      reason: 'the case under test: the page grew under the button',
    );
    expect(pinned(), isTrue);
  });

  group('settling a loan', () {
    testWidgets('the end stop travels, then fills, then the payoff rises', (
      tester,
    ) async {
      final ui = await open(tester, 'rahul');
      final ring = topOf(tester, 'loanEndRing');
      await repay(tester);

      // It starts from where it was, the card already on its way out.
      expect(topOf(tester, 'loanEndRing'), closeTo(ring, 3));
      expect(key('loanRecordRepayment'), findsOneWidget);
      expect(opacityOf(tester, key('loanEndTick')), 1);

      await ms(tester, 120);
      final midway = topOf(tester, 'loanEndRing');
      expect(midway, greaterThan(ring));
      expect(find.byKey(const Key('loanPayoff')), findsOneWidget);
      expect(opacityOf(tester, key('loanPayoff')), 0);

      await ms(tester, 130);
      expect(topOf(tester, 'loanEndRing'), greaterThan(midway));

      await ms(tester, 400);
      expect(opacityOf(tester, key('loanPayoff')), 1);
      expect(key('loanRecordRepayment'), findsNothing);
      expect(key('loanFigureRoll'), findsNothing);
      expect(await status(ui, 'rahul'), LoanStatus.settled);
      await tester.pumpAndSettle();
    });

    testWidgets('the figure and the payoff are the engine’s', (tester) async {
      final handle = tester.ensureSemantics();
      final ui = await open(tester, 'rahul');
      final before = await ui.data.figures();
      await repay(tester);
      // Said as it is now from the first frame, while the digits roll.
      expect(said(tester), '₹4,000 repaid');
      await tester.pumpAndSettle();
      final after = await ui.data.figures();

      int floored(double v) => (v * 100 + 1e-6).floor();
      final more =
          floored(after.dailySafeToSpend) - floored(before.dailySafeToSpend);
      expect(
        find.text('₹${(more / 100).toStringAsFixed(2)} more a day, to 31 Aug'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('^Settled .* more a day, to 31 Aug')),
        findsOneWidget,
      );
      handle.dispose();
    });

    group('the payoff, once its budget is changed the same day,', () {
      Future<void> change(
        WidgetTester tester,
        LoansUi ui,
        BudgetsCompanion to,
      ) async {
        final db = ui.data.db;
        await (db.update(
          db.budgets,
        )..where((b) => b.id.equals('aug'))).write(to);
        RefreshBuses.budgets.notifyChanged();
        await tester.pumpAndSettle();
      }

      for (final (what, to) in [
        ('end date', BudgetsCompanion(endDate: Value(DateTime(2026, 9, 9)))),
        ('name', const BudgetsCompanion(name: Value('Home'))),
        ('currency', const BudgetsCompanion(currency: Value('OMR'))),
        ('amount', const BudgetsCompanion(monthlyAmount: Value(90000))),
      ]) {
        testWidgets('goes: $what', (tester) async {
          final handle = tester.ensureSemantics();
          final ui = await open(tester, 'rahul');
          await repay(tester);
          await tester.pumpAndSettle();
          expect(key('loanPayoff'), findsOneWidget);
          await change(tester, ui, to);
          expect(key('loanPayoff'), findsNothing);
          expect(find.bySemanticsLabel(RegExp('more a day')), findsNothing);
          handle.dispose();
        });
      }

      testWidgets('stays when only its looks change', (tester) async {
        final ui = await open(tester, 'rahul');
        await repay(tester);
        await tester.pumpAndSettle();
        await change(
          tester,
          ui,
          BudgetsCompanion(
            notes: const Value('Food and rent'),
            updatedAt: Value(DateTime(2026, 8, 11)),
          ),
        );
        expect(key('loanPayoff'), findsOneWidget);
      });
    });

    testWidgets('the notice comes up after the ending', (tester) async {
      await open(tester, 'rahul');
      await repay(tester);
      await ms(tester, 480);
      expect(key('loanNotice'), findsNothing);
      await ms(tester, 200);
      expect(key('loanNotice'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('Undo travels back', (tester) async {
      final ui = await open(tester, 'rahul');
      final ring = topOf(tester, 'loanEndRing');
      await repay(tester);
      await ms(tester, 900);
      final down = topOf(tester, 'loanEndRing');
      await tester.tap(key('loanUndo'));
      for (
        var i = 0;
        i < 20 && key('loanRecordRepayment').evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      await ms(tester, 110);
      expect(topOf(tester, 'loanEndRing'), inExclusiveRange(ring, down));
      await tester.pumpAndSettle();
      expect(topOf(tester, 'loanEndRing'), moreOrLessEquals(ring));
      expect(key('loanPayoff'), findsNothing);
      expect(opacityOf(tester, key('loanRecordRepayment')), 1);
      expect(await status(ui, 'rahul'), LoanStatus.active);
    });

    testWidgets('on Undo the repayment’s row fades, it isn’t cut', (
      tester,
    ) async {
      await open(tester, 'rahul');
      await repay(tester);
      await ms(tester, 900);
      final row = find.textContaining('Nothing left');
      expect(opacityOf(tester, row), 1);
      await tester.tap(key('loanUndo'));
      for (
        var i = 0;
        i < 20 && key('loanRecordRepayment').evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      expect(opacityOf(tester, row), 1);
      await ms(tester, 30);
      expect(opacityOf(tester, row), inExclusiveRange(0, 1));
      await ms(tester, 40);
      expect(opacityOf(tester, row), 0);
      await tester.pumpAndSettle();
      expect(row, findsNothing);
    });

    testWidgets('undone mid-move, it turns round where it is', (tester) async {
      final ui = await open(tester, 'rahul');
      final ring = topOf(tester, 'loanEndRing');
      await repay(tester);
      await ms(tester, 130);
      final at = topOf(tester, 'loanEndRing');
      final entry = (await ui.data.getLoans(
        referenceDate: ui.data.now,
      )).firstWhere((l) => l.loan.id == 'rahul').entries.last;
      await ui.data.ok(ui.data.repay.remove([entry.id]));
      final from = topOf(tester, 'loanEndRing');
      RefreshBuses.loans.notifyChanged();
      RefreshBuses.budgets.notifyChanged();
      await tester.pump();
      await tester.pump();
      expect(topOf(tester, 'loanEndRing'), closeTo(from, 12));
      expect(from, greaterThanOrEqualTo(at));
      await tester.pumpAndSettle();
      expect(topOf(tester, 'loanEndRing'), moreOrLessEquals(ring));
      expect(find.text('₹1,000 of ₹4,000 repaid'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('with reduced motion it is simply settled', (tester) async {
      await open(tester, 'rahul', reduced: true);
      await repay(tester);
      expect(key('loanRecordRepayment'), findsNothing);
      expect(key('loanFigureRoll'), findsNothing);
      expect(opacityOf(tester, key('loanPayoff')), 1);
      await tester.pump(const Duration(milliseconds: 20));
      expect(key('loanNotice'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('leaving mid-move throws nothing', (tester) async {
      final ui = await open(tester, 'rahul');
      await repay(tester);
      await ms(tester, 100);
      ui.router.go('/app/loans/dad');
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a borrowed loan set aside says nothing of today’s amount', (
      tester,
    ) async {
      final ui = await open(tester, 'dad');
      final before = (await ui.data.figures()).dailySafeToSpend;
      await repay(tester);
      await tester.pumpAndSettle();
      expect((await ui.data.figures()).dailySafeToSpend, before);
      expect(find.text('You repaid'), findsOneWidget);
      expect(key('loanPayoff'), findsNothing);
    });

    testWidgets('a borrowed loan not set aside says less', (tester) async {
      await open(tester, 'l1', seed: (h) async => h.borrow(2200));
      await repay(tester);
      await tester.pumpAndSettle();
      expect(find.textContaining('less a day, to 31 Aug'), findsOneWidget);
    });

    testWidgets('settled from the menu link, it ends the same way', (
      tester,
    ) async {
      await open(tester, 'rahul');
      await tester.tap(key('loanSettle'));
      await tester.pumpAndSettle();
      await tester.tap(key('settleSave'));
      await tester.pumpAndSettle();
      expect(key('loanPayoff'), findsOneWidget);
    });

    for (final (name, scale, locale) in [
      ('at 200 % text', 2.0, const Locale('en')),
      ('in Arabic', 1.0, const Locale('ar')),
      ('in Arabic at 200 %', 2.0, const Locale('ar')),
    ]) {
      testWidgets(name, (tester) async {
        await loadAppFonts();
        await open(
          tester,
          'rahul',
          textScale: scale,
          size: const Size(360, 2400),
          locale: locale,
        );
        await tester.tap(key('loanSettle'));
        await tester.pumpAndSettle();
        await tester.tap(key('settleSave'));
        await ms(tester, 1200);
        expect(key('loanPayoff'), findsOneWidget);
        await tester.pumpAndSettle();
        expect(opacityOf(tester, key('loanPayoff')), 1);
      });
    }
  });

  group('a figure too long for its word beside it', () {
    final old = find.text('still to come back');

    Future<void> lend(LoansHarness h) async {
      await h.ok(
        h.manage.create(h.draft(amount: 150000, due: DateTime(2026, 8, 20))),
      );
      await h.pay(500);
    }

    testWidgets('settled, the old word fades where it was', (tester) async {
      await loadAppFonts();
      await open(tester, 'l1', seed: lend);
      final at = tester.getRect(old);
      expect(at.top, greaterThan(tester.getCenter(key('loanFigure')).dy));
      await repay(tester);
      var frames = 0;
      while (old.evaluate().isNotEmpty && opacityOf(tester, old) > 0) {
        expect(tester.getRect(old), rectMoreOrLessEquals(at, epsilon: 1));
        frames++;
        await tester.pump(const Duration(milliseconds: 10));
      }
      expect(frames, greaterThan(8));
      await tester.pumpAndSettle();
      expect(old, findsNothing);
      expect(find.text('repaid'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('and back on Undo, the same the other way', (tester) async {
      await loadAppFonts();
      await open(tester, 'l1', seed: lend);
      final under = tester.getRect(old);
      await repay(tester);
      await ms(tester, 900);
      final repaid = find.text('repaid');
      final at = tester.getRect(repaid);
      await tester.tap(key('loanUndo'));
      for (var i = 0; i < 20 && old.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      expect(tester.getRect(repaid), rectMoreOrLessEquals(at, epsilon: 1));
      // The new word waits for the line under it to make way.
      await ms(tester, 100);
      expect(opacityOf(tester, repaid), 0);
      expect(opacityOf(tester, old), 0);
      await tester.pumpAndSettle();
      expect(repaid, findsNothing);
      expect(tester.getRect(old), rectMoreOrLessEquals(under, epsilon: 1));
      expect(opacityOf(tester, old), 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('part repaid to a shorter one, its word doesn’t jump', (
      tester,
    ) async {
      await loadAppFonts();
      await open(
        tester,
        'l1',
        seed: (h) => h.ok(
          h.manage.create(h.draft(amount: 12500, due: DateTime(2026, 8, 20))),
        ),
      );
      final at = tester.getRect(old);
      await repay(tester, amount: '12000');
      // Until then the word is where it was, whatever is on its way in.
      expect(opacityOf(tester, old.last), 1);
      expect(tester.getRect(old.last), rectMoreOrLessEquals(at, epsilon: 1));
      await tester.pumpAndSettle();
      expect(old, findsOneWidget);
      expect(opacityOf(tester, old), 1);
    });
  });

  group('part of it repaid', () {
    testWidgets('what is under the line glides to its place', (tester) async {
      await open(tester, 'rahul');
      final settle = topOf(tester, 'loanSettle');
      await repay(tester, amount: '500');
      expect(topOf(tester, 'loanSettle'), closeTo(settle, 3));
      expect(key('loanFigureRoll'), findsWidgets);
      await ms(tester, 130);
      final midway = topOf(tester, 'loanSettle');
      expect(midway, greaterThan(settle + 5));
      await tester.pumpAndSettle();
      expect(topOf(tester, 'loanSettle'), greaterThan(midway + 5));
      expect(find.text('₹1,500 of ₹4,000 repaid'), findsOneWidget);
      expect(key('loanPayoff'), findsNothing);
    });

    testWidgets('with reduced motion it is there at once', (tester) async {
      await open(tester, 'rahul', reduced: true);
      await repay(tester, amount: '500');
      final there = topOf(tester, 'loanSettle');
      expect(key('loanFigureRoll'), findsNothing);
      await tester.pumpAndSettle();
      expect(topOf(tester, 'loanSettle'), there);
    });
  });

  group('LoanMotionColumn', () {
    testWidgets('a change mid-travel goes on from what is on screen', (
      tester,
    ) async {
      late LoanChange change;
      var heights = {'a': 40.0, 'b': 40.0};
      late StateSetter set;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: _Host(
              onReady: (c, s) {
                change = c;
                set = s;
              },
              build: (change) => LoanMotionColumn(
                change: change,
                items: [
                  for (final MapEntry(:key, :value) in heights.entries)
                    LoanMotionItem(
                      id: key,
                      child: SizedBox(key: Key(key), height: value),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      double top(String k) => tester.getTopLeft(key(k)).dy;
      expect(top('b'), 40);

      set(() {
        change.begin(reduced: false);
        heights = {'a': 40, 'new': 100, 'b': 40};
      });
      await tester.pump();
      expect(top('b'), 40);
      await tester.pump(const Duration(milliseconds: 120));
      final midway = top('b');
      expect(midway, inExclusiveRange(60, 130));

      set(() {
        change.begin(reduced: false);
        heights = {'a': 40, 'b': 40};
      });
      await tester.pump();
      expect(top('b'), moreOrLessEquals(midway, epsilon: 0.01));
      // The one that left is still there, going.
      expect(key('new'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(top('b'), 40);
      expect(key('new'), findsNothing);
    });
  });
}

class _Host extends StatefulWidget {
  final void Function(LoanChange change, StateSetter set) onReady;
  final Widget Function(LoanChange change) build;

  const _Host({required this.onReady, required this.build});

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with SingleTickerProviderStateMixin {
  late final LoanChange _change;

  @override
  void initState() {
    super.initState();
    _change = LoanChange(this);
    widget.onReady(_change, setState);
  }

  @override
  void dispose() {
    _change.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.build(_change);
}
