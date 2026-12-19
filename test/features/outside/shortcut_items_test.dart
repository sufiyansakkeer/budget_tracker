import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/expenses/domain/repository/expense_repository.dart';
import 'package:monivo/features/expenses/presentation/widgets/category_visuals.dart';
import 'package:monivo/features/outside/data/outside_payload.dart';
import 'package:monivo/features/outside/data/shortcut_items.dart';
import 'package:monivo/features/outside/domain/get_outside_snapshot_usecase.dart';
import 'package:monivo/features/outside/domain/outside_request.dart';
import 'package:monivo/features/outside/domain/outside_snapshot.dart';
import 'package:monivo/features/outside/outside_copy.dart';
import 'package:monivo/features/outside/presentation/outside_launch.dart';
import 'package:monivo/features/outside/shortcut_launch.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';
import 'package:monivo/features/settings/domain/repository/settings_repository.dart';

import 'outside_world.dart';

/// Shortcuts A (IMPLEMENT.md §3.4) on the contract's world: Wed 9 Dec,
/// Record again is Auto to office, Lunch (on Ravi’s canteen tab), Chai and
/// samosa, each recorded once today.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late OutsideWorld world;

  setUp(() async => world = await OutsideWorld.create());
  tearDown(() => world.dispose());

  Future<OutsideSnapshot> snapshot() =>
      world.getIt<GetOutsideSnapshotUseCase>()(now: OutsideWorld.now);

  PinnedUsualsRead pinnedRead() => PinnedUsualsRead(
    expenseRepository: world.getIt<ExpenseRepository>(),
    budgetRepository: world.getIt<BudgetRepository>(),
  );

  String sys(String text) => OutsideCopy.system(text);

  group('normal', () {
    test(
      "the menu is Record again, in pick's order, then New expense",
      () async {
        final s = await snapshot();
        final usuals = ShortcutItems.usuals(s);

        expect(
          [for (final u in usuals) u.title],
          [for (final i in s.items) i.purchase.title],
        );
        expect(
          [for (final u in usuals) u.title],
          ['Auto to office', 'Lunch', 'Chai and samosa'],
        );
        expect([for (final u in usuals) u.rank], [0, 1, 2]);
        expect(
          [for (final u in usuals) u.id],
          ['usual:auto to office', 'usual:lunch', 'usual:chai and samosa'],
        );

        final ios = ShortcutItems.ios(s);
        expect(ios, hasLength(4));
        expect(ios.last, {
          'type': ShortcutItems.newExpenseId,
          'title': 'New expense',
          'icon': 'plus.circle',
        });
      },
    );

    test('Android labels: the count only when it fits in 25', () async {
      final items =
          ShortcutItems.android(await snapshot())['items']! as List<Object?>;
      final rows = items.cast<Map<String, Object?>>();

      expect(
        [for (final r in rows) r['long']],
        [
          sys('Add Auto to office ₹120'),
          sys('Add Lunch ₹120 · 1 today'),
          sys('Add Chai and samosa ₹60'),
        ],
      );
      expect(
        [for (final r in rows) r['short']],
        [sys('Auto ₹120'), sys('Lunch ₹120'), sys('Chai ₹60')],
      );
      for (final r in rows) {
        expect((r['long']! as String).runes.length, lessThanOrEqualTo(25));
        expect((r['short']! as String).runes.length, lessThanOrEqualTo(10));
      }
      expect(rows[1]['placeholder'], sys('Adding Lunch ₹120…'));
    });

    test('each item records its purchase, on its tab', () async {
      final s = await snapshot();
      final rows = (ShortcutItems.android(s)['items']! as List)
          .cast<Map<String, Object?>>();
      final lunch = OutsideRequest.fromUri(
        Uri.parse('${rows[1]['uri']}&key=k&src=shortcut'),
      )!;

      expect(lunch.source, OutsideSource.shortcut);
      expect(lunch.title, 'Lunch');
      expect(lunch.amount, 120);
      expect(lunch.categoryId, 'food');
      expect(lunch.tabId, OutsideWorld.tabId);
      expect(lunch.day, OutsideWorld.today);
      expect(
        rows[1]['glyph'],
        CategoryVisuals.iconFor(s.items[1].categoryIcon).codePoint,
      );
    });

    test('iOS: title, then the count and tab as the subtitle', () async {
      final s = await snapshot();
      final ios = ShortcutItems.ios(s);

      expect(ios[1]['type'], 'usual:lunch');
      expect(ios[1]['title'], sys('Add Lunch ₹120'));
      expect(ios[1]['subtitle'], sys('1 today · Ravi’s canteen'));
      expect(ios[0]['subtitle'], sys('1 today'));
      expect(ios[1]['icon'], ShortcutItems.sfSymbol(s.items[1].categoryIcon));
      expect(ShortcutItems.sfSymbol('restaurant'), 'fork.knife');
      expect(ShortcutItems.sfSymbol('unknown'), 'tag');
    });

    test('the payload carries what the midnight republish draws', () async {
      final s = await snapshot();
      final shortcuts =
          OutsidePayload.build(
                s,
                palette: ColorPalette.defaultPalette,
              )['shortcuts']!
              as Map;
      final android = ShortcutItems.android(s);

      expect(shortcuts['addGlyph'], ShortcutItems.addGlyph);
      expect(shortcuts['lockGlyph'], ShortcutItems.lockGlyph);
      for (final (i, item) in (shortcuts['items'] as List).indexed) {
        final mine = (android['items']! as List)[i] as Map;
        for (final key in [
          'id',
          'rank',
          'short',
          'long',
          'icon',
          'glyph',
          'placeholder',
        ]) {
          expect((item as Map)[key], mine[key], reason: key);
        }
      }
      // Tomorrow: the counts are back at 0.
      final tomorrow = (shortcuts['tomorrow'] as List).cast<Map>();
      expect(tomorrow[1]['long'], sys('Add Lunch ₹120'));
      expect(tomorrow.every((t) => t['glyph'] is int), isTrue);
    });
  });

  group('App lock on', () {
    setUp(() => world.getIt<SettingsRepository>().setBiometricEnabled(true));

    test('the usuals leave the menu: New expense only', () async {
      final s = await snapshot();

      expect(s.locked, isTrue);
      expect(ShortcutItems.usuals(s), isEmpty);
      expect(ShortcutItems.ios(s), [
        {'type': 'new', 'title': 'New expense', 'icon': 'plus.circle'},
      ]);
      final android = ShortcutItems.android(s);
      expect(android['locked'], isTrue);
      expect(android['items'], isEmpty);
      // Nothing names a purchase while locked.
      expect('$android', isNot(contains('Lunch')));
    });

    test('pinned usuals are turned off as "Locked", unread', () async {
      final host = _FakeHost(['usual:lunch', 'usual:dinner out']);
      final read = _CountingRead(pinnedRead());
      final sink = ShortcutsSink(
        platform: () => TargetPlatform.android,
        android: host,
        pinned: read,
      );

      await sink.publish(await snapshot());

      final spec = host.published.single;
      expect(spec['locked'], isTrue);
      expect(spec['pinned'], isEmpty);
      expect(spec['gone'], isEmpty);
      expect(spec['lockedPin'], OutsideCopy.lockedPin);
      expect(spec['lockedPinMessage'], 'App lock is on. Open Monivo to add.');
      expect(spec['lockGlyph'], ShortcutItems.lockGlyph);
      expect(read.calls, 0);
    });
  });

  group('first install', () {
    test('nothing has repeated: New expense only', () async {
      final s = await snapshot();
      final first = OutsideSnapshot(
        now: s.now,
        day: s.day,
        state: OutsideState.ready,
        today: s.today,
      );

      expect(ShortcutItems.usuals(first), isEmpty);
      expect(ShortcutItems.ios(first), hasLength(1));
      expect(ShortcutItems.ios(first).single['type'], 'new');
      expect(ShortcutItems.android(first)['items'], isEmpty);
      expect(ShortcutItems.android(first)['locked'], isFalse);
    });

    test('no budget running: New expense only', () async {
      final s = await snapshot();
      final none = OutsideSnapshot(
        now: s.now,
        day: s.day,
        state: OutsideState.noBudget,
      );

      expect(ShortcutItems.ios(none), hasLength(1));
      expect(ShortcutItems.android(none)['items'], isEmpty);
    });
  });

  group('over today', () {
    test('the menu stays the same; the card says over', () async {
      await world.spend(
        't-dinner',
        700,
        'food',
        'Dinner out',
        day: 9,
        hour: 19,
      );
      final s = await snapshot();

      expect(s.today!.overToday, greaterThan(0));
      expect(
        [for (final u in ShortcutItems.usuals(s)) u.title],
        ['Auto to office', 'Lunch', 'Chai and samosa'],
      );
      expect(ShortcutItems.ios(s), hasLength(4));
      // The card's after-figures come from the record, not the label.
      final rows = (ShortcutItems.android(s)['items']! as List).cast<Map>();
      expect(rows[1]['long'], sys('Add Lunch ₹120 · 1 today'));
    });
  });

  group('pinned usuals', () {
    test('one that left the menu takes its newest purchase', () async {
      await world.spend('dinner-1', 650, 'food', 'Dinner out', day: 2);
      await world.spend('dinner-2', 700, 'food', 'Dinner out', day: 6);
      final s = await snapshot();
      final host = _FakeHost([
        'usual:lunch',
        'usual:dinner out',
        'usual:cinema',
      ]);
      final sink = ShortcutsSink(
        platform: () => TargetPlatform.android,
        android: host,
        pinned: pinnedRead(),
      );

      await sink.publish(s);

      final spec = host.published.single;
      final pinned = (spec['pinned']! as List).cast<Map>();
      // Lunch is in the menu: setDynamicShortcuts keeps its pin in step.
      expect([for (final p in pinned) p['id']], ['usual:dinner out']);
      expect(pinned.single['long'], sys('Add Dinner out ₹700'));
      final request = OutsideRequest.fromUri(
        Uri.parse('${pinned.single['uri']}&key=k&src=shortcut'),
      )!;
      expect(request.amount, 700);
      expect(request.title, 'Dinner out');
      expect(spec['gone'], ['usual:cinema']);
    });

    test('no native side: nothing is read or published', () async {
      final host = _FakeHost(null);
      final read = _CountingRead(pinnedRead());
      await ShortcutsSink(
        platform: () => TargetPlatform.android,
        android: host,
        pinned: read,
      ).publish(await snapshot());

      expect(host.published, isEmpty);
      expect(read.calls, 0);
    });

    test('iOS sets the quick actions', () async {
      final sent = <List<Map<String, Object?>>>[];
      await ShortcutsSink(
        platform: () => TargetPlatform.iOS,
        setIos: (items) async => sent.add(items),
      ).publish(await snapshot());

      expect(sent.single, hasLength(4));
    });
  });

  group('the tap', () {
    test('a shortcut records for the day it is tapped', () {
      final template = Uri.parse(
        'monivo://record?title=Lunch&amount=120.0&cat=food&day=2026-12-01',
      );
      final launch = OutsideLaunch.fromMap({
        'id': 1,
        'mode': 'card',
        'request': template.toString(),
        'key': 'k1',
        'src': 'shortcut',
      }, 1);

      final now = DateTime.now();
      expect(launch.request!.day, DateTime(now.year, now.month, now.day));
      expect(launch.request!.source, OutsideSource.shortcut);

      // Other surfaces keep their day (yesterday's buttons never record).
      final widget = OutsideLaunch.fromMap({
        'id': 2,
        'mode': 'card',
        'request': template.toString(),
        'key': 'k2',
        'src': 'widget',
      }, 1);
      expect(widget.request!.day, DateTime(2026, 12, 1));
    });

    test('iOS: the stored action reads as Quick add or a record', () {
      final now = DateTime(2026, 12, 10, 8);
      expect(ShortcutAction.parse('quickAdd', now), isA<ShortcutQuickAdd>());
      expect(ShortcutAction.parse(null, now), isNull);
      expect(ShortcutAction.parse('nonsense', now), isNull);

      final action = ShortcutAction.parse(
        'monivo://record?title=Lunch&amount=120.0&cat=food&day=2026-12-09'
        '&key=abc&src=shortcut',
        now,
      );
      final request = (action! as ShortcutRecord).request;
      expect(request.key, 'abc');
      expect(request.day, DateTime(2026, 12, 10));
      expect(request.source, OutsideSource.shortcut);
    });

    test('iOS: a usual lands on Today and is recorded once', () async {
      final landing = _FakeLanding();
      final recorded = <OutsideRequest>[];
      final stored = <String?>[
        'monivo://record?title=Lunch&amount=120.0&cat=food&day=2026-12-09'
            '&key=abc&src=shortcut',
      ];
      final launch = ShortcutLaunch(
        take: () async => stored.isEmpty ? null : stored.removeAt(0),
        record: (r) async {
          recorded.add(r);
          return const OutsideOutcome(OutsideStatus.saved, expenseId: 'e1');
        },
        landing: landing,
        clock: () => OutsideWorld.now,
      );

      await launch.handleNext(cold: true);
      await launch.handleNext(cold: false); // the nudge after it: nothing
      await landing.done.future;

      expect(landing.calls, ['today cold', 'ready', 'recorded saved']);
      expect(recorded.single.key, 'abc');
    });

    test('iOS: New expense opens Quick add', () async {
      final landing = _FakeLanding();
      final launch = ShortcutLaunch(
        take: () async => 'quickAdd',
        record: (_) async => const OutsideOutcome(OutsideStatus.failed),
        landing: landing,
      );

      await launch.handleNext(cold: false);

      expect(landing.calls, ['quickAdd warm']);
    });
  });
}

class _FakeHost implements AndroidShortcutsHost {
  final List<String>? pinned;
  final List<Map<String, Object?>> published = [];

  _FakeHost(this.pinned);

  @override
  Future<List<String>?> pinnedIds() async => pinned;

  @override
  Future<void> publish(Map<String, Object?> spec) async => published.add(spec);
}

class _CountingRead implements PinnedUsualsRead {
  final PinnedUsualsRead inner;
  int calls = 0;

  _CountingRead(this.inner);

  @override
  Future<({List<ShortcutUsual> found, List<String> gone})> call(
    Iterable<String> ids, {
    required DateTime day,
    String? currency,
  }) {
    calls++;
    return inner(ids, day: day, currency: currency);
  }
}

class _FakeLanding implements ShortcutLanding {
  final List<String> calls = [];
  final done = Completer<void>();

  @override
  void quickAdd({required bool cold}) =>
      calls.add('quickAdd ${cold ? 'cold' : 'warm'}');

  @override
  void today({required bool cold}) =>
      calls.add('today ${cold ? 'cold' : 'warm'}');

  @override
  Future<void> ready() async => calls.add('ready');

  @override
  Future<void> recorded(OutsideRequest request, OutsideOutcome outcome) async {
    calls.add('recorded ${outcome.status.name}');
    done.complete();
  }
}
