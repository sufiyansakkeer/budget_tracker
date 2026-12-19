import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/dashboard/domain/entities/repeat_purchase.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_repeat_purchases_usecase.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_today_expenses_usecase.dart';
import 'package:monivo/features/dashboard/presentation/line/line_copy.dart';
import 'package:monivo/features/outside/data/outside_payload.dart';
import 'package:monivo/features/outside/domain/get_outside_snapshot_usecase.dart';
import 'package:monivo/features/outside/domain/outside_snapshot.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';
import 'package:monivo/features/settings/domain/repository/settings_repository.dart';

import 'outside_world.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OutsideWorld world;

  setUp(() async => world = await OutsideWorld.create());
  tearDown(() => world.dispose());

  Future<OutsideSnapshot> snapshot({double textScale = 1}) =>
      world.getIt<GetOutsideSnapshotUseCase>()(
        now: OutsideWorld.now,
        textScale: textScale,
      );

  String money(double v) => LineCopy.safeFull(v, 'INR');

  test("today's figures are the contract world's", () async {
    final s = await snapshot();

    expect(s.state, OutsideState.ready);
    expect(money(s.today!.dailySafeToSpend), '₹868.18');
    expect(money(s.today!.remainingToday), '₹568.18');
    expect(s.severalRunning, isFalse);
  });

  test("Record again is RepeatPurchase.pick's list, in pick's order", () async {
    final s = await snapshot();

    // The same call Home makes, on the same reads.
    final picked = RepeatPurchase.pick(
      before: await world.getIt<GetRepeatPurchasesUseCase>()(
        budgetId: OutsideWorld.budgetId,
        today: OutsideWorld.today,
      ),
      todays: await world.getIt<GetTodayExpensesUseCase>()(
        budgetId: OutsideWorld.budgetId,
        day: OutsideWorld.today,
      ),
      tabOf: (id) => id == 'lunch-8'
          ? (id: OutsideWorld.tabId, name: "Ravi's canteen")
          : null,
    );

    expect([for (final i in s.items) i.purchase], picked);
    expect(
      [for (final i in s.items) i.purchase.title],
      ['Auto to office', 'Lunch', 'Chai and samosa'],
    );
    expect([for (final i in s.items) i.slot], [0, 1, 2]);
    expect(s.items[1].purchase.tabName, "Ravi's canteen");
    expect([for (final i in s.items) i.purchase.today], [1, 1, 1]);
    expect(s.items[0].categoryName, 'Travel');
  });

  test('each item carries its after-figures: ₹120 leaves ₹448.18', () async {
    final s = await snapshot();
    final lunch = s.items[1].after!;

    expect(money(lunch.remainingToday), '₹448.18');
    expect(lunch.overToday, 0);
    // Recording never changes today's amount.
    expect(money(lunch.dailySafeToSpend), '₹868.18');
    expect(money(s.items[2].after!.remainingToday), '₹508.18');
  });

  test(
    'over: ₹800 spent and ₹120 more is ₹51.82 over, today unchanged',
    () async {
      await world.spend('dinner', 500, 'food', 'Dinner out', day: 9, hour: 14);

      final s = await snapshot();
      final after = s.items[1].after!;

      expect(LineCopy.amount(after.overToday, 'INR'), '₹51.82');
      expect(money(after.dailySafeToSpend), '₹868.18');

      final payload = OutsidePayload.build(
        s,
        palette: ColorPalette.defaultPalette,
      );
      final item = (payload['recordAgain']! as Map)['items'][1] as Map;
      expect(item['after'], containsPair('rest', '₹51.82 over today'));
      expect(item['after'], containsPair('title', 'Over today’s amount'));
      expect(
        item['after'],
        containsPair('stays', 'Today’s amount stays ₹868.18'),
      );
    },
  );

  test('App lock swaps names for categories', () async {
    await world.getIt<SettingsRepository>().setBiometricEnabled(true);

    final s = await snapshot();
    expect(s.locked, isTrue);

    final payload = OutsidePayload.build(
      s,
      palette: ColorPalette.defaultPalette,
    );
    final items = (payload['recordAgain']! as Map)['items'] as List;
    expect(
      [for (final i in items) (i as Map)['name']],
      ['Travel', 'Food', 'Food'],
    );
    expect((items[1] as Map)['added'], '₹120 added.');
    expect((items[1] as Map)['spoken'], 'Record again, ₹120 Food');
    // Nothing a surface shows or says names a purchase or a tab (the
    // record URI it sends back still does: it records what was shown).
    for (final i in items.cast<Map>()) {
      for (final field in ['name', 'spoken', 'added', 'again', 'removed']) {
        expect('${i[field]}', isNot(contains('Lunch')));
        expect('${i[field]}', isNot(contains('Ravi')));
      }
      expect(i['today'], isNull);
    }
    // Shortcuts leave the menu while locked.
    expect((payload['shortcuts']! as Map)['items'], isEmpty);
  });

  test("tomorrow's list counts today and resets the counts", () async {
    final s = await snapshot();

    expect(
      [for (final i in s.tomorrow) i.purchase.title],
      ['Auto to office', 'Lunch', 'Chai and samosa'],
    );
    expect([for (final i in s.tomorrow) i.purchase.today], [0, 0, 0]);
    expect([for (final i in s.tomorrow) i.after], [null, null, null]);
    // Today's Lunch (not on a tab) is now the newest.
    expect(s.tomorrow[1].purchase.tabId, isNull);
  });

  test('a new person has nothing to offer', () async {
    await world.dispose();
    world = await OutsideWorld.create();
    await world.db.customStatement("DELETE FROM pay_later_entries");
    await world.db.customStatement("DELETE FROM expenses");

    final s = await snapshot();
    expect(s.state, OutsideState.ready);
    expect(s.items, isEmpty);
    final payload = OutsidePayload.build(
      s,
      palette: ColorPalette.defaultPalette,
    );
    expect(
      (payload['recordAgain']! as Map)['empty'],
      'What you buy on two days or more shows here.',
    );
  });

  test('ended, not started and no budget offer nothing', () async {
    final budgets = world.getIt<BudgetRepository>();
    final dec = (await budgets.getBudgetById(OutsideWorld.budgetId))!;

    await budgets.updateBudget(dec.copyWith(endDate: DateTime(2026, 12, 8)));
    var s = await snapshot();
    expect(s.state, OutsideState.ended);
    expect(s.items, isEmpty);

    await budgets.updateBudget(
      dec.copyWith(
        startDate: DateTime(2026, 12, 15),
        endDate: DateTime(2027, 1, 14),
      ),
    );
    s = await snapshot();
    expect(s.state, OutsideState.notStarted);

    await budgets.setBudgetArchived(OutsideWorld.budgetId, archived: true);
    s = await snapshot();
    expect(s.state, OutsideState.noBudget);
  });

  test('two budgets running: results say where they went', () async {
    final budgets = world.getIt<BudgetRepository>();
    final dec = (await budgets.getBudgetById(OutsideWorld.budgetId))!;
    await budgets.createBudget(
      dec.copyWith(id: 'personal', name: 'Personal', reservedAmount: 0),
    );

    final s = await snapshot();
    expect(s.severalRunning, isTrue);
    final payload = OutsidePayload.build(
      s,
      palette: ColorPalette.defaultPalette,
    );
    expect(payload['toBudget'], 'To December');
  });

  test('large text from 1.3', () async {
    expect((await snapshot(textScale: 1.29)).largeText, isFalse);
    final big = await snapshot(textScale: 1.3);
    expect(big.largeText, isTrue);
    expect(
      OutsidePayload.build(big, palette: ColorPalette.defaultPalette)['layout'],
      'large',
    );
  });
}
