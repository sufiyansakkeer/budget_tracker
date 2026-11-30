import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/dashboard/presentation/widgets/ledger.dart';

void main() {
  Widget harness(
    List<LedgerLine> lines, {
    double width = 360,
    double scale = 1,
  }) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: MediaQuery(
      data: MediaQueryData(
        size: Size(width, 800),
        textScaler: TextScaler.linear(scale),
      ),
      child: Scaffold(
        body: Center(
          child: SizedBox(
            width: width - 32,
            child: Ledger(lines: lines),
          ),
        ),
      ),
    ),
  );

  testWidgets('labels start, figures end, one line each', (tester) async {
    await tester.pumpWidget(
      harness(const [
        LedgerLine("Today's Safe Spending", '₹867.62'),
        LedgerLine('Spent today', '₹570', op: '−'),
        LedgerLine('Left today', '₹297.62', op: '=', result: true),
      ]),
    );
    final ledger = tester.getRect(find.byType(Ledger));
    expect(tester.getTopRight(find.text('₹867.62')).dx, ledger.right);
    expect(
      tester.getTopLeft(find.text("Today's Safe Spending")).dx,
      ledger.left,
    );
    // The operators sit before their labels, which share one edge.
    expect(
      tester.getTopLeft(find.text('Spent today')).dx,
      tester.getTopLeft(find.text('Left today')).dx,
    );
  });

  testWidgets('a huge figure at 200% text scales down instead of overflowing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      harness(
        const [LedgerLine("Today's Safe Spending", '₹12,34,56,789.99')],
        width: 320,
        scale: 2,
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('₹12,34,56,789.99'), findsOneWidget);
  });

  testWidgets('reads each line as one phrase, with the operator spoken', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      harness(const [LedgerLine('Spent today', '₹570', op: '−')]),
    );
    expect(find.bySemanticsLabel('minus Spent today, ₹570'), findsOneWidget);
    handle.dispose();
  });
}
