import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/expenses/presentation/quick_add/add_copy.dart';

import '../../../dashboard/presentation/widgets/safe_to_spend_fixtures.dart';

void main() {
  group('AddCopy.overShare', () {
    test('over today with days left: the overspend is shared', () {
      // ₹22,000 over Aug 1–31, ₹1,500 spent on the 10th: over today, and
      // tomorrow is still above 0.
      final after = safeToSpend(periodSpent: 1500, todaySpent: 1500);
      expect(after.overToday, greaterThan(0));
      expect(after.overTodayPerRemainingDay, isNotNull);
      expect(
        AddCopy.overShare(after),
        'The overspend is shared by the next 21 days.',
      );
    });

    test('nothing is shared once tomorrow is at 0 (CALCULATION_RULES '
        '§Tomorrow): the engine leaves the spread out', () {
      // The whole budget and more spent today: tomorrow is 0.
      final after = safeToSpend(periodSpent: 23000, todaySpent: 23000);
      expect(after.overToday, greaterThan(0));
      expect(after.tomorrowIfNoMoreSpending, 0);
      expect(after.overTodayPerRemainingDay, isNull);

      expect(AddCopy.overShare(after), isNull);
      expect(AddCopy.crossed(after), 'Past today’s amount.');
      expect(AddCopy.note(after, after: after), isNot(contains('shared')));
    });

    test('on the period’s last day there is nothing to share', () {
      final after = safeToSpend(
        today: DateTime(2026, 8, 31),
        periodSpent: 23000,
        todaySpent: 2000,
      );
      expect(after.overToday, greaterThan(0));
      expect(AddCopy.overShare(after), isNull);
    });
  });

  group('the undo notices', () {
    const lunch = (title: 'Lunch', amount: 120.0, currency: 'INR');
    const auto = (title: 'Auto to office', amount: 120.0, currency: 'INR');
    const chai = (title: 'Chai', amount: 60.0, currency: 'INR');

    test('deletes: one, two by name, three and more counted', () {
      expect(AddCopy.deletedMany([lunch]), 'Lunch ₹120 deleted');
      expect(
        AddCopy.deletedMany([lunch, auto]),
        'Lunch and Auto to office ₹240 deleted',
      );
      expect(
        AddCopy.deletedMany([lunch, auto, chai]),
        '3 expenses deleted, ₹300',
      );
    });

    test('deletes in two currencies give no total', () {
      const taxi = (title: 'Taxi', amount: 2.5, currency: 'OMR');
      expect(AddCopy.deletedMany([lunch, taxi]), 'Lunch and Taxi deleted');
      expect(AddCopy.deletedMany([lunch, taxi, chai]), '3 expenses deleted');
    });

    test('back after Undo: named, or counted', () {
      expect(AddCopy.back([lunch]), 'Lunch ₹120 is back');
      expect(AddCopy.back([lunch, auto]), '2 expenses are back');
    });

    test('a move: what moved and where; Left today of the budget it left', () {
      final after = safeToSpend(periodSpent: 0, todaySpent: 0);
      final words = AddCopy.moved(
        title: 'Lunch',
        amount: 120,
        currency: 'INR',
        to: 'Personal',
        after: after,
      );
      expect(words.lead, 'Lunch ₹120 moved to Personal. Left today ');
      expect(words.figure, isNotNull);
      expect(
        AddCopy.moved(
          title: 'Lunch',
          amount: 120,
          currency: 'INR',
          to: 'Personal',
        ).lead,
        'Lunch ₹120 moved to Personal',
      );
    });
  });
}
