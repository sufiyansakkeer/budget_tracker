import 'package:flutter/material.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import 'budget_form_copy.dart';
import '../../../../l10n/l10n.dart';

/// A field's label above it: 13/600 muted (the bill and tab forms' look).
class BudgetFieldLabel extends StatelessWidget {
  final String text;

  const BudgetFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Text(
      text,
      style: LineType.meta.copyWith(
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// A muted hint under a field, capped at 34 em.
class BudgetHint extends StatelessWidget {
  final String text;
  final Color? color;
  final FontWeight? weight;

  const BudgetHint(this.text, {super.key, this.color, this.weight});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 34 * 15),
        child: Text(
          text,
          semanticsLabel: CurrencyFormatter.speechLabel(text),
          style: LineType.meta.copyWith(
            color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: weight,
          ),
        ),
      ),
    ),
  );
}

/// One of the form's notices, under the field it is about (the spec's line
/// notice): a `raised` card, radius 14, an 18 dp icon in ink, the title
/// and a muted sentence. Tone is the icon and the words, never colour; a
/// notice that stops saving ([critical]) carries a 3 dp ink edge at its
/// start and is an alert. It fades in under its field (160 ms, from 4 dp
/// above, [AppMotion.lineOut]); with reduced motion it fades in place over
/// 120 ms.
class BudgetFormNotice extends StatefulWidget {
  final IconData icon;
  final String title;
  final String message;
  final bool critical;

  const BudgetFormNotice({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.critical = false,
  });

  @override
  State<BudgetFormNotice> createState() => _BudgetFormNoticeState();
}

class _BudgetFormNoticeState extends State<BudgetFormNotice>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.crossFade,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _c,
    curve: AppMotion.lineOut,
  );
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isDismissed) {
      _reduced = AppMotion.isReduced(context);
      _c.duration = _reduced ? AppMotion.micro : AppMotion.crossFade;
      _c.forward();
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final dark = theme.brightness == Brightness.dark;
    final body = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        widget.critical ? 17 : 14,
        12,
        14,
        12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(widget.icon, size: 18, color: ink),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 2),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 34 * 15),
                  child: Text(
                    widget.message,
                    style: LineType.meta.copyWith(color: muted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: line.raised,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: dark ? Border.all(color: line.hair) : null,
        ),
        child: Stack(
          children: [
            body,
            if (widget.critical)
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                width: 3,
                child: ColoredBox(color: ink),
              ),
          ],
        ),
      ),
    );
    return Semantics(
      container: true,
      liveRegion: true,
      label: CurrencyFormatter.forSpeech('${widget.title}. ${widget.message}'),
      excludeSemantics: true,
      child: FadeTransition(
        opacity: _curve,
        child: _reduced
            ? card
            : AnimatedBuilder(
                animation: _curve,
                builder: (context, child) => Transform.translate(
                  offset: Offset(0, -4 * (1 - _curve.value)),
                  child: child,
                ),
                child: card,
              ),
      ),
    );
  }
}

/// The budget's dates as two underline fields, "Fri 18 Dec to Sun 27 Dec",
/// each opening the date picker; under them how many days that is (or why
/// it can't be saved). Stacked when the row is narrow or the text large.
class BudgetDatesField extends StatelessWidget {
  final DateTime start;
  final DateTime end;
  final DateTime today;
  final String hint;
  final String? errorText;
  final VoidCallback onPickStart;
  final VoidCallback onPickEnd;

  const BudgetDatesField({
    super.key,
    required this.start,
    required this.end,
    required this.today,
    required this.hint,
    required this.errorText,
    required this.onPickStart,
    required this.onPickEnd,
  });

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final error = errorText;
    final a = _DateButton(
      key: const Key('budgetStartField'),
      label: BudgetFormCopy.starts,
      date: start,
      today: today,
      error: error,
      onTap: onPickStart,
    );
    final b = _DateButton(
      key: const Key('budgetEndField'),
      label: BudgetFormCopy.ends,
      date: end,
      today: today,
      error: error,
      onTap: onPickEnd,
    );
    final to = ExcludeSemantics(
      child: Text(
        BudgetFormCopy.to,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: BudgetFieldLabel(BudgetFormCopy.dates)),
        LayoutBuilder(
          builder: (context, c) {
            if (c.maxWidth < 300 || AppSizes.isLargeText(context)) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  a,
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: to,
                  ),
                  b,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: a),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: to,
                ),
                Expanded(child: b),
              ],
            );
          },
        ),
        if (error != null)
          // Said as it appears (Save with dates that can't be saved).
          Semantics(
            liveRegion: true,
            child: BudgetHint(
              error,
              key: const Key('budgetDaysSummary'),
              color: ink,
              weight: FontWeight.w700,
            ),
          )
        else
          BudgetHint(hint, key: const Key('budgetDaysSummary')),
      ],
    );
  }
}

class _DateButton extends StatelessWidget {
  final String label;
  final DateTime date;
  final DateTime today;

  /// Why the dates can't be saved; said with the date, since the button's
  /// own semantics replace what is drawn under it.
  final String? error;
  final VoidCallback onTap;

  const _DateButton({
    super.key,
    required this.label,
    required this.date,
    required this.today,
    required this.error,
    required this.onTap,
  });

  bool get hasError => error != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final text = AppDates.weekday(date, now: today);
    final why = error == null
        ? null
        : error!.endsWith('.')
        ? error!
        : '$error.';
    return Semantics(
      button: true,
      label: why == null
          ? context.l10n.budgetFormDateSpoken(label, text)
          : context.l10n.budgetFormDateSpokenError(label, text, why),
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        highlightColor: context.line.raised,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: hasError ? ink : context.line.track,
                width: hasError ? 2 : 1.5,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 17,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A muted sentence with a leading icon, divided from what follows by a
/// hairline: "Copied from December: …" at the top of Next period.
class BudgetFormLead extends StatelessWidget {
  final IconData icon;
  final String text;

  const BudgetFormLead({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.only(top: 6, bottom: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.line.hair)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.onSurface),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: LineType.meta.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
