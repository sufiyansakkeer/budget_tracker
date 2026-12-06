import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_bloc.dart';
import 'package:monivo/features/onboarding/presentation/bloc/onboarding_event.dart';
import 'package:monivo/features/onboarding/presentation/widgets/dates_step_widget.dart';
import 'package:monivo/features/onboarding/presentation/widgets/start_date_sheet.dart';

import 'onboarding_fakes.dart';

/// The start sheet, opened from the Dates screen's Change (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.3 "Start sheet"): live
/// picks that keep the length, Close undoes, the CTA keeps, arrow keys.
void main() {
  final today = DateTime(2026, 12, 5, 9);

  setUp(() => DatesStepWidget.clock = () => today);
  tearDown(() => DatesStepWidget.clock = DateTime.now);

  Future<OnboardingBloc> pumpAndOpen(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 820);
    addTearDown(tester.view.reset);
    final bloc = buildOnboardingBloc(clock: () => today)
      ..add(const OnboardingBudgetInputChangedEvent('30000'));
    addTearDown(() => bloc.close());
    await tester.pump();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BlocProvider.value(
          value: bloc,
          child: Scaffold(
            body: SafeArea(
              child: DatesStepWidget(onContinue: () {}, playEntrance: false),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('datesStartChange')));
    await tester.pumpAndSettle();
    expect(find.byType(StartDateSheet), findsOneWidget);
    return bloc;
  }

  testWidgets('a pick moves the start and keeps the length; the CTA keeps '
      'it', (tester) async {
    final handle = tester.ensureSemantics();
    final bloc = await pumpAndOpen(tester);
    expect(find.text('Start date'), findsOneWidget);
    expect(find.text('Pick the first day. The end moves with it.'), findsOne);

    await tester.tap(find.bySemanticsLabel('Monday 7 December'));
    await tester.pumpAndSettle();
    expect(bloc.state.startDate, DateTime(2026, 12, 7));
    expect(bloc.state.periodDays, 31);
    expect(bloc.state.endDate, DateTime(2027, 1, 6));
    expect(
      find.textContaining(
        'Mon 7 Dec to Wed 6 Jan 2027, 31 days. '
        '₹967.74\u00A0a\u00A0day',
      ),
      findsOneWidget,
    );
    expect(find.text('Start on Mon 7 Dec'), findsOneWidget);

    await tester.tap(find.byKey(const Key('startSheetConfirm')));
    await tester.pumpAndSettle();
    expect(find.byType(StartDateSheet), findsNothing);
    expect(bloc.state.startDate, DateTime(2026, 12, 7));
    expect(bloc.state.periodDays, 31);
    expect(
      find.textContaining('Starts Mon 7 Dec', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.text('₹30,000 spread over 31 days from Mon 7 Dec'),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('Close (the scrim) undoes the pick', (tester) async {
    final handle = tester.ensureSemantics();
    final bloc = await pumpAndOpen(tester);
    await tester.tap(find.bySemanticsLabel('Thursday 10 December'));
    await tester.pumpAndSettle();
    expect(bloc.state.startDate, DateTime(2026, 12, 10));

    await tester.tapAt(const Offset(200, 10));
    await tester.pumpAndSettle();
    expect(find.byType(StartDateSheet), findsNothing);
    expect(bloc.state.startDate, DateTime(2026, 12, 5));
    expect(bloc.state.endDate, DateTime(2027, 1, 4));
    handle.dispose();
  });

  testWidgets('arrow keys move the pick a day and a week', (tester) async {
    final bloc = await pumpAndOpen(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(bloc.state.startDate, DateTime(2026, 12, 6));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(bloc.state.startDate, DateTime(2026, 12, 13));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(bloc.state.startDate, DateTime(2026, 12, 5));
    expect(bloc.state.periodDays, 31);
  });

  testWidgets('days say what they are', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpAndOpen(tester);
    expect(
      find.bySemanticsLabel('Saturday 5 December, today, start'),
      findsOneWidget,
    );
    // Its week is built just below the view.
    expect(
      find.bySemanticsLabel('Monday 4 January 2027, end', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(
        find.bySemanticsLabel('Saturday 5 December, today, start'),
      ),
      containsSemantics(isButton: true, isSelected: true),
    );
    handle.dispose();
  });

  testWidgets('reduced motion: the sheet opens and closes at once', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final bloc = await pumpAndOpen(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.pump();
    expect(bloc.state.startDate, DateTime(2026, 12, 6));
    await tester.tap(find.byKey(const Key('startSheetConfirm')));
    await tester.pump();
    expect(find.byType(StartDateSheet), findsNothing);
    await tester.pumpAndSettle();
    expect(bloc.state.startDate, DateTime(2026, 12, 6));
  });
}
