import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/usecases/rank_descriptions_by_use_usecase.dart';
import 'package:monivo/features/expenses/presentation/quick_add/add_description_field.dart';

const _food = ExpenseCategory(
  id: 'food',
  name: 'Food',
  icon: 'restaurant',
  colorHex: '#888888',
);
const _travel = ExpenseCategory(
  id: 'travel',
  name: 'Travel',
  icon: 'flight',
  colorHex: '#888888',
);
const _fuel = ExpenseCategory(
  id: 'fuel',
  name: 'Fuel',
  icon: 'local_gas_station',
  colorHex: '#888888',
);

const _past = [
  PastDescription('Lunch', 'food'),
  PastDescription('Auto', 'travel'),
  PastDescription('Petrol', 'fuel'),
  PastDescription('Dinner', 'food'),
  PastDescription('Dining out with Sam', 'food'),
];

/// The field over a category the test can tap "by hand".
class _Host extends StatefulWidget {
  final TextEditingController controller;
  final List<PastDescription> past;
  final bool loading;

  const _Host({
    required this.controller,
    this.past = _past,
    this.loading = false,
  });

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  String? category;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AddDescriptionField(
          controller: widget.controller,
          past: widget.past,
          loading: widget.loading,
          categories: const [_food, _travel, _fuel],
          categoryId: category,
          onCategory: (id) => setState(() => category = id),
        ),
        Text('category: ${category ?? 'none'}'),
        for (final c in const ['food', 'travel', 'fuel'])
          TextButton(
            key: Key('pick_$c'),
            onPressed: () => setState(() => category = c),
            child: Text('pick $c'),
          ),
      ],
    );
  }
}

void main() {
  late TextEditingController controller;
  setUp(() => controller = TextEditingController());
  tearDown(() => controller.dispose());

  Future<void> pump(
    WidgetTester tester, {
    List<PastDescription> past = _past,
    bool loading = false,
    bool settle = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: _Host(controller: controller, past: past, loading: loading),
          ),
        ),
      ),
    );
    // The loading shimmer never settles.
    settle
        ? await tester.pumpAndSettle()
        : await tester.pump(const Duration(milliseconds: 400));
  }

  String category(WidgetTester tester) => tester
      .widget<Text>(find.textContaining('category: '))
      .data!
      .substring('category: '.length);

  Future<void> typeWords(WidgetTester tester, String words) async {
    await tester.tap(find.byKey(const Key('quickAddNote')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('quickAddNote')), words);
    await tester.pumpAndSettle();
  }

  testWidgets('labelled on its border, with the placeholder', (tester) async {
    await pump(tester);
    expect(find.text('What was it?'), findsOneWidget);
    expect(find.textContaining('Description'), findsWidgets);
    expect(find.textContaining('(optional)'), findsOneWidget);
  });

  testWidgets('at rest, the three used most fill the box and the category '
      'with one tap', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('descriptionUsed_0')), findsOneWidget);
    expect(find.byKey(const Key('descriptionUsed_2')), findsOneWidget);
    expect(find.byKey(const Key('descriptionUsed_3')), findsNothing);

    await tester.tap(find.byKey(const Key('descriptionUsed_1')));
    await tester.pumpAndSettle();
    expect(controller.text, 'Auto');
    expect(category(tester), 'travel');
    expect(find.text('Travel, as last time'), findsOneWidget);
  });

  testWidgets('with none yet, a line says they will come; loading keeps '
      'the place', (tester) async {
    await pump(tester, past: const []);
    expect(
      find.text('Descriptions you use often will show here.'),
      findsOneWidget,
    );
    await pump(tester, loading: true, settle: false);
    expect(find.byKey(const Key('descriptionUsed_0')), findsNothing);
    expect(find.bySemanticsLabel('Loading descriptions used before'), findsOne);
  });

  testWidgets('typing opens the matches under the box; picking one closes '
      'the keyboard', (tester) async {
    await pump(tester);
    await typeWords(tester, 'Di');
    expect(find.byKey(const Key('descriptionSuggestion_0')), findsOneWidget);
    expect(find.byKey(const Key('descriptionSuggestion_1')), findsOneWidget);
    expect(find.byKey(const Key('descriptionSuggestion_2')), findsNothing);

    await tester.tap(find.byKey(const Key('descriptionSuggestion_1')));
    await tester.pumpAndSettle();
    expect(controller.text, 'Dining out with Sam');
    expect(category(tester), 'food');
    expect(
      tester.binding.focusManager.primaryFocus?.debugLabel,
      isNot('description'),
    );
  });

  testWidgets('a typed past description picks its category; changing the '
      'words away takes it back, and says so', (tester) async {
    await pump(tester);
    await typeWords(tester, 'Petrol');
    expect(category(tester), 'fuel');

    await tester.enterText(
      find.byKey(const Key('quickAddNote')),
      'Petrol pump',
    );
    await tester.pumpAndSettle();
    expect(category(tester), 'fuel', reason: 'same first word');

    await tester.enterText(find.byKey(const Key('quickAddNote')), 'Snacks');
    await tester.pumpAndSettle();
    expect(category(tester), 'none');
    expect(find.text('Fuel cleared: the words changed'), findsOneWidget);

    // The line stays while typing on.
    await tester.enterText(find.byKey(const Key('quickAddNote')), 'Snacks x');
    await tester.pumpAndSettle();
    expect(find.text('Fuel cleared: the words changed'), findsOneWidget);
  });

  testWidgets('a category tapped by hand is never changed; a clash offers '
      'the switch', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('pick_travel')));
    await tester.pump();
    await typeWords(tester, 'Petrol');
    expect(category(tester), 'travel');
    expect(find.text('Petrol is usually Fuel.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('descriptionSwitch')));
    await tester.pumpAndSettle();
    expect(category(tester), 'fuel');
  });

  testWidgets('text the screen sets chooses no category', (tester) async {
    await pump(tester);
    controller.text = 'Lunch';
    await tester.pumpAndSettle();
    expect(category(tester), 'none');
  });

  testWidgets('arrow keys move through the list, Enter takes one, Escape '
      'closes it', (tester) async {
    await pump(tester);
    await typeWords(tester, 'Di');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(controller.text, 'Dining out with Sam');

    await typeWords(tester, 'D');
    expect(find.byKey(const Key('descriptionSuggestion_0')), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('descriptionSuggestion_0')), findsNothing);
  });

  testWidgets('when Back hides the keyboard, the box lets go of focus', (
    tester,
  ) async {
    // Inside the Scaffold, which takes the keyboard out for its body; the
    // sheet sits above it and sees the keyboard.
    Widget app(double keyboard) => MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(viewInsets: EdgeInsets.only(bottom: keyboard)),
            child: SingleChildScrollView(child: _Host(controller: controller)),
          ),
        ),
      ),
    );
    await tester.pumpWidget(app(0));
    await tester.tap(find.byKey(const Key('quickAddNote')));
    await tester.pumpWidget(app(300));
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('quickAddNote'));
    bool focused() => tester.widget<TextField>(field).focusNode!.hasFocus;
    expect(focused(), isTrue);

    await tester.pumpWidget(app(0));
    await tester.pumpAndSettle();
    expect(focused(), isFalse);
  });

  testWidgets('Clear empties the box', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('descriptionUsed_0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('descriptionClear')));
    await tester.pumpAndSettle();
    expect(controller.text, isEmpty);
    expect(category(tester), 'none');
    expect(find.text('Food cleared with the description'), findsOneWidget);
  });

  testWidgets('says how many characters are left near the limit', (
    tester,
  ) async {
    await pump(tester);
    await typeWords(tester, 'x' * 460);
    expect(find.text('40 characters left'), findsOneWidget);
  });
}
