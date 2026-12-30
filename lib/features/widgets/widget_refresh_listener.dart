import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/scheduler.dart';

import '../../core/events/refresh_bus.dart';

/// Subscribes to in-app data-change buses and refreshes every surface
/// outside the app (the home-screen widget, the notification, the
/// shortcuts, the tile: `OutsideSurfaces.refresh`) whenever relevant data
/// is modified.
///
/// This keeps the refresh decoupled from individual BLoCs while ensuring
/// the surfaces stay current after:
/// - Expense created / updated / deleted
/// - Budget created / updated / deleted / switched
/// - Bill created / updated / deleted / paid / unpaid / linked (bills set
///   aside from a budget change its Today's Safe Spending)
/// - Pay later tab changed (Record again names the tab a purchase goes on)
/// - Loan changed (money lent, borrowed or repaid changes what is left)
/// - Colour palette changed (the widget is drawn in the app's palette)
/// - App lock turned on or off (locked surfaces show categories, not names)
/// - A new calendar day, seen when the app resumes (the widget would
///   otherwise keep saying "Tap to update" after that tap)
/// - The app's language changed (Settings → Language): the surfaces are
///   worded again once the app's next frame has put the new language in
///   place (`L10nScope`)
class OutsideRefreshListener {
  final Future<void> Function() _refresh;

  /// Emits when the surfaces' look changes (the palette), if given.
  final Stream<Object?>? _appearanceChanges;

  /// Emits when App lock is turned on or off, if given.
  final Stream<Object?>? _lockChanges;

  /// Emits when the app's language changes, if given.
  final Stream<Object?>? _languageChanges;

  /// Completes once the new language is in place: after the app's next
  /// frame, when `L10nScope` has set it. Replaced in tests.
  final Future<void> Function() _languageSettled;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  bool _listening = false;

  /// Why the surfaces are about to refresh; buses notified together (a
  /// bill payment, an import) refresh them once.
  final Set<String> _reasons = {};
  late final RefreshCoalescer _update = RefreshCoalescer(() {
    final reason = _reasons.join(', ');
    _reasons.clear();
    // Stopped since it was asked for.
    if (!_listening) return;
    _run(reason);
  });

  OutsideRefreshListener({
    required Future<void> Function() refresh,
    Stream<Object?>? appearanceChanges,
    Stream<Object?>? lockChanges,
    Stream<Object?>? languageChanges,
    Future<void> Function()? languageSettled,
  }) : _refresh = refresh,
       _appearanceChanges = appearanceChanges,
       _lockChanges = lockChanges,
       _languageChanges = languageChanges,
       _languageSettled = languageSettled ?? _afterNextFrame;

  /// Two frames: the one that rebuilds MaterialApp with the new locale,
  /// and any its Localizations load needs.
  static Future<void> _afterNextFrame() async {
    await SchedulerBinding.instance.endOfFrame;
    await SchedulerBinding.instance.endOfFrame;
  }

  /// Starts listening to the change buses, appearance, lock and language
  /// changes.
  void startListening() {
    stopListening();
    _listening = true;
    void on(Stream<Object?>? changes, String reason) {
      if (changes == null) return;
      _subscriptions.add(changes.listen((_) => _request(reason)));
    }

    on(RefreshBuses.expenses.changes, 'expense change');
    on(RefreshBuses.budgets.changes, 'budget change');
    on(RefreshBuses.bills.changes, 'bill change');
    on(RefreshBuses.payLater.changes, 'pay later change');
    on(RefreshBuses.loans.changes, 'loan change');
    on(RefreshBuses.day.changes, 'new day');
    on(_appearanceChanges, 'appearance change');
    on(_lockChanges, 'lock change');
    final language = _languageChanges;
    if (language != null) {
      _subscriptions.add(
        language.listen((_) async {
          await _languageSettled();
          if (_listening) _request('language change');
        }),
      );
    }
  }

  /// Stops listening and releases resources.
  void stopListening() {
    _listening = false;
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
  }

  void _request(String reason) {
    _reasons.add(reason);
    _update();
  }

  Future<void> _run(String reason) async {
    try {
      developer.log(
        '[OutsideRefreshListener] Refreshing: $reason',
        name: 'OutsideRefreshListener',
      );
      await _refresh();
    } catch (e) {
      developer.log(
        '[OutsideRefreshListener] Refresh failed: $e',
        name: 'OutsideRefreshListener',
      );
    }
  }
}
