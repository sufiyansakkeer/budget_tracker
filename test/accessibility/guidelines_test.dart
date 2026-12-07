import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/navigation/animated_bottom_navigation.dart';
import 'package:monivo/core/navigation/app_nav_destinations.dart';
import 'package:monivo/core/navigation/nav_add_button.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_list.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/core/widgets/app_section.dart';
import 'package:monivo/features/dashboard/presentation/widgets/dashboard_header.dart';
import 'package:monivo/features/categories/domain/usecases/archive_category_usecase.dart';
import 'package:monivo/features/categories/domain/usecases/delete_category_usecase.dart';
import 'package:monivo/features/categories/domain/usecases/load_categories_usecase.dart';
import 'package:monivo/features/categories/domain/usecases/save_category_usecase.dart';
import 'package:monivo/features/categories/presentation/bloc/category_bloc.dart';
import 'package:monivo/features/categories/presentation/pages/category_management_screen.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/currency_excluded_summary.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import 'package:monivo/features/dashboard/presentation/widgets/safe_to_spend_notices.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/expense_history_item.dart';

import '../features/categories/domain/usecases/category_usecases_test.dart'
    show FakeCategoryRepository, cat;
import '../features/dashboard/presentation/widgets/safe_to_spend_fixtures.dart';

/// Runs Flutter's built-in accessibility guidelines over representative
/// screens and rows. These catch the whole class of regressions the audit
/// found by hand: unlabelled controls, tap targets under the platform
/// minimum, and text that cannot be read against its background.
void main() {
  Widget wrap(Widget child, {ThemeData? theme}) => MaterialApp(
    theme: theme ?? AppTheme.lightTheme,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );

  group('bottom navigation', () {
    for (final (name, theme) in [
      ('light', AppTheme.lightTheme),
      ('dark', AppTheme.darkTheme),
    ]) {
      testWidgets(
        'meets tap target, labelling and contrast guidelines ($name)',
        (tester) async {
          final handle = tester.ensureSemantics();
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: const SizedBox.expand(),
                bottomNavigationBar: AnimatedBottomNavigation(
                  destinations: appNavDestinations,
                  selectedIndex: 0,
                  onDestinationSelected: (_) {},
                  center: NavAddButton(onPressed: () {}),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          handle.dispose();
        },
      );
    }
  });

  group('category management', () {
    late FakeCategoryRepository repo;

    setUp(() {
      repo = FakeCategoryRepository();
      repo.store['food'] = cat('food', name: 'Food');
      repo.store['custom'] = cat('custom', name: 'Coffee', isSystem: false);
      repo.store['old'] = cat('old', name: 'Old', isArchived: true);
    });

    testWidgets('meets tap target and contrast guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider(
            create: (_) => CategoryBloc(
              loadCategories: LoadCategoriesUseCase(repository: repo),
              saveCategory: SaveCategoryUseCase(repository: repo),
              archiveCategory: ArchiveCategoryUseCase(repository: repo),
              deleteCategory: DeleteCategoryUseCase(repository: repo),
            ),
            child: const CategoryManagementScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });

  group('expense row', () {
    final expense = ExpenseEntity(
      id: 'e1',
      budgetId: 'b1',
      amount: 250,
      categoryId: 'food',
      note: 'Pizza',
      date: DateTime(2026, 9, 10),
      time: DateTime(2026, 9, 10, 13),
      createdAt: DateTime(2026, 9, 10),
      updatedAt: DateTime(2026, 9, 10),
    );
    const food = ExpenseCategory(
      id: 'food',
      name: 'Food',
      icon: 'restaurant',
      colorHex: '#FF6B6B',
    );

    testWidgets('exposes tap and long-press to assistive technology', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        wrap(
          ExpenseHistoryItem(
            expense: expense,
            category: food,
            currency: 'INR',
            onTap: () {},
            onLongPress: () {},
          ),
        ),
      );

      // A node that advertises `isButton` but carries no tap action looks
      // right and does nothing when a screen reader activates it. That is
      // what `Semantics(button: true) + ExcludeSemantics(child)` produces,
      // so the actions must sit on the node itself.
      final data = tester
          .getSemantics(find.byType(ExpenseHistoryItem))
          .getSemanticsData();
      expect(data.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(data.label, contains('Pizza'));
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      expect(data.hasAction(SemanticsAction.longPress), isTrue);
      handle.dispose();
    });

    testWidgets('meets tap target and contrast guidelines', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        wrap(
          ExpenseHistoryItem(
            expense: expense,
            category: food,
            currency: 'INR',
            onTap: () {},
          ),
        ),
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  });

  group('safe-to-spend', () {
    for (final (name, theme) in [
      ('light', AppTheme.lightTheme),
      ('dark', AppTheme.darkTheme),
    ]) {
      testWidgets('the notices meet contrast and tap target '
          'guidelines ($name)', (tester) async {
        final handle = tester.ensureSemantics();
        final entity = safeToSpend(
          commitments: [bill('rent', 25000, DateTime(2026, 8, 25))],
          unlinked: const UnlinkedCommitmentSummary(count: 2, total: 900),
          currencyExcluded: const CurrencyExcludedSummary(
            count: 1,
            totalsByCurrency: {'USD': 40},
          ),
        );
        await tester.pumpWidget(
          wrap(
            SafeToSpendNotices(
              safeToSpend: entity,
              onLinkBills: () {},
              onRetry: () {},
            ),
            theme: theme,
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        handle.dispose();
      });

    }

  });

  group('UX-045 · Home reads in meaningful pieces', () {
    setUp(() => DashboardHeader.clock = () => DateTime(2026, 10, 10, 14));
    tearDown(() => DashboardHeader.clock = DateTime.now);

    testWidgets('the header and a later section never share a node', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      // As on Home: every section inside one list child.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ListView(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DashboardHeader(
                      budgetName: 'Groceries',
                      caption: '1 Oct – 31 Oct 2026',
                      onSwitchBudget: () {},
                    ),
                    const AppSection(
                      title: 'Other budgets today',
                      subtitle: 'Each budget has its own safe amount',
                      child: Text('Trip'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

      expect(
        find.bySemanticsLabel(
          RegExp('Good afternoon.*Each budget', dotAll: true),
        ),
        findsNothing,
      );
      expect(
        find.bySemanticsLabel('Good afternoon, Saturday 10 October'),
        findsOneWidget,
      );
      // The period belongs to the budget it describes.
      expect(
        find.bySemanticsLabel(
          'Active budget: Groceries, 1 Oct – 31 Oct 2026. Switch budget',
        ),
        findsOneWidget,
      );
      // A section's subtitle stays with its title.
      expect(
        find.bySemanticsLabel(
          RegExp(r'^Other budgets today\nEach budget has its own safe amount'),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  group('UX-046 · spoken money keeps the Omani rial', () {
    final sign = RegExp('⃄');

    test('AppMoney.spoken reads the sign as the code; INR is unchanged', () {
      expect(AppMoney.spoken(1.5, currency: 'OMR'), 'OMR 1.500');
      expect(AppMoney.spoken(-300, currency: 'INR'), 'minus ₹300');
    });

    testWidgets('a composed row label names the currency', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        wrap(
          Column(
            children: [
              AppListRow(
                title: 'Rent',
                semanticLabel: 'Rent, ${AppMoney.format(120, currency: 'OMR')}',
                onTap: () {},
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel(sign), findsNothing);
      expect(find.bySemanticsLabel('Rent, OMR 120'), findsOneWidget);
      handle.dispose();
    });
  });
}
