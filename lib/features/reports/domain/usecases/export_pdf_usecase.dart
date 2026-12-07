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
import '../entities/report_pdf_content.dart';
import '../services/report_filter_text.dart';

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

/// How an amount is written in the PDF ([ExportPdfUseCase.pdfMoney]).
typedef PdfMoney = String Function(double amount);

/// Builds the PDF's content with the PDF's own money format.
typedef ReportPdfBuilder = ReportPdfContent Function(PdfMoney money);

/// Draws the report as a PDF that mirrors the Reports screen (R-03): its
/// sections in its words, in ink on white, and opens the share sheet. The
/// screen builds the content ([ReportPdfBuilder]); without it the PDF
/// holds the total and Where it went.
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
    ReportPdfBuilder? content,
  }) async {
    try {
      final document = buildDocument(
        data,
        await PdfFonts.load(),
        budgetName: budgetName,
        content: content,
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
          shareText: 'Monivo report',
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

  /// The title, in ink: the product's name, not a teal "Expense Report".
  static const String title = 'Monivo report';

  /// Ink and muted grey, as the screen's light theme draws text.
  static const PdfColor _ink = PdfColor.fromInt(0xFF1B2333);
  static const PdfColor _muted = PdfColor.fromInt(0xFF5A6273);
  static const PdfColor _hair = PdfColor.fromInt(0xFFD9DCE3);

  /// The report as a PDF document, drawn with [fonts].
  @visibleForTesting
  pw.Document buildDocument(
    ReportData data,
    PdfFonts fonts, {
    String? budgetName,
    ReportPdfBuilder? content,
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
    // The report's own currency, the one every on-screen figure uses.
    final currency = data.currency;
    String money(double v) => pdfMoney(v, currency, drawable: drawable);
    final page =
        content?.call(money) ??
        fallback(data, money, budgetName: budgetName);

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 22,
              fontWeight: pw.FontWeight.bold,
              color: _ink,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            page.subtitle,
            style: const pw.TextStyle(fontSize: 12, color: _muted),
          ),
          if (ReportFilterText.line(data, money) case final filtered?)
            pw.Text(
              filtered,
              style: const pw.TextStyle(fontSize: 12, color: _muted),
            ),
          pw.SizedBox(height: 12),
          for (final block in page.blocks) _draw(block),
        ],
      ),
    );
    return document;
  }

  static pw.Widget _draw(ReportPdfBlock block) => switch (block) {
    ReportPdfHeading(:final text, :final lead) => pw.Padding(
      padding: pw.EdgeInsets.only(top: lead ? 4 : 16, bottom: 6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: lead ? 18 : 14,
          fontWeight: pw.FontWeight.bold,
          color: _ink,
        ),
      ),
    ),
    ReportPdfLine(:final text, :final strong, :final muted) => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: muted ? _muted : _ink,
        ),
      ),
    ),
    ReportPdfTable(:final headers, :final rows) => pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      border: const pw.TableBorder(
        horizontalInside: pw.BorderSide(color: _hair, width: 0.5),
        bottom: pw.BorderSide(color: _hair, width: 0.5),
      ),
      headerStyle: pw.TextStyle(
        fontSize: 10,
        fontWeight: pw.FontWeight.bold,
        color: _muted,
      ),
      headerDecoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: _ink, width: 0.8)),
      ),
      cellStyle: const pw.TextStyle(fontSize: 10, color: _ink),
      cellAlignment: pw.Alignment.centerLeft,
    ),
  };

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

  /// Without the screen's content: the total and Where it went.
  @visibleForTesting
  static ReportPdfContent fallback(
    ReportData data,
    PdfMoney money, {
    String? budgetName,
  }) => ReportPdfContent(
    subtitle: subtitle(data, budgetName: budgetName),
    blocks: [
      ReportPdfHeading(
        '${money(data.overview.totalSpending)} spent',
        lead: true,
      ),
      const ReportPdfHeading('Where it went'),
      ReportPdfTable(
        headers: const ['Category', 'Spent', 'Share'],
        rows: [
          for (final c in data.categoryAnalytics)
            [
              c.categoryName,
              money(c.totalAmount),
              '${c.percentageOfTotal.round()}%',
            ],
        ],
      ),
    ],
  );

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
