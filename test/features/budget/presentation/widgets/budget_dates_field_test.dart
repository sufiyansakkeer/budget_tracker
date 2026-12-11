import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/presentation/budget_form/budget_form_parts.dart';

/// The budget form's dates: a date error is said to a screen reader, both
/// when it appears and on each date button.
void main() {
  const error = 'End date must be after the start date.';

  Future<void> pump(WidgetTester tester, {String? errorText}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: BudgetDatesField(
            start: DateTime(2026, 12, 18),
            end: DateTime(2026, 12, 18),
            today: DateTime(2026, 12, 9),
            hint: '10 days',
            errorText: errorText,
            onPickStart: () {},
            onPickEnd: () {},
          ),
        ),
      ),
    );
  }

  testWidgets('the error is announced as it appears', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, errorText: error);

    final node = tester.getSemantics(find.text(error));
    expect(
      node.getSemanticsData().hasFlag(SemanticsFlag.isLiveRegion) ||
          _ancestorIsLive(node),
      isTrue,
    );
    handle.dispose();
  });

  testWidgets('each date button says the error with its date', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, errorText: error);

    for (final key in ['budgetStartField', 'budgetEndField']) {
      final label = tester.getSemantics(find.byKey(Key(key))).label;
      expect(label, contains('End date must be after the start date'));
      expect(label, endsWith('Change'));
    }
    handle.dispose();
  });

  testWidgets('without an error the buttons say only their dates', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(
      tester.getSemantics(find.byKey(const Key('budgetStartField'))).label,
      'Starts Fri 18 Dec. Change',
    );
    handle.dispose();
  });
}

bool _ancestorIsLive(SemanticsNode node) {
  for (SemanticsNode? n = node.parent; n != null; n = n.parent) {
    if (n.getSemanticsData().hasFlag(SemanticsFlag.isLiveRegion)) return true;
  }
  return false;
}
