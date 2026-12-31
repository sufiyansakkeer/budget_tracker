import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/bills/presentation/widgets/bill_list_motion.dart';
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

  group('chips come and go', () {
    Finder tag(String stored) => find.byKey(Key('tag_$stored'));
    BillFlip piece(WidgetTester tester, String stored) =>
        tester.widget<BillFlip>(
          find.ancestor(of: tag(stored), matching: find.byType(BillFlip)),
        );

    /// As painted: the fade in, then the fade out over it.
    double opacity(WidgetTester tester, String stored) =>
        piece(tester, stored).board.renderOf(stored)!.seenOpacity *
        tester
            .widget<FadeTransition>(
              find
                  .ancestor(
                    of: tag(stored),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value;

    testWidgets('a new one fades in', (tester) async {
      await pump(tester, initial: ['work']);
      await add(tester, 'home');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(opacity(tester, 'home'), inExclusiveRange(0, 1));
      expect(opacity(tester, 'work'), 1);
      await tester.pumpAndSettle();
      expect(opacity(tester, 'home'), 1);
    });

    testWidgets('a removed one fades out where it is, then the next closes '
        'up', (tester) async {
      await pump(tester, initial: ['work', 'home']);
      final first = tester.getTopLeft(tag('work')).dx;
      final second = tester.getTopLeft(tag('home')).dx;

      await tester.tap(tag('work'));
      // The form knows at once; only the picture lingers.
      expect(changes.last, ['home']);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(opacity(tester, 'work'), inExclusiveRange(0, 1));
      expect(tester.getTopLeft(tag('home')).dx, second);

      final seen = <double>[];
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        seen.add(tester.getTopLeft(tag('home')).dx);
      }
      expect(tag('work'), findsNothing);
      expect(seen.where((x) => x > first + 1 && x < second - 1), isNotEmpty);
      expect(seen.last, closeTo(first, 0.5));
    });

    testWidgets('the last one gone, the field closes up under it', (
      tester,
    ) async {
      await pump(tester, initial: ['work']);
      double gap() =>
          tester.getTopLeft(field).dy -
          tester.getTopLeft(find.byType(TagInputField)).dy;
      final open = gap();
      await tester.tap(tag('work'));
      await tester.pump();
      final seen = <double>[];
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        seen.add(gap());
      }
      expect(seen.where((g) => g > 1 && g < open - 1), isNotEmpty);
      expect(seen.last, 0);
    });

    testWidgets('added again while it fades out, it stays', (tester) async {
      await pump(tester, initial: ['work', 'home']);
      await tester.tap(tag('work'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      await add(tester, 'work');
      expect(changes.last, ['home', 'work']);
      await tester.pumpAndSettle();
      expect(tag('work'), findsOneWidget);
      expect(opacity(tester, 'work'), 1);
      expect(
        tester.getTopLeft(tag('work')).dx,
        greaterThan(tester.getTopLeft(tag('home')).dx),
      );
    });

    testWidgets('a screen reader no longer finds one that is leaving', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, initial: ['work']);
      expect(find.semantics.byLabel(RegExp('work')), findsWidgets);
      await tester.tap(tag('work'));
      await tester.pump();
      expect(tag('work'), findsOneWidget);
      expect(find.semantics.byLabel(RegExp('work')), findsNothing);
      await tester.pumpAndSettle();
      semantics.dispose();
    });

    testWidgets('reduced motion: there and gone at once', (tester) async {
      await pump(tester, initial: ['work'], reduced: true);
      await add(tester, 'home');
      expect(opacity(tester, 'home'), 1);
      await tester.tap(tag('work'));
      await tester.pump();
      expect(tag('work'), findsNothing);
      final x = tester.getTopLeft(tag('home')).dx;
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getTopLeft(tag('home')).dx, x);
    });

    testWidgets('the form closed while one fades out: nothing throws', (
      tester,
    ) async {
      await pump(tester, initial: ['work', 'home']);
      await tester.tap(tag('work'));
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
    });
  });
}
