import 'package:flutter/foundation.dart';

/// "Set up on Today": the + with no budget closes its sheet and asks Home's
/// set-up to focus its amount. The ask waits until Home's set-up is on
/// screen to take it (it may still be on its way there).
abstract final class HomeSetUpFocus {
  /// What New expense closes with to ask for it.
  static const String route = 'home-set-up';

  /// True while an ask is waiting.
  static final ValueNotifier<bool> requested = ValueNotifier(false);

  static void request() => requested.value = true;

  /// Takes the waiting ask, if any.
  static bool take() {
    if (!requested.value) return false;
    requested.value = false;
    return true;
  }
}
