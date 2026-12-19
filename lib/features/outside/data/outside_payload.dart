import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/dates/date_range_format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/line_tokens.dart';
import '../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../expenses/presentation/widgets/category_visuals.dart';
import '../../settings/domain/entities/color_palette_entity.dart';
import '../../widgets/home_widget_service.dart' show WidgetDataKeys;
import '../domain/outside_request.dart';
import '../domain/outside_snapshot.dart';
import '../outside_copy.dart';
// outside: P4
import 'shortcut_items.dart';

/// What the native surfaces outside the app read, as one JSON string under
/// the shared-store key [OutsidePayload.key] (`monivo_outside`), next to
/// the widget's `home_widget_payload` v3, which stays as it is.
///
/// Every string is worded and formatted by Dart ([OutsideCopy]); native
/// code only places them. Strings the operating system draws (the tile,
/// the shortcuts) are already in [OutsideCopy.system] form.
///
/// Shape (version 1):
/// ```
/// v: 1, state ("ready" | "noBudget" | "notStarted" | "ended" | "error"),
/// asOf (yyyy-MM-dd; after midnight the surfaces show `stale` words),
/// updatedAt, locked (App lock on), layout ("normal" | "large"),
/// toBudget ("To December", only when more than one budget runs),
/// now? (ready only: today's figures as they stand, shaped like `after`),
/// recordAgain {title, failed, undo, namesHidden? (locked), empty?, items: [{
///   slot, id ("usual:lunch"),
///   uri (monivo://record?…; append "&key=<uuid>&src=<surface>" at the tap),
///   amount ("₹120"), name ("Lunch"; locked: the category, "Travel"),
///   icon (category icon key), glyph (its MaterialIcons code point),
///   onTab, today ("1 today" | null),
///   spoken ("Record again, Lunch, ₹120, on the Ravi’s canteen tab"),
///   undoSpoken ("Undo Lunch ₹120"),
///   added ("Lunch ₹120 added, on Ravi’s canteen tab"; locked "₹120 added."),
///   again ("Lunch again"), removed ("Lunch ₹120 removed"),
///   after {over, figure ("₹448.18" | "₹51.82"), words ("left today" |
///     "over today"), rest ("₹448.18 left today"), progress (0–1 of today
///     used), title? ("Over today’s amount"), stays? ("Today’s amount
///     stays ₹868.18")}}]},
/// tile {label, subtitle, spoken, bigLabel, bigSubtitle,
///   locked {label, subtitle, bigLabel, bigSubtitle, spoken}, stale,
///   lockedOpen {…as locked}, staleWords {…as locked},
///   opens ("quickAdd" | "today")}
/// control {title, value, spoken, opens, stale {title, value, spoken}}
///   (iOS 18 Control Center)
/// shortcuts {items: [...], tomorrow: [...], newExpense, lockedPin,
///   lockedPinMessage, pinnedGone}; each item {id, rank, short, long,
///   subtitle?, icon, onTab, uri}; empty while locked
/// lineColors {light, dark}: spent, rest, over, track (#AARRGGBB)
/// ```
abstract final class OutsidePayload {
  /// The shared-store key native code reads.
  static const String key = WidgetDataKeys.outside;

  /// Bumped when the shape changes incompatibly; native code ignores a
  /// version it doesn't know (and offers no Record again).
  static const int version = 1;

  static String encode(Map<String, Object?> payload) => jsonEncode(payload);

  /// The payload for [snapshot], drawn in [palette].
  static Map<String, Object?> build(
    OutsideSnapshot snapshot, {
    required ColorPalette palette,
  }) {
    final today = snapshot.today;
    final ready = snapshot.state == OutsideState.ready && today != null;
    final locked = snapshot.locked;
    return {
      'v': version,
      'state': snapshot.state.name,
      'asOf': outsideDay(snapshot.day),
      'updatedAt': snapshot.now.toIso8601String(),
      'locked': locked,
      'layout': snapshot.largeText ? 'large' : 'normal',
      if (ready && snapshot.severalRunning)
        'toBudget': OutsideCopy.toBudget(today.budgetName),
      // outside: P1 — today's figures as they stand, in the same words as
      // each item's `after`, so the widget draws both alike.
      if (ready) 'now': _after(today),
      'recordAgain': {
        'title': OutsideCopy.recordAgainTitle,
        'failed': OutsideCopy.failed,
        'undo': OutsideCopy.undo,
        if (locked) 'namesHidden': OutsideCopy.namesHidden,
        if (ready && snapshot.items.isEmpty) 'empty': OutsideCopy.widgetEmpty,
        'items': ready
            ? [
                for (final item in snapshot.items)
                  _item(item, today, locked: locked),
              ]
            : const <Object?>[],
      },
      'tile': _tile(snapshot),
      'control': _control(snapshot),
      'shortcuts': {
        'items': ready && !locked
            ? [
                for (final item in snapshot.items)
                  _shortcut(item, today.currency, snapshot.day),
              ]
            : const <Object?>[],
        'tomorrow': ready && !locked
            ? [
                for (final item in snapshot.tomorrow)
                  _shortcut(
                    item,
                    today.currency,
                    DateTime(
                      snapshot.day.year,
                      snapshot.day.month,
                      snapshot.day.day + 1,
                    ),
                  ),
              ]
            : const <Object?>[],
        'newExpense': OutsideCopy.newExpense,
        'lockedPin': OutsideCopy.lockedPin,
        'lockedPinMessage': OutsideCopy.lockedPinMessage,
        'pinnedGone': OutsideCopy.pinnedGone,
        // outside: P4 — the + and lock glyphs ShortcutPublisher.kt draws.
        'addGlyph': ShortcutItems.addGlyph,
        'lockGlyph': ShortcutItems.lockGlyph,
      },
      'lineColors': {
        'light': _lineColors(AppTheme.buildLightTheme(palette)),
        'dark': _lineColors(AppTheme.buildDarkTheme(palette)),
      },
    };
  }

  /// When no snapshot could be read at all: surfaces offer nothing to
  /// record, and a tap opens the app.
  static Map<String, Object?> unavailable({
    required DateTime now,
    required ColorPalette palette,
  }) => build(
    OutsideSnapshot(
      now: now,
      day: DateTime(now.year, now.month, now.day),
      state: OutsideState.error,
      locked: true,
    ),
    palette: palette,
  );

  /// A shortcut's stable id: one per description, whatever its amount.
  static String shortcutId(String title) => 'usual:${title.toLowerCase()}';

  static Map<String, Object?> _item(
    OutsideItem item,
    SafeToSpendEntity today, {
    required bool locked,
  }) {
    final p = item.purchase;
    final currency = today.currency;
    final after = item.after;
    return {
      'slot': item.slot,
      'id': shortcutId(p.title),
      'uri': _uri(item, today.today),
      'amount': OutsideCopy.amount(p.amount, currency),
      'name': locked ? item.categoryName : p.title,
      'icon': item.categoryIcon,
      // outside: P1 — the category icon's MaterialIcons code point, which
      // the Android widget draws from the app's own icon font.
      'glyph': CategoryVisuals.iconFor(item.categoryIcon).codePoint,
      'onTab': p.tabId != null,
      'today': p.today == 0 || locked
          ? null
          : OutsideCopy.recordedToday(p.today),
      'spoken': OutsideCopy.recordAgainSpoken(
        title: p.title,
        value: p.amount,
        currency: currency,
        tab: p.tabName,
        today: p.today,
        locked: locked,
        category: item.categoryName,
      ),
      'added': OutsideCopy.added(
        title: p.title,
        value: p.amount,
        currency: currency,
        tab: p.tabName,
        category: item.categoryName,
        locked: locked,
      ),
      'undoSpoken': OutsideCopy.undoSpoken(
        title: p.title,
        value: p.amount,
        currency: currency,
        locked: locked,
        category: item.categoryName,
      ),
      'again': locked ? null : OutsideCopy.again(p.title),
      'removed': OutsideCopy.removed(
        title: locked ? '' : p.title,
        value: p.amount,
        currency: currency,
      ),
      if (after != null) 'after': _after(after),
    };
  }

  static Map<String, Object?> _after(SafeToSpendEntity e) {
    final over = e.overToday > 0;
    final used = e.dailySafeToSpend > 0
        ? e.todayDiscretionary / e.dailySafeToSpend
        : (e.todayDiscretionary > 0 ? 1.0 : 0.0);
    return {
      'over': over,
      'figure': OutsideCopy.tileFigure(e),
      'words': OutsideCopy.tileRestWords(e),
      'rest': OutsideCopy.rest(e),
      'progress': used.isFinite ? used.clamp(0.0, 1.0).toDouble() : 0.0,
      if (over) 'title': OutsideCopy.overTitle,
      if (over) 'stays': OutsideCopy.staysToday(e),
    };
  }

  static Map<String, Object?> _shortcut(
    OutsideItem item,
    String currency,
    DateTime day,
  ) {
    final p = item.purchase;
    final subtitle = OutsideCopy.shortcutSubtitle(
      today: p.today,
      tab: p.tabName,
    );
    return {
      'id': shortcutId(p.title),
      'rank': item.slot,
      'short': OutsideCopy.system(
        OutsideCopy.shortcutShort(
          title: p.title,
          value: p.amount,
          currency: currency,
        ),
      ),
      'long': OutsideCopy.system(
        OutsideCopy.shortcutLong(
          title: p.title,
          value: p.amount,
          currency: currency,
          today: p.today,
        ),
      ),
      if (subtitle != null) 'subtitle': OutsideCopy.system(subtitle),
      'icon': item.categoryIcon,
      'onTab': p.tabId != null,
      'uri': _uri(item, day),
      // outside: P4 — the icon's glyph and the outside window's first
      // words, so the midnight republish draws the same shortcuts.
      'glyph': ShortcutUsual.of(item, currency, day).glyph,
      'placeholder': ShortcutUsual.of(item, currency, day).placeholder,
    };
  }

  /// The record URI a surface stores for [item] (no key, no source).
  static String _uri(OutsideItem item, DateTime day) {
    final p = item.purchase;
    return OutsideRequest(
      source: OutsideSource.widget,
      key: '',
      title: p.title,
      note: p.note,
      amount: p.amount,
      categoryId: p.categoryId,
      tabId: p.tabId,
      day: day,
    ).toUri(template: true).toString();
  }

  static Map<String, Object?> _tile(OutsideSnapshot s) {
    final e = s.today;
    final locked = {
      'label': OutsideCopy.tileLockedTitle,
      'subtitle': OutsideCopy.tileUnlockToAdd,
      'bigLabel': OutsideCopy.tileLockedShort,
      'bigSubtitle': OutsideCopy.tileLockedShortSub,
      'spoken': OutsideCopy.tileLockedSpoken,
    };
    final Map<String, Object?> words;
    switch (s.state) {
      case OutsideState.ready when e != null:
        words = {
          'label': OutsideCopy.system(OutsideCopy.tileLeft(e)),
          'subtitle': OutsideCopy.tileTapToAdd,
          'spoken': OutsideCopy.tileSpoken(e),
          'bigLabel': OutsideCopy.system(OutsideCopy.tileFigure(e)),
          'bigSubtitle': OutsideCopy.tileRestWords(e),
        };
      case OutsideState.notStarted when s.budgetStart != null:
        final start = s.budgetStart!;
        words = {
          'label': OutsideCopy.tileStarts(start),
          'subtitle': s.budgetName ?? '',
          'spoken': OutsideCopy.tileStartsSpoken(s.budgetName ?? '', start),
          'bigLabel': OutsideCopy.tileStartsShort,
          'bigSubtitle': AppDates.dayMonth(start),
        };
      case OutsideState.ended:
        words = {
          'label': OutsideCopy.tileEnded,
          'subtitle': OutsideCopy.tileEndedSub,
          'spoken': OutsideCopy.tileEndedSpoken(s.budgetName ?? ''),
          'bigLabel': OutsideCopy.tileEndedShort,
          'bigSubtitle': OutsideCopy.tileEndedSub,
        };
      case OutsideState.noBudget:
        words = {
          'label': OutsideCopy.tileNoBudget,
          'subtitle': OutsideCopy.tileNoBudgetSub,
          'spoken': OutsideCopy.tileNoBudgetSpoken,
          'bigLabel': OutsideCopy.tileNoBudget,
          'bigSubtitle': OutsideCopy.tileNoBudgetShortSub,
        };
      default:
        words = {
          'label': OutsideCopy.tileError,
          'subtitle': OutsideCopy.tileErrorSub,
          'spoken': OutsideCopy.tileErrorSpoken,
          'bigLabel': OutsideCopy.tileError,
          'bigSubtitle': OutsideCopy.tileErrorSub,
        };
    }
    return {
      ...words,
      'locked': locked,
      'stale': OutsideCopy.tileStale,
      // outside: P5
      // The phone is locked and "Add from the lock screen" is on.
      'lockedOpen': {
        'label': OutsideCopy.tileLockedTitle,
        'subtitle': OutsideCopy.tileTapToAdd,
        'bigLabel': OutsideCopy.tileLockedShort,
        'bigSubtitle': OutsideCopy.tileTapToAdd,
        'spoken': OutsideCopy.tileLockedOpenSpoken,
      },
      // After midnight (asOf isn't today): no figure, a tap still adds.
      'staleWords': {
        'label': OutsideCopy.tileLockedTitle,
        'subtitle': OutsideCopy.tileTapToAdd,
        'bigLabel': OutsideCopy.tileLockedShort,
        'bigSubtitle': OutsideCopy.tileTapToAdd,
        'spoken': OutsideCopy.tileStaleSpoken,
      },
      // What a tap opens: Quick add while a budget runs today, else Today
      // ("Set it up here", "Start December").
      'opens': _opens(s),
    };
  }

  /// outside: P5 — `quickAdd` while the active budget runs today, else
  /// `today`.
  static String _opens(OutsideSnapshot s) =>
      s.state == OutsideState.ready && s.today != null ? 'quickAdd' : 'today';

  /// iOS 18's control documents no value line, so the figure is the title
  /// and the words go in its label.
  static Map<String, Object?> _control(OutsideSnapshot s) {
    final e = s.today;
    // outside: P5 — what VoiceOver says, what a tap opens, and the words
    // after midnight (no figure).
    final extra = {
      'opens': _opens(s),
      'stale': {
        'title': OutsideCopy.tileLockedTitle,
        'value': OutsideCopy.tileTapToAdd,
        'spoken': OutsideCopy.tileStaleSpoken,
      },
    };
    if (s.state == OutsideState.ready && e != null) {
      return {
        'title': OutsideCopy.tileFigure(e),
        'value': OutsideCopy.tileRestWords(e),
        'spoken': OutsideCopy.tileSpoken(e),
        ...extra,
      };
    }
    final tile = _tile(s);
    return {
      'title': tile['label'],
      'value': tile['subtitle'],
      'spoken': tile['spoken'],
      ...extra,
    };
  }

  static Map<String, String> _lineColors(ThemeData theme) {
    final line = theme.extension<LineTokens>()!;
    return {
      'spent': _hex(line.spent),
      'rest': _hex(line.brand),
      'over': _hex(line.over),
      'track': _hex(line.track),
    };
  }

  static String _hex(Color c) =>
      '#${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';
}
