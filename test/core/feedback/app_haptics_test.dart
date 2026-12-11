import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/constants/preference_keys.dart';
import 'package:monivo/core/feedback/app_haptics.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/haptics_recorder.dart';

void main() {
  testWidgets('each meaning has its own kind on Android', (tester) async {
    final haptics = recordHaptics(tester);
    await AppHaptics.selection();
    await AppHaptics.confirm();
    await AppHaptics.threshold();
    await AppHaptics.toggle(true);
    await AppHaptics.toggle(false);
    await AppHaptics.reject();
    await AppHaptics.key();
    await AppHaptics.tick();
    await AppHaptics.edge();
    expect(haptics, [
      'selection',
      'confirm',
      'threshold',
      'toggleOn',
      'toggleOff',
      'reject',
      'key',
      'tick',
      'edge',
    ]);
  });

  testWidgets('a burst of ticks plays one', (tester) async {
    final haptics = recordHaptics(tester);
    await AppHaptics.tick();
    await AppHaptics.tick();
    await AppHaptics.tick();
    expect(haptics, ['tick']);
  });

  testWidgets('with Vibration off, nothing plays', (tester) async {
    final haptics = recordHaptics(tester);
    AppHaptics.enabled = false;
    await AppHaptics.confirm();
    await AppHaptics.reject();
    expect(haptics, isEmpty);
  });

  testWidgets('without the channel, Flutter\'s haptics stand in', (
    tester,
  ) async {
    final platform = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    const channel = MethodChannel('monivo/haptics');
    AppHaptics.resetForTest();
    messenger.setMockMethodCallHandler(
      channel,
      (_) => throw MissingPluginException(),
    );
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        platform.add(call.arguments as String);
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      AppHaptics.resetForTest();
    });

    await AppHaptics.confirm();
    await AppHaptics.threshold();
    expect(platform, [
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.mediumImpact',
    ]);
  });

  testWidgets('iOS uses Flutter\'s haptics', (tester) async {
    final haptics = recordHaptics(tester);
    final platform = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          platform.add(call.arguments as String);
        }
        return null;
      },
    );
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await AppHaptics.selection();
    debugDefaultTargetPlatformOverride = null;
    expect(haptics, isEmpty);
    expect(platform, ['HapticFeedbackType.selectionClick']);
  });

  test('the Vibration setting is saved and read back', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    addTearDown(AppHaptics.resetForTest);

    AppHaptics.load(prefs);
    expect(AppHaptics.enabled, isTrue);

    await AppHaptics.save(prefs, false);
    expect(AppHaptics.enabled, isFalse);
    expect(prefs.getBool(PreferenceKeys.hapticsEnabled), isFalse);

    AppHaptics.enabled = true;
    AppHaptics.load(prefs);
    expect(AppHaptics.enabled, isFalse);
  });
}
