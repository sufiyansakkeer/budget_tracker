import 'package:monivo/core/platform/phone_settings.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:monivo/features/settings/presentation/widgets/biometric_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BiometricTile', () {
    testWidgets('renders switch driven by BLoC state (off)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BiometricTile(enabled: false, onChanged: (_) {}),
          ),
        ),
      );

      final switchFinder = find.byType(Switch);
      expect(switchFinder, findsOneWidget);

      final switchWidget = tester.widget<Switch>(switchFinder);
      expect(switchWidget.value, false);
    });

    testWidgets('renders switch ON when BLoC state enabled', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: BiometricTile(enabled: true, onChanged: (_) {})),
        ),
      );

      final switchWidget = tester.widget<Switch>(find.byType(Switch));
      expect(switchWidget.value, true);
    });

    testWidgets('tapping switch dispatches onChanged with new value', (
      tester,
    ) async {
      bool? changedValue;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BiometricTile(
              enabled: false,
              onChanged: (v) => changedValue = v,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(Switch));
      await tester.pump();

      expect(changedValue, true);
    });

    testWidgets('switch disabled while busy', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BiometricTile(
              enabled: false,
              isBusy: true,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      final switchWidget = tester.widget<Switch>(find.byType(Switch));
      expect(switchWidget.onChanged, isNull);

      // Shows authenticating subtitle.
      expect(find.text('Authenticating...'), findsOneWidget);
    });

    testWidgets('shows friendly message as subtitle when provided', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BiometricTile(
              enabled: false,
              message:
                  'Biometric authentication isn\'t available on this device.',
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(
        find.text('Biometric authentication isn\'t available on this device.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'a message is a separate, announced line; the description stays '
      '(UX-069)',
      (tester) async {
        const note = "Not confirmed, so the app lock is still off.";
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: BiometricTile(
                enabled: false,
                message: note,
                onChanged: (_) {},
              ),
            ),
          ),
        );

        expect(
          find.textContaining('Locks after 30 seconds away.'),
          findsOneWidget,
        );
        expect(find.text(note), findsOneWidget);
        expect(
          find.ancestor(
            of: find.text(note),
            matching: find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.liveRegion == true,
            ),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('shows default subtitle when no message', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BiometricTile(enabled: false, onChanged: (_) {}),
          ),
        ),
      );

      expect(
        find.text(
          'Fingerprint, face or screen lock. Locks after 30 seconds away.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('no screen lock: says so, with the way to set one up', (
      tester,
    ) async {
      var setUp = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BiometricTile(
              enabled: false,
              message: SettingsBloc.noScreenLockMessage,
              onChanged: (_) {},
              onSetUpLock: () => setUp++,
            ),
          ),
        ),
      );

      expect(find.text(SettingsBloc.noScreenLockMessage), findsOneWidget);
      // The switch can't turn on until there is a lock.
      expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);

      await tester.tap(find.byKey(const Key('setUpScreenLock')));
      await tester.pump();
      expect(setUp, 1);
      expect(find.text(PhoneSettings.screenLockLabel), findsOneWidget);
    });
  });
}
