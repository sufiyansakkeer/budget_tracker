import 'dart:developer' as developer;

import 'package:home_widget/home_widget.dart';

/// Whether Monivo's home-screen widget is on the home screen, and a way to
/// ask the launcher to add it, for the Tools tab.
///
/// Every call fails soft: a platform that can't answer reads as "not added"
/// and "can't pin", so the row falls back to the written steps.
class HomeWidgetShortcut {
  const HomeWidgetShortcut();

  /// The provider the app registers (as `HomeWidgetService` updates it).
  static const String provider = 'HomeScreenWidgetProvider';
  static const String qualifiedProvider =
      'com.example.monivo.HomeScreenWidgetProvider';

  /// True once at least one Monivo widget is on the home screen. The iOS
  /// simulator always answers "none"; check on a device.
  Future<bool> isAdded() async {
    try {
      return (await HomeWidget.getInstalledWidgets()).isNotEmpty;
    } catch (e) {
      developer.log('Installed widgets unknown: $e', name: 'HomeWidget');
      return false;
    }
  }

  /// Whether the launcher can add the widget for us (Android 8 and later,
  /// on launchers that support it). Never on iOS.
  Future<bool> canPin() async {
    try {
      return await HomeWidget.isRequestPinWidgetSupported() ?? false;
    } catch (e) {
      developer.log('Pin support unknown: $e', name: 'HomeWidget');
      return false;
    }
  }

  /// Asks the launcher to add the widget. Returns as soon as the system
  /// dialog opens, before the person answers.
  Future<void> requestPin() async {
    try {
      await HomeWidget.requestPinWidget(
        name: provider,
        androidName: provider,
        qualifiedAndroidName: qualifiedProvider,
      );
    } catch (e) {
      developer.log('Pin request failed: $e', name: 'HomeWidget');
    }
  }
}
