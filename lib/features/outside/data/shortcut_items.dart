/// Shortcuts A, "Your usuals, one tap" (IMPLEMENT.md §3.4): what the app
/// icon's long-press menu offers, and the refresh step that publishes it.
///
/// ```dart
/// ShortcutItems.usuals(snapshot);   // Record again, in pick's order
/// ShortcutItems.ios(snapshot);      // UIApplication.shortcutItems
/// ShortcutItems.android(snapshot);  // ShortcutPublisher.kt's spec
/// ```
///
/// The menu is Home's Record again (`RepeatPurchase.pick`'s order, never
/// re-sorted), at most three, then New expense: four at most. While App lock
/// is on, and with nothing to offer, it is New expense alone. Every label is
/// worded here ([OutsideCopy]); native code only places it.
///
/// A usual dragged to the home screen stays when it leaves the menu: it
/// records its description at the newest amount, which needs its own read
/// ([PinnedUsualsRead]), and turns off only when no purchase with that
/// description is left.
library;

import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';

import '../../budget/domain/repository/budget_repository.dart';
import '../../expenses/domain/entities/expense_entity.dart';
import '../../expenses/domain/repository/expense_repository.dart';
import '../../expenses/presentation/widgets/category_visuals.dart';
import '../domain/outside_request.dart';
import '../domain/outside_snapshot.dart';
import '../outside_copy.dart';
import '../outside_surfaces.dart';
import '../presentation/outside_window_copy.dart';
import 'outside_channel.dart';
import 'outside_payload.dart';

/// One usual, as a shortcut offers it.
class ShortcutUsual {
  /// "usual:lunch": one per description, whatever its amount, so a pinned
  /// one follows its purchase.
  final String id;

  /// Where it sits in the menu (pick's index); 0 for a pinned one.
  final int rank;
  final String title;
  final String? note;
  final double amount;
  final String currency;
  final String categoryId;

  /// Its category's icon key ("restaurant").
  final String categoryIcon;
  final String? tabId;
  final String? tabName;

  /// How many were recorded today.
  final int today;

  /// The day the menu was made for. The card records a shortcut for the
  /// day it is tapped (a menu not yet republished after midnight still
  /// works).
  final DateTime day;

  const ShortcutUsual({
    required this.id,
    required this.rank,
    required this.title,
    this.note,
    required this.amount,
    required this.currency,
    required this.categoryId,
    required this.categoryIcon,
    this.tabId,
    this.tabName,
    this.today = 0,
    required this.day,
  });

  factory ShortcutUsual.of(OutsideItem item, String currency, DateTime day) {
    final p = item.purchase;
    return ShortcutUsual(
      id: OutsidePayload.shortcutId(p.title),
      rank: item.slot,
      title: p.title,
      note: p.note,
      amount: p.amount,
      currency: currency,
      categoryId: p.categoryId,
      categoryIcon: item.categoryIcon,
      tabId: p.tabId,
      tabName: p.tabName,
      today: p.today,
      day: day,
    );
  }

  /// "Lunch ₹120" (a pinned icon's label, at most 10 characters).
  String get short => OutsideCopy.system(
    OutsideCopy.shortcutShort(title: title, value: amount, currency: currency),
  );

  /// "Add Lunch ₹120 · 1 today" (Android's menu row, at most 25).
  String get long => OutsideCopy.system(
    OutsideCopy.shortcutLong(
      title: title,
      value: amount,
      currency: currency,
      today: today,
    ),
  );

  /// "Add Lunch ₹120" (iOS's title; the count goes in the subtitle).
  String get iosTitle => OutsideCopy.system(
    OutsideCopy.shortcutLong(title: title, value: amount, currency: currency),
  );

  /// "1 today · Ravi’s canteen", or null.
  String? get subtitle {
    final s = OutsideCopy.shortcutSubtitle(today: today, tab: tabName);
    return s == null ? null : OutsideCopy.system(s);
  }

  /// The category's glyph in the app's MaterialIcons font: Android's
  /// fallback when its copy of the drawn set has no path for the key.
  int get glyph => CategoryVisuals.iconFor(categoryIcon).codePoint;

  /// What the outside window says until Flutter's first frame: "Adding
  /// Lunch ₹120…".
  String get placeholder =>
      OutsideCopy.system(OutsideWindowCopy.adding(title, amount, currency));

  /// The record URI without key or source; native code adds them at the
  /// tap.
  String get uri => OutsideRequest(
    source: OutsideSource.shortcut,
    key: '',
    title: title,
    note: note,
    amount: amount,
    categoryId: categoryId,
    tabId: tabId,
    day: day,
  ).toUri(template: true).toString();

  /// The Android item, the shape `monivo_outside.shortcuts` uses too.
  Map<String, Object?> toAndroid() => {
    'id': id,
    'rank': rank,
    'short': short,
    'long': long,
    // The category's stored key: Android draws the app's own icon from it,
    // and falls back to [glyph] for a key it has no path for.
    'icon': categoryIcon,
    'glyph': glyph,
    'uri': uri,
    'placeholder': placeholder,
  };
}

abstract final class ShortcutItems {
  /// The usuals a menu shows at most; New expense makes four, Apple's and
  /// most launchers' limit.
  static const int most = 3;

  /// New expense's id (Android) and type (iOS).
  static const String newExpenseId = 'new';

  /// What every usual's id starts with.
  static const String usualPrefix = 'usual:';

  /// The + and the lock, in the app's MaterialIcons font.
  static final int addGlyph = Icons.add_rounded.codePoint;
  static final int lockGlyph = Icons.lock_rounded.codePoint;

  /// The usuals the menu offers, in pick's order: none while App lock is
  /// on (names would show more than the widget does) or when today's
  /// figures aren't there.
  static List<ShortcutUsual> usuals(OutsideSnapshot s) {
    final today = s.today;
    if (s.locked || s.state != OutsideState.ready || today == null) {
      return const [];
    }
    return [
      for (final item in s.items.take(most))
        ShortcutUsual.of(item, today.currency, s.day),
    ];
  }

  /// iOS's `shortcutItems`, as `OutsideChannel.setShortcuts` takes them:
  /// `{type, title, subtitle?, icon (SF Symbol), uri}`, then New expense.
  static List<Map<String, Object?>> ios(OutsideSnapshot s) => [
    for (final u in usuals(s))
      {
        'type': u.id,
        'title': u.iosTitle,
        if (u.subtitle != null) 'subtitle': u.subtitle,
        'icon': sfSymbol(u.categoryIcon),
        'uri': u.uri,
      },
    {
      'type': newExpenseId,
      'title': OutsideCopy.newExpense,
      'icon': 'plus.circle',
    },
  ];

  /// `ShortcutPublisher.kt`'s spec: the menu ([usuals]; New expense is
  /// added natively), the pinned usuals outside the menu with their newest
  /// purchase ([pinned]), the pinned ones with nothing left ([gone]), and
  /// the words and glyphs native code places.
  static Map<String, Object?> android(
    OutsideSnapshot s, {
    List<ShortcutUsual> pinned = const [],
    List<String> gone = const [],
  }) => {
    'locked': s.locked,
    'items': [for (final u in usuals(s)) u.toAndroid()],
    'pinned': s.locked ? const [] : [for (final u in pinned) u.toAndroid()],
    'gone': s.locked ? const <String>[] : gone,
    ...words,
  };

  /// The words and glyphs every Android publish needs (also in the
  /// `monivo_outside` payload, for the midnight republish).
  static Map<String, Object?> get words => {
    'newExpense': OutsideCopy.newExpense,
    'lockedPin': OutsideCopy.lockedPin,
    'lockedPinMessage': OutsideCopy.lockedPinMessage,
    'pinnedGone': OutsideCopy.pinnedGone,
    'addGlyph': addGlyph,
    'lockGlyph': lockGlyph,
  };

  /// The SF Symbol for a category icon key (the widget's `CategorySymbol`
  /// in MonivoWidget.swift; the app target can't see that file).
  static String sfSymbol(String key) => _symbols[key] ?? 'tag';

  static const Map<String, String> _symbols = {
    'restaurant': 'fork.knife',
    'fastfood': 'takeoutbag.and.cup.and.straw',
    'local_cafe': 'cup.and.saucer',
    'local_grocery_store': 'cart',
    'shopping_cart': 'cart',
    'shopping_bag': 'bag',
    'checkroom': 'tshirt',
    'local_gas_station': 'fuelpump',
    'directions_car': 'car',
    'directions_bus': 'bus',
    'train': 'tram',
    'flight': 'airplane',
    'route': 'mappin.and.ellipse',
    'auto_rickshaw': 'car',
    'hotel': 'bed.double',
    'home': 'house',
    'electric_bolt': 'bolt',
    'water_drop': 'drop',
    'wifi': 'wifi',
    'phone_android': 'iphone',
    'laptop': 'laptopcomputer',
    'subscriptions': 'play.rectangle.on.rectangle',
    'movie': 'film',
    'music_note': 'music.note',
    'sports_esports': 'gamecontroller',
    'fitness_center': 'dumbbell',
    'spa': 'leaf',
    'favorite': 'heart',
    'local_hospital': 'cross.case',
    'medication': 'pills',
    'school': 'graduationcap',
    'child_care': 'figure.and.child.holdinghands',
    'pets': 'pawprint',
    'card_giftcard': 'gift',
    'celebration': 'party.popper',
    'volunteer_activism': 'hand.raised',
    'construction': 'hammer',
    'cleaning_services': 'sparkles',
    'payments': 'banknote',
    'receipt_long': 'doc.text',
    'receipt': 'doc.text',
    'account_balance_wallet': 'wallet.pass',
    'savings': 'banknote',
    'work': 'briefcase',
    'help_outline': 'questionmark.circle',
    'category': 'square.grid.2x2',
  };
}

/// A pinned usual that has left the menu: the newest purchase with its
/// description, any day, any budget (a new read; `RepeatPurchase.pick`
/// looks at 14 days only). Bill payments don't count. Read only when such a
/// pin exists.
class PinnedUsualsRead {
  final ExpenseRepository _expenses;
  final BudgetRepository _budgets;

  PinnedUsualsRead({
    required ExpenseRepository expenseRepository,
    required BudgetRepository budgetRepository,
  }) : _expenses = expenseRepository,
       _budgets = budgetRepository;

  /// For each of [ids] ("usual:dinner out"): its newest purchase, or its
  /// id in `gone` when no purchase with that description is left.
  /// [currency] is today's budget's; without one, the purchase's budget's.
  Future<({List<ShortcutUsual> found, List<String> gone})> call(
    Iterable<String> ids, {
    required DateTime day,
    String? currency,
  }) async {
    final wanted = {
      for (final id in ids)
        if (id.startsWith(ShortcutItems.usualPrefix))
          id.substring(ShortcutItems.usualPrefix.length): id,
    };
    if (wanted.isEmpty) {
      return (found: const <ShortcutUsual>[], gone: const <String>[]);
    }
    final categories = {
      for (final c in await _expenses.getCategories()) c.id: c,
    };
    final newest = <String, ExpenseEntity>{};
    final today = <String, int>{};
    for (final e in await _expenses.getExpenses()) {
      if (e.billId != null) continue;
      final key = _titleOf(e, categories[e.categoryId]?.name).toLowerCase();
      if (!wanted.containsKey(key)) continue;
      final seen = newest[key];
      if (seen == null || _newer(e, seen)) newest[key] = e;
      if (_sameDay(e.date, day)) today[key] = (today[key] ?? 0) + 1;
    }
    final found = <ShortcutUsual>[];
    final gone = <String>[];
    for (final MapEntry(key: key, value: id) in wanted.entries) {
      final e = newest[key];
      if (e == null) {
        gone.add(id);
        continue;
      }
      final category = categories[e.categoryId];
      final note = e.note?.trim();
      found.add(
        ShortcutUsual(
          id: id,
          rank: 0,
          title: _titleOf(e, category?.name),
          note: note == null || note.isEmpty ? null : note,
          amount: e.amount,
          currency:
              currency ??
              (await _budgets.getBudgetById(e.budgetId))?.currency ??
              '',
          categoryId: e.categoryId,
          categoryIcon: category?.icon ?? '',
          today: today[key] ?? 0,
          day: day,
        ),
      );
    }
    return (found: found, gone: gone);
  }

  /// As `RepeatPurchase.titleOf`: the note, else the category's name.
  static String _titleOf(ExpenseEntity e, String? categoryName) {
    final note = e.note?.trim();
    return note == null || note.isEmpty ? (categoryName ?? '') : note;
  }

  static bool _newer(ExpenseEntity a, ExpenseEntity b) {
    final byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate > 0;
    return a.createdAt.isAfter(b.createdAt);
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// The native side of the Android shortcuts (`ShortcutPublisher.kt`, on
/// `monivo/outside`). Null answers: no native side in this engine.
abstract interface class AndroidShortcutsHost {
  /// Pinned usuals' ids, or null when this engine can't publish.
  Future<List<String>?> pinnedIds();

  /// Publishes [spec] ([ShortcutItems.android]).
  Future<void> publish(Map<String, Object?> spec);
}

class AndroidShortcutsChannel implements AndroidShortcutsHost {
  const AndroidShortcutsChannel();

  @override
  Future<List<String>?> pinnedIds() async {
    try {
      final ids = await OutsideChannel.channel.invokeListMethod<String>(
        'pinnedShortcuts',
      );
      return ids ?? const [];
    } on MissingPluginException {
      return null;
    } catch (e) {
      developer.log('[Outside] Pinned shortcuts: $e', name: 'Outside');
      return null;
    }
  }

  @override
  Future<void> publish(Map<String, Object?> spec) async {
    try {
      await OutsideChannel.channel.invokeMethod<bool>('setShortcuts', spec);
    } on MissingPluginException {
      return;
    }
  }
}

/// Fan-out step 4: the app icon's shortcuts follow the snapshot. On iOS
/// `UIApplication.shortcutItems`; on Android the menu and the pinned
/// usuals (`ShortcutPublisher.kt`). An engine without the native side
/// (home_widget's background worker) does nothing.
class ShortcutsSink implements OutsideSurfaceSink {
  final TargetPlatform Function() _platform;
  final Future<void> Function(List<Map<String, Object?>> items) _setIos;
  final AndroidShortcutsHost _android;
  final PinnedUsualsRead? _pinned;

  ShortcutsSink({
    TargetPlatform Function()? platform,
    Future<void> Function(List<Map<String, Object?>> items)? setIos,
    AndroidShortcutsHost android = const AndroidShortcutsChannel(),
    PinnedUsualsRead? pinned,
  }) : _platform = platform ?? (() => defaultTargetPlatform),
       _setIos = setIos ?? OutsideChannel.setShortcuts,
       _android = android,
       _pinned = pinned;

  /// The sink with the registered repositories (no pinned read without
  /// them).
  factory ShortcutsSink.fromDI([GetIt? getIt]) {
    final g = getIt ?? GetIt.instance;
    final canRead =
        g.isRegistered<ExpenseRepository>() &&
        g.isRegistered<BudgetRepository>();
    return ShortcutsSink(
      pinned: canRead
          ? PinnedUsualsRead(
              expenseRepository: g<ExpenseRepository>(),
              budgetRepository: g<BudgetRepository>(),
            )
          : null,
    );
  }

  @override
  String get name => 'shortcuts';

  @override
  Future<void> publish(OutsideSnapshot snapshot) async {
    switch (_platform()) {
      case TargetPlatform.iOS:
        await _setIos(ShortcutItems.ios(snapshot));
      case TargetPlatform.android:
        await _publishAndroid(snapshot);
      default:
        return;
    }
  }

  Future<void> _publishAndroid(OutsideSnapshot snapshot) async {
    final pinnedIds = await _android.pinnedIds();
    if (pinnedIds == null) return;
    var pinned = const <ShortcutUsual>[];
    var gone = const <String>[];
    if (!snapshot.locked) {
      final inMenu = {for (final u in ShortcutItems.usuals(snapshot)) u.id};
      final outside = [
        for (final id in pinnedIds)
          if (!inMenu.contains(id)) id,
      ];
      final read = _pinned;
      // A pin the spec doesn't name keeps its state natively, so without
      // the read (or when it fails) the menu still goes out.
      if (outside.isNotEmpty && read != null) {
        try {
          final result = await read(
            outside,
            day: snapshot.day,
            currency: snapshot.today?.currency,
          );
          pinned = result.found;
          gone = result.gone;
        } catch (e) {
          developer.log('[Outside] Pinned usuals: $e', name: 'Outside');
        }
      }
    }
    await _android.publish(
      ShortcutItems.android(snapshot, pinned: pinned, gone: gone),
    );
  }
}
