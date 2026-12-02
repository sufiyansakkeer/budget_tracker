import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:monivo/features/dashboard/domain/entities/budget_daily_limit_entity.dart';
import 'package:monivo/features/dashboard/presentation/widgets/budget_chips.dart';

import 'safe_to_spend_fixtures.dart';

void main() {
  final household = limitFor(
    safeToSpend(
      budgetId: 'h',
      name: 'Household',
      periodSpent: 250,
      todaySpent: 250,
    ),
  );
  final personal = limitFor(
    safeToSpend(budgetId: 'p', name: 'Personal', amount: 11000),
  );

  Widget harness(
    List<BudgetDailyLimitEntity> limits, {
    ValueChanged<String>? onSelect,
    VoidCallback? onOpenActive,
  }) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      body: BudgetChips(
        limits: limits,
        activeBudgetId: 'h',
        onSelect: onSelect ?? (_) {},
        onOpenActive: onOpenActive ?? () {},
      ),
    ),
  );

  // C4 (spec §3.1 item 1): the selected chip is its name (today's amount
  // is the figure right under it); the others show their amount a day.
  testWidgets('one chip per running budget: the others with their amount a '
      'day, in a group named Budgets', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(harness([household, personal]));
    await tester.pumpAndSettle();

    expect(find.text('Household'), findsOneWidget);
    expect(find.text('₹1,000 a day'), findsNothing);
    expect(find.text('Personal'), findsOneWidget);
    expect(find.text('₹500 a day'), findsOneWidget);
    expect(find.bySemanticsLabel('Budgets'), findsOneWidget);
    // The amount a day is still read for the selected one.
    expect(
      tester.getSemantics(find.byKey(const Key('budget_chip_h'))).label,
      contains('a day'),
    );
    handle.dispose();
  });

  testWidgets('the active budget is selected; another switches to it', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final picked = <String>[];
    await tester.pumpWidget(
      harness([household, personal], onSelect: picked.add),
    );
    await tester.pumpAndSettle();

    final active = tester.getSemantics(find.byKey(const Key('budget_chip_h')));
    expect(active.hasFlag(SemanticsFlag.isSelected), isTrue);
    expect(active.label, contains('Household'));
    final other = tester.getSemantics(find.byKey(const Key('budget_chip_p')));
    expect(other.hasFlag(SemanticsFlag.isSelected), isFalse);

    await tester.tap(find.text('Personal'));
    // Only a change of budget is reported as one.
    expect(picked, ['p']);
    handle.dispose();
  });

  testWidgets('the selected chip opens the budget menu', (tester) async {
    var opened = 0;
    final picked = <String>[];
    await tester.pumpWidget(
      harness(
        [household, personal],
        onSelect: picked.add,
        onOpenActive: () => opened++,
      ),
    );
    await tester.tap(find.text('Household'));
    expect(opened, 1);
    expect(picked, isEmpty);
  });

  testWidgets('a single budget is one chip: the screen\'s title (blueprint)', (
    tester,
  ) async {
    await tester.pumpWidget(harness([household]));
    expect(find.byKey(const Key('budget_chip_h')), findsOneWidget);
  });

  testWidgets('pills: the selected one raised with a 2 dp ink border, the '
      'others outlined in track (C4 spec §1.4)', (tester) async {
    await tester.pumpWidget(harness([household, personal]));
    final theme = AppTheme.lightTheme;
    final line = theme.extension<LineTokens>()!;
    Material chip(String id) => tester.widget<Material>(
      find
          .descendant(
            of: find.byKey(Key('budget_chip_$id')),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(chip('h').color, line.raised);
    final selected = chip('h').shape! as StadiumBorder;
    expect(selected.side.color, theme.colorScheme.onSurface);
    expect(selected.side.width, 2);
    expect(chip('p').color, Colors.transparent);
    final other = chip('p').shape! as StadiumBorder;
    expect(other.side.color, line.track);
    expect(other.side.width, 1.5);
    for (final id in ['h', 'p']) {
      expect(
        tester.getSize(find.byKey(Key('budget_chip_$id'))).height,
        greaterThanOrEqualTo(48),
      );
    }
  });
}
