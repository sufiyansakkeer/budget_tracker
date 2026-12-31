import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:monivo/core/currency/currency_provider.dart';
import 'package:monivo/features/app_update/domain/entities/app_update_result.dart';
import 'package:monivo/features/app_update/domain/entities/update_status.dart';
import 'package:monivo/features/app_update/presentation/bloc/app_update_bloc.dart';
import 'package:monivo/features/app_update/presentation/bloc/app_update_state.dart';
import 'package:monivo/core/files/file_delivery_service.dart';
import 'package:monivo/core/di/injection.dart';
import 'package:monivo/core/constants/preference_keys.dart';
import 'package:monivo/core/feedback/app_haptics.dart';
import 'package:monivo/core/notifications/notification_permission_notice.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/settings/domain/entities/app_language.dart';
import 'package:monivo/features/settings/domain/entities/color_palette_entity.dart';
import 'package:monivo/features/settings/domain/entities/csv_import_preview.dart';
import 'package:monivo/features/settings/domain/entities/import_report.dart';
import 'package:monivo/features/settings/domain/services/import_today_figures.dart';
import 'package:monivo/features/settings/presentation/widgets/csv_import_sheet.dart';
import 'package:monivo/features/settings/presentation/widgets/import_result_sheet.dart';
import 'package:monivo/features/settings/domain/entities/notification_settings.dart';
import 'package:monivo/features/settings/domain/entities/theme_mode_entity.dart';
import 'package:monivo/features/settings/domain/usecases/load_settings_usecase.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_event.dart';
import 'package:monivo/features/settings/presentation/bloc/settings_state.dart';
import 'package:monivo/features/settings/presentation/bloc/theme/theme_event.dart';
import 'package:monivo/features/settings/presentation/bloc/theme/theme_state.dart';
import 'package:monivo/features/settings/presentation/pages/settings_screen.dart';

import '../../../budget/presentation/pages/budget_form_screen_test.dart'
    show FakeSettingsRepository;
import '../../../../helpers/haptics_recorder.dart';
import 'settings_test_harness.dart';

void main() {
  setUp(setUpSettingsScreen);
  tearDown(() => getIt.reset());

  Future<(StaticSettingsBloc, StaticThemeBloc)> pump(
    WidgetTester tester, {
    SettingsState state = loadedSettings,
    ThemeState theme = const ThemeState(),
    bool withIntegrityCheck = false,
    double width = 360,
    double textScale = 1,
    bool settle = true,
    Brightness brightness = Brightness.light,
  }) async {
    final settings = StaticSettingsBloc(
      state,
      integrityService: withIntegrityCheck ? FakeIntegrityService() : null,
    );
    final themeBloc = StaticThemeBloc(theme);
    addTearDown(settings.close);
    addTearDown(themeBloc.close);
    // Tall enough that every group is built.
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = Size(width * 2, 9000 * textScale);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: brightness == Brightness.light
            ? AppTheme.lightTheme
            : AppTheme.darkTheme,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: settingsScreen(settings: settings, theme: themeBloc),
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }
    return (settings, themeBloc);
  }

  Future<void> pumpWith(
    WidgetTester tester,
    StaticSettingsBloc settings,
  ) async {
    final themeBloc = StaticThemeBloc(const ThemeState());
    addTearDown(themeBloc.close);
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(720, 9000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: settingsScreen(settings: settings, theme: themeBloc),
      ),
    );
    await tester.pumpAndSettle();
  }

  String time(WidgetTester tester, int hour, int minute) => TimeOfDay(
    hour: hour,
    minute: minute,
  ).format(tester.element(find.byType(SettingsScreen)));

  group('layout', () {
    testWidgets('seven groups, Your data and Tools first, and nothing that '
        'moved elsewhere', (tester) async {
      await pump(tester);

      // A dock tab: no Back.
      expect(find.byType(BackButton), findsNothing);
      final tops = [
        for (final title in const [
          'Your data',
          'Tools',
          'Reminders',
          'Look and feel',
          'Money',
          'Privacy',
          'About',
        ])
          tester.getTopLeft(find.text(title)).dy,
      ];
      expect(tops, orderedEquals([...tops]..sort()));
      for (final moved in const [
        'Bills',
        'Pay later',
        'Currency converter',
        'All budgets',
        'Start new budget period',
        'Updates',
      ]) {
        expect(find.text(moved), findsNothing, reason: moved);
      }
    });

    testWidgets('above 1.3x text a value moves under its words', (
      tester,
    ) async {
      await pump(tester, textScale: 1.5);

      final title = tester.getRect(find.text('Currency for new budgets'));
      final value = tester.getRect(find.text(r'$ USD'));
      expect(value.top, greaterThanOrEqualTo(title.bottom));
      expect(value.left, title.left);
    });
  });

  group('vibration', () {
    testWidgets('the switch saves at once; on is felt once it is on', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      getIt.registerSingleton<SharedPreferences>(prefs);
      final haptics = recordHaptics(tester);
      await pump(tester);
      final row = find.byKey(const Key('settingsHaptics'));
      expect(find.text('Vibration'), findsOneWidget);

      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(AppHaptics.enabled, isFalse);
      expect(prefs.getBool(PreferenceKeys.hapticsEnabled), isFalse);
      expect(haptics, ['toggleOff']);

      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(AppHaptics.enabled, isTrue);
      expect(prefs.getBool(PreferenceKeys.hapticsEnabled), isTrue);
      expect(haptics, ['toggleOff', 'toggleOn']);
    });
  });

  group('notifications', () {
    testWidgets('UX-013: blocked notifications are said under the switch', (
      tester,
    ) async {
      getIt.registerSingleton<NotificationPermission>(
        NotificationPermission(
          isAllowed: () async => false,
          request: () async => false,
        ),
      );
      await pump(tester);

      expect(find.text('Notifications are blocked for Monivo'), findsOneWidget);
      final toggle = tester.getRect(find.text('Morning and evening reminders'));
      final notice = tester.getRect(
        find.text('Notifications are blocked for Monivo'),
      );
      expect(notice.top, greaterThan(toggle.bottom));
      expect(notice.top, lessThan(tester.getRect(find.text('Morning')).top));
    });

    testWidgets('times use the same format as the rest of Settings', (
      tester,
    ) async {
      await pump(tester);

      final morning = time(tester, 8, 0);
      final evening = time(tester, 21, 30);
      // On the row.
      expect(find.textContaining(morning), findsOneWidget);
      expect(find.textContaining(evening), findsOneWidget);
      // The 24-hour pills are gone.
      expect(find.text('08:00'), findsNothing);
      expect(find.text('21:30'), findsNothing);
    });

    testWidgets('time rows are disabled while notifications are off', (
      tester,
    ) async {
      await pump(
        tester,
        state: loadedSettings.copyWith(
          settings: loadedSettings.settings.copyWith(
            notifications: const NotificationSettings(
              notificationsEnabled: false,
            ),
          ),
        ),
      );

      final morning = tester.widget<ListTile>(
        find.ancestor(
          of: find.text('Morning'),
          matching: find.byType(ListTile),
        ),
      );
      expect(morning.enabled, isFalse);
      expect(morning.onTap, isNull);
    });

    testWidgets('the switch row toggles when its words are tapped', (
      tester,
    ) async {
      final (settings, _) = await pump(tester);

      await tester.tap(
        find.text("Today's Safe Spending, then a look back at the day"),
      );
      await tester.pump();
      expect(
        settings.received
            .whereType<SettingsUpdateNotificationsEvent>()
            .single
            .settings
            .notificationsEnabled,
        isFalse,
      );
    });
  });

  group('appearance', () {
    testWidgets('one row names the theme and the palette; they are chosen '
        'on their own page', (tester) async {
      await pump(
        tester,
        theme: const ThemeState(
          mode: AppThemeMode.dark,
          palette: ColorPalette.oliveGrove,
        ),
      );

      expect(find.text('Theme'), findsNothing);
      expect(find.text('Dark'), findsNothing);
      final row = find.ancestor(
        of: find.text('Theme and palette'),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(of: row, matching: find.text('Dark, Pistachio')),
        findsOneWidget,
      );
    });

    testWidgets('the Language row names the language in its own script and '
        'picks another from a sheet', (tester) async {
      final (_, themes) = await pump(tester);
      final row = find.byKey(const Key('settingsLanguage'));
      expect(
        find.descendant(of: row, matching: find.text('System')),
        findsOneWidget,
      );

      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text('العربية'), findsOneWidget);
      expect(find.text('हिन्दी'), findsOneWidget);

      await tester.tap(find.byKey(const Key('languageOption_hindi')));
      await tester.pumpAndSettle();
      expect(
        themes.received.whereType<LanguageChanged>().single.language,
        AppLanguage.hindi,
      );
    });

    testWidgets('a chosen language shows by its own name', (tester) async {
      await pump(tester, theme: const ThemeState(language: AppLanguage.arabic));
      expect(
        find.descendant(
          of: find.byKey(const Key('settingsLanguage')),
          matching: find.text('العربية'),
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('What stays on this phone says the update check runs when the '
      'app opens', (tester) async {
    await pump(tester);
    await tester.tap(find.text('What stays on this phone'));
    await tester.pumpAndSettle();

    expect(find.textContaining('optional'), findsNothing);
    expect(
      find.textContaining(
        'each time it opens, and when you tap "Check for updates"',
      ),
      findsOneWidget,
    );
  });

  group('your data', () {
    Future<void> openIn(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('settingsImportOrRestore')));
      await tester.pumpAndSettle();
    }

    double top(WidgetTester tester, String key) =>
        tester.getTopLeft(find.byKey(Key(key))).dy;

    testWidgets('the backup line says never, then the last date', (
      tester,
    ) async {
      SettingsScreen.clock = () => DateTime(2026, 12, 5);
      addTearDown(() => SettingsScreen.clock = DateTime.now);

      await pump(tester);
      expect(find.text('Never backed up'), findsOneWidget);

      await pump(
        tester,
        state: loadedSettings.copyWith(lastBackupAt: DateTime(2026, 12, 3)),
      );
      expect(find.text('Last backed up Thu 3 Dec'), findsOneWidget);
    });

    testWidgets('a backup ends by fading to "Backed up just now", for a '
        'minute; the saved date read on opening does not', (tester) async {
      SettingsScreen.clock = () => DateTime(2026, 12, 5);
      addTearDown(() => SettingsScreen.clock = DateTime.now);
      final (settings, _) = await pump(tester);
      settings.push(
        loadedSettings.copyWith(lastBackupAt: DateTime(2026, 12, 3)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Last backed up Thu 3 Dec'), findsOneWidget);

      settings.push(settings.state.copyWith(isBusy: true));
      await tester.pump(const Duration(milliseconds: 200));
      settings.push(
        settings.state.copyWith(
          isBusy: false,
          lastBackupAt: DateTime(2026, 12, 5),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      // Both are on their way.
      expect(find.text('Last backed up Thu 3 Dec'), findsOneWidget);
      expect(find.text('Backed up just now'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Last backed up Thu 3 Dec'), findsNothing);
      expect(find.text('Backed up just now'), findsOneWidget);

      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(find.text('Backed up just now'), findsNothing);
      expect(find.textContaining('Last backed up'), findsOneWidget);
    });

    testWidgets('Back up, Export all data, then Import or restore', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('Back up'), findsOneWidget);
      expect(find.text('Export all data'), findsOneWidget);
      expect(
        find.text('A spreadsheet (CSV) or a data file (JSON)'),
        findsOneWidget,
      );
      expect(
        top(tester, 'settingsBackUp'),
        lessThan(top(tester, 'settingsExport')),
      );
      expect(
        top(tester, 'settingsExport'),
        lessThan(top(tester, 'settingsImportOrRestore')),
      );
    });

    testWidgets('the export sheet closes from its Close button', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.byKey(const Key('settingsExport')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dataFormat_csv')), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dataFormat_csv')), findsNothing);
    });

    testWidgets('UX-002: Back up asks where the file goes before making it', (
      tester,
    ) async {
      final (settings, _) = await pump(tester);

      await tester.tap(find.byKey(const Key('settingsBackUp')));
      await tester.pumpAndSettle();

      expect(find.text('Save to this device'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);
      expect(
        settings.received.whereType<SettingsBackupEvent>(),
        isEmpty,
        reason: 'nothing is made until a destination is chosen',
      );

      await tester.tap(find.text('Save to this device'));
      await tester.pumpAndSettle();
      expect(
        settings.received,
        contains(const SettingsBackupEvent(FileDestination.device)),
      );
    });

    testWidgets('Export all data asks for a format, then exports in it', (
      tester,
    ) async {
      final (settings, _) = await pump(tester);

      for (final format in ['csv', 'json']) {
        await tester.tap(find.byKey(const Key('settingsExport')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('dataFormat_$format')));
        await tester.pumpAndSettle();
      }

      expect(
        settings.received.whereType<SettingsExportEvent>().map((e) => e.csv),
        [true, false],
      );
      expect(find.byKey(const Key('dataFormat_csv')), findsNothing);
    });

    testWidgets('UX-019: exports and shared backups anchor the share sheet '
        'to the Settings row (iPad)', (tester) async {
      final (settings, _) = await pump(tester);
      final exportRow = tester.getRect(find.byKey(const Key('settingsExport')));
      final backUpRow = tester.getRect(find.byKey(const Key('settingsBackUp')));

      await tester.tap(find.byKey(const Key('settingsExport')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dataFormat_csv')));
      await tester.pumpAndSettle();
      expect(
        settings.received.whereType<SettingsExportEvent>().single.shareOrigin,
        exportRow,
      );

      await tester.tap(find.byKey(const Key('settingsBackUp')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      expect(
        settings.received.whereType<SettingsBackupEvent>().single.shareOrigin,
        backUpRow,
      );
    });

    testWidgets('Import or restore: import first, restore last, both ink', (
      tester,
    ) async {
      await pump(tester);
      await openIn(tester);

      expect(
        top(tester, 'settingsSheetImport'),
        lessThan(top(tester, 'settingsSheetRestore')),
      );
      // Crimson is kept for "over"; the subtitle says it replaces everything.
      expect(
        tester.widget<Text>(find.text('Restore from backup')).style?.color,
        isNot(AppTheme.lightTheme.colorScheme.error),
      );
      expect(
        tester.widget<Text>(find.text('Import data')).style?.color,
        isNot(AppTheme.lightTheme.colorScheme.error),
      );
    });

    testWidgets('a data file asks once, then imports', (tester) async {
      // Renamed on its way from another phone.
      final picker = _FakeFilePicker('/files/monivo.json.txt');
      final previous = _swapFilePicker(picker);
      addTearDown(() => _swapFilePicker(previous));
      final settings = StaticSettingsBloc(
        loadedSettings,
        importDataUseCase: FakeImportDataUseCase(dataFile: true),
      );
      addTearDown(settings.close);
      await pumpWith(tester, settings);

      await openIn(tester);
      await tester.tap(find.byKey(const Key('settingsSheetImport')));
      await tester.pumpAndSettle();
      expect(picker.type, FileType.any, reason: 'every file is offered');
      expect(picker.extensions, isNull);
      expect(find.text('Import this data file?'), findsOneWidget);

      await tester.tap(find.text('Import'));
      await tester.pumpAndSettle();
      expect(
        settings.received,
        contains(
          const SettingsImportEvent(path: '/files/monivo.json.txt', json: true),
        ),
      );
    });

    group('a spreadsheet is previewed before anything is written', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final december = CsvImportBudget(
        id: 'dec',
        name: 'December',
        currency: 'USD',
        amount: 30000,
        startDate: today.subtract(const Duration(days: 20)),
        endDate: today.add(const Duration(days: 10)),
      );
      final personal = CsvImportBudget(
        id: 'personal',
        name: 'Personal',
        currency: 'USD',
        amount: 5000,
        startDate: today.subtract(const Duration(days: 60)),
        endDate: today.subtract(const Duration(days: 30)),
      );
      CsvImportRow row(int n, double amount, int daysAgo) => CsvImportRow(
        row: n,
        id: null,
        amount: amount,
        categoryId: 'food',
        budgetId: null,
        currency: null,
        note: null,
        hasTime: false,
        tags: '',
        date: today.subtract(Duration(days: daysAgo)),
        time: today.subtract(Duration(days: daysAgo)),
      );
      final preview = CsvImportPreview(
        path: '/files/expenses.csv',
        rows: [row(2, 100, 3), row(3, 40, 2)],
        skipped: const {
          CsvSkip.alreadyHere: [4],
          CsvSkip.noAmount: [15],
        },
        budgets: [december, personal],
      );

      Future<StaticSettingsBloc> open(
        WidgetTester tester, {
        ImportTodayFigures? figures,
      }) async {
        final picker = _FakeFilePicker('/files/expenses.csv');
        final previous = _swapFilePicker(picker);
        addTearDown(() => _swapFilePicker(previous));
        final settings = StaticSettingsBloc(
          loadedSettings,
          importDataUseCase: FakeImportDataUseCase(preview: preview),
          todayFigures: figures,
        );
        addTearDown(settings.close);
        await pumpWith(tester, settings);
        await openIn(tester);
        await tester.tap(find.byKey(const Key('settingsSheetImport')));
        await tester.pumpAndSettle();
        return settings;
      }

      testWidgets('count, budget, every skipped row, then Import', (
        tester,
      ) async {
        final settings = await open(tester);

        expect(find.text(CsvImportSheet.title), findsOneWidget);
        expect(find.text('2 expenses'), findsOneWidget);
        expect(find.textContaining(r'$140 in all'), findsOneWidget);
        expect(find.text('December'), findsOneWidget);
        expect(find.textContaining('Its dates cover every row.'), findsOne);
        expect(find.text('2 rows will be skipped'), findsOneWidget);
        expect(
          find.text(
            '1 is already in Monivo (row 4). 1 has no amount (row 15).',
          ),
          findsOneWidget,
        );
        expect(settings.received.whereType<SettingsImportEvent>(), isEmpty);

        await tester.tap(find.byKey(const Key('csvImportConfirm')));
        await tester.pumpAndSettle();
        expect(
          settings.received,
          contains(
            SettingsImportEvent(
              path: '/files/expenses.csv',
              preview: preview,
              targetBudgetId: 'dec',
            ),
          ),
        );
      });

      testWidgets('Change picks another budget, and says what falls '
          'outside it', (tester) async {
        final settings = await open(tester);

        await tester.tap(find.byKey(const Key('csvImportInto')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('csvImportTarget_personal')));
        await tester.pumpAndSettle();

        expect(find.text('Personal'), findsOneWidget);
        expect(find.text('2 rows outside its budget’s dates'), findsOne);
        await tester.tap(find.byKey(const Key('csvImportConfirm')));
        await tester.pumpAndSettle();
        expect(
          settings.received
              .whereType<SettingsImportEvent>()
              .single
              .targetBudgetId,
          'personal',
        );
      });

      testWidgets('it says what the rows do to today', (tester) async {
        TodayFigure figure(double daily, double left) => TodayFigure(
          budgetId: 'dec',
          budgetName: 'December',
          currency: 'USD',
          daily: daily,
          leftToday: left,
        );
        await open(
          tester,
          figures: ImportTodayFigures(
            active: () async => null,
            withExpenses: (id, added) async {
              expect(id, 'dec');
              expect(added, hasLength(2));
              return (
                before: figure(868.18, 568.18),
                after: figure(861.82, 561.82),
              );
            },
          ),
        );

        expect(
          find.text(
            r'They’re dated before today, so Today’s Safe Spending goes '
            r'from $868.18 to $861.82, leaving $561.82 for today.',
          ),
          findsOneWidget,
        );
      });
    });

    testWidgets('a spreadsheet import ends on its notice, with Undo', (
      tester,
    ) async {
      final settings = StaticSettingsBloc(loadedSettings);
      addTearDown(settings.close);
      await pumpWith(tester, settings);

      settings.push(
        loadedSettings.copyWith(
          importOutcome: ImportOutcome(
            json: false,
            fileName: 'expenses.csv',
            report: ImportReport(
              imported: 12,
              addedExpenseIds: const ['a', 'b'],
              undoable: true,
              groups: [
                ImportedGroup(
                  budgetId: 'dec',
                  budgetName: 'December',
                  currency: 'INR',
                  dates: List.filled(12, DateTime(2026, 12, 2)),
                  total: 2140,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('12 expenses ₹2,140 imported'), findsOneWidget);
      await tester.tap(find.byKey(const Key('importUndoAction')));
      await tester.pump();
      expect(
        settings.received,
        contains(const SettingsUndoImportEvent(['a', 'b'])),
      );
    });

    testWidgets('a data file import ends on its result sheet', (tester) async {
      final settings = StaticSettingsBloc(loadedSettings);
      addTearDown(settings.close);
      await pumpWith(tester, settings);

      settings.push(
        loadedSettings.copyWith(
          importOutcome: const ImportOutcome(
            json: true,
            fileName: 'monivo_export.json',
            report: ImportReport(
              duplicates: 41,
              budgets: ImportedKind(added: ['Goa trip'], updated: ['Personal']),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 budget added'), findsOneWidget);
      expect(
        find.text('From monivo_export.json. ${ImportResultSheet.newerKept}'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('importResultUndo')), findsNothing);
    });

    testWidgets('while busy the rows are disabled and a progress line shows', (
      tester,
    ) async {
      await pump(
        tester,
        state: loadedSettings.copyWith(isBusy: true),
        settle: false,
      );

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      for (final title in ['Back up', 'Export all data', 'Import or restore']) {
        final tile = tester.widget<ListTile>(
          find.ancestor(of: find.text(title), matching: find.byType(ListTile)),
        );
        expect(tile.enabled, isFalse, reason: title);
      }
    });

    testWidgets('the records check is hidden without its service', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byKey(const Key('checkIntegrityButton')), findsNothing);
    });

    testWidgets('the records check runs from its link', (tester) async {
      final (settings, _) = await pump(tester, withIntegrityCheck: true);

      expect(find.text('Check records for broken links'), findsOneWidget);
      await tester.tap(find.byKey(const Key('checkIntegrityButton')));
      await tester.pump();
      expect(settings.received, contains(const SettingsCheckIntegrityEvent()));
    });
  });

  group('about', () {
    testWidgets('shows the installed version', (tester) async {
      await pump(tester);

      expect(find.text('Monivo 1.0.0 (1)'), findsOneWidget);
      expect(find.text('Open source licenses'), findsOneWidget);
    });

    const result = AppUpdateResult(
      status: UpdateStatus.updateAvailable,
      currentVersion: '1.0.0',
      latestVersion: '1.0.2',
      releaseUrl: 'https://example.com/release',
    );
    for (final (state, line, link) in const [
      (AppUpdateInitial(), null, true),
      (AppUpdateChecking(), 'Checking for updates…', false),
      (AppUpdateUpToDate(result), 'Up to date', true),
      (AppUpdateCheckFailed('Offline.'), "Couldn't check for updates", true),
      (
        AppUpdateAvailable(result),
        '1.0.2 is out. Nothing installs by itself.',
        false,
      ),
    ]) {
      testWidgets('the version row in ${state.runtimeType}', (tester) async {
        await getIt.unregister<AppUpdateBloc>();
        getIt.registerSingleton<AppUpdateBloc>(StaticAppUpdateBloc(state));
        await pump(tester);

        final row = find.byKey(const Key('settingsVersion'));
        for (final other in const [
          'Checking for updates…',
          'Up to date',
          "Couldn't check for updates",
          '1.0.2 is out. Nothing installs by itself.',
        ]) {
          expect(
            find.descendant(of: row, matching: find.text(other)),
            other == line ? findsOneWidget : findsNothing,
            reason: other,
          );
        }
        expect(
          find.byKey(const Key('settingsCheckForUpdates')),
          link ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('Get 1.0.2'),
          state is AppUpdateAvailable ? findsOneWidget : findsNothing,
        );
      });
    }
  });

  for (final brightness in Brightness.values) {
    testWidgets('meets tap target, label and contrast guidelines '
        '(${brightness.name})', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, brightness: brightness, withIntegrityCheck: true);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });

    testWidgets('the data sheets meet the guidelines (${brightness.name})', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, brightness: brightness);

      for (final key in const [
        'settingsBackUp',
        'settingsExport',
        'settingsImportOrRestore',
      ]) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tester.tap(find.byTooltip('Close'));
        await tester.pumpAndSettle();
      }
      semantics.dispose();
    });
  }

  testWidgets('fits a small screen at twice the text size', (tester) async {
    await pump(tester, width: 320, textScale: 2);

    expect(tester.takeException(), isNull);
    expect(find.text('Import or restore'), findsOneWidget);
  });

  group('UX-099: the default currency', () {
    testWidgets('reaches the app only once saved; the picker says its scope', (
      tester,
    ) async {
      final provider = CurrencyProvider(
        loadSettingsUseCase: LoadSettingsUseCase(
          repository: FakeSettingsRepository(),
        ),
      );
      getIt.registerSingleton<CurrencyProvider>(provider);
      final (settings, _) = await pump(tester);
      // After its own first read, the app's currency matches Settings.
      provider.updateCurrency('USD', r'$');

      expect(find.text('And new Pay later tabs'), findsOneWidget);
      await tester.tap(find.text('Currency for new budgets'));
      await tester.pumpAndSettle();
      expect(
        find.text('Default for new budgets and Pay later tabs'),
        findsOneWidget,
      );

      await tester.tap(find.text('OMR').last);
      await tester.pumpAndSettle();
      expect(
        settings.received.whereType<SettingsUpdateCurrencyEvent>().single.code,
        'OMR',
      );
      expect(provider.currencyCode, 'USD', reason: 'not saved yet');

      // The save succeeded.
      settings.emit(
        loadedSettings.copyWith(
          settings: loadedSettings.settings.copyWith(
            currencyCode: 'OMR',
            currencySymbol: 'ر.ع.',
          ),
        ),
      );
      await tester.pump();
      expect(provider.currencyCode, 'OMR');
    });

    testWidgets('a currency save leaves the data rows usable', (tester) async {
      await pump(tester);
      for (final title in ['Back up', 'Export all data', 'Import or restore']) {
        final tile = tester.widget<ListTile>(
          find.ancestor(of: find.text(title), matching: find.byType(ListTile)),
        );
        expect(tile.enabled, isTrue, reason: title);
      }
    });
  });
}

/// Sets the file picker, returning the one it replaced.
FilePicker? _swapFilePicker(FilePicker? next) {
  FilePicker? previous;
  try {
    previous = FilePicker.platform;
  } catch (_) {
    // Never set in this test run.
  }
  if (next != null) FilePicker.platform = next;
  return previous;
}

/// Hands back one file and records the type and extensions it was asked for.
class _FakeFilePicker extends FilePicker {
  final String path;
  FileType? type;
  List<String>? extensions;

  _FakeFilePicker(this.path);

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    this.type = type;
    extensions = allowedExtensions;
    return FilePickerResult([
      PlatformFile(path: path, name: path.split('/').last, size: 0),
    ]);
  }
}
