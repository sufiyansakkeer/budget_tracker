import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/currency/currency_formatter.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/navigation/nav_add_button.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_bottom_sheet.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/features/budget/domain/entities/budget_error.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/budget/presentation/start_next_period.dart';
import 'package:monivo/features/dashboard/presentation/line/home_budget_actions.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_safe_to_spend_usecase.dart';
import 'package:monivo/features/dashboard/presentation/line/platform_painter.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_bloc.dart';
import 'package:monivo/features/expenses/presentation/quick_add/add_description_field.dart';
import 'package:monivo/features/expenses/presentation/quick_add/quick_add_sheet.dart';
import 'package:monivo/features/expenses/presentation/widgets/expense_undo.dart';
import 'package:monivo/features/pay_later/domain/usecases/get_tabs_usecase.dart';

import '../../../../helpers/haptics_recorder.dart';
import '../../../../helpers/pay_later_fakes.dart';
import '../../../../helpers/pay_later_fixtures.dart';
import '../expense_test_fakes.dart';

final _now = DateTime(2026, 10, 8, 14, 30);

/// Spec §8's day, 9 Dec, moved to 9 Nov 2026 at 8 PM so it is never in
/// the future (a 1–30 Nov budget has the same 22 days left, today
/// included).
final _specNow = DateTime(2026, 11, 9, 20);

/// Today's Safe Spending for the Personal budget as the engine works it out
/// from [periodSpent] and [todaySpent], dated [_now]: 2,400 over 24 days
/// (8–31 Oct), 100 a day.
class _FakeSafeToSpend implements GetSafeToSpendUseCase {
  double budgetAmount = 2400;
  double todaySpent = 0;
  final List<String> asked = [];

  SafeToSpendInput _input(String budgetId) => SafeToSpendInput(
    budgetId: budgetId,
    budgetName: 'Personal',
    currency: 'INR',
    startDate: DateTime(2026, 10, 8),
    endDate: DateTime(2026, 10, 31),
    today: DateTime(2026, 10, 8),
    budgetAmount: budgetAmount,
    periodSpent: todaySpent,
    todaySpent: todaySpent,
    commitments: const [],
  );

  @override
  Future<BudgetResult<SafeToSpendEntity>> call({
    required String budgetId,
    DateTime? referenceDate,
  }) async {
    asked.add(budgetId);
    return BudgetSuccess(
      SafeToSpendCalculator(
        BudgetCalculationService(),
      ).calculate(_input(budgetId)),
    );
  }

  @override
  Future<SafeToSpendInput?> inputFor({
    required String budgetId,
    DateTime? referenceDate,
  }) async => _input(budgetId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Spec §8 (on [_specNow]): ₹30,000 for the month, ₹6,000 spent (₹300
/// today), Electricity ₹2,200 due on the 15th, ₹1,000 kept aside and a
/// ₹2,000 savings goal: ₹868.18 today. [over] adds Dinner out ₹700
/// (₹131.82 over).
class _SpecSafeToSpend implements GetSafeToSpendUseCase {
  double periodSpent;
  double todaySpent;

  _SpecSafeToSpend({bool over = false})
    : periodSpent = over ? 6700 : 6000,
      todaySpent = over ? 1000 : 300;

  SafeToSpendInput _input(String budgetId) => SafeToSpendInput(
    budgetId: budgetId,
    budgetName: 'Personal',
    currency: 'INR',
    startDate: DateTime(2026, 11, 1),
    endDate: DateTime(2026, 11, 30),
    today: DateTime(2026, 11, 9),
    budgetAmount: 30000,
    periodSpent: periodSpent,
    todaySpent: todaySpent,
    commitments: [
      CommitmentOccurrence(
        billId: 'electricity',
        title: 'Electricity',
        amount: 2200,
        dueDate: DateTime(2026, 11, 15),
        isOverdue: false,
      ),
    ],
    reservedAmount: 1000,
    savingsTarget: 2000,
  );

  /// What the engine sees once [amount] more is saved today.
  void spend(double amount) {
    periodSpent += amount;
    todaySpent += amount;
  }

  @override
  Future<BudgetResult<SafeToSpendEntity>> call({
    required String budgetId,
    DateTime? referenceDate,
  }) async => BudgetSuccess(
    SafeToSpendCalculator(
      BudgetCalculationService(),
    ).calculate(_input(budgetId)),
  );

  @override
  Future<SafeToSpendInput?> inputFor({
    required String budgetId,
    DateTime? referenceDate,
  }) async => _input(budgetId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Reads the active budget only once [gate] completes.
class _GatedBudgetRepository extends StubBudgetRepository {
  final gate = Completer<void>();

  _GatedBudgetRepository(super.initial);

  @override
  Future<String?> getActiveBudgetId() async {
    await gate.future;
    return super.getActiveBudgetId();
  }
}

/// Stores a budget's changes, as "Start Personal today" makes one.
class _UpdatingBudgetRepository extends StubBudgetRepository {
  _UpdatingBudgetRepository(StubBudgetRepository from) {
    budgets.addAll(from.budgets);
    activeId = from.activeId;
  }

  @override
  Future<BudgetEntity> updateBudget(BudgetEntity budget) async {
    budgets[budget.id] = budget;
    return budget;
  }
}

/// The engine's input for Personal, 1–30 Nov, read on [_now] (8 Oct):
/// not started, in 24 days.
class _NotStartedSafeToSpend implements GetSafeToSpendUseCase {
  @override
  Future<SafeToSpendInput?> inputFor({
    required String budgetId,
    DateTime? referenceDate,
  }) async => SafeToSpendInput(
    budgetId: budgetId,
    budgetName: 'Personal',
    currency: 'INR',
    startDate: DateTime(2026, 11, 1),
    endDate: DateTime(2026, 11, 30),
    today: DateTime(2026, 10, 8),
    budgetAmount: 30000,
    periodSpent: 0,
    todaySpent: 0,
    commitments: const [],
  );

  @override
  Future<BudgetResult<SafeToSpendEntity>> call({
    required String budgetId,
    DateTime? referenceDate,
  }) async => const BudgetError(
    BudgetFailure(type: BudgetErrorType.notFound, message: 'not here'),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late MemoryExpenseRepository expenses;
  late StubBudgetRepository budgets;

  setUp(() {
    QuickAddSheet.clock = () => _now;
    expenses = MemoryExpenseRepository();
    budgets = StubBudgetRepository([
      testBudget(start: DateTime(2026, 10, 1), end: DateTime(2026, 10, 31)),
    ]);
    ExpenseUndo.blocFactory = () => memoryExpenseBloc(expenses, budgets);
  });
  tearDown(() {
    QuickAddSheet.clock = DateTime.now;
    ExpenseUndo.blocFactory = () => getIt<ExpenseBloc>();
  });

  ExpenseEntity spent(
    String categoryId,
    int day, {
    String? id,
    double amount = 100,
    int month = 10,
    int hour = 9,
    int minute = 0,
    String? note,
  }) => ExpenseEntity(
    id: id ?? 'seed_${categoryId}_$day',
    budgetId: 'personal',
    amount: amount,
    categoryId: categoryId,
    note: note,
    date: DateTime(2026, month, day),
    time: DateTime(2026, month, day, hour, minute),
    createdAt: DateTime(2026, month, day),
    updatedAt: DateTime(2026, month, day),
  );

  /// Spec §8's default (or [over]) day: the budget running and today's
  /// expenses on the platform, oldest first.
  _SpecSafeToSpend specDay({bool over = false}) {
    QuickAddSheet.clock = () => _specNow;
    budgets = StubBudgetRepository([
      testBudget(start: DateTime(2026, 11, 1), end: DateTime(2026, 11, 30)),
    ]);
    ExpenseUndo.blocFactory = () => memoryExpenseBloc(expenses, budgets);
    for (final e in [
      spent('food', 9, id: 'chai', amount: 60, month: 11, hour: 8, minute: 40),
      spent('travel', 9, id: 'auto', amount: 120, month: 11, hour: 9),
      spent('food', 9, id: 'lunch', amount: 120, month: 11, hour: 13),
      if (over)
        spent('food', 9, id: 'dinnerOut', amount: 700, month: 11, hour: 19),
    ]) {
      expenses.store[e.id] = e;
    }
    return _SpecSafeToSpend(over: over);
  }

  /// Opens the sheet from a button, as the app does, so closing it and the
  /// value it returns can be checked. Returns the route it asked for. The
  /// dock's + is on screen too, for its success tick.
  Future<List<String?>> open(
    WidgetTester tester, {
    Size size = const Size(400, 900),
    double textScale = 1,
    bool reduceMotion = false,
    GetSafeToSpendUseCase? safeToSpend,
    FakeTabPurchaseUseCase? tabPurchases,
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final results = <String?>[];
    final bloc = memoryExpenseBloc(
      expenses,
      budgets,
      safeToSpend: safeToSpend,
      tabPurchases: tabPurchases,
    );
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () async {
                    results.add(
                      await AppBottomSheet.show<String>(
                        context: context,
                        // As QuickAddSheet.show: the sheet draws its own.
                        showDragHandle: false,
                        builder: (_) => BlocProvider<ExpenseBloc>.value(
                          value: bloc,
                          child: const QuickAddSheet(),
                        ),
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
            bottomNavigationBar: Align(
              heightFactor: 1,
              child: NavAddButton(onPressed: () {}),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      // Placeholders shimmer until the budget arrives.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
    return results;
  }

  /// Taps [keys] on the pad, then lets the preview's moves finish (300 ms,
  /// well inside the amount's announce delay).
  Future<void> typeAmount(WidgetTester tester, String keys) async {
    for (final k in keys.split('')) {
      final key = k == '.' ? 'amountPad_decimal' : 'amountPad_$k';
      await tester.tap(find.byKey(Key(key)));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> tapCategory(WidgetTester tester, String id) async {
    final chip = find.byKey(Key('quickCategory_$id'));
    await tester.ensureVisible(chip);
    await tester.pump();
    await tester.tap(chip);
    await tester.pump();
  }

  /// Taps Add and lets the save finish and the sheet drop, but stops well
  /// inside the snackbar's 4 s.
  Future<void> tapAdd(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('quickAddSave')));
    await tester.tap(find.byKey(const Key('quickAddSave')));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Picks [day] of the month shown in the date chip's picker.
  Future<void> pickDate(WidgetTester tester, int day) async {
    await tester.tap(find.byKey(const Key('quickDate')));
    await tester.pumpAndSettle();
    // In the picker: the pad under it has digits too.
    await tester.tap(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.text('$day'),
      ),
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  Finder rich(String text) => find.textContaining(text, findRichText: true);

  testWidgets('a budget that cannot be read is not reported as missing', (
    tester,
  ) async {
    budgets.failActiveReads = true;
    await open(tester);

    expect(find.text("Couldn't load"), findsOneWidget);
    expect(find.text('No budget yet'), findsNothing);
  });

  testWidgets('categories that cannot be read say so too', (tester) async {
    expenses.failCategories = 'disk busy';
    await open(tester);

    expect(find.text("Couldn't load"), findsOneWidget);
  });

  testWidgets('Try again loads the sheet once reads work', (tester) async {
    budgets.failActiveReads = true;
    await open(tester);

    budgets.failActiveReads = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load"), findsNothing);
    expect(find.byKey(const Key('quickCategory_food')), findsOneWidget);
  });

  testWidgets('opens as New expense: today, paid now, most used first', (
    tester,
  ) async {
    for (final s in [spent('fuel', 2), spent('fuel', 3), spent('travel', 5)]) {
      expenses.store[s.id] = s;
    }
    final handle = tester.ensureSemantics();
    await open(tester);

    expect(find.text('New expense'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    final date = tester
        .getSemantics(find.byKey(const Key('quickDate')))
        .getSemanticsData();
    expect(date.label, 'Date: today. Change date');
    expect(date.hasFlag(SemanticsFlag.isButton), isTrue);
    expect(date.hasAction(SemanticsAction.tap), isTrue);
    final now = tester.getSemantics(find.byKey(const Key('quickPaid_now')));
    expect(now.getSemanticsData().hasFlag(SemanticsFlag.isChecked), isTrue);
    expect(
      now.getSemanticsData().hasFlag(SemanticsFlag.isInMutuallyExclusiveGroup),
      isTrue,
    );
    final later = tester.getSemantics(find.byKey(const Key('quickPaid_later')));
    expect(later.getSemanticsData().hasFlag(SemanticsFlag.isChecked), isFalse);
    expect(find.bySemanticsLabel('Category, most used first'), findsOneWidget);
    expect(find.bySemanticsLabel('Paid'), findsOneWidget);
    expect(chipOrder(tester).take(2), ['fuel', 'travel']);
    handle.dispose();
  });

  testWidgets('three_interactions: amount, category, save', (tester) async {
    await open(tester);

    // The amount counts as one interaction, however many digits.
    await typeAmount(tester, '250');
    await tapCategory(tester, 'food');
    await tapAdd(tester);

    final saved = expenses.store.values.single;
    expect(saved.budgetId, 'personal');
    expect(saved.amount, 250);
    expect(saved.categoryId, 'food');
    expect(saved.date, DateTime(2026, 10, 8));
    expect(saved.time, DateTime(2026, 10, 8, 14, 30));
    expect(saved.note, isNull);
    expect(find.byType(QuickAddSheet), findsNothing);
  });

  testWidgets('a refused key says why under the figure, for 1.8 s, without '
      'moving what is below', (tester) async {
    await open(tester);
    await typeAmount(tester, '250.75');
    final noteTop = tester.getTopLeft(find.byType(AddDescriptionField)).dy;
    expect(find.byKey(const Key('refusedKeyNote')), findsNothing);

    await typeAmount(tester, '3');
    expect(find.text('2 decimals at most'), findsOneWidget);
    expect(tester.getTopLeft(find.byType(AddDescriptionField)).dy, noteTop);

    await typeAmount(tester, '.');
    expect(find.text('One decimal point only'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1900));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('refusedKeyNote')), findsNothing);
    expect(
      tester
          .widget<Semantics>(find.byKey(const Key('quickAddAmount')))
          .properties
          .label,
      contains('250.75'),
    );
  });

  testWidgets('while the description has the keyboard the pad folds, Add '
      'says what it leaves, and the amount brings the pad back', (
    tester,
  ) async {
    await open(tester, safeToSpend: specDay());
    await typeAmount(tester, '250');
    await tester.tap(find.byKey(const Key('quickAddNote')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('amountPad_1')), findsNothing);
    // Beside Add, as plain text (the preview under the keyboard is rich).
    expect(find.text('₹318.18'), findsOneWidget);
    expect(find.text('left today'), findsOneWidget);
    expect(find.text('Add ₹250'), findsOneWidget);

    await tester.tap(find.byKey(const Key('quickAddBackToAmount')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('amountPad_1')), findsOneWidget);
    expect(find.text('left today'), findsNothing);
  });

  testWidgets('what it was is saved as the note', (tester) async {
    await open(tester);
    await typeAmount(tester, '250.5');
    await tester.enterText(find.byKey(const Key('quickAddNote')), ' Dinner ');
    await tapCategory(tester, 'grocery');
    expect(find.text('Add ₹250.50'), findsOneWidget);
    await tapAdd(tester);

    final saved = expenses.store.values.single;
    expect(saved.amount, 250.5);
    expect(saved.note, 'Dinner');
    expect(saved.categoryId, 'grocery');
  });

  testWidgets('save_label: "Add ₹250"', (tester) async {
    await open(tester);
    expect(find.text('Add expense'), findsOneWidget);
    await typeAmount(tester, '250');
    expect(find.text('Add ₹250'), findsOneWidget);
  });

  group('the amount caret (spec §3.2, §5)', () {
    double caret(WidgetTester tester) => tester
        .widget<Opacity>(
          find
              .ancestor(
                of: find.byWidgetPredicate(
                  (w) => w is SizedBox && w.width == 3 && w.height == 43,
                ),
                matching: find.byType(Opacity),
              )
              .first,
        )
        .opacity;

    testWidgets('blinks in 1 s steps, and stops in the background', (
      tester,
    ) async {
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      await open(tester);
      final a = caret(tester);
      await tester.pump(const Duration(milliseconds: 500));
      expect(caret(tester), 1 - a);
      if (caret(tester) == 1) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(caret(tester), 0);

      // In the background there are no frames; the blink stops with them,
      // and comes back on, from the start, with the app.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 2));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(caret(tester), 1);
      await tester.pump(const Duration(milliseconds: 500));
      expect(caret(tester), 0);
    });

    testWidgets('steady with reduced motion', (tester) async {
      // On the platform: the sheet's route is above the test's MediaQuery.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await open(tester);
      expect(caret(tester), 1);
      await tester.pump(const Duration(milliseconds: 500));
      expect(caret(tester), 1);
    });
  });

  group('the preview platform (spec §2.11, §3.2)', () {
    testWidgets('preview_values', (tester) async {
      final handle = tester.ensureSemantics();
      final safe = specDay();
      await open(tester, safeToSpend: safe);
      await typeAmount(tester, '250');

      expect(rich('₹318.18'), findsOneWidget);
      expect(rich('left today'), findsOneWidget);
      expect(rich('was ₹568.18'), findsOneWidget);
      expect(find.text('Tomorrow'), findsOneWidget);
      expect(find.text('About ₹883.33'), findsOneWidget);
      // The outlined piece is labelled where it sits, not in a key line.
      expect(find.text('this expense'), findsOneWidget);
      expect(find.textContaining('Outlined'), findsNothing);

      // Named "What this expense does"; only its words line is a polite
      // live region.
      final region = tester
          .getSemantics(find.byKey(const Key('todayImpact')))
          .getSemanticsData();
      expect(region.hasFlag(SemanticsFlag.isLiveRegion), isFalse);
      expect(region.label, 'What this expense does');
      final words = tester
          .getSemantics(find.byKey(const Key('todayImpactWords')))
          .getSemanticsData();
      expect(words.hasFlag(SemanticsFlag.isLiveRegion), isTrue);

      // The platform is a picture that says every piece.
      final bar = tester
          .getSemantics(find.byKey(const Key('linePreview')))
          .getSemanticsData();
      expect(bar.hasFlag(SemanticsFlag.isImage), isTrue);
      expect(
        bar.label,
        'Today’s ₹868.18 drawn to scale: spent ₹60, spent ₹120, spent ₹120, '
        'this expense ₹250, ₹318.18 left',
      );
      handle.dispose();
    });

    testWidgets('the region speaks once typing pauses', (tester) async {
      final handle = tester.ensureSemantics();
      final safe = specDay();
      await open(tester, safeToSpend: safe);
      String label() => tester
          .getSemantics(find.byKey(const Key('todayImpactWords')))
          .getSemanticsData()
          .label;
      final before = label();
      expect(before, '₹568.18 left today.');
      await typeAmount(tester, '250');
      // Not after every key.
      expect(label(), before);
      await tester.pump(QuickAddSheet.amountAnnounceDelay);
      expect(label(), '₹318.18 left today, was ₹568.18.');
      // Tomorrow is said where it is, not read out.
      final tomorrow = find.bySemanticsLabel('Tomorrow, about ₹883.33');
      expect(tomorrow, findsOneWidget);
      expect(
        tester
            .getSemantics(tomorrow)
            .getSemanticsData()
            .hasFlag(SemanticsFlag.isLiveRegion),
        isFalse,
      );
      handle.dispose();
    });

    testWidgets('over_preview', (tester) async {
      final safe = specDay(over: true);
      await open(tester, safeToSpend: safe);
      await typeAmount(tester, '250');

      expect(rich('₹381.82'), findsOneWidget);
      expect(rich('over today'), findsOneWidget);
      expect(rich('was ₹131.82 over'), findsOneWidget);
      expect(find.text('About ₹850.00'), findsOneWidget);
    });

    group('the key that crosses today’s amount', () {
      const share = 'The overspend is shared by the next 21 days.';
      // The label over the outlined piece.
      const note = 'this expense';

      testWidgets('taps once, on that key only', (tester) async {
        final haptics = recordHaptics(tester);
        await open(tester, safeToSpend: specDay());
        await typeAmount(tester, '70');
        expect(haptics.meanings, isEmpty);
        expect(find.text(note), findsOneWidget);

        // ₹700: 1,000 spent today, ₹131.82 over.
        await typeAmount(tester, '0');
        expect(haptics.meanings, [thresholdHaptic]);
        expect(rich('₹131.82'), findsOneWidget);
        expect(rich('over today'), findsOneWidget);
        expect(rich('was ₹568.18'), findsOneWidget);
        expect(find.text('About ₹861.90'), findsOneWidget);
        expect(find.text(share), findsOneWidget);

        // More keys past it: no more taps.
        await typeAmount(tester, '0');
        expect(haptics.meanings, [thresholdHaptic]);
      });

      testWidgets('going back under reverses it with no tap', (tester) async {
        final haptics = recordHaptics(tester);
        await open(tester, safeToSpend: specDay());
        await typeAmount(tester, '700');
        haptics.clear();

        await tester.tap(find.byKey(const Key('amountPad_backspace')));
        await tester.pumpAndSettle();
        expect(haptics.meanings, isEmpty);
        expect(rich('₹498.18'), findsOneWidget);
        expect(rich('left today'), findsOneWidget);
        expect(find.text(note), findsOneWidget);
        expect(find.textContaining(share), findsNothing);

        // Crossing again taps again.
        await typeAmount(tester, '0');
        expect(haptics.meanings, [thresholdHaptic]);
      });

      testWidgets('the stop comes in and the overrun swells once', (
        tester,
      ) async {
        await open(tester, safeToSpend: specDay());
        await typeAmount(tester, '70');
        await tester.tap(find.byKey(const Key('amountPad_0')));
        await tester.pump();
        final painter = tester
            .widgetList<CustomPaint>(
              find.descendant(
                of: find.byKey(const Key('linePreview')),
                matching: find.byType(CustomPaint),
              ),
            )
            .map((c) => c.painter)
            .whereType<PlatformPainter>()
            .single;
        final t = painter.playback!.transition!;
        // Within 300 ms, the overrun 60 ms behind the stop.
        expect(t.length, const Duration(milliseconds: 300));
        expect(t.frameAt(40).overrun!.w, 0);
        expect(t.frameAt(140).overrun!.w, greaterThan(0));
        expect(t.frameAt(180).crossOpacity, closeTo(0.5, 1e-9));
        expect(t.frameAt(0).stop!.x, greaterThan(t.frameAt(200).stop!.x));
        await tester.pumpAndSettle();
      });

      testWidgets('with reduced motion it shows at once; the tap stays', (
        tester,
      ) async {
        final haptics = recordHaptics(tester);
        // The sheet's route sits above the test's MediaQuery: reduce
        // motion as the platform asks for it.
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await open(tester, safeToSpend: specDay());
        await tester.tap(find.byKey(const Key('amountPad_7')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('amountPad_0')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('amountPad_0')));
        await tester.pump();
        expect(haptics.meanings, [thresholdHaptic]);
        // No cross-fade: one copy of each, straight away.
        expect(rich('over today'), findsOneWidget);
        expect(find.text(share), findsOneWidget);
        final painter = tester
            .widgetList<CustomPaint>(
              find.descendant(
                of: find.byKey(const Key('linePreview')),
                matching: find.byType(CustomPaint),
              ),
            )
            .map((c) => c.painter)
            .whereType<PlatformPainter>()
            .single;
        expect(painter.playback!.running, isFalse);
      });

      testWidgets(
        'with 200% text the share line is in view after the crossing',
        (tester) async {
          await open(
            tester,
            size: const Size(360, 700),
            textScale: 2,
            safeToSpend: specDay(),
          );
          await typeAmount(tester, '700');
          await tester.pumpAndSettle();
          final shared = find.text(share);
          final view = tester.getRect(
            find
                .descendant(
                  of: find.byType(QuickAddSheet),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          final noteRect = tester.getRect(shared);
          expect(noteRect.bottom, lessThanOrEqualTo(view.bottom + 0.5));
          expect(noteRect.top, greaterThanOrEqualTo(view.top - 0.5));
        },
      );
    });

    testWidgets('an expense on another day leaves today alone', (tester) async {
      await open(tester, safeToSpend: _FakeSafeToSpend());
      expect(find.byKey(const Key('todayImpact')), findsOneWidget);
      await pickDate(tester, 7);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.byKey(const Key('todayImpact')), findsNothing);
    });

    testWidgets('nothing when the figures cannot be read', (tester) async {
      await open(tester);
      expect(find.byKey(const Key('todayImpact')), findsNothing);
    });
  });

  group('after saving', () {
    testWidgets('snackbar: what was added and what is left today', (
      tester,
    ) async {
      final safe = specDay();
      await open(tester, safeToSpend: safe);
      await typeAmount(tester, '250');
      await tester.enterText(find.byKey(const Key('quickAddNote')), 'Dinner');
      await tapCategory(tester, 'food');
      safe.spend(250);
      await tapAdd(tester);

      expect(rich('Dinner ₹250 added. Left today ₹318.18'), findsOneWidget);
      final undo = find.byKey(const Key('undoAddAction'));
      expect(tester.getSize(undo).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(undo).width, greaterThanOrEqualTo(64));
    });

    testWidgets('the title is the category without a note', (tester) async {
      final safe = _FakeSafeToSpend();
      await open(tester, safeToSpend: safe);
      await typeAmount(tester, '40');
      await tapCategory(tester, 'food');
      safe.todaySpent = 40;
      await tapAdd(tester);
      // 100 a day; 40 spent leaves 60.
      expect(rich('Food ₹40 added. Left today ₹60.00'), findsOneWidget);
    });

    // Home's words say "₹150 over today" right above it: the snackbar
    // says only what was added.
    testWidgets('an add that goes over says only what was added', (
      tester,
    ) async {
      final haptics = recordHaptics(tester);
      final safe = _FakeSafeToSpend();
      await open(tester, safeToSpend: safe);
      await typeAmount(tester, '250');
      await tapCategory(tester, 'food');
      haptics.clear();
      safe.todaySpent = 250;
      await tapAdd(tester);
      expect(rich('Food ₹250 added'), findsOneWidget);
      expect(rich('over today'), findsNothing);
      // An ordinary add: the light tap.
      expect(haptics, [confirmHaptic]);
    });

    testWidgets('an expense on another day gives the amount only', (
      tester,
    ) async {
      await open(tester, safeToSpend: _FakeSafeToSpend());
      await typeAmount(tester, '30');
      await tapCategory(tester, 'food');
      await pickDate(tester, 7);
      await tapAdd(tester);
      expect(rich('Food ₹30 added'), findsOneWidget);
      expect(rich('Left today'), findsNothing);
    });

    for (final reduce in [false, true]) {
      testWidgets('undoCountdown runs 4 s, linear '
          '(${reduce ? 'reduced motion' : 'motion on'})', (tester) async {
        await open(tester, reduceMotion: reduce);
        await typeAmount(tester, '40');
        await tapCategory(tester, 'food');
        await tapAdd(tester);

        double scale() => tester
            .widget<Transform>(find.byKey(const Key('undoCountdown')))
            .transform
            .storage[0];
        final start = scale();
        await tester.pump(const Duration(seconds: 1));
        final one = scale();
        await tester.pump(const Duration(seconds: 1));
        final two = scale();
        // Linear: the same amount each second, a quarter of the bar.
        expect(start - one, closeTo(one - two, 0.01));
        expect(one - two, closeTo(0.25, 0.01));
        // Gone once the 4 s are up.
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('undoCountdown')), findsNothing);
        expect(rich('Food ₹40 added'), findsNothing);
      });
    }

    testWidgets('Undo deletes the expense it added', (tester) async {
      await open(tester);
      await typeAmount(tester, '40');
      await tapCategory(tester, 'food');
      await tapAdd(tester);
      expect(expenses.store, hasLength(1));

      await tester.tap(find.byKey(const Key('undoAddAction')));
      await tester.pumpAndSettle();
      expect(expenses.store, isEmpty);
      expect(rich('Food ₹40 added'), findsNothing);
    });

    testWidgets('success_tick: the + shows a tick for 1,400 ms', (
      tester,
    ) async {
      await open(tester);
      double plus() => tester
          .widget<FadeTransition>(find.byKey(const Key('nav_add_plus')))
          .opacity
          .value;
      double tick() => tester
          .widget<FadeTransition>(find.byKey(const Key('nav_add_tick')))
          .opacity
          .value;
      expect((plus(), tick()), (1.0, 0.0));

      await typeAmount(tester, '40');
      await tapCategory(tester, 'food');
      // The save lands in tapAdd's first 50 ms; tapAdd runs 400 ms.
      await tapAdd(tester);
      await tester.pump(const Duration(milliseconds: 200));
      expect((plus(), tick()), (0.0, 1.0));

      // Still the tick at ≈ 1.2 s, the plus again after the 1,400 ms
      // dwell and 160 ms back.
      await tester.pump(const Duration(milliseconds: 600));
      expect((plus(), tick()), (0.0, 1.0));
      await tester.pump(const Duration(milliseconds: 600));
      // The way back starts on the next frame and takes 160 ms.
      await tester.pump(const Duration(milliseconds: 200));
      expect((plus(), tick()), (1.0, 0.0));
    });
  });

  group('Paid: Now or Pay later', () {
    late FakeTabPurchaseUseCase purchases;

    setUp(() async {
      purchases = FakeTabPurchaseUseCase();
      await getIt.reset();
      getIt.registerSingleton<GetTabsUseCase>(
        FakeGetTabsUseCase([
          payLaterTab('t1', name: 'Ravi’s canteen', currency: 'INR'),
          payLaterTab('t2', name: 'Deli', currency: 'USD'),
        ]),
      );
    });
    tearDown(getIt.reset);

    testWidgets('pay_later_choice: the tab picker, then the purchase on it', (
      tester,
    ) async {
      await open(tester, tabPurchases: purchases);
      expect(find.byKey(const Key('tab_t1')), findsNothing);

      await tester.tap(find.byKey(const Key('quickPaid_later')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tab_t1')), findsOneWidget);

      await typeAmount(tester, '120');
      await tapCategory(tester, 'food');
      await tester.ensureVisible(find.byKey(const Key('tab_t1')));
      await tester.tap(find.byKey(const Key('tab_t1')));
      await tester.pump();
      await tapAdd(tester);

      // The purchase goes through the Pay later path, onto tab t1.
      expect(purchases.calls, hasLength(1));
      expect(purchases.calls.single, matches(RegExp(r'^create:.+:t1$')));
      expect(purchases.tabIds.values.single, 't1');
      expect(find.byType(QuickAddSheet), findsNothing);
    });

    /// The top of a pad key and of what is under the switch.
    (double, double) places(WidgetTester tester) => (
      tester.getTopLeft(find.byKey(const Key('amountPad_5'))).dy,
      tester.getTopLeft(find.byKey(const Key('quickAddMoreDetails'))).dy,
    );

    testWidgets('the picker opens and closes under the switch, a step at a '
        'time, and the pad never moves', (tester) async {
      // Short, so the form scrolls and what is below the switch moves down.
      await open(tester, tabPurchases: purchases, size: const Size(360, 640));
      final later = find.byKey(const Key('quickPaid_later'));
      await tester.ensureVisible(later);
      await tester.pumpAndSettle();
      final (pad, rest) = places(tester);

      Future<List<double>> follow(Finder tap) async {
        await tester.tap(tap);
        final seen = <double>[];
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          final (key, below) = places(tester);
          expect(key, pad, reason: 'the pad stays under the finger');
          seen.add(below);
        }
        return seen;
      }

      final opening = await follow(later);
      final open_ = opening.last;
      expect(open_, greaterThan(rest + 60));
      expect(
        opening.where((y) => y > rest + 1 && y < open_ - 1),
        isNotEmpty,
        reason: 'it glides rather than jumps',
      );
      final closing = await follow(find.byKey(const Key('quickPaid_now')));
      expect(closing.last, closeTo(rest, 0.5));
      expect(closing.where((y) => y > rest + 1 && y < open_ - 1), isNotEmpty);
      expect(find.byKey(const Key('tabSelector')), findsNothing);
    });

    testWidgets('changed back mid-move it ends closed', (tester) async {
      await open(tester, tabPurchases: purchases);
      await tester.tap(find.byKey(const Key('quickPaid_later')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.byKey(const Key('quickPaid_now')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tabSelector')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('reduced motion: the picker is there at once', (tester) async {
      // The platform's own setting: the sheet is on the root navigator.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await open(tester, tabPurchases: purchases);
      final (pad, _) = places(tester);
      await tester.tap(find.byKey(const Key('quickPaid_later')));
      await tester.pump();
      await tester.pump();
      final (key, below) = places(tester);
      expect(find.byKey(const Key('tab_t1')), findsOneWidget);
      expect(key, pad);
      await tester.pump(const Duration(milliseconds: 100));
      expect(places(tester).$2, below);
    });

    testWidgets('New tab opens the tab form over the sheet and comes back '
        'with the new tab chosen', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final tabs = getIt<GetTabsUseCase>() as FakeGetTabsUseCase;
      final bloc = memoryExpenseBloc(
        expenses,
        budgets,
        tabPurchases: purchases,
      );
      addTearDown(bloc.close);
      final asked = <String>[];
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => AppBottomSheet.show<String>(
                    context: context,
                    showDragHandle: false,
                    builder: (_) => BlocProvider<ExpenseBloc>.value(
                      value: bloc,
                      child: const QuickAddSheet(),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/app/pay-later/new',
            builder: (context, state) {
              asked.add(state.uri.toString());
              return Scaffold(
                appBar: AppBar(title: const Text('New tab')),
                body: TextButton(
                  onPressed: () {
                    tabs.tabs.add(
                      payLaterTab('t3', name: 'Anand Dairy', currency: 'INR'),
                    );
                    context.pop('t3');
                  },
                  child: const Text('Add tab'),
                ),
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await typeAmount(tester, '250');
      await tapCategory(tester, 'food');
      await tester.tap(find.byKey(const Key('quickPaid_later')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('newTabButton')));
      await tester.tap(find.byKey(const Key('newTabButton')));
      await tester.pumpAndSettle();
      // The tab form, at once, over the sheet: not the full form.
      expect(asked, ['/app/pay-later/new?currency=INR']);
      await tester.tap(find.text('Add tab'));
      await tester.pumpAndSettle();

      expect(find.byType(QuickAddSheet), findsOneWidget);
      expect(find.text('Add ₹250'), findsOneWidget);
      final chip = tester.widget<ChoiceChip>(find.byKey(const Key('tab_t3')));
      expect(chip.selected, isTrue);
      await tapAdd(tester);
      expect(purchases.tabIds.values.single, 't3');
    });

    testWidgets('the only tab in the budget currency is chosen for you', (
      tester,
    ) async {
      // Deli is in USD, so Ravi’s canteen is the only tab that fits.
      await open(tester, tabPurchases: purchases);
      await tester.tap(find.byKey(const Key('quickPaid_later')));
      await tester.pumpAndSettle();
      final chip = tester.widget<ChoiceChip>(find.byKey(const Key('tab_t1')));
      expect(chip.selected, isTrue);

      await typeAmount(tester, '120');
      await tapCategory(tester, 'food');
      await tapAdd(tester);
      expect(purchases.tabIds.values.single, 't1');
    });

    testWidgets('Pay later without a tab says so', (tester) async {
      // Two tabs fit, so neither is chosen for you.
      (getIt<GetTabsUseCase>() as FakeGetTabsUseCase).tabs.add(
        payLaterTab('t4', name: 'Bakery', currency: 'INR'),
      );
      await open(tester, tabPurchases: purchases);
      await tester.tap(find.byKey(const Key('quickPaid_later')));
      await tester.pumpAndSettle();
      await typeAmount(tester, '120');
      await tapCategory(tester, 'food');
      await tapAdd(tester);

      expect(find.text('Choose a tab for this purchase.'), findsOneWidget);
      expect(expenses.store, isEmpty);
    });

    testWidgets('back to Now saves a plain expense', (tester) async {
      await open(tester, tabPurchases: purchases);
      await tester.tap(find.byKey(const Key('quickPaid_later')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quickPaid_now')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tab_t1')), findsNothing);
      await typeAmount(tester, '120');
      await tapCategory(tester, 'food');
      await tapAdd(tester);

      expect(expenses.store, hasLength(1));
      expect(purchases.calls.where((c) => c.startsWith('create')), isEmpty);
    });
  });

  group('leaving with something entered', () {
    testWidgets('an untouched sheet closes at once on Back', (tester) async {
      final results = await open(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(QuickAddSheet), findsNothing);
      expect(find.text('Discard this expense?'), findsNothing);
      expect(results, [null]);
    });

    testWidgets('Close on an untouched sheet closes it', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const Key('quickAddClose')));
      await tester.pumpAndSettle();
      expect(find.byType(QuickAddSheet), findsNothing);
    });

    testWidgets('an untouched sheet still swipes away', (tester) async {
      await open(tester);
      await tester.fling(find.text('New expense'), const Offset(0, 400), 2000);
      await tester.pumpAndSettle();
      expect(find.byType(QuickAddSheet), findsNothing);
    });

    testWidgets('Back with an amount asks, as the form does', (tester) async {
      final results = await open(tester);
      await typeAmount(tester, '25');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard this expense?'), findsOneWidget);
      expect(find.text("What you entered hasn't been saved."), findsOneWidget);

      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(QuickAddSheet), findsOneWidget);
      expect(find.text('Add ₹25'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(QuickAddSheet), findsNothing);
      expect(results, [null]);
      expect(expenses.store, isEmpty);
    });

    testWidgets('a scrim tap with a category asks', (tester) async {
      await open(tester);
      await tapCategory(tester, 'food');

      await tester.tapAt(const Offset(200, 10));
      await tester.pumpAndSettle();
      expect(find.text('Discard this expense?'), findsOneWidget);
      expect(find.byType(QuickAddSheet), findsOneWidget);
    });

    testWidgets('a swipe down with an amount asks', (tester) async {
      await open(tester);
      await typeAmount(tester, '25');

      await tester.fling(find.text('New expense'), const Offset(0, 400), 2000);
      await tester.pumpAndSettle();
      expect(find.text('Discard this expense?'), findsOneWidget);
      expect(find.byType(QuickAddSheet), findsOneWidget);
    });
  });

  group('a budget not running today', () {
    testWidgets('an ended one says so and offers a new budget period', (
      tester,
    ) async {
      budgets.budgets['personal'] = testBudget(
        start: DateTime(2026, 9, 1),
        end: DateTime(2026, 9, 30),
      );
      final results = await open(tester);
      expect(find.text('Your Personal budget ended on 30 Sep'), findsOneWidget);
      // The title and the two actions say it all.
      expect(find.textContaining('Start the next one'), findsNothing);

      await tester.ensureVisible(find.text('Start new budget period'));
      await tester.tap(find.text('Start new budget period'));
      await tester.pumpAndSettle();
      expect(find.byType(QuickAddSheet), findsNothing);
      expect(results, [StartNextPeriod.location('personal')]);
    });

    testWidgets('"Add to a Personal day" picks a day in it, then adds', (
      tester,
    ) async {
      budgets.budgets['personal'] = testBudget(
        start: DateTime(2026, 9, 1),
        end: DateTime(2026, 9, 30),
      );
      await open(tester);
      await typeAmount(tester, '12');
      await tapCategory(tester, 'food');
      await tester.ensureVisible(find.text('Add to a Personal day'));
      await tester.tap(find.text('Add to a Personal day'));
      await tester.pumpAndSettle();

      // The picker stops at the budget's last day.
      expect(find.text('September 2026'), findsOneWidget);
      await tester.tap(find.text('15'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Your Personal budget ended on 30 Sep'), findsNothing);

      await tapAdd(tester);
      expect(expenses.store.values.single.date, DateTime(2026, 9, 15));
    });

    group('one not started yet', () {
      setUp(() {
        budgets.budgets['personal'] = testBudget(
          start: DateTime(2026, 11, 1),
          end: DateTime(2026, 11, 30),
        );
      });

      void tripRuns() => budgets.budgets['trip'] = testBudget(
        id: 'trip',
        name: 'Goa trip',
        start: DateTime(2026, 10, 5),
        end: DateTime(2026, 10, 12),
      );

      testWidgets('offers Home\'s two ways on, and Change', (tester) async {
        tripRuns();
        await open(tester);
        expect(find.text('Personal starts on 1 Nov'), findsOneWidget);
        expect(find.textContaining('from that day'), findsNothing);
        expect(find.text('Start Personal today'), findsOneWidget);
        expect(find.text('Add to Goa trip instead'), findsOneWidget);
        // Another budget runs today: the budget line offers it.
        expect(find.byKey(const Key('quickAddBudgetLine')), findsOneWidget);
      });

      testWidgets('"Add to Goa trip instead" keeps what was typed and saves '
          'there', (tester) async {
        tripRuns();
        await open(tester);
        await typeAmount(tester, '250');
        await tapCategory(tester, 'food');
        await tester.ensureVisible(find.text('Add to Goa trip instead'));
        await tester.tap(find.text('Add to Goa trip instead'));
        await tester.pumpAndSettle();
        expect(rich('To Goa trip'), findsOneWidget);
        expect(find.text('Personal starts on 1 Nov'), findsNothing);

        await tapAdd(tester);
        final saved = expenses.store.values.single;
        expect(saved.budgetId, 'trip');
        expect(saved.amount, 250);
        expect(saved.categoryId, 'food');
      });

      testWidgets('Add stays live and asks where it should go', (tester) async {
        tripRuns();
        await open(tester);
        final add = tester.widget<FilledButton>(
          find.byKey(const Key('quickAddSave')),
        );
        expect(add.onPressed, isNotNull);
        await typeAmount(tester, '250');
        await tapCategory(tester, 'food');
        await tester.tap(find.byKey(const Key('quickAddSave')));
        await tester.pumpAndSettle();

        expect(find.text('Where should ₹250 go?'), findsOneWidget);
        final start = tester.getTopLeft(
          find.byKey(const Key('quickAddWhere_start')),
        );
        final trip = tester.getTopLeft(
          find.byKey(const Key('quickAddWhere_trip')),
        );
        expect(start.dy, lessThan(trip.dy));
        expect(expenses.store, isEmpty);

        await tester.tap(find.byKey(const Key('quickAddWhere_trip')));
        await tester.pumpAndSettle();
        expect(rich('To Goa trip'), findsOneWidget);
        await tapAdd(tester);
        expect(expenses.store.values.single.budgetId, 'trip');
      });

      testWidgets('Add says what is missing before it asks', (tester) async {
        await open(tester);
        await tester.tap(find.byKey(const Key('quickAddSave')));
        await tester.pumpAndSettle();
        expect(find.text('Enter an amount.'), findsOneWidget);
        expect(find.textContaining('Where should'), findsNothing);
      });

      testWidgets('"Start Personal today" starts it, and the sheet saves '
          'to it', (tester) async {
        final store = _UpdatingBudgetRepository(budgets);
        budgets = store;
        await getIt.reset();
        getIt.registerSingleton<ManageBudgetUseCase>(
          ManageBudgetUseCase(
            repository: store,
            reconcileTabs: FakeReconcileTabUseCase(),
          ),
        );
        addTearDown(getIt.reset);
        HomeBudgetActions.clock = () => _now;
        addTearDown(() => HomeBudgetActions.clock = DateTime.now);

        await open(tester, safeToSpend: _NotStartedSafeToSpend());
        await typeAmount(tester, '250');
        await tapCategory(tester, 'food');
        await tester.ensureVisible(find.text('Start Personal today'));
        await tester.tap(find.text('Start Personal today'));
        await tester.pumpAndSettle();

        // Home's sheet: as planned, or from today.
        expect(find.text('Start Personal today?'), findsOneWidget);
        await tester.tap(find.byKey(const Key('startTodayConfirm')));
        await tester.pumpAndSettle();

        expect(budgets.budgets['personal']!.startDate, DateTime(2026, 10, 8));
        expect(find.text('Personal starts on 1 Nov'), findsNothing);
        await tapAdd(tester);
        final saved = expenses.store.values.single;
        expect(saved.budgetId, 'personal');
        expect(saved.amount, 250);
      });

      testWidgets('the notice and its two ways hold at 360 dp with 200% '
          'text', (tester) async {
        tripRuns();
        await open(tester, size: const Size(360, 800), textScale: 2);
        expect(tester.takeException(), isNull);
        final start = find.text('Start Personal today');
        final other = find.text('Add to Goa trip instead');
        await tester.ensureVisible(other);
        await tester.pumpAndSettle();
        expect(tester.getTopRight(start).dx, lessThanOrEqualTo(360));
        expect(tester.getTopRight(other).dx, lessThanOrEqualTo(360));
        expect(
          tester.getSize(find.byKey(const Key('quickAddUseOther'))).height,
          greaterThanOrEqualTo(48),
        );
      });

      testWidgets('the date chip never offers a day after today', (
        tester,
      ) async {
        await open(tester);
        await tester.tap(find.byKey(const Key('quickDate')));
        await tester.pumpAndSettle();
        // The picker opens on today's month, October, not on 1 Nov.
        expect(find.text('October 2026'), findsOneWidget);
        final ninth = find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text('9'),
        );
        await tester.tap(ninth);
        await tester.pump();
        // 9 Oct is after today (8 Oct): it can't be picked.
        expect(find.text('Thu, Oct 8'), findsOneWidget);
      });
    });

    testWidgets('a running budget shows no notice', (tester) async {
      await open(tester);
      expect(find.textContaining('Your Personal budget'), findsNothing);
    });
  });

  testWidgets('checks only when Add is tapped, then says what is missing', (
    tester,
  ) async {
    await open(tester);
    // Nothing is flagged before trying to add.
    expect(find.text('Enter an amount.'), findsNothing);
    expect(find.text('Choose a category.'), findsNothing);

    await tapAdd(tester);
    expect(find.text('Enter an amount.'), findsOneWidget);
    expect(find.text('Choose a category.'), findsOneWidget);
    expect(expenses.store, isEmpty);

    // Fixing a field clears its message without re-checking the rest.
    await typeAmount(tester, '5');
    expect(find.text('Enter an amount.'), findsNothing);
    expect(find.text('Choose a category.'), findsOneWidget);
  });

  testWidgets('offers the most used categories first', (tester) async {
    for (final s in [
      spent('fuel', 2),
      spent('fuel', 3),
      spent('fuel', 4),
      spent('travel', 5),
      spent('travel', 6),
      spent('food', 7),
    ]) {
      expenses.store[s.id] = s;
    }
    await open(tester);

    expect(chipOrder(tester), [
      'fuel',
      'travel',
      'food',
      'grocery',
      'shopping',
      'all',
    ]);
  });

  testWidgets('a category from the full list joins the shortcuts', (
    tester,
  ) async {
    await open(tester);
    // The chips scroll sideways; More comes last.
    await tapCategory(tester, 'all');
    await tester.pumpAndSettle();
    // Every category is listed now: Health is far down, past the fold.
    await tester.scrollUntilVisible(
      find.byKey(const Key('allCategory_health')),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('allCategory_health')));
    await tester.pumpAndSettle();

    final chip = tester.getSemantics(
      find.byKey(const Key('quickCategory_health')),
    );
    expect(chip.getSemanticsData().hasFlag(SemanticsFlag.isSelected), isTrue);
  });

  testWidgets('More lists every category: most used first, then the ones '
      'not used yet, with a find field', (tester) async {
    for (final s in [spent('fuel', 2), spent('fuel', 3), spent('travel', 5)]) {
      expenses.store[s.id] = s;
    }
    await open(tester);
    await tapCategory(tester, 'all');
    await tester.pumpAndSettle();

    expect(find.text('13 categories, most used first'), findsOneWidget);
    final top = tester.getTopLeft(find.byKey(const Key('allCategory_fuel')));
    final next = tester.getTopLeft(find.byKey(const Key('allCategory_travel')));
    final heading = tester.getTopLeft(find.text('Not used yet'));
    final food = tester.getTopLeft(find.byKey(const Key('allCategory_food')));
    expect(top.dy, lessThan(next.dy));
    expect(next.dy, lessThan(heading.dy));
    expect(heading.dy, lessThan(food.dy));

    await tester.enterText(find.byKey(const Key('categoryFind')), 'sal');
    await tester.pump();
    expect(find.byKey(const Key('allCategory_fuel')), findsNothing);
    expect(find.text('Not used yet'), findsNothing);
    await tester.tap(find.byKey(const Key('allCategory_salary_adjustment')));
    await tester.pumpAndSettle();
    final chip = tester.getSemantics(
      find.byKey(const Key('quickCategory_salary_adjustment')),
    );
    expect(chip.getSemanticsData().hasFlag(SemanticsFlag.isSelected), isTrue);
  });

  testWidgets('an expense for an earlier day gets no clock time (T-14)', (
    tester,
  ) async {
    await open(tester);
    await typeAmount(tester, '220');
    await tapCategory(tester, 'food');
    await pickDate(tester, 7);
    await tapAdd(tester);

    final saved = expenses.store.values.single;
    expect(saved.date, DateTime(2026, 10, 7));
    expect(saved.hasTime, isFalse);
    expect(saved.time, DateTime(2026, 10, 7));
  });

  testWidgets('today keeps the clock time', (tester) async {
    await open(tester);
    await typeAmount(tester, '90');
    await tapCategory(tester, 'food');
    await tapAdd(tester);

    final saved = expenses.store.values.single;
    expect(saved.hasTime, isTrue);
    expect(saved.time, DateTime(2026, 10, 8, 14, 30));
  });

  testWidgets('it names the budget it saves to (T-07)', (tester) async {
    await open(tester);
    expect(rich('To Personal'), findsOneWidget);
    // One budget runs: the line only says it.
    expect(find.byKey(const Key('quickAddBudgetLine')), findsNothing);
  });

  testWidgets('with two running budgets, the other can be chosen', (
    tester,
  ) async {
    budgets.budgets['trip'] = testBudget(
      id: 'trip',
      name: 'Goa trip',
      start: DateTime(2026, 10, 5),
      end: DateTime(2026, 10, 12),
    );
    await open(tester);
    final line = find.byKey(const Key('quickAddBudgetLine'));
    await tester.ensureVisible(line);
    await tester.tap(line);
    await tester.pumpAndSettle();
    expect(find.text('Save to which budget?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('quickAddBudget_trip')));
    await tester.pumpAndSettle();
    expect(rich('To Goa trip'), findsOneWidget);

    await typeAmount(tester, '90');
    await tapCategory(tester, 'food');
    await tapAdd(tester);
    expect(expenses.store.values.single.budgetId, 'trip');
  });

  testWidgets('the date picker keeps to the budget period', (tester) async {
    budgets.budgets['personal'] = testBudget(
      start: DateTime(2026, 10, 8),
      end: DateTime(2026, 11, 7),
    );
    await open(tester);
    await typeAmount(tester, '90');
    await tapCategory(tester, 'food');
    // 7 Oct is before the budget starts: it can't be picked.
    await pickDate(tester, 7);
    expect(find.text('Today'), findsOneWidget);
    await tapAdd(tester);

    expect(expenses.store.values.single.date, DateTime(2026, 10, 8));
  });

  testWidgets('without a budget it says so and cannot add', (tester) async {
    budgets.activeId = null;
    await open(tester);

    expect(find.text('Expenses are saved to a budget'), findsOneWidget);
    expect(find.byKey(const Key('setUpOnToday')), findsOneWidget);
    final add = tester.widget<FilledButton>(
      find.byKey(const Key('quickAddSave')),
    );
    expect(add.onPressed, isNull);
  });

  testWidgets('"More details" hands what was entered to the full form', (
    tester,
  ) async {
    final results = await open(tester);
    await typeAmount(tester, '42');
    await tester.enterText(find.byKey(const Key('quickAddNote')), 'Petrol');
    await tapCategory(tester, 'fuel');
    await pickDate(tester, 7);
    await tester.ensureVisible(find.byKey(const Key('quickAddMoreDetails')));
    await tester.tap(find.byKey(const Key('quickAddMoreDetails')));
    await tester.pumpAndSettle();

    expect(find.byType(QuickAddSheet), findsNothing);
    final uri = Uri.parse(results.single!);
    expect(uri.path, '/app/expenses/add');
    expect(uri.queryParameters, {
      'amount': '42',
      'note': 'Petrol',
      'category': 'fuel',
      'date': '2026-10-07',
      'budget': 'personal',
    });
  });

  testWidgets('an OMR budget takes amounts to the fils', (tester) async {
    budgets.budgets['personal'] = testBudget(
      currency: 'OMR',
      start: DateTime(2026, 10, 1),
      end: DateTime(2026, 10, 31),
    );
    await open(tester);
    await typeAmount(tester, '7.1259');
    await tapCategory(tester, 'food');
    await tapAdd(tester);

    expect(expenses.store.values.single.amount, 7.125);
  });

  testWidgets('a currency without minor units has no decimal key', (
    tester,
  ) async {
    budgets.budgets['personal'] = testBudget(
      currency: 'JPY',
      start: DateTime(2026, 10, 1),
      end: DateTime(2026, 10, 31),
    );
    await open(tester);
    expect(find.byKey(const Key('amountPad_decimal')), findsNothing);
    expect(find.byKey(const Key('amountPad_0')), findsOneWidget);
  });

  testWidgets('a failed save keeps the sheet open and says so', (tester) async {
    expenses.failWrites = 'disk full';
    await open(tester);
    await typeAmount(tester, '10');
    await tapCategory(tester, 'food');
    await tapAdd(tester);

    expect(find.byType(QuickAddSheet), findsOneWidget);
    expect(find.text("Couldn't save the expense. Try again."), findsOneWidget);
    expect(find.textContaining('disk full'), findsNothing);
  });

  testWidgets('the pad and Add stay docked while the form scrolls', (
    tester,
  ) async {
    await open(tester, size: const Size(360, 640));
    final save = tester.getRect(find.byKey(const Key('quickAddSave')));
    final pad = tester.getRect(find.byKey(const Key('amountPad_1')));
    // Both on screen, the save under the pad, at the sheet's foot.
    expect(save.bottom, lessThanOrEqualTo(640));
    expect(pad.top, greaterThan(0));
    expect(save.top, greaterThan(pad.bottom));
    expect(save.height, greaterThanOrEqualTo(52));
    expect(pad.height, greaterThanOrEqualTo(48));

    await tester.drag(find.text('New expense'), const Offset(0, -300));
    await tester.pump();
    expect(tester.getRect(find.byKey(const Key('quickAddSave'))), save);
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('fits at ${width.toInt()}dp with 200% text', (tester) async {
      final safe = specDay(over: width == 320);
      await open(
        tester,
        size: Size(width, 700),
        textScale: 2,
        safeToSpend: safe,
      );
      expect(tester.takeException(), isNull);
      await typeAmount(tester, '1234567');
      expect(tester.takeException(), isNull);
      // Now and Pay later stay on one line.
      final now = tester.getRect(find.byKey(const Key('quickPaid_now')));
      final later = tester.getRect(find.byKey(const Key('quickPaid_later')));
      expect(now.center.dy, later.center.dy);
    });
  }

  // UX-082: ₹ showed before the budget's currency was known.
  testWidgets('no currency symbol shows before the budget is known', (
    tester,
  ) async {
    final gated = _GatedBudgetRepository([
      testBudget(
        currency: 'OMR',
        start: DateTime(2026, 10, 1),
        end: DateTime(2026, 10, 31),
      ),
    ]);
    budgets = gated;
    await open(tester, settle: false);
    // Runs before the bloc closes, so a failed check never hangs it.
    addTearDown(() {
      if (!gated.gate.isCompleted) gated.gate.complete();
    });
    await typeAmount(tester, '5');

    expect(find.text(CurrencyFormatter.symbolFor(null)), findsNothing);
    expect(find.text(CurrencyFormatter.symbolFor('OMR')), findsNothing);
    expect(
      find.textContaining(AppMoney.format(5, currency: null)),
      findsNothing,
    );

    gated.gate.complete();
    await tester.pumpAndSettle();
    expect(find.text(CurrencyFormatter.symbolFor('OMR')), findsOneWidget);
  });

  // UX-111: the amount was a live region, spoken again after every key.
  group('with a screen reader on', () {
    final announced = <String>[];

    setUp(announced.clear);

    Future<void> listen(WidgetTester tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (
            message,
          ) async {
            final map = message as Map;
            if (map['type'] == 'announce') {
              announced.add((map['data'] as Map)['message'] as String);
            }
            return null;
          });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<dynamic>(
              SystemChannels.accessibility,
              null,
            ),
      );
    }

    testWidgets('the amount is not a live region', (tester) async {
      final handle = tester.ensureSemantics();
      await listen(tester);
      await open(tester);

      final data = tester
          .getSemantics(find.byKey(const Key('quickAddAmount')))
          .getSemanticsData();
      expect(data.hasFlag(SemanticsFlag.isLiveRegion), isFalse);
      handle.dispose();
    });

    testWidgets('crossing today’s amount is said once, with the amount', (
      tester,
    ) async {
      await listen(tester);
      await open(tester, safeToSpend: specDay());

      await typeAmount(tester, '700');
      await tester.pump(const Duration(seconds: 1));
      expect(announced, [
        'Amount ${AppMoney.spoken(700, currency: 'INR')}. Past today’s '
            'amount. The overspend is shared by the next 21 days.',
      ]);

      // More past it: the amount only.
      await typeAmount(tester, '1');
      await tester.pump(const Duration(seconds: 1));
      expect(
        announced.last,
        'Amount ${AppMoney.spoken(7001, currency: 'INR')}',
      );

      // Back under, said once.
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byKey(const Key('amountPad_backspace')));
        await tester.pump();
      }
      await tester.pump(const Duration(seconds: 1));
      expect(
        announced.last,
        'Amount ${AppMoney.spoken(70, currency: 'INR')}. Back within '
        'today’s amount.',
      );
    });

    testWidgets('it is said once when typing pauses', (tester) async {
      await listen(tester);
      await open(tester);

      await typeAmount(tester, '250');
      expect(announced, isEmpty);
      await tester.pump(const Duration(seconds: 1));

      expect(announced, ['Amount ${AppMoney.spoken(250, currency: 'INR')}']);
    });

    testWidgets('the keys are named', (tester) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      expect(find.bySemanticsLabel('Decimal point'), findsOneWidget);
      expect(find.bySemanticsLabel('Delete digit'), findsOneWidget);
      // The field is named by its label on the border.
      expect(find.bySemanticsLabel('Description (optional)'), findsOneWidget);
      handle.dispose();
    });
  });
}

/// The category chips' ids, left to right.
List<String> chipOrder(WidgetTester tester) {
  final chips =
      find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('quickCategory_'),
            skipOffstage: false,
          )
          .evaluate()
          .map(
            (e) => (
              (e.widget.key! as ValueKey<String>).value.substring(
                'quickCategory_'.length,
              ),
              tester
                  .getTopLeft(find.byWidget(e.widget, skipOffstage: false))
                  .dx,
            ),
          )
          .toList()
        ..sort((a, b) => a.$2.compareTo(b.$2));
  return [for (final c in chips) c.$1];
}
