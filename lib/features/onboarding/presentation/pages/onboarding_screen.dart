import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/dates/calendar_dates.dart';
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_snack.dart';
import '../bloc/onboarding_bloc.dart';
import '../bloc/onboarding_event.dart';
import '../bloc/onboarding_state.dart';
import '../widgets/budget_date_step_widget.dart';
import '../widgets/budget_name_step_widget.dart';
import '../widgets/budget_step_widget.dart';
import '../widgets/confirmation_step_widget.dart';
import '../widgets/currency_step_widget.dart';
import '../widgets/welcome_step_widget.dart';
import '../../../../core/currency/money_input.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_event.dart';
import '../../../settings/presentation/widgets/restore_backup_flow.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    final countryCode = locale?.countryCode;

    return BlocProvider<OnboardingBloc>(
      create: (context) =>
          getIt<OnboardingBloc>()
            ..add(OnboardingInitEvent(localeCountryCode: countryCode)),
      child: const _OnboardingView(),
    );
  }
}

class _OnboardingView extends StatefulWidget {
  const _OnboardingView();

  @override
  State<_OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<_OnboardingView> {
  final PageController _pageController = PageController();
  static const int _totalSteps = 7;

  /// The page on screen once it has stopped sliding, or -1 mid-slide. A
  /// step's field takes focus only then: focusing as the page slides in
  /// opens the keyboard and resizes the screen during the transition.
  int _settledPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// Steps by [delta] pages. Under reduced motion the page jumps: a zero
  /// duration animation asserts in the scroll engine.
  void _goBy(int delta) {
    final current = (_pageController.page ?? 0).round();
    final target = (current + delta).clamp(0, _totalSteps - 1);
    if (target == current) return;
    if (AppMotion.isReduced(context)) {
      _pageController.jumpToPage(target);
      setState(() => _settledPage = target);
      return;
    }
    setState(() => _settledPage = -1);
    _pageController
        .animateToPage(
          target,
          duration: AppMotion.medium,
          curve: AppMotion.emphasizedCurve,
        )
        .whenComplete(() {
          // An interrupted slide completes too; only the page that
          // actually came to rest counts.
          if (!mounted || _pageController.page != target.toDouble()) return;
          setState(() => _settledPage = target);
        });
  }

  void _nextPage() => _goBy(1);

  /// A returning user restores their backup instead of making a budget;
  /// Restore runs exactly as in Settings, then onboarding ends.
  bool _restoring = false;

  Future<void> _restoreBackup() async {
    final messenger = ScaffoldMessenger.of(context);
    void show(String message) => AppSnack.showOn(messenger, message);

    final settings = getIt<SettingsBloc>();
    try {
      final path = await RestoreBackupFlow.pickAndConfirm(
        context,
        preview: settings.restoreDataUseCase.preview,
        onRefused: show,
      );
      if (path == null || !mounted) return;
      setState(() => _restoring = true);
      settings.add(SettingsRestoreEvent(path));
      final done = await settings.stream.firstWhere((s) => !s.isBusy);
      if (!mounted) return;
      if (done.errorMessage case final error?) {
        show(error);
        return;
      }
      context.read<OnboardingBloc>().add(const OnboardingRestoredEvent());
    } finally {
      await settings.close();
      if (mounted) setState(() => _restoring = false);
    }
  }

  void _previousPage() => _goBy(-1);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocConsumer<OnboardingBloc, OnboardingState>(
      // Only status transitions matter here; a failure stays in state, so
      // without this every later emit (e.g. changing page) re-showed the
      // same error SnackBar.
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == OnboardingStatus.success) {
          AppHaptics.confirm();
          context.go(AppRouter.homePath);
        } else if (state.status == OnboardingStatus.failure &&
            state.errorMessage != null) {
          AppSnack.show(context, state.errorMessage!);
        }
      },
      builder: (context, state) {
        final bloc = context.read<OnboardingBloc>();
        final step = state.currentPageIndex + 1;

        // System back moves one step back instead of leaving onboarding,
        // and does nothing while the budget is being created or a backup
        // restored (the on-screen Back rests then too).
        final busy = state.status == OnboardingStatus.loading || _restoring;
        return PopScope(
          canPop: state.currentPageIndex == 0 && !busy,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !busy) _previousPage();
          },
          child: Scaffold(
            body: AppPageBody(
              // The whole flow keeps to the content width on a tablet.
              padding: EdgeInsets.zero,
              builder: (context, padding) => SafeArea(
                minimum: padding,
                child: Column(
                  children: [
                    const SizedBox(height: AppSpacing.sm),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              label: 'Step $step of $_totalSteps',
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(end: step / _totalSteps),
                                duration: AppMotion.respectReducedMotion(
                                  context,
                                  AppMotion.medium,
                                ),
                                curve: AppMotion.standardCurve,
                                builder: (context, value, _) => ClipRRect(
                                  borderRadius: AppSpacing.borderRadiusFull,
                                  child: LinearProgressIndicator(
                                    value: value,
                                    minHeight: AppSizes.progressSm,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.smd),
                          ExcludeSemantics(
                            child: Text(
                              '$step / $_totalSteps',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        physics: const NeverScrollableScrollPhysics(),
                        onPageChanged: (index) {
                          bloc.add(OnboardingPageChangedEvent(index));
                        },
                        children: [
                          WelcomeStepWidget(
                            onContinue: _nextPage,
                            onRestore: _restoreBackup,
                            isRestoring: _restoring,
                          ),
                          BudgetNameStepWidget(
                            active: _settledPage == 1,
                            initialValue: state.budgetNameInput,
                            errorMessage: state.nameValidationError,
                            onChanged: (val) =>
                                bloc.add(OnboardingBudgetNameChangedEvent(val)),
                            onContinue: _nextPage,
                            onBack: _previousPage,
                          ),
                          // Currency first, so the amount step shows its symbol
                          // and decimals.
                          CurrencyStepWidget(
                            selectedCurrency: state.selectedCurrency,
                            onSelected: (curr) => bloc.add(
                              OnboardingCurrencySelectedEvent(
                                code: curr.code,
                                symbol: curr.symbol,
                              ),
                            ),
                            onContinue: _nextPage,
                            onBack: _previousPage,
                          ),
                          BudgetStepWidget(
                            active: _settledPage == 3,
                            initialValue: state.monthlyBudgetInput,
                            currencySymbol: state.selectedCurrency.symbol,
                            currencyCode: state.selectedCurrency.code,
                            byDay: state.amountByDay,
                            days: state.periodDays,
                            onModeChanged: (byDay) => context
                                .read<OnboardingBloc>()
                                .add(OnboardingAmountModeChangedEvent(byDay)),
                            maxDecimals: MoneyInput.maxDecimals(
                              state.selectedCurrency.code,
                            ),
                            errorMessage: state.budgetValidationError,
                            onChanged: (val) => bloc.add(
                              OnboardingBudgetInputChangedEvent(val),
                            ),
                            onContinue: _nextPage,
                            onBack: _previousPage,
                          ),
                          BudgetDateStepWidget(
                            title: 'When does your budget start?',
                            subtitle: 'Any date works. It defaults to today.',
                            dateLabel: 'Start date',
                            date: state.startDate,
                            onDateChanged: (d) =>
                                bloc.add(OnboardingStartDateChangedEvent(d)),
                            onContinue: _nextPage,
                            onBack: _previousPage,
                          ),
                          BudgetDateStepWidget(
                            title: 'When does your budget end?',
                            subtitle:
                                'A budget can span days, weeks, months or a '
                                "year. Today's Safe Spending is worked out from "
                                'the days left until this date.',
                            dateLabel: 'End date',
                            date: state.endDate,
                            firstDate: state.startDate.addDays(1),
                            errorMessage: state.dateValidationError,
                            onDateChanged: (d) =>
                                bloc.add(OnboardingEndDateChangedEvent(d)),
                            onContinue: _nextPage,
                            onBack: _previousPage,
                          ),
                          ConfirmationStepWidget(
                            state: state,
                            onCreateBudget: () =>
                                bloc.add(const OnboardingSubmittedEvent()),
                            onBack: _previousPage,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
