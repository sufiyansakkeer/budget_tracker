import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/widgets/app_amount_pad.dart';
import 'package:monivo/features/loans/domain/entities/loan.dart';

import '../../../goldens/golden_harness.dart';
import '../loans_harness.dart';
import '../loans_ui_harness.dart';

/// The repayment sheet sits on the bottom edge, so anything under the pad
/// that comes, goes or wraps would slide the keys away from a fast next tap.
/// With the app's own fonts: how words wrap is part of it.
void main() {
  setUpAll(loadAppFonts);

  Finder key(String k) => find.byKey(Key(k));
  final pad = find.byType(AppAmountPad);

  Future<void> tap(WidgetTester tester, String k) async {
    await tester.ensureVisible(key(k));
    await tester.pumpAndSettle();
    await tester.tap(key(k));
    await tester.pumpAndSettle();
  }

  /// Types [digits]; the pad must be where it was after each.
  Future<void> typeWatching(WidgetTester tester, String digits) async {
    final at = tester.getRect(pad);
    for (final d in digits.split('')) {
      await tester.tap(find.descendant(of: pad, matching: find.text(d)));
      await tester.pumpAndSettle();
      expect(tester.getRect(pad), at, reason: 'after $d of $digits');
    }
  }

  for (final (size, scale) in const [
    (Size(360, 780), 1.0),
    (Size(320, 640), 1.0),
    (Size(320, 640), 1.6),
    (Size(360, 780), 2.0),
  ]) {
    group('the keys stay put at ${size.width.round()} dp, ${scale}x', () {
      Future<void> openSheet(
        WidgetTester tester,
        String id, {
        Future<void> Function(LoansHarness h) seed = LoansUi.everything,
      }) async {
        await LoansUi.open(
          tester,
          seed: seed,
          location: '/app/loans/$id',
          size: size,
          textScale: scale,
        );
        await tap(tester, 'loanRecordRepayment');
      }

      testWidgets('when it is more than is owed', (tester) async {
        await openSheet(tester, 'rahul');
        await typeWatching(tester, '3500');
        expect(find.textContaining('That’s ₹500 more'), findsOneWidget);
      });

      testWidgets('when more is typed as left than was owed', (tester) async {
        await openSheet(tester, 'rahul');
        await tap(tester, 'repaymentLeft');
        await typeWatching(tester, '3500');
        expect(key('repaymentClearLeft'), findsOneWidget);
      });

      testWidgets('when it leaves the budget short', (tester) async {
        await openSheet(
          tester,
          'big',
          seed: (h) => h.ok(
            h.manage.create(
              h.draft(
                id: 'big',
                direction: LoanDirection.borrowed,
                amount: 90000,
                person: 'Dad',
                date: DateTime(2026, 8, 4),
                budgetId: null,
              ),
            ),
          ),
        );
        await tap(tester, 'repaymentBudget');
        await tap(tester, 'loanBudget_aug');
        await typeWatching(tester, '80000');
        expect(find.textContaining('short'), findsWidgets);
      });

      testWidgets('while the rest is let go', (tester) async {
        await openSheet(tester, 'rahul');
        await typeWatching(tester, '1');
        await tap(tester, 'repaymentRest');
        await typeWatching(tester, '2999');
      });
    });
  }
}
