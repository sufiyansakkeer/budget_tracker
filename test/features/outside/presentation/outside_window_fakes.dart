import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:monivo/core/biometric/biometric_initializer.dart';
import 'package:monivo/core/biometric/lock_auth_result.dart';
import 'package:monivo/core/biometric/unlock_method.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/dashboard/presentation/line/line_copy.dart';
import 'package:monivo/features/outside/domain/outside_request.dart';
import 'package:monivo/features/outside/domain/outside_snapshot.dart';
import 'package:monivo/features/outside/presentation/outside_launch.dart';
import 'package:monivo/features/outside/presentation/outside_window_source.dart';

/// The contract's world (CONTRACT.md): Wed 9 Dec 2026, December ₹30,000,
/// 1–30 Dec, ₹1,000 kept aside and a ₹2,000 savings goal, ₹7,900 spent
/// before today:
///   30,000 − 7,900 − 1,000 − 2,000 = ₹19,100 over 22 days = ₹868.18.
/// [spentToday] is today's expenses (₹300 by default: ₹568.18 left).
abstract final class CardWorld {
  static final DateTime today = DateTime(2026, 12, 9);
  static final _calculator = SafeToSpendCalculator(BudgetCalculationService());

  static SafeToSpendEntity figures(double spentToday) =>
      _calculator.calculate(
        SafeToSpendInput(
          budgetId: 'dec',
          budgetName: 'December',
          currency: 'INR',
          startDate: DateTime(2026, 12, 1),
          endDate: DateTime(2026, 12, 30),
          today: today,
          budgetAmount: 30000,
          periodSpent: 7900 + spentToday,
          todaySpent: spentToday,
          commitments: const [],
          reservedAmount: 1000,
          savingsTarget: 2000,
        ),
      );

  /// Chai and samosa ₹60, Auto to office ₹120, Lunch ₹120.
  static const List<LineExpense> pieces = [
    (id: 'chai', title: 'Chai and samosa', amount: 60),
    (id: 'auto', title: 'Auto to office', amount: 120),
    (id: 'lunch', title: 'Lunch', amount: 120),
  ];

  static OutsideRequest lunch({String? tabId}) => OutsideRequest(
    source: OutsideSource.shortcut,
    key: 'tap-1',
    title: 'Lunch',
    note: 'Lunch',
    amount: 120,
    categoryId: 'food',
    tabId: tabId,
    day: today,
  );

  static OutsideLaunch card(OutsideRequest request, {Rect? origin}) =>
      OutsideLaunch(
        id: 1,
        mode: OutsideWindowMode.card,
        request: request,
        origin: origin ?? const Rect.fromLTWH(40, 600, 280, 48),
      );
}

/// A source with the world's figures; records and undoes in memory.
class FakeWindowSource implements OutsideWindowSource {
  OutsideCardStart startWith;
  double spentToday;
  OutsideStatus recordStatus;
  OutsideStatus undoStatus;
  OutsideTabTotal? tabTotal;

  /// Holds the save open until completed (the "Adding…" frame).
  Completer<void>? holdRecord;

  final List<OutsideRequest> recorded = [];
  final List<OutsideUndo> undone = [];

  FakeWindowSource({
    this.spentToday = 300,
    List<LineExpense> pieces = CardWorld.pieces,
    this.recordStatus = OutsideStatus.saved,
    this.undoStatus = OutsideStatus.undone,
    this.tabTotal,
    bool severalRunning = false,
    OutsideCardStart? start,
  }) : startWith =
           start ??
           OutsideCardStart(
             state: OutsideState.ready,
             today: CardWorld.figures(spentToday),
             pieces: pieces,
             severalRunning: severalRunning,
             budgetName: 'December',
             budgetStart: DateTime(2026, 12, 1),
             budgetEnd: DateTime(2026, 12, 30),
           );

  @override
  Future<OutsideCardStart> start() async => startWith;

  @override
  Future<OutsideOutcome> record(OutsideRequest request) async {
    await holdRecord?.future;
    recorded.add(request);
    if (recordStatus == OutsideStatus.saved) spentToday += request.amount;
    return OutsideOutcome(recordStatus, expenseId: 'saved-${request.key}');
  }

  @override
  Future<OutsideOutcome> undo(OutsideUndo undo) async {
    undone.add(undo);
    if (undoStatus == OutsideStatus.undone) spentToday -= 120;
    return OutsideOutcome(undoStatus, expenseId: undo.expenseId);
  }

  @override
  Future<SafeToSpendEntity?> figures(String budgetId) async =>
      CardWorld.figures(spentToday);

  @override
  Future<OutsideTabTotal?> tab(String tabId) async => tabTotal;
}

/// The window's host, in memory.
class FakeWindowHost implements OutsideWindowHost {
  final StreamController<OutsideLaunch> controller =
      StreamController<OutsideLaunch>();
  int closed = 0;
  int shownCount = 0;
  final List<String> opened = [];

  @override
  Stream<OutsideLaunch> get launches => controller.stream;

  @override
  void start() {}

  @override
  void shown() => shownCount++;

  @override
  void close() => closed++;

  @override
  void openApp(String route) => opened.add(route);
}

/// The lock with a fixed setting; the prompt stays open until [release].
class FakeLock implements BiometricInitializer {
  final bool enabled;
  final Completer<LockAuthResult> _prompt = Completer<LockAuthResult>();

  FakeLock({required this.enabled});

  @override
  Future<bool?> isLockEnabled() async => enabled;

  @override
  Future<UnlockMethod> unlockMethod() async => UnlockMethod.fingerprint;

  @override
  Future<LockAuthResult> authenticateNow() => _prompt.future;

  void release([LockAuthResult result = LockAuthResult.failed]) {
    if (!_prompt.isCompleted) _prompt.complete(result);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
