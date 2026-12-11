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
}
