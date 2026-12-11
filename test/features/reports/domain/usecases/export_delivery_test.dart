import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monivo/core/files/file_delivery_service.dart';
import 'package:monivo/features/expenses/domain/entities/expense_category.dart';
import 'package:monivo/features/expenses/domain/entities/expense_entity.dart';
import 'package:monivo/features/expenses/domain/entities/expense_history_filter.dart';
import 'package:monivo/features/reports/domain/entities/report_data.dart';
import 'package:monivo/features/reports/domain/entities/report_failure.dart';
import 'package:monivo/features/reports/domain/entities/report_period.dart';
import 'package:monivo/features/reports/domain/services/analytics_service.dart';
import 'package:monivo/features/reports/domain/services/report_filter_text.dart';
import 'package:monivo/features/reports/domain/usecases/export_csv_usecase.dart';
import 'package:monivo/features/reports/domain/usecases/export_pdf_usecase.dart';
import 'package:monivo/features/reports/presentation/widgets/report_export.dart';

/// A report export said "ready to share" even when the share sheet was
/// closed without choosing an app.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('monivo_export_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => temp.path,
        );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          null,
        );
    temp.deleteSync(recursive: true);
  });

  ReportData report({
    ExpenseHistoryFilter filter = const ExpenseHistoryFilter(),
  }) => const AnalyticsService().buildReportData(
    range: ReportRange(
      start: DateTime(2026, 9, 1),
      end: DateTime(2026, 9, 30),
      period: ReportPeriod.lastMonth,
    ),
    filteredExpenses: [
      for (final (id, amount) in [('e1', 0.1), ('e2', 0.2)])
        ExpenseEntity(
          id: id,
          budgetId: 'b1',
          amount: amount,
          categoryId: 'food',
          date: DateTime(2026, 9, 10),
          time: DateTime(2026, 9, 10, 12),
          createdAt: DateTime(2026, 9, 10, 12),
          updatedAt: DateTime(2026, 9, 10, 12),
        ),
    ],
    categories: defaultCategories,
    filter: filter,
    currency: 'OMR',
  );

  for (final outcome in FileDeliveryOutcome.values) {
    test('the CSV report passes $outcome through', () async {
      final delivery = _Delivery(outcome);
      final result = await ExportCsvUseCase(delivery: delivery)(report());

      expect((result as ReportSuccess<FileDeliveryOutcome>).data, outcome);
      expect(delivery.destination, FileDestination.share);
      expect(delivery.extension, 'csv');
    });
  }

  test('the PDF report passes a dismissed share sheet through', () async {
    final delivery = _Delivery(FileDeliveryOutcome.cancelled);
    final result = await ExportPdfUseCase(delivery: delivery)(report());

    expect(
      (result as ReportSuccess<FileDeliveryOutcome>).data,
      FileDeliveryOutcome.cancelled,
    );
    expect(delivery.extension, 'pdf');
  });

  test('UX-019: both reports anchor the share sheet', () async {
    const origin = Rect.fromLTWH(300, 40, 48, 48);
    final csv = _Delivery(FileDeliveryOutcome.shared);
    await ExportCsvUseCase(delivery: csv)(report(), shareOrigin: origin);
    expect(csv.shareOrigin, origin);

    final pdf = _Delivery(FileDeliveryOutcome.shared);
    await ExportPdfUseCase(delivery: pdf)(report(), shareOrigin: origin);
    expect(pdf.shareOrigin, origin);
  });

  test('CSV amounts are written at the currency precision', () async {
    final delivery = _Delivery(FileDeliveryOutcome.shared);
    await ExportCsvUseCase(delivery: delivery)(report());

    final csv = await delivery.file!.readAsString();
    // 0.1 + 0.2 is 0.30000000000000004 in doubles.
    expect(csv, contains('Total Spending,0.300'));
    expect(csv, contains('2026-09-10,0.100,'));
    expect(csv, isNot(contains('0000000')));
  });

  group('UX-089: the files say what they cover', () {
    test('the CSV names the budget and the currency', () async {
      final delivery = _Delivery(FileDeliveryOutcome.shared);
      await ExportCsvUseCase(delivery: delivery)(
        report(),
        budgetName: 'Household',
      );
      final lines = (await delivery.file!.readAsString()).split(
        RegExp(r'\r?\n'),
      );
      expect(lines, containsAllInOrder(['Budget,Household', 'Currency,OMR']));
      expect(lines, contains(startsWith('Date,Amount (OMR),Category')));
    });

    test('both files are named by their dates', () async {
      final csv = _Delivery(FileDeliveryOutcome.shared);
      await ExportCsvUseCase(delivery: csv)(report());
      expect(csv.fileName, 'monivo-report-2026-09-01-to-2026-09-30.csv');
      expect(csv.file!.path, endsWith(csv.fileName!));

      final pdf = _Delivery(FileDeliveryOutcome.shared);
      await ExportPdfUseCase(delivery: pdf)(report());
      expect(pdf.fileName, 'monivo-report-2026-09-01-to-2026-09-30.pdf');
    });

    test('the PDF names the budget under its title', () {
      expect(
        ExportPdfUseCase.subtitle(report(), budgetName: 'Household'),
        'Household · 1 – 30 Sep 2026',
      );
      expect(ExportPdfUseCase.subtitle(report()), '1 – 30 Sep 2026');
    });
  });

  group('UX-089: the message follows the share outcome', () {
    for (final (outcome, message) in [
      (FileDeliveryOutcome.shared, 'CSV report shared.'),
      (FileDeliveryOutcome.saved, 'CSV report saved.'),
      (FileDeliveryOutcome.handedOff, 'CSV report sent to the share sheet.'),
      (FileDeliveryOutcome.cancelled, 'CSV report not shared.'),
    ]) {
      testWidgets('$outcome: "$message"', (tester) async {
        final data = report();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => ReportExport.run(
                    context,
                    data,
                    csv: true,
                    budgetName: 'Household',
                    exportCsv: _Csv(outcome),
                  ),
                  child: const Text('Export'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Export'));
        await tester.pumpAndSettle();
        expect(find.text(message), findsOneWidget);
      });
    }
  });

  group('the CSV says what the page says', () {
    List<String> lines(String csv) => csv.split(RegExp(r'\r?\n'));

    test('no budget named: no Budget row, the dates head the file', () {
      final csv = const ExportCsvUseCase().buildCsv(report(), null);
      expect(csv, isNot(contains('Budget,')));
      expect(lines(csv).first, startsWith('Expense Report - 2026-09-01'));
    });

    test('a budget page writes its own average without the bills, then '
        'the bills on their own row', () {
      final csv = const ExportCsvUseCase().buildCsv(
        report(),
        'September',
        pageAverage: (daily: 0.002, billsSetAside: 0.24),
      );
      final rows = lines(csv);
      final at = rows.indexWhere(
        (r) => r.startsWith('Average Daily Spending (bills set aside not '),
      );
      expect(
        rows[at],
        'Average Daily Spending (bills set aside not counted),0.002',
      );
      expect(rows[at + 1], 'Bills set aside,0.240');
      expect(csv, contains('Budget,September'));
    });

    test('without bills set aside the average keeps its plain name', () {
      final csv = const ExportCsvUseCase().buildCsv(
        report(),
        'September',
        pageAverage: (daily: 0.01, billsSetAside: 0),
      );
      expect(csv, contains('Average Daily Spending,0.010'));
      expect(csv, isNot(contains('Bills set aside')));
    });
  });

  group('UX-053: a filtered export says so', () {
    const food = ExpenseHistoryFilter(
      categoryId: 'food',
      minAmount: 0.05,
      tags: ['work'],
      receiptOnly: true,
    );

    test('the CSV names the filter under its title', () async {
      final delivery = _Delivery(FileDeliveryOutcome.shared);
      await ExportCsvUseCase(delivery: delivery)(report(filter: food));
      final lines = (await delivery.file!.readAsString()).split(
        RegExp(r'\r?\n'),
      );
      expect(lines[1], 'Filtered: Food · Min 0.050 · #work · Has receipt');
    });

    test('an unfiltered CSV has no such line', () async {
      final delivery = _Delivery(FileDeliveryOutcome.shared);
      await ExportCsvUseCase(delivery: delivery)(report());
      expect(await delivery.file!.readAsString(), isNot(contains('Filtered')));
    });

    test('the PDF names it too', () {
      expect(
        ReportFilterText.line(report(filter: food), (v) => 'OMR $v'),
        'Filtered: Food · Min OMR 0.05 · #work · Has receipt',
      );
      expect(ReportFilterText.line(report(), (v) => '$v'), isNull);
    });
  });
}

class _Csv extends ExportCsvUseCase {
  final FileDeliveryOutcome outcome;

  const _Csv(this.outcome);

  @override
  Future<ReportResult<FileDeliveryOutcome>> call(
    ReportData data, {
    Rect? shareOrigin,
    String? budgetName,
    ReportPageAverage? pageAverage,
  }) async => ReportSuccess(outcome);
}

class _Delivery extends FileDeliveryService {
  final FileDeliveryOutcome outcome;
  File? file;
  String? fileName;
  String? extension;
  FileDestination? destination;
  Rect? shareOrigin;

  _Delivery(this.outcome);

  @override
  Future<FileDeliveryOutcome> deliver({
    required File file,
    required String fileName,
    required String mimeType,
    required String extension,
    required FileDestination destination,
    String? shareText,
    Rect? shareOrigin,
  }) async {
    this.shareOrigin = shareOrigin;
    this.file = file;
    this.fileName = fileName;
    this.extension = extension;
    this.destination = destination;
    return outcome;
  }
}
