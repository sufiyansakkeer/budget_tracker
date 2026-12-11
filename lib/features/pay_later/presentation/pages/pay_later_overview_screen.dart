import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_motion.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../expenses/domain/entities/expense_category.dart';
import '../../../expenses/domain/entities/expense_failure.dart';
import '../../../expenses/domain/usecases/get_categories_usecase.dart';
import '../../domain/usecases/tab_payment_usecase.dart';
import '../widgets/settle_up.dart';
import '../widgets/tab_branch_line.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_tone.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_disclosure.dart';
import '../../../../core/widgets/app_list.dart';
import '../../../../core/widgets/app_notice.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../domain/entities/pay_later_overview.dart';
import '../../domain/entities/tab_ledger.dart';
import '../bloc/pay_later_overview_bloc.dart';
import '../bloc/pay_later_overview_event.dart';
import '../bloc/pay_later_overview_state.dart';
import '../widgets/tab_tile.dart';

/// Plan → Pay later (spec §3.6): what is owed in each currency and this
/// month's activity, then every tab on one line, each branching off to its
/// settle-up ([TabBranchLine]), ending at "New tab". Archived tabs with
/// nothing owed fold away under the line. No charts: the spec has none, and
/// "Added and paid" would say this month's figures a second time.
///
/// No floating button: a screen has one filled action (the + in the dock),
/// so "Settle up" and "New tab" are outline buttons on the line.
class PayLaterOverviewScreen extends StatefulWidget {
  /// Inside Plan, whose app bar heads it: no app bar of its own.
  final bool embedded;

  const PayLaterOverviewScreen({super.key, this.embedded = false});

  @override
  State<PayLaterOverviewScreen> createState() => _PayLaterOverviewScreenState();
}

class _PayLaterOverviewScreenState extends State<PayLaterOverviewScreen> {
  /// Expense categories, to say what each purchase was; empty until (or
  /// unless) they load.
  Map<String, ExpenseCategory> _categories = const {};

  /// Tabs whose whole amount has just been paid, while their branch ticks
  /// ([SettleUp]); each leaves once the overview shows it owing nothing.
  Set<String> _settling = const {};

  /// Tabs in [_settling] whose payment is recorded: each leaves with the
  /// next overview, settled or not (a purchase may have landed meanwhile,
  /// or Undo come quickly), so its rows and button show the ledger again.
  Set<String> _recorded = const {};

  @override
  void initState() {
    super.initState();
    context.read<PayLaterOverviewBloc>().add(const PayLaterOverviewStarted());
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    if (!getIt.isRegistered<GetCategoriesUseCase>()) return;
    try {
      final result = await getIt<GetCategoriesUseCase>()();
      if (!mounted) return;
      switch (result) {
        case ExpenseSuccess(:final data):
          setState(() => _categories = {for (final c in data) c.id: c});
        case ExpenseError(:final failure):
          debugPrint('[error] Loading categories for tabs: ${failure.message}');
      }
    } catch (e) {
      debugPrint('[error] Loading categories for tabs: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PayLaterOverviewBloc, PayLaterOverviewState>(
      listenWhen: (a, b) => a.overview != b.overview && _settling.isNotEmpty,
      listener: (context, state) {
        final tabs = state.overview?.tabs ?? const <TabLedger>[];
        final still = {
          for (final l in tabs)
            if (_settling.contains(l.tab.id) &&
                !_recorded.contains(l.tab.id) &&
                !SettleUp.isSettled(l))
              l.tab.id,
        };
        // The payment is in: the branch now draws it from the ledger.
        if (still.length != _settling.length) {
          setState(() {
            _settling = still;
            _recorded = _recorded.intersection(still);
          });
        }
      },
      builder: (context, state) {
        final overview = state.overview;
        final Widget body;
        if (overview == null) {
          body = state.status == PayLaterOverviewStatus.error
              ? _LoadError(
                  key: const ValueKey('error'),
                  message:
                      state.errorMessage ??
                      PayLaterOverviewBloc.loadFailedMessage,
                )
              : const _OverviewSkeleton(key: ValueKey('loading'));
        } else if (overview.isEmpty) {
          body = EmptyState(
            key: const ValueKey('empty'),
            // The place that lets you pay later: Pay later's own mark, not
            // Bills' due date.
            icon: Icons.storefront_rounded,
            title: 'No tabs yet',
            message:
                'A tab keeps track of what you owe a place that lets you pay '
                'later, like a cafeteria or a corner shop.',
            actionLabel: 'Create a tab',
            actionIcon: Icons.add_rounded,
            onAction: () => _newTab(context),
            // Inside Plan the dock's + stays the one filled action.
          );
        } else {
          body = KeyedSubtree(
            key: const ValueKey('content'),
            child: _content(context, state, overview),
          );
        }
        return Scaffold(
          appBar: widget.embedded
              ? null
              : AppBar(title: const Text('Pay later')),
          body: AppStateSwitcher(child: body),
        );
      },
    );
  }

  Widget _content(
    BuildContext context,
    PayLaterOverviewState state,
    PayLaterOverview overview,
  ) {
    final listed = [
      for (final l in overview.tabs)
        if (!l.tab.isArchived || PayLaterOverview.hasBalance(l)) l,
    ];
    final archived = [
      for (final l in overview.tabs)
        if (l.tab.isArchived && !PayLaterOverview.hasBalance(l)) l,
    ];
    final archivedOwing = [
      for (final l in listed)
        if (l.tab.isArchived && l.owed > 0) l.tab.name,
    ];
    final archivedInCredit = [
      for (final l in listed)
        if (l.tab.isArchived && l.owed <= 0 && l.credit > 0) l.tab.name,
    ];
    final several = overview.totals.length > 1;
    var index = 0;

    return AppPageBody(
      builder: (context, padding) => ListView(
        padding: padding,
        children: [
          for (final totals in overview.totals)
            FadeSlideIn(
              index: index++,
              child: PayLaterHeadline(
                totals: totals,
                owingTabs: overview.tabs
                    .where(
                      (l) => l.tab.currency == totals.currency && l.owed > 0,
                    )
                    .length,
                today: overview.today,
                several: several,
              ),
            ),
          if (archivedOwing.isNotEmpty || archivedInCredit.isNotEmpty) ...[
            AppNotice(
              tone: AppTone.caution,
              icon: Icons.inventory_2_outlined,
              title: 'Archived, has a balance',
              message: _archivedMessage(archivedOwing, archivedInCredit),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          FadeSlideIn(
            index: index++,
            child: TabBranchLine(
              tabs: listed,
              today: overview.today,
              categoryNames: {for (final c in _categories.values) c.id: c.name},
              onOpenTab: (l) => _openTab(context, l.tab.id),
              onSettleUp: (l) => _settleUp(context, l, overview.today),
              onNewTab: () => _newTab(context),
              settling: _settling,
            ),
          ),
          if (archived.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            AppDisclosure(
              title: 'Archived tabs',
              summary: archived.length == 1
                  ? '1 tab with nothing owed'
                  : '${archived.length} tabs with nothing owed',
              child: AppGroupedList(
                dividerIndent: AppSizes.avatarSm + AppSpacing.md,
                children: [for (final l in archived) _tile(context, l)],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, TabLedger ledger) => KeyedSubtree(
    key: Key('payLaterTab_${ledger.tab.id}'),
    child: TabTile(
      ledger: ledger,
      onTap: () => _openTab(context, ledger.tab.id),
    ),
  );

  // ── Navigation ─────────────────────────────────────────────────────────

  void _newTab(BuildContext context) =>
      context.pushUnique('${AppRouter.payLaterPath}/new');

  void _openTab(BuildContext context, String tabId) =>
      context.pushUnique('${AppRouter.payLaterPath}/$tabId');

  /// "Settle up ₹1,240" (the spec): one tap pays the whole amount today,
  /// the branch ticks and settles, and Undo is offered ([SettleUp]). Where
  /// payments can't be recorded from here, the tab's own screen, which can.
  Future<void> _settleUp(
    BuildContext context,
    TabLedger ledger,
    DateTime today,
  ) async {
    if (_settling.contains(ledger.tab.id)) return;
    if (!getIt.isRegistered<TabPaymentUseCase>()) {
      _openTab(context, ledger.tab.id);
      return;
    }
    final rows = TabBranchLine.rows(
      ledger,
      today: today,
      categoryNames: {for (final c in _categories.values) c.id: c.name},
    );
    // The ticks start with the tap; a second tap does nothing.
    setState(() => _settling = {..._settling, ledger.tab.id});
    final settled = await SettleUp.settle(
      messenger: ScaffoldMessenger.of(context),
      payments: getIt<TabPaymentUseCase>(),
      ledger: ledger,
      today: today,
      rows: rows,
      reduced: AppMotion.isReduced(context),
    );
    if (!mounted) return;
    if (settled) {
      _recorded = {..._recorded, ledger.tab.id};
    } else {
      setState(() => _settling = {..._settling}..remove(ledger.tab.id));
    }
  }

  /// Owing tabs count in the totals; tabs only in credit don't (the totals
  /// hold what is owed), so each group gets its own true sentence.
  static String _archivedMessage(List<String> owing, List<String> inCredit) {
    final one = owing.length == 1;
    return [
      if (owing.isNotEmpty)
        '${_names(owing)} ${one ? 'is' : 'are'} archived but still '
            '${one ? 'owes' : 'owe'} money. ${one ? 'It counts' : 'They count'} '
            'in your totals until settled.',
      if (inCredit.isNotEmpty)
        inCredit.length == 1
            ? '${inCredit.single} is archived but holds credit, so it stays '
                  'listed here.'
            : '${_names(inCredit)} are archived but hold credit, so they '
                  'stay listed here.',
    ].join(' ');
  }

  static String _names(List<String> names) => switch (names.length) {
    1 => names.single,
    2 => '${names[0]} and ${names[1]}',
    _ => '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}',
  };
}

/// The first load failed: a real error, with a way to try again.
class _LoadError extends StatelessWidget {
  final String message;

  const _LoadError({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: AppSpacing.pagePadding,
      children: [
        StatusCard(
          color: theme.colorScheme.error,
          icon: Icons.error_outline_rounded,
          title: "Couldn't load your tabs.",
          message: message,
          trailing: TextButton(
            onPressed: () => context.read<PayLaterOverviewBloc>().add(
              const PayLaterOverviewStarted(),
            ),
            child: const Text('Try again'),
          ),
        ),
      ],
    );
  }
}

class _OverviewSkeleton extends StatelessWidget {
  const _OverviewSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Shimmer(
      semanticsLabel: 'Loading your tabs',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: AppSpacing.pagePadding,
        children: [
          const SkeletonBox(height: 140, radius: AppSpacing.radiusLg),
          const SizedBox(height: AppSpacing.lg),
          SkeletonText(style: theme.textTheme.titleMedium, width: 120),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < 3; i++)
            const SkeletonListTile(leadingSize: AppSizes.avatarSm),
        ],
      ),
    );
  }
}
