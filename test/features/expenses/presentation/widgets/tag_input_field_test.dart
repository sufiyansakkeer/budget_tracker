import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/presentation/quick_add/add_parts.dart';
import 'package:monivo/features/expenses/presentation/widgets/tag_input_field.dart';

/// Tags are tidied as they are added: a leading "#" is dropped (the chip
/// adds its own), spaces collapse, a tag already there in any case isn't
/// added again, and a new tag stops at 30 characters.
void main() {
  late List<List<String>> changes;

  Future<void> pump(
    WidgetTester tester, {
    List<String> initial = const [],
    bool reduced = false,
    double width = 360,
  }) async {
    changes = [];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: TagInputField(
                  initialTags: initial,
                  onTagsChanged: changes.add,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  final field = find.byKey(const Key('tagInputField'));

  Future<void> add(WidgetTester tester, String text) async {
    await tester.enterText(field, text);
    await tester.tap(find.byTooltip('Add tag'));
    await tester.pump();
  }

  AddChip chip(WidgetTester tester, String stored) =>
      tester.widget<AddChip>(find.byKey(Key('tag_$stored')));

  testWidgets('a typed "#" is dropped and spaces collapse', (tester) async {
    await pump(tester);
    await add(tester, '#work');
    await add(tester, '  team   lunch ');
    expect(find.text('#work'), findsOneWidget);
    expect(find.text('##work'), findsNothing);
    expect(find.text('#team lunch'), findsOneWidget);
    expect(changes.last, ['work', 'team lunch']);
  });

  testWidgets('an old tag saved with its "#" shows one "#"', (tester) async {
    await pump(tester, initial: ['#work']);
    expect(find.text('#work'), findsOneWidget);
    expect(find.text('##work'), findsNothing);
  });

  testWidgets('the same tag in another case is not added again: the note '
      'names the first spelling and that chip is outlined for 600 ms', (
    tester,
  ) async {
    await pump(tester, initial: ['#work', 'home']);
    await add(tester, '#Work');

    expect(changes, isEmpty);
    expect(find.byType(AddChip), findsNWidgets(2));
    expect(find.text('Already added as #work'), findsOneWidget);
    expect(chip(tester, '#work').outlined, isTrue);
    expect(chip(tester, 'home').outlined, isFalse);

    await tester.pump(const Duration(milliseconds: 599));
    expect(chip(tester, '#work').outlined, isTrue);
    await tester.pump(const Duration(milliseconds: 2));
    expect(chip(tester, '#work').outlined, isFalse);
    // The note stays until the field changes.
    expect(find.text('Already added as #work'), findsOneWidget);
    await tester.enterText(field, 'gym');
    await tester.pump();
    expect(find.text('Already added as #work'), findsNothing);
  });

  testWidgets('with reduced motion the duplicate is still said, with no '
      'outline', (tester) async {
    await pump(tester, initial: ['work'], reduced: true);
    await add(tester, 'WORK');
    expect(find.text('Already added as #work'), findsOneWidget);
    expect(chip(tester, 'work').outlined, isFalse);
  });

  testWidgets('a new tag stops at 30 characters and says so', (tester) async {
    await pump(tester);
    await tester.enterText(field, 'reimbursable client dinner mumbai');
    await tester.pump();
    final text = tester.widget<TextField>(
      find.descendant(of: field, matching: find.byType(TextField)),
    );
    expect(text.controller!.text, 'reimbursable client dinner mum');
    expect(find.text('Tags can be up to 30 characters'), findsOneWidget);

    // A typed "#" doesn't count towards the 30.
    await tester.enterText(field, '#${'a' * 30}');
    await tester.pump();
    expect(text.controller!.text, '#${'a' * 30}');
  });

  testWidgets('the keyboard does not capitalise tags', (tester) async {
    await pump(tester);
    final text = tester.widget<TextField>(
      find.descendant(of: field, matching: find.byType(TextField)),
    );
    expect(text.textCapitalization, TextCapitalization.none);
  });

  testWidgets('a long older tag ellipsizes and keeps its ×', (tester) async {
    final long = 'Client dinner with the Mumbai sales team ' * 2;
    await pump(tester, initial: [long], width: 300);
    expect(tester.takeException(), isNull);
    final chipRect = tester.getRect(find.byKey(Key('tag_$long')));
    final close = tester.getRect(
      find.descendant(
        of: find.byKey(Key('tag_$long')),
        matching: find.byIcon(Icons.close_rounded),
      ),
    );
    expect(chipRect.width, lessThanOrEqualTo(300));
    expect(close.right, lessThanOrEqualTo(chipRect.right));
    final label = tester.widget<Text>(
      find.descendant(
        of: find.byKey(Key('tag_$long')),
        matching: find.byType(Text),
      ),
    );
    expect(label.overflow, TextOverflow.ellipsis);
  });
}
