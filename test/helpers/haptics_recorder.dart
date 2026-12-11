import 'package:monivo/core/feedback/app_haptics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records every haptic the app asks for, by its kind as Android's
/// `monivo/haptics` channel receives it ("confirm" for
/// `AppHaptics.confirm`).
///
/// It answers every other platform-channel call with null, as the test
/// binding's default does.
List<String> recordHaptics(WidgetTester tester) {
  final calls = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  const haptics = MethodChannel('monivo/haptics');
  AppHaptics.resetForTest();
  messenger.setMockMethodCallHandler(haptics, (call) async {
    calls.add((call.arguments as Map)['kind'] as String);
    return null;
  });
  messenger.setMockMethodCallHandler(SystemChannels.platform, (_) async {
    return null;
  });
  addTearDown(() {
    messenger.setMockMethodCallHandler(haptics, null);
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    AppHaptics.resetForTest();
  });
  return calls;
}

/// The haptics that carry a meaning: everything but pad keys going down.
extension HapticMeanings on List<String> {
  List<String> get meanings => where((h) => h != keyHaptic).toList();
}

/// What `AppHaptics.confirm` sends.
const confirmHaptic = 'confirm';

/// What `AppHaptics.threshold` sends.
const thresholdHaptic = 'threshold';

/// What `AppHaptics.key` sends.
const keyHaptic = 'key';

/// What `AppHaptics.reject` sends.
const rejectHaptic = 'reject';
