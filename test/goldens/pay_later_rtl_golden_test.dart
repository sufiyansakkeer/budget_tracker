@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/pay_later/presentation/pages/pay_later_overview_screen.dart';
import 'package:monivo/features/pay_later/presentation/pages/tab_detail_screen.dart';
import 'package:monivo/l10n/l10n.dart';

import '../features/pay_later/presentation/pay_later_fixture.dart';
import 'golden_harness.dart';

/// Pay later in Arabic (right to left) on Wed 9 Dec 2026, as the English
/// `plan_pay_later` and `tab_detail` goldens draw it. Each tab's line and
/// its stops run down the right-hand side, the amounts keep their digits
/// left to right, and the figures sit at the left.
void main() {
  tearDown(() => L10n.current = L10n.english);

  Future<void> expectArabic(
    WidgetTester tester,
    String name,
    Future<Widget> Function() page,
  ) async {
    await loadAppFonts();
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(360, 1500) * 2.0;
    addTearDown(tester.view.reset);
    for (final brightness in Brightness.values) {
      // Clear the last tree first: its L10nScope resets L10n.current to
      // English when disposed, which would land after the new one set
      // Arabic.
      await tester.pumpWidget(const SizedBox.shrink());
      final home = await page();
      await tester.pumpWidget(
        KeyedSubtree(
          key: ValueKey('$name-${brightness.name}'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: brightness == Brightness.light
                ? AppTheme.lightTheme
                : AppTheme.darkTheme,
            locale: const Locale('ar'),
            localizationsDelegates: L10n.delegates,
            supportedLocales: L10n.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: L10nScope(child: child!),
            ),
            home: home,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/${name}_ar.${brightness.name}.png'),
      );
    }
  }

  testWidgets('pay later in ar', (tester) async {
    await expectArabic(
      tester,
      'pay_later',
      () async => BlocProvider(
        create: (_) => fixturePayLaterBloc(),
        child: const PayLaterOverviewScreen(),
      ),
    );
  }, skip: goldenSkip);

  testWidgets('tab detail in ar', (tester) async {
    await expectArabic(tester, 'tab_detail', () async {
      final bloc = await fixtureTabDetailBloc();
      addTearDown(bloc.close);
      return BlocProvider.value(
        value: bloc,
        child: const TabDetailScreen(tabId: 'ravi'),
      );
    });
  }, skip: goldenSkip);
}
