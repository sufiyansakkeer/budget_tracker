// outside: P5 — Settings → Privacy → "Add from the lock screen": Android
// only, off by default, never on while App lock is on.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/outside/data/lock_screen_add.dart';
import 'package:monivo/features/outside/outside_copy.dart';
import 'package:monivo/features/outside/presentation/lock_screen_add_tile.dart';

import '../../helpers/haptics_recorder.dart';

class _Store implements LockScreenAddStore {
  bool on;
  final List<bool> saved = [];

  _Store([this.on = false]);

  @override
  Future<bool> read() async => on;

  @override
  Future<void> save(bool value) async {
    on = value;
    saved.add(value);
  }
}

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required _Store store,
    bool appLockOn = false,
    TargetPlatform platform = TargetPlatform.android,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: LockScreenAddTile(
            appLockOn: appLockOn,
            store: store,
            platform: platform,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  SwitchListTile tile(WidgetTester tester) => tester.widget<SwitchListTile>(
    find.byKey(const Key('settingsLockScreenAdd')),
  );

  testWidgets('not on iOS', (tester) async {
    await pump(tester, store: _Store(), platform: TargetPlatform.iOS);
    expect(find.byKey(const Key('settingsLockScreenAdd')), findsNothing);
  });

  testWidgets('off by default; turning it on saves it', (tester) async {
    final haptics = recordHaptics(tester);
    final store = _Store();
    await pump(tester, store: store);

    expect(tile(tester).value, isFalse);
    expect(find.text(OutsideCopy.lockScreenAddOff), findsOneWidget);

    await tester.tap(find.byKey(const Key('settingsLockScreenAdd')));
    await tester.pumpAndSettle();

    expect(tile(tester).value, isTrue);
    expect(store.saved, [true]);
    expect(find.text(OutsideCopy.lockScreenAddOn), findsOneWidget);
    expect(haptics, isNotEmpty);
  });

  testWidgets('App lock on: it rests off and says why', (tester) async {
    final store = _Store(true);
    await pump(tester, store: store, appLockOn: true);

    expect(tile(tester).value, isFalse);
    expect(tile(tester).onChanged, isNull);
    expect(find.text(OutsideCopy.lockScreenAddBlocked), findsOneWidget);
    // Turned off, not just hidden.
    expect(store.on, isFalse);
  });

  testWidgets('App lock going on turns it off for good', (tester) async {
    final store = _Store(true);
    await pump(tester, store: store);
    expect(tile(tester).value, isTrue);

    await pump(tester, store: store, appLockOn: true);
    expect(store.saved, [false]);

    await pump(tester, store: store);
    expect(tile(tester).value, isFalse);
  });
}
