@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:monivo/features/dashboard/presentation/line/coming_up_pay.dart';

import '../features/dashboard/presentation/line/coming_up_pay_fixtures.dart';
import '../features/dashboard/presentation/line/home_harness.dart';
import '../features/dashboard/presentation/widgets/home_spec_fixtures.dart';
import 'golden_harness.dart';

/// Coming up's sheets on Home: the row's sheet pays (spec §7.1).
void main() {
  setUp(() {
    WidgetsApp.debugAllowBannerOverride = false;
    ComingUpPay.instance = FakeComingUpPay(
      bills: {'electricity': payElectricity, 'phone': payPhone},
      ledgers: {'ravi': raviLedger()},
      // Linking Phone sets its ₹399 aside: 19,100 − 399 over 22 days.
      link: (before: '₹868.18', after: '₹850.04'),
    );
  });
  tearDown(() {
    WidgetsApp.debugAllowBannerOverride = true;
    ComingUpPay.instance = const ComingUpPay();
  });

  for (final (name, row, state)
      in <(String, String, DashboardState Function())>[
        // Set aside: one filled "Mark paid", the effect said once, the links.
        (
          'home_sheet_bill',
          'comingUp_bill_electricity_2026-12-15',
          () => homeState(HomeScenario.home),
        ),
        // Overdue and not linked: Paid on, and the effect on today, before
        // the tap.
        (
          'home_sheet_overdue',
          'comingUp_notLinked_phone_2026-12-05',
          homeWithPhone,
        ),
        // A tab: "Settle up ₹1,240" in one tap.
        (
          'home_sheet_tab',
          'comingUp_tab_ravi',
          () => homeState(HomeScenario.home),
        ),
      ]) {
    testWidgets(name, (tester) async {
      for (final brightness in Brightness.values) {
        for (final scale in [1.0, 2.0]) {
          // The platform's scale, so the sheet's route, above Home, has it
          // too.
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await pumpHome(
            tester,
            state(),
            size: const Size(360, 780),
            brightness: brightness,
          );
          // Mid-screen, clear of the pinned header.
          await Scrollable.ensureVisible(
            tester.element(find.byKey(Key(row))),
            alignment: 0.5,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(Key(row)));
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/$name.${brightness.name}.${scale.toStringAsFixed(0)}x.png',
            ),
          );
          // A fresh Home for the next pass.
          await tester.pumpWidget(const SizedBox());
        }
      }
    }, skip: goldenSkip);
  }
}
