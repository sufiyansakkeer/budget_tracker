import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/outside/domain/get_outside_snapshot_usecase.dart';
import 'package:monivo/features/outside/domain/outside_snapshot.dart';
import 'package:monivo/features/outside/domain/typed_expense_parser.dart';
import 'package:monivo/features/outside/notification/today_post.dart';

import 'outside_world.dart';

/// What the today notification says and offers in every state of
/// notification B (screens/notification.js), on the contract's world:
/// Wed 9 Dec, December ₹868.18 a day, ₹300 spent (₹568.18 left), Record
/// again Auto to office ₹120, Lunch ₹120 (on Ravi’s canteen tab), Chai and
/// samosa ₹60.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OutsideWorld world;
  setUp(() async => world = await OutsideWorld.create());
  tearDown(() => world.dispose());

  Future<OutsideSnapshot> snapshot() =>
      world.getIt<GetOutsideSnapshotUseCase>()(now: OutsideWorld.now);

  OutsideSnapshot copy(
    OutsideSnapshot s, {
    bool? locked,
    bool? several,
    List<OutsideItem>? items,
  }) => OutsideSnapshot(
    now: s.now,
    day: s.day,
    state: s.state,
    today: s.today,
    budgetName: s.budgetName,
    budgetStart: s.budgetStart,
    budgetEnd: s.budgetEnd,
    items: items ?? s.items,
    tomorrow: s.tomorrow,
    locked: locked ?? s.locked,
    textScale: s.textScale,
    severalRunning: several ?? s.severalRunning,
  );

  final at = OutsideWorld.now;
  TodayRecorded lunch({int today = 1}) => TodayRecorded(
    at: at,
    expenseId: 'e-lunch',
    title: 'Lunch',
    amount: 120,
    category: 'Food',
    tab: "Ravi's canteen",
    slot: 1,
    today: today,
  );

  TodayPost android(OutsideSnapshot s, [TodayResult? r]) =>
      TodayPostBuilder.build(s, result: r, nonce: 'n1', ios: false);
  TodayPost ios(OutsideSnapshot s, [TodayResult? r]) =>
      TodayPostBuilder.build(s, result: r, nonce: 'n1', ios: true);

  List<String> titles(TodayPost p) => [for (final a in p.actions) a.title];
  List<String> ids(TodayPost p) => [for (final a in p.actions) a.id];

  group('normal (re-posted: the figure and one line)', () {
    test('Android: B’s plain template, the first usual amount first, then '
        'New', () async {
      final p = android(await snapshot());
      expect(p.title, '₹568.18 left today');
      expect(p.body, 'December · ₹300 spent of ₹868.18.');
      expect(titles(p), ['₹120 Auto to office', 'New']);
      expect(ids(p), ['ra0', 'new']);
      expect(p.actions.last.kind, TodayActionKind.input);
      expect(p.actions.first.kind, TodayActionKind.background);
    });

    test(
      'iOS: the three with their amounts, then New expense (4 at most)',
      () async {
        final p = ios(await snapshot());
        expect(titles(p), [
          'Auto to office ₹120',
          'Lunch ₹120',
          'Chai and samosa ₹60',
          'New expense',
        ]);
        expect(p.category!.id, 'monivo.p.n1');
        final typed = p.category!.toMap()['actions'] as List;
        expect((typed.last as Map)['type'], 'text');
        expect((typed.last as Map)['placeholder'], 'Amount, then what');
      },
    );

    test('the payload carries what the post showed, in pick’s order', () async {
      final p = android(await snapshot());
      final back = TodayPayload.decode(p.payload.encode())!;
      expect(back.nonce, 'n1');
      expect(back.day, OutsideWorld.today);
      expect(back.currency, 'INR');
      expect(back.items.map((i) => i.title), [
        'Auto to office',
        'Lunch',
        'Chai and samosa',
      ]);
      final lunch = back.items[1];
      expect(lunch.slot, 1);
      expect(lunch.tabId, OutsideWorld.tabId);
      expect(lunch.tabName, "Ravi's canteen");
      expect(lunch.categoryName, 'Food');
      expect(lunch.today, 1);
      expect(TodayPayload.decode('morning'), isNull);
      expect(TodayPayload.decode('{"k":"other"}'), isNull);
    });

    test('nothing spent yet', () async {
      await world.dispose();
      world = await OutsideWorld.create(withToday: false);
      final p = android(await snapshot());
      expect(p.title, '₹868.18 left today');
      expect(p.body, 'December · nothing spent yet.');
    });
  });

  group('recorded, with Undo', () {
    test('Android: one clause naming the tab; Undo first, then New', () async {
      final p = android(await snapshot(), lunch());
      expect(p.body, 'Lunch ₹120 added, on Ravi’s canteen tab.');
      expect(titles(p), ['Undo', 'New']);
      final back = TodayPayload.decode(p.payload.encode())!;
      expect(back.undo!.id, 'e-lunch');
      expect(back.undo!.amount, 120);
    });

    test('iOS: Undo takes the third purchase’s place, the tapped one reads '
        '“again”, New expense stays', () async {
      final p = ios(await snapshot(), lunch());
      expect(titles(p), [
        'Undo',
        'Auto to office ₹120',
        'Lunch again ₹120',
        'New expense',
      ]);
      expect(p.body, endsWith('Press and hold to undo.'));
    });

    test('Lunch again: the second tap today', () async {
      final p = android(await snapshot(), lunch(today: 2));
      expect(p.body, 'Lunch ₹120 added again (2 today).');
    });

    test('without a tab: in its category', () async {
      final p = android(
        await snapshot(),
        TodayRecorded(
          at: at,
          expenseId: 'e',
          title: 'Auto to office',
          amount: 120,
          category: 'Travel',
          slot: 0,
        ),
      );
      expect(p.body, 'Auto to office ₹120 added, in Travel.');
    });

    test('undone: what was removed, then the day', () async {
      final p = android(
        await snapshot(),
        TodayUndone(at: at, title: 'Lunch', amount: 120),
      );
      expect(p.body, 'Lunch ₹120 removed. December · ₹300 spent of ₹868.18.');
      expect(titles(p), ['₹120 Auto to office', 'New']);
    });

    test('failed: nothing changed, and it says so', () async {
      final p = android(await snapshot(), TodayFailed(at: at, title: 'Lunch'));
      expect(
        p.body,
        'Couldn’t record Lunch. Try again. December · ₹300 spent of '
        '₹868.18.',
      );
    });

    test('two budgets: the save says where it went', () async {
      final p = android(copy(await snapshot(), several: true), lunch());
      expect(p.title, 'December: ₹568.18 left today');
      expect(p.body, 'Lunch ₹120 added to December, on Ravi’s canteen tab.');
    });

    test('the result lasts about ten minutes, on its day', () {
      final r = lunch();
      expect(r.liveAt(at), isTrue);
      expect(r.liveAt(at.add(const Duration(minutes: 9))), isTrue);
      expect(r.liveAt(at.add(TodayResult.window)), isFalse);
      expect(r.liveAt(at.subtract(const Duration(minutes: 1))), isFalse);
      final back = TodayResult.fromMap(r.toMap())! as TodayRecorded;
      expect(back.expenseId, 'e-lunch');
      expect(back.tab, "Ravi's canteen");
      expect(back.slot, 1);
    });
  });

  group('over today', () {
    test('“₹131.82 over today”, tomorrow’s amount; the rows stay', () async {
      await world.spend('t-dinner', 700, 'food', 'Dinner out', day: 9);
      final s = await snapshot();
      final p = android(
        s,
        TodayRecorded(
          at: at,
          expenseId: 'e',
          title: 'Dinner out',
          amount: 700,
          category: 'Food',
        ),
      );
      expect(p.title, '₹131.82 over today');
      expect(p.body, 'Dinner out ₹700 added, in Food. Tomorrow about ₹861.90.');
      expect(android(s).title, '₹131.82 over today');
      expect(titles(ios(s)), hasLength(4));
    });
  });

  group('app lock on: no rows, no names', () {
    test('the one action is Add expense, which opens Monivo behind the '
        'phone’s unlock', () async {
      final s = copy(await snapshot(), locked: true);
      for (final p in [android(s), ios(s)]) {
        expect(titles(p), ['Add expense']);
        expect(p.actions.single.kind, TodayActionKind.foreground);
        expect(p.actions.single.authenticationRequired, isTrue);
        expect(p.payload.items, isEmpty);
        expect(p.payload.encode(), isNot(contains('Lunch')));
      }
      expect(ios(s).category!.id, TodayLockCategories.plain);
    });

    test('the result names no description or category', () async {
      final s = copy(await snapshot(), locked: true);
      final p = ios(s, lunch());
      expect(p.body, startsWith('₹120 added.'));
      expect(titles(p), ['Undo', 'New expense']);
      expect(p.category!.id, TodayLockCategories.withUndo);
      expect(titles(android(s, lunch())), ['Undo', 'New']);
      expect(
        android(s, TodayUndone(at: at, title: 'Lunch', amount: 120)).body,
        '₹120 removed. December · ₹300 spent of ₹868.18.',
      );
    });
  });

  group('new person: Record again is empty', () {
    test('no rows; the one action is Add expense, the typed reply', () async {
      final s = copy(await snapshot(), items: const []);
      for (final p in [android(s), ios(s)]) {
        expect(titles(p), ['Add expense']);
        expect(p.actions.single.kind, TodayActionKind.input);
      }
    });
  });

  group('typed New', () {
    test('a new word asks its category once: two, then Other', () async {
      final p = android(
        await snapshot(),
        TodayAsking(
          at: at,
          amount: 60,
          title: 'Parking',
          choices: const [
            (id: 'food', name: 'Food'),
            (id: 'grocery', name: 'Grocery'),
          ],
        ),
      );
      expect(p.body, 'Parking ₹60 isn’t saved yet: which category?');
      expect(titles(p), ['Food', 'Grocery', 'Other']);
      expect(ids(p), ['cat0', 'cat1', 'other']);
      expect(p.actions.last.kind, TodayActionKind.foreground);
      final back = TodayPayload.decode(p.payload.encode())!;
      expect(back.ask!.amount, 60);
      expect(back.ask!.choices.last.id, 'grocery');
    });

    TodayRefused refused(String text) =>
        TodayRefused.of(TypedExpenseParser.parse(text, currency: 'INR'), at)!;

    test('no amount: nothing added; Retry', () async {
      final p = android(await snapshot(), refused('lunch'));
      expect(
        p.body,
        'Nothing added: “lunch” has no amount. Reply like “120 lunch”.',
      );
      expect(titles(p), ['Retry']);
      expect(p.actions.single.kind, TodayActionKind.input);
    });

    test('another currency: nothing added; Retry or Convert', () async {
      final p = android(await snapshot(), refused(r'$5 coffee'));
      expect(
        p.body,
        r'Nothing added: December is in rupees and “$5” is dollars. Reply '
        'in ₹, or convert it in Monivo.',
      );
      expect(titles(p), ['Retry', 'Convert']);
      expect(TodayPayload.decode(p.payload.encode())!.convert, (
        digits: '5',
        code: 'USD',
      ));
    });

    test('two numbers: nothing added; Check fills Quick add', () async {
      final p = android(await snapshot(), refused('2 chai 40'));
      expect(
        p.body,
        'Nothing added: “2 chai 40” has two numbers. Check it in Quick add.',
      );
      expect(titles(p), ['Retry', 'Check']);
      final check = TodayPayload.decode(p.payload.encode())!.check!;
      expect(check.amount, 40);
      expect(check.words, '2 chai');
    });

    test('too many decimals: nothing added', () async {
      final p = android(await snapshot(), refused('120.505 lunch'));
      expect(
        p.body,
        'Nothing added: amounts in rupees have at most 2 decimals.',
      );
    });

    test('a typed result is kept and read back', () {
      final r = refused(r'$5 coffee');
      final back = TodayResult.fromMap(r.toMap())! as TodayRefused;
      expect(back.reason, TodayRefusal.otherCurrency);
      expect(back.typed, r'$5');
    });
  });

  group('no budget, not started, ended: no rows and no actions', () {
    OutsideSnapshot plain(
      OutsideState state, {
      String? name,
      DateTime? start,
      DateTime? end,
    }) => OutsideSnapshot(
      now: OutsideWorld.now,
      day: OutsideWorld.today,
      state: state,
      budgetName: name,
      budgetStart: start,
      budgetEnd: end,
    );

    test('no budget', () {
      final p = android(plain(OutsideState.noBudget));
      expect(p.title, 'Today’s Safe Spending');
      expect(
        p.body,
        'No budget is running today. Open the app to check your budgets.',
      );
      expect(p.actions, isEmpty);
      expect(ios(plain(OutsideState.noBudget)).category, isNull);
    });

    test('not started: says when', () {
      final p = android(
        plain(
          OutsideState.notStarted,
          name: 'Goa trip',
          start: DateTime(2026, 12, 14),
          end: DateTime(2026, 12, 20),
        ),
      );
      expect(
        p.body,
        'No budget is running today. Goa trip starts on Mon 14 Dec; a tap '
        'shows it.',
      );
      expect(p.actions, isEmpty);
    });

    test('ended: the next one is ready', () {
      final p = android(
        plain(
          OutsideState.ended,
          name: 'November',
          start: DateTime(2026, 11, 1),
          end: DateTime(2026, 11, 30),
        ),
      );
      expect(p.title, 'November ended');
      expect(
        p.body,
        'December is ready to start. Tap to open Today and start it.',
      );
      expect(p.actions, isEmpty);
    });

    test('figures unreadable', () {
      final p = android(plain(OutsideState.error));
      expect(p.body, 'Open Monivo to see today’s safe spending.');
      expect(p.actions, isEmpty);
    });
  });

  group('the scheduled mornings', () {
    test(
      'a running morning leads with Record again; its own words stay',
      () async {
        final s = await snapshot();
        final p = TodayPostBuilder.morning(
          title: 'Today you can spend ₹868.18',
          body: 'December · up from ₹858.26 yesterday.',
          day: OutsideWorld.today,
          currency: 'INR',
          items: s.items,
          locked: false,
          running: true,
          nonce: 'm1',
          ios: true,
        );
        expect(p.title, 'Today you can spend ₹868.18');
        expect(p.category!.id, 'monivo.m.20261209');
        expect(titles(p), hasLength(4));
        expect(p.payload.morning, isTrue);
        expect(TodayPayload.decode(p.payload.encode())!.morning, isTrue);
      },
    );

    test('no budget running that morning: no actions', () async {
      final p = TodayPostBuilder.morning(
        title: 'Today’s Safe Spending',
        body: 'No budget is running today.',
        day: OutsideWorld.today,
        currency: 'INR',
        items: (await snapshot()).items,
        locked: false,
        running: false,
        nonce: 'm1',
        ios: false,
      );
      expect(p.actions, isEmpty);
      expect(p.category, isNull);
      expect(p.payload.items, isEmpty);
    });

    test('locked: only Add expense', () async {
      final p = TodayPostBuilder.morning(
        title: 't',
        body: 'b',
        day: OutsideWorld.today,
        currency: 'INR',
        items: (await snapshot()).items,
        locked: true,
        running: true,
        nonce: 'm1',
        ios: false,
      );
      expect(titles(p), ['Add expense']);
      expect(p.payload.items, isEmpty);
    });
  });

  test('which actions open the app', () {
    expect(todayOpenFor(null), TodayOpen.today);
    expect(todayOpenFor(TodayIds.lockAdd), TodayOpen.quickAdd);
    expect(todayOpenFor(TodayIds.check), TodayOpen.quickAdd);
    expect(todayOpenFor(TodayIds.other), TodayOpen.quickAdd);
    expect(todayOpenFor(TodayIds.convert), TodayOpen.converter);
    for (final id in ['ra0', 'ra2', 'undo', 'new', 'cat0', 'cat1']) {
      expect(todayOpenFor(id), isNull, reason: id);
    }
    expect(TodayIds.slotOf('ra2'), 2);
    expect(TodayIds.slotOf('undo'), isNull);
  });
}
