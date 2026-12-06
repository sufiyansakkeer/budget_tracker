import 'dart:io';
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/files/file_delivery_service.dart';

import '../entities/report_data.dart';
import '../entities/report_failure.dart';
import '../services/report_filter_text.dart';
import '../services/report_insight_generator.dart';

/// The fonts a report PDF is drawn with: the app's own Bricolage Grotesque
/// (its static cuts), and the
/// bundled Omani Rial sign and other currency signs as fallbacks.
///
/// The PDF used the built-in Helvetica, which only has Latin-1 glyphs, so
/// ₹, €, the Omani Rial sign, "—" and "•" were drawn as crossed boxes.
class PdfFonts {
  final ByteData regular;
  final ByteData bold;
  final ByteData omaniRial;
  final ByteData currencySigns;

  const PdfFonts({
    required this.regular,
    required this.bold,
    required this.omaniRial,
    required this.currencySigns,
  });

  static Future<PdfFonts> load() async => PdfFonts(
    regular: await rootBundle.load(
      'assets/fonts/bricolage/BricolageGrotesque-Regular.ttf',
    ),
    bold: await rootBundle.load(
      'assets/fonts/bricolage/BricolageGrotesque-Bold.ttf',
    ),
    omaniRial: await rootBundle.load(
      'assets/fonts/omani_rial/MonivoOmaniRial-Medium.ttf',
    ),
    currencySigns: await rootBundle.load(
      'assets/fonts/currency_signs/MonivoCurrencySigns-Regular.ttf',
    ),
  );

  /// Whether the regular font or one of the fallbacks has a glyph for
  /// every character of [text]. Checked on a scratch document, so nothing
  /// is added to the report.
  bool Function(String text) coverage() {
    final probe = PdfDocument();
    final fonts = [
      PdfTtfFont(probe, regular),
      PdfTtfFont(probe, omaniRial),
      PdfTtfFont(probe, currencySigns),
    ];
    return (text) => text.runes.every(
      (rune) => fonts.any((font) => font.isRuneSupported(rune)),
    );
  }
}

/// Generates a professional PDF report (overview, category summary, trends,
/// insights) from [ReportData] and opens the share sheet.
class ExportPdfUseCase {
  final FileDeliveryService delivery;

  const ExportPdfUseCase({this.delivery = const FileDeliveryService()});

  /// What happened to the file: a closed share sheet is not an export.
  /// [shareOrigin] anchors the share sheet on iPad; [budgetName] is the
  /// budget the report covers, named under the title.
  Future<ReportResult<FileDeliveryOutcome>> call(
    ReportData data, {
    Rect? shareOrigin,
    String? budgetName,
  }) async {
    try {
      final document = buildDocument(
        data,
        await PdfFonts.load(),
        budgetName: budgetName,
      );
      final bytes = await document.save();
      final directory = await getTemporaryDirectory();
      final fileName = ReportFileName.of(data.range, 'pdf');
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(bytes);

      return ReportSuccess(
        await delivery.deliver(
          file: file,
          fileName: fileName,
          mimeType: 'application/pdf',
          extension: 'pdf',
          destination: FileDestination.share,
          shareText: 'Budget Report PDF',
          shareOrigin: shareOrigin,
        ),
      );
    } catch (e) {
      return ReportError(
        ReportFailure(
          type: ReportErrorType.exportFailure,
          message: 'Failed to export PDF: ${e.toString()}',
        ),
      );
    }
  }

  /// The report as a PDF document, drawn with [fonts].
  @visibleForTesting
  pw.Document buildDocument(
    ReportData data,
    PdfFonts fonts, {
    String? budgetName,
  }) {
    final theme = pw.ThemeData.withFont(
      base: pw.Font.ttf(fonts.regular),
      bold: pw.Font.ttf(fonts.bold),
      fontFallback: [
        pw.Font.ttf(fonts.omaniRial),
        pw.Font.ttf(fonts.currencySigns),
      ],
    );
    final document = pw.Document(theme: theme);
    final drawable = fonts.coverage();
    // The report's own currency, the one every on-screen figure uses. It
    // used to come from a budget attached only for the current month, so any
    // other period printed ₹ whatever the budget's currency.
    final currency = data.currency;
    String money(double v) => pdfMoney(v, currency, drawable: drawable);

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Expense Report',
              style: pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.teal700,
              ),
            ),
          ),
          pw.Text(
            subtitle(data, budgetName: budgetName),
            style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
          ),
          if (ReportFilterText.line(data, money) case final filtered?)
            pw.Text(
              filtered,
              style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
            ),
          pw.SizedBox(height: 16),

          pw.Header(level: 1, text: 'Overview'),
          pw.TableHelper.fromTextArray(
            headers: const ['Metric', 'Value'],
            data: [
              ['Total Spending', money(data.overview.totalSpending)],
              ['Total Transactions', '${data.overview.totalTransactions}'],
              [
                'Average Daily Spending',
                money(data.overview.averageDailySpending),
              ],
              [
                'Average Transaction',
                money(data.overview.averageTransactionAmount),
              ],
              ['Highest Expense', money(data.overview.highestExpense)],
              ['Lowest Expense', money(data.overview.lowestExpense)],
            ],
          ),
          pw.SizedBox(height: 16),

          pw.Header(level: 1, text: 'Category Summary'),
          if (data.categoryAnalytics.isEmpty)
            pw.Text('No category data.')
          else
            pw.TableHelper.fromTextArray(
              headers: const ['Category', 'Amount', 'Txns', '% of Total'],
              data: [
                for (final c in data.categoryAnalytics)
                  [
                    c.categoryName,
                    money(c.totalAmount),
                    '${c.transactionCount}',
                    '${c.percentageOfTotal.toStringAsFixed(1)}%',
                  ],
              ],
            ),
          pw.SizedBox(height: 16),

          pw.Header(level: 1, text: 'Spending Trends'),
          for (final line in trendLines(data, money)) pw.Text(line),
          pw.SizedBox(height: 16),

          pw.Header(level: 1, text: 'Insights'),
          for (final insight in insightLines(data, money))
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4),
              child: pw.Text('• $insight'),
            ),
        ],
      ),
    );
    return document;
  }

  /// The line under the title: the budget the report covers, when known,
  /// and its dates ("December · 1 – 30 Dec 2026"). Dates are written the
  /// app's way ([AppDates.span]); the year is always stated, since the PDF
  /// is read later.
  @visibleForTesting
  static String subtitle(ReportData data, {String? budgetName}) {
    final dates = AppDates.span(
      data.range.start,
      data.range.end,
      withYear: true,
    );
    return budgetName == null || budgetName.isEmpty
        ? dates
        : '$budgetName · $dates';
  }

  /// The "Spending Trends" lines. Growth is left out when nothing was spent
  /// in the period before: "0.0%" would read as "no change". It names the
  /// dates it compared with ("1 – 28 Feb"): the days before the range, or
  /// for "This budget" the start of the previous budget. They are written
  /// the app's way ([AppDates.span]); the year shows only when the stretch
  /// isn't in the report's own year ("2 – 31 Dec 2026" under a January 2027
  /// subtitle), since the subtitle states that one.
  @visibleForTesting
  static List<String> trendLines(
    ReportData data,
    String Function(double amount) money,
  ) {
    final trend = data.trend;
    return [
      'Daily average: ${money(trend.dailyAverage)}',
      'Weekly average: ${money(trend.weeklyAverage)}',
      'Monthly average: ${money(trend.monthlyAverage)}',
      if (trend.hasPreviousPeriod)
        'Growth vs previous period '
            '(${AppDates.span(data.previousStart, data.previousEnd, now: data.range.end)}): '
            '${(trend.growthRate * 100).toStringAsFixed(1)}%',
      'Consistency score: '
          '${(trend.consistencyScore * 100).toStringAsFixed(0)}%',
    ];
  }

  /// The report's own insights, with amounts the PDF can draw.
  @visibleForTesting
  static List<String> insightLines(
    ReportData data,
    String Function(double amount) money,
  ) => [
    for (final insight in const ReportInsightGenerator().generate(
      data,
      money: money,
    ))
      insight.message,
  ];

  /// [amount] as the PDF shows it: the currency's symbol at its real
  /// precision (OMR keeps its fils, a whole amount shows no decimals), or the
  /// ISO code when the PDF's fonts cannot draw the symbol (the dirham's
  /// Arabic letters). Bidi marks the app adds for right-to-left symbols are
  /// dropped; the PDF has no glyph for them. No currency: a plain number.
  @visibleForTesting
  static String pdfMoney(
    double amount,
    String? currency, {
    required bool Function(String text) drawable,
  }) {
    if (currency == null || currency.isEmpty) {
      return NumberFormat.decimalPatternDigits(
        decimalDigits: amount == amount.roundToDouble() ? 0 : 2,
      ).format(amount);
    }
    final digits = CurrencyFormatter.exactDisplayDigits(amount, code: currency);
    final symbol = CurrencyFormatter.format(
      amount,
      code: currency,
      decimalDigits: digits,
    ).replaceAll(_bidiMarks, '');
    if (drawable(symbol)) return symbol;
    return NumberFormat.currency(
      symbol: '${currency.toUpperCase()}\u00A0',
      decimalDigits: digits,
    ).format(amount);
  }

  static final RegExp _bidiMarks = RegExp(
    '[\u200E\u200F\u202A-\u202E\u2066-\u2069]',
  );
}
