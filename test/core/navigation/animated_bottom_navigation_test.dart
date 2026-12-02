import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/navigation/animated_bottom_navigation.dart';
import 'package:monivo/core/navigation/app_nav_destinations.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/line_tokens.dart';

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
      expect(byId['activity']!.icon, Icons.format_list_bulleted);
      expect(byId['reports']!.icon, Icons.show_chart);
      expect(byId['plan']!.icon, Icons.map_outlined);
      expect(byId['plan']!.selectedIcon, Icons.map);
    },
  );

  testWidgets('the pill moves without animating (spec §5: switches '
      'instantly)', (tester) async {
    var selected = 0;
    late StateSetter setSelected;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: StatefulBuilder(
          builder: (context, setState) {
            setSelected = setState;
            return Scaffold(
              bottomNavigationBar: AnimatedBottomNavigation(
                destinations: appNavDestinations,
                selectedIndex: selected,
                onDestinationSelected: (i) => setState(() => selected = i),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    Finder pill(int i) => find.descendant(
      of: find.byKey(appNavDestinations[i].key),
      matching: find.byKey(const Key('nav_pill')),
    );
    expect(pill(0), findsOneWidget);
    expect(pill(1), findsNothing);

    setSelected(() => selected = 1);
    await tester.pump();
    // Held while the old page leaves (80 ms), then swapped whole.
    expect(pill(0), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 80));
    expect(pill(1), findsOneWidget);
    expect(pill(0), findsNothing);
    expect(tester.getSize(pill(1)), const Size(56, 30));
    expect(tester.hasRunningAnimations, isFalse);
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
    expect(plan.label, contains('Plan'));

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

  testWidgets('uses the C4 line tokens, not hard-coded colours', (
    tester,
  ) async {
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
    expect(styleOf('Plan').fontWeight, FontWeight.w600);
    expect(styleOf('Plan').color, scheme.onSurfaceVariant);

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
    final scaled = tester.getSize(find.text('Activity'));
    expect(scaled.height, lessThanOrEqualTo(16 * 1.25));
    expect(tester.takeException(), isNull);
  });
}
