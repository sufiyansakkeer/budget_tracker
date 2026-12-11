import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_harness.dart';

/// The golden frame itself: what the 200 % goldens rely on.
void main() {
  Widget opener() => Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          key: const Key('open'),
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            builder: (_) => const SizedBox(
              key: Key('sheet'),
              height: 200,
              child: Text('Sheet'),
            ),
          ),
          child: const Text('Open'),
        ),
      ),
    ),
  );

  for (final scale in [1.0, 2.0]) {
    testWidgets('a pushed sheet gets the ${scale}x text scale and reduced '
        'motion', (tester) async {
      await tester.pumpWidget(
        goldenFrame(
          child: opener(),
          brightness: Brightness.light,
          textScale: scale,
        ),
      );
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();

      final sheet = tester.element(find.byKey(const Key('sheet')));
      expect(MediaQuery.textScalerOf(sheet).scale(10), 10 * scale);
      expect(MediaQuery.disableAnimationsOf(sheet), isTrue);
      // The home route agrees with the sheet.
      final home = tester.element(find.byKey(const Key('open')));
      expect(MediaQuery.textScalerOf(home).scale(10), 10 * scale);
    });
  }

  testWidgets('each variant starts from a fresh tree', (tester) async {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(
          goldenFrame(
            child: opener(),
            brightness: brightness,
            textScale: scale,
          ),
        );
        // Nothing the previous variant opened is still there.
        expect(find.byKey(const Key('sheet')), findsNothing);
        await tester.tap(find.byKey(const Key('open')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('sheet')), findsOneWidget);
      }
    }
  });

  testWidgets('state set in one variant does not carry into the next', (
    tester,
  ) async {
    await tester.pumpWidget(
      goldenFrame(
        child: const _Counter(),
        brightness: Brightness.light,
        textScale: 1,
      ),
    );
    await tester.tap(find.byKey(const Key('count')));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    await tester.pumpWidget(
      goldenFrame(
        child: const _Counter(),
        brightness: Brightness.light,
        textScale: 2,
      ),
    );
    expect(find.text('0'), findsOneWidget);
  });
}

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _count = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        key: const Key('count'),
        onPressed: () => setState(() => _count++),
        child: Text('$_count'),
      ),
    ),
  );
}
