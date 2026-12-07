import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/navigation/recorded_expense.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/widgets/recorded_note.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/presentation/widgets/expense_undo.dart';

/// The note Plan and Reports say when an added expense lands (spec §5
/// demos 4 and 5): set only by adding, said once, in a slot that never
/// moves anything.
void main() {
  final now = DateTime(2026, 12, 9, 19, 45);
  setUp(() {
    RecordedExpenseSlot.clock = () => now;
    RecordedExpenseSlot.instance.value = null;
  });
  tearDown(() {
    RecordedExpenseSlot.clock = DateTime.now;
    RecordedExpenseSlot.instance.value = null;
  });

  RecordedExpense dinner({DateTime? at, String budgetId = 'december'}) =>
      RecordedExpense(
        expenseId: 'dinner',
        budgetId: budgetId,
        title: 'Dinner',
        amount: 250,
        currency: 'INR',
        at: at ?? now,
      );

  final theme = AppTheme.lightTheme;
  Widget note(double figure, {bool reduced = false, bool visible = true}) =>
      MaterialApp(
        theme: theme,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: Scaffold(
              body: TickerMode(
                enabled: visible,
                child: Column(
                  children: [
                    RecordedNote(
                      figure: figure,
                      budgetId: 'december',
                      currency: 'INR',
                      message: (r) => '${r.title} recorded, now $figure.',
                      reference: 'Dinner recorded, now 6250.0.',
                    ),
                    const Text('below', key: Key('below')),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Finder text(String s) => find.text(s);
  double slotHeight(WidgetTester tester) =>
      tester.getSize(find.byKey(const Key('recordedNote'))).height;
  Offset below(WidgetTester tester) =>
      tester.getTopLeft(find.byKey(const Key('below')));

  /// [v] as the real copy writes it: "6,250".
  String fmt(double v) => v
      .toStringAsFixed(0)
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

  /// The tinted card around the note [s], and the note's own text height.
  ({double band, double text}) bandOf(WidgetTester tester, String s) => (
    band: tester
        .getSize(
          find
              .ancestor(of: find.text(s), matching: find.byType(DecoratedBox))
              .first,
        )
        .height,
    // The laid-out lines, not the box the text is given.
    text: tester.renderObject<RenderParagraph>(find.text(s)).textSize.height,
  );

  /// The note in a [width] dp column, as Plan words it.
  Widget sized(
    double width,
    double figure, {
    String Function(RecordedExpense r)? message,
  }) => MaterialApp(
    theme: theme,
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: Column(
            children: [
              RecordedNote(
                figure: figure,
                budgetId: 'december',
                message:
                    message ??
                    (r) =>
                        '${r.title} ₹${fmt(r.amount)} recorded. Spent is now '
                        '₹${fmt(figure)} and Free to spend ₹18,550. Today’s '
                        'amount stays ₹868.18.',
                reference:
                    'Dinner ₹250 recorded. Spent is now ₹${fmt(figure)} and '
                    'Free to spend ₹18,550. Today’s amount stays ₹868.18.',
              ),
              const Text('below', key: Key('below')),
            ],
          ),
        ),
      ),
    ),
  );

  testWidgets('no space before anything is recorded', (tester) async {
    await tester.pumpWidget(note(6000));
    expect(slotHeight(tester), 0);
    await tester.pumpWidget(note(6100)); // an edit: still nothing
    await tester.pump();
    expect(slotHeight(tester), 0);
  });

  testWidgets('space is reserved on record, before the figures land; the '
      'note then fades in without moving anything', (tester) async {
    await tester.pumpWidget(note(6000));
    final below0 = below(tester);

    RecordedExpenseSlot.record(dinner());
    await tester.pump();
    // Reserved at once, before the new figures: the layout changes here.
    expect(slotHeight(tester), greaterThan(0));
    final below1 = below(tester);
    expect(below1.dy, greaterThan(below0.dy));

    await tester.pumpWidget(note(6250));
    await tester.pump(const Duration(milliseconds: 80));
    expect(text('Dinner recorded, now 6250.0.'), findsOneWidget);
    // Nothing moved when the note appeared.
    expect(below(tester), below1);
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.byKey(const Key('recordedNote'))),
      matchesSemantics(
        label: 'Dinner recorded, now 6250.0.',
        isLiveRegion: true,
      ),
    );
    handle.dispose();
    // Read once.
    expect(RecordedExpenseSlot.instance.value, isNull);
    await tester.pumpAndSettle();
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: text('Dinner recorded, now 6250.0.'),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, 1);
  });

  testWidgets('the space stays while visible, after the note goes and when '
      'no figures land; it goes back once hidden', (tester) async {
    await tester.pumpWidget(note(6000));
    RecordedExpenseSlot.record(dinner());
    await tester.pump();
    await tester.pumpWidget(note(6250));
    await tester.pumpAndSettle();
    final reserved = slotHeight(tester);
    final below1 = below(tester);

    // An edit takes the note away; the space stays (no jump).
    await tester.pumpWidget(note(6200));
    await tester.pump();
    expect(find.textContaining('recorded'), findsNothing);
    expect(below(tester), below1);
    expect(slotHeight(tester), reserved);

    // Leaving the tab: the space goes back while no one sees it.
    await tester.pumpWidget(note(6200, visible: false));
    await tester.pump();
    expect(slotHeight(tester), 0);
    await tester.pumpWidget(note(6200));
    await tester.pump();
    expect(slotHeight(tester), 0);

    // Recorded, but the figures never land: the space stays until hidden.
    RecordedExpenseSlot.record(dinner());
    await tester.pump();
    expect(slotHeight(tester), greaterThan(0));
    await tester.pump(const Duration(seconds: 11));
    expect(find.textContaining('recorded'), findsNothing);
    expect(slotHeight(tester), greaterThan(0));
  });

  testWidgets('a long title: the space reserved holds the real note, and '
      'never shrinks while visible', (tester) async {
    // A narrow screen (292 dp), where the reference wraps to 3 lines.
    Widget narrow(double figure) => sized(292, figure);
    await tester.pumpWidget(narrow(9000));
    RecordedExpenseSlot.record(
      RecordedExpense(
        expenseId: 'g',
        budgetId: 'december',
        title: 'Groceries and household supplies',
        amount: 1250,
        currency: 'INR',
        at: now,
      ),
    );
    await tester.pump();
    final reserved = slotHeight(tester);
    final below1 = below(tester);

    // The figures land (₹9,000 → ₹10,250, a digit longer): the reserve
    // holds the note, and nothing moves.
    await tester.pumpWidget(narrow(10250));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 40));
      expect(below(tester), below1);
    }
    const landed =
        'Groceries and household supplies ₹1,250 recorded. Spent is now '
        '₹10,250 and Free to spend ₹18,550. Today’s amount stays ₹868.18.';
    expect(find.text(landed), findsOneWidget);
    final b = bandOf(tester, landed);
    expect(reserved, greaterThanOrEqualTo(b.band));
    // The card hugs its text (10 dp padding above and below).
    expect(b.band, closeTo(b.text + 20, 0.01));

    // An edit takes the taller note away: the space does not shrink.
    await tester.pumpWidget(narrow(10200));
    await tester.pump();
    expect(find.textContaining('Groceries'), findsNothing);
    expect(slotHeight(tester), reserved);
    expect(below(tester), below1);
  });

  testWidgets('room to spare: the card hugs the landed note, the rest of the '
      'reserve is plain space', (tester) async {
    // At 300 dp the reserve's copy (every figure a digit longer) wraps to 7
    // lines; the landed note takes 6.
    await tester.pumpWidget(sized(300, 6000));
    RecordedExpenseSlot.record(dinner());
    await tester.pump();
    final reserved = slotHeight(tester);
    final below1 = below(tester);

    await tester.pumpWidget(sized(300, 6250));
    await tester.pumpAndSettle();
    expect(below(tester), below1);
    const landed =
        'Dinner ₹250 recorded. Spent is now ₹6,250 and Free to spend '
        '₹18,550. Today’s amount stays ₹868.18.';
    final b = bandOf(tester, landed);
    expect(b.band, closeTo(b.text + 20, 0.01));
    // The case under test: the reserve is a line taller than the note.
    expect(reserved, greaterThan(b.band + 10));
  });

  testWidgets('a short note ("Tea ₹20") hugs its text in a reserve set by '
      'the longer reference', (tester) async {
    await tester.pumpWidget(
      sized(300, 6000, message: (r) => 'Tea ₹20 recorded.'),
    );
    RecordedExpenseSlot.record(
      RecordedExpense(
        expenseId: 'tea',
        budgetId: 'december',
        title: 'Tea',
        amount: 20,
        currency: 'INR',
        at: now,
      ),
    );
    await tester.pump();
    final reserved = slotHeight(tester);
    final below1 = below(tester);

    await tester.pumpWidget(
      sized(300, 6020, message: (r) => 'Tea ₹20 recorded.'),
    );
    await tester.pumpAndSettle();
    expect(below(tester), below1);
    final b = bandOf(tester, 'Tea ₹20 recorded.');
    expect(b.band, closeTo(b.text + 20, 0.01));
    expect(reserved, greaterThan(b.band));
  });

  testWidgets('an edit or a delete says nothing', (tester) async {
    await tester.pumpWidget(note(6000));
    await tester.pumpWidget(note(6100));
    await tester.pumpAndSettle();
    expect(find.textContaining('recorded'), findsNothing);
    expect(slotHeight(tester), 0);
  });

  testWidgets('not when the amounts differ, it is stale, another budget, or '
      'the screen is hidden', (tester) async {
    await tester.pumpWidget(note(6000));
    RecordedExpenseSlot.record(dinner());
    await tester.pumpWidget(note(6400)); // ₹400 changed, not ₹250
    await tester.pump();
    expect(find.textContaining('recorded'), findsNothing);

    RecordedExpenseSlot.record(
      dinner(at: now.subtract(const Duration(seconds: 30))),
    );
    await tester.pumpWidget(note(6650));
    await tester.pump();
    expect(find.textContaining('recorded'), findsNothing);

    RecordedExpenseSlot.record(dinner(budgetId: 'personal'));
    await tester.pumpWidget(note(6900));
    await tester.pump();
    expect(find.textContaining('recorded'), findsNothing);

    // Hidden: nothing reserved, nothing said, the slot left for the screen
    // that is visible.
    await tester.pumpWidget(note(6900, visible: false));
    RecordedExpenseSlot.record(dinner());
    await tester.pump();
    expect(slotHeight(tester), 0);
    await tester.pumpWidget(note(7150, visible: false));
    await tester.pump();
    expect(find.textContaining('recorded'), findsNothing);
    expect(RecordedExpenseSlot.instance.value, isNotNull);
  });

  testWidgets('a stale or another budget\'s record reserves nothing', (
    tester,
  ) async {
    await tester.pumpWidget(note(6000));
    RecordedExpenseSlot.record(dinner(budgetId: 'personal'));
    await tester.pump();
    expect(slotHeight(tester), 0);
    RecordedExpenseSlot.record(
      dinner(at: now.subtract(const Duration(seconds: 30))),
    );
    await tester.pump();
    expect(slotHeight(tester), 0);
  });

  testWidgets('reduced motion: reserved the same, the note there at once', (
    tester,
  ) async {
    await tester.pumpWidget(note(6000, reduced: true));
    RecordedExpenseSlot.record(dinner());
    await tester.pump();
    expect(slotHeight(tester), greaterThan(0));
    await tester.pumpWidget(note(6250, reduced: true));
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: text('Dinner recorded, now 6250.0.'),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, 1);
  });

  testWidgets('the snackbars record nothing themselves (the bloc does, '
      'before the expenses bus fires)', (tester) async {
    final key = GlobalKey<ScaffoldMessengerState>();
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        scaffoldMessengerKey: key,
        home: const Scaffold(body: SizedBox()),
      ),
    );
    final at = DateTime(2026, 12, 9, 19, 45);
    final expense = ExpenseEntity(
      id: 'dinner',
      budgetId: 'december',
      amount: 250,
      categoryId: 'food',
      date: at,
      time: at,
      createdAt: at,
      updatedAt: at,
    );
    ExpenseUndo.offerAdded(
      key.currentState!,
      expense,
      title: 'Dinner',
      currency: 'INR',
    );
    expect(RecordedExpenseSlot.instance.value, isNull);
    ExpenseUndo.offer(
      key.currentState!,
      expense,
      title: 'Dinner',
      currency: 'INR',
    );
    expect(RecordedExpenseSlot.instance.value, isNull);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
