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

    testWidgets('"Authenticating…" takes the description\'s place while the '
        'phone asks, so the rows below stay still', (tester) async {
      for (final reduced in [false, true]) {
        Widget tile({required bool busy}) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Scaffold(
              body: Column(
                children: [
                  BiometricTile(
                    enabled: false,
                    isBusy: busy,
                    onChanged: (_) {},
                  ),
                  const Text('below'),
                ],
              ),
            ),
          ),
        );
        await tester.pumpWidget(tile(busy: false));
        await tester.pump(const Duration(seconds: 1));
        final below = tester.getTopLeft(find.text('below'));
        final words = find.text('Authenticating...');
        double opacity() => tester
            .widget<FadeTransition>(
              find
                  .ancestor(of: words, matching: find.byType(FadeTransition))
                  .first,
            )
            .opacity
            .value;

        await tester.pumpWidget(tile(busy: true));
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.getTopLeft(find.text('below')), below);
        if (!reduced) expect(opacity(), inExclusiveRange(0, 1));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.getTopLeft(find.text('below')), below);
        expect(words, findsOneWidget);
        final description = find.textContaining('Locks after 30 seconds');
        expect(tester.getTopLeft(words), tester.getTopLeft(description));
        expect(
          tester
              .widget<AnimatedOpacity>(
                find.ancestor(
                  of: description,
                  matching: find.byType(AnimatedOpacity),
                ),
              )
              .opacity,
          0,
        );

        await tester.pumpWidget(tile(busy: false));
        await tester.pump(const Duration(milliseconds: 60));
        expect(words, reduced ? findsNothing : findsOneWidget);
        expect(tester.getTopLeft(find.text('below')), below);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump();
        expect(words, findsNothing);
        expect(tester.getTopLeft(find.text('below')), below);
        await tester.pumpWidget(const SizedBox());
      }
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
