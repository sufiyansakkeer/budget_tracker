import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/usecases/rank_descriptions_by_use_usecase.dart';

void main() {
  const rank = RankDescriptionsByUseUseCase();
  ExpenseCategory category(String id, {bool archived = false}) =>
      ExpenseCategory(
        id: id,
        name: id,
        icon: 'category',
        colorHex: '#888888',
        isArchived: archived,
      );
  final catalogue = [
    category('food'),
    category('travel'),
    category('old', archived: true),
  ];

  var seq = 0;
  ExpenseEntity spent(String? note, String categoryId, {String? billId}) {
    final at = DateTime(2026, 12, 1, 12, seq++);
    return ExpenseEntity(
      id: 'e$seq',
      budgetId: 'b',
      amount: 10,
      categoryId: categoryId,
      note: note,
      date: DateTime(2026, 12, 1),
      time: at,
      createdAt: at,
      updatedAt: at,
      billId: billId,
    );
  }

  List<String> texts(List<PastDescription> list) => [
    for (final p in list) p.text,
  ];

  group('rank', () {
    test('most used first; a tie goes to the most recent', () {
      final result = rank(
        categories: catalogue,
        expenses: [
          spent('Auto', 'travel'),
          spent('Lunch', 'food'),
          spent('Coffee', 'food'),
          spent('Lunch', 'food'),
        ],
      );
      expect(texts(result), ['Lunch', 'Coffee', 'Auto']);
    });

    test('one entry per description, case and spaces aside, with the '
        'latest wording and category', () {
      final result = rank(
        categories: catalogue,
        expenses: [spent('lunch ', 'travel'), spent(' Lunch', 'food')],
      );
      expect(result, [const PastDescription('Lunch', 'food')]);
    });

    test('leaves out bill payments, empty, long and multi-line notes', () {
      final result = rank(
        categories: catalogue,
        expenses: [
          spent('Rent', 'travel', billId: 'bill'),
          spent(null, 'food'),
          spent('   ', 'food'),
          spent('x' * 41, 'food'),
          spent('Two\nlines', 'food'),
          spent('Kept', 'food'),
        ],
      );
      expect(texts(result), ['Kept']);
    });

    test('leaves out one whose latest category is archived or unknown', () {
      final result = rank(
        categories: catalogue,
        expenses: [
          spent('Gone', 'old'),
          spent('Lost', 'nowhere'),
          spent('Here', 'food'),
        ],
      );
      expect(texts(result), ['Here']);
    });
  });

  group('matches', () {
    const past = [
      PastDescription('Dinner', 'food'),
      PastDescription('Cab to office', 'travel'),
      PastDescription('Dining out with Sam', 'food'),
      PastDescription('Taxi cab', 'travel'),
    ];

    test('empty words offer the first ones', () {
      expect(texts(RankDescriptionsByUseUseCase.matches(past, '', limit: 2)), [
        'Dinner',
        'Cab to office',
      ]);
    });

    test('one letter matches starts only, not later words', () {
      expect(texts(RankDescriptionsByUseUseCase.matches(past, 't')), [
        'Taxi cab',
      ]);
    });

    test('two letters also match a later word', () {
      expect(texts(RankDescriptionsByUseUseCase.matches(past, 'ca')), [
        'Cab to office',
        'Taxi cab',
      ]);
      expect(RankDescriptionsByUseUseCase.matchAt('Taxi cab', 'ca'), 5);
    });

    test('leaves out the one already typed', () {
      expect(texts(RankDescriptionsByUseUseCase.matches(past, 'dinner')), []);
      expect(RankDescriptionsByUseUseCase.exact(past, ' dinner '), past.first);
    });
  });
}
