import 'package:flutter/foundation.dart';

/// Tells the dock's + that an expense was just added, so it can show its
/// success tick (C4 spec §5 demo 8) without the shell rebuilding.
///
/// Whatever saves an expense calls [fire]; [NavAddButton] listens.
class AddSuccessSignal extends ChangeNotifier {
  AddSuccessSignal._();

  /// A signal of its own, for a test.
  @visibleForTesting
  AddSuccessSignal.forTest();

  /// Whether anything is listening; for tests.
  @override
  @visibleForTesting
  bool get hasListeners => super.hasListeners;

  /// The app's one signal.
  static final AddSuccessSignal instance = AddSuccessSignal._();

  /// An expense was added.
  void fire() => notifyListeners();
}
