import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/core/theme/line_tokens.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';
import 'package:monivo/features/settings/domain/entities/theme_mode_entity.dart';
import 'package:monivo/features/settings/presentation/bloc/theme/theme_bloc.dart';
import 'package:monivo/features/settings/presentation/bloc/theme/theme_state.dart';
import 'package:monivo/features/settings/presentation/pages/palette_selection_screen.dart';
import 'package:monivo/features/settings/presentation/widgets/palette_compare.dart';
import 'package:monivo/features/settings/presentation/widgets/palette_preview.dart';

import '../pages/settings_test_harness.dart';

/// The palette page's preview: a new palette arrives behind an edge, and
/// the handle pulls it back over the palette in use.
void main() {
  const width = 360.0;
  const rest = width - PaletteComparePreview.rest;

  /// Moved this far sideways, a finger is dragging; the handle moves from
  /// there.
  const slop = Offset(-20, 0);

  Future<void> pump(
    WidgetTester tester, {
    bool reduced = false,
    double height = 1000,
    TextDirection direction = TextDirection.ltr,
  }) async {
    final bloc = StaticThemeBloc(const ThemeState(mode: AppThemeMode.light));
    addTearDown(bloc.close);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, height);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: Directionality(textDirection: direction, child: child!),
        ),
        home: BlocProvider<ThemeBloc>.value(
          value: bloc,
          child: PaletteSelectionScreen(clock: () => DateTime(2026, 12, 9, 10)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final handle = find.byKey(PaletteComparePreview.handleKey);
  final previews = find.byType(PaletteTodayPreview, skipOffstage: false);
  Future<void> pick(WidgetTester tester, ColorPalette palette) =>
      tester.tap(find.byKey(PaletteSelectionScreen.chipKey(palette)));

  /// How far the top cover reaches, dp from the preview's left.
  double covered(WidgetTester tester) {
    final clip = find
        .ancestor(of: previews.last, matching: find.byType(ClipRect))
        .first;
    final box = tester.renderObject<RenderBox>(clip);
    return tester.widget<ClipRect>(clip).clipper!.getClip(box.size).right;
  }

  Color brand(WidgetTester tester, Finder of) =>
      Theme.of(tester.element(of)).extension<LineTokens>()!.brand;

  testWidgets('no handle while the palette in use is on show', (tester) async {
    await pump(tester);
    expect(previews, findsOneWidget);
    expect(handle, findsNothing);
  });

  testWidgets('the edge runs across and leaves the new colours; the handle '
      'looks in at the end', (tester) async {
    await pump(tester);
    await pick(tester, ColorPalette.lagoon);
    await tester.pump();
    expect(previews, findsNWidgets(2));
    expect(covered(tester), closeTo(0, 0.1));

    await tester.pump(const Duration(milliseconds: 130));
    expect(covered(tester), inExclusiveRange(40, width - 5));
    // Still off the preview.
    expect(tester.getCenter(handle).dx, greaterThan(width));

    await tester.pump(const Duration(milliseconds: 130));
    expect(covered(tester), width);
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle).dx, rest);
    expect(brand(tester, previews.first), isNot(brand(tester, previews.last)));
    expect(find.text(PalettePreviewBand.text), findsOneWidget);
  });

  testWidgets('the handle follows the finger one for one, names both sides, '
      'and stays where it is let go', (tester) async {
    await pump(tester);
    await pick(tester, ColorPalette.lagoon);
    await tester.pumpAndSettle();

    final finger = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 120));
    // Only touched: this could still be a scroll.
    expect(covered(tester), width);
    // Known to be a drag, the edge joins the handle, and nothing jumps.
    await finger.moveBy(const Offset(-20, 0));
    await tester.pump();
    expect(tester.getCenter(handle).dx, closeTo(rest, 0.01));
    await tester.pump(const Duration(milliseconds: 120));
    expect(covered(tester), closeTo(rest, 0.5));
    for (var moved = 20.0; moved <= 160; moved += 20) {
      await finger.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getCenter(handle).dx, closeTo(rest - moved, 0.01));
      expect(covered(tester), closeTo(rest - moved, 0.01));
    }
    await tester.pump(const Duration(milliseconds: 200));
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle).dx, closeTo(rest - 160, 0.01));
    expect(covered(tester), closeTo(rest - 160, 0.01));
    expect(find.text('Default, yours now'), findsOneWidget);
    expect(find.text(PalettePreviewBand.text), findsNothing);
  });

  testWidgets('let go near the end, or flicked there, it returns', (
    tester,
  ) async {
    await pump(tester);
    await pick(tester, ColorPalette.lagoon);
    await tester.pumpAndSettle();

    var finger = await tester.startGesture(tester.getCenter(handle));
    await finger.moveBy(slop);
    await finger.moveBy(const Offset(-20, 0));
    await tester.pump(const Duration(milliseconds: 200));
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle).dx, rest);
    expect(covered(tester), width);

    finger = await tester.startGesture(tester.getCenter(handle));
    await finger.moveBy(slop);
    await finger.moveBy(const Offset(-200, 0));
    await tester.pump(const Duration(milliseconds: 200));
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle).dx, closeTo(rest - 200, 0.01));

    await tester.fling(handle, const Offset(60, 0), 900);
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle).dx, rest);
    expect(find.text(PalettePreviewBand.text), findsOneWidget);
  });

  testWidgets('back and forth over the resting place, the names keep up', (
    tester,
  ) async {
    await pump(tester);
    await pick(tester, ColorPalette.lagoon);
    await tester.pumpAndSettle();
    final finger = await tester.startGesture(tester.getCenter(handle));
    await finger.moveBy(slop);
    for (var i = 0; i < 6; i++) {
      await finger.moveBy(Offset(i.isEven ? -40 : 40, 0));
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(tester.takeException(), isNull);
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.text(PalettePreviewBand.text), findsOneWidget);
    expect(find.text('Default, yours now'), findsNothing);
  });

  testWidgets('caught on its way back, it stops under the finger', (
    tester,
  ) async {
    await pump(tester);
    await pick(tester, ColorPalette.lagoon);
    await tester.pumpAndSettle();
    await tester.timedDrag(
      handle,
      const Offset(-200, 0),
      const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();
    await tester.fling(handle, const Offset(60, 0), 900);
    await tester.pump(const Duration(milliseconds: 16));
    final at = tester.getCenter(handle);
    expect(at.dx, inExclusiveRange(rest - 200, rest));

    final finger = await tester.startGesture(at);
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.getCenter(handle).dx, closeTo(at.dx, 0.5));
    await finger.moveBy(slop);
    await finger.moveBy(const Offset(-50, 0));
    await tester.pump();
    expect(tester.getCenter(handle).dx, closeTo(at.dx - 50, 0.5));
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('tapped on its way back, it stops, then goes on', (tester) async {
    await pump(tester);
    await pick(tester, ColorPalette.lagoon);
    await tester.pumpAndSettle();
    await tester.timedDrag(
      handle,
      const Offset(-200, 0),
      const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();
    await tester.fling(handle, const Offset(60, 0), 900);
    await tester.pump(const Duration(milliseconds: 16));
    final at = tester.getCenter(handle);
    final finger = await tester.startGesture(at);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getCenter(handle).dx, closeTo(at.dx, 0.5));
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle).dx, rest);
    expect(covered(tester), width);
  });

  testWidgets('a slanted swipe up the end of the preview, on the handle or '
      'off it, scrolls the page and leaves the edge alone', (tester) async {
    for (final onHandle in [false, true]) {
      for (final slant in [0.0, 0.2, 0.25, 0.3, -0.3]) {
        await tester.pumpWidget(const SizedBox());
        await pump(tester, height: 640);
        await tester.ensureVisible(
          find.byKey(PaletteSelectionScreen.chipKey(ColorPalette.lagoon)),
        );
        await tester.pumpAndSettle();
        await pick(tester, ColorPalette.lagoon);
        await tester.pumpAndSettle();
        final scroll = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        scroll.jumpTo(0);
        await tester.pump();
        final finger = await tester.startGesture(
          onHandle ? tester.getCenter(handle) : const Offset(rest, 200),
        );
        // Long enough down to be taken for a press.
        await tester.pump(const Duration(milliseconds: 150));
        expect(covered(tester), width);
        for (var i = 0; i < 25; i++) {
          await finger.moveBy(Offset(-4 * slant, -4));
          await tester.pump(const Duration(milliseconds: 8));
          expect(covered(tester), width, reason: 'slant $slant, step $i');
          expect(tester.getCenter(handle).dx, rest);
        }
        expect(scroll.pixels, greaterThan(50), reason: 'slant $slant');
        await finger.up();
        await tester.pumpAndSettle();
        expect(tester.getCenter(handle).dx, rest);
      }
    }
  });

  testWidgets('the handle takes a touch only around its pill', (tester) async {
    await pump(tester);
    await pick(tester, ColorPalette.lagoon);
    await tester.pumpAndSettle();
    expect(tester.getSize(handle), const Size(56, 72));
    await tester.dragFrom(
      tester.getRect(handle).topCenter - const Offset(0, 40),
      const Offset(-150, 0),
    );
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle).dx, rest);
    expect(covered(tester), width);
  });

  testWidgets('quick picks keep up and end on the last one alone', (
    tester,
  ) async {
    await pump(tester);
    for (final p in [
      ColorPalette.lagoon,
      ColorPalette.midnightIndigo,
      ColorPalette.oliveGrove,
      ColorPalette.graphiteCopper,
    ]) {
      await pick(tester, p);
      await tester.pump(const Duration(milliseconds: 60));
    }
    // Each edge runs on under the next.
    expect(previews.evaluate().length, greaterThan(3));
    await tester.pumpAndSettle();
    expect(previews, findsNWidgets(2));
    expect(
      brand(tester, find.byKey(const Key('palettePreview'))),
      PaletteLooks.line(ColorPalette.graphiteCopper, Brightness.light).brand,
    );
    expect(covered(tester), width);
    expect(tester.takeException(), isNull);
  });

  testWidgets('picking your own palette sends the new colours back', (
    tester,
  ) async {
    await pump(tester);
    await pick(tester, ColorPalette.lagoon);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final reached = covered(tester);
    await pick(tester, ColorPalette.defaultPalette);
    await tester.pump();
    expect(covered(tester), closeTo(reached, 0.5));
    expect(handle, findsNothing);
    await tester.pump(const Duration(milliseconds: 120));
    expect(covered(tester), lessThan(reached));
    await tester.pumpAndSettle();
    expect(previews, findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('reduced motion: the colours swap at once and the handle still '
      'works', (tester) async {
    await pump(tester, reduced: true);
    await pick(tester, ColorPalette.lagoon);
    await tester.pump();
    expect(covered(tester), width);
    expect(tester.getCenter(handle).dx, rest);

    final finger = await tester.startGesture(tester.getCenter(handle));
    await finger.moveBy(slop);
    await finger.moveBy(const Offset(-100, 0));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getCenter(handle).dx, closeTo(rest - 100, 0.01));
    expect(covered(tester), closeTo(rest - 100, 0.01));
    await finger.up();
    await tester.pump();
    expect(find.text('Default, yours now'), findsOneWidget);
  });

  testWidgets('leaving mid-run, or with a finger down, throws nothing', (
    tester,
  ) async {
    await pump(tester);
    await pick(tester, ColorPalette.lagoon);
    await tester.pump(const Duration(milliseconds: 80));
    await pick(tester, ColorPalette.oliveGrove);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);

    await pump(tester);
    await pick(tester, ColorPalette.lagoon);
    await tester.pumpAndSettle();
    final finger = await tester.startGesture(tester.getCenter(handle));
    await finger.moveBy(slop);
    await finger.moveBy(const Offset(-60, 0));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    await finger.up();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  });

  testWidgets('right to left, the edge and the handle are mirrored', (
    tester,
  ) async {
    await pump(tester, direction: TextDirection.rtl);
    await pick(tester, ColorPalette.lagoon);
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle).dx, PaletteComparePreview.rest);
    final finger = await tester.startGesture(tester.getCenter(handle));
    await finger.moveBy(-slop);
    await finger.moveBy(const Offset(100, 0));
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.getCenter(handle).dx,
      closeTo(PaletteComparePreview.rest + 100, 0.01),
    );
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a screen reader gets one preview and an adjustable that moves '
      'the edge; arrow keys do the same', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    await pick(tester, ColorPalette.lagoon);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('^Preview of Today')), findsOneWidget);

    const spoken = 'Compare with Default, your palette now';
    final slider = find.semantics.byLabel(spoken);
    expect(
      tester.getSemantics(find.bySemanticsLabel(spoken)),
      containsSemantics(
        isSlider: true,
        value: '100% Lagoon, the rest Default',
        hasDecreaseAction: true,
        hasIncreaseAction: false,
      ),
    );
    tester.semantics.decrease(slider);
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle).dx, closeTo(rest - 36, 0.01));
    expect(slider.evaluate().single.value, '88% Lagoon, the rest Default');
    // The reader's box moves with it.
    final node = tester.getSemantics(find.bySemanticsLabel(spoken));
    expect(node.rect.width, 56);

    tester.semantics.increase(slider);
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle).dx, rest);

    Focus.of(
      tester.element(
        find.descendant(of: handle, matching: find.byType(RawGestureDetector)),
      ),
    ).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle).dx, closeTo(rest - 72, 0.01));
    semantics.dispose();
  });
}
