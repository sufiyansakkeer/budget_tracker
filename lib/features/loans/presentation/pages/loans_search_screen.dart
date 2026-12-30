import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_state_switcher.dart';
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
import '../widgets/loan_row.dart';
import '../widgets/loan_side_switch.dart';
import '../widgets/repayment_sheet.dart';
import 'loans_overview_screen.dart';

/// Finds loans by name, both sides at once: "Money lent" and "Money
/// borrowed" under one field.
class LoansSearchScreen extends StatefulWidget {
  const LoansSearchScreen({super.key});

  @override
  State<LoansSearchScreen> createState() => _LoansSearchScreenState();
}

class _LoansSearchScreenState extends State<LoansSearchScreen> {
  final _field = TextEditingController();
  final _focus = FocusNode();

  String get _query => _field.text.trim();

  @override
  void initState() {
    super.initState();
    context.read<LoansCubit>().load();
  }

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _clear() {
    setState(_field.clear);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          key: const Key('loansSearchField'),
          controller: _field,
          focusNode: _focus,
          autofocus: true,
          textInputAction: TextInputAction.search,
          style: theme.textTheme.titleMedium,
          decoration: InputDecoration(
            hintText: t.loansSearchHint,
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          if (_field.text.isNotEmpty)
            IconButton(
              key: const Key('loansSearchClear'),
              tooltip: t.loansClearSearch,
              icon: const Icon(Icons.close_rounded),
              onPressed: _clear,
            ),
        ],
      ),
      body: BlocBuilder<LoansCubit, LoansState>(
        builder: (context, state) => AppStateSwitcher(
          child: switch (state.status) {
            LoansStatus.loading => const FormSkeleton(key: ValueKey('loading')),
            LoansStatus.error => LoansLoadError(
              key: const ValueKey('error'),
              onRetry: () => context.read<LoansCubit>().load(retry: true),
            ),
            LoansStatus.loaded => _results(state),
          },
        ),
      ),
    );
  }

  List<LoanLedger> _shown(
    LoansState state,
    LoanFilter filter, [
    LoanDirection? side,
  ]) => LoansOverview.shown(
    state.loans,
    direction: side,
    filter: filter,
    query: _query,
  );

  Widget _results(LoansState state) {
    final any = _shown(state, state.filter).isNotEmpty;
    return AppPageBody(
      key: const ValueKey('content'),
      builder: (context, padding) => ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: padding,
        children: [
          LoanFilterSwitch(
            selected: state.filter,
            onChanged: context.read<LoansCubit>().showFilter,
            count: (filter) => _shown(state, filter).length,
          ),
          const SizedBox(height: AppSpacing.smd),
          if (any)
            for (final side in LoanDirection.values)
              ..._side(side, _shown(state, state.filter, side))
          else
            ..._none(state),
        ],
      ),
    );
  }

  List<Widget> _side(LoanDirection side, List<LoanLedger> loans) => [
    if (loans.isNotEmpty) ...[
      Semantics(
        header: true,
        child: Text(
          LoanCopy.heading(side),
          style: LineType.heading.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
      for (final l in loans)
        LoanRow(
          key: ValueKey(l.loan.id),
          ledger: l,
          onOpen: () => LoanRoutes.open(context, l.loan.id),
          onRecord: () => RepaymentSheet.record(context, l),
        ),
      const SizedBox(height: AppSpacing.lg),
    ],
  ];

  List<Widget> _none(LoansState state) {
    final known = _shown(state, LoanFilter.all).isNotEmpty;
    return [
      Semantics(
        liveRegion: true,
        child: LoansNothing(
          key: ValueKey(known),
          // Someone by that name, but not under this filter.
          text: _query.isEmpty || known
              ? LoanCopy.nothing(
                  LoanDirection.lent,
                  state.filter,
                  query: _query,
                )
              : context.l10n.loansNoOne(_query),
        ),
      ),
      if (_query.isNotEmpty)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: LineTextLink(
            key: const Key('loansSearchReset'),
            label: context.l10n.loansClearSearch,
            onTap: _clear,
          ),
        ),
    ];
  }
}
