import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';
import 'package:monivo/features/widgets/home_widget_payload.dart';
import 'package:monivo/features/widgets/widget_refresh_listener.dart';
import 'package:monivo/l10n/l10n.dart';

import '../outside/presentation/outside_window_fakes.dart';

/// The home-screen widget's words in Arabic and Hindi, and a refresh after
/// the app's language changes.
void main() {
  final now = DateTime(2026, 12, 9, 14, 5);
  const palette = ColorPalette.defaultPalette;

  tearDown(() => L10n.current = L10n.english);

  Map<String, Object?> message(Map<String, Object?> p) =>
      p['message']! as Map<String, Object?>;

  for (final code in ['ar', 'hi']) {
    final strings = lookupAppLocalizations(Locale(code));
    group(code, () {
      setUp(() => L10n.current = strings);

      test('ready: its labels', () {
        final p = HomeWidgetPayload.ready(
          CardWorld.figures(300),
          budgetUtilization: 0.3,
          now: now,
          palette: palette,
        );
        expect(p['label'], strings.outsideSafeSpendingTitle);
        expect(p['shortLabel'], strings.widgetSafeToday);
        final today = p['today']! as Map<String, Object?>;
        expect(today['spentLabel'], strings.widgetSpentToday);
        expect(today['restLabel'], strings.widgetLeftToday);
        final stale = p['stale']! as Map<String, Object?>;
        expect(stale['title'], strings.tileStale);
        expect(stale['body'], strings.outsideOpenToSee);
      });

      test('no budget, ended and error', () {
        final none = message(
          HomeWidgetPayload.noBudget(now: now, palette: palette),
        );
        expect(none['title'], strings.widgetNoBudgetTitle);
        expect(none['body'], strings.widgetNoBudgetBody);
        expect(none['short'], strings.tileNoBudget);

        final ended = message(
          HomeWidgetPayload.ended(
            name: 'November',
            end: DateTime(2026, 11, 30),
            next: 'December',
            now: now,
            palette: palette,
          ),
        );
        expect(ended['short'], strings.widgetStart('December'));
        expect(ended['action'], {'label': strings.widgetStart('December')});

        final error = message(
          HomeWidgetPayload.error(now: now, palette: palette),
        );
        expect(error['title'], strings.widgetErrorTitle);
        expect(error['body'], strings.widgetErrorBody);
      });
    });
  }

  test('English is unchanged', () {
    final none = message(
      HomeWidgetPayload.noBudget(now: now, palette: palette),
    );
    expect(none['title'], 'No budget running');
    expect(none['body'], 'Open Monivo to start or choose a budget.');
    expect(HomeWidgetPayload.mayBeHighLabel, 'Amount may be high');
  });

  test('a language change refreshes the surfaces once the new language is '
      'in place', () async {
    final language = StreamController<Object?>.broadcast();
    final settled = Completer<void>();
    var refreshes = 0;
    final listener = OutsideRefreshListener(
      refresh: () async => refreshes++,
      languageChanges: language.stream,
      languageSettled: () => settled.future,
    )..startListening();
    addTearDown(() {
      listener.stopListening();
      language.close();
    });

    language.add('ar');
    await pumpEventQueue();
    expect(refreshes, 0, reason: 'not before the app shows the language');

    settled.complete();
    await pumpEventQueue();
    expect(refreshes, 1);
  });
}
