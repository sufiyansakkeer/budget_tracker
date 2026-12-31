import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/change_motion.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../l10n/l10n.dart';
import '../../../dashboard/presentation/line/the_sum.dart';
import '../../domain/entities/loan.dart';
import '../../domain/services/loan_ledger.dart';
import '../../domain/services/loans_overview.dart';
import '../bloc/loans_cubit.dart';
import '../bloc/loans_state.dart';
import '../loan_copy.dart';
import '../loan_routes.dart';
import '../widgets/loan_flight.dart';
import '../widgets/loan_list.dart';
import '../widgets/loan_mark.dart';
import '../widgets/loan_parts.dart';
import '../widgets/loan_side_switch.dart';
import '../widgets/repayment_sheet.dart';

/// Plan → Loans: money lent and money borrowed, one side at a time. The
/// switch holds both totals; under it that side's loans sit on a line in
/// the order they are due, with today marked. Plan's app bar heads it.
class LoansOverviewScreen extends StatefulWidget {
  const LoansOverviewScreen({super.key});

  @override
  State<LoansOverviewScreen> createState() => _LoansOverviewScreenState();
}

class _LoansOverviewScreenState extends State<LoansOverviewScreen> {
  /// Where a loan added from here comes down.
  final LoanLanding _landing = LoanLanding();

  @override
  void initState() {
    super.initState();
    _landing.addListener(_onLanding);
    context.read<LoansCubit>().load();
  }

  @override
  void dispose() {
    _landing.dispose();
    super.dispose();
  }

  void _onLanding() => setState(() {});

  Future<void> _add(LoanDirection side) async {
    final cubit = context.read<LoansCubit>();
    LoanLanding.open = _landing;
    // As AppPageBody sets them.
    _landing.width = math.min(
      MediaQuery.sizeOf(context).width -
          MediaQuery.paddingOf(context).horizontal -
          AppSpacing.pagePadding.horizontal,
      AppSizes.contentMaxWidth,
    );
    final saved = await LoanRoutes.add(context, side);
    if (identical(LoanLanding.open, _landing)) LoanLanding.open = null;
    if (saved != null && !cubit.isClosed) cubit.showAdded(saved);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: BlocBuilder<LoansCubit, LoansState>(
      builder: (context, state) => AppStateSwitcher(
        child: switch (state.status) {
          LoansStatus.loading => const _Skeleton(key: ValueKey('loading')),
          LoansStatus.error => LoansLoadError(
            key: const ValueKey('error'),
            onRetry: () => context.read<LoansCubit>().load(retry: true),
          ),
          LoansStatus.loaded when state.loans.isEmpty => _Empty(
            key: const ValueKey('empty'),
            onAdd: _add,
          ),
          LoansStatus.loaded => _content(state),
        },
      ),
    ),
  );

  /// The loans the sums and the counts are of: without one still in the
  /// air, so they change as it lands. One that brings a new line of sums is
  /// counted at once, or its row would move under it.
  List<LoanLedger> _counted(LoansState state) {
    if (!_landing.away) return state.loans;
    final down = [
      for (final l in state.loans)
        if (l.loan.id != _landing.id) l,
    ];
    List<String> sums(List<LoanLedger> loans) => [
      for (final t in LoansOverview.totals(loans, state.side))
        if (t.outstanding > 0) t.currency,
    ];
    final before = sums(down);
    return before.isNotEmpty && listEquals(before, sums(state.loans))
        ? down
        : state.loans;
  }

  Widget _content(LoansState state) {
    final cubit = context.read<LoansCubit>();
    final side = state.side;
    final today = state.today!;
    final counted = _counted(state);
    final shown = LoansOverview.shown(
      state.loans,
      direction: side,
      filter: state.filter,
    );
    return AppPageBody(
      key: const ValueKey('content'),
      builder: (context, padding) => ListView(
        key: const PageStorageKey('loansOverview'),
        padding: padding,
        children: [
          LoanSideSwitch(
            loans: counted,
            today: today,
            fallbackCurrency: state.loans.first.loan.currency,
            selected: side,
            onChanged: cubit.showSide,
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              FadeSwap(
                swapKey: side,
                child: Semantics(
                  header: true,
                  child: Text(
                    LoanCopy.heading(side),
                    style: LineType.heading.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              LineTextLink(
                key: const Key('loansAdd'),
                icon: Icons.add_rounded,
                label: LoanCopy.add(side),
                onTap: () => _add(side),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LoanFilterSwitch(
            selected: state.filter,
            onChanged: cubit.showFilter,
            count: (filter) => LoansOverview.shown(
              counted,
              direction: side,
              filter: filter,
            ).length,
          ),
          const SizedBox(height: 12),
          if (shown.isEmpty)
            LoansNothing(
              key: ValueKey('none ${side.key} ${state.filter.name}'),
              text: LoanCopy.nothing(side, state.filter),
            )
          else
            LoanLineList(
              loans: shown,
              today: today,
              onOpen: (l) => LoanRoutes.open(context, l.loan.id),
              onRecord: (LoanLedger l) => RepaymentSheet.record(context, l),
              landing: _landing,
            ),
        ],
      ),
    );
  }
}

/// "Nothing is overdue.": what a list says when it has no rows.
class LoansNothing extends StatelessWidget {
  final String text;

  const LoansNothing({super.key, required this.text});

  @override
  Widget build(BuildContext context) => LoanArrival(
    animate: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        text,
        style: LineType.bodyLarge.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}

/// The loans didn't load: nothing is lost, and a way to try again.
class LoansLoadError extends StatelessWidget {
  final VoidCallback onRetry;

  const LoansLoadError({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) => ErrorState(
    title: context.l10n.loansErrorTitle,
    message: context.l10n.loansErrorBody,
    onRetry: onRetry,
  );
}

/// No loans yet: what this is for, and the two ways to start.
class _Empty extends StatelessWidget {
  final ValueChanged<LoanDirection> onAdd;

  const _Empty({super.key, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = context.l10n;
    Widget way(LoanDirection side, LoanMarkKind mark, String label) =>
        LoanPressRow(
          key: Key('loansStart_${side.key}'),
          semantics: label,
          onTap: () => onAdd(side),
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: context.line.hair)),
            ),
            child: Row(
              children: [
                LoanMark(mark),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: LineType.action.copyWith(color: scheme.onSurface),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        );
    return AppPageBody(
      builder: (context, padding) => ListView(
        padding: padding.copyWith(top: AppSpacing.lg),
        children: [
          Semantics(
            header: true,
            child: Text(
              t.loansEmptyTitle,
              style: LineType.sheetTitle.copyWith(color: scheme.onSurface),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            t.loansEmptyBody,
            style: LineType.bodyLarge.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.smd),
          way(LoanDirection.lent, LoanMarkKind.lent, t.loansILentMoney),
          way(
            LoanDirection.borrowed,
            LoanMarkKind.borrowed,
            t.loansIBorrowedMoney,
          ),
        ],
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton({super.key});

  @override
  Widget build(BuildContext context) => Shimmer(
    semanticsLabel: context.l10n.loansLoading,
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: AppSpacing.pagePadding,
      children: const [
        SkeletonBox(height: 116, radius: 26),
        SizedBox(height: AppSpacing.lg),
        SkeletonBox(height: 22, width: 140),
        SizedBox(height: AppSpacing.md),
        SkeletonBox(height: 48, radius: 24),
        SizedBox(height: AppSpacing.md),
        SkeletonListTile(leadingSize: 24),
        SkeletonListTile(leadingSize: 24),
        SkeletonListTile(leadingSize: 24),
      ],
    ),
  );
}
