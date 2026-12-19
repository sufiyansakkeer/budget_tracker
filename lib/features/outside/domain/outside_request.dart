/// What a surface outside the app (widget, notification, shortcut, tile)
/// asks Monivo to do, and what came of it.
///
/// Every outside save goes through one path (see `outside_background.dart`):
/// the surface sends an [OutsideRequest] or an [OutsideUndo], and gets an
/// [OutsideOutcome] back. Each of them crosses isolates and engines as a map
/// of primitives ([OutsideRequest.toMap] / `fromMap`), and arrives from
/// native code as a `monivo://` URI ([OutsideRequest.fromUri]):
///
/// ```
/// monivo://record?key=<uuid>&title=Lunch&note=Lunch&amount=120.0
///   &cat=food&tab=<tab id>&day=2026-12-09&src=widget
/// monivo://undo?id=<expense id>&src=widget
/// monivo://typed?…            (the typed reply; read by the parser, P6)
/// ```
///
/// Native code makes `key` at the tap (Kotlin `UUID.randomUUID()`, Swift
/// `UUID()`); Dart turns it into the expense id
/// (`RecordFromOutsideUseCase.expenseIdFor`), so a repeated delivery of the
/// same tap saves once.
library;

import 'package:intl/intl.dart';

import '../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';

/// The `monivo://` URIs outside surfaces send.
abstract final class OutsideUris {
  static const String scheme = 'monivo';

  /// Records a purchase ([OutsideRequest]).
  static const String record = 'record';

  /// Takes a recorded purchase back ([OutsideUndo]).
  static const String undo = 'undo';

  /// A typed notification reply ("90 chai and samosa"); parsed in P6.
  static const String typed = 'typed';

  /// The host of [uri] when it is one of Monivo's outside URIs, else null.
  static String? hostOf(Uri? uri) {
    if (uri == null || uri.scheme.toLowerCase() != scheme) return null;
    final host = uri.host.toLowerCase();
    return const {record, undo, typed}.contains(host) ? host : null;
  }
}

/// Where a request came from. Only used to log and to word the result; the
/// save is the same for every source.
enum OutsideSource {
  widget,
  notification,
  shortcut,
  pinned,
  tile,
  app;

  static OutsideSource parse(String? name) => OutsideSource.values.firstWhere(
    (s) => s.name == name,
    orElse: () => OutsideSource.widget,
  );
}

final DateFormat _dayFormat = DateFormat('yyyy-MM-dd');

/// "2026-12-09": how a request names its day.
String outsideDay(DateTime day) => _dayFormat.format(day);

/// Record one purchase now, in the active budget, on its tab if it has one:
/// what the surface showed (a Record again item, a shortcut, a typed reply).
class OutsideRequest {
  final OutsideSource source;

  /// Made once at the tap; the same tap delivered twice has the same key.
  final String key;

  /// What the surface called it: the note, else the category's name.
  final String title;

  /// The note to save; null when [title] is the category's name.
  final String? note;
  final double amount;
  final String categoryId;

  /// The Pay later tab it goes on, or null.
  final String? tabId;

  /// The day the surface showed it for. A request for any day but today is
  /// refused (yesterday's buttons never record into today).
  final DateTime day;

  // outside: P5
  /// Added from the tile's Quick add over the lock screen: the expense is
  /// marked "Added while locked" in Activity.
  final bool addedWhileLocked;

  OutsideRequest({
    required this.source,
    required this.key,
    required this.title,
    this.note,
    required this.amount,
    required this.categoryId,
    this.tabId,
    required DateTime day,
    this.addedWhileLocked = false, // outside: P5
  }) : day = DateTime(day.year, day.month, day.day);

  /// Reads a `monivo://record?…` URI; null when it isn't one or a field is
  /// missing or unreadable.
  static OutsideRequest? fromUri(Uri? uri) {
    if (OutsideUris.hostOf(uri) != OutsideUris.record) return null;
    final q = uri!.queryParameters;
    return _from(
      source: q['src'],
      key: q['key'],
      title: q['title'],
      note: q['note'],
      amount: q['amount'],
      categoryId: q['cat'],
      tabId: q['tab'],
      day: q['day'],
      locked: q['locked'], // outside: P5
    );
  }

  /// The URI for this request. With [template] it has no `key` and no
  /// `src`: what a surface stores, and native code appends
  /// `&key=<uuid>&src=<surface>` at the tap.
  Uri toUri({bool template = false}) => Uri(
    scheme: OutsideUris.scheme,
    host: OutsideUris.record,
    queryParameters: {
      if (!template) 'src': source.name,
      if (!template) 'key': key,
      'title': title,
      if (note != null) 'note': note,
      'amount': amount.toString(),
      'cat': categoryId,
      if (tabId != null) 'tab': tabId,
      'day': outsideDay(day),
      if (addedWhileLocked) 'locked': '1', // outside: P5
    },
  );

  Map<String, Object?> toMap() => {
    'src': source.name,
    'key': key,
    'title': title,
    'note': note,
    'amount': amount.toString(),
    'cat': categoryId,
    'tab': tabId,
    'day': outsideDay(day),
    if (addedWhileLocked) 'locked': '1', // outside: P5
  };

  static OutsideRequest? fromMap(Map<Object?, Object?> map) => _from(
    source: map['src'] as String?,
    key: map['key'] as String?,
    title: map['title'] as String?,
    note: map['note'] as String?,
    amount: map['amount'] as String?,
    categoryId: map['cat'] as String?,
    tabId: map['tab'] as String?,
    day: map['day'] as String?,
    locked: map['locked'] as String?, // outside: P5
  );

  static OutsideRequest? _from({
    required String? source,
    required String? key,
    required String? title,
    required String? note,
    required String? amount,
    required String? categoryId,
    required String? tabId,
    required String? day,
    String? locked, // outside: P5
  }) {
    final value = double.tryParse(amount ?? '');
    final date = _parseDay(day);
    if (key == null ||
        key.isEmpty ||
        title == null ||
        value == null ||
        !value.isFinite ||
        value <= 0 ||
        categoryId == null ||
        categoryId.isEmpty ||
        date == null) {
      return null;
    }
    final trimmed = note?.trim();
    return OutsideRequest(
      source: OutsideSource.parse(source),
      key: key,
      title: title,
      note: trimmed == null || trimmed.isEmpty ? null : trimmed,
      amount: value,
      categoryId: categoryId,
      tabId: tabId == null || tabId.isEmpty ? null : tabId,
      day: date,
      addedWhileLocked: locked == '1', // outside: P5
    );
  }
}

/// Take back one purchase a surface recorded (its Undo).
class OutsideUndo {
  final OutsideSource source;

  /// The expense id the record made (known before the save, so a surface
  /// can show Undo at once).
  final String expenseId;

  const OutsideUndo({required this.source, required this.expenseId});

  /// Reads a `monivo://undo?id=…` URI; null when it isn't one.
  static OutsideUndo? fromUri(Uri? uri) {
    if (OutsideUris.hostOf(uri) != OutsideUris.undo) return null;
    final q = uri!.queryParameters;
    final id = q['id'];
    if (id == null || id.isEmpty) return null;
    return OutsideUndo(source: OutsideSource.parse(q['src']), expenseId: id);
  }

  Uri toUri() => Uri(
    scheme: OutsideUris.scheme,
    host: OutsideUris.undo,
    queryParameters: {'src': source.name, 'id': expenseId},
  );

  Map<String, Object?> toMap() => {'src': source.name, 'id': expenseId};

  static OutsideUndo? fromMap(Map<Object?, Object?> map) {
    final id = map['id'] as String?;
    if (id == null || id.isEmpty) return null;
    return OutsideUndo(
      source: OutsideSource.parse(map['src'] as String?),
      expenseId: id,
    );
  }
}

/// How a request ended.
enum OutsideStatus {
  /// Recorded now.
  saved,

  /// The same key was recorded before (a repeated delivery); nothing new.
  alreadySaved,

  /// Taken back (or it was already gone).
  undone,

  /// The request was for a day that isn't today; nothing recorded.
  staleDay,

  /// No budget is active; nothing recorded.
  noBudget,

  /// The active budget doesn't run today (not started, ended, archived);
  /// nothing recorded.
  notRunning,

  /// The save or undo failed; nothing changed.
  failed;

  static OutsideStatus parse(String? name) => OutsideStatus.values.firstWhere(
    (s) => s.name == name,
    orElse: () => OutsideStatus.failed,
  );
}

/// Today's figures of the budget a request touched, once it is counted:
/// what a surface shows afterwards ("₹448.18 left today").
class OutsideAfter {
  final String budgetName;
  final String currency;

  /// Today's Safe Spending (unchanged by recording).
  final double daily;
  final double leftToday;
  final double overToday;

  const OutsideAfter({
    required this.budgetName,
    required this.currency,
    required this.daily,
    required this.leftToday,
    required this.overToday,
  });

  factory OutsideAfter.of(SafeToSpendEntity e) => OutsideAfter(
    budgetName: e.budgetName,
    currency: e.currency,
    daily: e.dailySafeToSpend,
    leftToday: e.remainingToday,
    overToday: e.overToday,
  );

  bool get isOver => overToday > 0;

  Map<String, Object?> toMap() => {
    'budget': budgetName,
    'currency': currency,
    'daily': daily,
    'left': leftToday,
    'over': overToday,
  };

  static OutsideAfter? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['budget'];
    final currency = raw['currency'];
    final daily = raw['daily'];
    final left = raw['left'];
    final over = raw['over'];
    if (name is! String ||
        currency is! String ||
        daily is! num ||
        left is! num ||
        over is! num) {
      return null;
    }
    return OutsideAfter(
      budgetName: name,
      currency: currency,
      daily: daily.toDouble(),
      leftToday: left.toDouble(),
      overToday: over.toDouble(),
    );
  }
}

/// What came of an [OutsideRequest] or [OutsideUndo].
class OutsideOutcome {
  final OutsideStatus status;

  /// The expense recorded or taken back, when there is one.
  final String? expenseId;

  /// The budget's figures afterwards; null when they couldn't be read or
  /// nothing was recorded.
  final OutsideAfter? after;

  const OutsideOutcome(this.status, {this.expenseId, this.after});

  /// The request did what it asked (a repeat of a saved one included).
  bool get ok =>
      status == OutsideStatus.saved ||
      status == OutsideStatus.alreadySaved ||
      status == OutsideStatus.undone;

  Map<String, Object?> toMap() => {
    'status': status.name,
    'id': expenseId,
    'after': after?.toMap(),
  };

  static OutsideOutcome fromMap(Object? raw) {
    if (raw is! Map) return const OutsideOutcome(OutsideStatus.failed);
    return OutsideOutcome(
      OutsideStatus.parse(raw['status'] as String?),
      expenseId: raw['id'] as String?,
      after: OutsideAfter.fromMap(raw['after']),
    );
  }

  @override
  String toString() => 'OutsideOutcome(${status.name}, id: $expenseId)';
}

DateTime? _parseDay(String? text) {
  if (text == null) return null;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
  if (match == null) return null;
  final y = int.parse(match.group(1)!);
  final m = int.parse(match.group(2)!);
  final d = int.parse(match.group(3)!);
  final date = DateTime(y, m, d);
  // "2026-02-31" rolls over; refuse it rather than record on another day.
  if (date.year != y || date.month != m || date.day != d) return null;
  return date;
}
