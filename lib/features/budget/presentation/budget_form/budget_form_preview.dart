import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../dashboard/presentation/line/home_figure.dart';
import '../../../dashboard/presentation/line/home_not_started.dart';
import '../../../dashboard/presentation/line/line_copy.dart';
import '../../../dashboard/presentation/line/not_running_copy.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../widgets/budget_not_running_view.dart';
import '../widgets/budget_track.dart';
import 'budget_draft_preview.dart';
import 'budget_form_copy.dart';

/// What the budget gives, under its dates (the spec's working card): the
/// figure, the budget's own track and the bills in its dates no budget
/// sets aside. Every figure is the engine's for the draft ([after]); this
/// only lays them out.
///
/// - A budget running today: Today's Safe Spending ("₹959.09 today"), and
///   when editing, "was ₹868.18" (the saved budget's, [before]), the track
///   with its ring and "₹26,000 left in this budget", Left today and
///   Tomorrow.
/// - A new budget: its free part drawn as a draft, outlined with a mark a
///   day, "₹13,000 free to spend over 10 days".
/// - Not started: its first day's amount in muted ink, "Not for today".
///
/// The track moves from where it is drawn (FLIP, 200 ms) and the figures
/// change with it, without rolling. With reduced motion the new card fades
/// in over 120 ms.
class BudgetFormPreview extends StatelessWidget {
  /// The draft's result; null shows [waiting].
  final BudgetDraftResult? after;

  /// The saved budget's figures when editing, for "was".
  final SafeToSpendEntity? before;
  final bool editing;

  /// Why there is nothing to show yet.
  final String waiting;

  const BudgetFormPreview({
    super.key,
    required this.after,
    required this.before,
    required this.editing,
    required this.waiting,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final dark = theme.brightness == Brightness.dark;
    final result = after;
    final body = result == null
        ? _Waiting(text: waiting)
        : _Body(result: result, before: before, editing: editing);
    return Container(
      key: const Key('budgetPreview'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(LineShapes.card),
        border: dark ? Border.all(color: line.hair) : null,
      ),
      child: _ReducedFade(
        changeKey: result == null ? waiting : _signature(result.e),
        child: body,
      ),
    );
  }

  static String _signature(SafeToSpendEntity e) => [
    e.dailySafeToSpend,
    e.freeToSpend,
    e.availableBalance,
    e.upcomingCommitments,
    e.totalDays,
    e.startDate,
    e.currency,
  ].join('|');
}

class _Waiting extends StatelessWidget {
  final String text;

  const _Waiting({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      key: const Key('budgetPreviewWaiting'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          BudgetFormCopy.kickerToday,
          style: LineType.meta.copyWith(
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Semantics(
          liveRegion: true,
          child: Text(
            text,
            style: TextStyle(
              fontSize: 15,
              height: 1.4,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

class _Body extends StatelessWidget {
  final BudgetDraftResult result;
  final SafeToSpendEntity? before;
  final bool editing;

  const _Body({
    required this.result,
    required this.before,
    required this.editing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final e = result.e;
    final c = e.currency;
    String amt(double v) => LineCopy.amount(v, c);
    final small = LineType.meta.copyWith(color: muted);
    final kick = LineType.meta.copyWith(
      fontWeight: FontWeight.w600,
      color: muted,
    );

    final ended = e.status == SafeToSpendStatus.periodEnded;
    final notStarted = e.status == SafeToSpendStatus.notStarted;
    final running = !ended && !notStarted;
    final kept = e.reservedAmount ?? 0;
    final savings = e.remainingSavingsTarget ?? 0;
    final short = e.shortfall > 0;

    // The figure and what it is.
    final String kicker;
    String? figure;
    String? word;
    String? spokenFigure;
    String? was;
    String? sub;
    if (running) {
      kicker = editing
          ? BudgetFormCopy.kickerAfter
          : BudgetFormCopy.kickerToday;
      figure = LineCopy.safeFull(e.dailySafeToSpend, c);
      word = BudgetFormCopy.today;
      spokenFigure = BudgetFormCopy.figureToday(figure);
      final b = before;
      if (editing && b != null && b.isRunning && b.currency == c) {
        final then = LineCopy.safeFull(b.dailySafeToSpend, c);
        if (then != figure) was = BudgetFormCopy.was(then);
      }
    } else if (notStarted) {
      kicker = BudgetFormCopy.kickerFirstDay;
      figure = LineCopy.safeFull(NotStartedFigures.firstDay(e), c);
      word = BudgetFormCopy.aDay;
      spokenFigure = BudgetFormCopy.figureADay(figure);
      sub = NotRunningCopy.startsFrom(e.startDate);
    } else {
      kicker = BudgetFormCopy.ended(e.endDate);
    }

    final Widget track;
    if (ended) {
      final left = e.availableBalance;
      track = BudgetTrack(
        mode: BudgetTrackMode.closed,
        budget: e.budgetAmount,
        spent: e.periodSpent,
        bills: 0,
        kept: 0,
        savings: 0,
        lent: e.loanEffect < 0 ? -e.loanEffect : 0,
        free: left < 0 ? 0 : left,
        billsAvailable: true,
        currency: c,
        left: left < 0 ? -e.balanceAmount : left,
        words: NotRunningPlanCopy.atClose(e),
      );
    } else if (editing && running) {
      track = BudgetTrack(
        budget: e.budgetAmount,
        spent: e.periodSpent,
        bills: e.upcomingCommitments,
        payBack: e.loansSetAside,
        kept: kept,
        savings: savings,
        lent: e.loanEffect < 0 ? -e.loanEffect : 0,
        free: e.freeToSpend,
        shortfall: e.shortfall,
        billsAvailable: e.commitmentsAvailable,
        currency: c,
        left: e.availableBalance < 0 ? -e.balanceAmount : e.availableBalance,
        words: e.balanceReading == BalanceReading.short
            ? PlanCopy.shortOf
            : null,
      );
    } else {
      final days = e.remainingDays;
      track = BudgetTrack(
        mode: BudgetTrackMode.future,
        budget: e.budgetAmount,
        spent: e.periodSpent,
        bills: e.upcomingCommitments,
        payBack: e.loansSetAside,
        kept: kept,
        savings: savings,
        free: e.freeToSpend,
        shortfall: e.shortfall,
        billsAvailable: e.commitmentsAvailable,
        currency: c,
        left: short ? -e.shortfall : e.freeToSpend,
        words: short
            ? BudgetFormCopy.setAsidesTakeAll
            : BudgetFormCopy.freeOver(days),
        dayMarks: days,
        semanticsLabel: BudgetFormCopy.draftTrack(
          PlanCopy.trackLabel(
            budget: e.budgetAmount,
            spent: e.periodSpent,
            bills: e.billsSetAside,
            payBack: e.loansSetAside,
            billsAvailable: e.commitmentsAvailable,
            kept: kept,
            savings: savings,
            free: e.freeToSpend,
            shortfall: e.shortfall,
            currency: c,
          ),
          days,
        ),
      );
    }

    final rows = <(String, String)>[
      if (editing && running) ...[
        // Safe amounts round down.
        (BudgetFormCopy.leftToday, LineCopy.safeFull(e.remainingToday, c)),
        if (e.tomorrowIfNoMoreSpending case final t?)
          (
            BudgetFormCopy.tomorrow,
            BudgetFormCopy.about(LineCopy.safeFull(t, c)),
          ),
      ],
    ];

    final notLinked = [
      for (final n in result.notLinked)
        (title: n.bill.title, due: amt(n.due), first: n.first),
    ];

    final spoken = [kicker, ?spokenFigure, ?was, ?sub].join('. ');

    return Column(
      key: const Key('budgetPreviewFigures'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          liveRegion: true,
          label: CurrencyFormatter.forSpeech(spoken),
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(kicker, style: kick),
              if (figure != null) ...[
                const SizedBox(height: 2),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: HomeFigure(
                    key: const Key('budgetPreviewFigure'),
                    figure: figure,
                    word: word!,
                    later: notStarted,
                    size: 32,
                  ),
                ),
              ],
              if (was != null)
                Text(
                  was,
                  key: const Key('budgetPreviewWas'),
                  style: small.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              if (sub != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(sub, style: small),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        track,
        if (rows.isNotEmpty) ...[
          const SizedBox(height: 8),
          for (final (k, v) in rows) _Row(label: k, value: v),
        ],
        if (!e.commitmentsAvailable)
          _Note(text: BudgetFormCopy.billsUnavailable, lead: null),
        if (notLinked.isNotEmpty)
          _Note(
            key: const Key('budgetPreviewNotLinked'),
            text: BudgetFormCopy.notLinked(notLinked),
            lead: BudgetFormCopy.notLinkedLead(notLinked),
          ),
      ],
    );
  }
}

/// "Left today ₹659.09": 40 dp, a hairline above.
class _Row extends StatelessWidget {
  final String label;
  final String value;

  const _Row({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final type = context.appTypography;
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.only(top: 8, bottom: 6),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.line.hair)),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
            Text(
              value,
              semanticsLabel: CurrencyFormatter.speechLabel(value),
              style: AppTypography.figureAt(
                type.moneyBody,
                size: 15,
                weight: FontWeight.w800,
              ).copyWith(color: ink),
            ),
          ],
        ),
      ),
    );
  }
}

/// A sentence under the track with the not-linked shape (dashed square),
/// its [lead] in ink: what the budget doesn't set aside.
class _Note extends StatelessWidget {
  final String text;
  final String? lead;

  const _Note({super.key, required this.text, required this.lead});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    // The lead in bold wherever the language puts it in the sentence.
    final l = lead;
    final at = l == null || l.isEmpty ? -1 : text.indexOf(l);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.line.hair)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: MoneyShape(kind: MoneyShapeKind.branch, size: 14),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: at < 0
                    ? [TextSpan(text: text)]
                    : [
                        if (at > 0) TextSpan(text: text.substring(0, at)),
                        TextSpan(
                          text: l,
                          style: TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(text: text.substring(at + l!.length)),
                      ],
              ),
              semanticsLabel: CurrencyFormatter.speechLabel(text),
              style: LineType.meta.copyWith(color: muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// With reduced motion, the card's new values fade in over 120 ms when
/// [changeKey] changes (the old ones were on screen until then); otherwise
/// the track's own move carries the change.
class _ReducedFade extends StatefulWidget {
  final Object changeKey;
  final Widget child;

  const _ReducedFade({required this.changeKey, required this.child});

  @override
  State<_ReducedFade> createState() => _ReducedFadeState();
}

class _ReducedFadeState extends State<_ReducedFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.micro,
    value: 1,
  );

  @override
  void didUpdateWidget(_ReducedFade old) {
    super.didUpdateWidget(old);
    if (old.changeKey != widget.changeKey && AppMotion.isReduced(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _c, child: widget.child);
}
