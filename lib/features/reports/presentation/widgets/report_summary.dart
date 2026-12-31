import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/widgets/change_motion.dart';
import 'report_period_motion.dart';

/// The top of a budget's report, in the parts an ended budget and a running
/// one share: the big line, the budget's track, the track's key and the
/// facts under it. Shown by itself it lays them out; in a
/// [ReportSummaryView] kept in place, choosing another budget moves them.
abstract class ReportSummary extends StatelessWidget {
  const ReportSummary({super.key});

  /// The budget's id.
  String get period;

  Widget headline(BuildContext context);

  /// Space between the big line and the track.
  double get trackGap;

  /// How much of the budget was spent, 0 – 1.
  double get spentShare;

  /// The track, its 14 dp stroke starting 16 dp down, so both kinds line
  /// up. Its spent piece starts at [from] of the budget and moves to its
  /// place; null draws it as on a first view.
  Widget track(BuildContext context, double? from);

  /// The track and its key as a screen reader says them, once.
  String get spokenTrack;

  /// "Spent ₹6,000", the key's first entry.
  String get spentWords;

  /// The key under the track: a [CarriedText] of [spentWords], the rest
  /// in [PeriodPart]s.
  Widget trackKey(BuildContext context);

  /// What follows; null when nothing does.
  Widget? facts(BuildContext context);

  @override
  Widget build(BuildContext context) => ReportSummaryView(summary: this);
}

/// Lays out a [ReportSummary]. When it is given another budget's, the spent
/// piece of the track runs from the old share to the new (200 ms) and
/// "Spent ₹6,000" rolls; the other words give way ([PeriodSwap]) and what
/// moved down or up glides.
class ReportSummaryView extends StatelessWidget {
  final ReportSummary summary;

  const ReportSummaryView({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final s = summary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PeriodSwap(period: s.period, child: s.headline(context)),
          SizedBox(height: s.trackGap),
          Glide(
            token: s.period,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  label: CurrencyFormatter.forSpeech(s.spokenTrack),
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SummaryTrack(summary: s),
                      PeriodSwap(
                        period: s.period,
                        parts: true,
                        carried: s.spentWords,
                        child: s.trackKey(context),
                      ),
                    ],
                  ),
                ),
                PeriodSwap(
                  period: s.period,
                  child: s.facts(context) ?? const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The track: when the budget changes, the new one's spent piece starts
/// where the old one's is drawn, mid-move included, over the old track as
/// that fades.
class _SummaryTrack extends StatefulWidget {
  final ReportSummary summary;

  const _SummaryTrack({required this.summary});

  @override
  State<_SummaryTrack> createState() => _SummaryTrackState();
}

class _SummaryTrackState extends State<_SummaryTrack>
    with SingleTickerProviderStateMixin {
  /// Keeps the time of the move the tracks draw.
  late final AnimationController _c;
  double? _from;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: AppMotion.move, value: 1);
  }

  @override
  void didUpdateWidget(_SummaryTrack old) {
    super.didUpdateWidget(old);
    if (old.summary.period == widget.summary.period) return;
    if (AppMotion.isReduced(context)) {
      _from = null;
      _c.value = 1;
      return;
    }
    final to = old.summary.spentShare;
    final from = _from ?? to;
    _from = from + (to - from) * AppMotion.lineOut.transform(_c.value);
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PeriodSwap(
    period: widget.summary.period,
    parts: true,
    child: widget.summary.track(context, _from),
  );
}
