import '../../../dashboard/presentation/line/home_copy.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../budget/domain/entities/safe_to_spend/day_target.dart';
import '../../../../l10n/l10n.dart';
import '../../../plan/presentation/plan_copy.dart';
import '../../domain/entities/report_data.dart';
import '../../domain/entities/report_pdf_content.dart';
import '../../domain/usecases/export_csv_usecase.dart';
import '../../domain/usecases/export_pdf_usecase.dart';
import '../bloc/reports_state.dart';
import 'day_figures.dart';
import 'report_copy.dart';
import 'report_headline.dart';

/// The PDF's content, mirroring the page on screen (R-03): the same
/// sections in the same order and words, in English whatever the app's
/// language: the PDF's fonts (Bricolage and the currency signs) have no
/// Arabic or Devanagari, and the pdf package can't shape Devanagari. An ended budget: its outcome and
/// facts, every day, Where it went. A running one: the money so far, the
/// forecast and the change, every day, Where it went. Other dates: the
/// headline, the days, Where it went.
abstract final class ReportPdf {
  static ReportPdfBuilder builder(ReportsState state, ReportData data) =>
      (money) => content(state, data, money);

  /// The budget a file of this page is about: only when the page follows
  /// one. Other dates belong to no budget, so their files name none.
  static String? budgetName(ReportsState state) =>
      state.followsBudget ? state.budget?.name : null;

  /// The daily average an ended budget's page shows, without the bills it
  /// set aside, and those bills; null on any other page, whose files keep
  /// the report's own average.
  static ReportPageAverage? pageAverage(ReportsState state) {
    if (state.pageKind != ReportPageKind.ended) return null;
    final days = state.budgetDays!;
    final discretionary = days.days.fold<double>(0, (s, d) => s + d.spent);
    return (
      daily: days.days.isEmpty ? 0.0 : discretionary / days.days.length,
      billsSetAside: days.safeToSpend!.periodSpent - discretionary,
    );
  }

  static ReportPdfContent content(
    ReportsState state,
    ReportData data,
    PdfMoney money,
  ) {
    final shown = L10n.current;
    L10n.current = L10n.english;
    try {
      return _content(state, data, money);
    } finally {
      L10n.current = shown;
    }
  }

  static ReportPdfContent _content(
    ReportsState state,
    ReportData data,
    PdfMoney money,
  ) {
    final name = budgetName(state);
    final dates = AppDates.span(
      data.range.start,
      data.range.end,
      withYear: true,
    );
    final subtitle = name == null
        ? dates
        : '${ReportCopy.budgetLine(name)} · $dates';
    final change = ReportChangeFigures.of(data);
    final days = state.budgetDays;
    final blocks = <ReportPdfBlock>[];

    String changeLine(ReportChangeFigures c) {
      final amount = money(c.difference.abs());
      final fell = c.fell;
      final rose = c.rose;
      final copy = ReportCopy.change(
        difference: amount,
        less: c.difference < 0,
        same: amount == money(0),
        previous: c.previous,
        fell: fell == null
            ? null
            : (name: fell.categoryName, amount: money(fell.difference.abs())),
        rose: rose == null
            ? null
            : (name: rose.categoryName, amount: money(rose.difference.abs())),
      );
      return copy.rest.isEmpty ? copy.lead : '${copy.lead} ${copy.rest}';
    }

    switch (state.pageKind) {
      case ReportPageKind.ended:
        final e = days!.safeToSpend!;
        final discretionary = days.days.fold<double>(0, (s, d) => s + d.spent);
        final bills = e.periodSpent - discretionary;
        final figures = _figures(days.days, data, null);
        final overDays = figures.where((d) => d.over).length;
        blocks
          ..add(
            ReportPdfHeading(
              ReportCopy.closed(
                name ?? '',
                money(e.balanceAmount),
                e.balanceReading,
              ),
              lead: true,
            ),
          )
          ..add(
            ReportPdfLine(
              '${ReportCopy.spentOf(money(e.budgetAmount))}: '
              '${money(e.periodSpent)}'
              '${change == null ? '' : ' (${ReportCopy.budgetChange(money(change.difference.abs()), less: change.difference < 0, same: money(change.difference.abs()) == money(0), previous: change.previous)})'}',
            ),
          )
          ..add(
            ReportPdfLine(
              '${ReportCopy.days}: '
              '${ReportCopy.daysSplit(figures.length - overDays, overDays)}',
            ),
          )
          ..add(
            ReportPdfLine(
              '${ReportCopy.dailyAverage}: '
              '${money(days.days.isEmpty ? 0 : discretionary / days.days.length)}'
              '${bills > 0 ? ' (${ReportCopy.averageWithoutBills(money(bills))})' : ''}',
            ),
          )
          ..addAll(_dayTable(figures, money));
      case ReportPageKind.running:
        final e = days!.safeToSpend!;
        final kept = e.reservedAmount ?? 0;
        final savings = e.remainingSavingsTarget ?? 0;
        blocks
          ..add(
            ReportPdfHeading(
              ReportCopy.spentOfSoFar(
                money(e.periodSpent),
                money(e.budgetAmount),
              ),
              lead: true,
            ),
          )
          ..add(
            ReportPdfTable(
              headers: const ['', ''],
              rows: [
                [PlanCopy.spent, money(e.periodSpent)],
                [
                  PlanCopy.billsDue,
                  e.commitmentsAvailable
                      ? money(e.billsSetAside)
                      : PlanCopy.unavailable,
                ],
                if (e.loanEffect != 0)
                  [
                    HomeCopy.lentAndBorrowed,
                    HomeCopy.signed(e.loanEffect, e.currency),
                  ],
                if (e.loansSetAside > 0)
                  [HomeCopy.toPayBack, money(e.loansSetAside)],
                if (kept > 0) [PlanCopy.keptAside, money(kept)],
                if (savings > 0) [PlanCopy.savingsGoal, money(savings)],
                [
                  PlanCopy.freeToSpend,
                  e.shortfall > 0
                      ? '${money(e.shortfall)} short'
                      : money(e.freeToSpend),
                ],
              ],
            ),
          );
        final f = days.forecast;
        final margin = f?.projectedMargin;
        final average = f?.averageDaily;
        if (f != null && f.isReliable && margin != null && average != null) {
          blocks
            ..add(
              ReportPdfLine(
                ReportCopy.about(
                  money(margin.abs()),
                  e.endDate,
                  short: margin < 0,
                ),
                strong: true,
              ),
            )
            ..add(
              ReportPdfLine(
                ReportCopy.forecastNote(money(average)),
                muted: true,
              ),
            );
        }
        if (change != null) blocks.add(ReportPdfLine(changeLine(change)));
        blocks.addAll(_dayTable(_figures(days.days, data, days.today), money));
      case ReportPageKind.dates:
        final range = data.range;
        blocks
          ..add(
            ReportPdfHeading(
              ReportCopy.spentIn(
                money(data.overview.totalSpending),
                range.start,
                range.end,
              ),
              lead: true,
            ),
          )
          ..add(
            ReportPdfLine(
              ReportCopy.average(
                money(data.overview.averageDailySpending),
                days: range.dayCount,
              ),
            ),
          )
          ..add(
            ReportPdfLine(
              ReportCopy.expensesIn(data.overview.totalTransactions, null),
            ),
          );
        if (change != null) blocks.add(ReportPdfLine(changeLine(change)));
        // As on screen: the budget's days only when the stretch starts
        // inside the running budget.
        final inRange =
            days?.daysFor(range.start, range.end) ?? const <DayTarget>[];
        if (inRange.isNotEmpty) {
          blocks.addAll(_dayTable(_figures(inRange, data, days!.today), money));
        } else {
          blocks
            ..add(ReportPdfHeading(ReportCopy.dayByDay))
            ..add(
              ReportPdfTable(
                headers: [ReportCopy.tableDay, 'Spent'],
                rows: [
                  for (final p in data.dailySpending.reversed)
                    if (p.amount > 0)
                      [AppDates.dayMonth(p.date), money(p.amount)],
                ],
              ),
            );
        }
    }

    // Where it went (spec §3.4 item 8), as the ranking lists it.
    blocks
      ..add(ReportPdfHeading(ReportCopy.whereItWent))
      ..add(
        ReportPdfTable(
          headers: [
            'Category',
            'Spent',
            'Share',
            if (change != null) 'Against ${change.previous}',
          ],
          rows: [
            for (final c in data.categoryAnalytics)
              [
                c.categoryName,
                money(c.totalAmount),
                '${c.percentageOfTotal.round()}%',
                if (change != null)
                  _rankChange(change.byCategory[c.categoryId], money),
              ],
          ],
        ),
      );
    return ReportPdfContent(subtitle: subtitle, blocks: blocks);
  }

  static List<DayFigures> _figures(
    List<DayTarget> days,
    ReportData data,
    DateTime? today,
  ) => [
    for (final d in days)
      DayFigures.of(
        d,
        currency: data.currency ?? '',
        isToday: today != null && calendarDaysBetween(d.date, today) == 0,
      ),
  ];

  /// "Day by day" as the screen's table: newest first, every day.
  static List<ReportPdfBlock> _dayTable(
    List<DayFigures> days,
    PdfMoney money,
  ) => [
    ReportPdfHeading(ReportCopy.dayByDay),
    ReportPdfTable(
      headers: [
        ReportCopy.tableDay,
        ReportCopy.tableSpentOf,
        ReportCopy.tableResult,
      ],
      rows: [
        for (final d in days.reversed)
          [
            '${ReportCopy.rowDay(d.date)} ${AppDates.dayMonth(d.date).split(' ').last}',
            ReportCopy.amountOf(money(d.spent), money(d.shownTarget)),
            ReportCopy.result(
              money(d.difference.abs()),
              over: d.over,
              today: d.isToday,
            ),
          ],
      ],
    ),
  ];

  static String _rankChange(double? difference, PdfMoney money) {
    if (difference == null) return '';
    final amount = money(difference.abs());
    if (amount == money(0)) return 'The same';
    return '$amount ${difference < 0 ? 'less' : 'more'}';
  }
}
