import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/constants/preference_keys.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/navigation/animated_bottom_navigation.dart';
import 'package:monivo/core/navigation/app_nav_destinations.dart';
import 'package:monivo/core/navigation/nav_glide.dart';
import 'package:monivo/core/navigation/nav_icon_moment.dart';
import 'package:monivo/core/navigation/tab_back_gesture.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/dock_pill.dart';
import '../../helpers/haptics_recorder.dart';

void main() {
  Widget harness({
    required int selectedIndex,
    required ValueChanged<int> onSelected,
    bool reduceMotion = false,
    ThemeData? theme,
  }) {
    return MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Scaffold(
          body: const SizedBox.expand(),
          bottomNavigationBar: AnimatedBottomNavigation(
            destinations: appNavDestinations,
            selectedIndex: selectedIndex,
            onDestinationSelected: onSelected,
          ),
        ),
      ),
    );
  }

  testWidgets('renders every destination with its key and label', (
    tester,
  ) async {
    await tester.pumpWidget(harness(selectedIndex: 0, onSelected: (_) {}));
    for (final d in appNavDestinations) {
      expect(find.byKey(d.key), findsOneWidget);
      expect(find.text(d.label), findsOneWidget);
    }
  });

  testWidgets('reports the tapped index, including re-taps', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(harness(selectedIndex: 1, onSelected: taps.add));

    await tester.tap(find.byKey(appNavDestinations[3].key));
    await tester.pump();
    await tester.tap(find.byKey(appNavDestinations[1].key));
    await tester.pump();

    expect(taps, [3, 1]);
  });

  test(
    'icons: outlined when idle, filled when selected where a fill exists',
    () {
      final byId = {for (final d in appNavDestinations) d.id: d};
      expect(byId['today']!.icon, Icons.route_outlined);
      expect(byId['today']!.selectedIcon, Icons.route);
      expect(byId['spending']!.icon, Icons.receipt_long_outlined);
      expect(byId['spending']!.selectedIcon, Icons.receipt_long);
      expect(byId['plan']!.icon, Icons.map_outlined);
      expect(byId['plan']!.selectedIcon, Icons.map);
      expect(byId['settings']!.icon, Icons.settings_outlined);
      expect(byId['settings']!.selectedIcon, Icons.settings);
    },
  );

  /// The dock on its own, with the selection held here: [tap] reports
  /// what the dock asked for, and [select] changes it from outside.
  Future<({List<int> taps, void Function(int) select})> pumpDock(
    WidgetTester tester, {
    int initial = 0,
    bool reduceMotion = false,
    TabBackGesture? back,
    MediaQueryData? media,
  }) async {
    var selected = initial;
    final taps = <int>[];
    late StateSetter setSelected;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: reduceMotion,
              accessibleNavigation: media?.accessibleNavigation,
              systemGestureInsets: media?.systemGestureInsets,
            ),
            child: StatefulBuilder(
              builder: (context, setState) {
                setSelected = setState;
                return Scaffold(
                  body: const SizedBox.expand(),
                  bottomNavigationBar: AnimatedBottomNavigation(
                    destinations: appNavDestinations,
                    selectedIndex: selected,
                    backGesture: back,
                    onDestinationSelected: (i) {
                      taps.add(i);
                      setState(() => selected = i);
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (taps: taps, select: (int i) => setSelected(() => selected = i));
  }

  testWidgets('the pill glides to the new tab: stretched on the way, '
      'never past 128 dp, and landing with a squash', (tester) async {
    final dock = await pumpDock(tester);
    expect(dockPillOn(tester), 'today');
    expect(dockLitTab(tester), 'today');

    dock.select(3);
    await tester.pump();
    // The tab lights when the old page has gone (80 ms).
    expect(dockLitTab(tester), 'today');
    await tester.pump(const Duration(milliseconds: 60));
    final mid = dockPillRect(tester);
    expect(mid.width, greaterThan(GlideSpan.width), reason: 'stretched');
    expect(mid.width, lessThanOrEqualTo(GlideSpan.maxStretch + 0.01));
    expect(dockPillPainter(tester).squash, lessThan(1), reason: 'thinner');
    await tester.pump(const Duration(milliseconds: 21));
    expect(dockLitTab(tester), 'settings');
    await tester.pump(const Duration(milliseconds: 90));
    expect(
      dockPillPainter(tester).squash,
      greaterThan(1),
      reason: 'the landing squash',
    );
    await tester.pumpAndSettle();
    expect(dockPillOn(tester), 'settings');
    expect(dockPillPainter(tester).squash, 1);
  });

  testWidgets('a new target mid-glide starts from where the pill is', (
    tester,
  ) async {
    final dock = await pumpDock(tester);
    dock.select(3);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final before = dockPillRect(tester);
    dock.select(1);
    await tester.pump();
    final after = dockPillRect(tester);
    expect((after.left - before.left).abs(), lessThan(1));
    expect((after.right - before.right).abs(), lessThan(1));
    await tester.pumpAndSettle();
    expect(dockPillOn(tester), 'spending');
  });

  testWidgets('tapping the current tab squashes the pill in place', (
    tester,
  ) async {
    final dock = await pumpDock(tester, initial: 2);
    final rest = dockPillRect(tester);
    await tester.tap(find.byKey(appNavDestinations[2].key));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(dockPillPainter(tester).squash, lessThan(1));
    expect(dockPillRect(tester), rest, reason: 'nothing travels');
    expect(find.byType(NavIconMoment), findsNothing, reason: 'no moment');
    await tester.pumpAndSettle();
    expect(dock.taps, [2], reason: 'the shell still hears the re-tap');
  });

  testWidgets('the new tab plays its icon moment once, then the plain icon', (
    tester,
  ) async {
    final dock = await pumpDock(tester);
    dock.select(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.descendant(
        of: find.byKey(appNavDestinations[1].key),
        matching: find.byType(NavIconMoment),
      ),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    final moment = tester.widget<NavIconMoment>(
      find.descendant(
        of: find.byKey(appNavDestinations[1].key),
        matching: find.byType(NavIconMoment),
      ),
    );
    expect(moment.t, 1, reason: 'at rest it draws the plain icon');
  });

  testWidgets('Spending prints its receipt and Settings turns its gear: '
      'transform and clip only, ending on the plain icon', (tester) async {
    Future<Widget> momentAt(String id, double t) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: NavIconMoment(
              id: id,
              icon: const Icon(Icons.settings, size: 24),
              t: t,
              size: 24,
              dot: const Color(0xFFF5501A),
            ),
          ),
        ),
      );
      return tester.widget(find.byType(NavIconMoment));
    }

    // Mid-way the receipt is cut short and moved up; the gear is turned.
    await momentAt('spending', 0.4);
    expect(find.byType(ClipRect), findsOneWidget);
    expect(find.byType(Transform), findsOneWidget);
    await momentAt('settings', 0.4);
    final turn = tester.widget<Transform>(find.byType(Transform));
    expect(turn.transform.getRotation().entry(0, 0), lessThan(1));
    expect(find.byType(Opacity), findsNothing);

    // At rest both draw the plain icon.
    for (final id in ['spending', 'settings']) {
      await momentAt(id, 1);
      expect(find.byType(Transform), findsNothing);
      expect(find.byType(ClipRect), findsNothing);
    }
  });

  testWidgets('reduced motion: the pill and the light jump; no moment', (
    tester,
  ) async {
    final dock = await pumpDock(tester, reduceMotion: true);
    dock.select(3);
    await tester.pump();
    expect(dockPillOn(tester), 'settings');
    expect(dockLitTab(tester), 'settings');
    expect(find.byType(NavIconMoment), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  group('dragging along the dock', () {
    Offset iconOf(WidgetTester tester, int i) => tester.getCenter(
      find
          .descendant(
            of: find.byKey(appNavDestinations[i].key),
            matching: find.byType(Icon),
          )
          .first,
    );

    testWidgets('the pill follows the finger, ticks at each tab and opens '
        'the one under it on release', (tester) async {
      final haptics = recordHaptics(tester);
      final dock = await pumpDock(tester);
      final gesture = await tester.startGesture(iconOf(tester, 0));
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump();
      final to = iconOf(tester, 2);
      await gesture.moveTo(to);
      await tester.pump();
      expect(dockPillRect(tester).center.dx, closeTo(to.dx, 0.01));
      expect(dockLitTab(tester), 'plan', reason: 'the tab under it lights');
      expect(dock.taps, isEmpty, reason: 'nothing opens until release');
      expect(haptics.where((h) => h == 'tick'), isNotEmpty);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(dock.taps, [2]);
      expect(haptics.last, 'selection');
      expect(dockPillOn(tester), 'plan');
      expect(dockLitTab(tester), 'plan');
    });

    testWidgets('past the last tab it gives a quarter of the pull', (
      tester,
    ) async {
      await pumpDock(tester);
      final last = iconOf(tester, 3);
      final gesture = await tester.startGesture(iconOf(tester, 2));
      await gesture.moveTo(last + const Offset(40, 0));
      await tester.pump();
      expect(dockPillRect(tester).center.dx, closeTo(last.dx + 10, 0.01));
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('moving off the dock cancels: the bar greys and the pill '
        'goes home; coming back carries on', (tester) async {
      final dock = await pumpDock(tester, initial: 1);
      final line = AppTheme.lightTheme.extension<LineTokens>()!;
      final gesture = await tester.startGesture(iconOf(tester, 1));
      await gesture.moveTo(iconOf(tester, 3));
      await tester.pump();
      await gesture.moveBy(const Offset(0, -120));
      await tester.pump();
      expect(dockPillPainter(tester).bar, line.track);
      expect(dockLitTab(tester), 'spending');
      await tester.pump(const Duration(milliseconds: 250));
      expect(dockPillOn(tester), 'spending');

      // Back down: the drag carries on.
      await gesture.moveTo(iconOf(tester, 3));
      await tester.pump();
      expect(dockPillPainter(tester).bar, line.brand);
      expect(dockLitTab(tester), 'settings');
      await gesture.moveBy(const Offset(0, -120));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(dock.taps, isEmpty);
      expect(dockPillOn(tester), 'spending');
    });

    testWidgets('a drag from the system gesture inset is left alone', (
      tester,
    ) async {
      final dock = await pumpDock(
        tester,
        media: const MediaQueryData(
          systemGestureInsets: EdgeInsets.symmetric(horizontal: 48),
        ),
      );
      final gesture = await tester.startGesture(
        Offset(10, iconOf(tester, 0).dy),
      );
      await gesture.moveBy(const Offset(200, 0));
      await tester.pump();
      expect(dockPillOn(tester), 'today');
      await gesture.up();
      await tester.pumpAndSettle();
      expect(dock.taps, isEmpty);
    });
  });

  group('Android back preview', () {
    testWidgets('the pill reaches toward Today with the thumb and Today '
        'lights past 30 %', (tester) async {
      final back = TabBackGesture.forTest();
      await pumpDock(tester, initial: 2, back: back);
      final rest = dockPillRect(tester);
      back.start(fromLeft: true);
      back.update(0.2);
      await tester.pump();
      final small = dockPillRect(tester);
      expect(small.left, lessThan(rest.left));
      expect(small.right, rest.right, reason: 'the trailing edge stays');
      expect(dockLitTab(tester), 'plan');

      back.update(1);
      await tester.pump();
      final full = dockPillRect(tester);
      final today = tester.getCenter(
        find
            .descendant(
              of: find.byKey(appNavDestinations[0].key),
              matching: find.byType(Icon),
            )
            .first,
      );
      // 80 % of the way to Today's pill, with no stretch limit.
      final homeLeft = today.dx - GlideSpan.width / 2;
      expect(full.left, closeTo(rest.left + (homeLeft - rest.left) * 0.8, 0.5));
      expect(dockLitTab(tester), 'today');

      // Slid back: the preview eases away and Plan is lit again.
      back
        ..settle()
        ..update(0)
        ..end();
      await tester.pump();
      // Plan lights again and replays its moment, whose panels scale
      // from their edges; the pill is measured once they have settled.
      await tester.pump(NavIconMoment.duration);
      expect(dockPillOn(tester), 'plan');
      expect(dockLitTab(tester), 'plan');
    });

    testWidgets('a commit glides home from the preview\'s shape', (
      tester,
    ) async {
      final back = TabBackGesture.forTest();
      final dock = await pumpDock(tester, initial: 3, back: back);
      back.start(fromLeft: true);
      back.update(0.6);
      await tester.pump();
      final preview = dockPillRect(tester);

      back.commit();
      dock.select(0);
      await tester.pump();
      final first = dockPillRect(tester);
      expect((first.left - preview.left).abs(), lessThan(1));
      expect((first.right - preview.right).abs(), lessThan(1));
      expect(dockLitTab(tester), 'today', reason: 'already lit, no lag');
      back.consumeCommit();
      await tester.pumpAndSettle();
      expect(dockPillOn(tester), 'today');
    });
  });

  group('the one-time drag hint', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      getIt.registerSingleton<SharedPreferences>(prefs);
    });

    tearDown(() => getIt.unregister<SharedPreferences>());

    testWidgets('shows after the first tapped switch, once', (tester) async {
      await pumpDock(tester);
      await tester.tap(find.byKey(appNavDestinations[1].key));
      await tester.pump();
      expect(find.text(AnimatedBottomNavigation.dragHint), findsNothing);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(AnimatedBottomNavigation.dragHint), findsOneWidget);
      expect(prefs.getBool(PreferenceKeys.dockDragHintShown), isTrue);
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(appNavDestinations[2].key));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(AnimatedBottomNavigation.dragHint), findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('not with a screen reader, and not once shown before', (
      tester,
    ) async {
      await pumpDock(
        tester,
        media: const MediaQueryData(accessibleNavigation: true),
      );
      await tester.tap(find.byKey(appNavDestinations[1].key));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(AnimatedBottomNavigation.dragHint), findsNothing);
      await tester.pumpAndSettle();

      await prefs.setBool(PreferenceKeys.dockDragHintShown, true);
      await pumpDock(tester);
      await tester.tap(find.byKey(appNavDestinations[2].key));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(AnimatedBottomNavigation.dragHint), findsNothing);
      await tester.pumpAndSettle();
    });
  });

  testWidgets('settles immediately under reduced motion', (tester) async {
    await tester.pumpWidget(
      harness(selectedIndex: 0, onSelected: (_) {}, reduceMotion: true),
    );
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('semantics: buttons with labels and a selected flag', (
    tester,
  ) async {
    await tester.pumpWidget(harness(selectedIndex: 3, onSelected: (_) {}));
    final plan = tester.getSemantics(find.byKey(appNavDestinations[3].key));
    expect(plan.hasFlag(SemanticsFlag.isButton), isTrue);
    expect(plan.hasFlag(SemanticsFlag.isSelected), isTrue);
    expect(plan.label, contains('Settings'));

    final home = tester.getSemantics(find.byKey(appNavDestinations[0].key));
    expect(home.hasFlag(SemanticsFlag.isSelected), isFalse);
  });

  // UX-111: the label and a tooltip of the same text were both in the
  // tree ("Home, Home"), and nothing said where the tab sits.
  testWidgets('semantics: the name once, then the tab position', (
    tester,
  ) async {
    await tester.pumpWidget(harness(selectedIndex: 0, onSelected: (_) {}));
    final count = appNavDestinations.length;
    for (var i = 0; i < count; i++) {
      final node = tester.getSemantics(find.byKey(appNavDestinations[i].key));
      expect(
        node.label,
        '${appNavDestinations[i].label}\nTab ${i + 1} of $count',
      );
      expect(node.tooltip, isEmpty);
    }
  });

  testWidgets('every tap target meets the 48dp minimum', (tester) async {
    await tester.pumpWidget(harness(selectedIndex: 0, onSelected: (_) {}));
    for (final d in appNavDestinations) {
      final size = tester.getSize(find.byKey(d.key));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(size.width, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('uses the line tokens, not hard-coded colours', (tester) async {
    await tester.pumpWidget(
      harness(selectedIndex: 0, onSelected: (_) {}, theme: AppTheme.darkTheme),
    );
    await tester.pumpAndSettle();
    final material = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(AnimatedBottomNavigation),
            matching: find.byType(Material),
          )
          .first,
    );
    final line = AppTheme.darkTheme.extension<LineTokens>()!;
    // The dock sits on `nav-bg` under a `hair` top line.
    expect(material.color, line.navBg);
    final border =
        tester
                .widgetList<DecoratedBox>(
                  find.descendant(
                    of: find.byType(AnimatedBottomNavigation),
                    matching: find.byType(DecoratedBox),
                  ),
                )
                .map((b) => b.decoration)
                .whereType<BoxDecoration>()
                .firstWhere((d) => d.border != null)
                .border!
            as Border;
    expect(border.top.color, line.hair);
    expect(border.top.width, 1);
  });

  testWidgets('dock padding 6 / 4 / 22 around 56 dp items', (tester) async {
    await tester.pumpWidget(harness(selectedIndex: 0, onSelected: (_) {}));
    final dock = tester.getRect(find.byType(AnimatedBottomNavigation));
    final today = tester.getRect(find.byKey(appNavDestinations[0].key));
    expect(today.height, 56);
    expect(today.top - dock.top, 1 + 6, reason: 'hairline + 6 dp');
    expect(dock.bottom - today.bottom, 22);
    expect(today.left - dock.left, 4);
  });

  testWidgets('labels: 12 dp, fg 700 when active, muted 600 otherwise; '
      'capped at 16 dp under large text', (tester) async {
    await tester.pumpWidget(harness(selectedIndex: 0, onSelected: (_) {}));
    final scheme = AppTheme.lightTheme.colorScheme;
    TextStyle styleOf(String label) => tester
        .widget<DefaultTextStyle>(
          find
              .ancestor(
                of: find.text(label),
                matching: find.byType(DefaultTextStyle),
              )
              .first,
        )
        .style;
    expect(styleOf('Today').fontSize, 12);
    expect(styleOf('Today').fontWeight, FontWeight.w700);
    expect(styleOf('Today').color, scheme.onSurface);
    expect(styleOf('Settings').fontWeight, FontWeight.w600);
    expect(styleOf('Settings').color, scheme.onSurfaceVariant);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            bottomNavigationBar: AnimatedBottomNavigation(
              destinations: appNavDestinations,
              selectedIndex: 0,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      ),
    );
    final scaled = tester.getSize(find.text('Spending'));
    expect(scaled.height, lessThanOrEqualTo(16 * 1.25));
    expect(tester.takeException(), isNull);
  });
}
