import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/biometric/app_lock_bloc.dart';
import 'package:monivo/core/biometric/biometric_gate_screen.dart';
import 'package:monivo/core/biometric/lock_auth_result.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/presentation/bloc/expense_bloc.dart';
import 'package:monivo/features/expenses/presentation/quick_add/add_copy.dart';
import 'package:monivo/features/expenses/presentation/quick_add/quick_add_sheet.dart';
import 'package:monivo/features/outside/presentation/outside_app.dart';
import 'package:monivo/features/outside/presentation/outside_card.dart';
import 'package:monivo/features/outside/presentation/outside_launch.dart';

import '../../../helpers/haptics_recorder.dart';
import '../../expenses/presentation/expense_test_fakes.dart';
import 'outside_window_fakes.dart';

/// The outside window's stage (IMPLEMENT.md §2.3, §3.3): each opening goes
/// through App lock, then shows the card or Quick add, and the window
/// closes when it is done.
void main() {
  setUp(() => QuickAddSheet.clock = () => DateTime(2026, 12, 9, 13));
  tearDown(() => QuickAddSheet.clock = DateTime.now);

  Future<FakeWindowHost> pumpStage(
    WidgetTester tester, {
    required FakeLock lock,
    FakeWindowSource? source,
    ExpenseBloc Function()? createExpenseBloc,
  }) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final host = FakeWindowHost();
    addTearDown(host.controller.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: OutsideStage(
          host: host,
          source: source ?? FakeWindowSource(),
          createLockBloc: () => AppLockBloc(biometricInitializer: lock),
          createExpenseBloc:
              createExpenseBloc ??
              () => memoryExpenseBloc(
                MemoryExpenseRepository(),
                StubBudgetRepository(),
              ),
        ),
      ),
    );
    return host;
  }

  Future<void> settleIn(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('nothing is drawn before a launch', (tester) async {
    await pumpStage(tester, lock: FakeLock(enabled: false));
    expect(find.byType(OutsideCard), findsNothing);
    expect(find.byKey(const Key('outsideLockGate')), findsNothing);
  });

  testWidgets('lock off: the card opens at once, then the window closes', (
    tester,
  ) async {
    recordHaptics(tester);
    final source = FakeWindowSource();
    final host = await pumpStage(
      tester,
      lock: FakeLock(enabled: false),
      source: source,
    );
    host.controller.add(CardWorld.card(CardWorld.lunch()));
    await settleIn(tester);

    expect(find.byKey(const Key('outsideLockGate')), findsNothing);
    expect(find.byType(OutsideCard), findsOneWidget);
    expect(host.shownCount, 1);
    expect(source.recorded, hasLength(1));

    // The countdown runs out; the window clears itself and closes.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 200));
    expect(host.closed, 1);
    expect(find.byType(OutsideCard), findsNothing);
  });

  testWidgets('locked: nothing opens or records until unlocked', (
    tester,
  ) async {
    final source = FakeWindowSource();
    final lock = FakeLock(enabled: true);
    final host = await pumpStage(tester, lock: lock, source: source);
    host.controller.add(CardWorld.card(CardWorld.lunch()));
    await settleIn(tester);

    expect(find.byKey(const Key('outsideLockGate')), findsOneWidget);
    expect(find.text(BiometricGateScreen.heading), findsOneWidget);
    expect(find.byType(OutsideCard), findsNothing);
    expect(source.recorded, isEmpty);

    // The prompt is dismissed; "Not now" leaves without adding.
    lock.release();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('outsideLockNotNow')));
    await tester.pump();
    expect(host.closed, 1);
    expect(source.recorded, isEmpty);
  });

  testWidgets('locked, then unlocked: the card opens and records', (
    tester,
  ) async {
    recordHaptics(tester);
    final source = FakeWindowSource();
    final lock = FakeLock(enabled: true);
    final host = await pumpStage(tester, lock: lock, source: source);
    host.controller.add(CardWorld.card(CardWorld.lunch()));
    await settleIn(tester);
    expect(source.recorded, isEmpty);

    lock.release(LockAuthResult.success);
    await settleIn(tester);
    expect(find.byType(OutsideCard), findsOneWidget);
    expect(source.recorded, hasLength(1));
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('first install: Quick add says expenses need a budget', (
    tester,
  ) async {
    // The sheet's BlocProvider owns and closes it (awaiting close() in a
    // widget test never resolves).
    ExpenseBloc bloc() => memoryExpenseBloc(
      MemoryExpenseRepository(),
      StubBudgetRepository(),
    );
    final host = await pumpStage(
      tester,
      lock: FakeLock(enabled: false),
      createExpenseBloc: bloc,
    );
    host.controller.add(
      const OutsideLaunch(id: 1, mode: OutsideWindowMode.quickAdd),
    );
    await settleIn(tester);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const Key('outsideQuickAdd')), findsOneWidget);
    expect(find.text(AddCopy.needsBudgetTitle), findsOneWidget);
  });

  testWidgets('Back on Quick add closes the window', (tester) async {
    // The sheet's BlocProvider owns and closes it (awaiting close() in a
    // widget test never resolves).
    ExpenseBloc bloc() => memoryExpenseBloc(
      MemoryExpenseRepository(),
      StubBudgetRepository([
        testBudget(start: DateTime(2026, 12, 1), end: DateTime(2026, 12, 31)),
      ]),
    );
    final host = await pumpStage(
      tester,
      lock: FakeLock(enabled: false),
      createExpenseBloc: bloc,
    );
    host.controller.add(
      const OutsideLaunch(id: 1, mode: OutsideWindowMode.quickAdd),
    );
    await settleIn(tester);
    await tester.pump(const Duration(milliseconds: 300));

    // Back closes the sheet (160 ms), then the window.
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(host.closed, 1);
  });

  testWidgets('Change on the card opens Quick add with the purchase', (
    tester,
  ) async {
    recordHaptics(tester);
    final source = FakeWindowSource();
    // The sheet's BlocProvider owns and closes it (awaiting close() in a
    // widget test never resolves).
    ExpenseBloc bloc() => memoryExpenseBloc(
      MemoryExpenseRepository(),
      StubBudgetRepository([
        testBudget(start: DateTime(2026, 12, 1), end: DateTime(2026, 12, 31)),
      ]),
    );
    final host = await pumpStage(
      tester,
      lock: FakeLock(enabled: false),
      source: source,
      createExpenseBloc: bloc,
    );
    host.controller.add(CardWorld.card(CardWorld.lunch()));
    await settleIn(tester);

    await tester.tap(find.byKey(const Key('outsideCardChange')));
    await settleIn(tester);
    await tester.pump(const Duration(milliseconds: 300));

    expect(source.undone, hasLength(1));
    expect(find.byType(OutsideCard), findsNothing);
    expect(find.byType(QuickAddSheet), findsOneWidget);
    expect(find.text('Lunch'), findsWidgets);
    expect(host.closed, 0);
  });
}
