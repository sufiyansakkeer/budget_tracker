/// Settings rows that belong to this device and never travel in a backup.
///
/// A restore keeps the device's own value of each: a backup made before the
/// app lock was turned on, or a crafted one, must not switch it off without
/// the prompt that Settings asks for.
abstract final class DeviceOnlySettings {
  /// Whether the app lock is on.
  static const String appLock = 'biometricEnabled';

  static const Set<String> keys = {appLock};
}
