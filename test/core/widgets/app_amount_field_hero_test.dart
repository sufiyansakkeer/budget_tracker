import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_amount_field.dart';

/// The hero amount: grouped at rest, plain while typing, capped at 1.5×
/// the text size and shrunk to fit its width.
void main() {
  Future<TextEditingController> pump(
    WidgetTester tester, {
    String text = '',
    double scale = 1,
    String? hintText,
  }) async {
    final controller = TextEditingController(text: text);
    addTearDown(controller.dispose);
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, app) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: app!,
        ),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: AppAmountField(
              controller: controller,
              currency: 'INR',
              hero: true,
              hintText: hintText,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return controller;
  }

  EditableText editable(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText));

  /// The figure's size on screen.
  double figure(WidgetTester tester, double scale) =>
      editable(tester).style.fontSize! * scale;

  test('groups whole units and keeps what is typed after the point', () {
    expect(AppAmountField.grouped('28000'), '28,000');
    expect(AppAmountField.grouped('150000.75'), '150,000.75');
    expect(AppAmountField.grouped('1000.'), '1,000.');
    expect(AppAmountField.grouped(''), '');
  });

  testWidgets('grouped at rest, plain while typing; the controller always '
      'holds the plain digits', (tester) async {
    final controller = await pump(tester, text: '28000');
    expect(editable(tester).controller.text, '28,000');

    await tester.tap(find.byType(EditableText));
    await tester.pump();
    expect(editable(tester).controller.text, '28000');

    await tester.enterText(find.byType(EditableText), '150000');
    await tester.pump();
    expect(controller.text, '150000');

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    expect(editable(tester).controller.text, '150,000');
    expect(controller.text, '150000');
  });

  testWidgets('the figure grows with the text size up to 1.5×', (tester) async {
    await pump(tester, text: '250', scale: 2);
    expect(figure(tester, 2), closeTo(54, 0.01));
  });

  testWidgets('a long figure shrinks to fit, never below 32', (tester) async {
    await pump(tester, text: '12345678', scale: 2);
    final size = figure(tester, 2);
    expect(size, lessThan(54));
    expect(size, greaterThanOrEqualTo(AppAmountField.heroMinFigure));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a hint in words is a sentence over up to two lines', (
    tester,
  ) async {
    await pump(tester, scale: 2, hintText: 'Money you have now');
    final decoration = tester
        .widget<TextField>(find.byType(TextField))
        .decoration!;
    expect(decoration.hintMaxLines, 2);
    expect(decoration.hintStyle!.fontWeight, FontWeight.w400);
    expect(
      decoration.hintStyle!.fontSize,
      AppTheme.lightTheme.textTheme.bodyLarge!.fontSize,
    );
  });
}
