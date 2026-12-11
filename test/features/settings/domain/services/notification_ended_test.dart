import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/settings/domain/services/notification_service.dart';

import '../../../dashboard/presentation/widgets/safe_to_spend_fixtures.dart';

/// The morning after a period's last day: its ended notice replaces the
/// morning reminder (the spec's period end), with the lines of the budgets
/// still running.
void main() {
  final payday = DateTime(2026, 12, 1);

  /// November on its last day, Mon 30 Nov: ₹28,000 with a ₹2,000 savings
  /// goal, ₹24,760 spent, so ₹3,240 left: the goal kept and ₹1,240 more.
  SafeToSpendEntity november({double spent = 24760, double? savings = 2000}) =>
      safeToSpend(
        budgetId: 'nov',
        name: 'November',
        amount: 28000,
        start: DateTime(2026, 11, 1),
        end: DateTime(2026, 11, 30),
        today: DateTime(2026, 11, 30),
        periodSpent: spent,
        savings: savings,
      );

  final personal = limitFor(
    safeToSpend(
      budgetId: 'personal',
      name: 'Personal',
      amount: 6000,
      start: DateTime(2026, 11, 15),
      end: DateTime(2026, 12, 14),
      today: payday,
      periodSpent: 1954.8,
    ),
  );

  test('the morning after the last day: the ended notice', () {
    final ended = NotificationService.endedBefore(
      payday,
      [limitFor(november())],
      const [],
    );
    expect(ended, hasLength(1));
    expect(
      NotificationService.endedTitle(ended),
      'November ended: savings goal met',
    );
    expect(
      NotificationService.endedBody(ended, const []),
      'December is ready to start. One tap on Today.',
    );
  });

  test('a budget still running keeps its line in the same notification', () {
    final ended = NotificationService.endedBefore(
      payday,
      [limitFor(november()), personal],
      [personal],
    );
    final body = NotificationService.endedBody(ended, [personal]);
    expect(body, startsWith('December is ready to start. One tap on Today.'));
    expect(body, contains('\n\nPersonal: ₹'));
  });

  test('over, and without a savings goal, it says how it ended', () {
    expect(
      NotificationService.endedTitle([limitFor(november(spent: 28640))]),
      'November ended ₹640 over',
    );
    expect(
      NotificationService.endedTitle([
        limitFor(november(savings: null)),
      ]),
      'November ended ₹3,240 under',
    );
  });

  test('not the morning after, or the next period already runs: none', () {
    expect(
      NotificationService.endedBefore(
        DateTime(2026, 11, 30),
        [limitFor(november())],
        const [],
      ),
      isEmpty,
    );
    final december = limitFor(
      safeToSpend(
        budgetId: 'dec',
        name: 'December',
        amount: 28000,
        start: payday,
        end: DateTime(2026, 12, 30),
        today: payday,
      ),
    );
    expect(
      NotificationService.endedBefore(
        payday,
        [limitFor(november())],
        [december],
      ),
      isEmpty,
    );
  });

  test('an unrelated budget starting that morning does not hide another '
      "budget's ended notice; only the ended one whose next period runs "
      'goes', () {
    final trip = limitFor(
      safeToSpend(
        budgetId: 'trip',
        name: 'Goa trip',
        amount: 15000,
        start: payday,
        end: DateTime(2026, 12, 7),
        today: payday,
      ),
    );
    expect(
      NotificationService.endedBefore(
        payday,
        [limitFor(november())],
        [trip],
      ).map((b) => b.budgetId),
      ['nov'],
    );

    // Two ended: November's next period runs, Groceries' doesn't.
    final groceries = limitFor(
      safeToSpend(
        budgetId: 'groceries',
        name: 'Groceries',
        amount: 8000,
        start: DateTime(2026, 11, 1),
        end: DateTime(2026, 11, 30),
        today: DateTime(2026, 11, 30),
      ),
    );
    final december = limitFor(
      safeToSpend(
        budgetId: 'dec',
        name: 'December',
        amount: 28000,
        start: payday,
        end: DateTime(2026, 12, 31),
        today: payday,
      ),
    );
    expect(
      NotificationService.endedBefore(
        payday,
        [limitFor(november()), groceries],
        [december, trip],
      ).map((b) => b.budgetId),
      ['groceries'],
    );
  });
}
