import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../domain/usecases/manage_budget_usecase.dart';
import 'budget_details_screen.dart';
import '../../../../l10n/l10n.dart';

/// The Budget tab: the active budget's whole period
/// ([BudgetDetailsScreen.asTab]), following the active budget as it
/// changes. With no budget, an invitation to create one; when the read
/// fails, the error state with Try again (never the invitation, which
/// would make a second budget).
class BudgetTabScreen extends StatefulWidget {
  /// Inside Plan, whose app bar heads it: no app bar of its own.
  final bool embedded;

  const BudgetTabScreen({super.key, this.embedded = false});

  @override
  State<BudgetTabScreen> createState() => _BudgetTabScreenState();
}

class _BudgetTabScreenState extends State<BudgetTabScreen> {
  late final ManageBudgetUseCase _manageBudget = getIt<ManageBudgetUseCase>();
  StreamSubscription<void>? _budgetSubscription;
  String? _activeId;
  bool _loading = true;

  /// The last read failed.
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
    _budgetSubscription = RefreshBuses.budgets.changes.listen((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _budgetSubscription?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    String? id;
    var failed = false;
    try {
      id = await _manageBudget.activeBudgetId();
    } catch (e) {
      debugPrint('[error] Reading the active budget: $e');
      failed = true;
    }
    if (!mounted) return;
    setState(() {
      // A failed refresh keeps the budget on screen.
      if (!failed) _activeId = id;
      _failed = failed && _activeId == null;
      _loading = false;
    });
  }

  void _retry() {
    setState(() => _loading = true);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final id = _activeId;
    if (_loading) {
      return const Scaffold(
        body: FormSkeleton(key: ValueKey('loading'), rows: 4),
      );
    }
    if (id == null && _failed) {
      return Scaffold(
        appBar: widget.embedded
            ? null
            : AppBar(title: Text(context.l10n.commonBudget)),
        body: ErrorState(
          key: const ValueKey('budgetTabError'),
          title: context.l10n.budgetSelectorFailed,
          message: context.l10n.budgetTabLoadFailedMessage,
          onRetry: _retry,
        ),
      );
    }
    if (id == null) {
      return Scaffold(
        appBar: widget.embedded
            ? null
            : AppBar(title: Text(context.l10n.commonBudget)),
        body: EmptyState(
          icon: Icons.account_balance_wallet_outlined,
          title: context.l10n.budgetTabEmptyTitle,
          message: context.l10n.budgetTabEmptyMessage,
          actionLabel: context.l10n.budgetFormCreate,
          actionIcon: Icons.add_rounded,
          onAction: () => context.pushUnique('/app/budgets/create'),
        ),
      );
    }
    // Keyed by budget, so a switch builds the new budget's screen.
    return AppStateSwitcher(
      child: BudgetDetailsScreen(
        key: ValueKey('budget_tab_$id'),
        budgetId: id,
        asTab: true,
      ),
    );
  }
}
