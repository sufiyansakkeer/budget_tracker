import '../../../../core/currency/currency_formatter.dart';
import '../../../budget/domain/entities/safe_to_spend/commitment_occurrence.dart';
import '../../../budget/domain/entities/safe_to_spend/currency_excluded_summary.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_forecast.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_reason.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_status.dart';
import '../../../budget/domain/entities/safe_to_spend/unlinked_commitment_summary.dart';
import '../../../../core/dates/date_range_format.dart';

/// Every user-facing string about Today's Safe Spending, built from the
/// engine's [SafeToSpendEntity]. Pure presentation: it formats figures the
/// engine computed and never derives new ones.
///
/// Amounts the user is told they can spend (today's amount, left today,
/// free to spend) are floored to the digits shown ([safeAmount]); every
/// other figure is shown to the currency's minor unit when it has a fraction
/// ([amount]), so OMR 7.600 never reads "8".
abstract final class SafeToSpendCopy {
  // ── Formatting ───────────────────────────────────────────────────────────

  /// "31 Oct" ("31 Oct 2025" outside the current year).
  static String date(DateTime d) => AppDates.day(d);

  /// "31 October", for screen readers.
  static String spokenDate(DateTime d) => AppDates.spokenDay(d);

  /// An exact figure: the currency's decimals when it has a fraction at that
  /// precision, otherwise none. Negative values get a leading "−".
  static String amount(double value, String currency) {
    final digits = CurrencyFormatter.decimalDigitsFor(currency);
    final factor = _pow10(digits);
    final units = (value.abs() * factor).round();
    final text = CurrencyFormatter.format(
      units / factor,
      code: currency,
      decimalDigits: units % factor == 0 ? 0 : digits,
    );
    return units != 0 && value < 0 ? '−$text' : text;
  }

  /// A "safe" figure, floored to the digits shown (never more than is safe).
  static String safeAmount(double value, String currency) =>
      CurrencyFormatter.formatFloored(value, code: currency);

  static int _pow10(int digits) {
    var f = 1;
    for (var i = 0; i < digits; i++) {
      f *= 10;
    }
    return f;
  }

  static String _count(int n, String singular, [String? plural]) =>
      '$n ${n == 1 ? singular : (plural ?? '${singular}s')}';

  // ── Status ───────────────────────────────────────────────────────────────

  static String statusLabel(SafeToSpendStatus status) => switch (status) {
    SafeToSpendStatus.onTrack => 'On track',
    SafeToSpendStatus.spendingCarefully => 'Spend carefully',
    SafeToSpendStatus.overDailyAllowance => "Over today's amount",
    SafeToSpendStatus.budgetAtRisk => 'At risk',
    SafeToSpendStatus.overcommitted => 'Overcommitted',
    SafeToSpendStatus.overBudget => 'Over budget',
    SafeToSpendStatus.notStarted => 'Not started',
    SafeToSpendStatus.periodEnded => 'Ended',
  };

  // ── Reasons ──────────────────────────────────────────────────────────────

  /// The copy for one reason, or null for reasons shown elsewhere rather
  /// than as a sentence (bill payments caption, bills due row, forecast).
  static String? reason(SafeToSpendReason reason, SafeToSpendEntity e) {
    final cur = e.currency;
    return switch (reason) {
      BillsUnavailableReason() =>
        "Bills couldn't be loaded, so they aren't included. Today's amount "
            'may be too high.',
      OverBudgetByReason(:final amount) =>
        "You've spent ${SafeToSpendCopy.amount(amount, cur)} more than this "
            "budget's amount.",
      OvercommittedByReason(:final amount) =>
        'Bills and money set aside are ${SafeToSpendCopy.amount(amount, cur)} '
            "more than what's left in this budget.",
      OverTodayReason(:final amount) =>
        "You've spent ${SafeToSpendCopy.amount(amount, cur)} more than "
            "today's safe amount. Tomorrow's amount will be lower.",
      AtRiskReason(:final averageDaily, :final deficit) => atRisk(
        averageDaily: averageDaily,
        deficit: deficit,
        e: e,
      ),
      BillsNotLinkedReason(:final count, :final total) => notLinked(
        UnlinkedCommitmentSummary(count: count, total: total),
        cur,
      ),
      BillsCurrencyExcludedReason(:final count, :final totalsByCurrency) =>
        currencyExcluded(
          CurrencyExcludedSummary(
            count: count,
            totalsByCurrency: totalsByCurrency,
          ),
          cur,
        ),
      NothingFreeToSpendReason() =>
        e.totalDeductions > 0
            ? 'Nothing is free to spend after bills and money set aside.'
            : 'Nothing is left to spend in this budget.',
      AllowanceReducedReason(:final amount) =>
        "Today's amount is ${SafeToSpendCopy.amount(amount, cur)} lower "
            'because of bills and money set aside.',
      BillPaymentsTodayReason() => null,
      BillsDueReason() => null,
      ForecastInsufficientReason() => null,
    };
  }

  /// The at-risk sentence. It names the same quantity as the forecast's
  /// "Projected left / short" row: when the budget itself is projected to
  /// end short, by that amount; when it would only eat into what is kept
  /// aside or the savings goal (the projected end balance stays ≥ 0), it
  /// says so instead of calling the budget short.
  static String atRisk({
    required double averageDaily,
    required double deficit,
    required SafeToSpendEntity e,
  }) {
    final cur = e.currency;
    // The forecast's average: completed days, bill payments left out.
    final pace =
        'At your average so far (${amount(averageDaily, cur)} a day, not '
        'counting bill payments or today)';
    final endBalance = e.forecast?.projectedEndBalance;
    if (endBalance == null || endBalance < 0) {
      final short = endBalance == null ? deficit : -endBalance;
      return '$pace, this budget would end about ${amount(short, cur)} short.';
    }
    final kept = (e.reservedAmount ?? 0) > 0;
    final savings = (e.remainingSavingsTarget ?? 0) > 0;
    final what = kept && savings
        ? 'the money kept aside and your savings goal'
        : savings
        ? 'your savings goal'
        : 'the money kept aside';
    return "$pace, you'd use about ${amount(deficit, cur)} of $what.";
  }

  /// The hero's one explanation line: the most important reason (engine
  /// order) that is explained in words. Bills not linked, in another
  /// currency, or unavailable get their own notice card right below the
  /// breakdown, with an action, so the hero does not repeat them. Going
  /// over today's amount is skipped when [overSpread] already says what it
  /// costs each later day.
  static String? heroExplanation(SafeToSpendEntity e) {
    final spreadShown = overSpread(e) != null;
    for (final r in e.reasons) {
      if (r is BillsUnavailableReason ||
          r is BillsNotLinkedReason ||
          r is BillsCurrencyExcludedReason ||
          (r is OverTodayReason && spreadShown)) {
        continue;
      }
      final text = reason(r, e);
      if (text != null) return text;
    }
    // Free money remains, but less than one minor unit a day of it.
    final daily = CurrencyFormatter.floorForDisplay(
      e.dailySafeToSpend,
      code: e.currency,
    );
    if (e.isRunning && daily.amount == 0 && e.rawSpendable > 0) {
      final digits = CurrencyFormatter.decimalDigitsFor(e.currency);
      final unit = CurrencyFormatter.format(
        1 / _pow10(digits),
        code: e.currency,
        decimalDigits: digits,
      );
      return e.totalDeductions > 0
          ? 'Less than $unit a day is left after bills and money set aside.'
          : 'Less than $unit a day is left in this budget.';
    }
    return null;
  }

  /// The one sentence under the ring (blueprint): at risk, the forecast in
  /// short ("At this pace the budget ends about ₹93,870 short.", whole
  /// units: a forecast, not a record); otherwise [heroExplanation].
  static String? heroLine(SafeToSpendEntity e) {
    final explanation = heroExplanation(e);
    for (final r in e.reasons) {
      if (r is! AtRiskReason) continue;
      // Only when at risk is the reason the explanation gives.
      if (explanation !=
          atRisk(averageDaily: r.averageDaily, deficit: r.deficit, e: e)) {
        break;
      }
      final endBalance = e.forecast?.projectedEndBalance;
      String whole(double v) => CurrencyFormatter.format(
        v.roundToDouble(),
        code: e.currency,
        decimalDigits: 0,
      );
      if (endBalance == null || endBalance < 0) {
        final short = endBalance == null ? r.deficit : -endBalance;
        return 'At this pace the budget ends about ${whole(short)} short.';
      }
      return "At this pace you'd use about ${whole(r.deficit)} of what's set "
          'aside.';
    }
    return explanation;
  }

  /// Caption under the hero metrics when set-aside bills were paid today.
  static String billPaymentsToday(SafeToSpendEntity e) =>
      'Bill payments today (${amount(e.committedSpentToday, e.currency)}) are '
      "already counted in your bills and don't use today's amount.";

  /// "{n} upcoming bills (₹1,500) aren't linked to a budget, …".
  static String notLinked(UnlinkedCommitmentSummary s, String currency) {
    final one = s.count == 1;
    return '${_count(s.count, 'upcoming bill')} '
        '(${amount(s.total, currency)}) ${one ? "isn't" : "aren't"} linked '
        'to a budget, so nothing is set aside for '
        '${one ? 'it' : 'them'}.';
  }

  /// "1 linked bill in USD isn't included because this budget uses INR."
  static String currencyExcluded(
    CurrencyExcludedSummary s,
    String budgetCurrency,
  ) {
    final codes = s.totalsByCurrency.keys.toList()..sort();
    final one = s.count == 1;
    return '${_count(s.count, 'linked bill')} in ${codes.join(', ')} '
        "${one ? "isn't" : "aren't"} included because this budget uses "
        '$budgetCurrency.';
  }

  // ── Hero ─────────────────────────────────────────────────────────────────

  /// One label for the hero's figures, read as a single unit.
  static String heroSemantics(SafeToSpendEntity e) {
    final buffer = StringBuffer(
      "Today's Safe Spending, ${safeAmount(e.dailySafeToSpend, e.currency)}. "
      '${statusLabel(e.status)}. '
      '${e.budgetName}, until ${spokenDate(e.endDate)}. '
      'Spent today ${amount(e.todayDiscretionary, e.currency)}, ',
    );
    buffer.write(
      e.overToday > 0
          ? 'over by ${amount(e.overToday, e.currency)}.'
          : 'left today ${safeAmount(e.remainingToday, e.currency)}.',
    );
    if (e.committedSpentToday > 0) buffer.write(' ${billPaymentsToday(e)}');
    final explanation = heroExplanation(e);
    if (explanation != null) buffer.write(' $explanation');
    return buffer.toString();
  }

  /// The caption under the hero's top bar: "40% of today's amount used".
  /// Rounded down, so it never reads 100% while something is left today.
  /// Null when today's amount is 0 (there is nothing to use up; the hero
  /// then draws no bar).
  static String? todayUsedCaption(SafeToSpendEntity e) {
    if (e.dailySafeToSpend <= 0) return null;
    final percent = (e.todayDiscretionary / e.dailySafeToSpend * 100)
        .floor()
        .clamp(0, 999);
    return "$percent% of today's amount used";
  }

  /// Today's amount as one division, after what is set aside: "₹20,823 ÷ 24
  /// days left, after bills and savings" (Home's ledger caption).
  static String targetWorking(SafeToSpendEntity e) {
    if (e.spendableAtStartOfToday <= 0) {
      return 'Bills and money set aside take everything left';
    }
    final after = [
      if (e.upcomingCommitments > 0) 'bills',
      if ((e.remainingSavingsTarget ?? 0) > 0) 'savings',
      if ((e.reservedAmount ?? 0) > 0) 'money kept aside',
    ];
    final days = e.remainingDays == 1 ? '1 day' : '${e.remainingDays} days';
    final base =
        '${amount(e.spendableAtStartOfToday, e.currency)} ÷ '
        '$days left';
    if (after.isEmpty) return base;
    final joined = after.length == 1
        ? after.single
        : '${after.sublist(0, after.length - 1).join(', ')} and ${after.last}';
    return '$base, after $joined';
  }

  /// "Day 8 of 31".
  static String dayOfPeriod(SafeToSpendEntity e) =>
      'Day ${e.daysPassed} of ${e.totalDays}';

  /// "24 days left" / "Last day". [withToday] says that today is one of
  /// them, for beside [dayOfPeriod], which counts today too: "Day 8 of 31"
  /// and "24 days left, incl. today" add up to 32 on purpose. A no-break space
  /// keeps "incl. today" on one line.
  static String daysLeft(SafeToSpendEntity e, {bool withToday = false}) =>
      e.remainingDays <= 1
      ? 'Last day'
      : '${e.remainingDays} days left${withToday ? ', incl.\u00A0today' : ''}';

  /// "₹25,103 left of ₹60,000" / "₹1,200 over ₹60,000".
  static String budgetLeftLine(SafeToSpendEntity e) {
    final total = amount(e.budgetAmount, e.currency);
    return e.availableBalance < 0
        ? '${amount(-e.availableBalance, e.currency)} over $total'
        : '${amount(e.availableBalance, e.currency)} left of $total';
  }

  /// "That's about ₹12 less on each of the next 23 days." when today's
  /// amount was exceeded, from the engine's spread; otherwise null.
  static String? overSpread(SafeToSpendEntity e) {
    final perDay = e.overTodayPerRemainingDay;
    if (perDay == null || perDay <= 0) return null;
    final days = e.remainingDays - 1;
    return "That's about ${amount(perDay, e.currency)} less on each of the "
        'next ${_count(days, 'day')}.';
  }

  /// Over today's amount on the last day of the period: there is no later
  /// day to share it (C4 Home, in place of the share line and strip).
  static const String overOnLastDay =
      'It’s the last day of the period, so no later day shares it.';

  /// "Spend nothing more today and tomorrow's amount is about ₹880." from
  /// the engine's preview; null on the last day.
  static String? tomorrowPreview(SafeToSpendEntity e) {
    final tomorrow = e.tomorrowIfNoMoreSpending;
    if (tomorrow == null) return null;
    return "Spend nothing more today and tomorrow's amount is about "
        '${safeAmount(tomorrow, e.currency)}.';
  }

  /// What today's amount leaves out of the budget, for the line under
  /// "Free to spend": "After ₹1,850 in bills and a ₹3,000 savings goal".
  static String deductionsSummary(SafeToSpendEntity e) {
    if (!e.commitmentsAvailable) return "Bills couldn't be loaded";
    final cur = e.currency;
    final parts = <String>[
      if (e.upcomingCommitments > 0)
        '${amount(e.upcomingCommitments, cur)} in bills',
      if ((e.reservedAmount ?? 0) > 0)
        '${amount(e.reservedAmount!, cur)} kept aside',
      if ((e.remainingSavingsTarget ?? 0) > 0)
        'a ${amount(e.remainingSavingsTarget!, cur)} savings goal',
    ];
    if (parts.isEmpty) return 'Nothing is set aside from this budget';
    final joined = parts.length == 1
        ? parts.single
        : '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}';
    return 'After $joined';
  }

  /// The line under "Free to spend": "Until 31 Oct, after ₹1,850 in bills
  /// and a ₹3,000 savings goal".
  static String freeToSpendContext(SafeToSpendEntity e) {
    final deductions = deductionsSummary(e);
    final lowered = deductions.isEmpty
        ? deductions
        : deductions[0].toLowerCase() + deductions.substring(1);
    return 'Until ${date(e.endDate)}, $lowered';
  }

  // ── Not running ──────────────────────────────────────────────────────────

  static String notRunningTitle(SafeToSpendEntity e) =>
      e.status == SafeToSpendStatus.notStarted
      ? 'This budget starts ${date(e.startDate)}'
      : 'This budget ended ${date(e.endDate)}';

  /// "Starts 1 Nov. ₹15,000 in bills will be set aside from this budget." /
  /// "Ended 31 Oct with ₹2,000 left."
  static String notRunningMessage(SafeToSpendEntity e) {
    if (e.status == SafeToSpendStatus.notStarted) {
      final start = 'Starts ${date(e.startDate)}.';
      if (e.upcomingCommitments > 0) {
        return '$start ${amount(e.upcomingCommitments, e.currency)} in bills '
            'will be set aside from this budget.';
      }
      return "$start Today's Safe Spending will appear once the period "
          'begins.';
    }
    final ended = 'Ended ${date(e.endDate)}';
    if (e.availableBalance < 0) {
      return '$ended, ${amount(-e.availableBalance, e.currency)} over.';
    }
    return '$ended with ${amount(e.availableBalance, e.currency)} left.';
  }

  // ── Breakdown ────────────────────────────────────────────────────────────

  /// "Bills due by 31 Oct (2)".
  static String billsDueLabel(SafeToSpendEntity e) =>
      'Bills due by ${date(e.endDate)} (${e.commitments.length})';

  /// "Rent · 28 Oct · ₹12,000".
  static String occurrenceLine(CommitmentOccurrence o, String currency) =>
      '${o.title} · ${date(o.dueDate)} · ${amount(o.amount, currency)}';

  static String occurrenceSemantics(CommitmentOccurrence o, String currency) =>
      '${o.title}, due ${spokenDate(o.dueDate)}, ${amount(o.amount, currency)}'
      '${o.isOverdue ? ', overdue' : ''}';

  /// "Free to spend until 31 Oct".
  static String freeToSpendLabel(SafeToSpendEntity e) =>
      'Free to spend until ${date(e.endDate)}';

  /// The "= Free to spend" value: floored, or "{amt} short".
  static String freeToSpendValue(SafeToSpendEntity e) => e.shortfall > 0
      ? '${amount(e.shortfall, e.currency)} short'
      : safeAmount(e.freeToSpend, e.currency);

  // ── Forecast ─────────────────────────────────────────────────────────────

  /// Shown under the "Forecast" heading. [SafeToSpendForecast.daysNeeded]
  /// counts calendar days still to pass (not days with spending), and the
  /// forecast also needs spending before today, so with no expense yet both
  /// are named: "Ready in 2 more days." / "Ready tomorrow." / "Needs your
  /// first expense and 2 more days." / "Ready after your first expense in
  /// this budget."
  static String forecastInsufficient(SafeToSpendForecast f) {
    final n = f.daysNeeded;
    if (n <= 0) return 'Ready after your first expense in this budget.';
    if (!f.hasAnyExpense) {
      return 'Needs your first expense and ${_count(n, 'more day')}.';
    }
    return n == 1 ? 'Ready tomorrow.' : 'Ready in ${_count(n, 'more day')}.';
  }

  /// "Free money runs out around 24 Oct".
  static String exhaustion(DateTime d) =>
      'Free money runs out around ${date(d)}';
}
