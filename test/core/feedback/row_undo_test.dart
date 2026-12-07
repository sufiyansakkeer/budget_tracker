import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/feedback/row_undo.dart';
import 'package:monivo/core/widgets/app_snack.dart';

/// While an Undo notice is up, the row it can undo offers "Undo" to screen
/// readers; with a screen reader on, the notice waits to be dismissed.
void main() {
  setUp(RowUndo.reset);

  late int undos;
  late ScaffoldMessengerState messenger;

  Widget app() => MaterialApp(
    home: Scaffold(
      body: Column(
        children: [
          for (final id in ['a', 'b'])
            RowUndoSemantics(
              rowId: id,
              builder: (context, actions) => Semantics(
                key: Key('row_$id'),
                container: true,
                label: 'row $id',
                customSemanticsActions: actions,
                child: const SizedBox(height: 48, width: 200),
              ),
            ),
        ],
      ),
    ),
  );

  Future<void> offerOn(WidgetTester tester, String id) async {
    messenger = tester.state<ScaffoldMessengerState>(
      find.byType(ScaffoldMessenger),
    );
    final notice = AppSnack.presentUndo(
      messenger,
      message: const TextSpan(text: 'Dinner ₹250 added.'),
      onUndo: () => undos++,
    );
    RowUndo.offer(
      rowId: id,
      notice: notice,
      messenger: messenger,
      undo: () => undos++,
    );
    await tester.pump();
  }

  bool hasUndo(WidgetTester tester, String id) => tester
      .getSemantics(find.byKey(Key('row_$id')))
      .getSemanticsData()
      .customSemanticsActionIds!
      .contains(CustomSemanticsAction.getIdentifier(RowUndo.action));

  testWidgets('only the row the notice can undo offers Undo', (tester) async {
    undos = 0;
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(app());
    expect(hasUndo(tester, 'a'), isFalse);

    await offerOn(tester, 'a');

    expect(hasUndo(tester, 'a'), isTrue);
    expect(hasUndo(tester, 'b'), isFalse);
    handle.dispose();
  });

  testWidgets('the row action undoes, closes the notice and ends the offer', (
    tester,
  ) async {
    undos = 0;
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(app());
    await offerOn(tester, 'a');

    tester.semantics.customAction(
      find.semantics.byLabel('row a'),
      RowUndo.action,
    );
    await tester.pumpAndSettle();

    expect(undos, 1);
    expect(find.byType(SnackBar), findsNothing);
    expect(RowUndo.current.value, isNull);
    expect(hasUndo(tester, 'a'), isFalse);
    handle.dispose();
  });

  testWidgets('the offer ends with its notice', (tester) async {
    undos = 0;
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(app());
    await offerOn(tester, 'a');

    // The countdown runs out.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(RowUndo.current.value, isNull);
    expect(undos, 0);
    handle.dispose();
  });

  testWidgets('with a screen reader on, Undo stays until dismissed', (
    tester,
  ) async {
    undos = 0;
    final handle = tester.ensureSemantics();
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(accessibleNavigation: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(app());
    await offerOn(tester, 'b');

    await tester.pump(const Duration(minutes: 1));

    expect(find.byType(SnackBar), findsOneWidget);
    expect(hasUndo(tester, 'b'), isTrue);

    messenger.hideCurrentSnackBar();
    await tester.pumpAndSettle();
    expect(hasUndo(tester, 'b'), isFalse);
    handle.dispose();
  });
}
