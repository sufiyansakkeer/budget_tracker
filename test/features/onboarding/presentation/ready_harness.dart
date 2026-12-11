import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/domain/entities/budget_entity.dart';
import 'package:monivo/core/router/app_router.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_snack.dart';
import 'package:monivo/features/budget/domain/usecases/manage_budget_usecase.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:monivo/features/onboarding/presentation/handoff/ready_hand_off.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_event.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_state.dart';
import 'package:monivo/features/onboarding/presentation/widgets/onboarding_chrome.dart';
import 'package:monivo/features/onboarding/presentation/widgets/ready_step_widget.dart';
import 'package:monivo/features/pay_later/presentation/bloc/pay_later_summary_cubit.dart';

import '../../../goldens/golden_harness.dart';
import '../../dashboard/presentation/line/home_harness.dart';
import '../../dashboard/presentation/widgets/home_spec_fixtures.dart';
import '../../dashboard/presentation/widgets/safe_to_spend_fixtures.dart';
import '../../pay_later/presentation/fake_pay_later_summary_cubit.dart';
import 'onboarding_fakes.dart';

/// Ready on its own, under a stand-in for `OnboardingScreen` that keeps its
/// contract: the 56 dp chrome above, Create submits, success goes Home and
/// a failure shows the snack.

/// The spec's "today": Sat 5 Dec 2026.
final DateTime readyToday = DateTime(2026, 12, 5, 10);

/// An [OnboardingBloc] that only holds [state] (events are dropped).
class StaticOnboardingBloc extends Bloc<OnboardingEvent, OnboardingState>
    implements OnboardingBloc {
  StaticOnboardingBloc(super.initialState) {
    on<OnboardingEvent>((_, _) {});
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

/// A real bloc on fakes, fixed on [readyToday], with ₹[amount] (empty for
/// none) over the default 5 Dec – 4 Jan unless [start] / [days] change it.
/// Made inside the test so its work runs in the test's zone.
OnboardingBloc readyBloc({
  String amount = '30000',
  DateTime? start,
  int? days,
  String? name,
  bool byDay = false,
  FakeOnboardingRepository? onboardingRepository,
  FakeBudgetRepository? budgetRepository,
}) {
  final bloc = buildOnboardingBloc(
    clock: () => readyToday,
    onboardingRepository: onboardingRepository,
    budgetRepository: budgetRepository,
  );
  if (byDay) bloc.add(const OnboardingAmountModeChangedEvent(true));
  if (amount.isNotEmpty) bloc.add(OnboardingBudgetInputChangedEvent(amount));
  if (start != null) bloc.add(OnboardingStartDateChangedEvent(start));
  if (days != null) bloc.add(OnboardingPeriodLengthChangedEvent(days));
  if (name != null) bloc.add(OnboardingBudgetNameChangedEvent(name));
  return bloc;
}

/// The parent's layout around Ready: the chrome's 56 dp, then Ready.
class ReadyHost extends StatelessWidget {
  final OnboardingBloc bloc;
  final List<int> edits;

  const ReadyHost({super.key, required this.bloc, this.edits = const []});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<OnboardingBloc>.value(
      value: bloc,
      child: BlocListener<OnboardingBloc, OnboardingState>(
        listenWhen: (a, b) => a.status != b.status,
        listener: (context, state) {
          if (state.status == OnboardingStatus.success) {
            // As the screen does: Home's page once the hand-off has played.
            final router = GoRouter.maybeOf(context);
            ReadyHandOff.settled.then((_) => router?.go(AppRouter.homePath));
          } else if (state.status == OnboardingStatus.failure) {
            AppSnack.show(context, state.errorMessage ?? '');
          }
        },
        child: Scaffold(
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: OnboardingChrome.height,
                  child: OnboardingChrome(
                    step: OnboardingStep.ready,
                    onBack: () {},
                    locked: false,
                  ),
                ),
                Expanded(
                  child: ReadyStepWidget(
                    onEdit: (step, _) => edits.add(step),
                    onCreate: () => bloc.add(const OnboardingSubmittedEvent()),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Home's loaded state for the budget the draft makes.
DashboardLoaded homeFor(OnboardingState draft) {
  final e = draft.safeToSpendPreview(readyToday)!;
  return DashboardLoaded(
    budgetSummary: homeSummary(e),
    recentExpenses: const [],
    insights: const [],
    budgetDailyLimits: [limitFor(e)],
    activeBudgetId: e.budgetId,
  );
}

/// Pumps Ready in [ReadyHost] inside a router whose Home is the real
/// [DashboardScreen], showing [home] (by default the draft's budget once
/// loaded). Real fonts, a [size] phone, [textScale], [reduced] motion.
Future<void> pumpReadyApp(
  WidgetTester tester,
  OnboardingBloc bloc, {
  List<int>? edits,
  Size size = const Size(360, 780),
  double textScale = 1,
  bool reduced = false,
  Brightness brightness = Brightness.light,
}) async {
  ReadyStepWidget.clock = () => readyToday;
  addTearDown(() => ReadyStepWidget.clock = DateTime.now);
  await loadAppFonts();
  await getIt.reset();
  getIt.registerSingleton<ManageBudgetUseCase>(_FakeManageBudget());
  addTearDown(getIt.reset);
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  // Settle the draft's events before Home's state is read from it.
  await tester.pump();
  final dashboard = StaticDashboardBloc(homeFor(bloc.state));
  addTearDown(dashboard.close);
  final payLater = FakePayLaterSummaryCubit();
  addTearDown(payLater.close);
  final router = GoRouter(
    initialLocation: '/ready',
    routes: [
      GoRoute(
        path: '/ready',
        builder: (_, _) => ReadyHost(bloc: bloc, edits: edits ?? []),
      ),
      GoRoute(
        path: AppRouter.homePath,
        builder: (_, _) => MultiBlocProvider(
          providers: [
            BlocProvider<DashboardBloc>.value(value: dashboard),
            BlocProvider<PayLaterSummaryCubit>.value(value: payLater),
          ],
          child: const DashboardScreen(),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      theme: brightness == Brightness.light
          ? AppTheme.lightTheme
          : AppTheme.darkTheme,
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduced,
        ),
        child: child!,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Records what is announced to screen readers.
List<String> recordAnnouncements(WidgetTester tester) {
  final said = <String>[];
  tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
    SystemChannels.accessibility,
    (message) async {
      final m = message as Map<Object?, Object?>;
      if (m['type'] == 'announce') {
        said.add((m['data']! as Map<Object?, Object?>)['message']! as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger
        .setMockDecodedMessageHandler<dynamic>(
          SystemChannels.accessibility,
          null,
        ),
  );
  return said;
}

/// Pumps frames for [ms] in 16 ms steps (timers and animations both run).
Future<void> pumpFor(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 16) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}
