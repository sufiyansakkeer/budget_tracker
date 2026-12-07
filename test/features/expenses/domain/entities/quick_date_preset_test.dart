import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_filter.dart';
import 'package:monivo/features/expenses/domain/entities/quick_date_preset.dart';
import 'package:monivo/core/dates/date_range_format.dart';

void main() {
  // Wednesday 16 September 2026.
  final now = DateTime(2026, 9, 16, 14, 30);

  group('on a Monday, "This week" and "Today" cover the same day', () {
    // Monday 7 December 2026.
    final monday = DateTime(2026, 12, 7, 9);
    final (from, to) = QuickDatePreset.thisWeek.range(now: monday);

    test('the picked preset wins', () {
      final week = const ExpenseHistoryFilter().copyWithDateRange(
        from: from,
        to: to,
        preset: QuickDatePreset.thisWeek,
      );
      final today = const ExpenseHistoryFilter().copyWithDateRange(
        from: from,
        to: to,
        preset: QuickDatePreset.today,
      );
      expect(QuickDatePreset.of(week, now: monday), QuickDatePreset.thisWeek);
      expect(QuickDatePreset.of(today, now: monday), QuickDatePreset.today);
    });

    test('dates without a preset read as the first match', () {
      final plain = const ExpenseHistoryFilter().copyWithDateRange(
        from: from,
        to: to,
      );
      expect(plain.datePreset, isNull);
      expect(QuickDatePreset.of(plain, now: monday), QuickDatePreset.today);
    });

    test('a preset is dropped when the dates change by hand', () {
      final week = const ExpenseHistoryFilter().copyWithDateRange(
        from: from,
        to: to,
        preset: QuickDatePreset.thisWeek,
      );
      expect(week.copyWithDateFrom(DateTime(2026, 12, 1)).datePreset, isNull);
      expect(
        week
            .copyWithDateRange(
              from: null,
              to: null,
              preset: QuickDatePreset.thisWeek,
            )
            .datePreset,
        isNull,
      );
      expect(
        week.copyWithCategory('fuel').datePreset,
        QuickDatePreset.thisWeek,
      );
    });

    test('a stale preset no longer matching its days is ignored', () {
      // Picked "This week" last Wednesday; on Monday those days are last week.
      final wednesday = DateTime(2026, 12, 2);
      final (a, b) = QuickDatePreset.thisWeek.range(now: wednesday);
      final old = const ExpenseHistoryFilter().copyWithDateRange(
        from: a,
        to: b,
        preset: QuickDatePreset.thisWeek,
      );
      expect(QuickDatePreset.of(old, now: monday), isNull);
    });
  });

  group('QuickDatePreset.range', () {
    test('today and yesterday', () {
      expect(QuickDatePreset.today.range(now: now), (
        DateTime(2026, 9, 16),
        DateTime(2026, 9, 16),
      ));
      expect(QuickDatePreset.yesterday.range(now: now), (
        DateTime(2026, 9, 15),
        DateTime(2026, 9, 15),
      ));
    });

    test('weeks start on Monday', () {
      expect(QuickDatePreset.thisWeek.range(now: now), (
        DateTime(2026, 9, 14),
        DateTime(2026, 9, 16),
      ));
      expect(QuickDatePreset.lastWeek.range(now: now), (
        DateTime(2026, 9, 7),
        DateTime(2026, 9, 13),
      ));
    });

    test('months and year', () {
      expect(QuickDatePreset.thisMonth.range(now: now), (
        DateTime(2026, 9, 1),
        DateTime(2026, 9, 30),
      ));
      expect(QuickDatePreset.lastMonth.range(now: now), (
        DateTime(2026, 8, 1),
        DateTime(2026, 8, 31),
      ));
      expect(QuickDatePreset.thisYear.range(now: now), (
        DateTime(2026, 1, 1),
        DateTime(2026, 12, 31),
      ));
    });

    test('last month across a year boundary', () {
      final jan = DateTime(2027, 1, 10);
      expect(QuickDatePreset.lastMonth.range(now: jan), (
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 31),
      ));
    });

    test('of() recognises a matching filter and nothing else', () {
      final f = ExpenseHistoryFilter(
        dateFrom: DateTime(2026, 9, 7),
        dateTo: DateTime(2026, 9, 13),
      );
      expect(QuickDatePreset.of(f, now: now), QuickDatePreset.lastWeek);
      final custom = ExpenseHistoryFilter(
        dateFrom: DateTime(2026, 9, 2),
        dateTo: DateTime(2026, 9, 5),
      );
      expect(QuickDatePreset.of(custom, now: now), isNull);
    });
  });

  group('custom range chip label (AppDates.span)', () {
    test('single day, same year, different years', () {
      expect(
        AppDates.span(DateTime(2026, 3, 12), DateTime(2026, 3, 12), now: now),
        '12 Mar',
      );
      expect(
        AppDates.span(DateTime(2026, 3, 12), DateTime(2026, 3, 15), now: now),
        '12 – 15 Mar',
      );
      expect(
        AppDates.span(DateTime(2025, 12, 30), DateTime(2026, 1, 2), now: now),
        '30 Dec 2025 – 2 Jan 2026',
      );
    });
  });
}
