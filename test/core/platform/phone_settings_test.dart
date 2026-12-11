import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/platform/phone_settings.dart';
import 'package:monivo/core/platform/system_ui_session.dart';

/// A notice that says "turn this on in Settings" carries the door to it,
/// and App lock doesn't lock on the way back.
void main() {
  final previous = PhoneSettings.opener;
  tearDown(() => PhoneSettings.opener = previous);

  testWidgets('waits for Monivo to be back on screen, inside a session', (
    tester,
  ) async {
    final inSession = <bool>[];
    PhoneSettings.opener = (page) async {
      inSession.add(SystemUiSession.isActive);
      return true;
    };

    var back = false;
    PhoneSettings.open(
      PhoneSettingsPage.notifications,
    ).then((_) => back = true);
    await tester.pump();
    expect(inSession, [true]);
    expect(back, isFalse, reason: 'still away in Settings');
    expect(SystemUiSession.isActive, isTrue);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(back, isTrue);
    expect(SystemUiSession.isActive, isFalse);
  });

  testWidgets('a page that could not open returns at once', (tester) async {
    PhoneSettings.opener = (page) async => false;
    expect(await PhoneSettings.open(PhoneSettingsPage.screenLock), isFalse);
    expect(SystemUiSession.isActive, isFalse);
  });
}
