import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/theme/app_theme.dart';
import 'package:monivo/features/currency_converter/presentation/bloc/currency_converter_bloc.dart';
import 'package:monivo/features/currency_converter/presentation/widgets/convert_sheet.dart';
import 'package:monivo/features/settings/domain/entities/import_report.dart';
import 'package:monivo/features/settings/domain/entities/settings_failure.dart';
import 'package:monivo/features/settings/domain/services/backup_service.dart';
import 'package:monivo/features/settings/domain/services/import_today_figures.dart';
import 'package:monivo/features/settings/presentation/widgets/import_result_sheet.dart';
import 'package:monivo/features/settings/presentation/widgets/restore_backup_sheet.dart';
import 'package:monivo/l10n/l10n.dart';

import '../features/settings/helpers/tools_fakes.dart';
import '../goldens/golden_harness.dart';

/// Settings' Restore and import-result sheets and the currency converter in
/// Arabic and Hindi, at 1x and 2x text: right to left in Arabic, worded in
/// the language, and nothing overflows.
void main() {
  setUpAll(loadAppFonts);
  setUp(() => L10n.current = L10n.english);
  tearDown(() => L10n.current = L10n.english);

  final now = DateTime(2026, 12, 9, 14, 5);

  // The phone has records the backup lacks, and no backup since.
  RestorePreview preview() => RestorePreview(
    backup: BackupSummary(
      createdAt: DateTime(2026, 12, 7, 9, 30),
      budgets: 4,
      expenses: 214,
      bills: 5,
      payLaterTabs: 3,
      newestExpense: DateTime(2026, 12, 7),
    ),
    phone: BackupSummary(
      createdAt: null,
      budgets: 3,
      expenses: 181,
      bills: 1,
      payLaterTabs: 2,
      newestExpense: DateTime(2026, 12, 9),
    ),
    lostExpenses: 181,
    lostBills: 1,
    lostPayLaterTabs: 2,
    lostBudgets: 3,
    phoneLastWrite: DateTime(2026, 12, 9, 13),
  );

  ImportReport report() => ImportReport(
    imported: 12,
    updated: 2,
    duplicates: 41,
    unreadable: 1,
    otherCurrency: 3,
    groups: [
      ImportedGroup(
        budgetId: 'dec',
        budgetName: 'December',
        currency: 'INR',
        dates: [DateTime(2026, 12, 2), DateTime(2026, 12, 8)],
        total: 2140,
      ),
    ],
  );

  TodayFigure figure(double daily, double left) => TodayFigure(
    budgetId: 'dec',
    budgetName: 'December',
    currency: 'INR',
    daily: daily,
    leftToday: left,
  );

  Widget app(Locale locale, Widget body, {double textScale = 1}) => MaterialApp(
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
    home: Scaffold(
      body: Align(alignment: Alignment.bottomCenter, child: body),
    ),
  );

  Future<void> pump(
    WidgetTester tester,
    Locale locale,
    Widget body, {
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(360, 800) * 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(locale, body, textScale: textScale));
    await tester.pumpAndSettle();
  }

  TextDirection direction(WidgetTester tester, Finder of) =>
      Directionality.of(tester.element(of));

  for (final (code, rtl) in [('ar', true), ('hi', false)]) {
    final locale = Locale(code);
    final t = lookupAppLocalizations(locale);
    final dir = rtl ? TextDirection.rtl : TextDirection.ltr;

    group(code, () {
      for (final scale in [1.0, 2.0]) {
        testWidgets('Restore this backup? at ${scale}x: the caution, Back '
            'up first, and no overflow', (tester) async {
          await pump(
            tester,
            locale,
            RestoreBackupSheet(
              preview: preview(),
              backUp: (_) async => null,
              clock: () => now,
              restore: (_) async => const SettingsError(
                SettingsFailure(
                  type: SettingsErrorType.restoreFailure,
                  message: 'disk full',
                ),
              ),
            ),
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
          expect(find.text(t.restoreTitle), findsOneWidget);
          expect(find.text(t.restoreBackUpFirst), findsOneWidget);
          expect(find.text('Restore this backup?'), findsNothing);
          expect(direction(tester, find.byType(RestoreBackupSheet)), dir);

          // Restore without a backup fails: the sheet says so, in words.
          await tester.ensureVisible(
            find.byKey(const Key('restoreWithoutBackup')),
          );
          await tester.tap(find.byKey(const Key('restoreWithoutBackup')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text(t.restoreFailedTitle), findsOneWidget);
          expect(find.text(t.restoreCouldntRead), findsOneWidget);
        });

        testWidgets('an import\'s result at ${scale}x, with no overflow', (
          tester,
        ) async {
          await pump(
            tester,
            locale,
            ImportResultSheet(
              report: report(),
              fileName: 'monivo_export_2026-12-08.json',
              todayBefore: figure(868.18, 568.18),
              todayAfter: figure(770.90, 470.90),
              clock: () => now,
            ),
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
          expect(find.text(t.settingsImportExpensesImported(12)), findsOne);
          expect(find.text(t.settingsImportUndo), findsNothing);
          expect(direction(tester, find.byType(ImportResultSheet)), dir);
        });

        testWidgets('Convert a price at ${scale}x: the answer, the rate '
            'line and the budget line, with no overflow', (tester) async {
          final bloc = toolsConverterBloc();
          addTearDown(bloc.close);
          await pump(
            tester,
            locale,
            BlocProvider<CurrencyConverterBloc>.value(
              value: bloc,
              child: ConvertSheet(
                readBudgetCurrency: () async => 'EUR',
                clock: () => toolsNoon,
              ),
            ),
            textScale: scale,
          );
          // To starts at the budget's euros; rupees can't go into it.
          bloc.add(const CurrencyConverterTargetSelected('INR'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text(t.converterTitle), findsOneWidget);
          expect(find.text('Convert a price'), findsNothing);
          expect(find.byKey(const Key('convertWhy')), findsOneWidget);
          expect(direction(tester, find.byType(ConvertSheet)), dir);
        });
      }
    });
  }
}
