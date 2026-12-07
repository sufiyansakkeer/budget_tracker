import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_state.dart';

/// The named ends' arithmetic (the spec, T-04), in the spec's world: today
/// and the start Wed 9 Dec 2026.
void main() {
  final start = DateTime(2026, 12, 9);
  const min = OnboardingState.shortestDays;

  int days(DateTime end) => end.difference(start).inDays + 1;

  test('end of the month: Thu 31 Dec, 23 days; from the 31st, the next '
      'month\'s end', () {
    expect(OnboardingEnds.monthEnd(start, min), DateTime(2026, 12, 31));
    expect(days(OnboardingEnds.monthEnd(start, min)), 23);
    expect(
      OnboardingEnds.monthEnd(DateTime(2026, 12, 31), min),
      DateTime(2027, 1, 31),
    );
  });

  test('three months: Mon 8 Mar 2027, 90 days; a short month uses its last '
      'day', () {
    expect(OnboardingEnds.threeMonths(start), DateTime(2027, 3, 8));
    expect(days(OnboardingEnds.threeMonths(start)), 90);
    expect(
      OnboardingEnds.threeMonths(DateTime(2026, 11, 30)),
      DateTime(2027, 2, 27),
    );
  });

  test('paid on the 7th: payday Thu 7 Jan, ends Wed 6 Jan, 29 days', () {
    final p = OnboardingEnds.paydayPlan(
      const OnboardingPayday.on(7),
      start,
      min,
    );
    expect(p.payday, DateTime(2027, 1, 7));
    expect(p.end, DateTime(2027, 1, 6));
    expect(p.days, 29);
    expect(p.skipped, isNull);
  });

  test('paid on the 10th: tomorrow is too soon, so it runs to Sun 10 Jan: '
      'ends Sat 9 Jan, 32 days', () {
    final p = OnboardingEnds.paydayPlan(
      const OnboardingPayday.on(10),
      start,
      min,
    );
    expect(p.skipped, DateTime(2026, 12, 10));
    expect(p.end, DateTime(2027, 1, 9));
    expect(p.days, 32);
  });

  test('the last working day: Thu 31 Dec, ends Wed 30 Dec, 22 days; a '
      'weekend month end falls back to Friday', () {
    final p = OnboardingEnds.paydayPlan(
      const OnboardingPayday.lastWorkingDay(),
      start,
      min,
    );
    expect(p.payday, DateTime(2026, 12, 31));
    expect(p.days, 22);
    // 31 Jan 2027 is a Sunday.
    expect(
      const OnboardingPayday.lastWorkingDay().inMonth(2027, 1),
      DateTime(2027, 1, 29),
    );
  });

  test('the 31st in a short month is its last day', () {
    expect(const OnboardingPayday.on(31).inMonth(2027, 2), DateTime(2027, 2, 28));
  });

  test('rules: "Paid on the 1st, 2nd, 3rd, 11th, 22nd"', () {
    expect(const OnboardingPayday.on(1).rule, 'Paid on the 1st');
    expect(OnboardingPayday.ordinal(2), '2nd');
    expect(OnboardingPayday.ordinal(3), '3rd');
    expect(OnboardingPayday.ordinal(11), '11th');
    expect(OnboardingPayday.ordinal(13), '13th');
    expect(OnboardingPayday.ordinal(22), '22nd');
    expect(
      const OnboardingPayday.lastWorkingDay().rule,
      'Paid on the last working day',
    );
  });

  test('an end outside the limits is not offered', () {
    // A start a month ago: a month from it ended yesterday.
    expect(
      OnboardingEnds.endFor(
        OnboardingEnd.month,
        DateTime(2026, 11, 8),
        start,
      ),
      isNull,
    );
    expect(OnboardingEnds.endFor(OnboardingEnd.payday, start, start), isNull);
  });
}
