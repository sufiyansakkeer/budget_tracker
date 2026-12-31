import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/category_icons/category_glyph.dart';
import 'package:monivo/core/database/default_categories.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/categories/domain/entities/category_catalog.dart';
import 'package:monivo/features/categories/domain/usecases/archive_category_usecase.dart';
import 'package:monivo/features/categories/domain/usecases/delete_category_usecase.dart';
import 'package:monivo/features/categories/domain/usecases/load_categories_usecase.dart';
import 'package:monivo/features/categories/domain/usecases/save_category_usecase.dart';
import 'package:monivo/features/categories/presentation/bloc/category_bloc.dart';
import 'package:monivo/features/categories/presentation/pages/category_management_screen.dart';
import 'package:monivo/features/categories/presentation/widgets/category_form_sheet.dart';
import 'package:monivo/features/categories/presentation/widgets/category_ink_row.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';

import '../../domain/usecases/category_usecases_test.dart'
    show FakeCategoryRepository, cat;

void main() {
  group('CategoryFormSheet', () {
    /// Opens the sheet and returns a getter for the value it popped with.
    Future<CategorySheetResult? Function()> openSheet(
      WidgetTester tester, {
      ExpenseCategory? category,
      List<ExpenseCategory> existing = const [],
      int? usage,
    }) async {
      CategorySheetResult? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await CategoryFormSheet.show(
                    context,
                    category: category,
                    existing: existing,
                    usage: usage,
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return () => result;
    }

    Future<void> tapSave(WidgetTester tester) async {
      final save = find.byKey(const Key('saveCategoryButton'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
    }

    testWidgets('UX-066: icon choices are announced by name', (tester) async {
      await openSheet(tester);

      final semantics = tester.getSemantics(
        find.byKey(const Key('categoryIcon_local_grocery_store')),
      );
      expect(semantics.label, 'Groceries');
    });

    testWidgets('shows inline error for an empty name', (tester) async {
      await openSheet(tester);
      await tapSave(tester);
      expect(find.text('Name cannot be empty'), findsOneWidget);
      expect(find.byType(CategoryFormSheet), findsOneWidget);
    });

    testWidgets('shows inline error for a duplicate name', (tester) async {
      await openSheet(tester, existing: [cat('food', name: 'Food')]);
      await tester.enterText(
        find.byKey(const Key('categoryNameField')),
        'food',
      );
      await tester.pumpAndSettle();
      await tapSave(tester);
      expect(
        find.text('A category with this name already exists'),
        findsOneWidget,
      );
    });

    testWidgets('returns the draft with the chosen icon, no colour asked', (
      tester,
    ) async {
      final result = await openSheet(tester);

      await tester.enterText(
        find.byKey(const Key('categoryNameField')),
        ' Gym ',
      );
      final icon = find.byKey(const Key('categoryIcon_fitness_center'));
      await tester.ensureVisible(icon);
      await tester.tap(icon);
      await tester.pumpAndSettle();
      // Colour is never asked for (spec: categories are ink).
      expect(find.textContaining('Colour'), findsNothing);

      await tapSave(tester);

      final draft = result() as CategoryDraft?;
      expect(draft, isNotNull);
      expect(draft!.id, isNull);
      expect(draft.name, 'Gym');
      expect(draft.icon, 'fitness_center');
      expect(draft.colorHex, fallbackCategoryColorHex);
    });

    testWidgets('every icon once: the ones that fit the name, then kinds', (
      tester,
    ) async {
      await openSheet(tester);
      await tester.enterText(
        find.byKey(const Key('categoryNameField')),
        'Commute',
      );
      await tester.pumpAndSettle();
      for (final name in CategoryCatalog.iconNames) {
        expect(
          find.byKey(Key('categoryIcon_$name')),
          findsOneWidget,
          reason: name,
        );
      }
      expect(find.text('Fits “Commute”'), findsOneWidget);
      expect(find.text('Getting around'), findsOneWidget);
      // The fits lead, best first: a journey, then the rides.
      double x(String key) =>
          tester.getTopLeft(find.byKey(Key('categoryIcon_$key'))).dx;
      double y(String key) =>
          tester.getTopLeft(find.byKey(Key('categoryIcon_$key'))).dy;
      final fits = [
        'route',
        'auto_rickshaw',
        'directions_car',
        'directions_bus',
      ];
      for (final key in fits) {
        expect(y(key), y('route'), reason: key);
      }
      expect(x('route'), lessThan(x('auto_rickshaw')));
      expect(x('directions_car'), lessThan(x('directions_bus')));
      expect(y('train'), greaterThan(y('route')));
    });

    testWidgets('the first letter stands in until an icon is chosen', (
      tester,
    ) async {
      final result = await openSheet(tester);
      expect(
        find.text('Type a name and icons that fit it come first.'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const Key('categoryNameField')),
        'zumba class',
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('categoryIconPreview')),
          matching: find.text('Z'),
        ),
        findsOneWidget,
      );
      expect(
        find.text('Until you choose an icon, it shows the first letter.'),
        findsOneWidget,
      );
      // Nothing is chosen for the person.
      expect(find.textContaining('Fits'), findsNothing);
      await tapSave(tester);
      final draft = result() as CategoryDraft?;
      expect(draft!.icon, CategoryCatalog.noIcon);
    });

    testWidgets('choosing an icon says so and draws it in the preview', (
      tester,
    ) async {
      await openSheet(tester);
      await tester.enterText(
        find.byKey(const Key('categoryNameField')),
        'Commute',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('categoryIcon_auto_rickshaw')));
      await tester.pumpAndSettle();
      expect(
        find.text('Auto-rickshaw chosen. Pick another to change it.'),
        findsOneWidget,
      );
      expect(
        tester
            .getSemantics(find.byKey(const Key('categoryIcon_auto_rickshaw')))
            .hasFlag(SemanticsFlag.isChecked),
        isTrue,
      );
    });

    testWidgets('one tab stop; arrow keys move along the group and check', (
      tester,
    ) async {
      await openSheet(tester);
      FocusNode node(String key) => tester
          .widget<Focus>(
            find
                .descendant(
                  of: find.byKey(Key('categoryIcon_$key')),
                  matching: find.byType(Focus),
                )
                .first,
          )
          .focusNode!;
      final traversable = [
        for (final key in CategoryCatalog.iconNames)
          if (!node(key).skipTraversal) key,
      ];
      expect(traversable, ['route']);

      node('route').requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(node('auto_rickshaw').hasPrimaryFocus, isTrue);
      expect(
        find.text('Auto-rickshaw chosen. Pick another to change it.'),
        findsOneWidget,
      );
      // The checked icon is now the group's one tab stop.
      expect(
        [
          for (final key in CategoryCatalog.iconNames)
            if (!node(key).skipTraversal) key,
        ],
        ['auto_rickshaw'],
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pumpAndSettle();
      expect(node('category').hasPrimaryFocus, isTrue);
    });

    testWidgets('Find narrows to icons by name or by the words they fit', (
      tester,
    ) async {
      await openSheet(tester);
      final findField = find.byKey(const Key('categoryIconFind'));
      await tester.ensureVisible(findField);
      await tester.enterText(findField, 'gym');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('categoryIcon_fitness_center')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('categoryIcon_pets')), findsNothing);
      expect(find.text('1 of 45'), findsOneWidget);

      await tester.enterText(findField, 'xyzzy');
      await tester.pumpAndSettle();
      expect(find.text('No icon for “xyzzy”'), findsOneWidget);
    });

    test('every catalogue icon is drawn, and in exactly one kind', () {
      final grouped = [
        for (final (_, names) in CategoryCatalog.iconKinds) ...names,
      ];
      expect(grouped.toSet().length, grouped.length);
      expect(grouped.toSet(), CategoryCatalog.iconNames.toSet());
      for (final name in CategoryCatalog.iconNames) {
        expect(CategoryIcon.has(name), isTrue, reason: name);
      }
      expect(CategoryIcon.keys.toSet(), CategoryCatalog.iconNames.toSet());
    });

    testWidgets('editing pre-fills, keeps the id and the stored colour', (
      tester,
    ) async {
      final result = await openSheet(
        tester,
        category: cat('food', name: 'Food'),
      );
      expect(find.text('Edit category'), findsOneWidget);
      // A built-in is never deleted: its way out is Archive, said once.
      expect(find.text('Archive Food'), findsOneWidget);
      expect(find.textContaining('Delete'), findsNothing);
      await tapSave(tester);
      final draft = result() as CategoryDraft;
      expect(draft.id, 'food');
      expect(draft.name, 'Food');
      expect(draft.colorHex, cat('food', name: 'Food').colorHex);
    });

    testWidgets('a custom category no expense uses offers Delete', (
      tester,
    ) async {
      final result = await openSheet(
        tester,
        category: cat('c', name: 'Coffee', isSystem: false),
        usage: 0,
      );
      expect(find.text('Archive Coffee'), findsNothing);
      final delete = find.text('Delete Coffee');
      await tester.ensureVisible(delete);
      await tester.tap(delete);
      await tester.pumpAndSettle();
      expect(result(), isA<CategoryDeleteRequest>());
    });

    testWidgets('a used custom category offers Archive and says why', (
      tester,
    ) async {
      final result = await openSheet(
        tester,
        category: cat('c', name: 'Coffee', isSystem: false),
        usage: 4,
      );
      expect(
        find.textContaining('Coffee has 4 expenses, so it can’t be deleted.'),
        findsOneWidget,
      );
      final archive = find.text('Archive Coffee');
      await tester.ensureVisible(archive);
      await tester.tap(archive);
      await tester.pumpAndSettle();
      expect(result(), isA<CategoryArchiveRequest>());
    });

    group('closing without saving', () {
      // The sheet's own handle: dragging it down always moves the sheet,
      // even when the content scrolls.
      Finder handle() => find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_DragHandle',
      );

      Future<void> swipeDown(WidgetTester tester) async {
        await tester.fling(handle(), const Offset(0, 400), 2000);
        await tester.pumpAndSettle();
      }

      Future<void> typeName(WidgetTester tester, String name) async {
        await tester.enterText(
          find.byKey(const Key('categoryNameField')),
          name,
        );
        await tester.pump();
      }

      Future<void> tapArchive(WidgetTester tester) async {
        final archive = find.text('Archive Coffee');
        await tester.ensureVisible(archive);
        await tester.tap(archive);
        await tester.pumpAndSettle();
      }

      testWidgets('Archive with a rename typed asks first, and Keep editing '
          'keeps the name', (tester) async {
        final result = await openSheet(
          tester,
          category: cat('c', name: 'Coffee', isSystem: false),
          usage: 4,
        );
        await typeName(tester, 'Coffee and tea');

        await tapArchive(tester);
        expect(find.text('Archive without saving?'), findsOneWidget);
        expect(
          find.text('Coffee will be archived under its old name.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        expect(find.byType(CategoryFormSheet), findsOneWidget);
        expect(find.widgetWithText(TextField, 'Coffee and tea'), findsOne);
        expect(result(), isNull);

        await tapArchive(tester);
        await tester.tap(find.widgetWithText(FilledButton, 'Archive'));
        await tester.pumpAndSettle();
        expect(result(), isA<CategoryArchiveRequest>());
      });

      testWidgets('an icon-only change is named as the icon', (tester) async {
        await openSheet(
          tester,
          category: cat('c', name: 'Coffee', isSystem: false),
          usage: 4,
        );
        final icon = find.byKey(const Key('categoryIcon_fitness_center'));
        await tester.ensureVisible(icon);
        await tester.tap(icon);
        await tester.pumpAndSettle();

        await tapArchive(tester);
        expect(
          find.text('Coffee will be archived under its old icon.'),
          findsOneWidget,
        );
      });

      testWidgets('with nothing changed, Archive is one tap', (tester) async {
        final result = await openSheet(
          tester,
          category: cat('c', name: 'Coffee', isSystem: false),
          usage: 4,
        );
        await tapArchive(tester);
        expect(find.text('Archive without saving?'), findsNothing);
        expect(result(), isA<CategoryArchiveRequest>());
      });

      testWidgets('Delete with unsaved changes carries them to its one '
          'question', (tester) async {
        final result = await openSheet(
          tester,
          category: cat('c', name: 'Coffee', isSystem: false),
          usage: 0,
        );
        await typeName(tester, 'Coffee beans');
        final delete = find.text('Delete Coffee');
        await tester.ensureVisible(delete);
        await tester.tap(delete);
        await tester.pumpAndSettle();
        final request = result() as CategoryDeleteRequest;
        expect(request.discardsChanges, isTrue);
      });

      testWidgets('an untouched sheet swipes away at once', (tester) async {
        await openSheet(tester);
        await swipeDown(tester);
        expect(find.byType(CategoryFormSheet), findsNothing);
        expect(find.text('Discard this category?'), findsNothing);
      });

      testWidgets('a swipe with a name typed asks first; keep editing '
          'brings the sheet back as it was', (tester) async {
        final result = await openSheet(tester);
        await typeName(tester, 'Gym');

        await swipeDown(tester);
        expect(find.text('Discard this category?'), findsOneWidget);
        expect(
          find.text("What you entered hasn't been saved."),
          findsOneWidget,
        );

        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        expect(find.byType(CategoryFormSheet), findsOneWidget);
        expect(
          find.widgetWithText(TextField, 'Gym').hitTestable(),
          findsOneWidget,
        );

        await swipeDown(tester);
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();
        expect(find.byType(CategoryFormSheet), findsNothing);
        expect(result(), isNull);
      });

      testWidgets('back and a tap outside ask too', (tester) async {
        await openSheet(tester);
        await typeName(tester, 'Gym');

        expect(await tester.binding.handlePopRoute(), isTrue);
        await tester.pumpAndSettle();
        expect(find.text('Discard this category?'), findsOneWidget);
        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(find.text('Discard this category?'), findsOneWidget);
      });

      testWidgets('an unchanged edit closes at once; a changed one asks', (
        tester,
      ) async {
        await openSheet(tester, category: cat('food', name: 'Food'));
        await swipeDown(tester);
        expect(find.byType(CategoryFormSheet), findsNothing);

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        final icon = find.byKey(const Key('categoryIcon_fitness_center'));
        await tester.ensureVisible(icon);
        await tester.tap(icon);
        await tester.pumpAndSettle();
        await swipeDown(tester);
        expect(find.text('Discard changes?'), findsOneWidget);
        expect(find.text("Your changes haven't been saved."), findsOneWidget);
      });
    });
  });

  group('CategoryManagementScreen', () {
    late FakeCategoryRepository repo;

    setUp(() {
      repo = FakeCategoryRepository();
      repo.store['food'] = cat('food', name: 'Food');
      repo.store['custom'] = cat('custom', name: 'Coffee', isSystem: false);
      repo.store['old'] = cat('old', name: 'Old', isArchived: true);
    });

    Widget harness() => MaterialApp(
      theme: AppTheme.lightTheme,
      home: BlocProvider(
        create: (_) => CategoryBloc(
          loadCategories: LoadCategoriesUseCase(repository: repo),
          saveCategory: SaveCategoryUseCase(
            repository: repo,
            idGenerator: () => 'n1',
          ),
          archiveCategory: ArchiveCategoryUseCase(repository: repo),
          deleteCategory: DeleteCategoryUseCase(repository: repo),
        ),
        child: const CategoryManagementScreen(),
      ),
    );

    testWidgets('lists available and archived categories in ink', (
      tester,
    ) async {
      await tester.pumpWidget(harness());
      await tester.pumpAndSettle();

      expect(find.text('Available'), findsOneWidget);
      expect(find.text('Archived'), findsOneWidget);
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Coffee'), findsOneWidget);
      expect(find.text('Old'), findsOneWidget);
      // Only a category the person made is tagged; no ⋮ menus.
      expect(find.text('Custom'), findsOneWidget);
      expect(find.byType(PopupMenuButton<Object>), findsNothing);
      expect(find.byKey(const Key('restore_old')), findsOneWidget);
    });

    testWidgets('archive from the sheet moves the row and offers Undo', (
      tester,
    ) async {
      repo.usage['custom'] = 3;
      await tester.pumpWidget(harness());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('category_row_custom')));
      await tester.pumpAndSettle();
      final archive = find.text('Archive Coffee');
      await tester.ensureVisible(archive);
      await tester.tap(archive);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(repo.store['custom']!.isArchived, isTrue);
      expect(find.text('Coffee archived'), findsOneWidget);
      expect(find.byKey(const Key('restore_custom')), findsOneWidget);

      await tester.tap(find.byKey(const Key('undoAddAction')));
      await tester.pumpAndSettle();
      expect(repo.store['custom']!.isArchived, isFalse);
    });

    testWidgets('delete of an unused custom category asks first', (
      tester,
    ) async {
      await tester.pumpWidget(harness());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('category_row_custom')));
      await tester.pumpAndSettle();
      final delete = find.text('Delete Coffee');
      await tester.ensureVisible(delete);
      await tester.tap(delete);
      await tester.pumpAndSettle();
      expect(find.text('Delete Coffee?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Coffee'), findsNothing);
      expect(find.text('Category deleted'), findsOneWidget);
    });

    testWidgets('a delete with unsaved edits says they go with it', (
      tester,
    ) async {
      await tester.pumpWidget(harness());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('category_row_custom')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('categoryNameField')),
        'Coffee beans',
      );
      await tester.pump();
      final delete = find.text('Delete Coffee');
      await tester.ensureVisible(delete);
      await tester.tap(delete);
      await tester.pumpAndSettle();

      expect(find.text('Delete Coffee?'), findsOneWidget);
      expect(
        find.textContaining('Your unsaved changes go with it.'),
        findsOneWidget,
      );
    });

    testWidgets('each available row ends in a pencil and opens its own edit '
        'sheet; archived rows keep Unarchive', (tester) async {
      final handle = tester.ensureSemantics();
      repo.usage['food'] = 4;
      await tester.pumpWidget(harness());
      await tester.pumpAndSettle();

      // No sentence above the list: the pencil says what a tap does.
      expect(find.textContaining('Tap a category'), findsNothing);
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
      Finder pencil(String id) => find.descendant(
        of: find.byKey(Key('category_row_$id')),
        matching: find.byKey(const Key('categoryEditMark')),
      );
      expect(pencil('food'), findsOneWidget);
      expect(pencil('custom'), findsOneWidget);
      expect(pencil('old'), findsNothing);
      expect(find.byKey(const Key('restore_old')), findsOneWidget);

      // Said in words: the row, then what the tap does.
      final food = tester
          .getSemantics(find.byKey(const Key('category_row_food')))
          .getSemanticsData();
      expect(food.label, 'Food, used by 4 expenses');
      expect(food.hint, 'Edit name and icon');

      await tester.tap(pencil('custom'));
      await tester.pumpAndSettle();
      expect(find.text('Edit category'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('categoryNameField')))
            .controller!
            .text,
        'Coffee',
      );
      // The name field says whose name it is.
      expect(find.bySemanticsLabel(RegExp('Name of Coffee')), findsOneWidget);
      handle.dispose();
    });

    testWidgets('every row says how many expenses use it', (tester) async {
      repo.usage['custom'] = 3;
      repo.usage['food'] = 1;
      await tester.pumpWidget(harness());
      await tester.pumpAndSettle();

      expect(find.text('Used by 3 expenses'), findsOneWidget);
      expect(find.text('Used by 1 expense'), findsOneWidget);
      expect(find.text('Not used yet'), findsOneWidget);
    });

    testWidgets('Unarchive brings an archived category back, by name', (
      tester,
    ) async {
      await tester.pumpWidget(harness());
      await tester.pumpAndSettle();
      // "Restore" is kept for backups.
      expect(find.text('Restore'), findsNothing);
      final unarchive = find.byKey(const Key('restore_old'));
      expect(
        find.descendant(of: unarchive, matching: find.text('Unarchive')),
        findsOneWidget,
      );
      await tester.tap(unarchive);
      await tester.pumpAndSettle();
      expect(repo.store['old']!.isArchived, isFalse);
      expect(
        find.text('${repo.store['old']!.name} unarchived'),
        findsOneWidget,
      );
    });

    group('a row moving between the lists', () {
      Finder row(String id) => find.byKey(Key('category_row_$id'));

      double opacityOf(WidgetTester tester, Finder finder) => tester
          .widget<FadeTransition>(
            find
                .ancestor(of: finder, matching: find.byType(FadeTransition))
                .first,
          )
          .opacity
          .value;

      /// The counts at the end of [title]'s heading, old and new while they
      /// cross-fade.
      List<String> counts(WidgetTester tester, String title) => [
        for (final text in tester.widgetList<Text>(
          find.descendant(
            of: find.ancestor(of: find.text(title), matching: find.byType(Row)),
            matching: find.byType(Text),
          ),
        ))
          if (text.data != title) text.data!,
      ];

      testWidgets('fades out, the lists close and open, it fades in', (
        tester,
      ) async {
        await tester.pumpWidget(harness());
        await tester.pumpAndSettle();
        expect(counts(tester, 'Available'), ['2']);

        await tester.tap(find.byKey(const Key('restore_old')));
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 60));

        // Fading out where it was, out of reach; the counts cross-fade.
        expect(repo.store['old']!.isArchived, isFalse);
        expect(tester.widget(row('old')), isA<Row>());
        expect(opacityOf(tester, row('old')), inExclusiveRange(0, 1));
        expect(counts(tester, 'Available'), unorderedEquals(['2', '3']));

        // Then it fades in under Available as Archived closes.
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 60));
        expect(tester.widget(row('old')), isA<CategoryInkRow>());
        expect(opacityOf(tester, row('old')), inExclusiveRange(0, 1));
        expect(find.text('Archived'), findsNothing);
        expect(find.byKey(const Key('restore_old')), findsNothing);

        await tester.pumpAndSettle();
        expect(opacityOf(tester, row('old')), 1);
        expect(counts(tester, 'Available'), ['3']);
      });

      testWidgets('Archived fades in with its first row', (tester) async {
        repo.store.remove('old');
        repo.usage['custom'] = 3;
        await tester.pumpWidget(harness());
        await tester.pumpAndSettle();
        expect(find.text('Archived'), findsNothing);

        await tester.tap(row('custom'));
        await tester.pumpAndSettle();
        final archive = find.text('Archive Coffee');
        await tester.ensureVisible(archive);
        await tester.tap(archive);
        await tester.pump();
        await tester.pump();
        // The sheet drops while the row fades out where it was.
        await tester.pump(const Duration(milliseconds: 100));
        expect(repo.store['custom']!.isArchived, isTrue);
        expect(find.text('Archived'), findsNothing);

        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 60));
        expect(find.text('Archived'), findsOneWidget);
        expect(
          opacityOf(tester, find.text('Archived')),
          inExclusiveRange(0, 1),
        );
        expect(opacityOf(tester, row('custom')), inExclusiveRange(0, 1));

        await tester.pump(const Duration(milliseconds: 200));
        expect(opacityOf(tester, find.text('Archived')), 1);
        expect(opacityOf(tester, row('custom')), 1);
        expect(find.byKey(const Key('restore_custom')), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('with reduced motion it moves at once', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await tester.pumpWidget(harness());
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('restore_old')));
        await tester.pump();
        await tester.pump();

        expect(tester.widget(row('old')), isA<CategoryInkRow>());
        expect(opacityOf(tester, row('old')), 1);
        expect(find.text('Archived'), findsNothing);
        expect(counts(tester, 'Available'), ['3']);
        await tester.pump(const Duration(seconds: 5));
      });
    });

    group('a category just added', () {
      Finder row(String id) => find.byKey(Key('category_row_$id'));
      double opacityOf(WidgetTester tester, Finder finder) => tester
          .widget<FadeTransition>(
            find
                .ancestor(of: finder, matching: find.byType(FadeTransition))
                .first,
          )
          .opacity
          .value;

      /// Twenty-odd categories, more than fit on screen.
      void fill() {
        for (var i = 0; i < 24; i++) {
          final name = String.fromCharCode(65 + i);
          repo.store['l$i'] = cat('l$i', name: '$name$name');
        }
      }

      Future<void> add(WidgetTester tester, String name) async {
        await tester.tap(find.text('New category'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('categoryNameField')),
          name,
        );
        await tester.pump();
        final save = find.byKey(const Key('saveCategoryButton'));
        await tester.ensureVisible(save);
        await tester.pumpAndSettle();
        await tester.tap(save);
        await tester.pump();
        await tester.pump();
      }

      testWidgets('waits for the sheet, then fades in as the rows below '
          'glide', (tester) async {
        await tester.pumpWidget(harness());
        await tester.pumpAndSettle();
        final food = tester.getTopLeft(row('food')).dy;
        await add(tester, 'Dance');
        await tester.pump(const Duration(milliseconds: 100));
        expect(repo.store, contains('n1'));
        expect(row('n1'), findsNothing, reason: 'the sheet is still dropping');

        await tester.pump(const Duration(milliseconds: 60));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        // Food is still near its old place, on its way down.
        final end = tester.getTopLeft(row('food')).dy;
        expect(end, inExclusiveRange(food, food + 48));
        await tester.pump(const Duration(milliseconds: 80));
        expect(opacityOf(tester, row('n1')), inExclusiveRange(0, 1));

        await tester.pump(const Duration(milliseconds: 300));
        expect(opacityOf(tester, row('n1')), 1);
        expect(
          tester.getTopLeft(row('food')).dy,
          closeTo(tester.getBottomLeft(row('n1')).dy, 1),
        );
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('out of sight, the list scrolls to it, clear of the notice', (
        tester,
      ) async {
        fill();
        await tester.pumpWidget(harness());
        await tester.pumpAndSettle();
        await add(tester, 'Xylophone');
        await tester.pump(const Duration(milliseconds: 200));
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        final at = tester.getRect(row('n1'));
        expect(at.top, greaterThan(56));
        expect(at.bottom, lessThan(600 - 60));
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('in sight, the list stays where it is', (tester) async {
        fill();
        await tester.pumpWidget(harness());
        await tester.pumpAndSettle();
        await add(tester, 'Aardvark');
        await tester.pump(const Duration(milliseconds: 600));
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        expect(position.pixels, 0);
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('reduced motion: in its place and in sight at once', (
        tester,
      ) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        fill();
        await tester.pumpWidget(harness());
        await tester.pumpAndSettle();
        await add(tester, 'Xylophone');
        await tester.pump();
        expect(opacityOf(tester, row('n1')), 1);
        expect(tester.getRect(row('n1')).bottom, lessThan(600));
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('the page left while the sheet drops: nothing throws', (
        tester,
      ) async {
        await tester.pumpWidget(harness());
        await tester.pumpAndSettle();
        await add(tester, 'Dance');
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(repo.store, contains('n1'));
      });
    });

    testWidgets('an error uses the default snackbar', (tester) async {
      await tester.pumpWidget(harness());
      await tester.pumpAndSettle();
      repo.failNext = true;
      await tester.tap(find.byKey(const Key('category_row_food')));
      await tester.pumpAndSettle();
      final archive = find.text('Archive Food');
      await tester.ensureVisible(archive);
      await tester.tap(archive);
      await tester.pumpAndSettle();

      final bar = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(bar.backgroundColor, isNull);
    });

    testWidgets('New category opens the sheet with the name focused', (
      tester,
    ) async {
      await tester.pumpWidget(harness());
      await tester.pumpAndSettle();
      await tester.tap(find.text('New category'));
      await tester.pumpAndSettle();
      expect(find.byType(CategoryFormSheet), findsOneWidget);
      expect(find.byKey(const Key('categoryNameField')), findsOneWidget);
    });
  });
}
