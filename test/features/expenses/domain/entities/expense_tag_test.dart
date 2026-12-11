import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_filter.dart';
import 'package:monivo/features/expenses/domain/entities/expense_tag.dart';
import 'package:monivo/features/expenses/domain/usecases/filter_expenses_usecase.dart';
import 'package:monivo/features/expenses/domain/validators/expense_validator.dart';
import 'package:monivo/features/expenses/presentation/history/activity_copy.dart';
import 'package:monivo/features/reports/domain/entities/report_period.dart';
import 'package:monivo/features/reports/domain/services/analytics_service.dart';
import 'package:monivo/features/reports/domain/services/report_filter_text.dart';

/// Tags saved before the app tidied them may start with "#" or differ only
/// in case. Wherever a tag is shown or matched it reads as one tag: an old
/// "#work" shows "#work", never "##work", and "#Work" and "work" match.
void main() {
  ExpenseEntity expense(String id, List<String> tags) => ExpenseEntity(
    id: id,
    budgetId: 'b1',
    amount: 10,
    categoryId: 'food',
    date: DateTime(2026, 12, 1),
    time: DateTime(2026, 12, 1, 12),
    createdAt: DateTime(2026, 12, 1, 12),
    updatedAt: DateTime(2026, 12, 1, 12),
    tags: tags,
  );

  group('ExpenseTag', () {
    test('drops a leading "#", collapses spaces and trims', () {
      expect(ExpenseTag.shown('#work'), 'work');
      expect(ExpenseTag.shown('  Team   lunch '), 'Team lunch');
      expect(ExpenseTag.label('#work'), '#work');
      expect(ExpenseTag.label('work'), '#work');
    });

    test('compares without "#" and case', () {
      expect(ExpenseTag.same('#Work', 'work'), isTrue);
      expect(ExpenseTag.same('work', 'workout'), isFalse);
    });
  });

  group('ExpenseValidator.validateNewTag', () {
    test('a new tag may be up to 30 characters, not counting "#"', () {
      expect(ExpenseValidator.validateNewTag('a' * 30), isNull);
      expect(ExpenseValidator.validateNewTag('#${'a' * 30}'), isNull);
      expect(
        ExpenseValidator.validateNewTag('a' * 31),
        'Tags can be up to 30 characters',
      );
    });

    test('an older long tag still passes when its expense is saved', () {
      final old = expense('1', ['a' * 40]);
      expect(ExpenseValidator.check(old, now: DateTime(2026, 12, 2)), isNull);
    });
  });

  test('the filter matches an old "#Work" with "work", and the other way', () {
    const useCase = FilterExpensesUseCase();
    final all = [
      expense('old', ['#Work']),
      expense('new', ['work']),
      expense('other', ['home']),
    ];
    for (final tag in ['work', '#work', 'WORK']) {
      expect(
        useCase(
          expenses: all,
          filter: ExpenseHistoryFilter(tags: [tag]),
        ).map((e) => e.id),
        ['old', 'new'],
        reason: tag,
      );
    }
  });

  test('removing a tag from the filter removes it in any spelling', () {
    const filter = ExpenseHistoryFilter(tags: ['#Work', 'home']);
    expect(filter.copyWithoutTag('work').tags, ['home']);
  });

  test('the Activity summary shows one "#"', () {
    expect(
      ActivityCopy.emptySentence(
        filter: const ExpenseHistoryFilter(tags: ['#work']),
        query: '',
        filters: 1,
        total: 21,
      ),
      startsWith('No expense tagged #work. '),
    );
  });

  test('a filtered report names an old "#work" with one "#"', () {
    final data = const AnalyticsService().buildReportData(
      range: ReportRange(
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 31),
        period: ReportPeriod.thisMonth,
      ),
      filteredExpenses: [
        expense('1', ['#work']),
      ],
      categories: const [],
      filter: const ExpenseHistoryFilter(tags: ['#work']),
    );
    expect(ReportFilterText.line(data, (v) => '$v'), 'Filtered: #work');
  });
}
