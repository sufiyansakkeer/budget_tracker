import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/dashboard/presentation/line/line_row_layout.dart';
import 'package:monivo/features/dashboard/presentation/line/platform_painter.dart';
import 'package:monivo/features/onboarding/presentation/widgets/day_bar_preview.dart';

/// Home's day bar as Welcome and Amount draw it (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.1 item 5 and §2.2).
void main() {
  Widget host(
    Widget bar, {
    bool reduced = false,
    double textScale = 1,
    ThemeData? theme,
  }) => MaterialApp(
    theme: theme ?? AppTheme.lightTheme,
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 640),
        disableAnimations: reduced,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 320, child: bar),
          ),
        ),
      ),
    ),
  );

  DayBarPreviewState bar(WidgetTester tester) =>
      tester.state<DayBarPreviewState>(find.byType(DayBarPreview));

  testWidgets('Home\'s sizes: the row and bracket, then the words', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const DayBarPreview(
          words: DayBarWords(figure: '₹967.74', words: 'left today'),
        ),
      ),
    );

    expect(
      tester.getSize(find.byKey(DayBarPreview.drawingKey)),
      const Size(320, PlatformPainter.height),
    );
    final top = tester.getTopLeft(find.byType(DayBarPreview)).dy;
    expect(
      tester.getTopLeft(find.byKey(DayBarPreview.drawingKey)).dy - top,
      RowLayout.mapAbove,
    );
    expect(find.text('₹967.74 left today', findRichText: true), findsOneWidget);
    // Under the bracket, from its start.
    final words = find.byType(DayBarWords);
    expect(tester.getTopLeft(words).dx, 20);
    expect(
      tester.getTopLeft(words).dy,
      tester.getBottomLeft(find.byKey(DayBarPreview.drawingKey)).dy + 1,
    );
  });

  testWidgets('the first build draws the state at rest', (tester) async {
    await tester.pumpWidget(host(const DayBarPreview(full: false)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(bar(tester).debugPlatformScale, 0);
    expect(bar(tester).debugFullness, 0);
  });

  testWidgets('empty → full grows the platform over 240 ms; full → empty '
      'shrinks it over 160 ms', (tester) async {
    await tester.pumpWidget(host(const DayBarPreview(full: false)));

    await tester.pumpWidget(host(const DayBarPreview()));
    await tester.pump(const Duration(milliseconds: 120));
    final growing = bar(tester).debugPlatformScale;
    expect(growing, greaterThan(0));
    expect(growing, lessThan(1));
    // The colours change over 160 ms, linear.
    expect(bar(tester).debugFullness, closeTo(0.75, 0.01));
    await tester.pump(const Duration(milliseconds: 121));
    expect(bar(tester).debugPlatformScale, 1);
    expect(bar(tester).debugFullness, 1);

    await tester.pumpWidget(host(const DayBarPreview(full: false)));
    await tester.pump(const Duration(milliseconds: 80));
    final shrinking = bar(tester).debugPlatformScale;
    expect(shrinking, greaterThan(0));
    expect(shrinking, lessThan(1));
    await tester.pump(const Duration(milliseconds: 81));
    expect(bar(tester).debugPlatformScale, 0);
  });

  testWidgets('a change mid-move starts from where the platform is', (
    tester,
  ) async {
    await tester.pumpWidget(host(const DayBarPreview()));
    await tester.pumpWidget(host(const DayBarPreview(full: false)));
    await tester.pump(const Duration(milliseconds: 60));
    final at = bar(tester).debugPlatformScale;

    await tester.pumpWidget(host(const DayBarPreview()));
    await tester.pump();
    expect((bar(tester).debugPlatformScale - at).abs(), lessThan(0.05));
    await tester.pumpAndSettle();
    expect(bar(tester).debugPlatformScale, 1);
  });

  testWidgets('instant under reduced motion', (tester) async {
    await tester.pumpWidget(host(const DayBarPreview(), reduced: true));
    await tester.pumpWidget(
      host(const DayBarPreview(full: false), reduced: true),
    );
    await tester.pump();
    expect(bar(tester).debugPlatformScale, 0);
    expect(bar(tester).debugFullness, 0);
  });

  testWidgets('the drawing is an image with its label, or left out', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(host(const DayBarPreview()));
    expect(
      find.bySemanticsLabel(RegExp('drawn as Home will show it')),
      findsNothing,
    );

    await tester.pumpWidget(
      host(
        const DayBarPreview(
          semanticsLabel: '₹967.74 left today, drawn as Home will show it.',
        ),
      ),
    );
    expect(
      tester.getSemantics(
        find.bySemanticsLabel(RegExp('drawn as Home will show it')),
      ),
      containsSemantics(isImage: true),
    );
    semantics.dispose();
  });

  testWidgets('Welcome\'s reveal values paint without errors, light and dark', (
    tester,
  ) async {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      await tester.pumpWidget(
        host(
          const DayBarPreview(
            showPlatform: false,
            ringOpacity: 0.5,
            ringScale: 0.9,
            stopOpacity: 0,
            stopScaleY: 0.9,
            bracketReveal: 0.3,
            rail: true,
          ),
          theme: theme,
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('the words wrap at 2.0 text scale without overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const DayBarPreview(
          words: DayBarWords(figure: '⃄19.354', words: 'left today'),
        ),
        textScale: 2,
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
