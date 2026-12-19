/// What the morning notification and its re-posts say and offer
/// (notification B, "Record again first, type the rest"), worked out from
/// the outside snapshot and what the last action did. Pure: no plugin, no
/// platform.
///
/// ```dart
/// final post = TodayPostBuilder.build(snapshot, result: result, nonce: n, ios: false);
/// post.title;   // "₹568.18 left today"
/// post.body;    // "Lunch ₹120 added again (2 today)."
/// post.actions; // Undo, New
/// ```
///
/// Android (step 1, IMPLEMENT.md §3.2.1) uses B's plain template for
/// everyone: the first Record again purchase amount first ("₹120 Auto to
/// office") and New, the typed reply; after a save, Undo and New. iOS lists
/// the three purchases and New expense on a long press (4 at most); after a
/// save Undo comes first and takes the third purchase's place. App lock on:
/// no purchases (they are history), and the one way in is Add expense,
/// which opens Monivo behind its lock.
library;

import 'dart:convert';

import '../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../budget/domain/services/budget_names.dart';
import '../../budget/domain/services/next_period_dates.dart';
import '../domain/outside_request.dart';
import '../domain/outside_snapshot.dart';
import '../domain/typed_expense_parser.dart';
import '../outside_copy.dart';

/// The action ids a today post uses.
abstract final class TodayIds {
  /// Record again slot [slot] ("ra0"…"ra2").
  static String item(int slot) => 'ra$slot';

  /// The slot of a Record again action id; null for any other id.
  static int? slotOf(String? id) {
    if (id == null || !id.startsWith('ra')) return null;
    return int.tryParse(id.substring(2));
  }

  static const String undo = 'undo';

  /// The typed reply (Android's New, iOS's New expense, Retry).
  static const String typed = 'new';

  /// A new word's category choices.
  static const String category0 = 'cat0';
  static const String category1 = 'cat1';

  /// Open Monivo: a new word's Other, Check, Convert, and Add expense
  /// while App lock is on.
  static const String other = 'other';
  static const String check = 'check';
  static const String convert = 'convert';
  static const String lockAdd = 'lockadd';

  /// Actions that open the app (the plugin sends them to the main
  /// isolate); every other one runs in the background.
  static const Set<String> foreground = {other, check, convert, lockAdd};
}

/// Where an action that opens the app goes.
enum TodayOpen { today, quickAdd, converter }

/// What [TodayOpen] an action id asks for; null for a background one.
TodayOpen? todayOpenFor(String? actionId) => switch (actionId) {
  null || '' => TodayOpen.today,
  TodayIds.other || TodayIds.check || TodayIds.lockAdd => TodayOpen.quickAdd,
  TodayIds.convert => TodayOpen.converter,
  _ => null,
};

enum TodayActionKind {
  /// Runs in the background, nothing opens.
  background,

  /// A typed reply (Android's inline reply, iOS's text action).
  input,

  /// Opens Monivo.
  foreground,
}

class TodayAction {
  final String id;
  final String title;
  final TodayActionKind kind;

  const TodayAction(this.id, this.title, this.kind);

  /// iOS asks for the phone's unlock first (Add expense while locked).
  bool get authenticationRequired => id == TodayIds.lockAdd;

  @override
  String toString() => '$id: $title';
}

/// An iOS notification category: the actions of one wording.
class TodayCategory {
  final String id;
  final List<TodayAction> actions;
  const TodayCategory(this.id, this.actions);

  Map<String, Object?> toMap() => {
    'id': id,
    'actions': [
      for (final a in actions)
        {
          'id': a.id,
          'title': OutsideCopy.system(a.title),
          'type': a.kind == TodayActionKind.input ? 'text' : 'plain',
          'foreground': a.kind == TodayActionKind.foreground,
          'auth': a.authenticationRequired,
          if (a.kind == TodayActionKind.input) 'button': OutsideCopy.add,
          if (a.kind == TodayActionKind.input)
            'placeholder': OutsideCopy.typedHint,
        },
    ],
  };

  static TodayCategory? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final actions = raw['actions'];
    if (id is! String || actions is! List) return null;
    return TodayCategory(id, [
      for (final a in actions)
        if (a is Map && a['id'] is String && a['title'] is String)
          TodayAction(
            a['id'] as String,
            a['title'] as String,
            a['type'] == 'text'
                ? TodayActionKind.input
                : a['foreground'] == true
                ? TodayActionKind.foreground
                : TodayActionKind.background,
          ),
    ]);
  }
}

/// The two categories a locked post uses, whatever its day: no names.
abstract final class TodayLockCategories {
  static const String plain = 'monivo.lock';
  static const String withUndo = 'monivo.lock.undo';

  static bool isLock(String id) => id == plain || id == withUndo;

  static List<TodayCategory> both({required bool ios}) => [
    TodayCategory(plain, _locked(undo: false, ios: ios)),
    TodayCategory(withUndo, _locked(undo: true, ios: ios)),
  ];
}

/// One Record again purchase as a post carries it, so an action resolves
/// to what that post showed.
class TodayItem {
  final int slot;
  final String title;
  final String? note;
  final double amount;
  final String categoryId;
  final String categoryName;
  final String? tabId;
  final String? tabName;

  /// How many times it was recorded today when the post was made.
  final int today;

  const TodayItem({
    required this.slot,
    required this.title,
    this.note,
    required this.amount,
    required this.categoryId,
    required this.categoryName,
    this.tabId,
    this.tabName,
    this.today = 0,
  });

  factory TodayItem.of(OutsideItem i) => TodayItem(
    slot: i.slot,
    title: i.purchase.title,
    note: i.purchase.note,
    amount: i.purchase.amount,
    categoryId: i.purchase.categoryId,
    categoryName: i.categoryName,
    tabId: i.purchase.tabId,
    tabName: i.purchase.tabName,
    today: i.purchase.today,
  );

  Map<String, Object?> toMap() => {
    's': slot,
    't': title,
    if (note != null) 'o': note,
    'a': amount,
    'c': categoryId,
    'cn': categoryName,
    if (tabId != null) 'b': tabId,
    if (tabName != null) 'bn': tabName,
    'y': today,
  };

  static TodayItem? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final slot = raw['s'];
    final title = raw['t'];
    final amount = raw['a'];
    final category = raw['c'];
    if (slot is! int ||
        title is! String ||
        amount is! num ||
        category is! String) {
      return null;
    }
    return TodayItem(
      slot: slot,
      title: title,
      note: raw['o'] as String?,
      amount: amount.toDouble(),
      categoryId: category,
      categoryName: raw['cn'] as String? ?? title,
      tabId: raw['b'] as String?,
      tabName: raw['bn'] as String?,
      today: raw['y'] as int? ?? 0,
    );
  }
}

/// A category a new word is offered.
typedef TodayChoice = ({String id, String name});

/// What a today post carries in its payload: what its actions need.
class TodayPayload {
  /// Tells a today payload from the older plain ones ("morning").
  static const String marker = 'monivo.today';

  /// Made fresh for every post: an action's idempotency key is
  /// "`<nonce>:<action id>`", so a repeated delivery saves once and a second
  /// deliberate tap (always on a newer post) saves again.
  final String nonce;

  /// The day the post is for; a tap on another day is refused.
  final DateTime day;

  /// The active budget's currency, for the typed reply.
  final String currency;

  /// A morning (scheduled) or a re-post. Both open Today when tapped.
  final bool morning;
  final bool locked;
  final List<TodayItem> items;

  /// What Undo takes back.
  final ({String id, String title, double amount})? undo;

  /// A new word waiting for its category.
  final ({double amount, String title, List<TodayChoice> choices})? ask;

  /// Check's Quick add fill ("2 chai 40": ₹40, "2 chai").
  final ({double? amount, String words})? check;

  /// Convert's amount ("5", USD).
  final ({String digits, String code})? convert;

  TodayPayload({
    required this.nonce,
    required DateTime day,
    required this.currency,
    this.morning = false,
    this.locked = false,
    this.items = const [],
    this.undo,
    this.ask,
    this.check,
    this.convert,
  }) : day = DateTime(day.year, day.month, day.day);

  String encode() => jsonEncode({
    'k': marker,
    'n': nonce,
    'd': outsideDay(day),
    'c': currency,
    if (morning) 'm': true,
    if (locked) 'l': true,
    'i': [for (final i in items) i.toMap()],
    if (undo case final u?) 'u': {'id': u.id, 't': u.title, 'a': u.amount},
    if (ask case final q?)
      'q': {
        'a': q.amount,
        't': q.title,
        'c': [
          for (final c in q.choices) {'id': c.id, 'n': c.name},
        ],
      },
    if (check case final x?) 'x': {'a': x.amount, 'w': x.words},
    if (convert case final v?) 'v': {'d': v.digits, 'c': v.code},
  });

  /// The payload of a today post; null for any other payload.
  static TodayPayload? decode(String? text) {
    if (text == null || !text.startsWith('{')) return null;
    try {
      final raw = jsonDecode(text);
      if (raw is! Map || raw['k'] != marker) return null;
      final nonce = raw['n'];
      final day = DateTime.tryParse('${raw['d']}');
      final currency = raw['c'];
      if (nonce is! String || day == null || currency is! String) return null;
      final u = raw['u'];
      final q = raw['q'];
      final x = raw['x'];
      final v = raw['v'];
      return TodayPayload(
        nonce: nonce,
        day: day,
        currency: currency,
        morning: raw['m'] == true,
        locked: raw['l'] == true,
        items: [
          for (final i in (raw['i'] as List?) ?? const [])
            ?TodayItem.fromMap(i),
        ],
        undo: u is Map && u['id'] is String && u['a'] is num
            ? (
                id: u['id'] as String,
                title: u['t'] as String? ?? '',
                amount: (u['a'] as num).toDouble(),
              )
            : null,
        ask: q is Map && q['a'] is num
            ? (
                amount: (q['a'] as num).toDouble(),
                title: q['t'] as String? ?? '',
                choices: [
                  for (final c in (q['c'] as List?) ?? const [])
                    if (c is Map && c['id'] is String)
                      (id: c['id'] as String, name: '${c['n']}'),
                ],
              )
            : null,
        check: x is Map
            ? (amount: (x['a'] as num?)?.toDouble(), words: '${x['w'] ?? ''}')
            : null,
        convert: v is Map && v['d'] is String && v['c'] is String
            ? (digits: v['d'] as String, code: v['c'] as String)
            : null,
      );
    } catch (_) {
      return null;
    }
  }
}

/// What the last action on the notification did. Kept for [window] (in
/// prefs, so every engine's re-post says it), then the post goes back to
/// plain: Undo leaves and the third purchase comes back.
sealed class TodayResult {
  /// When it happened.
  final DateTime at;
  const TodayResult(this.at);

  /// How long a result (and Undo) stays on the post: about ten minutes,
  /// notification C's mechanism (IMPLEMENT.md §3.2.3).
  static const Duration window = Duration(minutes: 10);

  /// Whether it still shows at [now].
  bool liveAt(DateTime now) =>
      now.year == at.year &&
      now.month == at.month &&
      now.day == at.day &&
      !now.isBefore(at) &&
      now.difference(at) < window;

  Map<String, Object?> toMap();

  static TodayResult? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final atMs = raw['at'];
    if (atMs is! int) return null;
    final at = DateTime.fromMillisecondsSinceEpoch(atMs);
    try {
      return switch (raw['k']) {
        'recorded' => TodayRecorded(
          at: at,
          expenseId: raw['id'] as String,
          title: raw['t'] as String,
          amount: (raw['a'] as num).toDouble(),
          category: raw['cn'] as String?,
          tab: raw['bn'] as String?,
          slot: raw['s'] as int?,
          today: raw['y'] as int? ?? 1,
        ),
        'undone' => TodayUndone(
          at: at,
          title: raw['t'] as String,
          amount: (raw['a'] as num).toDouble(),
        ),
        'refused' => TodayRefused(
          at: at,
          text: raw['t'] as String,
          reason: TodayRefusal.values.byName(raw['r'] as String),
          typed: raw['ty'] as String?,
          code: raw['c'] as String?,
          digits: raw['d'] as String?,
          amount: (raw['a'] as num?)?.toDouble(),
          words: raw['w'] as String?,
          decimals: raw['dc'] as int?,
        ),
        'asking' => TodayAsking(
          at: at,
          amount: (raw['a'] as num).toDouble(),
          title: raw['t'] as String,
          choices: [
            for (final c in raw['c'] as List)
              (id: (c as Map)['id'] as String, name: c['n'] as String),
          ],
        ),
        'failed' => TodayFailed(at: at, title: raw['t'] as String?),
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }
}

/// A purchase recorded from the post.
final class TodayRecorded extends TodayResult {
  final String expenseId;
  final String title;
  final double amount;
  final String? category;
  final String? tab;

  /// The Record again slot tapped; null for a typed one.
  final int? slot;

  /// How many times it is recorded today now (2 reads "added again (2
  /// today)").
  final int today;

  const TodayRecorded({
    required DateTime at,
    required this.expenseId,
    required this.title,
    required this.amount,
    this.category,
    this.tab,
    this.slot,
    this.today = 1,
  }) : super(at);

  @override
  Map<String, Object?> toMap() => {
    'k': 'recorded',
    'at': at.millisecondsSinceEpoch,
    'id': expenseId,
    't': title,
    'a': amount,
    'cn': category,
    'bn': tab,
    's': slot,
    'y': today,
  };
}

/// Undo took it back.
final class TodayUndone extends TodayResult {
  final String title;
  final double amount;
  const TodayUndone({
    required DateTime at,
    required this.title,
    required this.amount,
  }) : super(at);

  @override
  Map<String, Object?> toMap() => {
    'k': 'undone',
    'at': at.millisecondsSinceEpoch,
    't': title,
    'a': amount,
  };
}

enum TodayRefusal { noAmount, otherCurrency, twoNumbers, tooPrecise }

/// A typed reply the parser wouldn't save.
final class TodayRefused extends TodayResult {
  final String text;
  final TodayRefusal reason;
  final String? typed;
  final String? code;
  final String? digits;
  final double? amount;
  final String? words;
  final int? decimals;

  const TodayRefused({
    required DateTime at,
    required this.text,
    required this.reason,
    this.typed,
    this.code,
    this.digits,
    this.amount,
    this.words,
    this.decimals,
  }) : super(at);

  /// The refusal for [parse]; null when it is a [TypedAmount].
  static TodayRefused? of(TypedParse parse, DateTime at) => switch (parse) {
    TypedNoAmount(:final text) => TodayRefused(
      at: at,
      text: text,
      reason: TodayRefusal.noAmount,
    ),
    TypedOtherCurrency(:final text, :final typed, :final code, :final digits) =>
      TodayRefused(
        at: at,
        text: text,
        reason: TodayRefusal.otherCurrency,
        typed: typed,
        code: code,
        digits: digits,
      ),
    TypedTwoNumbers(:final text, :final amount, :final words) => TodayRefused(
      at: at,
      text: text,
      reason: TodayRefusal.twoNumbers,
      amount: amount,
      words: words,
    ),
    TypedTooPrecise(:final text, :final decimals) => TodayRefused(
      at: at,
      text: text,
      reason: TodayRefusal.tooPrecise,
      decimals: decimals,
    ),
    TypedAmount() => null,
  };

  @override
  Map<String, Object?> toMap() => {
    'k': 'refused',
    'at': at.millisecondsSinceEpoch,
    't': text,
    'r': reason.name,
    'ty': typed,
    'c': code,
    'd': digits,
    'a': amount,
    'w': words,
    'dc': decimals,
  };
}

/// A new word's amount, waiting for its category.
final class TodayAsking extends TodayResult {
  final double amount;
  final String title;
  final List<TodayChoice> choices;
  const TodayAsking({
    required DateTime at,
    required this.amount,
    required this.title,
    required this.choices,
  }) : super(at);

  @override
  Map<String, Object?> toMap() => {
    'k': 'asking',
    'at': at.millisecondsSinceEpoch,
    'a': amount,
    't': title,
    'c': [
      for (final c in choices) {'id': c.id, 'n': c.name},
    ],
  };
}

/// The save or undo failed; nothing changed.
final class TodayFailed extends TodayResult {
  /// What it was, when the post may name it.
  final String? title;
  const TodayFailed({required DateTime at, this.title}) : super(at);

  @override
  Map<String, Object?> toMap() => {
    'k': 'failed',
    'at': at.millisecondsSinceEpoch,
    't': title,
  };
}

/// One post: its words, its actions and what they carry.
class TodayPost {
  final String title;
  final String body;
  final List<TodayAction> actions;

  /// iOS: the category of [actions]; null with no actions.
  final TodayCategory? category;
  final TodayPayload payload;

  const TodayPost({
    required this.title,
    required this.body,
    required this.actions,
    required this.category,
    required this.payload,
  });
}

abstract final class TodayPostBuilder {
  /// The re-post for [s] after [result] (null: nothing live).
  static TodayPost build(
    OutsideSnapshot s, {
    TodayResult? result,
    required String nonce,
    required bool ios,
  }) {
    final e = s.today;
    if (s.state != OutsideState.ready || e == null) {
      return TodayPost(
        title: _plainTitle(s),
        body: _plainBody(s),
        actions: const [],
        category: null,
        payload: TodayPayload(
          nonce: nonce,
          day: s.day,
          currency: e?.currency ?? '',
          locked: s.locked,
        ),
      );
    }
    final items = s.locked ? const <TodayItem>[] : s.items.map(TodayItem.of);
    final actions = _actions(
      items: items.toList(),
      locked: s.locked,
      result: result,
      ios: ios,
      currency: e.currency,
    );
    return TodayPost(
      title: OutsideCopy.todayTitle(e, several: s.severalRunning),
      body: _body(s, e, result, ios: ios),
      actions: actions,
      category: _category(
        actions,
        locked: s.locked,
        result: result,
        id: 'monivo.p.$nonce',
      ),
      payload: _payload(
        nonce: nonce,
        day: s.day,
        currency: e.currency,
        locked: s.locked,
        items: items.toList(),
        result: result,
      ),
    );
  }

  /// A scheduled morning's actions, category and payload (its words are
  /// the morning's own). [items] is that morning's Record again; [running]
  /// false (no budget runs that day) gives no actions.
  static TodayPost morning({
    required String title,
    required String body,
    required DateTime day,
    required String currency,
    required List<OutsideItem> items,
    required bool locked,
    required bool running,
    required String nonce,
    required bool ios,
  }) {
    final shown = locked ? const <TodayItem>[] : items.map(TodayItem.of);
    final actions = running
        ? _actions(
            items: shown.toList(),
            locked: locked,
            result: null,
            ios: ios,
            currency: currency,
          )
        : const <TodayAction>[];
    final key =
        '${day.year}${'${day.month}'.padLeft(2, '0')}'
        '${'${day.day}'.padLeft(2, '0')}';
    return TodayPost(
      title: title,
      body: body,
      actions: actions,
      category: _category(
        actions,
        locked: locked,
        result: null,
        id: 'monivo.m.$key',
      ),
      payload: TodayPayload(
        nonce: nonce,
        day: day,
        currency: currency,
        morning: true,
        locked: locked,
        items: running ? shown.toList() : const [],
      ),
    );
  }

  static List<TodayAction> _actions({
    required List<TodayItem> items,
    required bool locked,
    required TodayResult? result,
    required bool ios,
    required String currency,
  }) {
    final undoable = result is TodayRecorded;
    if (locked) return _locked(undo: undoable, ios: ios);
    switch (result) {
      case TodayAsking(:final choices):
        return [
          for (final (i, c) in choices.take(2).indexed)
            TodayAction(
              i == 0 ? TodayIds.category0 : TodayIds.category1,
              c.name,
              TodayActionKind.background,
            ),
          TodayAction(
            TodayIds.other,
            OutsideCopy.other,
            TodayActionKind.foreground,
          ),
        ];
      case TodayRefused(:final reason):
        return [
          TodayAction(TodayIds.typed, OutsideCopy.retry, TodayActionKind.input),
          if (reason == TodayRefusal.otherCurrency)
            TodayAction(
              TodayIds.convert,
              OutsideCopy.convert,
              TodayActionKind.foreground,
            ),
          if (reason == TodayRefusal.twoNumbers)
            TodayAction(
              TodayIds.check,
              OutsideCopy.check,
              TodayActionKind.foreground,
            ),
        ];
      default:
        break;
    }
    final undo = TodayAction(
      TodayIds.undo,
      OutsideCopy.undo,
      TodayActionKind.background,
    );
    if (ios) {
      final again = result is TodayRecorded ? result.slot : null;
      return [
        if (undoable) undo,
        for (final i in items.take(undoable ? 2 : 3))
          TodayAction(
            TodayIds.item(i.slot),
            OutsideCopy.menuItem(
              i.title,
              i.amount,
              currency,
              again: i.slot == again,
            ),
            TodayActionKind.background,
          ),
        TodayAction(
          TodayIds.typed,
          items.isEmpty && !undoable
              ? OutsideCopy.addExpense
              : OutsideCopy.newExpense,
          TodayActionKind.input,
        ),
      ];
    }
    // Android, B's plain template: two actions.
    if (undoable) {
      return [
        undo,
        TodayAction(
          TodayIds.typed,
          OutsideCopy.newAction,
          TodayActionKind.input,
        ),
      ];
    }
    if (items.isEmpty) {
      return [
        TodayAction(
          TodayIds.typed,
          OutsideCopy.addExpense,
          TodayActionKind.input,
        ),
      ];
    }
    final first = items.first;
    return [
      TodayAction(
        TodayIds.item(first.slot),
        OutsideCopy.amountFirst(first.title, first.amount, currency),
        TodayActionKind.background,
      ),
      TodayAction(TodayIds.typed, OutsideCopy.newAction, TodayActionKind.input),
    ];
  }

  static TodayCategory? _category(
    List<TodayAction> actions, {
    required bool locked,
    required TodayResult? result,
    required String id,
  }) {
    if (actions.isEmpty) return null;
    if (locked) {
      return TodayCategory(
        result is TodayRecorded
            ? TodayLockCategories.withUndo
            : TodayLockCategories.plain,
        actions,
      );
    }
    return TodayCategory(id, actions);
  }

  static TodayPayload _payload({
    required String nonce,
    required DateTime day,
    required String currency,
    required bool locked,
    required List<TodayItem> items,
    required TodayResult? result,
  }) => TodayPayload(
    nonce: nonce,
    day: day,
    currency: currency,
    locked: locked,
    items: items,
    undo: result is TodayRecorded
        ? (id: result.expenseId, title: result.title, amount: result.amount)
        : null,
    ask: result is TodayAsking
        ? (amount: result.amount, title: result.title, choices: result.choices)
        : null,
    check: result is TodayRefused && result.reason == TodayRefusal.twoNumbers
        ? (amount: result.amount, words: result.words ?? '')
        : null,
    convert:
        result is TodayRefused &&
            result.reason == TodayRefusal.otherCurrency &&
            result.code != null
        ? (digits: result.digits ?? '', code: result.code!)
        : null,
  );

  static String _body(
    OutsideSnapshot s,
    SafeToSpendEntity e,
    TodayResult? result, {
    required bool ios,
  }) {
    final status = OutsideCopy.todayStatus(e);
    final c = e.currency;
    switch (result) {
      case TodayRecorded():
        final out = StringBuffer(
          OutsideCopy.notificationAdded(
            title: result.title,
            value: result.amount,
            currency: c,
            tab: result.tab,
            category: result.category,
            toBudget: s.severalRunning ? e.budgetName : null,
            today: result.today,
            locked: s.locked,
          ),
        );
        if (e.overToday > 0) {
          final tomorrow = OutsideCopy.tomorrowAbout(e);
          if (tomorrow != null) out.write(' $tomorrow');
        }
        if (ios) out.write(' ${OutsideCopy.pressToUndo}');
        return out.toString();
      case TodayUndone(:final title, :final amount):
        final removed = OutsideCopy.removed(
          title: s.locked ? '' : title,
          value: amount,
          currency: c,
        );
        return '${OutsideCopy.sentence(removed)} $status';
      case TodayFailed(:final title):
        final failed = s.locked || title == null
            ? OutsideCopy.failed
            : OutsideCopy.failedFor(title);
        return '$failed $status';
      case TodayAsking(:final title, :final amount):
        return OutsideCopy.askCategory(title, amount, c);
      case TodayRefused():
        return switch (result.reason) {
          TodayRefusal.noAmount => OutsideCopy.noAmount(result.text),
          TodayRefusal.otherCurrency => OutsideCopy.otherCurrency(
            budget: e.budgetName,
            currency: c,
            typed: result.typed ?? result.text,
            typedCode: result.code ?? '',
          ),
          TodayRefusal.twoNumbers => OutsideCopy.twoNumbers(result.text),
          TodayRefusal.tooPrecise => OutsideCopy.tooPrecise(
            c,
            result.decimals ?? 0,
          ),
        };
      case null:
        return status;
    }
  }

  static String _plainTitle(OutsideSnapshot s) => switch (s.state) {
    OutsideState.ended when s.budgetName != null => OutsideCopy.endedTitle(
      s.budgetName!,
    ),
    _ => OutsideCopy.noBudgetTitle,
  };

  static String _plainBody(OutsideSnapshot s) {
    final name = s.budgetName;
    final start = s.budgetStart;
    final end = s.budgetEnd;
    switch (s.state) {
      case OutsideState.notStarted when name != null && start != null:
        return OutsideCopy.notStartedBody(name, start);
      case OutsideState.ended when name != null && start != null && end != null:
        final dates = NextPeriodDates.afterPeriod(start, end);
        final next = BudgetNames.nextName(
          name,
          start,
          end,
          dates.start,
          dates.end,
        );
        return OutsideCopy.endedBody(next);
      case OutsideState.error:
        return OutsideCopy.unavailableBody;
      default:
        return OutsideCopy.noBudgetBody;
    }
  }
}

List<TodayAction> _locked({required bool undo, required bool ios}) => [
  if (undo)
    TodayAction(TodayIds.undo, OutsideCopy.undo, TodayActionKind.background),
  TodayAction(
    TodayIds.lockAdd,
    undo
        ? (ios ? OutsideCopy.newExpense : OutsideCopy.newAction)
        : OutsideCopy.addExpense,
    TodayActionKind.foreground,
  ),
];
