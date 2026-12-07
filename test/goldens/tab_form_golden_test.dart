@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/pay_later/presentation/tab_form_fakes.dart';
import 'golden_harness.dart';

/// The tab form as the spec draws it, today Wed 9 Dec 2026.
void main() {
  // A new tab: When asked preselected, each rhythm with its date, the
  // dashed stop, Remind me off with its reason, the fold.
  testWidgets('tab form new', (tester) async {
    final cubit = specTabFormCubit();
    addTearDown(cubit.close);
    await expectGoldenMatrix(
      tester,
      'tab_form_new',
      specTabForm(cubit: cubit),
      size: const Size(360, 1200),
    );
  }, skip: goldenSkip);

  // Editing Ravi's canteen: every 15 days "as now", the weekly warning,
  // the branch owing ₹1,240, the locked currency.
  testWidgets('tab form edit', (tester) async {
    final cubit = specTabFormCubit();
    addTearDown(cubit.close);
    await expectGoldenMatrix(
      tester,
      'tab_form_edit',
      specTabForm(tabId: 'ravi', cubit: cubit),
      size: const Size(360, 1300),
    );
  }, skip: goldenSkip);
}
