import 'package:flutter/material.dart';

import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/currency/currency_formatter.dart';
import '../../../../../core/dates/date_range_format.dart';
import '../../../../../core/widgets/app_card.dart';
import '../../../../../core/widgets/app_list.dart';
import '../../../../../core/widgets/app_money.dart';
import '../../../domain/entities/activity_extra.dart';
import '../../../../../l10n/l10n.dart';
import '../activity_copy.dart';

/// A row in Activity that isn't an expense (blueprint). A tab payment is in
/// secondary ink with "not spending" (the purchases were counted when
/// bought); a budget's start or end is a marker with no amount.
class ActivityExtraRow extends StatelessWidget {
  final ActivityExtra extra;

  /// Opens the tab, for a payment.
  final VoidCallback? onTap;

  const ActivityExtraRow({super.key, required this.extra, this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final tile = IconTile(
      icon: switch (extra) {
        TabPaymentExtra() => Icons.toll_outlined,
        BudgetMarkerExtra() => Icons.flag_outlined,
      },
      color: muted,
      size: AppSizes.avatarSm,
    );
    switch (extra) {
      case TabPaymentExtra(:final tabName, :final amount, :final currency):
        final at = extra.at;
        // Midnight: the payment's date had no time to show.
        final time = at == DateTime(at.year, at.month, at.day)
            ? null
            : AppDates.time(context, at);
        final money = AppMoney.format(amount, currency: currency);
        return AppListRow(
          leading: tile,
          title: ActivityCopy.paidTab(tabName),
          subtitle: time == null
              ? ActivityCopy.payLaterPayment
              : ActivityCopy.payLaterPaymentAt(time),
          trailing: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AppMoney(amount: amount, currency: currency, color: muted),
              Text(
                ActivityCopy.notSpending,
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ],
          ),
          semanticLabel: CurrencyFormatter.forSpeech(
            time == null
                ? ActivityCopy.paidTabLabel(tabName, money)
                : ActivityCopy.paidTabLabelAt(tabName, money, time),
          ),
          onTap: onTap,
        );
      case BudgetMarkerExtra(
        :final name,
        :final started,
        :final amount,
        :final currency,
        :final days,
      ):
        final title = started
            ? ActivityCopy.budgetStarted(name)
            : ActivityCopy.budgetEnded(name);
        final detail = ActivityCopy.budgetMarkerDetail(
          AppMoney.format(amount, currency: currency),
          days,
        );
        return AppListRow(
          leading: tile,
          title: title,
          subtitle: detail,
          semanticLabel: CurrencyFormatter.forSpeech(
            [title, detail].join(context.l10n.commonListSeparator),
          ),
        );
    }
  }
}
