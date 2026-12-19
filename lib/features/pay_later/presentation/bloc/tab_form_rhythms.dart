import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../domain/entities/settle_rhythm.dart';
import '../../domain/entities/tab_ledger.dart';
import '../../domain/services/settle_schedule.dart';
import '../../../../l10n/l10n.dart';

/// The settle-up choices on the tab form (spec: "Settle up", the common
/// rhythms with their dates) and the dates and words each one gives.
///
/// Every date is the settle-up something bought on `today` lands on:
/// [SettleSchedule.nextSettleUp] asked from the day after. A new tab is
/// anchored today, so today is its first period's first day, and asking
/// from today would return today itself.
abstract final class TabFormRhythms {
  /// "No settle-up day, never overdue", under When asked.
  static String get whenAskedSub => _t.payLaterWhenAskedSub;

  /// The sub under Something else on a new tab.
  static String get moreSubNew => _t.payLaterMoreSubNew;

  /// The sub under Something else when editing.
  static String get moreSubEdit => _t.payLaterMoreSubEdit;

  static String get moreTitle => _t.payLaterMoreTitle;

  /// Under the section title.
  static String get sectionSub => _t.payLaterSectionSub;

  /// The settle-up a purchase made on [today] is due on, or null when
  /// [rhythm] gives none (when asked, or a picked date that has passed).
  static DateTime? dueFor(SettleRhythm rhythm, DateTime today) =>
      SettleSchedule.nextSettleUp(rhythm, today.dateOnly.addDays(1));

  /// The settle-up after [due] with [rhythm]: the second date the sheet
  /// states. Null for a picked date (nothing repeats).
  static DateTime? after(SettleRhythm rhythm, DateTime due) =>
      rhythm is ManualDate
      ? null
      : SettleSchedule.nextSettleUp(rhythm, due.addDays(1));

  /// The first day the every-N-days choices count from. A new tab starts
  /// today; an edited tab keeps its own periods going: an every-N-days tab
  /// its anchor, a monthly tab its current period's first day, a
  /// pick-a-date tab its previous settle-up date.
  static DateTime anchorFor(SettleRhythm? original, DateTime today) {
    final day = today.dateOnly;
    return switch (original) {
      EveryDays(:final anchor) => anchor.dateOnly,
      final MonthlyDay monthly =>
        SettleSchedule.periodFor(monthly, day)?.start ?? day,
      ManualDate(:final anchor) => anchor?.dateOnly ?? day,
      _ => day,
    };
  }

  /// The day the "Every month on the …" choice uses: a monthly tab's own
  /// day; otherwise the day of the settle-up the tab gives now (so the
  /// switch keeps that date), else today's day.
  static int monthDayFor(SettleRhythm? original, DateTime today) {
    if (original is MonthlyDay) return original.day;
    final due = original == null ? null : dueFor(original, today);
    return due?.day ?? today.day;
  }

  /// When asked, every week, every 15 days and every month on
  /// [monthDay]: the rhythms most tabs use.
  static List<SettleRhythm> presets({
    required DateTime anchor,
    required int monthDay,
  }) => [
    const OnDemand(),
    EveryDays(days: 7, anchor: anchor),
    EveryDays(days: 15, anchor: anchor),
    MonthlyDay(day: monthDay),
  ];

  /// "When asked", "Every week", "Every 15 days", "Every month on the
  /// 9th", "On a date you pick".
  static String label(SettleRhythm rhythm) => switch (rhythm) {
    OnDemand() => _t.payLaterRhythmWhenAsked,
    EveryDays(days: 1) => _t.payLaterRhythmEveryDay,
    EveryDays(days: 7) => _t.payLaterRhythmEveryWeek,
    EveryDays(:final days) => _t.payLaterRhythmEveryDays(days),
    MonthlyDay(:final day) => _t.payLaterRhythmMonthlyOn(ordinal(day)),
    ManualDate() => _t.payLaterRhythmManual,
  };

  /// The sheet's button: "Use every 10 days", "Use every month on the
  /// 15th", "Use this date".
  static String useLabel(SettleRhythm rhythm) => rhythm is ManualDate
      ? _t.payLaterUseThisDate
      : _t.payLaterUseRhythm(_lowerFirst(label(rhythm)));

  /// "1st", "2nd", "3rd", "4th", "11th", "21st"; the number alone in
  /// Arabic and Hindi, whose sentences carry the "day" word.
  static String ordinal(int n) {
    if (_t.localeName != 'en') return '$n';
    final teen = n % 100;
    if (teen >= 11 && teen <= 13) return '${n}th';
    return switch (n % 10) {
      1 => '${n}st',
      2 => '${n}nd',
      3 => '${n}rd',
      _ => '${n}th',
    };
  }

  /// "Purchases from 30 Nov to 6 Dec would be overdue since Mon 7 Dec.":
  /// what switching an edited tab to [rhythm] would make overdue, from
  /// what its purchases still owe. Null when nothing would be.
  static String? overdueWarning(
    SettleRhythm rhythm,
    List<PurchaseLine> purchases,
    DateTime today,
  ) {
    final day = today.dateOnly;
    DateTime? from;
    DateTime? to;
    DateTime? since;
    var openStart = false;
    for (final line in purchases) {
      if (line.owes <= 0) continue;
      final period = SettleSchedule.periodFor(rhythm, line.expense.date);
      final settleUp = period?.settleUp;
      if (period == null || settleUp == null || !settleUp.isBefore(day)) {
        continue;
      }
      final start = period.start;
      if (start == null) {
        openStart = true;
      } else if (from == null || start.isBefore(from)) {
        from = start;
      }
      final end = period.end ?? settleUp.addDays(-1);
      if (to == null || end.isAfter(to)) to = end;
      if (since == null || settleUp.isBefore(since)) since = settleUp;
    }
    if (to == null || since == null) return null;
    final sinceText = AppDates.weekday(since, now: day);
    final toText = AppDates.day(to, now: day);
    if (openStart || from == null) {
      return _t.payLaterOverdueUpTo(toText, sinceText);
    }
    final fromText = AppDates.day(from, now: day);
    return from == to
        ? _t.payLaterOverdueOn(toText, sinceText)
        : _t.payLaterOverdueFromTo(fromText, toText, sinceText);
  }

  /// The reminder the Remind me row names for [rhythm]: the first
  /// settle-up from [dueFor] whose reminder day ([offset] days before) is
  /// not already past. Null when the rhythm has no settle-up day.
  static ({DateTime fireDay, DateTime settleUp})? reminder(
    SettleRhythm rhythm,
    DateTime today,
    int offset,
  ) {
    final day = today.dateOnly;
    final days = offset < 0 ? 0 : offset;
    var settleUp = dueFor(rhythm, day);
    // A settle-up a year out is as far as any rhythm needs to look.
    for (var i = 0; settleUp != null && i < 400; i++) {
      final fire = settleUp.addDays(-days);
      if (!fire.isBefore(day)) return (fireDay: fire, settleUp: settleUp);
      settleUp = rhythm is ManualDate
          ? null
          : SettleSchedule.nextSettleUp(rhythm, settleUp.addDays(1));
    }
    return null;
  }

  /// "on the day", "the day before", "3 days before", "a week before".
  static String offsetWords(int offset) => switch (offset) {
    <= 0 => _t.payLaterOffsetOnTheDay,
    1 => _t.payLaterOffsetDayBefore,
    7 => _t.payLaterOffsetWeekBefore,
    _ => _t.payLaterOffsetDaysBefore(offset),
  };

  /// The reminder offsets the fold offers, as the form always has: on the
  /// day to a week before.
  static const List<int> offsets = [0, 1, 2, 3, 4, 5, 6, 7];

  /// "On the day", "1 day before", "1 week before".
  static String offsetLabel(int d) => switch (d) {
    0 => _t.payLaterOffsetLabelOnTheDay,
    1 => _t.payLaterOffsetLabelDayBefore,
    7 => _t.payLaterOffsetLabelWeekBefore,
    _ => _t.payLaterOffsetLabelDaysBefore(d),
  };

  static AppLocalizations get _t => L10n.current;

  static String _lowerFirst(String s) =>
      s.isEmpty ? s : '${s[0].toLowerCase()}${s.substring(1)}';
}
