import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_amount_field.dart';
import 'package:monivo/core/widgets/app_money.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_filter.dart';
import 'package:monivo/features/expenses/presentation/history/widgets/filter_bottom_sheet.dart';

/// Money fields accept grouping, and a comma decimal where the phone's
/// region uses one: a pasted "1,250.00" used to become "1".
void main() {
  Widget host(Widget child) => MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );

  Future<TextEditingController> amountField(
    WidgetTester tester, {
    int maxDecimals = 2,
  }) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      host(
        AppAmountField(
          controller: controller,
          currency: 'USD',
          decimals: maxDecimals,
        ),
      ),
    );
    return controller;
  }

  /// What the field holds after [edit] is applied to [before], as the
  /// keyboard sends it: the whole new text with the caret at its end.
  Future<String> edit(
    WidgetTester tester,
    TextEditingController controller, {
    required String before,
    required String after,
  }) async {
    controller.value = TextEditingValue(
      text: before,
      selection: TextSelection.collapsed(offset: before.length),
    );
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: after,
        selection: TextSelection.collapsed(offset: after.length),
      ),
    );
    await tester.pump();
    return controller.text;
  }

  testWidgets('a pasted amount keeps its thousands', (tester) async {
    final controller = await amountField(tester);
    await tester.showKeyboard(find.byType(EditableText));

    for (final (pasted, kept) in [
      ('1,250.00', '1250.00'),
      ('1.250,00', '1250.00'),
      ('1,250', '1250'),
      ('1,250,000', '1250000'),
      ('1.250.000', '1250000'),
      ('1 250.5', '1250.5'),
    ]) {
      expect(
        await edit(tester, controller, before: '', after: pasted),
        kept,
        reason: pasted,
      );
    }
  });

  testWidgets('where the region uses a decimal point, a comma groups', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('en', 'IN');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    final controller = await amountField(tester);
    await tester.showKeyboard(find.byType(EditableText));

    // Typed key by key, "1,250" is one thousand two hundred and fifty,
    // never 1.25.
    expect(await edit(tester, controller, before: '1', after: '1,'), '1');
    expect(
      await edit(tester, controller, before: '1250', after: '1,250'),
      '1250',
    );
    expect(await edit(tester, controller, before: '', after: '12,5'), '125');
  });

  testWidgets('where the region uses a decimal comma, a comma is the point', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('de', 'DE');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    final controller = await amountField(tester);
    await tester.showKeyboard(find.byType(EditableText));

    expect(await edit(tester, controller, before: '27', after: '27,'), '27.');
    expect(await edit(tester, controller, before: '', after: '12,5'), '12.5');
    expect(
      await edit(tester, controller, before: '', after: '1 250,5'),
      '1250.5',
    );
    // With a point already there, a comma adds nothing.
    expect(
      await edit(tester, controller, before: '27.5', after: '27.5,'),
      '27.5',
    );
    expect(await edit(tester, controller, before: '27.', after: '27.,'), '27.');
  });

  testWidgets('the caret stays after what was typed', (tester) async {
    final controller = await amountField(tester);
    await tester.showKeyboard(find.byType(EditableText));

    await edit(tester, controller, before: '', after: '1,250.5');
    expect(controller.selection, const TextSelection.collapsed(offset: 6));
  });

  testWidgets('the currency\'s decimals still cap a comma amount', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('de', 'DE');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    final controller = await amountField(tester, maxDecimals: 3);
    await tester.showKeyboard(find.byType(EditableText));

    expect(
      await edit(tester, controller, before: '', after: '7,1259'),
      '7.125',
    );
  });

  testWidgets('the filter amounts accept a pasted amount', (tester) async {
    await tester.pumpWidget(
      host(
        const FilterBottomSheet(
          current: ExpenseHistoryFilter(),
          categories: [],
        ),
      ),
    );
    final min = find.widgetWithText(TextField, 'Min');
    await tester.enterText(min, '1,250.75');
    expect(tester.widget<TextField>(min).controller!.text, '1250.75');
  });

  group('a paste with words or signs around its amount', () {
    Future<TextEditingController> rupeeField(
      WidgetTester tester, {
      String currency = 'INR',
      bool roundsDown = false,
      ValueChanged<String>? onChanged,
    }) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        host(
          AppAmountField(
            controller: controller,
            currency: currency,
            roundsDown: roundsDown,
            onChanged: onChanged,
          ),
        ),
      );
      await tester.showKeyboard(find.byType(EditableText));
      return controller;
    }

    final line = find.byKey(const Key('pastedAmountLine'));

    testWidgets('one amount goes straight in, with no line', (tester) async {
      final controller = await rupeeField(tester);
      for (final pasted in ['₹1,200.50', 'Rs. 1,200.50', 'INR 1,200.50']) {
        expect(
          await edit(tester, controller, before: '', after: pasted),
          '1200.50',
          reason: pasted,
        );
        expect(line, findsNothing);
      }
      // At the caret of what is already there, too.
      expect(
        await edit(tester, controller, before: '1', after: '1Rs. 5'),
        '15',
      );
    });

    testWidgets('OMR 7.125 in an OMR field', (tester) async {
      final controller = await rupeeField(tester, currency: 'OMR');
      expect(
        await edit(tester, controller, before: '', after: 'OMR 7.125'),
        '7.125',
      );
    });

    testWidgets('a bank SMS offers its debit and its balance, by its own '
        'words; the tapped one goes in and the line clears', (tester) async {
      final changes = <String>[];
      final controller = await rupeeField(tester, onChanged: changes.add);
      expect(
        await edit(
          tester,
          controller,
          before: '',
          after:
              'Your A/c XX1234 is debited Rs. 1,200.50 on 05-12. Avl bal '
              'Rs. 48,210.00',
        ),
        '',
      );
      expect(find.text('₹1,200.50 debited'), findsOneWidget);
      expect(
        find.text('${AppMoney.format(48210, currency: 'INR')} balance'),
        findsOneWidget,
      );
      expect(
        tester
            .getSize(find.byKey(const ValueKey('pastedChoice_1,200.50')))
            .height,
        greaterThanOrEqualTo(48),
      );

      await tester.tap(find.text('₹1,200.50 debited'));
      await tester.pump();
      expect(controller.text, '1200.50');
      expect(changes.last, '1200.50');
      expect(line, findsNothing);
    });

    testWidgets('another currency is never put in; the line says so', (
      tester,
    ) async {
      final controller = await rupeeField(tester);
      expect(await edit(tester, controller, before: '', after: r'$12.50'), '');
      expect(find.text('That’s in dollars. Type it in ₹.'), findsOneWidget);
      expect(
        await edit(tester, controller, before: '', after: 'USD 12.50'),
        '',
      );
      expect(find.text('That’s in USD. Type it in ₹.'), findsOneWidget);
    });

    testWidgets('another currency offers "convert it" when the app can '
        'convert; Use puts the answer in this field', (tester) async {
      final asked = <String>[];
      AppAmountField.convertPasted =
          (context, {required from, required amount, required into}) async {
            asked.add('$from $amount $into');
            return 1105.25;
          };
      addTearDown(() => AppAmountField.convertPasted = null);
      final changes = <String>[];
      final controller = await rupeeField(tester, onChanged: changes.add);
      expect(
        await edit(tester, controller, before: '', after: r'$1,212.50'),
        '',
      );
      expect(find.text('That’s in dollars. Type it in ₹, or'), findsOneWidget);
      final link = find.byKey(const Key('pastedConvert'));
      expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
      expect(find.bySemanticsLabel('Convert 1,212.50 dollars'), findsOneWidget);

      await tester.tap(link);
      await tester.pump();
      expect(asked, ['USD 1212.50 INR']);
      expect(controller.text, '1105.25');
      expect(changes.last, '1105.25');
      expect(line, findsNothing);
    });

    testWidgets('a sign it can\'t name, or its own code, offers no link', (
      tester,
    ) async {
      AppAmountField.convertPasted =
          (context, {required from, required amount, required into}) async => 1;
      addTearDown(() => AppAmountField.convertPasted = null);
      final controller = await rupeeField(tester, currency: 'OMR');
      await edit(tester, controller, before: '', after: '₹500');
      expect(find.byKey(const Key('pastedConvert')), findsOneWidget);
      await edit(tester, controller, before: '', after: '#500');
      expect(find.byKey(const Key('pastedConvert')), findsNothing);
    });

    testWidgets('no amount, or too many, says so; the next key clears it', (
      tester,
    ) async {
      final controller = await rupeeField(tester);
      await edit(tester, controller, before: '', after: 'Paid via UPI');
      expect(find.text('No amount in that text.'), findsOneWidget);
      await edit(tester, controller, before: '', after: '₹1 ₹2 ₹3 ₹4');
      expect(find.text('Copy just the amount.'), findsOneWidget);
      await edit(tester, controller, before: '', after: '5');
      expect(line, findsNothing);
    });

    testWidgets('yen with sen rounds up for a spending, down for a budget, '
        'and says so', (tester) async {
      var controller = await rupeeField(tester, currency: 'JPY');
      expect(
        await edit(tester, controller, before: '', after: '¥1,500.40'),
        '1501',
      );
      expect(
        find.text(
          'Yen has no decimals, so it’s ${AppMoney.format(1501, currency: 'JPY')}.',
        ),
        findsOneWidget,
      );

      controller = await rupeeField(tester, currency: 'JPY', roundsDown: true);
      expect(
        await edit(tester, controller, before: '', after: '1,500.40'),
        '1500',
      );
    });
  });
}
