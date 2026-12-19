import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/presentation/widgets/budget_track.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../budget/domain/entities/budget_error.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/usecases/manage_budget_usecase.dart';
import '../../../expenses/presentation/quick_add/quick_add_sheet.dart';
import '../../domain/entities/recent_expense_entity.dart';
import '../../domain/usecases/get_recent_expenses_usecase.dart';
import '../../domain/usecases/get_safe_to_spend_usecase.dart';
import '../line/day_close.dart';
import '../widgets/safe_to_spend_copy.dart';
import '../../../../l10n/l10n.dart';

/// Today's figures and today's expenses (newest first), for the review.
typedef EveningReview = (SafeToSpendEntity today, List<RecentExpenseEntity>);

/// The evening review, opened from the evening summary: today's bar and
/// tomorrow's at one scale, a prompt for anything forgotten, then the day's
/// expenses.
class EveningReviewScreen extends StatefulWidget {
  /// The active budget's day; null when none runs today.
  final Future<EveningReview?> Function() load;

  /// "Add an expense from today": quick add in the app.
  final Future<void> Function(BuildContext context) onAddForgotten;

  /// The time shown beside the date; the wall clock in the app.
  final DateTime Function() now;

  const EveningReviewScreen({
    super.key,
    this.load = readActiveToday,
    this.onAddForgotten = QuickAddSheet.show,
    this.now = DateTime.now,
  });

  /// The active budget's figures and expenses today; null when none is
  /// active or it isn't running today. A read that fails throws, so the
  /// screen says it couldn't load (with Try again) rather than that no
  /// budget is running.
  static Future<EveningReview?> readActiveToday() async {
    try {
      final id = await getIt<ManageBudgetUseCase>().activeBudgetId();
      if (id == null) return null;
      final result = await getIt<GetSafeToSpendUseCase>()(budgetId: id);
      switch (result) {
        case BudgetSuccess(:final data) when data.isRunning:
          final day = data.today;
          final recent = await getIt<GetRecentExpensesUseCase>()(
            budgetId: id,
            referenceDate: day,
            limit: 50,
          );
          return (
            data,
            [
              for (final e in recent)
                if (DateUtils.isSameDay(e.date, day)) e,
            ],
          );
        case BudgetSuccess():
          return null;
        case BudgetError(:final failure)
            when failure.type == BudgetErrorType.notFound ||
                failure.type == BudgetErrorType.invalidDate:
          return null;
        case BudgetError(:final failure):
          throw StateError(failure.message);
      }
    } catch (e) {
      debugPrint('[error] Reading today for the evening review: $e');
      rethrow;
    }
  }

  @override
  State<EveningReviewScreen> createState() => _EveningReviewScreenState();
}

class _EveningReviewScreenState extends State<EveningReviewScreen> {
  late Future<EveningReview?> _review = widget.load();

  /// Set while a change elsewhere (an expense edited or deleted from here,
  /// Undo, a budget or bill change, a new day) is read again: the review
  /// keeps showing what it has and swaps in the new figures in place,
  /// never the loading skeleton.
  bool _inPlace = false;

  final List<StreamSubscription<void>> _changes = [];
  late final RefreshCoalescer _reload = RefreshCoalescer(_readAgain);

  @override
  void initState() {
    super.initState();
    for (final bus in [
      RefreshBuses.expenses,
      RefreshBuses.budgets,
      RefreshBuses.bills,
      RefreshBuses.day,
    ]) {
      _changes.add(bus.changes.listen((_) => _reload()));
    }
  }

  @override
  void dispose() {
    for (final c in _changes) {
      c.cancel();
    }
    super.dispose();
  }

  void _readAgain() {
    if (!mounted) return;
    setState(() {
      _inPlace = true;
      _review = widget.load();
    });
  }

  void _done() => context.canPop() ? context.pop() : context.go('/app/home');

  Future<void> _addForgotten() async {
    await widget.onAddForgotten(context);
    if (!mounted) return;
    _readAgain();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<EveningReview?>(
      future: _review,
      builder: (context, snapshot) {
        final review = snapshot.data;
        final loading =
            snapshot.connectionState != ConnectionState.done &&
            !(_inPlace && snapshot.hasData);
        final Widget child;
        if (loading) {
          child = const FormSkeleton(key: ValueKey('loading'), rows: 3);
        } else if (snapshot.hasError) {
          child = ErrorState(
            key: const ValueKey('error'),
            title: context.l10n.reviewLoadFailedTitle,
            message: context.l10n.reviewLoadFailedMessage,
            onRetry: () => setState(() {
              _inPlace = false;
              _review = widget.load();
            }),
          );
        } else if (review == null) {
          child = EmptyState(
            key: const ValueKey('none'),
            icon: Icons.nights_stay_outlined,
            title: context.l10n.reviewNoneTitle,
            message: context.l10n.reviewNoneMessage,
            actionLabel: context.l10n.commonDone,
            onAction: _done,
          );
        } else {
          child = _Review(
            key: const ValueKey('review'),
            review: review,
            onAddForgotten: _addForgotten,
            onDone: _done,
            now: widget.now,
          );
        }
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.close_rounded),
              tooltip: context.l10n.commonClose,
              onPressed: _done,
            ),
            title: review == null
                ? null
                : Text(
                    context.l10n.reviewTitle,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
          body: AppStateSwitcher(child: child),
        );
      },
    );
  }
}

/// Today's amount as a bar of the day's
/// expenses and what is left, tomorrow's at the same scale with the change
/// outlined, a prompt for anything forgotten, then the day's expenses.
class _Review extends StatelessWidget {
  final EveningReview review;
  final VoidCallback onAddForgotten;
  final VoidCallback onDone;
  final DateTime Function() now;

  const _Review({
    super.key,
    required this.review,
    required this.onAddForgotten,
    required this.onDone,
    required this.now,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final (e, expenses) = review;
    final c = e.currency;
    final over = e.overToday > 0;
    final tomorrow = e.tomorrowIfNoMoreSpending;
    // Between the two figures as shown (both floored), so they add up.
    double shown(double v) =>
        CurrencyFormatter.floorForDisplay(v, code: c).amount;
    final change = tomorrow == null
        ? 0.0
        : shown(tomorrow) - shown(e.dailySafeToSpend);
    final todayText = SafeToSpendCopy.safeAmount(e.dailySafeToSpend, c);
    final nextDays = e.remainingDays - 1;
    final mutedBody = TextStyle(fontSize: 15, height: 1.45, color: muted);
    final l10n = context.l10n;

    // Today's expenses as pieces, oldest first; bill payments aren't
    // today's spending. When they don't add up to what today counts, one
    // piece says the total instead.
    final pieces = [
      for (final x in expenses.reversed)
        if (x.billId == null) x.amount,
    ];
    final sum = pieces.fold<double>(0, (a, b) => a + b);
    final spentPieces = (sum - e.todayDiscretionary).abs() < 0.01
        ? pieces
        : [if (e.todayDiscretionary > 0) e.todayDiscretionary];

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 20,
            height: 1.25,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
      ),
    );

    final String? description = over
        ? nextDays <= 0
              ? null
              : l10n.reviewOverShared(
                  nextDays,
                  SafeToSpendCopy.amount(e.overToday, c),
                )
        : change > 0.005 && nextDays > 0
        ? l10n.reviewLeftShared(
            nextDays,
            SafeToSpendCopy.safeAmount(e.remainingToday, c),
          )
        : null;
    // "Today ₹868.18": the word bold, the figure muted, in the language's
    // order.
    final todayWords = l10n.reviewToday('\uFFFC').split('\uFFFC');

    return AppPageBody(
      builder: (context, padding) => ListView(
        padding: padding,
        children: [
          Text(
            l10n.reviewDateTime(
              AppDates.longWeekday(e.today),
              AppDates.clock(now()),
            ),
            style: mutedBody,
          ),
          const SizedBox(height: 20),
          FadeSwap(
            swapKey: todayText,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: todayWords.first,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: todayText,
                    style: TextStyle(color: muted),
                  ),
                  if (todayWords.last.isNotEmpty)
                    TextSpan(
                      text: todayWords.last,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                ],
              ),
              style: const TextStyle(fontSize: 15, height: 1.45),
              semanticsLabel: CurrencyFormatter.forSpeech(
                l10n.reviewToday(todayText),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _TwoBars(
            today: e.dailySafeToSpend,
            spentPieces: spentPieces,
            left: e.remainingToday,
            over: e.overToday,
            tomorrow: tomorrow,
            currency: c,
          ),
          if (tomorrow != null) ...[
            const SizedBox(height: 10),
            FadeSwap(
              swapKey: (tomorrow, change),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 12,
                runSpacing: 6,
                children: [
                  Text(
                    l10n.reviewAbout(SafeToSpendCopy.safeAmount(tomorrow, c)),
                    semanticsLabel: CurrencyFormatter.forSpeech(
                      l10n.reviewAbout(SafeToSpendCopy.safeAmount(tomorrow, c)),
                    ),
                    style: context.appTypography.bracketFigure.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  if (change.abs() >= 0.005)
                    MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${change > 0 ? '+' : '−'}'
                            '${AppMoney.format(change.abs(), currency: c)}',
                            semanticsLabel: CurrencyFormatter.forSpeech(
                              '${change > 0 ? '+' : '−'}'
                              '${AppMoney.format(change.abs(), currency: c)}',
                            ),
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.45,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (change > 0)
                            Text(
                              l10n.reviewOutlinedEnd,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.35,
                                color: muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (description != null) ...[
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 34 * 15),
                child: FadeSwap(
                  swapKey: description,
                  child: Text(
                    description,
                    semanticsLabel: CurrencyFormatter.forSpeech(description),
                    style: mutedBody,
                  ),
                ),
              ),
            ],
          ],
          heading(l10n.reviewForgotTitle),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LineOutlineButton(
              label: l10n.reviewAddFromToday,
              icon: Icons.add_rounded,
              onPressed: onAddForgotten,
            ),
          ),
          heading(l10n.homeSpentTodayTitle),
          // A row deleted or edited elsewhere folds out (or in) here; the
          // list's height follows over 200 ms (at once with reduced motion).
          AnimatedSize(
            duration: AppMotion.respectReducedMotion(
              context,
              AppMotion.standard,
            ),
            curve: AppMotion.lineOut,
            alignment: AlignmentDirectional.topStart,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (expenses.isEmpty)
                  Text(l10n.reviewNothingSpent, style: mutedBody)
                else
                  for (final (i, x) in expenses.indexed)
                    _SpentRow(
                      key: ValueKey('review_${x.id}'),
                      expense: x,
                      currency: c,
                      first: i == 0,
                      onTap: () => context.pushUnique('/app/expenses/${x.id}'),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          // One ending: the review records nothing, so it just closes. It
          // says what happens to the day: the app closes it at midnight and
          // the next first look shows how it ended (the spec).
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: LineOutlineButton(
              key: const Key('reviewDone'),
              label: l10n.commonDone,
              icon: Icons.check_rounded,
              onPressed: onDone,
            ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 34 * 13),
            child: Text(
              DayCloseCopy.reviewDone,
              key: const Key('reviewDoneNote'),
              style: TextStyle(fontSize: 13, height: 1.35, color: muted),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}

/// Today's bar and tomorrow's, on one scale (at most 300 dp for the larger
/// of the two). Today: a `spent` piece per expense with 2 dp notches, the
/// `brand` rest, the 5 dp `fg` stop, and a bracket with "₹X left" under the
/// rest; over, an `over` piece past the stop and "₹X over". Tomorrow: one
/// `brand` stroke whose change from today is outlined 2 dp in `fg`.
class _TwoBars extends StatelessWidget {
  final double today;
  final List<double> spentPieces;
  final double left;
  final double over;
  final double? tomorrow;
  final String currency;

  const _TwoBars({
    required this.today,
    required this.spentPieces,
    required this.left,
    required this.over,
    required this.tomorrow,
    required this.currency,
  });

  static const double _height = 14;
  static const double _stop = 5;
  static const double _gap = 2;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final line = context.line;
    final type = context.appTypography;
    final c = currency;
    final t = tomorrow;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Room for the pieces: the stop, its gaps and an over piece's gap.
        final room = constraints.maxWidth - _stop - 3 * _gap - 4;
        final largest = math.max(today + over, t ?? 0);
        final k = largest <= 0 ? 0.0 : math.min(300, room) / largest;

        Widget piece(double w, Color color, {bool outlined = false}) =>
            Container(
              width: math.max(0, w),
              height: _height,
              margin: const EdgeInsetsDirectional.only(end: _gap),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
                border: outlined ? Border.all(color: ink, width: 2) : null,
              ),
            );
        final stop = Container(
          width: _stop,
          height: _height + 6,
          margin: const EdgeInsetsDirectional.only(end: _gap),
          decoration: BoxDecoration(
            color: ink,
            borderRadius: BorderRadius.circular(3),
          ),
        );

        // Today: the spent pieces fill what was spent of today's amount
        // (all of it when over), each at least the track's smallest piece.
        final spentWidth = math.min(today, today - left) * k;
        final spentSum = spentPieces.fold<double>(0, (a, b) => a + b);
        var widths = [
          for (final p in spentPieces)
            math.max(
              BudgetTrack.minPiece,
              spentSum <= 0 ? 0.0 : p / spentSum * spentWidth,
            ),
        ];
        final drawn = widths.fold<double>(0, (a, b) => a + b);
        if (drawn > spentWidth && drawn > 0 && spentWidth > 0) {
          widths = [for (final w in widths) w * spentWidth / drawn];
        }
        final leftWidth = over > 0 ? 0.0 : left * k;
        final spentDrawn = widths.fold<double>(0, (a, b) => a + b);

        final l10n = context.l10n;
        final todayLabel = over > 0
            ? l10n.reviewBarOver(
                SafeToSpendCopy.amount(today + over, c),
                SafeToSpendCopy.amount(over, c),
                SafeToSpendCopy.safeAmount(today, c),
              )
            : l10n.reviewBarLeft(
                SafeToSpendCopy.amount(today - left, c),
                SafeToSpendCopy.safeAmount(left, c),
                SafeToSpendCopy.safeAmount(today, c),
              );
        final words = over > 0
            ? SafeToSpendCopy.amount(over, c)
            : SafeToSpendCopy.safeAmount(left, c);
        // "₹568.18 left": the figure set larger, the word after it, in the
        // language's order.
        final around =
            (over > 0
                    ? l10n.reviewFigureOver('\uFFFC')
                    : l10n.reviewFigureLeft('\uFFFC'))
                .split('\uFFFC');

        final todayBar = Semantics(
          image: true,
          label: CurrencyFormatter.forSpeech(todayLabel),
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: _height + 6,
                  child: Row(
                    children: [
                      for (final w in widths) piece(w - _gap, line.spent),
                      if (leftWidth > 0) piece(leftWidth - _gap, line.brand),
                      stop,
                      if (over > 0)
                        piece(
                          math.max(BudgetTrack.minPiece, over * k),
                          line.over,
                        ),
                    ],
                  ),
                ),
                if (leftWidth > 8)
                  Container(
                    margin: EdgeInsetsDirectional.only(
                      start: spentDrawn + 2,
                      top: 6,
                    ),
                    width: leftWidth - 4,
                    height: 12,
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(color: ink, width: 2.5),
                        right: BorderSide(color: ink, width: 2.5),
                        bottom: BorderSide(color: ink, width: 2.5),
                      ),
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(6),
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsetsDirectional.only(
                    top: 4,
                    start: over > 0
                        ? 0
                        : math.min(spentDrawn, constraints.maxWidth / 2),
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (around.first.isNotEmpty)
                          TextSpan(text: around.first),
                        TextSpan(
                          text: words,
                          style:
                              (over > 0 ? type.figureMini : type.bracketFigure)
                                  .copyWith(color: over > 0 ? line.over : ink),
                        ),
                        TextSpan(text: around.last),
                      ],
                    ),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

        if (t == null) return todayBar;
        final up = t > today;
        final tomorrowLabel = up
            ? l10n.reviewTomorrowMore(
                SafeToSpendCopy.safeAmount(t, c),
                SafeToSpendCopy.amount(t - today, c),
              )
            : l10n.reviewTomorrowLess(
                SafeToSpendCopy.safeAmount(t, c),
                SafeToSpendCopy.amount(today - t, c),
              );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            todayBar,
            const SizedBox(height: 26),
            Text(
              l10n.reviewTomorrowTitle,
              style: const TextStyle(
                fontSize: 15,
                height: 1.45,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Semantics(
              image: true,
              label: CurrencyFormatter.forSpeech(tomorrowLabel),
              child: ExcludeSemantics(
                child: SizedBox(
                  height: _height + 6,
                  child: Row(
                    children: [
                      piece((up ? today : t) * k - _gap, line.brand),
                      if (up)
                        piece(
                          math.max(BudgetTrack.minPiece, (t - today) * k) -
                              _gap,
                          line.brand,
                          outlined: true,
                        ),
                      stop,
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One of today's expenses: a spent dot, what it was, its category and
/// time, and the amount. Opens the expense.
class _SpentRow extends StatelessWidget {
  final RecentExpenseEntity expense;
  final String currency;
  final bool first;
  final VoidCallback onTap;

  const _SpentRow({
    super.key,
    required this.expense,
    required this.currency,
    required this.first,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final line = context.line;
    final note = expense.note?.trim();
    final hasNote = note != null && note.isNotEmpty;
    final time = AppDates.time(context, expense.createdAt);
    final amount = AppMoney.format(expense.amount, currency: currency);
    final title = hasNote ? note : expense.categoryName;
    final sep = context.l10n.commonListSeparator;
    final sub = hasNote ? '${expense.categoryName}$sep$time' : time;
    return Semantics(
      container: true,
      button: true,
      onTap: onTap,
      label: CurrencyFormatter.forSpeech('$title$sep$sub$sep$amount'),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        highlightColor: line.raised,
        splashFactory: NoSplash.splashFactory,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: first ? null : Border(top: BorderSide(color: line.hair)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  const MoneyShape(kind: MoneyShapeKind.spent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                        Text(
                          sub,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.35,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    amount,
                    style: AppTypography.figureAt(
                      context.appTypography.moneyBody,
                      size: 15,
                      weight: FontWeight.w700,
                    ).copyWith(color: ink),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
