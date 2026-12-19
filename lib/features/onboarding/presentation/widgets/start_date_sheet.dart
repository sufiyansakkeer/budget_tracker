import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/primary_button.dart';
import '../bloc/onboarding_bloc.dart';
import '../bloc/onboarding_event.dart';
import '../bloc/onboarding_state.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../l10n/l10n.dart';
import 'end_picks.dart';
import 'end_ruler.dart';

/// The start date in a sheet (the spec,
/// `design-artifacts/onboarding/HANDOVER.md` §2.3 "Start sheet" and
/// "Calendar"): one continuous scroller of weeks, Monday first, with the
/// period drawn as a tangerine line under the days (a ring at the start, a
/// stop at the end). A pick changes the draft at once (the end keeps the
/// length, clamped by the bloc); the CTA keeps it, and Close, the scrim or
/// Back undo it ([show] puts the old dates back). Arrow keys move the pick
/// ±1 day / ±1 week.
class StartDateSheet extends StatefulWidget {
  final DateTime today;

  /// The daily figure in words for a draft ("₹967.74 a day"), or null when
  /// there is none; the summary line ends with it.
  final String? Function(OnboardingState state) figureWords;

  const StartDateSheet({
    super.key,
    required this.today,
    required this.figureWords,
  });

  /// Shows the sheet over [context] (which must see the
  /// [OnboardingBloc]); true when the CTA kept the pick. Otherwise the
  /// dates are put back as they were.
  static Future<bool> show(
    BuildContext context, {
    required DateTime today,
    required String? Function(OnboardingState state) figureWords,
  }) async {
    final bloc = context.read<OnboardingBloc>();
    final start = bloc.state.startDate;
    final end = bloc.state.endDate;
    final kept = await AppBottomSheet.show<bool>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: StartDateSheet(today: today, figureWords: figureWords),
      ),
    );
    if (kept == true) return true;
    if (!bloc.isClosed) {
      bloc
        ..add(OnboardingStartDateChangedEvent(start))
        ..add(OnboardingEndDateChangedEvent(end));
    }
    return false;
  }

  @override
  State<StartDateSheet> createState() => _StartDateSheetState();
}

/// One week row's height.
const double _rowHeight = 50;

/// The picked day's follow-through (the spec's own curve; no token).
const Curve _settle = Cubic(0.34, 1.32, 0.64, 1);

class _StartDateSheetState extends State<StartDateSheet>
    with TickerProviderStateMixin {
  late final DateTime _first;
  late final int _rows;
  late final DateTime _minStart;
  late final DateTime _maxStart;
  late final ScrollController _scroll;

  /// The drawn period, as day indexes from [_first] (fractional mid-move).
  final ValueNotifier<(double, double)> _span = ValueNotifier((0, 0));
  late final AnimationController _line;
  (double, double) _lineFrom = (0, 0);
  (double, double) _lineTo = (0, 0);
  Curve _lineCurve = AppMotion.lineInOut;

  late final AnimationController _pop;
  int? _popIndex;

  final ValueNotifier<String> _month = ValueNotifier('');
  final FocusNode _focus = FocusNode(debugLabel: 'start calendar');
  bool _ready = false;

  /// The weekday heads, Monday first, in the app's language ("M T W T F
  /// S S" in English).
  static List<String> _weekdayInitials(BuildContext context) {
    final narrow = MaterialLocalizations.of(context).narrowWeekdays;
    return [for (var i = 1; i <= 7; i++) narrow[i % 7]];
  }

  static DateTime _mondayOf(DateTime d) => d.addDays(-((d.weekday + 6) % 7));

  int _index(DateTime d) => calendarDaysBetween(_first, d);

  @override
  void initState() {
    super.initState();
    final today = widget.today.dateOnly;
    _minStart = today.addDays(-OnboardingState.startDaysBefore);
    _maxStart = today.addDays(OnboardingState.startDaysAfter);
    _first = _mondayOf(_minStart);
    _rows = calendarDaysBetween(_first, _mondayOf(_maxStart)) ~/ 7 + 1;
    final state = context.read<OnboardingBloc>().state;
    final startRow = _index(state.startDate) ~/ 7;
    _scroll = ScrollController(
      initialScrollOffset: math.max(0, (startRow - 1) * _rowHeight),
    )..addListener(_syncMonth);
    final s = _index(state.startDate).toDouble();
    _span.value = (s, _index(state.endDate).toDouble());
    _line = AnimationController(vsync: this)
      ..addListener(() {
        final t = _lineCurve.transform(_line.value);
        _span.value = (
          _lineFrom.$1 + (_lineTo.$1 - _lineFrom.$1) * t,
          _lineFrom.$2 + (_lineTo.$2 - _lineFrom.$2) * t,
        );
      });
    _pop = AnimationController(vsync: this, duration: AppMotion.standard);
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    // The first draw: the line runs from the start to the end once.
    final (s, e) = _span.value;
    if (!AppMotion.isReduced(context)) {
      _span.value = (s, s);
      _animateLine((s, e), AppMotion.emphasized, AppMotion.lineOut);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncMonth());
  }

  @override
  void dispose() {
    _scroll.dispose();
    _line.dispose();
    _pop.dispose();
    _span.dispose();
    _month.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _animateLine((double, double) to, Duration duration, Curve curve) {
    _line.stop();
    _lineFrom = _span.value;
    _lineTo = to;
    _lineCurve = curve;
    _line.duration = duration;
    _line.forward(from: 0);
  }

  /// The line's head travels from the old period to the new one, day by
  /// day across the rows: min(300, 160 + 5 × days moved) ms.
  void _follow(OnboardingState state) {
    final to = (
      _index(state.startDate).toDouble(),
      _index(state.endDate).toDouble(),
    );
    if (AppMotion.isReduced(context)) {
      _line.stop();
      _span.value = to;
      return;
    }
    final (s0, e0) = _span.value;
    final dist = math.max((to.$1 - s0).abs(), (to.$2 - e0).abs());
    if (dist == 0) return;
    final ms = math.min(300, 160 + (dist * 5).round());
    _animateLine(to, Duration(milliseconds: ms), AppMotion.lineInOut);
  }

  /// The month that fills most of the view names itself.
  void _syncMonth() {
    if (!_scroll.hasClients) return;
    final top = _scroll.offset;
    final bottom = top + _scroll.position.viewportDimension;
    final count = <String, int>{};
    for (var r = 0; r < _rows; r++) {
      final y0 = r * _rowHeight;
      final y1 = y0 + _rowHeight;
      if (y1 <= top + 4) continue;
      if (y0 >= bottom - 4) break;
      for (var c = 0; c < 7; c++) {
        final name = _monthHeading(_first.addDays(r * 7 + c));
        count[name] = (count[name] ?? 0) + 1;
      }
    }
    var best = _month.value;
    var most = -1;
    for (final MapEntry(:key, :value) in count.entries) {
      if (value > most) {
        most = value;
        best = key;
      }
    }
    _month.value = best;
  }

  String _monthHeading(DateTime d) => d.year == widget.today.year
      ? EndPicks.monthName(d)
      : AppDates.monthNameYear(d);

  bool _available(DateTime d) =>
      !d.isBefore(_minStart) && !d.isAfter(_maxStart);

  void _pick(DateTime day) {
    if (!_available(day)) return;
    final bloc = context.read<OnboardingBloc>();
    if (DateUtils.isSameDay(day, bloc.state.startDate)) return;
    bloc.add(OnboardingStartDateChangedEvent(day));
    if (!AppMotion.isReduced(context)) {
      setState(() => _popIndex = _index(day));
      _pop.forward(from: 0);
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    // Left and right follow the grid, which reads right to left in RTL.
    final back = Directionality.of(context) == TextDirection.rtl ? 1 : -1;
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => back,
      LogicalKeyboardKey.arrowRight => -back,
      LogicalKeyboardKey.arrowUp => -7,
      LogicalKeyboardKey.arrowDown => 7,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    final start = context.read<OnboardingBloc>().state.startDate;
    final next = start.addDays(step);
    if (_available(next)) {
      _pick(next);
      _reveal(next);
    }
    return KeyEventResult.handled;
  }

  /// Scrolls [day]'s week into view.
  void _reveal(DateTime day) {
    if (!_scroll.hasClients) return;
    final y = (_index(day) ~/ 7) * _rowHeight;
    final view = _scroll.position.viewportDimension;
    double? to;
    if (y < _scroll.offset) to = y;
    if (y + _rowHeight > _scroll.offset + view - 16) {
      to = y + _rowHeight - view + 16;
    }
    if (to == null) return;
    to = to.clamp(0, _scroll.position.maxScrollExtent);
    if (AppMotion.isReduced(context)) {
      _scroll.jumpTo(to);
    } else {
      _scroll.animateTo(
        to,
        duration: AppMotion.crossFade,
        curve: AppMotion.lineInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final line = context.line;
    final height = math.min(560.0, MediaQuery.sizeOf(context).height - 190);
    final today = widget.today;

    return BlocConsumer<OnboardingBloc, OnboardingState>(
      listenWhen: (a, b) =>
          a.startDate != b.startDate || a.endDate != b.endDate,
      listener: (context, state) => _follow(state),
      builder: (context, state) {
        final figure = widget.figureWords(state);
        final range = DateWords.range(state.startDate, state.endDate, today);
        final summary = figure == null
            ? range
            : '${L10n.current.onboardingSentence(range)} $figure';
        return SizedBox(
          height: height,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSheetHeader(
                title: context.l10n.onboardingStartDateTitle,
                subtitle: context.l10n.onboardingStartDateSubtitle,
                // The calendar takes focus, for its arrow keys.
                autofocusClose: false,
              ),
              ExcludeSemantics(
                child: Container(
                  constraints: BoxConstraints(minHeight: scaler.scale(26)),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.mlg,
                    AppSpacing.xs,
                    AppSpacing.mlg,
                    AppSpacing.xxs,
                  ),
                  child: ValueListenableBuilder<String>(
                    valueListenable: _month,
                    builder: (context, month, _) => Text(
                      month,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ),
              ExcludeSemantics(
                child: Container(
                  constraints: BoxConstraints(minHeight: scaler.scale(26)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.smd,
                  ),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: line.hair)),
                  ),
                  child: Row(
                    children: [
                      for (final d in _weekdayInitials(context))
                        Expanded(
                          child: Text(
                            d,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: muted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Focus(
                  focusNode: _focus,
                  autofocus: true,
                  onKeyEvent: _onKey,
                  child: ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.smd,
                      0,
                      AppSpacing.smd,
                      AppSpacing.md,
                    ),
                    itemExtent: _rowHeight,
                    itemCount: _rows,
                    itemBuilder: (context, r) => _week(context, r, state),
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: line.hair)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.mlg,
                    AppSpacing.smd,
                    AppSpacing.mlg,
                    AppSpacing.md,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        summary,
                        semanticsLabel: CurrencyFormatter.speechLabel(summary),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: muted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      PrimaryButton(
                        buttonKey: const Key('startSheetConfirm'),
                        label: context.l10n.onboardingStartOn(
                          DateWords.day(state.startDate, today),
                        ),
                        onPressed: () => Navigator.of(context).pop(true),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _week(BuildContext context, int r, OnboardingState state) {
    final theme = Theme.of(context);
    final line = context.line;
    final surface =
        theme.bottomSheetTheme.backgroundColor ?? theme.colorScheme.surface;
    final s = _index(state.startDate);
    final e = _index(state.endDate);
    final t = _index(widget.today.dateOnly);
    final focusShown =
        _focus.hasFocus &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return Stack(
      children: [
        Row(
          children: [
            for (var c = 0; c < 7; c++)
              Expanded(
                child: _day(
                  context,
                  _first.addDays(r * 7 + c),
                  r * 7 + c,
                  start: s,
                  end: e,
                  today: t,
                  focusShown: focusShown,
                ),
              ),
          ],
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _WeekPainter(
                row: r,
                span: _span,
                brand: line.brand,
                fg: theme.colorScheme.onSurface,
                halo: surface,
                rtl: Directionality.of(context) == TextDirection.rtl,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _day(
    BuildContext context,
    DateTime date,
    int i, {
    required int start,
    required int end,
    required int today,
    required bool focusShown,
  }) {
    final theme = Theme.of(context);
    final line = context.line;
    final fg = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final bg = theme.scaffoldBackgroundColor;
    final scaler = MediaQuery.textScalerOf(context);
    final off = !_available(date);
    final inRange = i >= start && i <= end;
    final picked = i == start;
    final isToday = i == today;
    final first = date.day == 1;

    final t = context.l10n;
    final spoken = [
      date.year == widget.today.year
          ? AppDates.longWeekday(date)
          : AppDates.longWeekdayYear(date),
      if (isToday) t.onboardingCalendarToday,
      if (i == start) t.onboardingCalendarStart,
      if (i == end) t.onboardingCalendarEnd,
      if (off) t.onboardingCalendarNotAvailable,
    ].join(t.commonListSeparator);

    final weight = picked || isToday
        ? FontWeight.w800
        : first
        ? FontWeight.w800
        : off && !inRange
        ? FontWeight.w400
        : off && inRange
        ? FontWeight.w600
        : FontWeight.w500;
    final color = picked
        ? bg
        : inRange
        ? fg
        : off
        ? line.track.withValues(alpha: 0.6)
        : muted;
    final size = first ? 13.0 : 15.0;
    final number = Container(
      width: 31,
      height: 31,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: picked ? fg : null,
        border: isToday && !picked ? Border.all(color: fg, width: 2) : null,
      ),
      foregroundDecoration: picked && focusShown
          ? BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: line.focus,
                width: 3,
                strokeAlign: BorderSide.strokeAlignOutside,
              ),
            )
          : null,
      child: Text(
        '${date.day}',
        textScaler: scaler.clamp(maxScaleFactor: (first ? 17 : 21) / size),
        style: theme.textTheme.bodyMedium?.copyWith(
          fontSize: size,
          fontWeight: weight,
          color: color,
          height: 1,
          letterSpacing: first ? -0.13 : 0,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
    final popped = i == _popIndex
        ? AnimatedBuilder(
            animation: _pop,
            builder: (context, child) => Transform.scale(
              scale: _pop.isAnimating
                  ? 0.86 + 0.14 * _settle.transform(_pop.value)
                  : 1,
              child: child,
            ),
            child: number,
          )
        : number;
    return Semantics(
      button: true,
      selected: picked,
      enabled: !off,
      label: spoken,
      excludeSemantics: true,
      onTap: off ? null : () => _pick(date),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: off ? null : () => _pick(date),
        child: SizedBox(
          height: _rowHeight,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              if (first)
                Positioned(
                  top: -1,
                  left: 0,
                  right: 0,
                  child: Text(
                    AppDates.month(date),
                    textAlign: TextAlign.center,
                    textScaler: scaler.clamp(maxScaleFactor: 13 / 10),
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      height: 1,
                      color: muted,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: popped,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One week's piece of the period: the tangerine line under the days, the
/// ring at the start and the stop at the end, read from [span] at paint
/// time so the head travels across the rows without a rebuild.
class _WeekPainter extends CustomPainter {
  final int row;
  final ValueNotifier<(double, double)> span;
  final Color brand;
  final Color fg;
  final Color halo;

  /// The grid reads right to left: day 0 of a week is on the right.
  final bool rtl;

  _WeekPainter({
    required this.row,
    required this.span,
    required this.brand,
    required this.fg,
    required this.halo,
    this.rtl = false,
  }) : super(repaint: span);

  @override
  void paint(Canvas canvas, Size size) {
    final (s, e) = span.value;
    final a = row * 7;
    final b = a + 6;
    double xOf(double t) {
      final x = ((t - a) + 0.5) / 7 * size.width;
      return rtl ? size.width - x : x;
    }

    final paint = Paint();
    final l = math.max(a - 0.5, s);
    final r = math.min(b + 0.5, e);
    if (r > l) {
      canvas.drawRect(
        Rect.fromPoints(Offset(xOf(l), 42), Offset(xOf(r), 46)),
        paint..color = brand,
      );
    }
    final si = s.round();
    if (si >= a && si <= b) {
      final c = Offset(xOf(s), 44);
      canvas.drawCircle(c, 9, paint..color = halo);
      canvas.drawCircle(c, 7, paint..color = brand);
      canvas.drawCircle(c, 3.5, paint..color = fg);
    }
    final ei = e.round();
    if (ei >= a && ei <= b) {
      final stop = RRect.fromRectAndRadius(
        Rect.fromLTWH(xOf(e) - 2.5, 36, 5, 18),
        const Radius.circular(2),
      );
      canvas.drawRRect(stop.inflate(2), paint..color = halo);
      canvas.drawRRect(stop, paint..color = fg);
    }
  }

  @override
  bool shouldRepaint(_WeekPainter oldDelegate) =>
      oldDelegate.row != row ||
      oldDelegate.span != span ||
      oldDelegate.brand != brand ||
      oldDelegate.fg != fg ||
      oldDelegate.halo != halo ||
      oldDelegate.rtl != rtl;
}
