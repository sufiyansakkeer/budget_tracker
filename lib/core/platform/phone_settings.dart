import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import 'system_ui_session.dart';
import '../../l10n/l10n.dart';

/// A page of the phone's own Settings that a notice points to.
enum PhoneSettingsPage {
  /// Monivo's notification settings.
  notifications,

  /// The phone's screen lock, which App lock needs.
  screenLock,
}

/// Opens a page of the phone's Settings, so a notice that says "turn this
/// on in Settings" carries the door to it.
///
/// Android opens Monivo's notification page, or the security page with the
/// screen lock. iPhone can only open Monivo's own page in Settings (where
/// Notifications is); it can't link to Face ID & Passcode, so
/// [canOpenScreenLock] is false there and the words say where to go.
abstract final class PhoneSettings {
  static const MethodChannel _channel = MethodChannel('monivo/phone_settings');

  /// Opens [page]; tests replace it.
  @visibleForTesting
  static Future<bool> Function(PhoneSettingsPage page) opener = _open;

  /// Whether this phone can open its screen-lock settings directly.
  static bool get canOpenScreenLock =>
      defaultTargetPlatform != TargetPlatform.iOS;

  /// The button that opens the screen-lock settings: iPhone can only open
  /// Monivo's own page in Settings.
  static String get screenLockLabel => canOpenScreenLock
      ? L10n.current.coreSetUpScreenLock
      : L10n.current.coreOpenSettings;

  /// Where to go once there, on a phone that can't link to it; null where
  /// the button lands on the page itself.
  static String? get screenLockHint =>
      canOpenScreenLock ? null : L10n.current.corePasscodeHint;

  /// Opens [page]; true when it opened. Leaving for Settings is a session
  /// the app opened itself ([SystemUiSession]): App lock doesn't lock on
  /// the way back, and the session lasts until Monivo is back on screen.
  static Future<bool> open(PhoneSettingsPage page) =>
      SystemUiSession.run(() async {
        final back = Completer<void>();
        final listener = AppLifecycleListener(
          onResume: () {
            if (!back.isCompleted) back.complete();
          },
        );
        try {
          final opened = await opener(page);
          if (opened) {
            await back.future.timeout(
              SystemUiSession.maxDuration,
              onTimeout: () {},
            );
          }
          return opened;
        } finally {
          listener.dispose();
        }
      });

  static Future<bool> _open(PhoneSettingsPage page) async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        return await launchUrl(
          Uri.parse('app-settings:'),
          mode: LaunchMode.externalApplication,
        );
      }
      return await _channel.invokeMethod<bool>(switch (page) {
            PhoneSettingsPage.notifications => 'notifications',
            PhoneSettingsPage.screenLock => 'screenLock',
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } catch (e) {
      debugPrint('[error] Opening the phone settings: $e');
      return false;
    }
  }
}
