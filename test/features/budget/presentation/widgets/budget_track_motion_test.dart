import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/constants/app_motion.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/recorded_note.dart';
import 'package:monivo/core/widgets/money_shape.dart';
import 'package:monivo/features/budget/presentation/widgets/budget_track.dart';
import 'package:monivo/features/budget/presentation/widgets/money_map.dart';
import 'package:monivo/features/plan/presentation/plan_copy.dart';

import '../../../dashboard/presentation/widgets/home_spec_fixtures.dart';
import '../../../dashboard/presentation/widgets/safe_to_spend_fixtures.dart';

/// Plan → Budget's motion (spec §5 demo 4): recording Dinner ₹250 moves
/// the Spent and Free pieces, the ring, the bracket and its words by FLIP
/// (200 ms, ease-out), and the key's figures cross-fade (160 ms).
void main() {
  // Wide enough for the test font's square glyphs to start under the ring.
  Widget track({double spent = 6000, bool reduced = false}) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: 640,
              child: BudgetTrack(
                budget: 30000,
                spent: spent,
                bills: 2200,
                kept: 1000,
                savings: 2000,
                free: 18800 - (spent - 6000),
                billsAvailable: true,
                currency: 'INR',
                left: 24000 - (spent - 6000),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  BudgetTrackPainter painter(WidgetTester tester) =>
      tester
              .widget<CustomPaint>(
                find.descendant(
                  of: find.byType(BudgetTrack),
                  matching: find.byWidgetPredicate(
                    (w) => w is CustomPaint && w.painter is BudgetTrackPainter,
                  ),
                ),
              )
              .painter!
          as BudgetTrackPainter;

  BudgetTrackPiece piece(List<BudgetTrackPiece> p, BudgetPieceKind k) =>
      p.firstWhere((x) => x.kind == k);

  final from = BudgetTrack.layout(
    width: 640,
    budget: 30000,
    spent: 6000,
    bills: 2200,
    kept: 1000,
    savings: 2000,
    free: 18800,
    billsAvailable: true,
  );
  final to = BudgetTrack.layout(
    width: 640,
    budget: 30000,
    spent: 6250,
    bills: 2200,
    kept: 1000,
    savings: 2000,
    free: 18550,
    billsAvailable: true,
  );

  testWidgets('budget_progress: spent and free FLIP over 200 ms', (
    tester,
  ) async {
    await tester.pumpWidget(track());
    await tester.pumpAndSettle();
    final words = find.text('₹24,000 left in this budget', findRichText: true);
    final wordsX0 = tester.getTopLeft(words).dx;

    await tester.pumpWidget(track(spent: 6250));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final e = AppMotion.lineOut.transform(0.5);
    final mid = painter(tester).drawnPieces;
    final s0 = piece(from, BudgetPieceKind.spent).width;
    final s1 = piece(to, BudgetPieceKind.spent).width;
    expect(
      piece(mid, BudgetPieceKind.spent).width,
      closeTo(s0 + (s1 - s0) * e, 0.01),
    );
    final f0 = piece(from, BudgetPieceKind.free);
    final f1 = piece(to, BudgetPieceKind.free);
    expect(
      piece(mid, BudgetPieceKind.free).left,
      closeTo(f0.left + (f1.left - f0.left) * e, 0.01),
    );
    expect(
      painter(tester).drawnReached,
      closeTo(
        piece(from, BudgetPieceKind.spent).right +
            (piece(to, BudgetPieceKind.spent).right -
                    piece(from, BudgetPieceKind.spent).right) *
                e,
        0.01,
      ),
    );
    // The words slide from where they were (translateX).
    final newWords = find.text(
      '₹23,750 left in this budget',
      findRichText: true,
    );
    final wordsMid = tester.getTopLeft(newWords).dx;
    await tester.pump(const Duration(milliseconds: 101));
    final wordsX1 = tester.getTopLeft(newWords).dx;
    expect(wordsX1, greaterThan(wordsX0));
    expect(wordsMid, inExclusiveRange(wordsX0, wordsX1));
    expect(
      piece(painter(tester).drawnPieces, BudgetPieceKind.spent).width,
      closeTo(s1, 1e-9),
    );
  });

  testWidgets('budget_progress: reduced motion jumps in one pump', (
    tester,
  ) async {
    await tester.pumpWidget(track(reduced: true));
    await tester.pumpAndSettle();
    await tester.pumpWidget(track(spent: 6250, reduced: true));
    await tester.pump();
    expect(
      piece(painter(tester).drawnPieces, BudgetPieceKind.spent).width,
      closeTo(piece(to, BudgetPieceKind.spent).width, 1e-9),
    );
  });

  testWidgets("budget_progress: the key's figures cross-fade, said once", (
    tester,
  ) async {
    Widget key(String value) => MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: BudgetKey(
          entries: [
            BudgetKeyEntry(
              shape: MoneyShapeKind.spent,
              label: 'Spent',
              value: value,
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(key('₹6,000'));
    await tester.pumpWidget(key('₹6,250'));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('₹6,000'), findsOneWidget);
    expect(find.text('₹6,250'), findsOneWidget);
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Spent, ₹6,250'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('6,000')), findsNothing);
    handle.dispose();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pump();
    expect(find.text('₹6,000'), findsNothing);
  });

  test('budget_progress: the note says it verbatim (spec §5 demo 4)', () {
    final e = safeToSpend(
      budgetId: 'december',
      name: 'December',
      amount: 30000,
      start: homeStart,
      end: homeEnd,
      today: homeToday,
      periodSpent: 6250,
      todaySpent: 550,
      commitments: [
        bill('electricity', 2200, DateTime(2026, 12, 15), title: 'Electricity'),
      ],
      reserved: 1000,
      savings: 2000,
    );
    expect(
      PlanCopy.recordedNote(title: 'Dinner', amount: 250, e: e),
      'Dinner ₹250 recorded. Spent is now ₹6,250 and Free to spend ₹18,550. '
      'Today’s amount stays ₹868.18.',
    );
  });

  testWidgets('budget_progress: the note slot sits between track and key', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: MoneyMap(
              safeToSpend: homeEntity(HomeScenario.home),
              heading: false,
              note: const SizedBox(key: Key('noteSlot'), height: 40),
            ),
          ),
        ),
      ),
    );
    final slot = tester.getRect(find.byKey(const Key('noteSlot')));
    expect(
      slot.top,
      greaterThan(tester.getRect(find.byType(BudgetTrack)).bottom),
    );
    expect(
      slot.bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(BudgetKey)).top),
    );
  });

  testWidgets('budget_progress: an idle note slot leaves no gap', (
    tester,
  ) async {
    final e = homeEntity(HomeScenario.home);
    Future<double> keyTop(Widget? note) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: MoneyMap(safeToSpend: e, heading: false, note: note),
            ),
          ),
        ),
      );
      return tester.getRect(find.byType(BudgetKey)).top;
    }

    final without = await keyTop(null);
    final idle = await keyTop(
      RecordedNote(
        figure: e.periodSpent,
        budgetId: e.budgetId,
        margin: const EdgeInsets.only(bottom: 12),
        message: (r) => 'note',
        reference: 'A reference note that would take a line or two.',
      ),
    );
    expect(idle, without);
  });
}
