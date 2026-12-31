import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/currency/currency_formatter.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import 'package:monivo/features/budget/presentation/widgets/day_share_motion.dart';
import 'package:monivo/features/budget/presentation/widgets/days_left_section.dart';
import 'package:monivo/l10n/l10n.dart';

import '../../../dashboard/presentation/widgets/safe_to_spend_fixtures.dart';

/// "22 days left": the row, and a changed budget shared out over it.
void main() {
  SafeToSpendEntity december(
    double amount, {
    String id = 'december',
    DateTime? today,
    DateTime? end,
    double spent = 6000,
  }) => safeToSpend(
    budgetId: id,
    amount: amount,
    start: DateTime(2026, 12, 1),
    end: end ?? DateTime(2026, 12, 30),
    today: today ?? DateTime(2026, 12, 9),
    periodSpent: spent,
    todaySpent: 300,
    reserved: 1000,
    savings: 2000,
  );

  late ValueNotifier<SafeToSpendEntity> shown;
  late ValueNotifier<bool> onScreen;

  Future<void> pump(
    WidgetTester tester,
    SafeToSpendEntity e, {
    double scale = 1,
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    shown = ValueNotifier(e);
    onScreen = ValueNotifier(true);
    addTearDown(shown.dispose);
    addTearDown(onScreen.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: locale,
        localizationsDelegates: L10n.delegates,
        supportedLocales: L10n.supportedLocales,
        builder: (context, child) => L10nScope(
          child: MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ListenableBuilder(
              listenable: Listenable.merge([shown, onScreen]),
              builder: (_, _) => TickerMode(
                enabled: onScreen.value,
                child: DaysLeftSection(
                  e: shown.value,
                  below: (landed) => Text('worked out: ${landed.budgetAmount}'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  DaysLeftPainter painter(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((p) => p.painter)
      .whereType<DaysLeftPainter>()
      .single;
  DayShareFrame frame(WidgetTester tester) => painter(tester).frame();

  /// The change's words now, the ones fading out left aside.
  String? words(WidgetTester tester) {
    final all = tester.widgetList<Text>(find.byKey(const Key('daysLeftShare')));
    return all.isEmpty ? null : all.last.data;
  }

  Finder today(String s) => find.text('Today  $s', findRichText: true);
  final row = find.byKey(const Key('daysLeftRow'));
  String said(WidgetTester tester) => tester.getSemantics(row).label;

  Future<void> run(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 10) {
      await tester.pump(const Duration(milliseconds: 10));
    }
  }

  void reduceMotion(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  testWidgets('at rest: a block a day, today\'s amount, the last day', (
    tester,
  ) async {
    await pump(tester, december(30000));
    expect(find.text('22 days left'), findsOneWidget);
    expect(today('₹968.18'), findsOneWidget);
    expect(find.text('30 Dec'), findsOneWidget);
    expect(frame(tester).count, 22);
    expect(frame(tester).isPlain, isTrue);
    expect(words(tester), isNull);
    expect(said(tester), '22 days left, ₹968.18 a day');
  });

  testWidgets('raised: one bar, then each day\'s slice; today\'s amount '
      'comes with its slice', (tester) async {
    await pump(tester, december(30000));
    shown.value = december(33000);
    await tester.pump();
    // Said at once: the end, never what is on the way.
    expect(said(tester), '22 days left, ₹1,104.54 a day');
    await run(tester, 110);
    expect(words(tester), '+₹3,000');
    expect(frame(tester).barOpacity, greaterThan(0.9));
    expect(today('₹968.18'), findsOneWidget);
    expect(find.text('worked out: 30000.0'), findsOneWidget);

    await run(tester, 90);
    expect(words(tester), '+₹136.36 each');
    expect(frame(tester).shows, everyElement(isTrue));

    await tester.pumpAndSettle();
    expect(words(tester), '+₹136.36 each');
    expect(today('₹1,104.54'), findsOneWidget);
    expect(find.text('worked out: 33000.0'), findsOneWidget);
    expect(frame(tester).shows, everyElement(isTrue));
    expect(frame(tester).barOpacity, 0);
    expect(
      find.bySemanticsLabel(RegExp(r'136\.36')),
      findsOneWidget,
      reason: 'the share is said, once',
    );
  });

  testWidgets('it is still within the time the notice waits', (tester) async {
    for (final to in [33000.0, 27000.0]) {
      await pump(tester, december(30000));
      shown.value = december(to);
      await tester.pump();
      await run(tester, DaysLeftSection.settled.inMilliseconds);
      final f = frame(tester);
      await tester.pumpAndSettle();
      expect(frame(tester).top, f.top);
      expect(frame(tester).blocks, f.blocks);
      expect(frame(tester).barOpacity, f.barOpacity);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('lowered after a raise: the slices go back into the bar and it '
      'leaves', (tester) async {
    await pump(tester, december(30000));
    shown.value = december(33000);
    await tester.pumpAndSettle();
    shown.value = december(30000);
    await tester.pump();
    expect(said(tester), '22 days left, ₹968.18 a day');
    await run(tester, 120);
    expect(words(tester), '−₹136.36 each');
    expect(frame(tester).top.last, lessThan(frame(tester).top.first));

    await tester.pumpAndSettle();
    expect(frame(tester).isPlain, isTrue);
    expect(words(tester), '−₹136.36 each');
    expect(today('₹968.18'), findsOneWidget);
  });

  testWidgets('lowered when never raised: a slice is cut from every block', (
    tester,
  ) async {
    await pump(tester, december(30000));
    shown.value = december(27000);
    await tester.pump();
    await run(tester, 200);
    expect(frame(tester).shows, everyElement(isTrue));
    expect(today('₹968.18'), findsOneWidget, reason: 'its slice is leaving');

    await tester.pumpAndSettle();
    expect(frame(tester).hasSlices, isFalse);
    expect(frame(tester).blocks, everyElement(DayShareFrame.cutBlock));
    expect(today('₹831.81'), findsOneWidget);
    expect(said(tester), '22 days left, ₹831.81 a day');
  });

  testWidgets('a second change mid-move goes on from what is on screen', (
    tester,
  ) async {
    await pump(tester, december(30000));
    shown.value = december(33000);
    await tester.pump();
    await run(tester, 300);
    final seen = frame(tester);
    expect(seen.top.first, greaterThan(seen.top.last));

    shown.value = december(27000);
    await tester.pump();
    final next = frame(tester);
    for (var i = 0; i < 22; i++) {
      expect(next.top[i], closeTo(seen.top[i], 0.01), reason: 'day $i');
    }
    expect(said(tester), '22 days left, ₹831.81 a day');

    await tester.pumpAndSettle();
    expect(frame(tester).hasSlices, isFalse);
    expect(today('₹831.81'), findsOneWidget);
    expect(words(tester), '−₹272.73 each');
  });

  testWidgets('with reduced motion the end is there at once', (tester) async {
    reduceMotion(tester);
    await pump(tester, december(30000));
    shown.value = december(33000);
    await tester.pump();
    expect(words(tester), '+₹136.36 each');
    expect(today('₹1,104.54'), findsOneWidget);
    expect(find.text('worked out: 33000.0'), findsOneWidget);
    final f = frame(tester);
    expect(f.barOpacity, 0);
    expect(
      f.top,
      everyElement(closeTo(DayShareFrame.restTop(DayShareFrame.block), 0.01)),
    );
  });

  testWidgets('gone mid-move, nothing is left running', (tester) async {
    await pump(tester, december(30000));
    shown.value = december(33000);
    await tester.pump();
    await run(tester, 200);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a change made on a page over this one plays when it is back', (
    tester,
  ) async {
    await pump(tester, december(30000));
    onScreen.value = false;
    await tester.pump();
    shown.value = december(33000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(frame(tester).isPlain, isTrue);
    expect(today('₹968.18'), findsOneWidget);
    expect(said(tester), '22 days left, ₹1,104.54 a day');

    onScreen.value = true;
    await tester.pump();
    await run(tester, 310);
    expect(frame(tester).barOpacity, greaterThan(0.5));
    await tester.pumpAndSettle();
    expect(frame(tester).shows, everyElement(isTrue));
    expect(today('₹1,104.54'), findsOneWidget);
  });

  testWidgets('a raise still waiting under another page, then a bill paid '
      'there: back, nothing falls without its words', (tester) async {
    await pump(tester, december(30000));
    onScreen.value = false;
    await tester.pump();
    shown.value = december(33000);
    await tester.pump();
    shown.value = december(33000, spent: 8000);
    await tester.pump();

    onScreen.value = true;
    await tester.pump();
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      expect(frame(tester).isPlain, isTrue, reason: '${i * 10} ms');
    }
    expect(words(tester), isNull);
    expect(today('₹1,013.63'), findsOneWidget);
    expect(find.text('worked out: 33000.0'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a bill paid as a raise begins stops it before anything shows', (
    tester,
  ) async {
    await pump(tester, december(30000));
    shown.value = december(33000);
    await tester.pump();
    shown.value = december(33000, spent: 8000);
    await tester.pump();
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      expect(frame(tester).isPlain, isTrue, reason: '${i * 10} ms');
    }
    expect(words(tester), isNull);
  });

  testWidgets('an expense after it settles the slices and drops the words', (
    tester,
  ) async {
    await pump(tester, december(30000));
    shown.value = december(33000);
    await tester.pumpAndSettle();
    shown.value = december(33000, spent: 7000);
    await tester.pumpAndSettle();
    expect(frame(tester).isPlain, isTrue);
    expect(words(tester), isNull);
  });

  testWidgets('another day or budget starts the row afresh', (tester) async {
    await pump(tester, december(30000));
    shown.value = december(33000);
    await tester.pump();
    await run(tester, 200);
    shown.value = december(33000, today: DateTime(2026, 12, 10));
    await tester.pump();
    expect(find.text('21 days left'), findsOneWidget);
    expect(frame(tester).count, 21);
    expect(frame(tester).isPlain, isTrue);
    expect(find.text('worked out: 33000.0'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(words(tester), isNull);
  });

  testWidgets('one day left: the total says it all', (tester) async {
    final last = DateTime(2026, 12, 30);
    await pump(tester, december(30000, today: last));
    expect(find.text('1 day left'), findsOneWidget);
    shown.value = december(33000, today: last);
    await tester.pumpAndSettle();
    expect(frame(tester).count, 1);
    expect(words(tester), '+₹3,000');
    expect(today('₹24,300.00'), findsOneWidget);
  });

  testWidgets('31 days are drawn as days, a year as weeks, and says so', (
    tester,
  ) async {
    await pump(
      tester,
      december(
        30000,
        today: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 31),
      ),
    );
    expect(frame(tester).count, 31);
    expect(find.text('1 mark = 1 week'), findsNothing);
    await tester.pumpWidget(const SizedBox());

    final year = DateTime(2027, 11, 30);
    await pump(tester, december(300000, end: year));
    expect(find.text('357 days left'), findsOneWidget);
    // Today, then 356 days in weeks.
    expect(frame(tester).count, 52);
    expect(find.text('1 mark = 1 week'), findsOneWidget);
    shown.value = december(330000, end: year);
    await tester.pumpAndSettle();
    expect(words(tester), '+₹84.03 each');
    expect(frame(tester).shows, everyElement(isTrue));
  });

  testWidgets('turned while it moves, it still ends on the new figures', (
    tester,
  ) async {
    final end = DateTime(2027, 2, 20);
    await pump(tester, december(300000, end: end));
    expect(frame(tester).count, lessThan(74), reason: 'weeks');
    shown.value = december(330000, end: end);
    await tester.pump();
    await run(tester, 100);
    tester.view.physicalSize = const Size(800, 360);
    await tester.pumpAndSettle();
    expect(frame(tester).count, 74);
    expect(find.text('worked out: 330000.0'), findsOneWidget);
    expect(words(tester), contains('each'));
  });

  testWidgets('a budget still short after a raise shows ₹0 and no share', (
    tester,
  ) async {
    await pump(tester, december(30000, spent: 40000));
    expect(today('₹0.00'), findsOneWidget);
    shown.value = december(33000, spent: 40000);
    await tester.pumpAndSettle();
    expect(words(tester), isNull);
    expect(frame(tester).isPlain, isTrue);
    expect(find.text('worked out: 33000.0'), findsOneWidget);
  });

  testWidgets('in Arabic it runs from the right, its figures left to right', (
    tester,
  ) async {
    await pump(tester, december(30000), locale: const Locale('ar'));
    expect(painter(tester).direction, TextDirection.rtl);
    shown.value = december(33000);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // The mark that keeps the sign in front of its figure.
    expect(words(tester), startsWith('\u200E+₹136.36'));
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('fits 360 dp at ${scale * 100} % text, moving and still', (
      tester,
    ) async {
      await pump(tester, december(30000), scale: scale);
      shown.value = december(33000);
      await tester.pump();
      for (var i = 0; i < 12; i++) {
        await run(tester, 50);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byKey(const Key('daysLeftShare')).last).right,
        lessThanOrEqualTo(340.01),
      );
      expect(today('₹1,104.54'), findsOneWidget);
    });
  }

  testWidgets('money is spoken as money', (tester) async {
    await pump(tester, december(30000));
    expect(
      said(tester),
      CurrencyFormatter.forSpeech('22 days left, ₹968.18 a day'),
    );
  });
}
