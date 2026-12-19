import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/outside/domain/outside_request.dart';
import 'package:monivo/features/outside/domain/outside_snapshot.dart';
import 'package:monivo/features/outside/presentation/outside_card.dart';
import 'package:monivo/features/outside/presentation/outside_window_source.dart';
import 'package:monivo/l10n/l10n.dart';

import '../features/outside/presentation/outside_window_fakes.dart';
import '../goldens/golden_harness.dart';
import '../helpers/haptics_recorder.dart';

/// Monivo's outside window (the shortcuts' card) in Arabic and Hindi, at
/// 1× and 2× text: its words in the language, right to left in Arabic, and
/// no overflow.
void main() {
  setUpAll(loadAppFonts);
  setUp(() => L10n.current = L10n.english);
  tearDown(() => L10n.current = L10n.english);

  /// The window as `runOutsideWindow` builds it: the language's delegates,
  /// the locale and [L10nScope].
  Future<void> pump(
    WidgetTester tester,
    Locale locale,
    FakeWindowSource source, {
    double textScale = 1,
  }) async {
    recordHaptics(tester);
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(360, 750) * 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        locale: locale,
        localizationsDelegates: L10n.delegates,
        supportedLocales: L10n.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: L10nScope(child: child!),
        ),
        home: OutsideCard(
          launch: CardWorld.card(CardWorld.lunch()),
          source: source,
          onClosed: () {},
          onChange: (_, _) {},
          onOpenApp: (_) {},
          onShown: () {},
        ),
      ),
    );
    // The save, its figures, then the card's entrance.
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Lets the countdown run out and the card leave, so no timer is left.
  Future<void> finish(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpWidget(const SizedBox.shrink());
  }

  String title(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('outsideCardTitle'))).data!;

  TextDirection direction(WidgetTester tester) =>
      Directionality.of(tester.element(find.byType(OutsideCard)));

  final scenarios = <String, FakeWindowSource Function()>{
    'added': FakeWindowSource.new,
    'over': () => FakeWindowSource(spentToday: 800),
    'ended': () => FakeWindowSource(
      start: OutsideCardStart(
        state: OutsideState.ended,
        pieces: const [],
        budgetName: 'December',
        budgetStart: DateTime(2026, 11, 1),
        budgetEnd: DateTime(2026, 11, 30),
      ),
    ),
    'no budget': () => FakeWindowSource(
      start: const OutsideCardStart(state: OutsideState.noBudget, pieces: []),
    ),
    'failed': () => FakeWindowSource(recordStatus: OutsideStatus.failed),
  };

  for (final (code, rtl) in [('ar', true), ('hi', false)]) {
    final strings = lookupAppLocalizations(Locale(code));
    group(code, () {
      for (final MapEntry(key: name, value: source) in scenarios.entries) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('the card $name at ${scale}x has no overflow', (
            tester,
          ) async {
            await pump(tester, Locale(code), source(), textScale: scale);
            expect(tester.takeException(), isNull);
            expect(L10n.current.localeName, code);
            expect(
              direction(tester),
              rtl ? TextDirection.rtl : TextDirection.ltr,
            );
            await finish(tester);
            expect(tester.takeException(), isNull);
          });
        }
      }

      testWidgets('says what was added, and Undo, in the language', (
        tester,
      ) async {
        await pump(tester, Locale(code), FakeWindowSource());
        expect(title(tester), isNot(contains('added')));
        expect(title(tester), contains('Lunch'));
        expect(find.text(strings.commonUndo), findsOneWidget);
        expect(find.text(strings.commonChange), findsOneWidget);
        await finish(tester);
      });

      testWidgets('says why nothing was added, in the language', (
        tester,
      ) async {
        await pump(
          tester,
          Locale(code),
          FakeWindowSource(
            start: const OutsideCardStart(
              state: OutsideState.noBudget,
              pieces: [],
            ),
          ),
        );
        expect(find.text(strings.outsideWindowNoBudget), findsOneWidget);
        expect(find.text(strings.outsideOpenMonivo), findsOneWidget);
        await finish(tester);
      });
    });
  }
}
