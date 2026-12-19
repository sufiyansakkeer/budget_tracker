import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/widgets/app_money.dart';
import '../../../../core/widgets/money_shape.dart';
import '../../../dashboard/presentation/line/coming_up.dart';
import '../../../dashboard/presentation/line/line_list_row.dart';
import '../../domain/entities/pay_later_overview.dart';
import '../bloc/pay_later_summary_cubit.dart';
import 'tab_tile.dart';
import '../../../plan/presentation/plan_tab.dart';
import '../../../../l10n/l10n.dart';

/// Home's "Pay later" section when no budget is running (a running Home
/// lists each tab in Coming up instead): what is owed on tabs, one line per
/// currency (never added across currencies), the next settle-up day and
/// what is overdue. Each row opens the overview. Drawn as list rows
/// ([LineListRow]), like Coming up, and like the rest of Home it doesn't
/// cascade in.
///
/// Renders nothing, and takes no space, until there is a tab worth showing:
/// not while loading, not when the summary could not be read, and not when
/// there is no tab that is active or still has a balance.
class PayLaterHomeRow extends StatelessWidget {
  const PayLaterHomeRow({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PayLaterSummaryCubit, PayLaterOverview?>(
      builder: (context, overview) {
        if (overview == null || !_shows(overview)) {
          return const SizedBox.shrink();
        }
        return _PayLaterSection(overview: overview);
      },
    );
  }

  /// A tab is active, or an archived one still owes or holds credit.
  static bool _shows(PayLaterOverview overview) =>
      overview.activeTabCount > 0 ||
      overview.tabs.any(PayLaterOverview.hasBalance);
}

class _PayLaterSection extends StatelessWidget {
  final PayLaterOverview overview;

  const _PayLaterSection({required this.overview});

  @override
  Widget build(BuildContext context) {
    // The overview's own day: a reload on a new day is a new state, so
    // "tomorrow" can't outlive midnight.
    final today = overview.today;
    final owing = [
      for (final totals in overview.totals)
        if (totals.owed > 0) totals,
    ];
    final overdue = owing.any((t) => t.overdue > 0);
    void open() => context.go(PlanTab.payLater.location);
    return Column(
      key: const Key('payLaterHomeRow'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeSectionHeading(
          title: _t.planTabPayLater,
          aside: overdue ? _t.payLaterSomethingOverdue : null,
        ),
        if (owing.isEmpty)
          LineListRow(
            key: const Key('payLaterHomeNothingOwed'),
            semantics: _t.payLaterHomeNothingOwedSpoken,
            leading: const MoneyShape(kind: MoneyShapeKind.tab, size: 16),
            title: _t.planNothingOwed,
            sub: _t.payLaterTabsSettled,
            onTap: open,
          ),
        for (final totals in owing)
          _currencyRow(totals, _nextSettleUp(totals.currency), today, open),
      ],
    );
  }

  static Widget _currencyRow(
    CurrencyTotals totals,
    DateTime? settleUp,
    DateTime today,
    VoidCallback open,
  ) {
    final overdue = totals.overdue > 0;
    final owed = AppMoney.format(totals.owed, currency: totals.currency);
    final overdueText = _t.payLaterAmountOverdue(
      AppMoney.format(totals.overdue, currency: totals.currency),
    );
    final String? settleText = settleUp == null
        ? null
        : _t.payLaterNextSettleUp(TabTile.relativeDay(settleUp, today: today));
    return LineListRow(
      key: ValueKey('payLaterHome_${totals.currency}'),
      semantics: CurrencyFormatter.forSpeech(
        [
          _t.payLaterHomeOwedSpoken(owed),
          if (overdue) overdueText,
          ?settleText,
        ].join(_t.commonListSeparator),
      ),
      leading: const MoneyShape(kind: MoneyShapeKind.tab, size: 16),
      title: _t.payLaterYouOwe,
      sub: settleText,
      amount: owed,
      state: overdue ? overdueText : null,
      loud: overdue,
      onTap: open,
    );
  }

  /// The soonest settle-up day among tabs in [currency].
  DateTime? _nextSettleUp(String currency) {
    for (final (tab, day) in overview.upcoming) {
      if (tab.currency == currency) return day;
    }
    return null;
  }
}

/// The strings in the language on screen.
AppLocalizations get _t => L10n.current;
