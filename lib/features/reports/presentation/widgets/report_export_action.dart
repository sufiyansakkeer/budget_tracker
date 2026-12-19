import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/files/file_delivery_service.dart';
import '../../../../core/theme/line_type.dart';
import '../bloc/reports_bloc.dart';
import '../bloc/reports_state.dart';
import 'report_copy.dart';
import 'report_export.dart';
import 'report_pdf.dart';

/// "Export CSV or PDF" (spec §3.4, §6): one icon that opens a menu of the
/// two, for the report in the nearest [ReportsBloc]. Shown only with
/// something to export (UX-089).
///
/// [onExporting] gets the kind being made ("PDF") while the file is made,
/// then null, so the page can say it ([ReportExportStatus]).
class ReportExportAction extends StatefulWidget {
  final ValueChanged<String?> onExporting;

  const ReportExportAction({super.key, required this.onExporting});

  @override
  State<ReportExportAction> createState() => _ReportExportActionState();
}

class _ReportExportActionState extends State<ReportExportAction> {
  String? _exporting;

  Future<void> _export({required bool csv, Rect? shareOrigin}) async {
    final state = context.read<ReportsBloc>().state;
    final data = state.data;
    if (data == null || _exporting != null) return;
    final kind = csv ? 'CSV' : 'PDF';
    setState(() => _exporting = kind);
    widget.onExporting(kind);
    await ReportExport.run(
      context,
      data,
      csv: csv,
      shareOrigin: shareOrigin,
      budgetName: ReportPdf.budgetName(state),
      pageAverage: ReportPdf.pageAverage(state),
      pdf: ReportPdf.builder(state, data),
    );
    if (!mounted) return;
    setState(() => _exporting = null);
    widget.onExporting(null);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReportsBloc, ReportsState>(
      buildWhen: (a, b) =>
          (a.data?.isEmpty ?? true) != (b.data?.isEmpty ?? true),
      builder: (context, state) {
        if (state.data?.isEmpty ?? true) return const SizedBox.shrink();
        return Builder(
          builder: (origin) => PopupMenuButton<bool>(
            key: const Key('reportsExport'),
            tooltip: ReportCopy.export,
            position: PopupMenuPosition.under,
            enabled: _exporting == null,
            popUpAnimationStyle: AppMotion.menuStyle(origin),
            icon: const Icon(Icons.ios_share_rounded),
            onSelected: (csv) => _export(
              csv: csv,
              shareOrigin: FileDeliveryService.originOf(origin),
            ),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: true,
                child: ListTile(
                  leading: const Icon(Icons.table_chart_outlined),
                  title: Text(ReportCopy.exportCsv),
                ),
              ),
              PopupMenuItem(
                value: false,
                child: ListTile(
                  leading: const Icon(Icons.picture_as_pdf_outlined),
                  title: Text(ReportCopy.exportPdf),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// "Making the PDF…" under the title while an export is made (R-11): a
/// small ring and the words, said once.
class ReportExportStatus extends StatelessWidget {
  final String kind;

  const ReportExportStatus({super.key, required this.kind});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
      child: Semantics(
        liveRegion: true,
        child: Row(
          children: [
            SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2, color: muted),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                ReportCopy.making(kind),
                style: LineType.meta.copyWith(color: muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
