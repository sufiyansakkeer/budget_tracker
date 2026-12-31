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
import '../../domain/entities/app_language.dart';
import '../../domain/entities/color_palette_entity.dart';
import '../../domain/entities/settings_failure.dart';
import '../../domain/entities/theme_mode_entity.dart';
import '../../domain/usecases/restore_data_usecase.dart';
import '../bloc/settings_bloc.dart';
import '../bloc/settings_event.dart';
import '../bloc/settings_state.dart';
import '../bloc/theme/theme_bloc.dart';
import '../bloc/theme/theme_event.dart';
import '../../../../core/widgets/info_content.dart';
import '../../../../core/widgets/info_icon.dart';
import '../widgets/about_section.dart';
import '../widgets/biometric_tile.dart';
// outside: P5
import '../../../outside/presentation/lock_screen_add_tile.dart';
import '../widgets/currency_selector.dart';
import '../widgets/data_choice_sheet.dart';
import '../widgets/data_file_flows.dart';
import '../widgets/csv_import_sheet.dart';
import '../widgets/import_result_sheet.dart';
import '../widgets/integrity_result_sheet.dart';
import '../widgets/language_sheet.dart';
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
import '../../../../l10n/l10n.dart';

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

  /// The last state's backup date, and whether it was at work.
  DateTime? _lastBackupAt;
  bool _wasBusy = false;

  /// A backup ended here less than a minute ago: its row says "Backed up
  /// just now" instead of the date.
  Timer? _justBackedUp;

  void _onBackedUp() {
    _justBackedUp?.cancel();
    setState(() {
      _justBackedUp = Timer(const Duration(minutes: 1), () {
        if (mounted) setState(() {});
      });
    });
  }

  @override
  void dispose() {
    _justBackedUp?.cancel();
    super.dispose();
  }

  /// The Vibration switch.
  bool _haptics = AppHaptics.enabled;

  /// Turning Vibration on is felt once it is on; turning it off is felt
  /// before it goes.
  void _setHaptics(bool on) {
    setState(() => _haptics = on);
    AppHaptics.save(di.getIt<SharedPreferences>(), on);
    if (on) AppHaptics.toggle(true);
  }

  static InfoContent _privacy(AppLocalizations l10n) => InfoContent(
    title: l10n.settingsPrivacyTitle,
    whatIsThis: l10n.settingsPrivacyWhat,
    additionalNotes: l10n.settingsPrivacyNotes,
  );

  @override
  void initState() {
    super.initState();
    _lastBackupAt = context.read<SettingsBloc>().state.lastBackupAt;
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

  /// A spreadsheet or a data file; which one is told by what it holds
  /// ([ImportDataUseCase.isDataFile]).
  Future<String?> _pickImportFile() async {
    // The picker takes the foreground; the session keeps the app lock from
    // treating it as leaving the app.
    //
    // Any file can be picked, as in Restore: Android filters by the type
    // stored with the file, which hides files sent from another phone.
    final result = await SystemUiSession.run(
      () => FilePicker.platform.pickFiles(withData: false),
    );
    return result?.files.single.path;
  }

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
      title: context.l10n.settingsCurrencyTitle,
      // What the default currency applies to.
      subtitle: context.l10n.settingsCurrencyScope,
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
    final l10n = context.l10n;
    final found = await di.getIt<GetExpenseByIdUseCase>()(issue.entityId);
    if (found is! ExpenseSuccess<ExpenseEntity> || !sheetContext.mounted) {
      AppSnack.showOn(messenger, l10n.settingsOpenExpenseFailed);
      return false;
    }
    final expense = found.data;
    final target = await MoveExpenseSheet.show(sheetContext, expense: expense);
    if (target == null) return false;
    final saved = await di.getIt<UpdateExpenseUseCase>()(
      expense.copyWith(budgetId: target.id, updatedAt: DateTime.now()),
    );
    if (saved is! ExpenseSuccess) {
      AppSnack.showOn(messenger, l10n.settingsMoveExpenseFailed);
      return false;
    }
    RefreshBuses.expenses.notifyChanged();
    RefreshBuses.budgets.notifyChanged();
    return true;
  }

  Future<void> _pickAndImport(BuildContext context, SettingsBloc bloc) async {
    final path = await _pickImportFile();
    if (path == null || !context.mounted) return;
    final json = await bloc.importDataUseCase.isDataFile(path);
    if (!context.mounted) return;
    if (json) {
      final confirm = await ResetConfirmationDialog.show(
        context,
        title: context.l10n.settingsImportTitle,
        message: context.l10n.settingsImportMessage,
        confirmLabel: context.l10n.settingsImport,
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
            context.l10n.settingsTitle,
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
              // The saved date read with the settings isn't a new backup.
              if (state.lastBackupAt != _lastBackupAt) {
                final ended = _wasBusy && state.lastBackupAt != null;
                _lastBackupAt = state.lastBackupAt;
                if (ended) _onBackedUp();
              }
              _wasBusy = state.isBusy;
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
                  title: context.l10n.settingsLoadFailedTitle,
                  message: context.l10n.settingsLoadFailedMessage,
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

  /// The language sheet; the words (and, for Arabic, the direction)
  /// change once it has dropped, so it never re-lays out mid-exit.
  Future<void> _chooseLanguage(
    BuildContext context,
    AppLanguage current,
  ) async {
    final themes = context.read<ThemeBloc>();
    final reduced = AppMotion.isReduced(context);
    final choice = await LanguageSheet.show(context, selected: current);
    if (choice == null || choice == current) return;
    if (!reduced) await Future<void>.delayed(AppMotion.sheetExit);
    themes.add(LanguageChanged(choice));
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
    final l10n = context.l10n;
    final settings = state.settings;
    final notifications = settings.notifications;
    final themeState = context.watch<ThemeBloc>().state;
    final paletteLabel = paletteOptions
        .firstWhere(
          (o) => o.palette == themeState.palette,
          orElse: () => paletteOptions.first,
        )
        .label;
    final themeLabel = switch (themeState.mode) {
      AppThemeMode.system => l10n.settingsThemeSystem,
      AppThemeMode.light => l10n.settingsThemeLight,
      AppThemeMode.dark => l10n.settingsThemeDark,
    };
    final dataEnabled = !state.isBusy;
    final backedUp = state.lastBackupAt;

    return AppPageBody(
      key: const ValueKey('content'),
      builder: (context, padding) => ListView(
        padding: padding,
        children: [
          SettingsSection(
            title: l10n.settingsYourData,
            busy: state.isBusy,
            footer: bloc.integrityService == null
                ? null
                : TextButton(
                    key: const Key('checkIntegrityButton'),
                    onPressed: dataEnabled
                        ? () => bloc.add(const SettingsCheckIntegrityEvent())
                        : null,
                    child: Text(l10n.settingsCheckRecords),
                  ),
            children: [
              Builder(
                builder: (rowContext) => SettingsTile(
                  key: const Key('settingsBackUp'),
                  icon: Icons.cloud_upload_outlined,
                  title: l10n.settingsBackUp,
                  state: backedUp == null
                      ? l10n.settingsNeverBackedUp
                      : _justBackedUp?.isActive ?? false
                      ? l10n.settingsIntegrityBackedUp
                      : l10n.settingsLastBackedUp(
                          AppDates.weekday(
                            backedUp,
                            now: SettingsScreen.clock(),
                          ),
                        ),
                  subtitle: l10n.settingsBackUpSub,
                  trailing: const Icon(Icons.chevron_right),
                  enabled: dataEnabled,
                  onTap: () => DataFileFlows.backUp(rowContext, bloc),
                ),
              ),
              Builder(
                builder: (rowContext) => SettingsTile(
                  key: const Key('settingsExport'),
                  icon: Icons.upload_outlined,
                  title: l10n.settingsExport,
                  subtitle: l10n.settingsExportSub,
                  trailing: const Icon(Icons.chevron_right),
                  enabled: dataEnabled,
                  onTap: () => DataFileFlows.export(rowContext, bloc),
                ),
              ),
              SettingsTile(
                key: const Key('settingsImportOrRestore'),
                icon: Icons.download_rounded,
                title: l10n.settingsImportOrRestore,
                subtitle: l10n.settingsImportOrRestoreSub,
                trailing: const Icon(Icons.chevron_right),
                enabled: dataEnabled,
                onTap: () => _importOrRestore(context, bloc),
              ),
            ],
          ),

          const SettingsToolsSection(),

          SettingsSection(
            title: l10n.settingsReminders,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NotificationToggle(
                    title: l10n.settingsRemindersToggle,
                    subtitle: l10n.settingsRemindersSub,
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
                title: l10n.settingsMorning,
                subtitle: l10n.settingsMorningSub,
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
                title: l10n.settingsEvening,
                subtitle: l10n.settingsEveningSub,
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
            title: l10n.settingsLookAndFeel,
            children: [
              // Theme and palette are chosen together, on the page that
              // tries them on Today before Use.
              SettingsTile(
                key: const Key('settingsLook'),
                leading: _PaletteSwatch(palette: themeState.palette),
                title: l10n.settingsThemeAndPalette,
                value: l10n.settingsThemeValue(themeLabel, paletteLabel),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.pushUnique(AppRouter.palettePath),
              ),
              SettingsTile(
                key: const Key('settingsLanguage'),
                icon: Icons.translate_rounded,
                title: l10n.settingsLanguage,
                value:
                    themeState.language.nativeName ??
                    l10n.settingsLanguageSystem,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _chooseLanguage(context, themeState.language),
              ),
              NotificationToggle(
                key: const Key('settingsHaptics'),
                icon: Icons.vibration,
                title: l10n.settingsVibration,
                subtitle: l10n.settingsVibrationSub,
                value: _haptics,
                onChanged: _setHaptics,
              ),
            ],
          ),

          SettingsSection(
            title: l10n.settingsMoney,
            children: [
              SettingsTile(
                icon: Icons.payments_outlined,
                title: l10n.settingsCurrencyRow,
                subtitle: l10n.settingsCurrencyRowSub,
                value: '${settings.currencySymbol} ${settings.currencyCode}',
                trailing: const Icon(Icons.chevron_right),
                onTap: () =>
                    _showCurrencyPicker(context, settings.currencyCode),
              ),
              SettingsTile(
                key: const Key('settingsCategories'),
                icon: Icons.sell_outlined,
                title: l10n.settingsCategories,
                subtitle: l10n.settingsCategoriesSub,
                value: _categoryCount?.toString(),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openCategories(context),
              ),
            ],
          ),

          SettingsSection(
            title: l10n.settingsPrivacy,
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
              // outside: P5 — the tile's opt-in (Android); rests while App
              // lock is on.
              LockScreenAddTile(appLockOn: settings.biometricEnabled),
              SettingsTile(
                icon: Icons.shield_outlined,
                title: l10n.settingsPrivacyTitle,
                subtitle: l10n.settingsPrivacyRowSub,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => InfoIcon.showSheet(context, _privacy(l10n)),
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
