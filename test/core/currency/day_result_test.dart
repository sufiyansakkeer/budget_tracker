import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/currency/day_result.dart';

void main() {
  test('floors the target, then subtracts what was spent (spec §8)', () {
    final tue = DayResult.of(target: 855.2149, spent: 570, currency: 'INR');
    expect(tue.shownTarget, 855.21);
    expect(tue.difference, 285.21);
    expect(tue.over, isFalse);

    final first = DayResult.of(target: 826.669, spent: 920, currency: 'INR');
    expect(first.shownTarget, 826.66);
    expect(first.difference, closeTo(-93.34, 1e-9));
    expect(first.over, isTrue);
  });

  test('at the currency precision: OMR keeps three decimals', () {
    final day = DayResult.of(target: 10.2509, spent: 10, currency: 'OMR');
    expect(day.shownTarget, 10.25);
    expect(day.difference, closeTo(0.25, 1e-9));
  });

  test('exactly on target is not over', () {
    expect(
      DayResult.of(target: 500, spent: 500, currency: 'INR').over,
      isFalse,
    );
  });
}
