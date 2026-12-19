import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/pay_later/domain/entities/tab_ledger.dart';
import 'package:monivo/features/pay_later/domain/usecases/tab_charge_usecase.dart';
import 'package:monivo/features/pay_later/presentation/bloc/tab_form_rhythms.dart';
import 'package:monivo/features/pay_later/presentation/pages/pay_later_overview_screen.dart';
import 'package:monivo/features/pay_later/presentation/pages/tab_detail_screen.dart';
import 'package:monivo/features/pay_later/presentation/tab_charge_copy.dart';
import 'package:monivo/features/plan/presentation/plan_copy.dart';
import 'package:monivo/l10n/l10n.dart';

import '../features/pay_later/presentation/pay_later_fixture.dart';
import '../features/pay_later/presentation/tab_form_fakes.dart';
import '../goldens/golden_harness.dart';

/// Offers "Check the total" without adding anything.
class _Charges implements TabChargeUseCase {
  @override
  Future<TabChargeTarget?> targetFor(TabLedger ledger) async =>
      const TabChargeTarget(budgetId: 'b1', categoryId: 'food');

  @override
  Future<({SafeToSpendEntity before, SafeToSpendEntity after})?> preview(
    TabChargeTarget target, {
    required double amount,
    required DateTime date,
  }) async => null;

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// The Pay later pages: the overview with the spec's three tabs, Ravi's
/// canteen (its sheets too), and the tab form, new and editing.
enum _Page { overview, detail, newTab, editTab }

void main() {
  // The app's own fonts (Bricolage, then the Noto Arabic and Devanagari
  // fallbacks), so text is measured as on a phone and an overflow shows.
  setUpAll(loadAppFonts);
  setUp(() => L10n.current = L10n.english);
  tearDown(() => L10n.current = L10n.english);

  Future<Widget> page(_Page page) async {
    switch (page) {
      case _Page.overview:
        return BlocProvider(
          create: (_) => fixturePayLaterBloc(),
          child: const PayLaterOverviewScreen(),
        );
      case _Page.detail:
        final bloc = await fixtureTabDetailBloc(charges: _Charges());
        addTearDown(bloc.close);
        return BlocProvider.value(
          value: bloc,
          child: const TabDetailScreen(tabId: 'ravi'),
        );
      case _Page.newTab:
      case _Page.editTab:
        final cubit = specTabFormCubit();
        addTearDown(cubit.close);
        return specTabForm(
          tabId: page == _Page.editTab ? 'ravi' : null,
          cubit: cubit,
        );
    }
  }

  /// Pay later as the app builds it: the language's delegates, the locale,
  /// and [L10nScope] under MaterialApp.
  Widget app(Locale locale, Widget home, {double textScale = 1}) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    locale: locale,
    localizationsDelegates: L10n.delegates,
    supportedLocales: L10n.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
        disableAnimations: true,
      ),
      child: L10nScope(child: child!),
    ),
    home: home,
  );

  Future<void> pump(
    WidgetTester tester,
    Locale locale,
    _Page which, {
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 2.0;
    // Tall enough that the whole page is built at 2× text too.
    tester.view.physicalSize = const Size(360, 3600) * 2.0;
    addTearDown(tester.view.reset);
    final home = await page(which);
    await tester.pumpWidget(app(locale, home, textScale: textScale));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  TextDirection directionOf(WidgetTester tester) =>
      Directionality.of(tester.element(find.byType(Scaffold).first));

  for (final (lang, direction) in [
    ('ar', TextDirection.rtl),
    ('hi', TextDirection.ltr),
  ]) {
    group(lang, () {
      final t = lookupAppLocalizations(Locale(lang));

      for (final which in _Page.values) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('${which.name} at ${scale}x, with no overflow', (
            tester,
          ) async {
            await pump(tester, Locale(lang), which, textScale: scale);
            // An overflow is reported as an exception; none may be left.
            expect(tester.takeException(), isNull);
            expect(directionOf(tester), direction);
            expect(L10n.current.localeName, lang);
            switch (which) {
              case _Page.overview:
                expect(find.text(t.planTabPayLater), findsWidgets);
                expect(find.text('Pay later'), findsNothing);
              case _Page.detail:
                expect(find.byKey(const Key('tabAlreadyCounted')), findsOne);
                expect(find.text(PlanCopy.alreadyCountedWhenBought), findsOne);
                expect(find.text('Record a part payment'), findsNothing);
              case _Page.newTab:
              case _Page.editTab:
                expect(find.text('Tab name'), findsNothing);
                expect(find.text(t.payLaterTabName), findsWidgets);
                expect(
                  find.text(
                    which == _Page.newTab ? t.planNewTab : t.payLaterEditTab,
                  ),
                  findsWidgets,
                );
            }
          });
        }
      }

      for (final scale in [1.0, 2.0]) {
        testWidgets('the payment sheet at ${scale}x, with no overflow', (
          tester,
        ) async {
          await pump(tester, Locale(lang), _Page.detail, textScale: scale);
          await tapVisible(
            tester,
            find.byKey(const Key('tabRecordPaymentButton')),
          );
          expect(tester.takeException(), isNull);
          expect(find.byKey(const Key('paymentAmountField')), findsOneWidget);
        });

        testWidgets('"Check the total" at ${scale}x, with no overflow', (
          tester,
        ) async {
          await pump(tester, Locale(lang), _Page.detail, textScale: scale);
          await tapVisible(tester, find.byKey(const Key('tabCheckTotalLink')));
          expect(tester.takeException(), isNull);
          expect(find.text(TabChargeCopy.title), findsOneWidget);
          expect(find.text('Check the total'), findsNothing);
        });
      }
    });
  }

  testWidgets('Arabic: the tab line and its stops sit at the right', (
    tester,
  ) async {
    await pump(tester, const Locale('ar'), _Page.detail);
    // The branch runs down the start side: the right-hand side.
    final branch = tester.getRect(find.byKey(const Key('tabBranch')));
    final label = tester.getRect(find.byKey(const Key('tabAlreadyCounted')));
    expect(label.right, greaterThan(300));
    expect(branch.right, greaterThan(300));
    // The payment's minus stays before the amount: "−₹600", not "₹600−".
    expect(
      tester.widget<Text>(find.text('−₹600')).textDirection,
      TextDirection.ltr,
    );
  });

  test('the English copy is byte-identical to what the pages printed', () {
    L10n.current = L10n.english;
    expect(TabChargeCopy.title, 'Check the total');
    expect(
      PlanCopy.alreadyCountedWhenBought,
      L10n.english.planAlreadyCountedWhenBought,
    );
    expect(TabFormRhythms.ordinal(1), '1st');
    expect(TabFormRhythms.ordinal(22), '22nd');
  });
}
