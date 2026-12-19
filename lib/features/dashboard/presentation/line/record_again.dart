import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../budget/domain/entities/safe_to_spend/safe_to_spend_entity.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/presentation/bloc/expense_event.dart';
import '../../../expenses/presentation/bloc/expense_state.dart';
import '../../../expenses/presentation/widgets/expense_undo.dart';
import '../../domain/entities/repeat_purchase.dart';
import 'home_copy.dart';
import 'line_copy.dart';

/// "Record again" (Home, under today's map): up to three things bought on
/// two or more of the last 14 days, each a button. One tap records it once
/// more, now, through the same save as + ([record]), and the same
/// "… added. Left today … · Undo" note follows. Nothing shows when there
/// is nothing to offer.
///
/// A tap records once: the button ignores taps while it saves and for
/// [lockFor] after, which covers a double tap but not a second purchase a
/// moment later. Its count changes on the tap ("✓ 2 today"), and goes
/// back if the save fails.
class RecordAgain extends StatelessWidget {
  final SafeToSpendEntity entity;
  final List<RepeatPurchase> items;

  /// Records one; true once it is saved. The callback puts focus back on
  /// its button (after Undo).
  final Future<bool> Function(RepeatPurchase item, VoidCallback refocus)
  onRecord;

  const RecordAgain({
    super.key,
    required this.entity,
    required this.items,
    required this.onRecord,
  });

  /// Narrowest a button gets at 100% text before the row wraps.
  static const double _minWidth = 96;
  static const double _gap = 8;

  /// When a record happens; replaced in tests.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  /// How long a button ignores taps after one, at the least.
  static const Duration lockFor = Duration(seconds: 1);

  /// Records [p] in [e]'s budget, now, on its tab, then says so with Undo.
  /// True once it is saved. After Undo, [refocus] puts focus back on the
  /// button that recorded it (the spec), not on the page.
  static Future<bool> record(
    BuildContext context,
    RepeatPurchase p,
    SafeToSpendEntity e, {
    VoidCallback? refocus,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final now = clock();
    final day = DateTime(now.year, now.month, now.day);
    final expense = ExpenseEntity(
      id: const Uuid().v4(),
      budgetId: e.budgetId,
      amount: p.amount,
      categoryId: p.categoryId,
      note: p.note,
      date: day,
      time: DateTime(day.year, day.month, day.day, now.hour, now.minute),
      createdAt: now,
      updatedAt: now,
    );
    final outcome = await ExpenseUndo.run(
      ExpenseCreate(expense, tabId: p.tabId),
    );
    final saved = outcome?.status == ExpenseBlocStatus.success;
    if (!messenger.mounted) return saved;
    if (saved) {
      // No preview here, so an add that takes today over gets the
      // crossing's tap at save instead of the ordinary one.
      final after = outcome!.afterAdd;
      if (e.overToday <= 0 && (after?.overToday ?? 0) > 0) {
        AppHaptics.threshold();
      } else {
        AppHaptics.confirm();
      }
      ExpenseUndo.offerAdded(
        messenger,
        expense,
        title: p.title,
        currency: e.currency,
        after: after,
        onUndone: refocus,
      );
    } else {
      AppSnack.showOn(messenger, HomeCopy.recordAgainFailedFor(p.title));
    }
    return saved;
  }

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Column(
      key: const Key('recordAgain'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 12,
            runSpacing: 2,
            children: [
              Semantics(
                header: true,
                child: Text(
                  HomeCopy.recordAgainTitle,
                  style: LineType.action.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  HomeCopy.recordAgainAside,
                  style: LineType.meta.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            // As many to a row as fit at their narrowest; at 200% text
            // that is one to a row.
            final fit =
                ((constraints.maxWidth + _gap) / (_minWidth * scale + _gap))
                    .floor()
                    .clamp(1, RepeatPurchase.most);
            // At 200 % text, one to a row however wide the column (a
            // tablet's), so no name is squeezed (the spec).
            final most = scale >= 2 ? 1 : fit;
            final perRow = most < items.length ? most : items.length;
            final rows = <List<RepeatPurchase>>[
              for (var i = 0; i < items.length; i += perRow)
                items.sublist(
                  i,
                  i + perRow > items.length ? items.length : i + perRow,
                ),
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (r, row) in rows.indexed) ...[
                  if (r > 0) const SizedBox(height: _gap),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < perRow; i++) ...[
                          if (i > 0) const SizedBox(width: _gap),
                          Expanded(
                            child: i < row.length
                                ? _RecordButton(
                                    key: Key('recordAgain_${row[i].title}'),
                                    item: row[i],
                                    currency: entity.currency,
                                    onTap: (refocus) =>
                                        onRecord(row[i], refocus),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

/// One "Record again" button: the name, "+ ₹120" (with a tab ring when it
/// goes on a Pay later tab) and "1 today" once it was recorded today.
class _RecordButton extends StatefulWidget {
  final RepeatPurchase item;
  final String currency;
  final Future<bool> Function(VoidCallback refocus) onTap;

  const _RecordButton({
    super.key,
    required this.item,
    required this.currency,
    required this.onTap,
  });

  @override
  State<_RecordButton> createState() => _RecordButtonState();
}

class _RecordButtonState extends State<_RecordButton>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  final FocusNode _focus = FocusNode(debugLabel: 'record again');

  /// Taps are ignored while this is set: from the tap until the save is
  /// done and [RecordAgain.lockFor] has passed.
  bool _locked = false;

  /// The count shown from the tap until Home's own count catches up (or
  /// the save fails); null when Home's count is shown.
  int? _counted;

  /// The tick beside the count, from the tap until the Undo notice ends.
  bool _ticked = false;
  Timer? _tickTimer;

  /// The count's 160 ms pop on the tap.
  late final AnimationController _pop;

  @override
  void initState() {
    super.initState();
    _pop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    );
  }

  @override
  void didUpdateWidget(covariant _RecordButton old) {
    super.didUpdateWidget(old);
    final counted = _counted;
    if (counted != null && widget.item.today >= counted) _counted = null;
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _pop.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    if (_locked) return;
    final count = widget.item.today + 1;
    _tickTimer?.cancel();
    setState(() {
      _locked = true;
      _counted = count;
      _ticked = true;
    });
    if (!AppMotion.isReduced(context)) _pop.forward(from: 0);
    SemanticsService.announce(
      HomeCopy.recordedSpoken(count),
      Directionality.maybeOf(context) ?? TextDirection.ltr,
    );
    final results = await Future.wait([
      widget.onTap(_refocus),
      Future<bool>.delayed(RecordAgain.lockFor, () => true),
    ]);
    if (!mounted) return;
    final saved = results.first;
    setState(() {
      _locked = false;
      if (!saved) {
        _counted = null;
        _ticked = false;
      }
    });
    if (saved) {
      _tickTimer = Timer(AppSnack.undoDuration - RecordAgain.lockFor, () {
        if (mounted) setState(() => _ticked = false);
      });
    }
  }

  /// After Undo: focus back here, while the button is still on Home.
  void _refocus() {
    if (mounted && _focus.canRequestFocus) _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final type = context.appTypography;
    final line = context.line;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final reduced = AppMotion.isReduced(context);
    final dark = theme.brightness == Brightness.dark;
    final p = widget.item;
    final today = _counted ?? p.today;
    final amount = LineCopy.amount(p.amount, widget.currency);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: line.track, width: 1.5),
    );
    return Semantics(
      button: true,
      label: HomeCopy.recordAgainSemantics(
        title: p.title,
        amount: amount,
        tab: p.tabName,
        today: today,
      ),
      excludeSemantics: true,
      onTap: _tap,
      child: AnimatedScale(
        scale: _pressed && !reduced ? 0.96 : 1,
        duration: reduced ? Duration.zero : AppMotion.micro,
        curve: AppMotion.lineOut,
        child: Material(
          color: dark ? Colors.transparent : theme.colorScheme.surface,
          shape: shape,
          child: InkWell(
            focusNode: _focus,
            onTap: _tap,
            onHighlightChanged: (v) => setState(() => _pressed = v),
            customBorder: shape,
            splashFactory: NoSplash.splashFactory,
            highlightColor: line.raised,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      p.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: LineType.rowTitle.copyWith(
                        fontSize: 14,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 14, color: ink),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            amount,
                            style: AppTypography.figureAt(
                              type.moneyBody,
                              size: 13,
                              weight: FontWeight.w600,
                            ).copyWith(color: muted),
                          ),
                        ),
                        if (p.tabId != null) ...[
                          const SizedBox(width: 4),
                          const MoneyShape(kind: MoneyShapeKind.tab, size: 10),
                        ],
                      ],
                    ),
                    if (today > 0)
                      // The count pops (1 → 1.15 → 1) on the tap.
                      ScaleTransition(
                        key: const Key('recordAgainCount'),
                        alignment: AlignmentDirectional.centerStart.resolve(
                          Directionality.of(context),
                        ),
                        scale:
                            TweenSequence<double>([
                              TweenSequenceItem(
                                tween: Tween(begin: 1, end: 1.15),
                                weight: 1,
                              ),
                              TweenSequenceItem(
                                tween: Tween(begin: 1.15, end: 1),
                                weight: 1,
                              ),
                            ]).animate(
                              CurvedAnimation(
                                parent: _pop,
                                curve: AppMotion.lineOut,
                              ),
                            ),
                        child: Text(
                          _ticked
                              ? '✓ ${HomeCopy.recordedToday(today)}'
                              : HomeCopy.recordedToday(today),
                          style: LineType.caption.copyWith(
                            color: _ticked ? ink : muted,
                            fontWeight: _ticked ? FontWeight.w700 : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
