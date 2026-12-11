import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/usecases/search_expenses_usecase.dart';
import 'package:monivo/features/expenses/presentation/history/activity_copy.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_history_item.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_search_bar.dart';

/// Activity's search takes words the way the app shows them: "#work"
/// searches tags, a number searches whole amounts, and the count line says
/// which of the two matched.
void main() {
  final day = DateTime(2026, 12, 9, 13, 10);
  ExpenseEntity e(
    String id, {
    double amount = 100,
    String? note,
    String categoryId = 'food',
    List<String> tags = const [],
  }) => ExpenseEntity(
    id: id,
    budgetId: 'december',
    amount: amount,
    categoryId: categoryId,
    note: note,
    date: day,
    time: day,
    tags: tags,
    createdAt: day,
    updatedAt: day,
  );

  const search = SearchExpensesUseCase();
  List<String> ids(List<ExpenseEntity> all, String query) => [
    for (final x in search(
      expenses: all,
      categories: defaultCategories,
      query: query,
    ))
      x.id,
  ];

  group('a "#" search', () {
    final all = [
      e('lunch', note: 'Lunch', tags: ['work']),
      e('auto', note: 'Auto', tags: ['#Work']),
      e('cab', note: 'Cab', tags: ['Work', 'team']),
      e('homework', note: 'Homework book'),
      e('chai', note: 'Chai', tags: ['home']),
    ];

    test('finds tags only, old "#Work" and "Work" included', () {
      expect(ids(all, '#work'), ['lunch', 'auto', 'cab']);
      expect(ids(all, '  #WORK '), ['lunch', 'auto', 'cab']);
    });

    test('says which tag matched on each expense', () {
      expect(SearchExpensesUseCase.matchedTag(all[1], '#work'), 'Work');
      expect(SearchExpensesUseCase.matchedTag(all[2], '#team'), 'team');
      expect(SearchExpensesUseCase.matchedTag(all[3], '#work'), isNull);
      expect(SearchExpensesUseCase.matchedTag(all[0], 'work'), isNull);
    });
  });

  group('a number search', () {
    final all = [
      e('lunch', note: 'Lunch', amount: 120),
      e('auto', note: 'Auto', amount: 120.50),
      e('rent', note: 'Rent', amount: 1200),
      e('bus', note: 'Bus 42', amount: 30),
      e('tea', note: 'Tea', amount: 42),
    ];

    test('matches whole amounts, not ₹1,200', () {
      expect(ids(all, '120'), ['lunch', 'auto']);
    });

    test('ignores the currency sign and commas', () {
      expect(ids(all, '₹120'), ['lunch', 'auto']);
      expect(ids(all, '1,200'), ['rent']);
      expect(ids(all, '₹ 1,200'), ['rent']);
    });

    test('a decimal matches that amount', () {
      expect(ids(all, '120.50'), ['auto']);
    });

    test('still finds names that contain it', () {
      expect(ids(all, '42'), ['bus', 'tea']);
    });

    test('reads the amount it searches for', () {
      expect(SearchExpensesUseCase.amountQuery('₹1,200'), 1200);
      expect(SearchExpensesUseCase.amountQuery('Bus 42'), isNull);
      expect(SearchExpensesUseCase.amountQuery('#120'), isNull);
    });
  });

  group('the count line says what matched', () {
    test('a tag', () {
      expect(
        ActivityCopy.countLine(
          shown: 2,
          total: 21,
          narrowed: true,
          query: '#work',
          tags: const ['#work'],
          amount: '₹240',
        ),
        '2 expenses tagged #work, ₹240',
      );
      expect(
        ActivityCopy.countLine(
          shown: 3,
          total: 21,
          narrowed: true,
          query: '#wo',
          tags: const ['#work', '#workout'],
          amount: '₹400',
        ),
        '3 expenses tagged #work or #workout, ₹400',
      );
    });

    test('an amount', () {
      expect(
        ActivityCopy.countLine(
          shown: 2,
          total: 21,
          narrowed: true,
          query: '120',
          amountOf: '₹120',
          amount: '₹240.50',
        ),
        '2 expenses of ₹120, ₹240.50 in all',
      );
      expect(
        ActivityCopy.countLine(
          shown: 1,
          total: 21,
          narrowed: true,
          query: '120',
          amountOf: '₹120',
          amount: '₹120.50',
        ),
        '1 expense of ₹120, ₹120.50',
      );
      expect(
        ActivityCopy.countLine(
          shown: 2,
          total: 21,
          narrowed: true,
          query: '120',
          amountOf: '120',
        ),
        '2 expenses of 120',
      );
    });

    test('words stay as before', () {
      expect(
        ActivityCopy.countLine(
          shown: 2,
          total: 21,
          narrowed: true,
          query: 'chai',
          amount: '₹210',
        ),
        '2 expenses match “chai”, ₹210',
      );
    });
  });

  testWidgets('the empty field says what it searches', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ExpenseSearchBar(
            controller: controller,
            onChanged: (_) {},
            onClear: () {},
            onBack: () {},
          ),
        ),
      ),
    );
    expect(find.text('Name, category, #tag or amount'), findsOneWidget);
  });

  testWidgets('a row shows the tag the search matched', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ExpenseHistoryItem(
            expense: e('auto', note: 'Auto', tags: ['#Work']),
            currency: 'INR',
            matchedTag: 'Work',
            onTap: () {},
          ),
        ),
      ),
    );
    expect(find.text('#Work'), findsOneWidget);
    expect(
      tester
          .getSemantics(find.byType(ExpenseHistoryItem))
          .getSemanticsData()
          .label,
      contains('tag Work'),
    );
    handle.dispose();
  });
}
