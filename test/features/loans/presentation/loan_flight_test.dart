import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/events/refresh_bus.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/loans/domain/services/loan_ledger.dart';
import 'package:monivo/features/loans/domain/usecases/get_loans_usecase.dart';
import 'package:monivo/features/loans/presentation/bloc/loans_cubit.dart';
import 'package:monivo/features/loans/presentation/widgets/loan_flight.dart';
import 'package:monivo/features/loans/presentation/widgets/loan_row.dart';
import 'package:monivo/features/plan/presentation/plan_tab.dart';

import '../../../goldens/golden_harness.dart' show loadAppFonts;
import '../../../helpers/pay_later_fakes.dart';
import '../loans_ui_harness.dart';

Finder key(String k) => find.byKey(Key(k));

/// A new loan flies from its form to its row, the list's sums change as it
/// lands, and anything that can't fly fades in as it always did.
void main() {
  final card = key('loanFlightCard');
  final row = find.ancestor(
    of: find.descendant(
      of: find.byType(LoanRow),
      matching: find.text('Meera Nair'),
    ),
    matching: find.byType(LoanRow),
  );

  Future<LoansUi> open(
    WidgetTester tester, {
    bool reduced = false,
    String? location,
    Size size = const Size(360, 780),
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) => LoansUi.open(
    tester,
    seed: LoansUi.everything,
    size: size,
    reduced: reduced,
    location: location,
    locale: locale,
    textScale: textScale,
  );

  /// Fills in a loan of ₹2,000 to Meera Nair, due as [due] says.
  Future<void> fill(WidgetTester tester, {String due = 'week'}) async {
    await tester.enterText(key('loanAmount'), '2000');
    await tester.enterText(key('loanName'), 'Meera Nair');
    await tester.pumpAndSettle();
    await tester.tap(key('loanDue_$due'));
    await tester.pumpAndSettle();
  }

  /// Saves, up to the frame the form has let go of the loan.
  Future<void> save(WidgetTester tester) async {
    await tester.tap(key('loanSave'));
    for (var i = 0; i < 20 && key('loanFormClose').evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      if (card.evaluate().isNotEmpty) break;
    }
  }

  /// Steps on in small frames, letting the list read the database.
  Future<void> ms(WidgetTester tester, int ms) async {
    for (var i = 0; i < ms; i += 10) {
      await tester.pump(const Duration(milliseconds: 10));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
  }

  double opacityOf(WidgetTester tester, Finder of) => tester
      .widget<AnimatedOpacity>(
        find.ancestor(of: of, matching: find.byType(AnimatedOpacity)).first,
      )
      .opacity;

  List<String> texts(WidgetTester tester, Finder of) => [
    for (final t in tester.widgetList<RichText>(
      find.descendant(of: of, matching: find.byType(RichText)),
    ))
      t.text.toPlainText(),
  ];

  /// The row in the list, not the copy that flies.
  Finder listed() => find.descendant(
    of: find.byType(ListView),
    matching: key('loanRow_${_id(row)}'),
  );

  testWidgets('it lands on its row, and the sums change then', (tester) async {
    await open(tester);
    await tester.tap(key('loansAdd'));
    await tester.pumpAndSettle();
    await fill(tester);
    await save(tester);
    expect(card, findsOneWidget);
    expect(LoanLanding.open, isNull);

    // On its way: the row holds its place, empty; the sums are as before.
    await ms(tester, 150);
    expect(card, findsOneWidget);
    expect(listed(), findsOneWidget);
    expect(opacityOf(tester, listed()), 0);
    expect(texts(tester, key('loanSide_lent')), contains('₹5,300'));

    // Down.
    final place = tester.getRect(listed());
    await ms(tester, 350);
    expect(opacityOf(tester, listed()), 1);
    expect(tester.getRect(listed()).top, place.top);
    await ms(tester, 700);
    expect(card, findsNothing);
    expect(texts(tester, key('loanSide_lent')), contains('₹7,300'));
    expect(key('loanNotice'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a screen reader hears the row, not the copy', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    await tester.tap(key('loansAdd'));
    await tester.pumpAndSettle();
    await fill(tester);
    await save(tester);
    await ms(tester, 200);
    expect(card, findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Meera Nair')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('^Meera Nair')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a touch ends it: the row is there', (tester) async {
    await open(tester);
    await tester.tap(key('loansAdd'));
    await tester.pumpAndSettle();
    await fill(tester);
    await save(tester);
    await ms(tester, 170);
    final touch = await tester.startGesture(const Offset(180, 500));
    await tester.pump();
    expect(opacityOf(tester, listed()), 1);
    await ms(tester, 150);
    expect(card, findsNothing);
    await touch.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  /// How much of the row in the list shows, frame by frame from when it is
  /// there until it is all there.
  Future<List<double>> comingIn(WidgetTester tester) async {
    final seen = <double>[];
    for (var i = 0; i < 150 && (seen.isEmpty || seen.last < 1); i++) {
      if (row.evaluate().isNotEmpty && listed().evaluate().isNotEmpty) {
        seen.add(
          tester
              .widgetList<FadeTransition>(
                find.ancestor(
                  of: listed(),
                  matching: find.byType(FadeTransition),
                ),
              )
              .fold(1, (shown, fade) => shown * fade.opacity.value),
        );
      }
      await tester.pump(const Duration(milliseconds: 10));
    }
    return seen;
  }

  void expectOneFade(List<double> seen) {
    expect(seen.first, lessThan(0.3));
    expect(seen.last, 1);
    for (var i = 1; i < seen.length; i++) {
      expect(seen[i], greaterThanOrEqualTo(seen[i - 1]), reason: '$seen');
    }
    // Over the list's own fade, not longer: it isn't faded twice.
    expect(seen.length, inInclusiveRange(8, 20), reason: '$seen');
  }

  testWidgets('a row already there fades in when the flight ends early', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(key('loansAdd'));
    await tester.pumpAndSettle();
    await fill(tester);
    await save(tester);
    await ms(tester, 170);
    final touch = await tester.startGesture(const Offset(180, 500));
    expectOneFade(await comingIn(tester));
    await touch.up();
    await tester.pumpAndSettle();
  });

  for (final wait in [400, 900]) {
    testWidgets('a list $wait ms late fades its row in, once', (tester) async {
      final ui = await open(tester, location: '/app/loans/dad');
      final slow = _SlowLoans(
        repository: ui.data.loans,
        clock: () => ui.data.now,
      );
      await getIt.unregister<LoansCubit>();
      getIt.registerFactory<LoansCubit>(
        () => LoansCubit(
          getLoans: slow,
          budgets: ManageBudgetUseCase(
            repository: ui.data.budgets,
            reconcileTabs: FakeReconcileTabUseCase(),
            loans: ui.data.loans,
          ),
          clock: () => ui.data.now,
        ),
      );
      ui.router.go(PlanTab.loans.location);
      await tester.pumpAndSettle();
      await tester.tap(key('loansAdd'));
      await tester.pumpAndSettle();
      await fill(tester);
      slow.wait = Duration(milliseconds: wait);
      await save(tester);
      expect(card, findsOneWidget);
      expectOneFade(await comingIn(tester));
      expect(card, findsNothing);
      slow.wait = Duration.zero;
      await tester.pumpAndSettle();

      // Built anew, the list has it there like the rest.
      await tester.tap(key('loanFilter_overdue'));
      await tester.pumpAndSettle();
      await tester.tap(key('loanFilter_all'));
      await tester.pumpAndSettle();
      expect(listed(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('overdue from the start, its button comes with the rest', (
    tester,
  ) async {
    await open(tester, size: const Size(360, 1000));
    await tester.tap(key('loansAdd'));
    await tester.pumpAndSettle();
    await tester.enterText(key('loanAmount'), '2000');
    await tester.enterText(key('loanName'), 'Meera Nair');
    await tester.pumpAndSettle();
    for (final (field, day) in [('loanDate', '1'), ('loanDue_pick', '5')]) {
      await tester.tap(key(field));
      await tester.pumpAndSettle();
      await tester.tap(find.text(day));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }
    await save(tester);
    expect(card, findsOneWidget);
    final button = find.descendant(
      of: find.byType(LoanFlight),
      matching: find.text('Record repayment'),
    );
    double shown() => tester
        .widgetList<FadeTransition>(
          find.ancestor(of: button, matching: find.byType(FadeTransition)),
        )
        .fold(1, (shown, fade) => shown * fade.opacity.value);
    expect(button, findsOneWidget);
    expect(shown(), 0);
    await ms(tester, 80);
    expect(shown(), 0);
    await ms(tester, 200);
    expect(button, findsOneWidget);
    expect(shown(), 1);
    await tester.pumpAndSettle();
    expect(card, findsNothing);
  });

  testWidgets('leaving mid-flight throws nothing', (tester) async {
    final ui = await open(tester);
    await tester.tap(key('loansAdd'));
    await tester.pumpAndSettle();
    await fill(tester);
    await save(tester);
    await ms(tester, 120);
    ui.router.go('/app/loans/dad');
    await ms(tester, 400);
    expect(card, findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('taken away whole mid-flight throws nothing', (tester) async {
    await open(tester);
    await tester.tap(key('loansAdd'));
    await tester.pumpAndSettle();
    await fill(tester);
    await save(tester);
    await ms(tester, 60);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Undo after it landed takes the row away', (tester) async {
    await open(tester);
    await tester.tap(key('loansAdd'));
    await tester.pumpAndSettle();
    await fill(tester);
    await save(tester);
    await ms(tester, 900);
    await tester.tap(key('loanUndo'));
    await ms(tester, 300);
    await tester.pumpAndSettle();
    expect(find.text('Meera Nair'), findsNothing);
    expect(texts(tester, key('loanSide_lent')), contains('₹5,300'));
  });

  for (final (name, scale, locale) in [
    ('in Arabic', 1.0, const Locale('ar')),
    ('at 130 % text', 1.3, const Locale('en')),
  ]) {
    testWidgets('it lands $name', (tester) async {
      await loadAppFonts();
      await open(
        tester,
        locale: locale,
        textScale: scale,
        size: const Size(360, 1400),
      );
      await tester.tap(key('loansAdd'));
      await tester.pumpAndSettle();
      await fill(tester);
      await save(tester);
      expect(card, findsOneWidget);
      await ms(tester, 900);
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      expect(opacityOf(tester, listed()), 1);
      expect(tester.takeException(), isNull);
    });
  }

  group('nothing flies', () {
    Future<void> settles(WidgetTester tester) async {
      await tester.tap(key('loanSave'));
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        expect(card, findsNothing);
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    testWidgets('with reduced motion', (tester) async {
      await open(tester, reduced: true);
      await tester.tap(key('loansAdd'));
      await tester.pumpAndSettle();
      await fill(tester);
      await settles(tester);
      expect(find.text('Meera Nair'), findsOneWidget);
      expect(texts(tester, key('loanSide_lent')), contains('₹7,300'));
    });

    testWidgets('without a due date', (tester) async {
      await open(tester);
      await tester.tap(key('loansAdd'));
      await tester.pumpAndSettle();
      await fill(tester, due: 'none');
      await settles(tester);
      expect(find.text('Meera Nair'), findsOneWidget);
    });

    testWidgets('from a form opened elsewhere', (tester) async {
      await open(tester, location: '/app/loans/new?side=lent');
      await fill(tester);
      await settles(tester);
    });

    testWidgets('when a loan is edited', (tester) async {
      final ui = await open(tester);
      ui.router.push('/app/loans/rahul/edit');
      await tester.pumpAndSettle();
      await tester.enterText(key('loanName'), 'Rahul M');
      await tester.pumpAndSettle();
      await settles(tester);
      expect(find.text('Rahul M'), findsOneWidget);
    });
  });

  testWidgets('a row out of view fades in instead', (tester) async {
    await open(tester, size: const Size(360, 560));
    await tester.tap(key('loansAdd'));
    await tester.pumpAndSettle();
    await tester.enterText(key('loanAmount'), '2000');
    await tester.enterText(key('loanName'), 'Meera Nair');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(key('loanDue_week'));
    await tester.pumpAndSettle();
    await tester.tap(key('loanDue_week'));
    await tester.pumpAndSettle();
    await save(tester);
    await ms(tester, 800);
    await tester.pumpAndSettle();
    expect(card, findsNothing);
    expect(texts(tester, key('loanSide_lent')), contains('₹7,300'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a repayment rolls the sums and changes the row in place', (
    tester,
  ) async {
    final ui = await open(tester);
    await ui.data.pay(500, loan: 'rahul', entry: 'rahul2');
    RefreshBuses.loans.notifyChanged();
    RefreshBuses.budgets.notifyChanged();
    await ms(tester, 80);
    // The figure rolls: old and new digits are on screen together.
    final lent = texts(tester, key('loanSide_lent'));
    expect(lent, containsAll(['5', '4']));
    await tester.pumpAndSettle();
    expect(texts(tester, key('loanSide_lent')), contains('₹4,800'));
    expect(find.textContaining('₹1,500 of ₹4,000 repaid'), findsOneWidget);
  });
}

String _id(Finder row) =>
    (row.evaluate().first.widget as LoanRow).ledger.loan.id;

/// Reads the loans late, as a busy phone does.
class _SlowLoans extends GetLoansUseCase {
  _SlowLoans({required super.repository, super.clock});

  Duration wait = Duration.zero;

  @override
  Future<List<LoanLedger>> call({DateTime? referenceDate}) async {
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    return super.call(referenceDate: referenceDate);
  }
}
