/// What a report PDF holds: the screen's own sections in the screen's
/// words, so the file mirrors the page (R-03). Built by the Reports
/// screen; the PDF use case only draws it.
class ReportPdfContent {
  /// Under the title: the budget and the dates.
  final String subtitle;
  final List<ReportPdfBlock> blocks;

  const ReportPdfContent({required this.subtitle, required this.blocks});
}

/// One piece of a report PDF.
sealed class ReportPdfBlock {
  const ReportPdfBlock();
}

/// A section's heading ("Day by day").
class ReportPdfHeading extends ReportPdfBlock {
  final String text;

  /// The page's lead ("November closed ₹1,240 under"), drawn larger.
  final bool lead;

  const ReportPdfHeading(this.text, {this.lead = false});
}

/// A line of text; [strong] draws it bold, [muted] in grey.
class ReportPdfLine extends ReportPdfBlock {
  final String text;
  final bool strong;
  final bool muted;

  const ReportPdfLine(this.text, {this.strong = false, this.muted = false});
}

/// A table with a header row.
class ReportPdfTable extends ReportPdfBlock {
  final List<String> headers;
  final List<List<String>> rows;

  const ReportPdfTable({required this.headers, required this.rows});
}
