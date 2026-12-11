@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/widgets/loading_skeleton.dart';

import 'golden_harness.dart';

void main() {
  testWidgets('home loading', (tester) async {
    // Home's skeleton as the page holds it: under the status bar, the
    // dock's room below. Reduced motion, so the bones are still.
    await expectGoldenMatrix(
      tester,
      'home_loading',
      const Scaffold(body: SafeArea(bottom: false, child: DashboardSkeleton())),
    );
  }, skip: goldenSkip);
}
