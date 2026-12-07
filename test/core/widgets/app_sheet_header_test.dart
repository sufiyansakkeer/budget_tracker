import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/app_bottom_sheet.dart';

/// Every sheet has a Close (audit P-17 / X-08, spec §3.1 sheets).
void main() {
  Future<void> open(
    WidgetTester tester, {
    bool autofocusClose = true,
    Future<bool> Function()? confirmClose,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => AppBottomSheet.show<void>(
              context: context,
              confirmClose: confirmClose,
              builder: (_) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppSheetHeader(
                    title: 'Sort',
                    autofocusClose: autofocusClose,
                  ),
                  const SizedBox(height: 120),
                ],
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('Close is a 48 dp button that takes focus and closes', (
    tester,
  ) async {
    await open(tester);
    final close = find.byKey(const Key('sheetClose'));
    expect(close, findsOneWidget);
    expect(find.byTooltip('Close'), findsOneWidget);
    final size = tester.getSize(close);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(
      Focus.of(tester.element(find.byIcon(Icons.close_rounded))).hasFocus,
      isTrue,
    );

    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.text('Sort'), findsNothing);
  });

  testWidgets('a sheet whose field takes focus can leave Close unfocused', (
    tester,
  ) async {
    await open(tester, autofocusClose: false);
    expect(
      Focus.of(tester.element(find.byIcon(Icons.close_rounded))).hasFocus,
      isFalse,
    );
  });

  testWidgets('Close on a guarded sheet asks first', (tester) async {
    var asked = 0;
    await open(
      tester,
      confirmClose: () async {
        asked++;
        return false;
      },
    );
    await tester.tap(find.byKey(const Key('sheetClose')));
    await tester.pumpAndSettle();
    expect(asked, 1);
    expect(find.text('Sort'), findsOneWidget);
  });
}
