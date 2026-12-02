import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/dashboard/presentation/line/home_harness.dart';
import '../features/dashboard/presentation/widgets/c4_spec_fixtures.dart';

/// C4 Home in every spec state, light and dark: tap targets (48 dp), every
/// tap target labelled, and text contrast (spec §6).
void main() {
  for (final brightness in Brightness.values) {
    for (final scenario in C4Scenario.values) {
      testWidgets('C4 Home ${scenario.name} (${brightness.name}) meets the '
          'tap target, label and contrast guidelines', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpHome(
          tester,
          c4State(scenario),
          size: const Size(360, 1200),
          brightness: brightness,
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  }
}
