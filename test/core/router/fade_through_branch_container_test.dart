import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/constants/app_motion.dart';
import 'package:monivo/core/navigation/tab_back_gesture.dart';
import 'package:monivo/core/router/app_page_transitions.dart';

/// A tab body whose State remembers how many times it was mounted and a
/// counter the test bumps, so state loss or a remount is detectable.
class _Tab extends StatefulWidget {
  final String name;
  const _Tab(this.name, {super.key});

  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> {
  static final Map<String, int> mounts = {};
  int counter = 0;

  @override
  void initState() {
    super.initState();
    mounts[widget.name] = (mounts[widget.name] ?? 0) + 1;
  }

  @override
  Widget build(BuildContext context) => Text('${widget.name}:$counter');
}

void main() {
  setUp(_TabState.mounts.clear);

  Widget harness(int index, {bool reduceMotion = false, TabBackGesture? back}) {
    return MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: FadeThroughBranchContainer(
          currentIndex: index,
          backGesture: back,
          children: const [
            _Tab('home', key: ValueKey('home')),
            _Tab('expenses', key: ValueKey('expenses')),
            _Tab('reports', key: ValueKey('reports')),
            _Tab('settings', key: ValueKey('settings')),
          ],
        ),
      ),
    );
  }

  // Hidden tabs are off stage, so every finder here must look off stage too.
  Finder tab(String name) => find.byKey(ValueKey(name), skipOffstage: false);

  bool isOffstage(WidgetTester tester, String name) {
    final offstage = tester.widget<Offstage>(
      find.ancestor(
        of: tab(name),
        matching: find.byType(Offstage, skipOffstage: false),
      ),
    );
    return offstage.offstage;
  }

  testWidgets('keeps every branch mounted and only shows the current one', (
    tester,
  ) async {
    await tester.pumpWidget(harness(0));
    for (final name in ['home', 'expenses', 'reports', 'settings']) {
      expect(tab(name), findsOneWidget);
      expect(isOffstage(tester, name), name != 'home');
    }
    // Only the current tab is visible.
    expect(find.text('home:0'), findsOneWidget);
    expect(find.text('reports:0'), findsNothing);
  });

  testWidgets('switching tabs preserves each tab\'s State', (tester) async {
    await tester.pumpWidget(harness(0));
    tester.state<_TabState>(tab('home')).counter = 7;

    await tester.pumpWidget(harness(2));
    await tester.pumpAndSettle();
    await tester.pumpWidget(harness(0));
    await tester.pumpAndSettle();

    expect(tester.state<_TabState>(tab('home')).counter, 7);
    expect(_TabState.mounts['home'], 1);
    expect(_TabState.mounts['reports'], 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  double opacityOf(WidgetTester tester, String name) => tester
      .widget<FadeTransition>(
        find
            .ancestor(
              of: tab(name),
              matching: find.byType(FadeTransition, skipOffstage: false),
            )
            .last,
      )
      .opacity
      .value;

  double dxOf(WidgetTester tester, String name) => tester
      .widget<Transform>(
        find
            .ancestor(
              of: tab(name),
              matching: find.byType(Transform, skipOffstage: false),
            )
            .first,
      )
      .transform
      .getTranslation()
      .x;

  Transform transformOf(WidgetTester tester, String name) =>
      tester.widget<Transform>(
        find
            .ancestor(
              of: tab(name),
              matching: find.byType(Transform, skipOffstage: false),
            )
            .first,
      );

  double scaleOf(WidgetTester tester, String name) =>
      transformOf(tester, name).transform.storage[0];

  ClipRRect clipOf(WidgetTester tester, String name) =>
      tester.widget<ClipRRect>(
        find
            .ancestor(
              of: tab(name),
              matching: find.byType(ClipRRect, skipOffstage: false),
            )
            .first,
      );

  bool semanticsExcluded(WidgetTester tester, String name) => tester
      .widget<ExcludeSemantics>(
        find
            .ancestor(
              of: tab(name),
              matching: find.byType(ExcludeSemantics, skipOffstage: false),
            )
            .first,
      )
      .excluding;

  testWidgets('nav_transition_timing: out 80 ms ease-in, then in 120 ms '
      'ease-out (spec §5 demo 6)', (tester) async {
    await tester.pumpWidget(harness(0));
    await tester.pumpWidget(harness(1));
    await tester.pump();

    // Both are on stage during the switch.
    expect(isOffstage(tester, 'home'), isFalse);
    expect(isOffstage(tester, 'expenses'), isFalse);

    // Halfway through the move out: home has moved left and faded on the
    // ease-in curve; the incoming page waits, invisible.
    await tester.pump(const Duration(milliseconds: 40));
    final out = AppMotion.lineIn.transform(0.5);
    expect(opacityOf(tester, 'home'), closeTo(1 - out, 0.01));
    expect(dxOf(tester, 'home'), closeTo(-16 * out, 0.1));
    expect(opacityOf(tester, 'expenses'), 0);
    expect(dxOf(tester, 'expenses'), 16);

    // The move out ends at 80 ms: home is gone, the new page not yet in.
    await tester.pump(const Duration(milliseconds: 40));
    expect(opacityOf(tester, 'home'), closeTo(0, 0.005));
    expect(dxOf(tester, 'home'), closeTo(-16, 0.05));
    expect(opacityOf(tester, 'expenses'), closeTo(0, 0.005));

    // Halfway through the move in (60 of 120 ms), on the ease-out curve.
    await tester.pump(const Duration(milliseconds: 60));
    final inn = AppMotion.lineOut.transform(0.5);
    expect(opacityOf(tester, 'expenses'), closeTo(inn, 0.01));
    expect(dxOf(tester, 'expenses'), closeTo(16 * (1 - inn), 0.1));

    // Done at 200 ms.
    await tester.pump(const Duration(milliseconds: 60));
    expect(opacityOf(tester, 'expenses'), closeTo(1, 0.001));
    expect(dxOf(tester, 'expenses'), closeTo(0, 0.01));
    await tester.pump(const Duration(milliseconds: 1));
    expect(tester.hasRunningAnimations, isFalse);
    expect(isOffstage(tester, 'home'), isTrue);
    expect(isOffstage(tester, 'expenses'), isFalse);
  });

  testWidgets('leaving_page_excluded_from_semantics: hidden from screen '
      'readers from the first frame of the switch', (tester) async {
    await tester.pumpWidget(harness(0));
    expect(semanticsExcluded(tester, 'home'), isFalse);

    await tester.pumpWidget(harness(1));
    // Same frame as the switch, before anything has moved.
    expect(semanticsExcluded(tester, 'home'), isTrue);
    expect(semanticsExcluded(tester, 'expenses'), isFalse);

    await tester.pump(const Duration(milliseconds: 40));
    expect(isOffstage(tester, 'home'), isFalse);
    expect(semanticsExcluded(tester, 'home'), isTrue);

    await tester.pumpAndSettle();
    expect(semanticsExcluded(tester, 'expenses'), isFalse);

    // Coming back restores it.
    await tester.pumpWidget(harness(0));
    expect(semanticsExcluded(tester, 'home'), isFalse);
    expect(semanticsExcluded(tester, 'expenses'), isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('every slot keeps the same wrapper chain in every state', (
    tester,
  ) async {
    const chain = [
      TickerMode,
      RepaintBoundary,
      ClipRRect,
      Transform,
      AnimatedBuilder,
      FadeTransition,
      ExcludeSemantics,
      ExcludeFocus,
      IgnorePointer,
      Offstage,
    ];
    void expectChain(String name) {
      final types = <Type>[];
      tester.element(tab(name)).visitAncestorElements((e) {
        final type = e.widget.runtimeType;
        if (chain.contains(type)) types.add(type);
        return e.widget is! FadeThroughBranchContainer;
      });
      expect(types, chain, reason: name);
    }

    await tester.pumpWidget(harness(0));
    for (final name in ['home', 'expenses', 'reports', 'settings']) {
      expectChain(name);
    }
    await tester.pumpWidget(harness(2));
    await tester.pump(const Duration(milliseconds: 40));
    for (final name in ['home', 'expenses', 'reports', 'settings']) {
      expectChain(name);
    }
    await tester.pumpAndSettle();
    for (final name in ['home', 'expenses', 'reports', 'settings']) {
      expectChain(name);
    }
  });

  testWidgets('bouncing back mid-switch continues from where it is', (
    tester,
  ) async {
    await tester.pumpWidget(harness(0));
    await tester.pumpWidget(harness(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final midOpacity = opacityOf(tester, 'home');
    final midDx = dxOf(tester, 'home');

    await tester.pumpWidget(harness(0));
    // Home picks up from its current place, never snapping back.
    expect(opacityOf(tester, 'home'), closeTo(midOpacity, 0.01));
    expect(dxOf(tester, 'home'), closeTo(midDx, 0.1));
    await tester.pumpAndSettle();
    expect(opacityOf(tester, 'home'), 1);
    expect(dxOf(tester, 'home'), 0);
    expect(isOffstage(tester, 'expenses'), isTrue);
  });

  testWidgets('rapid tab switching settles cleanly on the last tab', (
    tester,
  ) async {
    await tester.pumpWidget(harness(0));
    for (final index in [1, 2, 3, 0, 1]) {
      await tester.pumpWidget(harness(index));
      await tester.pump(const Duration(milliseconds: 30));
    }
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(tester.hasRunningAnimations, isFalse);
    expect(isOffstage(tester, 'expenses'), isFalse);
    for (final name in ['home', 'reports', 'settings']) {
      expect(isOffstage(tester, name), isTrue);
    }
    // Nothing was remounted along the way.
    expect(_TabState.mounts.values.every((n) => n == 1), isTrue);
  });

  testWidgets('switches instantly under reduced motion', (tester) async {
    await tester.pumpWidget(harness(0, reduceMotion: true));
    await tester.pumpWidget(harness(3, reduceMotion: true));
    await tester.pump();

    expect(tester.hasRunningAnimations, isFalse);
    expect(isOffstage(tester, 'settings'), isFalse);
    expect(isOffstage(tester, 'home'), isTrue);
  });

  group('Android back preview', () {
    testWidgets('Today shows behind and the tab shrinks with the thumb; '
        'sliding back puts it away', (tester) async {
      final back = TabBackGesture.forTest();
      await tester.pumpWidget(harness(2, back: back));
      expect(isOffstage(tester, 'home'), isTrue);

      back
        ..start(fromLeft: true)
        ..update(0.5);
      await tester.pump();
      final e = AppMotion.lineOut.transform(0.5);
      expect(isOffstage(tester, 'home'), isFalse);
      expect(opacityOf(tester, 'home'), 1);
      expect(dxOf(tester, 'home'), 0);
      expect(scaleOf(tester, 'home'), 1);
      expect(semanticsExcluded(tester, 'home'), isTrue);
      expect(scaleOf(tester, 'reports'), closeTo(1 - 0.08 * e, 0.001));
      expect(
        clipOf(tester, 'reports').borderRadius,
        BorderRadius.circular(24 * e),
      );
      expect(clipOf(tester, 'reports').clipBehavior, Clip.antiAlias);
      // Scaled about its centre, shifted 10 dp × e toward the swipe.
      final m = transformOf(tester, 'reports');
      expect(m.alignment, Alignment.center);
      expect(dxOf(tester, 'reports'), closeTo(10 * e, 0.01));

      back
        ..settle()
        ..update(0)
        ..end();
      await tester.pump();
      expect(isOffstage(tester, 'home'), isTrue);
      expect(scaleOf(tester, 'reports'), 1);
      expect(clipOf(tester, 'reports').clipBehavior, Clip.none);
      expect(_TabState.mounts, {
        'home': 1,
        'expenses': 1,
        'reports': 1,
        'settings': 1,
      });
    });

    testWidgets('a commit carries the tab on toward the swipe while Today '
        'stays settled', (tester) async {
      final back = TabBackGesture.forTest();
      await tester.pumpWidget(harness(3, back: back));
      back
        ..start(fromLeft: false)
        ..update(0.6);
      await tester.pump();
      final e = AppMotion.lineOut.transform(0.6);
      expect(dxOf(tester, 'settings'), closeTo(-10 * e, 0.01));

      back.commit();
      await tester.pumpWidget(harness(0, back: back));
      // Picked up where the preview left it.
      expect(dxOf(tester, 'settings'), closeTo(-10 * e, 0.01));
      expect(scaleOf(tester, 'settings'), closeTo(1 - 0.08 * e, 0.001));
      expect(opacityOf(tester, 'home'), 1);
      expect(dxOf(tester, 'home'), 0);
      expect(semanticsExcluded(tester, 'settings'), isTrue);
      back.consumeCommit();

      // Gone by 72 ms; at 48 dp and 0.9 by 120 ms.
      await tester.pump(const Duration(milliseconds: 72));
      expect(opacityOf(tester, 'settings'), closeTo(0, 0.005));
      await tester.pump(const Duration(milliseconds: 48));
      expect(dxOf(tester, 'settings'), closeTo(-48, 0.05));
      expect(scaleOf(tester, 'settings'), closeTo(0.9, 0.001));
      expect(opacityOf(tester, 'home'), 1);
      await tester.pumpAndSettle();
      expect(isOffstage(tester, 'settings'), isTrue);
      expect(scaleOf(tester, 'settings'), 1);
    });

    testWidgets('reduced motion shows no preview', (tester) async {
      final back = TabBackGesture.forTest();
      await tester.pumpWidget(harness(2, back: back, reduceMotion: true));
      back
        ..start(fromLeft: true)
        ..update(0.5);
      await tester.pump();
      expect(isOffstage(tester, 'home'), isTrue);
      expect(scaleOf(tester, 'reports'), 1);
    });

    testWidgets('a tap on Today is a plain switch, not a back commit', (
      tester,
    ) async {
      final back = TabBackGesture.forTest();
      await tester.pumpWidget(harness(2, back: back));
      await tester.pumpWidget(harness(0, back: back));
      await tester.pump(const Duration(milliseconds: 40));
      expect(scaleOf(tester, 'reports'), 1);
      expect(dxOf(tester, 'reports'), lessThan(0), reason: 'out to the start');
      await tester.pumpAndSettle();
    });
  });
}
