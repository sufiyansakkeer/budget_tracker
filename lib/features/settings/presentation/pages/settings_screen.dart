import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_motion.dart';
import '../../../../core/currency/currency_formatter.dart';
import '../../../../core/currency/currency_provider.dart';
import '../../../../core/di/injection.dart' as di;
import '../../../../core/feedback/app_haptics.dart';
import '../../../../core/theme/app_colors_extension.dart';
import '../../../../core/dates/date_range_format.dart';
import '../../../../core/widgets/app_page_body.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/app_state_switcher.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../app_update/presentation/bloc/app_update_bloc.dart';
import '../../../expenses/domain/entities/expense_category.dart';
import '../../../expenses/domain/entities/expense_failure.dart';
import '../../../expenses/domain/usecases/get_categories_usecase.dart';
import '../../../expenses/domain/entities/expense_entity.dart';
import '../../../expenses/domain/usecases/get_expense_by_id_usecase.dart';
import '../../../expenses/domain/usecases/update_expense_usecase.dart';
import '../../../expenses/presentation/widgets/move_expense_sheet.dart';
import '../../../../core/domain/services/database_integrity_service.dart';
import '../../../../core/events/refresh_bus.dart';
import '../../domain/entities/color_palette_entity.dart';
import '../../domain/entities/settings_failure.dart';
import '../../domain/entities/theme_mode_entity.dart';
import '../../domain/usecases/restore_data_usecase.dart';
import '../bloc/settings_bloc.dart';
import '../bloc/settings_event.dart';
import '../bloc/settings_state.dart';
import '../bloc/theme/theme_bloc.dart';
import '../../../../core/widgets/info_content.dart';
import '../../../../core/widgets/info_icon.dart';
import '../widgets/about_section.dart';
import '../widgets/biometric_tile.dart';
import '../widgets/currency_selector.dart';
import '../widgets/data_choice_sheet.dart';
import '../widgets/data_file_flows.dart';
import '../widgets/csv_import_sheet.dart';
import '../widgets/import_result_sheet.dart';
import '../widgets/integrity_result_sheet.dart';
import '../widgets/notification_time_tile.dart';
import '../widgets/notification_toggle.dart';
import '../widgets/reset_confirmation_dialog.dart';
import '../widgets/restore_backup_flow.dart';
import '../widgets/restore_backup_sheet.dart';
import '../widgets/settings_section.dart';
import '../widgets/settings_tile.dart';
import '../widgets/settings_tools_section.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/navigation/push_unique.dart';
import '../../../../core/platform/phone_settings.dart';
import '../../../../core/platform/system_ui_session.dart';
import '../../../../core/notifications/notification_permission_notice.dart';

/// Settings, the dock's fourth tab, in seven groups: Your data, Tools,
/// Reminders, Look and feel, Money, Privacy and About. Your data comes
/// first because it is the one thing here nobody else keeps: Back up,
/// Export all data, and Import or restore. Tools holds Convert a price and
/// the home-screen widget ([SettingsToolsSection]).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  /// Today, for the last backup's date; tests replace it.
  static DateTime Function() clock = DateTime.now;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// Set once a load has completed so reloads keep the list on screen.
  bool _loadedOnce = false;

  /// How many categories there are, for the Categories row; null until
  /// read, or when it can't be.
  int? _categoryCount;

  /// The Vibration switch.
  bool _haptics = AppHaptics.enabled;

  /// Turning Vibration on is felt once it is on; turning it off is felt
  /// before it goes.
  void _setHaptics(bool on) {
    setState(() => _haptics = on);
    AppHaptics.save(di.getIt<SharedPreferences>(), on);
    if (on) AppHaptics.toggle(true);
  }

  static const _privacy = InfoContent(
    title: 'What stays on this phone',
    whatIsThis:
        'Your budgets, expenses, bills and settings are stored only on this '
        'device, and everything works without an internet connection.',
    additionalNotes:
        '• No account is needed\n'
        '• No personal or financial data is collected or sent anywhere\n'
        '• The app makes two kinds of network request, and neither carries '
        'any of your data: each time it opens, and when you tap "Check for '
        'updates", it asks GitHub for the latest release version; the '
        'currency converter fetches exchange rates from Frankfurter',
  );

  @override
  void initState() {
    super.initState();
    context.read<SettingsBloc>().add(const SettingsLoadEvent());
    _readCategoryCount();
  }

  Future<void> _readCategoryCount() async {
    if (!di.getIt.isRegistered<GetCategoriesUseCase>()) return;
    try {
      final result = await di.getIt<GetCategoriesUseCase>()();
      if (!mounted) return;
      if (result is ExpenseSuccess<List<ExpenseCategory>>) {
        setState(() => _categoryCount = result.data.length);
      }
    } catch (e) {
      // The row still opens Categories; it only leaves out the count.
      debugPrint('[error] Reading the categories: $e');
    }
  }

  /// A spreadsheet or a data file; which one is told by the extension.
  Future<String?> _pickImportFile() async {
    // The picker takes the foreground; the session keeps the app lock from
    // treating it as leaving the app.
    final result = await SystemUiSession.run(
      () => FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'json'],
        withData: false,
      ),
    );
    return result?.files.single.path;
  }

  /// What the default currency applies to, said in the picker.
  static const _currencyScope = 'Default for new budgets and Pay later tabs';

  /// Mirrors a saved currency into [CurrencyProvider], which new budgets
  /// and tabs read. Only a saved choice reaches it: a failed save leaves
  /// the old one everywhere.
  static void _syncCurrencyProvider(SettingsState state) {
    if (!di.getIt.isRegistered<CurrencyProvider>()) return;
    final provider = di.getIt<CurrencyProvider>();
    final code = state.settings.currencyCode;
    final symbol = state.settings.currencySymbol;
    if (provider.currencyCode == code && provider.currencySymbol == symbol) {
      return;
    }
    provider.updateCurrency(code, symbol);
  }

  Future<void> _showCurrencyPicker(
    BuildContext context,
    String selectedCode,
  ) async {
    final bloc = context.read<SettingsBloc>();
    final currency = await CurrencySelector.show(
      context,
      title: 'Currency',
      subtitle: _currencyScope,
      selectedCode: selectedCode,
    );
    if (currency == null) return;
    // The provider follows once the save succeeds (see
    // [_syncCurrencyProvider]).
    bloc.add(
      SettingsUpdateCurrencyEvent(code: currency.code, symbol: currency.symbol),
    );
  }

  /// Restore runs and ends in the sheet that asked (its steps, then the
  /// phone's counts turning over); Open Today hands over to Today once the
  /// sheet has dropped.
  Future<void> _pickAndRestore(BuildContext context, SettingsBloc bloc) async {
    final outcome = await RestoreBackupFlow.pickAndRestore(
      context,
      preview: bloc.restoreDataUseCase.preview,
      restore: (path, onStage) {
        final reply = Completer<SettingsResult<RestoredData>>();
        bloc.add(SettingsRestoreEvent(path, onStage: onStage, reply: reply));
        return reply.future;
      },
      backUp: (sheetContext) =>
          DataFileFlows.backUpAndReport(sheetContext, bloc),
      lastBackupAt: bloc.state.lastBackupAt,
    );
    if (outcome != RestoreSheetOutcome.openToday || !context.mounted) return;
    // The sheet drops first, then the dock's tab change.
    if (!AppMotion.isReduced(context)) {
      await Future<void>.delayed(AppMotion.sheetExit);
    }
    if (context.mounted) GoRouter.maybeOf(context)?.go(AppRouter.homePath);
  }

  /// Opens the phone's screen-lock settings; back in Monivo, App lock
  /// reads again whether there is one.
  static Future<void> _setUpScreenLock(SettingsBloc bloc) async {
    await PhoneSettings.open(PhoneSettingsPage.screenLock);
    if (!bloc.isClosed) bloc.add(const SettingsRecheckLockEvent());
  }

  /// The records check's "Move to a budget": the Move sheet for an
  /// expense whose budget is gone, then the move itself.
  Future<bool> _moveOrphanExpense(
    BuildContext sheetContext,
    IntegrityIssue issue,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final found = await di.getIt<GetExpenseByIdUseCase>()(issue.entityId);
    if (found is! ExpenseSuccess<ExpenseEntity> || !sheetContext.mounted) {
      AppSnack.showOn(messenger, "Couldn't open this expense. Try again.");
      return false;
    }
    final expense = found.data;
    final target = await MoveExpenseSheet.show(sheetContext, expense: expense);
    if (target == null) return false;
    final saved = await di.getIt<UpdateExpenseUseCase>()(
      expense.copyWith(budgetId: target.id, updatedAt: DateTime.now()),
    );
    if (saved is! ExpenseSuccess) {
      AppSnack.showOn(messenger, "Couldn't move this expense. Try again.");
      return false;
    }
    RefreshBuses.expenses.notifyChanged();
    RefreshBuses.budgets.notifyChanged();
    return true;
  }

  Future<void> _pickAndImport(BuildContext context, SettingsBloc bloc) async {
    final path = await _pickImportFile();
    if (path == null || !context.mounted) return;
    final json = path.toLowerCase().endsWith('.json');
    if (json) {
      final confirm = await ResetConfirmationDialog.show(
        context,
        title: 'Import this data file?',
        message:
            'Its records join yours. Where both have a copy, the newer one '
            'is kept.',
        confirmLabel: 'Import',
        isDestructive: false,
      );
      if (confirm) bloc.add(SettingsImportEvent(path: path, json: true));
      return;
    }
    // A spreadsheet is read and checked first, so the sheet can say what
    // it will do before anything is written.
    final read = await bloc.importDataUseCase.previewCsv(path);
    if (!context.mounted) return;
    switch (read) {
      case SettingsError(:final failure):
        AppSnack.show(context, bloc.importErrorMessage(failure));
      case SettingsSuccess(data: final preview):
        final target = await CsvImportSheet.show(
          context,
          preview: preview,
          todayFigures: bloc.todayFigures,
        );
        if (target == null) return;
        bloc.add(
          SettingsImportEvent(
            path: path,
            json: false,
            preview: preview,
            targetBudgetId: target,
          ),
        );
    }
  }

  /// An import's ending: a data file's result sheet, or a spreadsheet's
  /// "12 expenses ₹2,140 imported" with Undo.
  Future<void> _showImportOutcome(
    BuildContext context,
    SettingsBloc bloc,
    ImportOutcome outcome,
  ) async {
    final report = outcome.report;
    final messenger = ScaffoldMessenger.of(context);
    if (ImportResultSheet.isNothing(report)) {
      AppSnack.showOn(messenger, ImportResultSheet.nothingNew);
      return;
    }
    void undo() => bloc.add(SettingsUndoImportEvent(report.addedExpenseIds));
    if (outcome.json) {
      final undone = await ImportResultSheet.show(
        context,
        report: report,
        fileName: outcome.fileName,
        todayBefore: outcome.todayBefore,
        todayAfter: outcome.todayAfter,
      );
      if (undone) undo();
      return;
    }
    final message = ImportResultSheet.csvNotice(report);
    if (!report.undoable || report.addedExpenseIds.isEmpty) {
      AppSnack.showOn(messenger, message);
      return;
    }
    AppSnack.presentUndo(
      messenger,
      key: const Key('importUndoNotice'),
      actionKey: const Key('importUndoAction'),
      message: TextSpan(
        text: message,
        semanticsLabel: CurrencyFormatter.speechLabel(message),
      ),
      onUndo: undo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SettingsBloc>();
    final theme = Theme.of(context);
    return Scaffold(
      // A dock tab: no Back. Drawn like Plan's app bar.
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 60,
        titleSpacing: 20,
        centerTitle: false,
        title: Semantics(
          header: true,
          child: Text(
            'Settings',
            style: (theme.textTheme.titleLarge ?? const TextStyle()).copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.02 * 22,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: BlocListener<SettingsBloc, SettingsState>(
          listenWhen: (prev, curr) =>
              prev.settings.currencyCode != curr.settings.currencyCode ||
              prev.settings.currencySymbol != curr.settings.currencySymbol,
          listener: (_, state) => _syncCurrencyProvider(state),
          child: BlocConsumer<SettingsBloc, SettingsState>(
            // Showing a snackbar immediately clears the message, so every toast
            // emitted twice and rebuilt this list both times.
            buildWhen: (prev, curr) =>
                prev.settings != curr.settings ||
                prev.status != curr.status ||
                prev.isBusy != curr.isBusy ||
                prev.lastBackupAt != curr.lastBackupAt ||
                prev.isBiometricBusy != curr.isBiometricBusy ||
                prev.biometricMessage != curr.biometricMessage,
            listener: (context, state) {
              final messenger = ScaffoldMessenger.of(context);
              if (state.integrityResult != null) {
                final result = state.integrityResult!;
                bloc.add(const SettingsClearMessageEvent());
                IntegrityResultSheet.show(
                  context,
                  result,
                  fallbackCurrency: state.settings.currencyCode,
                  backUp: (sheetContext) =>
                      DataFileFlows.backUpAndReport(sheetContext, bloc),
                  moveExpense: _moveOrphanExpense,
                );
                return;
              }
              if (state.importOutcome != null) {
                final outcome = state.importOutcome!;
                bloc.add(const SettingsClearMessageEvent());
                _showImportOutcome(context, bloc, outcome);
                return;
              }
              if (state.errorMessage != null &&
                  state.status == SettingsStatus.error &&
                  !_loadedOnce) {
                // A failed first load is the error view's to show.
                bloc.add(const SettingsClearMessageEvent());
              } else if (state.errorMessage != null) {
                AppSnack.showOn(messenger, state.errorMessage!);
                bloc.add(const SettingsClearMessageEvent());
              } else if (state.infoMessage != null) {
                AppSnack.showOn(messenger, state.infoMessage!);
                bloc.add(const SettingsClearMessageEvent());
              }
            },
            builder: (context, state) {
              // Default settings are a valid loaded result, so "never loaded"
              // must come from the status, not from comparing values: otherwise
              // every reload on a fresh install swaps the list for a skeleton.
              if (state.status == SettingsStatus.loaded) _loadedOnce = true;
              final neverLoaded = !_loadedOnce;
              final Widget child;
              if ((state.status == SettingsStatus.initial ||
                      state.status == SettingsStatus.loading) &&
                  neverLoaded) {
                child = const FormSkeleton(key: ValueKey('loading'), rows: 6);
              } else if (state.status == SettingsStatus.error && neverLoaded) {
                child = ErrorState(
                  key: const ValueKey('error'),
                  title: "Couldn't load settings",
                  message:
                      'Your settings are still on this device. Try again in a '
                      'moment.',
                  onRetry: () => bloc.add(const SettingsLoadEvent()),
                );
              } else {
                child = _buildContent(context, state, bloc);
              }
              return AppStateSwitcher(child: child);
            },
          ),
        ),
      ),
    );
  }

  /// Import or restore: import adds, restore replaces (and shows what the
  /// backup holds first).
  Future<void> _importOrRestore(BuildContext context, SettingsBloc bloc) async {
    final choice = await DataChoiceSheet.showIn(context);
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case DataChoice.import:
        await _pickAndImport(context, bloc);
      case DataChoice.restore:
        await _pickAndRestore(context, bloc);
    }
  }

  Future<void> _openCategories(BuildContext context) async {
    await context.pushUnique(AppRouter.categoriesPath);
    // A category added or archived there changes the count here.
    if (mounted) _readCategoryCount();
  }

  Widget _buildContent(
    BuildContext context,
    SettingsState state,
    SettingsBloc bloc,
  ) {
    final settings = state.settings;
    final notifications = settings.notifications;
    final themeState = context.watch<ThemeBloc>().state;
    final paletteLabel = paletteOptions
        .firstWhere(
          (o) => o.palette == themeState.palette,
          orElse: () => paletteOptions.first,
        )
        .label;
    final themeLabel = themeOptions
        .firstWhere(
          (o) => o.mode == themeState.mode,
          orElse: () => themeOptions.first,
        )
        .label;
    final dataEnabled = !state.isBusy;
    final backedUp = state.lastBackupAt;

    return AppPageBody(
      key: const ValueKey('content'),
      builder: (context, padding) => ListView(
        padding: padding,
        children: [
          SettingsSection(
            title: 'Your data',
            busy: state.isBusy,
            footer: bloc.integrityService == null
                ? null
                : TextButton(
                    key: const Key('checkIntegrityButton'),
                    onPressed: dataEnabled
                        ? () => bloc.add(const SettingsCheckIntegrityEvent())
                        : null,
                    child: const Text('Check records for broken links'),
                  ),
            children: [
              Builder(
                builder: (rowContext) => SettingsTile(
                  key: const Key('settingsBackUp'),
                  icon: Icons.cloud_upload_outlined,
                  title: 'Back up',
                  state: backedUp == null
                      ? 'Never backed up'
                      : 'Last backed up '
                            '${AppDates.weekday(backedUp, now: SettingsScreen.clock())}',
                  subtitle: 'Everything, in one file you keep',
                  trailing: const Icon(Icons.chevron_right),
                  enabled: dataEnabled,
                  onTap: () => DataFileFlows.backUp(rowContext, bloc),
                ),
              ),
              Builder(
                builder: (rowContext) => SettingsTile(
                  key: const Key('settingsExport'),
                  icon: Icons.upload_outlined,
                  title: 'Export all data',
                  subtitle: 'A spreadsheet (CSV) or a data file (JSON)',
                  trailing: const Icon(Icons.chevron_right),
                  enabled: dataEnabled,
                  onTap: () => DataFileFlows.export(rowContext, bloc),
                ),
              ),
              SettingsTile(
                key: const Key('settingsImportOrRestore'),
                icon: Icons.download_rounded,
                title: 'Import or restore',
                subtitle: 'Add data from a file, or restore a backup',
                trailing: const Icon(Icons.chevron_right),
                enabled: dataEnabled,
                onTap: () => _importOrRestore(context, bloc),
              ),
            ],
          ),

          const SettingsToolsSection(),

          SettingsSection(
            title: 'Reminders',
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NotificationToggle(
                    title: 'Morning and evening reminders',
                    subtitle:
                        "Today's Safe Spending, then a look back at the day",
                    value: notifications.notificationsEnabled,
                    onChanged: (v) => bloc.add(
                      SettingsUpdateNotificationsEvent(
                        notifications.copyWith(notificationsEnabled: v),
                      ),
                    ),
                  ),
                  NotificationPermissionNotice(
                    remindersOn: notifications.notificationsEnabled,
                  ),
                ],
              ),
              NotificationTimeTile(
                title: 'Morning',
                subtitle: "Today's Safe Spending for each running budget",
                icon: Icons.wb_sunny_outlined,
                enabled: notifications.notificationsEnabled,
                time: notifications.morningReminderTime,
                onChanged: (time) => bloc.add(
                  SettingsUpdateNotificationsEvent(
                    notifications.copyWith(morningReminderTime: time),
                  ),
                ),
              ),
              NotificationTimeTile(
                title: 'Evening',
                subtitle: 'A nudge to review the day',
                icon: Icons.nights_stay_outlined,
                enabled: notifications.notificationsEnabled,
                time: notifications.eveningSummaryTime,
                onChanged: (time) => bloc.add(
                  SettingsUpdateNotificationsEvent(
                    notifications.copyWith(eveningSummaryTime: time),
                  ),
                ),
              ),
            ],
          ),

          SettingsSection(
            title: 'Look and feel',
            children: [
              // Theme and palette are chosen together, on the page that
              // tries them on Today before Use.
              SettingsTile(
                key: const Key('settingsLook'),
                leading: _PaletteSwatch(palette: themeState.palette),
                title: 'Theme and palette',
                value: '$themeLabel, $paletteLabel',
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.pushUnique(AppRouter.palettePath),
              ),
              NotificationToggle(
                key: const Key('settingsHaptics'),
                icon: Icons.vibration,
                title: 'Vibration',
                subtitle:
                    'A light tap when you choose, save or reach '
                    'the end of a list',
                value: _haptics,
                onChanged: _setHaptics,
              ),
            ],
          ),

          SettingsSection(
            title: 'Money',
            children: [
              SettingsTile(
                icon: Icons.payments_outlined,
                title: 'Currency for new budgets',
                subtitle: 'And new Pay later tabs',
                value: '${settings.currencySymbol} ${settings.currencyCode}',
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    _showCurrencyPicker(context, settings.currencyCode),
              ),
              SettingsTile(
                key: const Key('settingsCategories'),
                icon: Icons.sell_outlined,
                title: 'Categories',
                subtitle: 'Add your own, rename or archive',
                value: _categoryCount?.toString(),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openCategories(context),
              ),
            ],
          ),

          SettingsSection(
            title: 'Privacy',
            children: [
              BiometricTile(
                enabled: settings.biometricEnabled,
                isBusy: state.isBiometricBusy,
                message: state.biometricMessage,
                onChanged: (v) => bloc.add(SettingsUpdateBiometricEvent(v)),
                onSetUpLock:
                    state.biometricMessage == SettingsBloc.noScreenLockMessage
                    ? () => _setUpScreenLock(bloc)
                    : null,
              ),
              SettingsTile(
                icon: Icons.shield_outlined,
                title: 'What stays on this phone',
                subtitle: 'All of it. None of your data is sent anywhere.',
                trailing: const Icon(Icons.chevron_right),
                onTap: () => InfoIcon.showSheet(context, _privacy),
              ),
            ],
          ),

          BlocProvider<AppUpdateBloc>.value(
            value: di.getIt<AppUpdateBloc>(),
            child: const AboutSection(),
          ),
        ],
      ),
    );
  }
}

/// The palette's primary, secondary and tertiary colours as three
/// overlapping dots, in the column of a row's icon.
class _PaletteSwatch extends StatelessWidget {
  final ColorPalette palette;

  const _PaletteSwatch({required this.palette});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = AppColorTokens.fromPalette(palette, theme.brightness);
    const dot = 14.0;
    const step = (SettingsIcon.width - dot) / 2;
    return SizedBox(
      width: SettingsIcon.width,
      height: SettingsIcon.width,
      child: Stack(
        children: [
          for (final (i, color) in [
            tokens.primary,
            tokens.secondary,
            tokens.tertiary,
          ].indexed)
            PositionedDirectional(
              start: i * step,
              top: step,
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.colorScheme.surfaceContainerLow,
                    width: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
