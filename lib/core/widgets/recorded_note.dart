import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/app_motion.dart';
import '../currency/currency_formatter.dart';
import '../navigation/recorded_expense.dart';
import '../theme/line_tokens.dart';

/// The note a screen says when an expense just added lands in its figures
/// (C4 spec §5 demos 4 and 5), e.g. "Dinner ₹250 recorded. Spent is now
/// ₹6,250 and Free to spend ₹18,550. Today’s amount stays ₹868.18."
///
/// The slot takes no space until an expense for this screen is added
/// while it is visible: its full height (that of [reference], or of the
/// note if longer) is then reserved at once, before the new figures land,
/// so the layout changes a single time before any motion starts. The note
/// is a `raised` card fading in over 160 ms on [AppMotion.lineOut] (at once
/// with reduced motion), in a polite live region. The space is given back
/// only while the screen is hidden, so nothing jumps under the user's eyes.
///
/// It reads [RecordedExpenseSlot] when [figure] changes: an expense added
/// in the last few seconds, for this [budgetId] / [currency] (when given),
/// whose amount is exactly the change in [figure], and only while this
/// screen is visible (its tickers run). It then clears the slot, so the
/// note is said once. A later change of [figure] that no added expense
/// explains (an edit, a delete) takes the note away.
class RecordedNote extends StatefulWidget {
  /// The figure the expense lands in (Plan: spent in the period; Reports:
  /// spent today).
  final double figure;
  final String? budgetId;
  final String? currency;

  /// The note for [r], built from the screen's new figures.
  final String Function(RecordedExpense r) message;

  /// A typical note at the current figures, which sets the slot's height.
  final String reference;

  /// The slot to read; [RecordedExpenseSlot.instance] unless a test gives
  /// one.
  final ValueNotifier<RecordedExpense?>? slot;

  /// Space around the note, kept only while its space is reserved (none
  /// at all otherwise).
  final EdgeInsets margin;

  const RecordedNote({
    super.key,
    required this.figure,
    required this.message,
    required this.reference,
    this.budgetId,
    this.currency,
    this.slot,
    this.margin = EdgeInsets.zero,
  });

  @override
  State<RecordedNote> createState() => _RecordedNoteState();
}

class _RecordedNoteState extends State<RecordedNote>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _opacity;
  String? _text;

  /// The slot's space is reserved (an expense for this screen was added
  /// while it was visible).
  bool _reserved = false;

  /// This screen is on screen (its tickers run).
  bool _visible = true;

  /// Texts the reserved space must hold, measured at the next build and
  /// then dropped (their height lives on in [_held]): the reference and the
  /// note for the recorded expense at the figures on screen when it was
  /// added, as is and with each figure a digit longer (the new figures may
  /// grow).
  List<String> _toMeasure = const [];

  /// The space kept, the tallest reserved so far: it only grows while the
  /// screen is visible.
  double _held = 0;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    );
    _opacity = CurvedAnimation(parent: _c, curve: AppMotion.lineOut);
    _slot.addListener(_onRecorded);
  }

  ValueNotifier<RecordedExpense?> get _slot =>
      widget.slot ?? RecordedExpenseSlot.instance;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.of(context);
    if (!_visible) {
      // Hidden: the space can go back without anyone seeing it move.
      _reserved = false;
      _text = null;
      _toMeasure = const [];
      _held = 0;
      _c.value = 0;
    }
  }

  /// [s] with every figure a digit longer: room for the new figures.
  static String _grown(String s) =>
      s.replaceAllMapped(RegExp(r'\d[\d,.]*'), (m) => '0${m[0]}');

  /// A fresh expense for this screen: [r] passes the screen's filters.
  bool _forThisScreen(RecordedExpense? r) {
    if (r == null) return false;
    final age = RecordedExpenseSlot.clock().difference(r.at);
    return age <= RecordedExpenseSlot.fresh &&
        !age.isNegative &&
        (widget.budgetId == null || r.budgetId == widget.budgetId) &&
        (widget.currency == null ||
            r.currency == null ||
            r.currency == widget.currency);
  }

  /// An expense was just added: reserve the note's space now, before its
  /// figures land, so the layout changes once before anything moves.
  void _onRecorded() {
    if (!mounted || !_visible) return;
    final r = _slot.value;
    if (!_forThisScreen(r)) return;
    setState(() {
      _reserved = true;
      // The real note's words (title and amount are in the record), at the
      // figures on screen now, with room for the new figures.
      final note = widget.message(r!);
      _toMeasure = [widget.reference, note, _grown(note)];
    });
  }

  @override
  void didUpdateWidget(RecordedNote old) {
    super.didUpdateWidget(old);
    final oldSlot = old.slot ?? RecordedExpenseSlot.instance;
    if (!identical(oldSlot, _slot)) {
      oldSlot.removeListener(_onRecorded);
      _slot.addListener(_onRecorded);
    }
    if (old.figure == widget.figure) return;
    final r = _slot.value;
    final delta = widget.figure - old.figure;
    final matches = _forThisScreen(r) && (delta - r!.amount).abs() < 0.005;
    if (matches && _visible) {
      _slot.value = null;
      _reserved = true;
      _text = widget.message(r);
      if (_held == 0 && _toMeasure.isEmpty) _toMeasure = [widget.reference];
      if (AppMotion.isReduced(context)) {
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    } else if (_text != null) {
      // New figures no added expense explains: the note would be stale.
      _text = null;
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _slot.removeListener(_onRecorded);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = TextStyle(
      fontSize: 14,
      height: 1.4,
      color: theme.colorScheme.onSurface,
    );
    const padding = EdgeInsets.symmetric(horizontal: 14, vertical: 10);
    final text = _text;
    return LayoutBuilder(
      builder: (context, constraints) {
        double heightOf(String s) {
          final painter = TextPainter(
            text: TextSpan(text: s, style: style),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout(maxWidth: math.max(0, constraints.maxWidth - 28));
          final h = painter.height;
          painter.dispose();
          return h;
        }

        // No space until reserved; then the full height, which only grows
        // while the screen is visible (never shrinks under the user).
        if (_reserved || text != null) {
          final need = [
            for (final s in _toMeasure) heightOf(s),
            if (text != null) heightOf(text),
          ].fold<double>(0, math.max);
          _held = math.max(_held, need + padding.vertical);
          _toMeasure = const [];
        }
        final height = _held;
        return Semantics(
          key: const Key('recordedNote'),
          container: true,
          liveRegion: true,
          label: CurrencyFormatter.forSpeech(text ?? ''),
          child: ExcludeSemantics(
            child: Padding(
              padding: height == 0 ? EdgeInsets.zero : widget.margin,
              child: SizedBox(
                width: double.infinity,
                height: height,
                // The card hugs its text at the top; any spare reserve (the
                // room left for longer figures, or a shorter note than the
                // reference) is plain space below it.
                child: text == null
                    ? null
                    : Align(
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: double.infinity,
                          child: FadeTransition(
                            opacity: _opacity,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: context.line.raised,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Padding(
                                padding: padding,
                                child: Text(text, style: style),
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}
