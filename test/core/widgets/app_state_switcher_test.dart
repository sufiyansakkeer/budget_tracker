import 'package:monivo/core/widgets/app_state_switcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(String state) => MaterialApp(
  home: AppStateSwitcher(
    child: SizedBox(key: ValueKey(state), child: Text(state)),
  ),
);

/// The opacity the switcher gives the view showing [text].
double _opacityOf(WidgetTester tester, String text) {
  final fade = tester.widget<FadeTransition>(
    find.ancestor(of: find.text(text), matching: find.byType(FadeTransition)),
  );
  return fade.opacity.value;
}

void main() {
  testWidgets('a view replaced before a second frame is swapped at once', (
    tester,
  ) async {
    await tester.pumpWidget(_host('loading'));
    // The data arrives on the very next frame: the loading view was a
    // glimpse, so the content shows at once with nothing fading under it.
    await tester.pumpWidget(_host('loaded'));
    expect(find.text('loading'), findsNothing);
    expect(_opacityOf(tester, 'loaded'), 1);
  });

  testWidgets('a view that was seen cross-fades to the next', (tester) async {
    await tester.pumpWidget(_host('loading'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(_host('loaded'));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('loading'), findsOneWidget);
    expect(_opacityOf(tester, 'loaded'), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(find.text('loading'), findsNothing);
    expect(_opacityOf(tester, 'loaded'), 1);
  });

  testWidgets('reduced motion swaps at once', (tester) async {
    Widget host(String state) => MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: AppStateSwitcher(
          child: SizedBox(key: ValueKey(state), child: Text(state)),
        ),
      ),
    );
    await tester.pumpWidget(host('loading'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(host('loaded'));
    expect(find.text('loading'), findsNothing);
    expect(_opacityOf(tester, 'loaded'), 1);
  });
}
