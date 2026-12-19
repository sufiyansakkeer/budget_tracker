import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_fade_swap.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../domain/entities/settle_rhythm.dart';
import '../bloc/tab_form_rhythms.dart';
import '../../../../l10n/l10n.dart';

/// The rarer settle-up rhythms, behind "Something else" (spec): every few
/// days, a day each month, or dates you pick. The sheet states the next
/// two settle-up dates and where the choice will land before it is used;
/// Use closes it with the rhythm, Close without one.
class SettleRhythmSheet extends StatefulWidget {
  /// The rhythm to start from (the selected one, when it is one of these
  /// kinds).
  final SettleRhythm? initial;

  /// The first day "Every few days" counts from unless changed.
  final DateTime anchor;

  /// The tab's saved rhythm when editing: a picked date keeps its previous
  /// settle-up date as the anchor, and an older picked date stays
  /// pickable.
  final SettleRhythm? original;
  final DateTime today;

  const SettleRhythmSheet({
    super.key,
    this.initial,
    required this.anchor,
    this.original,
    required this.today,
  });

  static Future<SettleRhythm?> show(
    BuildContext context, {
    SettleRhythm? initial,
    required DateTime anchor,
    SettleRhythm? original,
    required DateTime today,
  }) => AppBottomSheet.show<SettleRhythm>(
    context: context,
    showDragHandle: false,
    builder: (_) => SettleRhythmSheet(
      initial: initial,
      anchor: anchor,
      original: original,
      today: today,
    ),
  );

  @override
  State<SettleRhythmSheet> createState() => _SettleRhythmSheetState();
}

enum _Kind {
  everyDays,
  monthDay,
  pickDates;

  String get label => switch (this) {
    everyDays => _t.payLaterKindEveryFewDays,
    monthDay => _t.payLaterKindMonthDay,
    pickDates => _t.payLaterKindPickDates,
  };
}

class _SettleRhythmSheetState extends State<SettleRhythmSheet> {
  late _Kind _kind;
  late final TextEditingController _days;
  late final TextEditingController _monthDay;
  late DateTime _start;
  DateTime? _date;

  DateTime get _today => widget.today.dateOnly;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _kind = switch (initial) {
      MonthlyDay() => _Kind.monthDay,
      ManualDate() => _Kind.pickDates,
      _ => _Kind.everyDays,
    };
    _days = TextEditingController(
      text: initial is EveryDays ? '${initial.days}' : '10',
    );
    _monthDay = TextEditingController(
      text: '${initial is MonthlyDay ? initial.day : _today.day}',
    );
    _start = initial is EveryDays ? initial.anchor.dateOnly : widget.anchor;
    _date = initial is ManualDate ? initial.nextSettleDate?.dateOnly : null;
  }

  @override
  void dispose() {
    _days.dispose();
    _monthDay.dispose();
    super.dispose();
  }

  int? _number(TextEditingController c, int max) {
    final n = int.tryParse(c.text.trim());
    return n == null || n < 1 || n > max ? null : n;
  }

  /// The rhythm the fields describe, or null while they are incomplete.
  SettleRhythm? get _rhythm {
    switch (_kind) {
      case _Kind.everyDays:
        final days = _number(_days, 365);
        return days == null ? null : EveryDays(days: days, anchor: _start);
      case _Kind.monthDay:
        final day = _number(_monthDay, 31);
        return day == null ? null : MonthlyDay(day: day);
      case _Kind.pickDates:
        final date = _date;
        if (date == null) return null;
        final original = widget.original;
        return ManualDate(
          nextSettleDate: date,
          anchor: original is ManualDate ? original.anchor : null,
        );
    }
  }

  Future<void> _pick({
    required DateTime? current,
    required DateTime first,
    required String help,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final initial = current ?? _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: DateTime(_today.year + 10, 12, 31),
      helpText: help,
    );
    if (picked != null && mounted) setState(() => onPicked(picked.dateOnly));
  }

  String _day(DateTime d) => AppDates.weekday(d, now: _today);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final rhythm = _rhythm;
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: TabFormRhythms.moreTitle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          AppSheetHeader(
            title: TabFormRhythms.moreTitle,
            // The number of days takes focus, as the spec draws it.
            autofocusClose: _kind == _Kind.pickDates,
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.mlg,
              0,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.mlg,
                0,
                AppSpacing.mlg,
                AppSpacing.mlg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    label: _t.payLaterKindOfRhythm,
                    container: true,
                    explicitChildNodes: true,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final k in _Kind.values)
                          ChoiceChip(
                            key: Key('tabRhythmKind_${k.name}'),
                            selected: _kind == k,
                            showCheckmark: false,
                            label: Text(k.label),
                            onSelected: (_) => setState(() => _kind = k),
                          ),
                      ],
                    ),
                  ),
                  AppFadeSwap(
                    child: KeyedSubtree(key: ValueKey(_kind), child: _fields()),
                  ),
                  const SizedBox(height: 8),
                  Text.rich(
                    _hint(rhythm),
                    key: const Key('tabRhythmHint'),
                    style: LineType.meta.copyWith(color: muted, height: 1.4),
                  ),
                  const SizedBox(height: 18),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: LineOutlineButton(
                      key: const Key('tabRhythmUse'),
                      label: rhythm == null
                          ? _useFallback
                          : TabFormRhythms.useLabel(rhythm),
                      icon: Icons.check_rounded,
                      onPressed: rhythm == null
                          ? null
                          : () => Navigator.of(context).pop(rhythm),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String get _useFallback => switch (_kind) {
    _Kind.pickDates => _t.payLaterUseThisDate,
    _ => _t.payLaterUse,
  };

  Widget _fields() {
    switch (_kind) {
      case _Kind.everyDays:
        final error =
            _days.text.trim().isNotEmpty && _number(_days, 365) == null
            ? _t.payLaterDaysError
            : null;
        return _Pair(
          first: TextField(
            key: const Key('tabCustomDaysField'),
            controller: _days,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            decoration: InputDecoration(
              labelText: _t.payLaterEvery,
              suffixText: _t.payLaterDaysSuffix,
              errorText: error,
            ),
            onChanged: (_) => setState(() {}),
          ),
          second: _DateButton(
            key: const Key('tabAnchorField'),
            label: _t.payLaterStarting,
            value: _start == _today ? _t.commonToday : _day(_start),
            onTap: () => _pick(
              current: _start,
              first: DateTime(_today.year - 5),
              help: _t.payLaterStarting,
              onPicked: (d) => _start = d,
            ),
          ),
        );
      case _Kind.monthDay:
        final error =
            _monthDay.text.trim().isNotEmpty && _number(_monthDay, 31) == null
            ? _t.payLaterMonthDayError
            : null;
        return Padding(
          padding: const EdgeInsets.only(top: 14),
          child: TextField(
            key: const Key('tabMonthlyDayField'),
            controller: _monthDay,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(2),
            ],
            decoration: InputDecoration(
              labelText: _t.payLaterDayOfMonth,
              errorText: error,
            ),
            onChanged: (_) => setState(() {}),
          ),
        );
      case _Kind.pickDates:
        final original = widget.original;
        final saved = original is ManualDate
            ? original.nextSettleDate?.dateOnly
            : null;
        // An edited tab may keep its earlier date; otherwise from today.
        final first = saved != null && saved.isBefore(_today) ? saved : _today;
        return Padding(
          padding: const EdgeInsets.only(top: 14),
          child: _DateButton(
            key: const Key('tabSettleDateField'),
            label: _t.payLaterSettleDate,
            value: _date == null ? _t.payLaterPickADate : _day(_date!),
            placeholder: _date == null,
            onTap: () => _pick(
              current: _date,
              first: first,
              help: _t.payLaterSettleDate,
              onPicked: (d) => _date = d,
            ),
          ),
        );
    }
  }

  /// "From 1 to 365. Next settle-up: **Sat 19 Dec**, then Tue 29 Dec. It
  /// joins the list as “Every 10 days”, selected."
  TextSpan _hint(SettleRhythm? rhythm) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final lead = switch (_kind) {
      _Kind.everyDays => _t.payLaterHintDays,
      _Kind.monthDay => _t.payLaterHintMonth,
      _Kind.pickDates => _t.payLaterHintPick,
    };
    final due = rhythm == null ? null : TabFormRhythms.dueFor(rhythm, _today);
    if (rhythm == null || due == null) return TextSpan(text: lead);
    final then = TabFormRhythms.after(rhythm, due);
    return TextSpan(
      children: [
        TextSpan(text: _t.payLaterHintNext(lead)),
        TextSpan(
          text: _day(due),
          style: TextStyle(color: ink, fontWeight: FontWeight.w700),
        ),
        TextSpan(
          text:
              '${then == null ? '' : _t.payLaterHintThen(_day(then))}'
              '${_t.payLaterHintJoins(TabFormRhythms.label(rhythm))}',
        ),
      ],
    );
  }
}

/// Two fields side by side, the second below the first when they don't
/// fit (large text).
class _Pair extends StatelessWidget {
  final Widget first;
  final Widget second;

  const _Pair({required this.first, required this.second});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        if (constraints.maxWidth / scale < 260) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 14),
              first,
              const SizedBox(height: 14),
              second,
            ],
          );
        }
        return Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: 20),
              Expanded(child: second),
            ],
          ),
        );
      },
    );
  }
}

/// A field that opens a date picker: its label, the date and a calendar
/// icon, on the form's underline.
class _DateButton extends StatelessWidget {
  final String label;
  final String value;
  final bool placeholder;
  final VoidCallback onTap;

  const _DateButton({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.placeholder = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: [label, value].join(_t.commonListSeparator),
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        highlightColor: context.line.raised,
        splashFactory: NoSplash.splashFactory,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: Icon(
              Icons.calendar_today_outlined,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: placeholder ? theme.colorScheme.onSurfaceVariant : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// The strings in the language on screen.
AppLocalizations get _t => L10n.current;
