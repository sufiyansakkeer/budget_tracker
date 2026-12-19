import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:monivo/features/pay_later/presentation/bloc/pay_later_summary_cubit.dart';

import '../../../../goldens/golden_harness.dart';
import '../../../pay_later/presentation/fake_pay_later_summary_cubit.dart';

/// A DashboardBloc that only holds a given state; events are recorded.
class StaticDashboardBloc extends Bloc<DashboardEvent, DashboardState>
    implements DashboardBloc {
  final List<DashboardEvent> received = [];

  StaticDashboardBloc(super.initialState) {
    on<DashboardEvent>((event, _) => received.add(event));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeManageBudget implements ManageBudgetUseCase {
  @override
  Future<BudgetEntity?> getActive() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Pumps Home with [state] on a [size] phone, real fonts loaded (so labels
/// measure as on a device), at [textScale].
Future<StaticDashboardBloc> pumpHome(
  WidgetTester tester,
  DashboardState state, {
  Size size = const Size(360, 1400),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  bool settle = true,
  TextDirection textDirection = TextDirection.ltr,
}) async {
  await loadAppFonts();
  await getIt.reset();
  getIt.registerSingleton<ManageBudgetUseCase>(_FakeManageBudget());
  addTearDown(getIt.reset);
  final bloc = StaticDashboardBloc(state);
  addTearDown(bloc.close);
  final payLater = FakePayLaterSummaryCubit();
  addTearDown(payLater.close);
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: brightness == Brightness.light
          ? AppTheme.lightTheme
          : AppTheme.darkTheme,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: Directionality(
            textDirection: textDirection,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<DashboardBloc>.value(value: bloc),
                BlocProvider<PayLaterSummaryCubit>.value(value: payLater),
              ],
              child: const DashboardScreen(),
            ),
          ),
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return bloc;
}

/// Every semantics label and value on screen, in traversal order.
List<String> semanticsInOrder(WidgetTester tester) {
  final root = tester
      .binding
      .renderViews
      .first
      .owner!
      .semanticsOwner!
      .rootSemanticsNode!;
  final out = <String>[];
  void visit(SemanticsNode n) {
    final text = [n.label, n.value].where((s) => s.isNotEmpty).join(' ');
    if (text.isNotEmpty) out.add(text);
    for (final c in n.debugListChildrenInOrder(
      DebugSemanticsDumpOrder.traversalOrder,
    )) {
      visit(c);
    }
  }

  visit(root);
  return out;
}

/// Every `lineStop_*` button on screen.
Finder lineStops() => find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('lineStop_'),
);

/// The focused element sits inside [finder].
bool focusInside(WidgetTester tester, Finder finder) {
  final focused = FocusManager.instance.primaryFocus?.context;
  if (focused == null) return false;
  final target = tester.element(finder);
  var inside = identical(focused, target);
  if (!inside) {
    (focused as Element).visitAncestorElements((e) {
      if (identical(e, target)) {
        inside = true;
        return false;
      }
      return true;
    });
  }
  return inside;
}
