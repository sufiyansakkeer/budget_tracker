import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/widgets/app_state_switcher.dart';
import 'package:monivo/core/widgets/empty_state.dart';
import 'package:monivo/core/widgets/fade_slide_in.dart';

const _empty = EmptyState(
  key: ValueKey('empty'),
  icon: Icons.inbox_outlined,
  title: 'Nothing here yet',
  message: 'Things you add show here.',
);

void main() {
  testWidgets('an empty state moves in once, as one piece', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: _empty)));
    final entrances = tester.widgetList<FadeSlideIn>(find.byType(FadeSlideIn));
    expect(entrances, hasLength(1));
    expect(entrances.single.animate, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('inside a switcher, the switcher is its only entrance', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AppStateSwitcher(child: _empty)),
      ),
    );
    final entrances = tester.widgetList<FadeSlideIn>(find.byType(FadeSlideIn));
    expect(entrances, hasLength(1));
    expect(entrances.single.animate, isFalse);
  });
}
