import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/platform/phone_settings.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/line_tokens.dart';
import '../../../../core/theme/line_type.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../budget/domain/repository/budget_repository.dart';
import '../../../currency_converter/presentation/bloc/currency_converter_bloc.dart';
import '../../../currency_converter/presentation/widgets/convert_sheet.dart';
import '../../../settings/presentation/bloc/settings_bloc.dart';
import '../../../settings/presentation/bloc/settings_event.dart';
import '../../../settings/presentation/bloc/settings_state.dart';
import '../../../settings/presentation/widgets/data_file_flows.dart';
import '../../../widgets/home_widget_shortcut.dart';
import 'plan_screen.dart';

/// Reads the active budget's currency; null without a budget.
typedef BudgetCurrencyReader = Future<String?> Function();

/// Plan's Tools tab: what this phone can do beyond the budget ("Convert a
/// price", which opens the converter sheet, the home-screen widget, app
/// lock, backup and export), each with its state in words and one action.
///
/// Needs a `CurrencyConverterBloc` (started) and a `SettingsBloc` (loaded)
/// above it; Plan provides both.
class ToolsTabScreen extends StatefulWidget {
  final HomeWidgetShortcut widgetShortcut;

  /// Null reads the active budget from the app's repository.
  final BudgetCurrencyReader? budgetCurrency;

  const ToolsTabScreen({
    super.key,
    this.widgetShortcut = const HomeWidgetShortcut(),
    this.budgetCurrency,
  });

  /// "Now", for the rate's time and the last backup; tests pin it.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  @override
  State<ToolsTabScreen> createState() => _ToolsTabScreenState();
}

class _ToolsTabScreenState extends State<ToolsTabScreen> {
  /// Null until the first answer.
  bool? _widgetAdded;
  bool _canPin = false;
  String? _budgetCurrency;

  late final AppLifecycleListener _lifecycle;
  StreamSubscription<void>? _budgets;

  /// Plan's "Settings closed" ([PlanSettingsClosed]); null outside Plan.
  Listenable? _settingsClosed;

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
  void didChangeDependencies() {
    super.didChangeDependencies();
    final closed = PlanSettingsClosed.maybeOf(context);
    if (closed == _settingsClosed) return;
    _settingsClosed?.removeListener(_reloadSettings);
    _settingsClosed = closed?..addListener(_reloadSettings);
  }

  @override
  void dispose() {
    _settingsClosed?.removeListener(_reloadSettings);
    _lifecycle.dispose();
    _budgets?.cancel();
    super.dispose();
  }

  /// Settings has its own copy: read the lock and backup state again.
  void _reloadSettings() {
    if (mounted) context.read<SettingsBloc>().add(const SettingsLoadEvent());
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

  Future<void> _openSettings() async {
    await context.pushUnique(AppRouter.settingsPath);
    _reloadSettings();
  }

  void _onSettingsMessage(BuildContext context, SettingsState state) {
    final bloc = context.read<SettingsBloc>();
    final message = state.errorMessage ?? state.infoMessage;
    if (message == null) return;
    AppSnack.showOn(ScaffoldMessenger.of(context), message);
    bloc.add(const SettingsClearMessageEvent());
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SettingsBloc, SettingsState>(
      listenWhen: (a, b) =>
          (b.errorMessage != null && a.errorMessage != b.errorMessage) ||
          (b.infoMessage != null && a.infoMessage != b.infoMessage),
      listener: _onSettingsMessage,
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: AppPageBody(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          builder: (context, padding) => ListView(
            key: const Key('toolsTab'),
            padding: padding,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              const _Heading('On this phone'),
              const SizedBox(height: 8),
              _convertRow(),
              _widgetRow(),
              BlocBuilder<SettingsBloc, SettingsState>(
                buildWhen: (a, b) =>
                    a.settings.biometricEnabled !=
                        b.settings.biometricEnabled ||
                    a.isBiometricBusy != b.isBiometricBusy ||
                    a.biometricMessage != b.biometricMessage ||
                    a.isBusy != b.isBusy ||
                    a.lastBackupAt != b.lastBackupAt,
                builder: (context, state) {
                  final bloc = context.read<SettingsBloc>();
                  return Column(
                    children: [
                      _lockRow(state, bloc),
                      _backupRow(state, bloc),
                      Builder(
                        builder: (rowContext) => ToolRow(
                          key: const Key('toolsExport'),
                          icon: Icons.upload_outlined,
                          title: 'Export',
                          state: 'Spreadsheet or data file',
                          onTap: state.isBusy
                              ? null
                              : () => DataFileFlows.export(rowContext, bloc),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "Convert a price": the one way into the converter from Plan; it
  /// opens the same sheet as Activity's Convert pill.
  Widget _convertRow() {
    return BlocBuilder<CurrencyConverterBloc, CurrencyConverterState>(
      buildWhen: (a, b) =>
          a.isRestored != b.isRestored || a.source.name != b.source.name,
      builder: (context, state) => ToolRow(
        key: const Key('toolsConvert'),
        icon: Icons.currency_exchange_rounded,
        title: ConvertSheet.title,
        state: state.isRestored
            ? 'Any currency. Last used: '
                  '${ConvertSheet.nameInText(state.source.name)}.'
            : 'Any currency.',
        action: LineOutlineButton(
          key: const Key('toolsConvertOpen'),
          label: 'Convert',
          onPressed: () => ConvertSheet.show(
            context,
            bloc: context.read<CurrencyConverterBloc>(),
            budgetCurrency: () async => _budgetCurrency,
            clock: ToolsTabScreen.clock,
          ),
        ),
      ),
    );
  }

  Widget _widgetRow() {
    final added = _widgetAdded ?? false;
    return ToolRow(
      key: const Key('toolsWidget'),
      icon: Icons.widgets_outlined,
      title: 'Home-screen widget',
      state: added
          ? 'On your home screen'
          : "Not added. Today's amount without opening Monivo.",
      spokenState: added ? 'on your home screen' : 'not added',
      action: added || _widgetAdded == null
          ? null
          : LineOutlineButton(
              key: const Key('toolsAddWidget'),
              label: 'Add widget',
              onPressed: _addWidget,
            ),
    );
  }

  Widget _lockRow(SettingsState state, SettingsBloc bloc) {
    const title = 'App lock';
    if (state.settings.biometricEnabled) {
      return ToolRow(
        key: const Key('toolsLock'),
        icon: Icons.lock_outline_rounded,
        title: title,
        state: 'On',
        onTap: _openSettings,
      );
    }
    final noLock = state.biometricMessage == SettingsBloc.noScreenLockMessage;
    final String line;
    if (state.isBiometricBusy) {
      line = 'Authenticating…';
    } else if (noLock) {
      line = [state.biometricMessage!, ?PhoneSettings.screenLockHint].join(' ');
    } else if (state.biometricMessage != null) {
      line = state.biometricMessage!;
    } else {
      line = 'Off. Fingerprint, face or screen lock.';
    }
    return ToolRow(
      key: const Key('toolsLock'),
      icon: Icons.lock_outline_rounded,
      title: title,
      state: line,
      spokenState: noLock ? line : 'off',
      actionBelow: noLock,
      action: noLock
          ? LineOutlineButton(
              key: const Key('toolsSetUpScreenLock'),
              label: PhoneSettings.screenLockLabel,
              onPressed: () async {
                // Back from the phone's settings, the row reads again and
                // gets its Turn on back once there is a lock.
                await PhoneSettings.open(PhoneSettingsPage.screenLock);
                if (mounted) bloc.add(const SettingsRecheckLockEvent());
              },
            )
          : LineOutlineButton(
              key: const Key('toolsTurnOnLock'),
              label: 'Turn on',
              onPressed: state.isBiometricBusy
                  ? null
                  : () => bloc.add(const SettingsUpdateBiometricEvent(true)),
            ),
    );
  }

  Widget _backupRow(SettingsState state, SettingsBloc bloc) {
    final at = state.lastBackupAt;
    final line = at == null
        ? 'Never backed up. One file you keep.'
        : 'Last backed up '
              '${AppDates.weekday(at, now: ToolsTabScreen.clock())}';
    return ToolRow(
      key: const Key('toolsBackup'),
      icon: Icons.cloud_upload_outlined,
      title: 'Back up',
      state: line,
      spokenState: at == null ? 'never backed up' : line,
      action: Builder(
        builder: (rowContext) => LineOutlineButton(
          key: const Key('toolsBackUp'),
          label: 'Back up',
          onPressed: state.isBusy
              ? null
              : () => DataFileFlows.backUp(rowContext, bloc),
        ),
      ),
    );
  }
}

/// A section heading: 20 / 700, a header to screen readers.
class _Heading extends StatelessWidget {
  final String text;

  const _Heading(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: LineType.sheetTitle.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

/// One hairline row of "On this phone": an icon, the feature and its state
/// in words, then one [action] (or a chevron when the whole row opens
/// something, [onTap]). At large text the action moves under the words.
///
/// It reads as one sentence, "App lock, off", and then its button; the icon
/// says nothing.
class ToolRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String state;

  /// The state as spoken after the title; defaults to [state].
  final String? spokenState;
  final Widget? action;
  final VoidCallback? onTap;

  /// Puts [action] under the words, as at large text, for a long label
  /// beside a long line.
  final bool actionBelow;

  const ToolRow({
    super.key,
    required this.icon,
    required this.title,
    required this.state,
    this.spokenState,
    this.action,
    this.onTap,
    this.actionBelow = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final line = context.line;
    final stacked =
        actionBelow || MediaQuery.textScalerOf(context).scale(1) > 1.3;

    final words = Semantics(
      label: '$title, ${spokenState ?? state}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: LineType.rowTitle.copyWith(
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          Text(state, style: LineType.meta.copyWith(color: muted)),
        ],
      ),
    );
    final trailing =
        action ??
        (onTap == null
            ? null
            : Icon(Icons.chevron_right_rounded, size: 18, color: muted));
    final iconBox = ExcludeSemantics(
      child: SizedBox(width: 24, child: Icon(icon, size: 22, color: ink)),
    );

    final Widget content = stacked
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  iconBox,
                  const SizedBox(width: 14),
                  Expanded(child: words),
                ],
              ),
              if (trailing != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 38, top: 8),
                  child: trailing,
                ),
            ],
          )
        : Row(
            children: [
              iconBox,
              const SizedBox(width: 14),
              Expanded(child: words),
              if (trailing != null) ...[const SizedBox(width: 14), trailing],
            ],
          );

    final body = DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: line.hair)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: content,
        ),
      ),
    );
    // Each row is its own node, so neighbours never merge into one.
    if (onTap == null || action != null) {
      return Semantics(container: true, child: body);
    }
    return Semantics(
      container: true,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: line.raised,
          child: body,
        ),
      ),
    );
  }
}

/// How to add the widget where the launcher can't do it for us (iPhone,
/// older Android launchers).
class _WidgetStepsSheet extends StatelessWidget {
  const _WidgetStepsSheet();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 24),
      child: AppSheetHeader(
        title: 'Add the widget',
        subtitle:
            'Touch and hold your home screen, tap Add widget (iPhone: +), '
            'find Monivo.',
      ),
    );
  }
}
