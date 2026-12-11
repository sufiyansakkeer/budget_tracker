import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/feedback/scroll_edge_haptics.dart';

import '../../helpers/haptics_recorder.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    int rows = 60,
    Axis axis = Axis.vertical,
    ScrollController? controller,
  }) => tester.pumpWidget(
    MaterialApp(
      home: ScrollEdgeHaptics(
        child: ListView.builder(
          key: const Key('list'),
          controller: controller,
          scrollDirection: axis,
          itemCount: rows,
          itemBuilder: (_, i) =>
              SizedBox(height: 50, width: 50, child: Text('$i')),
        ),
      ),
    ),
  );

  final list = find.byKey(const Key('list'));

  testWidgets('dragging to the end is felt once', (tester) async {
    final haptics = recordHaptics(tester);
    await pump(tester);
    final g = await tester.startGesture(tester.getCenter(list));
    for (var i = 0; i < 30; i++) {
      await g.moveBy(const Offset(0, -200));
      await tester.pump();
    }
    await g.up();
    await tester.pumpAndSettle();
    expect(haptics, ['edge']);
  });

  testWidgets('a fling that reaches the end is felt once', (tester) async {
    final haptics = recordHaptics(tester);
    await pump(tester);
    await tester.fling(list, const Offset(0, -2000), 8000);
    await tester.pumpAndSettle();
    expect(haptics, ['edge']);
  });

  testWidgets('scrolling that stops short, or pulls at the top, is silent', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    await pump(tester);
    await tester.drag(list, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.drag(list, const Offset(0, 800));
    await tester.pumpAndSettle();
    expect(haptics, isEmpty);
  });

  testWidgets('pulling on a list already at its end is silent', (tester) async {
    final haptics = recordHaptics(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pump(tester, controller: controller);
    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pump();
    await tester.drag(list, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(haptics, isEmpty);
  });

  testWidgets('a list too short to scroll is silent', (tester) async {
    final haptics = recordHaptics(tester);
    await pump(tester, rows: 3);
    await tester.drag(list, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(haptics, isEmpty);
  });

  testWidgets('a scroll the app starts is silent', (tester) async {
    final haptics = recordHaptics(tester);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pump(tester, controller: controller);
    controller.animateTo(
      controller.position.maxScrollExtent,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
    await tester.pumpAndSettle();
    expect(haptics, isEmpty);
  });

  testWidgets('sideways lists are silent', (tester) async {
    final haptics = recordHaptics(tester);
    await pump(tester, axis: Axis.horizontal);
    await tester.fling(list, const Offset(-2000, 0), 8000);
    await tester.pumpAndSettle();
    expect(haptics, isEmpty);
  });
}
