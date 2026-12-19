/// outside: P5 — the opt-in "Add from the lock screen" (tile A).
///
/// Off by default. While it is on and App lock is off, the Android Quick
/// Settings tile opens Quick add over the lock screen (in its locked view)
/// instead of asking for the unlock first.
///
/// Stored in home_widget's shared store under [LockScreenAdd.key], the
/// store the tile already reads (`MonivoTileService.kt` reads it in
/// `onClick`), so the tile needs no refresh when it changes. It belongs to
/// this phone: a backup never carries it. App lock always wins: the tile
/// takes the opt-in only while the payload says App lock is off, and the
/// Settings row turns it off when App lock goes on.
library;

import 'dart:developer' as developer;

import 'package:home_widget/home_widget.dart';

/// Reads and writes the opt-in.
abstract interface class LockScreenAddStore {
  /// Whether it is on; false when it can't be read.
  Future<bool> read();

  Future<void> save(bool on);
}

/// [LockScreenAddStore] over home_widget's shared store.
class LockScreenAdd implements LockScreenAddStore {
  /// The key the tile reads (`MonivoTileService.LOCK_SCREEN_ADD_KEY`).
  static const String key = 'monivo_lock_screen_add';

  const LockScreenAdd();

  @override
  Future<bool> read() async {
    try {
      return await HomeWidget.getWidgetData<bool>(key, defaultValue: false) ??
          false;
    } catch (e) {
      developer.log(
        '[Outside] Reading "Add from the lock screen": $e',
        name: 'Outside',
      );
      return false;
    }
  }

  @override
  Future<void> save(bool on) async {
    try {
      await HomeWidget.saveWidgetData<bool>(key, on);
    } catch (e) {
      developer.log(
        '[Outside] Saving "Add from the lock screen": $e',
        name: 'Outside',
      );
    }
  }
}
