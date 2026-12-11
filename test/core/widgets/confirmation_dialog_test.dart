import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/confirmation_dialog.dart';

void main() {
  Future<void> open(WidgetTester tester, ThemeData theme) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => ConfirmationDialog.show(
                context: context,
                title: 'Delete this bill?',
                message:
                    '"Electricity" and its scheduled reminders will be '
                    'removed.',
                confirmLabel: 'Delete',
                isDestructive: true,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Color? fill(WidgetTester tester) {
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    final context = tester.element(find.byType(FilledButton));
    return (button.style ?? Theme.of(context).filledButtonTheme.style)
        ?.backgroundColor
        ?.resolve(<WidgetState>{});
  }

  for (final (name, theme) in [
    ('light', AppTheme.lightTheme),
    ('dark', AppTheme.darkTheme),
  ]) {
    testWidgets('a destructive confirm is the ink button, never crimson '
        '($name)', (tester) async {
      await open(tester, theme);

      expect(fill(tester), theme.colorScheme.onSurface);
      expect(fill(tester), isNot(theme.colorScheme.error));
      final label = tester.widget<Text>(find.text('Delete'));
      final style = tester
          .widget<FilledButton>(find.byType(FilledButton))
          .style
          ?.foregroundColor
          ?.resolve(<WidgetState>{});
      expect(label.style?.color ?? style, theme.scaffoldBackgroundColor);
    });
  }

  testWidgets('no icon; title and words start-aligned; Cancel has the focus', (
    tester,
  ) async {
    await open(tester, AppTheme.lightTheme);

    final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
    expect(dialog.icon, isNull);
    expect(find.byType(Icon), findsNothing);
    expect(
      tester.widget<Text>(find.text('Delete this bill?')).textAlign,
      isNot(TextAlign.center),
    );
    expect(
      tester.getTopLeft(find.text('Delete this bill?')).dx,
      tester.getTopLeft(find.textContaining('Electricity')).dx,
    );
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Cancel'))
          .autofocus,
      isTrue,
    );
  });
}
