import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/currency/exact_decimal.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/currency_converter/domain/entities/exchange_rate_failure.dart';
import 'package:monivo/features/currency_converter/presentation/bloc/currency_converter_bloc.dart';
import 'package:monivo/features/currency_converter/presentation/widgets/convert_sheet.dart';
import 'package:monivo/features/currency_converter/presentation/widgets/converter_copy.dart';

import '../../helpers/converter_fakes.dart';
import '../../../plan/helpers/tools_tab_fakes.dart';

/// "Convert a price": the answer, the rate's own date, Swap, the To pill
/// starting at the budget's currency, and "Use … in a new expense" only
/// for an answer in it.
void main() {
  Future<CurrencyConverterBloc> converter({
    String rate = '88.42',
    String amount = '5',
    ExchangeRateFailure? failWith,
    bool cachedOld = false,
  }) async {
    final bloc = toolsConverterBloc(
      rate: rate,
      amount: amount,
      failWith: failWith,
      cached: cachedOld
          ? rateOf(
              'USD',
              'INR',
              '88.15',
              rateDate: DateTime.utc(2026, 9, 24),
              fetchedAt: DateTime(2026, 9, 24, 12),
            )
          : null,
    );
    return bloc;
  }

  Future<void> pump(
    WidgetTester tester,
    CurrencyConverterBloc bloc, {
    String? budgetCurrency = 'INR',
  }) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: BlocProvider.value(
              value: bloc,
              child: ConvertSheet(
                readBudgetCurrency: () async => budgetCurrency,
                clock: () => toolsNoon,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the answer, the rate with its own date and when it was '
      'checked, and "Use … in a new expense"', (tester) async {
    await pump(tester, await converter());

    expect(find.text('Convert a price'), findsOneWidget);
    expect(find.text('is about'), findsOneWidget);
    expect(find.text('₹442.10'), findsOneWidget);
    expect(
      find.text(
        r'₹88.42 for $1. Reference rate of Sat 26 Sep, checked today '
        '12:00 PM. Not a bank rate.',
      ),
      findsOneWidget,
    );
    expect(find.text('Use ₹442.10 in a new expense'), findsOneWidget);
    expect(find.byKey(const Key('convertWhy')), findsNothing);
  });

  testWidgets('typing on the pad converts locally', (tester) async {
    final bloc = await converter();
    await pump(tester, bloc);
    await tester.tap(find.bySemanticsLabel('Delete digit'));
    await tester.pumpAndSettle();
    expect(find.text('Type an amount'), findsOneWidget);
    expect(find.byKey(const Key('convertUse')), findsNothing);

    await tester.tap(find.text('2'));
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    expect(find.text('₹2,210.50'), findsOneWidget);
    expect(bloc.state.amountText, '25');
  });

  testWidgets('after a swap the answer is in dollars: one line says why '
      'it can\'t be an expense, and "Show in rupees" sets To back', (
    tester,
  ) async {
    final bloc = await converter();
    await pump(tester, bloc);
    await tester.tap(find.byKey(const Key('convertSwap')));
    await tester.pumpAndSettle();
    expect(bloc.state.target.code, 'USD');
    // Swapped: the answer is in dollars, so it can't be an expense.
    expect(find.byKey(const Key('convertUse')), findsNothing);
    expect(
      find.text(
        'Your budget is in rupees, so a dollar answer can’t be added as an '
        'expense.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Show in rupees'));
    await tester.pumpAndSettle();
    expect(bloc.state.target.code, 'INR');
    expect(find.byKey(const Key('convertUse')), findsOneWidget);
  });

  testWidgets('a budget in another currency: To starts there', (
    tester,
  ) async {
    final bloc = await converter();
    await pump(tester, bloc, budgetCurrency: 'EUR');
    expect(bloc.state.target.code, 'EUR');
  });

  testWidgets('no budget: the answer shows, nothing to add it to', (
    tester,
  ) async {
    await pump(tester, await converter(), budgetCurrency: null);
    expect(find.text('₹442.10'), findsOneWidget);
    expect(find.byKey(const Key('convertUse')), findsNothing);
    expect(find.byKey(const Key('convertWhy')), findsNothing);
  });

  testWidgets('offline, a saved rate: its date and age, and the button '
      'carries that figure', (tester) async {
    await pump(
      tester,
      await converter(
        failWith: ExchangeRateFailure.noConnection,
        cachedOld: true,
      ),
    );
    expect(
      find.text(
        r'Offline. Saved rate of Thu 24 Sep, 2 days old: ₹88.15 for $1. '
        'Not a bank rate.',
      ),
      findsOneWidget,
    );
    expect(find.text('Use ₹440.75 in a new expense'), findsOneWidget);
  });

  testWidgets('offline with no rate saved: no figure, "Get today\'s rate"', (
    tester,
  ) async {
    await pump(
      tester,
      await converter(failWith: ExchangeRateFailure.noConnection),
    );
    expect(find.text('No dollar rate on this phone yet'), findsOneWidget);
    expect(find.text('is about'), findsNothing);
    expect(find.byKey(const Key('convertUse')), findsNothing);
    expect(find.text("Get today's rate"), findsOneWidget);
  });

  testWidgets('"Use …" rounds up to the paisa and notes the rate as shown', (
    tester,
  ) async {
    ConvertedExpense? used;
    final bloc = await converter(rate: '88.427', amount: '3');
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  used = await Navigator.of(context).push<ConvertedExpense>(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        body: BlocProvider.value(
                          value: bloc,
                          child: ConvertSheet(
                            readBudgetCurrency: () async => 'INR',
                            clock: () => toolsNoon,
                          ),
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    // On screen: the receipt rounding, ₹265.28; saved: rounded up.
    expect(find.text('₹265.28'), findsOneWidget);
    await tester.tap(find.text('Use ₹265.29 in a new expense'));
    await tester.pumpAndSettle();
    expect(used?.amount, 265.29);
    expect(used?.note, r'$3 at ₹88.427');
    expect(used?.currency, 'INR');
  });

  test('the expense amount is rounded up, never down', () {
    expect(
      ConvertSheet.expenseAmount(
        ExactDecimal.parse('3'),
        ExactDecimal.parse('88.427'),
        'INR',
      ).toString(),
      '265.29',
    );
    expect(
      ConvertSheet.expenseAmount(
        ExactDecimal.parse('25'),
        ExactDecimal.parse('88.42'),
        'INR',
      ).toString(),
      '2210.5',
    );
  });

  test('currency names and words in running text', () {
    expect(ConvertSheet.nameInText('US Dollar'), 'US dollar');
    expect(ConvertSheet.nameInText('Indian Rupee'), 'Indian rupee');
    expect(ConverterCopy.currencyWords('Indian Rupee', 'INR'), 'rupees');
    expect(ConverterCopy.currencyWords('Japanese Yen', 'JPY'), 'yen');
  });
}
