import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/constants/app_motion.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/dashboard/presentation/widgets/spending_track.dart';

void main() {
  Widget harness(double spent, {List<double>? segments}) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      body: SpendingTrack(spent: spent, target: 1000, segments: segments),
    ),
  );

  /// The value the bar is drawing right now.
  double drawn(WidgetTester tester) {
    final paint = tester.widget<CustomPaint>(
      find.descendant(
        of: find.byType(SpendingTrack),
        matching: find.byType(CustomPaint),
      ),
    );
    return (paint.painter as dynamic).value as double;
  }

  test('one block per expense when they add up to what was spent', () {
    expect(
      const SpendingTrack(
        spent: 570,
        target: 867.62,
        segments: [180, 390],
      ).blocks,
      [180, 390],
    );
    // A mismatch (or none) draws one block, never a wrong split.
    expect(
      const SpendingTrack(spent: 570, target: 867.62, segments: [180]).blocks,
      [570],
    );
    expect(const SpendingTrack(spent: 570, target: 867.62).blocks, [570]);
  });

  testWidgets('a new expense grows the bar from where it was, not from empty '
      '(the ring always replayed from 0)', (tester) async {
    await tester.pumpWidget(harness(250));
    await tester.pumpAndSettle();
    expect(drawn(tester), 250);

    await tester.pumpWidget(harness(650));
    await tester.pump(AppMotion.standard ~/ 2);
    final halfway = drawn(tester);
    expect(halfway, greaterThan(250));
    expect(halfway, lessThan(650));

    await tester.pumpAndSettle();
    expect(drawn(tester), 650);
  });

  testWidgets('says nothing to screen readers: the hero and ledger do', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(harness(250));
    await tester.pumpAndSettle();
    expect(tester.getSemantics(find.byType(SpendingTrack)).label, isEmpty);
    handle.dispose();
  });
}
