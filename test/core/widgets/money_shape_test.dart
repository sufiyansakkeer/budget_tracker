import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/money_shape.dart';

/// Spec §1.5: each kind of money has a shape as well as a colour. The shape
/// is decorative (the word beside it carries the meaning), so it is hidden
/// from screen readers.
void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'each_kind_paints_and_is_excluded_from_semantics (${brightness.name})',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            theme: brightness == Brightness.light
                ? AppTheme.lightTheme
                : AppTheme.darkTheme,
            home: Scaffold(
              body: Center(
                child: Wrap(
                  children: [
                    for (final kind in MoneyShapeKind.values)
                      MoneyShape(key: ValueKey(kind), kind: kind),
                    const MoneyShape(
                      key: ValueKey('big'),
                      kind: MoneyShapeKind.day,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        expect(MoneyShapeKind.values, hasLength(10));
        for (final kind in MoneyShapeKind.values) {
          final shape = find.byKey(ValueKey(kind));
          expect(shape, findsOneWidget);
          expect(tester.getSize(shape), const Size(16, 16), reason: '$kind');
          expect(
            find.descendant(of: shape, matching: find.byType(ExcludeSemantics)),
            findsOneWidget,
            reason: '$kind is read out',
          );
          expect(
            find.descendant(of: shape, matching: find.byType(CustomPaint)),
            findsOneWidget,
            reason: '$kind paints nothing',
          );
          final paint = tester.widget<CustomPaint>(
            find.descendant(of: shape, matching: find.byType(CustomPaint)),
          );
          expect(paint.painter, isNotNull, reason: '$kind has no painter');
        }
        expect(
          tester.getSize(find.byKey(const ValueKey('big'))),
          const Size(20, 20),
        );
        // No shape adds a node to the semantics tree.
        expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
        semantics.dispose();
      },
    );
  }

  testWidgets('painters repaint only when kind, size or colours change', (
    tester,
  ) async {
    late CustomPainter a, b, c;
    Future<CustomPainter> pump(MoneyShapeKind kind) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: MoneyShape(kind: kind),
        ),
      );
      return tester
          .widget<CustomPaint>(
            find.descendant(
              of: find.byType(MoneyShape),
              matching: find.byType(CustomPaint),
            ),
          )
          .painter!;
    }

    a = await pump(MoneyShapeKind.bill);
    b = await pump(MoneyShapeKind.bill);
    c = await pump(MoneyShapeKind.over);
    expect(b.shouldRepaint(a), isFalse);
    expect(c.shouldRepaint(b), isTrue);
  });
}
