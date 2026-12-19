import 'dart:convert';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/features/budget/domain/repository/budget_repository.dart';
import 'package:monivo/features/dashboard/domain/usecases/get_spending_targets_usecase.dart';
import 'package:monivo/features/outside/data/outside_payload.dart';
import 'package:monivo/features/outside/data/shortcut_items.dart';
import 'package:monivo/features/outside/domain/get_outside_snapshot_usecase.dart';
import 'package:monivo/features/outside/domain/outside_snapshot.dart';
import 'package:monivo/features/outside/notification/today_post.dart';
import 'package:monivo/features/outside/outside_copy.dart';
import 'package:monivo/features/outside/outside_strings.dart';
import 'package:monivo/features/outside/outside_surfaces.dart';
import 'package:monivo/features/settings/domain/entities/app_language.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';
import 'package:monivo/features/settings/domain/repository/settings_repository.dart';
import 'package:monivo/features/widgets/home_widget_service.dart';
import 'package:monivo/l10n/l10n.dart';

import 'outside_world.dart';

/// Keeps the outside payload instead of writing it to the widget store.
class _RecordingWidget extends HomeWidgetService {
  _RecordingWidget(OutsideWorld world)
    : super(
        budgetRepository: world.getIt<BudgetRepository>(),
        getSpendingTargetsUseCase: world.getIt<GetSpendingTargetsUseCase>(),
      );

  String? outside;

  @override
  Future<void> saveOutsidePayload(String json) async => outside = json;

  @override
  Future<void> updateWidgetData({DateTime? referenceDate}) async {}

  @override
  Future<ColorPalette> currentPalette() async => ColorPalette.defaultPalette;
}

/// The surfaces outside the app speak the app's language: the widget's
/// payload, the today notification, the shortcuts and the tile, in Arabic
/// and Hindi; and a background engine, with no screen, takes the language
/// from Settings → Language.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final ar = lookupAppLocalizations(const Locale('ar'));
  final hi = lookupAppLocalizations(const Locale('hi'));
  final screenKeepsStrings = OutsideStrings.screenKeepsStrings;

  late OutsideWorld world;
  setUp(() async {
    L10n.current = L10n.english;
    world = await OutsideWorld.create();
  });
  tearDown(() async {
    L10n.current = L10n.english;
    OutsideStrings.screenKeepsStrings = screenKeepsStrings;
    await world.dispose();
  });

  Future<OutsideSnapshot> snapshot() =>
      world.getIt<GetOutsideSnapshotUseCase>()(now: OutsideWorld.now);

  group('which language', () {
    test('a chosen language is itself', () {
      expect(OutsideStrings.resolve(AppLanguage.arabic), const Locale('ar'));
      expect(OutsideStrings.resolve(AppLanguage.hindi), const Locale('hi'));
      expect(OutsideStrings.resolve(AppLanguage.english), const Locale('en'));
    });

    test('System follows the first of the phone’s languages the app speaks, '
        'English otherwise', () {
      Locale system(List<Locale> phone) =>
          OutsideStrings.resolve(AppLanguage.system, phone: phone);
      expect(
        system(const [Locale('fr'), Locale('hi', 'IN')]).languageCode,
        'hi',
      );
      expect(system(const [Locale('ar', 'AE')]).languageCode, 'ar');
      expect(system(const [Locale('fr')]).languageCode, 'en');
    });

    test('with no screen, prepare takes Settings → Language', () async {
      OutsideStrings.screenKeepsStrings = () => false;
      await world.getIt<SettingsRepository>().setLanguage(AppLanguage.hindi);
      await OutsideStrings.prepare();
      expect(L10n.current.localeName, 'hi');

      await world.getIt<SettingsRepository>().setLanguage(AppLanguage.arabic);
      await OutsideStrings.prepare();
      expect(L10n.current.localeName, 'ar');
    });

    test('with a screen, prepare leaves its language alone', () async {
      OutsideStrings.screenKeepsStrings = () => true;
      await world.getIt<SettingsRepository>().setLanguage(AppLanguage.arabic);
      await OutsideStrings.prepare();
      expect(L10n.current.localeName, 'en');
    });

    test('a refresh with no screen words the payload in the stored '
        'language', () async {
      OutsideStrings.screenKeepsStrings = () => false;
      await world.getIt<SettingsRepository>().setLanguage(AppLanguage.hindi);
      final widget = _RecordingWidget(world);
      final surfaces = OutsideSurfaces(
        snapshot: world.getIt<GetOutsideSnapshotUseCase>(),
        widget: widget,
        sinks: () => const [],
        clock: () => OutsideWorld.now,
      );
      await surfaces.refresh(reason: 'test');
      final payload = jsonDecode(widget.outside!) as Map<String, Object?>;
      final recordAgain = payload['recordAgain']! as Map<String, Object?>;
      expect(recordAgain['title'], hi.homeRecordAgainTitle);
      final shortcuts = payload['shortcuts']! as Map<String, Object?>;
      expect(shortcuts['newExpense'], hi.shortcutNewExpense);
    });
  });

  for (final (code, strings) in [('ar', ar), ('hi', hi)]) {
    group(code, () {
      setUp(() => L10n.current = strings);

      test('the widget payload: Record again, its items, the tile', () async {
        final s = await snapshot();
        final p = OutsidePayload.build(s, palette: ColorPalette.defaultPalette);
        final recordAgain = p['recordAgain']! as Map<String, Object?>;
        expect(recordAgain['title'], strings.homeRecordAgainTitle);
        expect(recordAgain['undo'], strings.commonUndo);
        final items = recordAgain['items']! as List<Object?>;
        final lunch = items.cast<Map<String, Object?>>().firstWhere(
          (i) => i['name'] == 'Lunch',
        );
        // "Lunch ₹120 added, on Ravi’s canteen tab", in the language.
        expect(lunch['added'], contains('Lunch'));
        expect(lunch['added'], isNot(contains('added')));
        expect(lunch['again'], strings.outsideAgain('Lunch'));
        expect(lunch['spoken'], startsWith(strings.homeRecordAgainTitle));
        final tile = p['tile']! as Map<String, Object?>;
        expect(tile['subtitle'], strings.tileTapToAdd);
        expect(tile['label'], contains('568.18'));
        expect(tile['label'], isNot(contains('left')));
        final locked = tile['locked']! as Map<String, Object?>;
        expect(locked['label'], strings.outsideAddExpense);
        expect(locked['spoken'], strings.tileLockedSpoken);
      });

      test('the shortcuts: New expense and each usual', () async {
        final s = await snapshot();
        final android = ShortcutItems.android(s);
        expect(android['newExpense'], strings.shortcutNewExpense);
        expect(android['lockedPinMessage'], strings.shortcutLockedPinMessage);
        final first = (android['items']! as List).first as Map;
        expect(first['long'], isNot(startsWith('Add ')));
        expect(
          OutsideCopy.shortcutLong(title: 'Lunch', value: 120, currency: 'INR'),
          strings.shortcutAdd('Lunch', '₹120'),
        );
      });

      test('the today notification: title, status, actions', () async {
        final s = await snapshot();
        final p = TodayPostBuilder.build(s, nonce: 'n1', ios: false);
        expect(p.title, strings.outsideLeftToday('₹568.18'));
        expect(
          p.body,
          strings.notifyStatusSpent('December', '₹300', '₹868.18'),
        );
        expect(p.actions.last.title, strings.notifyNew);

        final recorded = TodayPostBuilder.build(
          s,
          nonce: 'n2',
          ios: true,
          result: TodayRecorded(
            at: OutsideWorld.now,
            expenseId: 'e-lunch',
            title: 'Lunch',
            amount: 120,
            category: 'Food',
            slot: 1,
            today: 1,
          ),
        );
        expect(
          recorded.body,
          '${strings.notifyAddedIn('Lunch ₹120', 'Food')} '
          '${strings.notifyPressToUndo}',
        );
        expect(recorded.actions.first.title, strings.commonUndo);
        expect(recorded.actions.last.title, strings.shortcutNewExpense);
      });

      test('the typed reply’s refusals', () {
        expect(OutsideCopy.noAmount('lunch'), strings.notifyNoAmount('lunch'));
        expect(
          OutsideCopy.tooPrecise('INR', 2),
          strings.notifyTooPrecise(strings.notifyCurrencyInr, 2),
        );
        expect(
          OutsideCopy.tooPrecise('JPY', 0),
          strings.notifyNoDecimals(strings.notifyCurrencyJpy),
        );
        expect(OutsideCopy.typedHint, strings.notifyTypedHint);
      });

      test('no budget: the morning’s own words', () {
        expect(OutsideCopy.noBudgetTitle, strings.notifyTodayTitle);
        expect(OutsideCopy.noBudgetBody, strings.notifyNoBudgetBody);
        expect(
          OutsideCopy.endedTitle('November'),
          strings.notifyEndedTitle('November'),
        );
      });
    });
  }

  test('Arabic text the system lays out opens right to left', () {
    L10n.current = ar;
    // Opens with a name: a right-to-left mark first, so the shade and the
    // widget lay it out right to left.
    expect(OutsideCopy.again('Lunch'), startsWith('‏'));
    // Opens with Arabic words: no mark needed.
    expect(OutsideCopy.endedTitle('November'), startsWith('انتهت'));
  });

  test('English is unchanged', () async {
    final s = await snapshot();
    final p = TodayPostBuilder.build(s, nonce: 'n1', ios: false);
    expect(p.title, '₹568.18 left today');
    expect(p.body, 'December · ₹300 spent of ₹868.18.');
  });
}
