import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_input.dart';
import 'package:monivo/features/budget/domain/services/budget_calculation_service.dart';
import 'package:monivo/features/budget/domain/services/safe_to_spend_calculator.dart';
import 'package:monivo/features/dashboard/domain/entities/budget_daily_limit_entity.dart';
import 'package:monivo/features/settings/domain/services/notification_service.dart';
import 'package:monivo/l10n/l10n.dart';

import '../../../../helpers/safe_to_spend_fakes.dart';

/// The morning and evening notifications in Arabic and Hindi.
void main() {
  final today = DateTime(2026, 8, 10);
  final calculator = SafeToSpendCalculator(BudgetCalculationService());

  SafeToSpendEntity engine({double amount = 22000, double spentToday = 0}) =>
      calculator.calculate(
        SafeToSpendInput(
          budgetId: 'b1',
          budgetName: 'Food',
          currency: 'INR',
          startDate: DateTime(2026, 8, 1),
          endDate: DateTime(2026, 8, 31),
          today: today,
          budgetAmount: amount,
          periodSpent: spentToday,
          todaySpent: spentToday,
          commitments: const [],
        ),
      );

  BudgetDailyLimitEntity limit(SafeToSpendEntity e, {String? name}) =>
      budgetDailyLimitFor(e, name: name);

  tearDown(() => L10n.current = L10n.english);

  for (final code in ['ar', 'hi']) {
    final strings = lookupAppLocalizations(Locale(code));
    group(code, () {
      setUp(() => L10n.current = strings);

      test('the morning: the amount as the title, the budget as the body', () {
        final limits = [limit(engine())];
        expect(
          NotificationService.morningTitle(limits),
          strings.notifyMorningTitle('₹1,000'),
        );
        expect(
          NotificationService.morningBody(limits),
          strings.outsideSentenceEnd('Food'),
        );
        expect(
          NotificationService.morningBody(
            limits,
            yesterday: [limit(engine(amount: 33000))],
          ),
          strings.notifyMorningDown('Food', '₹1,500'),
        );
        expect(
          NotificationService.morningBody(const []),
          strings.notifyNoBudgetBody,
        );
      });

      test('several budgets: one line each, under the title', () {
        final limits = [
          limit(engine(), name: 'Food'),
          limit(engine(amount: 11000), name: 'Travel'),
        ];
        expect(
          NotificationService.morningBody(limits),
          '${strings.notifyPerBudget}\n\n'
          '${strings.notifyBudgetLine('Food', '₹1,000')}\n'
          '${strings.notifyBudgetLine('Travel', '₹500')}',
        );
        expect(
          NotificationService.morningTitle(limits),
          strings.outsideSafeSpendingTitle,
        );
      });

      test('the evening: the day’s result', () {
        final limits = [limit(engine(spentToday: 400))];
        expect(
          NotificationService.eveningTitle(limits),
          strings.outsideLeftToday('₹600'),
        );
        expect(
          NotificationService.eveningBody(limits),
          startsWith(strings.notifyEveningSpent('Food', '₹400', '₹1,000')),
        );
        expect(
          NotificationService.eveningBody(const []),
          strings.notifyNoBudgetToday,
        );
        expect(
          NotificationService.eveningTitle(const []),
          strings.notifyEveningTitle,
        );
      });

      test('the channel is named in the language', () {
        expect(NotificationService.channelName, strings.notifyChannelName);
        expect(
          NotificationService.channelDescription,
          strings.notifyChannelDescription,
        );
      });
    });
  }

  test('English is unchanged', () {
    final limits = [limit(engine())];
    expect(
      NotificationService.morningTitle(limits),
      'Today you can spend ₹1,000',
    );
    expect(NotificationService.morningBody(limits), 'Food.');
    expect(NotificationService.channelName, 'Budget Reminders');
  });
}
