import 'dart:io';
import 'dart:ui' show Rect;

import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';

import '../entities/report_data.dart';
import '../entities/report_failure.dart';
import '../services/report_filter_text.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/files/file_delivery_service.dart';

/// The daily average a budget's page shows, without the bills it set
/// aside ([billsSetAside]).
typedef ReportPageAverage = ({double daily, double billsSetAside});

/// Exports the filtered expenses and summary statistics to a CSV file and
/// opens the share sheet.
class ExportCsvUseCase {
  final FileDeliveryService delivery;

  const ExportCsvUseCase({this.delivery = const FileDeliveryService()});

  /// What happened to the file: a closed share sheet is not an export.
  /// [shareOrigin] anchors the share sheet on iPad; [budgetName] is the
  /// budget the report covers, named in the file; [pageAverage] is the
  /// page's own daily average, written in place of the report's.
  Future<ReportResult<FileDeliveryOutcome>> call(
    ReportData data, {
    Rect? shareOrigin,
    String? budgetName,
    ReportPageAverage? pageAverage,
  }) async {
    try {
      final csv = buildCsv(data, budgetName, pageAverage: pageAverage);
      final directory = await getTemporaryDirectory();
      final fileName = ReportFileName.of(data.range, 'csv');
      final file = File('${directory.path}/$fileName');
      await file.writeAsString(csv);

      return ReportSuccess(
        await delivery.deliver(
          file: file,
          fileName: fileName,
          mimeType: 'text/csv',
          extension: 'csv',
          destination: FileDestination.share,
          shareText: 'Budget Report CSV',
          shareOrigin: shareOrigin,
        ),
      );
    } catch (e) {
      return ReportError(
        ReportFailure(
          type: ReportErrorType.exportFailure,
          message: 'Failed to export CSV: ${e.toString()}',
        ),
      );
    }
  }

  /// The file's text.
  String buildCsv(
    ReportData data,
    String? budgetName, {
    ReportPageAverage? pageAverage,
  }) {
    // At the currency's precision: sums and averages of doubles end in
    // ...0000000004 otherwise. Plain numbers, so a spreadsheet can add them;
    // the currency is named once, in its own row and the Amount header.
    final code = data.currency?.toUpperCase();
    final digits = CurrencyFormatter.decimalDigitsFor(code ?? '');
    String money(double amount) => amount.toStringAsFixed(digits);
    final rows = <List<Object?>>[
      [
        'Expense Report - ${data.range.start.toIso8601String().substring(0, 10)} '
            'to ${data.range.end.toIso8601String().substring(0, 10)}',
      ],
      if (ReportFilterText.line(data, money) case final filtered?) [filtered],
      if (budgetName != null && budgetName.isNotEmpty) ['Budget', budgetName],
      if (code != null && code.isNotEmpty) ['Currency', code],
      [],
      ['Total Spending', money(data.overview.totalSpending)],
      ['Total Transactions', data.overview.totalTransactions],
      // The page's own average, in its words, with what it leaves out on
      // the next row: average × days + bills is the total.
      if (pageAverage == null)
        ['Average Daily Spending', money(data.overview.averageDailySpending)]
      else if (pageAverage.billsSetAside > 0) ...[
        [
          'Average Daily Spending (bills set aside not counted)',
          money(pageAverage.daily),
        ],
        ['Bills set aside', money(pageAverage.billsSetAside)],
      ] else
        ['Average Daily Spending', money(pageAverage.daily)],
      ['Average Transaction', money(data.overview.averageTransactionAmount)],
      ['Highest Expense', money(data.overview.highestExpense)],
      ['Lowest Expense', money(data.overview.lowestExpense)],
      [],
      [
        'Date',
        code == null || code.isEmpty ? 'Amount' : 'Amount ($code)',
        'Category',
        'Note',
        'Tags',
        'Receipt',
      ],
    ];

    final nameById = {for (final c in data.categories) c.id: c.name};

    for (final expense in data.filteredExpenses) {
      rows.add([
        expense.date.toIso8601String().substring(0, 10),
        money(expense.amount),
        nameById[expense.categoryId] ?? expense.categoryId,
        expense.note ?? '',
        expense.tags.join(', '),
        (expense.receiptImagePath != null &&
                expense.receiptImagePath!.isNotEmpty)
            ? 'Yes'
            : 'No',
      ]);
    }

    const converter = ListToCsvConverter();
    return converter.convert(rows);
  }
}
