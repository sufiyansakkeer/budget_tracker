import 'package:intl/intl.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/money_math.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../widgets/safe_to_spend_copy.dart';
import 'line_geometry.dart';
import 'line_stop.dart';

/// One of today's expenses as the line names it.
typedef LineExpense = ({String id, String title, double amount});

/// Where a stop's words sit: above the row (a lone not-linked bill or the
/// end), or below it as a dated group (anything set aside or counted).
enum StopPlacement { above, below }

/// One line of a dated group under the row: a shape and a short name.
typedef StopRow = ({LineStopKind kind, String label});

/// One line of the stop list (200 % text, or when labels collide): the
/// date in bold, then what it is.
typedef StopListLine = ({LineStopKind kind, String date, String text});

/// The words for one [StopMark] (spec §2.4, §2.5, §2.10, §3.1).
class StopCopy {
  final StopMark mark;
  final StopPlacement placement;

  /// "15 Dec".
  final String date;

  /// Above the row: "Netflix ₹649" / "21 Dec, not set aside", or "30 Dec" /
  /// "end". Null when [placement] is below.
  final String? aboveTitle;
  final String? aboveSub;

  /// Below the row: one short line per stop ("Electricity", "Ravi’s tab").
  final List<StopRow> rows;

  /// The stop button's full sentence (spec §2.5), in speech form
  /// ([CurrencyFormatter.forSpeech]).
  final String semantics;

  /// The stop sheet's title: "Tue 15 Dec, in 6 days".
  final String sheetTitle;

  final List<StopListLine> listLines;

  const StopCopy({
    required this.mark,
    required this.placement,
    required this.date,
    required this.aboveTitle,
    required this.aboveSub,
    required this.rows,
    required this.semantics,
    required this.sheetTitle,
    required this.listLines,
  });

  int get dayIndex => mark.dayIndex;

  /// The stop's date, for keys: `lineStop_2026-12-15`.
  DateTime get day => mark.stops.first.day;
}

/// Every string on Home's line (spec §2 and §3.1, verbatim): the figure and
/// its line, the bracket words, the row's group label, the listbox, the ×10
/// strip and its sentence, and the words for each stop. Pure presentation:
/// it formats what the engine ([SafeToSpendEntity]) and [LineGeometry]
/// already decided.
class LineCopy {
  /// "₹868.18": today's amount, floored, always with its decimals.
  final String figure;

  /// [figure] as a screen reader says it: "OMR 868.180" for "⃄ 868.180".
  String get figureSpoken => CurrencyFormatter.forSpeech(figure);

  final String today;

  /// "On track"; null when over (the bracket carries "over").
  final String? status;

  /// "Today’s Safe Spending in ₹, fixed until midnight".
  final String fixedLine;

  /// [fixedLine] as a screen reader says it ("… in OMR, fixed until
  /// midnight"); null when it reads as written (see
  /// [CurrencyFormatter.forSpeech]).
  final String? fixedLineSpoken;

  final bool isOver;

  /// "₹568.18" / "₹131.82" (in the morning, the whole "₹868.18").
  final String? bracketFigure;

  /// "left today" / "over today".
  final String bracketWords;

  /// The day close (spec §5 demo 7): "Closed **₹568.18** under", what was
  /// left of today; over, how far over ("Closed **₹131.82** over").
  final String? closedFigure;

  /// "Closed" and "under", around [closedFigure]; a day that went over
  /// closes too (the spec's "closed at midnight"): "Closed ₹131.82 over".
  static const String closedLead = 'Closed';
  static const String closedTail = 'under';
  static const String closedOverTail = 'over';

  /// "Then 21 days" / "1 mark = 1 day".
  final String thenTitle;
  final String? thenSub;

  /// The row's group label (spec §2.7). Like every label here that is
  /// only spoken ([optionLabel], [stripLabel], [StopCopy.semantics]), it
  /// names the currency in speech form ([CurrencyFormatter.forSpeech]).
  final String groupLabel;

  /// The label of Home's row, which the bracket words follow: like
  /// [groupLabel] without what is left or over, so that's said once.
  String get rowLabel => homeLabel ?? groupLabel;
  final String? homeLabel;
  final String listboxLabel;
  final Map<String, String> _options;

  /// The ×10 strip (spec §2.9); null unless the overspend is shared.
  final String? stripLabel;
  final String? stripMagnify;
  final String? stripSentence;

  /// Over on the last day: no later day shares it.
  final String? overNote;

  /// Home's map, over (spec §3.1): "The overspend is shared by the next 36
  /// days, so tomorrow is about ₹861.90." It stands in for the ×10 strip.
  final String? shareSentence;

  /// Shown above the row when bills could not load.
  final String? billsUnavailableTitle;
  final String? billsUnavailableSub;

  /// The stop marks' words, in day order.
  final List<StopCopy> stops;

  const LineCopy._({
    required this.figure,
    required this.today,
    required this.status,
    required this.fixedLine,
    this.fixedLineSpoken,
    required this.isOver,
    required this.bracketFigure,
    required this.bracketWords,
    this.closedFigure,
    required this.thenTitle,
    required this.thenSub,
    required this.groupLabel,
    this.homeLabel,
    required this.listboxLabel,
    required Map<String, String> options,
    required this.stripLabel,
    required this.stripMagnify,
    required this.stripSentence,
    required this.overNote,
    this.shareSentence,
    required this.billsUnavailableTitle,
    required this.billsUnavailableSub,
    required this.stops,
  }) : _options = options;

  /// [expenses] are today's (discretionary) expenses behind the pieces;
  /// [draft] is the expense being added (Add's preview).
  factory LineCopy.of(
    SafeToSpendEntity entity,
    LineGeometry g, {
    required String currencyCode,
    List<LineExpense> expenses = const [],
    double draft = 0,
  }) {
    final code = currencyCode;
    final e = entity;
    final money = MoneyMath.forCurrency(code);
    final byId = {for (final x in expenses) x.id: x};
    final isOver = g.overrun != null;

    // Left and over: the engine's, or (with a draft) worked out the same way.
    var left = e.remainingToday;
    var over = e.overToday;
    if (draft > 0) {
      final spent = money.toAmount(
        money.sumUnits([draft, for (final x in expenses) x.amount]),
      );
      final diff = money.subtract(e.dailySafeToSpend, spent);
      left = diff > 0 ? diff : 0;
      over = diff < 0 ? -diff : 0;
    }

    final safe = safeFull(e.dailySafeToSpend, code);

    // The platform said in words (spec §2.7 barAria).
    final spent = <String>[
      for (final p in g.pieces)
        p.isDraft
            ? 'this expense ${amount(draft, code)}'
            : 'spent ${amount(byId[p.expenseId]?.amount ?? p.width / g.pxPerRupee, code)}',
    ];
    final parts = [...spent, if (left > 0) '${safeFull(left, code)} left'];
    // Home's map: the platform is the whole row, and no days are drawn.
    final head = g.isMap
        ? 'Today’s $safe drawn to scale'
        : 'Today’s $safe drawn to scale as the platform at the start of the '
              'line';
    final bar = StringBuffer('$head: ${parts.join(', ')}');
    if (isOver) {
      bar.write(
        ', then ${amount(over, code)} over, past the end of today’s amount',
      );
    }
    // Home's row: the bracket words right after it say what's left or over,
    // so the row names only what was spent.
    final row = StringBuffer(
      spent.isEmpty ? '$head, nothing spent yet' : '$head: ${spent.join(', ')}',
    );
    if (isOver) row.write(', past the end of today’s amount');
    final tail = StringBuffer();
    final days = g.daysAfterToday;
    final weekly = g.weeklyMarks;
    if (days > 0) {
      tail.write(
        '. Then ${_days(days)} to ${_spoken(e.endDate)}, one mark per '
        '${weekly ? 'week' : 'day'}',
      );
      if (isOver && g.strip != null) {
        tail.write(
          days == 1
              ? '; tomorrow takes all of the overspend'
              : '; the overspend is shared by all $days of them',
        );
      }
    } else {
      tail.write('. Today is the last day of the period');
    }
    bar.write(tail);
    if (g.isMap) {
      if (days == 0) row.write('. Today is the last day of the period');
    } else {
      row.write(tail);
    }

    // The strip (spec §2.9).
    final strip = g.strip;
    final perDay = e.overTodayPerRemainingDay;
    String? stripLabel;
    String? stripSentence;
    String? stripMagnify;
    if (isOver && strip != null && perDay != null) {
      final each = amount(perDay, code);
      stripLabel = CurrencyFormatter.forSpeech(
        '${amount(over, code)} over today cut into ${strip.pieces} '
        '${strip.pieces == 1 ? 'piece' : 'pieces'} of about $each, one for '
        'each day after today, '
        '${strip.compressed ? 'shortened to fit, not to scale' : 'drawn at ${strip.magnify} times the platform’s scale'}',
      );
      stripMagnify = strip.compressed ? null : '×${strip.magnify}';
      final tomorrow = e.tomorrowIfNoMoreSpending;
      final next = tomorrow == null ? null : safeFull(tomorrow, code);
      // With one day left after today, that day takes all of it: "about
      // ₹X less" would repeat the bracket's figure (said once per screen).
      stripSentence = strip.pieces == 1
          ? 'All of it comes off tomorrow’s amount'
                '${next == null ? '' : ', leaving about $next'}.'
          : 'Shared by the next ${strip.pieces} days: about $each less each'
                '${next == null ? '' : ', tomorrow about $next'}.';
    }

    // Home's map says how the overspend is shared in one sentence.
    String? shareSentence;
    if (g.isMap && isOver && days > 0 && perDay != null) {
      final tomorrow = e.tomorrowIfNoMoreSpending;
      final next = tomorrow == null ? null : safeFull(tomorrow, code);
      shareSentence = days == 1
          ? 'All of it comes off tomorrow’s amount'
                '${next == null ? '' : ', leaving about $next'}.'
          : 'The overspend is shared by the next ${_days(days)}'
                '${next == null ? '' : ', so tomorrow is about $next'}.';
    }

    final unavailable = !e.commitmentsAvailable;
    final symbol = CurrencyFormatter.symbolFor(code);
    final spokenSymbol = CurrencyFormatter.forSpeech(symbol).trim();
    return LineCopy._(
      figure: safe,
      today: 'today',
      status: isOver ? null : SafeToSpendCopy.statusLabel(e.status),
      fixedLine: 'Today’s Safe Spending in $symbol, fixed until midnight',
      fixedLineSpoken: spokenSymbol == symbol
          ? null
          : 'Today’s Safe Spending in $spokenSymbol, fixed until midnight',
      isOver: isOver,
      // Morning too reads "₹868.18 left today": the rows under Today
      // already say nothing is spent.
      bracketFigure: isOver ? amount(over, code) : safeFull(left, code),
      bracketWords: isOver ? 'over today' : 'left today',
      closedFigure: isOver ? amount(over, code) : safeFull(left, code),
      thenTitle: days > 0 ? 'Then ${_days(days)}' : 'Last day',
      thenSub: days > 0 ? '1 mark = 1 ${weekly ? 'week' : 'day'}' : null,
      groupLabel: CurrencyFormatter.forSpeech(bar.toString()),
      homeLabel: CurrencyFormatter.forSpeech(row.toString()),
      // No gesture or key instructions: the node is adjustable, so
      // TalkBack and VoiceOver say how to move through it themselves.
      listboxLabel: 'Today’s expenses on the platform',
      options: {
        for (final x in expenses)
          x.id: CurrencyFormatter.forSpeech(
            '${x.title} ${amount(x.amount, code)}',
          ),
      },
      stripLabel: stripLabel,
      stripMagnify: stripMagnify,
      stripSentence: stripSentence,
      overNote: isOver && stripSentence == null && shareSentence == null
          ? SafeToSpendCopy.overOnLastDay
          : null,
      shareSentence: shareSentence,
      billsUnavailableTitle: unavailable ? 'Bills unavailable' : null,
      billsUnavailableSub: unavailable ? 'Amount may be high' : null,
      stops: [for (final m in g.stopMarks) _stop(m, e, code)],
    );
  }

  /// Add's preview (spec §2.11): the platform said in words, the same
  /// sentence as Home's without the days ("Today’s ₹868.18 drawn to scale
  /// … spent ₹60, spent ₹120, spent ₹120, this expense ₹250, ₹318.18
  /// left"), and the bracket's words. Left and over are [after]'s: the
  /// engine's figures with the draft already counted.
  factory LineCopy.preview(
    SafeToSpendEntity after,
    LineGeometry g, {
    required String currencyCode,
    List<LineExpense> expenses = const [],
    double draft = 0,
  }) {
    final code = currencyCode;
    final byId = {for (final x in expenses) x.id: x};
    final left = after.remainingToday;
    final over = after.overToday;
    final isOver = over > 0;
    final safe = safeFull(after.dailySafeToSpend, code);
    final parts = <String>[
      for (final p in g.pieces)
        p.isDraft
            ? 'this expense ${amount(draft, code)}'
            : 'spent ${amount(byId[p.expenseId]?.amount ?? p.width / g.pxPerRupee, code)}',
      if (left > 0) '${safeFull(left, code)} left',
    ];
    final bar = StringBuffer(
      'Today’s $safe drawn to scale: ${parts.join(', ')}',
    );
    if (isOver) {
      bar.write(
        ', then ${amount(over, code)} over, past the end of today’s amount',
      );
    }
    return LineCopy._(
      figure: safe,
      today: 'today',
      status: null,
      fixedLine: '',
      isOver: isOver,
      bracketFigure: isOver ? amount(over, code) : safeFull(left, code),
      bracketWords: isOver ? 'over today' : 'left today',
      thenTitle: '',
      thenSub: null,
      groupLabel: CurrencyFormatter.forSpeech(bar.toString()),
      listboxLabel: '',
      options: const {},
      stripLabel: null,
      stripMagnify: null,
      stripSentence: null,
      overNote: null,
      billsUnavailableTitle: null,
      billsUnavailableSub: null,
      stops: const [],
    );
  }

  /// "Chai and samosa ₹60": the listbox option for [expenseId], spoken.
  String optionLabel(String expenseId) => _options[expenseId] ?? '';

  // ── Formatting ───────────────────────────────────────────────────────────

  /// An exact amount ("₹120", "₹131.82").
  static String amount(double v, String code) =>
      SafeToSpendCopy.amount(v, code);

  /// A safe amount floored, always with the currency's decimals
  /// ("₹568.18", "₹1,000.00").
  static String safeFull(double v, String code) => CurrencyFormatter.format(
    CurrencyFormatter.floorForDisplay(v, code: code).amount,
    code: code,
    decimalDigits: CurrencyFormatter.decimalDigitsFor(code),
  );

  /// A safe amount floored, decimals only when it has some ("₹18,800").
  static String safeShort(double v, String code) =>
      amount(CurrencyFormatter.floorForDisplay(v, code: code).amount, code);

  static String _days(int n) => n == 1 ? '1 day' : '$n days';

  static final DateFormat _spokenFmt = DateFormat('d MMMM');

  /// "30 December".
  static String _spoken(DateTime d) => _spokenFmt.format(d);

  /// "Ravi’s" from "Ravi's canteen"; otherwise "Anil’s".
  static String possessive(String name) {
    final first = name.split(' ').first;
    if (first.endsWith("'s") || first.endsWith('’s')) {
      return first.replaceAll("'", '’');
    }
    return '${name.replaceAll("'", '’')}’s';
  }

  static String _curly(String s) => s.replaceAll("'", '’');

  // ── Stops ────────────────────────────────────────────────────────────────

  static StopCopy _stop(StopMark m, SafeToSpendEntity e, String code) {
    final day = m.stops.first.day;
    final short = AppDates.dayMonth(day);
    final kinds = m.stops.map((s) => s.kind).toList();
    final hasEnd = kinds.contains(LineStopKind.end);
    final others = [
      for (final s in m.stops)
        if (s.kind != LineStopKind.end) s,
    ];
    final aboveOnly =
        m.stops.length == 1 &&
        (kinds.single == LineStopKind.notLinked ||
            kinds.single == LineStopKind.end);

    String? aboveTitle;
    String? aboveSub;
    if (aboveOnly) {
      final s = m.stops.single;
      if (s.kind == LineStopKind.end) {
        aboveTitle = short;
        aboveSub = 'end';
      } else {
        aboveTitle = '${s.title} ${amount(s.amount ?? 0, code)}';
        aboveSub = '$short, not set aside';
      }
    }

    String part(LineStop s) => switch (s.kind) {
      LineStopKind.bill =>
        '${s.title} ${amount(s.amount ?? 0, code)}, set aside',
      LineStopKind.tab => '${_curly(s.title)} settle-up, already counted',
      LineStopKind.notLinked =>
        '${s.title} ${amount(s.amount ?? 0, code)}, not set aside',
      LineStopKind.end => 'end of the period',
    };
    final spoken = _spoken(day);
    final joined = switch (others.length) {
      0 => '',
      1 => part(others.single),
      2 => '${part(others[0])}, and ${part(others[1])}',
      _ =>
        '${others.sublist(0, others.length - 1).map(part).join(', ')}, and '
            '${part(others.last)}',
    };
    final semantics = hasEnd
        ? (others.isEmpty
              ? '$spoken, end of the period. Open details'
              : '$spoken, end of the period: $joined. Open details')
        : '$spoken: $joined. Open details';

    final inDays = calendarDaysBetween(e.today, day);
    final sheetTitle =
        '${AppDates.weekdayMonth(day)}, '
        '${hasEnd
            ? 'end of period'
            : inDays == 1
            ? 'tomorrow'
            : 'in $inDays days'}';

    return StopCopy(
      mark: m,
      placement: aboveOnly ? StopPlacement.above : StopPlacement.below,
      date: short,
      aboveTitle: aboveTitle,
      aboveSub: aboveSub,
      rows: [
        for (final s in m.stops)
          (
            kind: s.kind,
            label: switch (s.kind) {
              LineStopKind.bill || LineStopKind.notLinked => s.title,
              LineStopKind.tab => '${possessive(s.title)} tab',
              LineStopKind.end => 'end',
            },
          ),
      ],
      semantics: CurrencyFormatter.forSpeech(semantics),
      sheetTitle: sheetTitle,
      listLines: [
        for (final s in m.stops)
          (
            kind: s.kind,
            date: short,
            text: switch (s.kind) {
              LineStopKind.bill =>
                '${s.title} ${amount(s.amount ?? 0, code)}, set aside',
              LineStopKind.tab =>
                '${possessive(s.title)} settle-up, already counted',
              LineStopKind.notLinked =>
                '${s.title} ${amount(s.amount ?? 0, code)}, not set aside',
              LineStopKind.end => 'end of the period',
            },
          ),
      ],
    );
  }
}
