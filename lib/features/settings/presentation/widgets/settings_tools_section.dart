import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../budget/domain/repository/budget_repository.dart';
import '../../../currency_converter/presentation/bloc/currency_converter_bloc.dart';
import '../../../currency_converter/presentation/widgets/convert_sheet.dart';
import '../../../widgets/home_widget_shortcut.dart';
import 'settings_section.dart';
import 'settings_tile.dart';
import '../../../../l10n/l10n.dart';

/// Reads the active budget's currency; null without a budget.
typedef BudgetCurrencyReader = Future<String?> Function();

/// Settings → Tools: what this phone can do beyond the budget. "Convert a
/// price" opens the converter's sheet (the same as Spending's Convert and
/// a long press on +), and the home-screen widget says whether it is on
/// the home screen and adds it when it isn't.
///
/// A started `CurrencyConverterBloc` above it lets the convert row say the
/// currency last used; without one the sheet makes its own.
class SettingsToolsSection extends StatefulWidget {
  final HomeWidgetShortcut widgetShortcut;

  /// Null reads the active budget from the app's repository.
  final BudgetCurrencyReader? budgetCurrency;

  const SettingsToolsSection({
    super.key,
    this.widgetShortcut = const HomeWidgetShortcut(),
    this.budgetCurrency,
  });

  /// "Now", for the rate's time; tests pin it.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  @override
  State<SettingsToolsSection> createState() => _SettingsToolsSectionState();
}

class _SettingsToolsSectionState extends State<SettingsToolsSection> {
  /// Null until the first answer.
  bool? _widgetAdded;
  bool _canPin = false;
  String? _budgetCurrency;

  late final AppLifecycleListener _lifecycle;
  StreamSubscription<void>? _budgets;

  @override
  void initState() {
    super.initState();
    // A pin request returns before the person answers, and a widget can be
    // added or removed from the launcher: read the state again on return.
    _lifecycle = AppLifecycleListener(onResume: _readWidget);
    _budgets = RefreshBuses.budgets.changes.listen((_) => _readBudget());
    _readWidget();
    _readBudget();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _budgets?.cancel();
    super.dispose();
  }

  Future<void> _readWidget() async {
    final added = await widget.widgetShortcut.isAdded();
    final canPin = added ? _canPin : await widget.widgetShortcut.canPin();
    if (!mounted) return;
    setState(() {
      _widgetAdded = added;
      _canPin = canPin;
    });
  }

  Future<void> _readBudget() async {
    String? code;
    try {
      code = await (widget.budgetCurrency ?? _activeBudgetCurrency)();
    } catch (_) {
      code = null;
    }
    if (mounted && code != _budgetCurrency) {
      setState(() => _budgetCurrency = code);
    }
  }

  static Future<String?> _activeBudgetCurrency() async {
    final repository = getIt<BudgetRepository>();
    final id = await repository.getActiveBudgetId();
    if (id == null) return null;
    final budget = await repository.getBudgetById(id);
    return budget == null || budget.isArchived ? null : budget.currency;
  }

  Future<void> _addWidget() async {
    if (_canPin) {
      await widget.widgetShortcut.requestPin();
      return;
    }
    await AppBottomSheet.show<void>(
      context: context,
      builder: (_) => const _WidgetStepsSheet(),
    );
  }

  Widget _convertRow(CurrencyConverterBloc? bloc, CurrencyConverterState? s) {
    return SettingsTile(
      key: const Key('settingsConvert'),
      icon: Icons.currency_exchange_rounded,
      title: ConvertSheet.title,
      state: s != null && s.isRestored
          ? context.l10n.settingsConvertLastUsed(
              ConvertSheet.nameInText(s.source.name),
            )
          : null,
      subtitle: context.l10n.settingsConvertSub,
      trailing: const Icon(Icons.chevron_right),
      onTap: () => ConvertSheet.show(
        context,
        bloc: bloc,
        budgetCurrency: () async => _budgetCurrency,
        clock: SettingsToolsSection.clock,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final converter = context.read<CurrencyConverterBloc?>();
    final added = _widgetAdded ?? false;
    return SettingsSection(
      title: context.l10n.settingsTools,
      children: [
        if (converter == null)
          _convertRow(null, null)
        else
          BlocBuilder<CurrencyConverterBloc, CurrencyConverterState>(
            bloc: converter,
            buildWhen: (a, b) =>
                a.isRestored != b.isRestored || a.source.name != b.source.name,
            builder: (context, s) => _convertRow(converter, s),
          ),
        SettingsTile(
          key: const Key('settingsWidget'),
          icon: Icons.widgets_outlined,
          title: context.l10n.settingsWidget,
          state: _widgetAdded == null
              ? null
              : added
              ? context.l10n.settingsWidgetAdded
              : context.l10n.settingsWidgetNotAdded,
          subtitle: context.l10n.settingsWidgetSub,
          trailing: added || _widgetAdded == null
              ? null
              : const Icon(Icons.chevron_right),
          onTap: added || _widgetAdded == null ? null : _addWidget,
        ),
      ],
    );
  }
}

/// How to add the widget where the launcher can't do it for us (iPhone,
/// older Android launchers).
class _WidgetStepsSheet extends StatelessWidget {
  const _WidgetStepsSheet();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: AppSheetHeader(
        title: context.l10n.settingsWidgetStepsTitle,
        subtitle: context.l10n.settingsWidgetSteps,
      ),
    );
  }
}
