@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/pages/dashboard_screen.dart';
import 'package:monivo/features/pay_later/presentation/bloc/pay_later_summary_cubit.dart';
import 'package:monivo/l10n/l10n.dart';

import '../features/dashboard/presentation/widgets/home_spec_fixtures.dart';
import '../features/pay_later/presentation/fake_pay_later_summary_cubit.dart';
import 'golden_harness.dart';

/// Holds one state; events are ignored.
class _StaticDashboardBloc extends Bloc<DashboardEvent, DashboardState>
    implements DashboardBloc {
  _StaticDashboardBloc(super.initialState) {
    on<DashboardEvent>((_, _) {});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Home in Arabic (right to left) and Hindi: the spec's December day, as
/// `home` and `home_over` in home_golden_test.dart draw it in English.
void main() {
  tearDown(() => L10n.current = L10n.english);

  for (final (name, scenario) in [
    ('home', HomeScenario.home),
    ('home_over', HomeScenario.over),
  ]) {
    for (final lang in ['ar', 'hi']) {
      testWidgets('$name in $lang', (tester) async {
        await loadAppFonts();
        tester.view.devicePixelRatio = 2.0;
        tester.view.physicalSize = const Size(360, 750) * 2.0;
        addTearDown(tester.view.reset);
        for (final brightness in Brightness.values) {
          final bloc = _StaticDashboardBloc(homeState(scenario));
          addTearDown(bloc.close);
          final payLater = FakePayLaterSummaryCubit(null);
          addTearDown(payLater.close);
          await tester.pumpWidget(
            KeyedSubtree(
              key: ValueKey('$lang-${brightness.name}'),
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: brightness == Brightness.light
                    ? AppTheme.lightTheme
                    : AppTheme.darkTheme,
                locale: Locale(lang),
                localizationsDelegates: L10n.delegates,
                supportedLocales: L10n.supportedLocales,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(disableAnimations: true),
                  child: L10nScope(child: child!),
                ),
                home: MultiBlocProvider(
                  providers: [
                    BlocProvider<DashboardBloc>.value(value: bloc),
                    BlocProvider<PayLaterSummaryCubit>.value(value: payLater),
                  ],
                  child: const DashboardScreen(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('goldens/${name}_$lang.${brightness.name}.png'),
          );
        }
      }, skip: goldenSkip);
    }
  }
}
