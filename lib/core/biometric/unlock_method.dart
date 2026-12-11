import 'package:local_auth/local_auth.dart';

/// How the phone will confirm it's the user, as far as the app can tell:
/// the lock screen says it in its "how it unlocks" line.
///
/// The prompt accepts biometrics or the phone's own screen lock
/// (`biometricOnly: false`), so with nothing enrolled it is the screen
/// lock.
enum UnlockMethod {
  /// A fingerprint, and no face.
  fingerprint,

  /// A face, and no fingerprint.
  face,

  /// Biometrics the platform doesn't name (Android reports only strong or
  /// weak), or more than one kind.
  biometrics,

  /// Nothing enrolled: the PIN, pattern, password or passcode.
  screenLock;

  /// The method for the enrolled [types] (`getAvailableBiometrics`).
  static UnlockMethod fromTypes(Iterable<BiometricType> types) {
    final set = types.toSet();
    if (set.isEmpty) return screenLock;
    final finger = set.contains(BiometricType.fingerprint);
    final face = set.contains(BiometricType.face);
    if (finger && !face && set.length == 1) return fingerprint;
    if (face && !finger && set.length == 1) return UnlockMethod.face;
    return biometrics;
  }
}
