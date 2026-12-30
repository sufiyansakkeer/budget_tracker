import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/currency/currency_provider.dart';
import 'core/database/app_database.dart';
import 'core/notifications/notification_bloc.dart';
import 'core/notifications/notification_event.dart';
import 'core/constants/build_flags.dart';
import 'core/di/injection.dart' as di;
import 'core/events/day_change_watcher.dart';
import 'core/feedback/app_haptics.dart';
import 'core/feedback/scroll_edge_haptics.dart';
import 'core/events/refresh_bus.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/biometric/biometric_gate_screen.dart';
import 'core/biometric/app_lock_bloc.dart';
import 'core/biometric/app_lock_state.dart';
import 'core/splash/splash_host.dart';
import 'core/splash/splash_plan.dart';

import 'features/app_update/presentation/bloc/app_update_bloc.dart';
import 'features/app_update/presentation/bloc/app_update_event.dart';
import 'features/app_update/presentation/bloc/app_update_state.dart';
import 'features/app_update/presentation/widgets/update_dialog_service.dart';
import 'features/budget/domain/usecases/recalculate_remaining_amounts_usecase.dart';
import 'features/onboarding/domain/usecases/check_first_launch_usecase.dart';
import 'features/expenses/data/services/receipt_storage_service.dart';
import 'features/pay_later/data/services/tab_reminder_service.dart';
import 'features/pay_later/domain/usecases/reconcile_tab_usecase.dart';
import 'features/pay_later/presentation/pay_later_startup.dart';
import 'features/settings/presentation/bloc/theme/theme_bloc.dart';
import 'features/settings/presentation/bloc/theme/theme_state.dart';
import 'features/widgets/home_widget_service.dart';
import 'features/widgets/home_widget_startup.dart';
import 'features/widgets/widget_refresh_listener.dart';
import 'l10n/l10n.dart';
// outside: P0
import 'features/outside/data/outside_channel.dart';
import 'features/outside/outside_background.dart';
import 'features/outside/outside_host.dart';
import 'features/outside/outside_surfaces.dart';
// outside: P3
import 'features/outside/presentation/outside_app.dart';
// outside: P5
import 'features/outside/presentation/control_launch.dart';
// outside: P4
import 'features/loans/data/services/loan_reminder_service.dart';
import 'features/loans/data/services/loan_set_aside_keeper.dart';
import 'features/outside/shortcut_launch.dart';

/// outside: P3 ── Monivo's outside window (`OutsideActivity.kt`) runs its
/// own engine from here: the shortcuts' card, Quick add over other apps and
/// the lock paths.
@pragma('vm:entry-point')
Future<void> outsideMain() => runOutsideWindow();

/// The bundled Bricolage Grotesque font is under the SIL Open Font License, which asks
/// for its notice to travel with the font; this lists it under Settings →
/// About → Open source licenses. Read lazily, only when that page opens.
void _registerFontLicense() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/bricolage/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Bricolage Grotesque'], text);
  });
  // The currency-signs fallback font carries glyphs from Noto (also OFL).
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(
      'assets/fonts/currency_signs/OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(const ['Noto Sans'], text);
  });
  // Arabic and Devanagari, the fallbacks for العربية and हिन्दी (OFL).
  for (final (name, dir) in const [
    ('Noto Sans Arabic', 'noto_arabic'),
    ('Noto Sans Devanagari', 'noto_devanagari'),
  ]) {
    LicenseRegistry.addLicense(() async* {
      final text = await rootBundle.loadString('assets/fonts/$dir/OFL.txt');
      yield LicenseEntryWithLineBreaks([name], text);
    });
  }
}

/// Global refresh listener — keeps the home-screen widget and the other
/// surfaces outside the app current after every data change.
OutsideRefreshListener? _outsideRefreshListener;

/// Settings → Language changes: the scheduled notifications (and the bill
/// reminders they put back) are written again in the new language.
StreamSubscription<Object?>? _languageSubscription;

/// The app's end of the outside hand-off (widget taps, notification
/// actions and shortcuts save through the app while it is alive).
OutsideHost? _outsideHost;

// outside: P5
/// The iOS 18 control's requests to open Quick add (iOS only).
ControlLaunch? _controlLaunch;

// outside: P4
/// The iOS Home Screen quick actions: a usual recorded on Today, or Quick
/// add (iOS only; Android's open Monivo's outside window).
ShortcutLaunch? _shortcutLaunch;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicense();
  await di.initDependencyInjection();
  AppHaptics.load(di.getIt<SharedPreferences>());

  // ── outside: P0 ── Outside engines hand their saves to the app from
  // here on. On iOS a widget tap may start the app in the background with
  // no UI: the port and the database are all that needs; the lock gate,
  // splash and reminders wait until the person opens the app.
  final outside = di.getIt<OutsideSurfaces>();
  _outsideHost = OutsideHost.fromDI(refresh: outside.refresh)..start();
  if (await OutsideChannel.isBackgroundLaunch()) {
    await _configureHomeWidget();
    // outside: P2 ── home_widget starts its iOS background engine (the one
    // that runs the widget's tap) only when the callback is registered, and
    // the intent that woke the app waits for that engine: register before
    // waiting for the foreground, or the cold tap never runs.
    await _registerWidgetCallbacks();
    await untilForeground();
  }

  // ── Home Widget: App Group, launch check and callback ─────────────────
  // Platform calls only, started now so they overlap the theme read below;
  // awaited before the first frame (the launch route must be known).
  final homeWidgetReady = prepareHomeWidget(
    configure: _configureHomeWidget,
    readLaunch: _handleWidgetLaunch,
    registerCallbacks: _registerWidgetCallbacks,
  );

  // The launch animation's choice needs to know whether onboarding follows
  // (a preferences read, overlapping the theme read below).
  final firstLaunch = di.getIt<CheckFirstLaunchUseCase>()().catchError(
    (Object _) => true,
  );

  // The saved palette and light/dark mode are a single preferences read;
  // waiting for them here means the first frame is already themed instead of
  // flashing the defaults and cross-fading. Never holds the splash for long.
  await di.getIt<ThemeBloc>().ready.timeout(
    const Duration(seconds: 1),
    onTimeout: () {},
  );

  // Notifications initialise in the background: the chain parses the IANA
  // time-zone database and crosses several platform channels, so awaiting
  // it here held the splash screen up. It never asks for permission; that
  // happens when the user turns reminders on. The BLoC guards against
  // running twice, and a failure never blocks the app.
  unawaited(di.getIt<NotificationBloc>().initializeOnStartup());

  // Stored remaining amounts that an import or restore left stale (before
  // those recalculated them) are repaired once, in the background.
  _repairStoredRemainingAmountsOnStartup();
  _deleteUnusedReceiptsOnStartup();

  // Settle-up reminders follow every Pay later change from here on (the
  // start-up reconcile below is the first one).
  di.getIt<TabReminderService>().start();
  di.getIt<LoanReminderService>().start();
  di.getIt<LoanSetAsideKeeper>().start();

  // Every Pay later write reconciles its tab in the same transaction; this
  // is only a safety net for a database written outside those paths (e.g.
  // by an older build). Idempotent, in the background, never fatal.
  unawaited(reconcilePayLaterTabsOnStartup(di.getIt<ReconcileTabUseCase>()));

  await homeWidgetReady;

  // ── outside: P5 ── The iOS 18 control opens the app into Quick add (or
  // Today): a cold start's request is set before the first frame, so the
  // router opens there; later ones on each return to the app.
  _controlLaunch = await ControlLaunch.start();

  // ── outside: P4 ── A quick action that started the app is taken before
  // the first frame (Quick add opens through the router; a usual is
  // recorded once Today is up); later ones as they come.
  _shortcutLaunch = ShortcutLaunch.forApp();
  await _shortcutLaunch!.takeAtStart();
  _shortcutLaunch!.listen();
  // end outside: P4

  // ── Home Widget: update widget data on every app start ────────────────
  // One service for the app (`outside.widget`): its updates queue, so an
  // older one can never overwrite a newer one. Two instances had two
  // queues.
  _updateWidgetDataOnStartup(outside);

  // ── Home Widget: listen for data changes and refresh widget ───────────
  final lock = di.getIt<AppLockBloc>();
  _outsideRefreshListener = OutsideRefreshListener(
    refresh: outside.refresh,
    // The widget is drawn in the user's palette.
    appearanceChanges: di
        .getIt<ThemeBloc>()
        .stream
        .map((state) => state.palette)
        .distinct(),
    // Locked surfaces show categories, never names.
    lockChanges: lock.stream.map((_) => lock.lockEnabled).distinct(),
    // The surfaces speak the app's language (lib/l10n/README.md).
    languageChanges: di
        .getIt<ThemeBloc>()
        .stream
        .map((state) => state.language)
        .distinct(),
  )..startListening();
  // After the frame that rebuilds the app in the new language, so
  // `L10n.current` already speaks it.
  _languageSubscription = di
      .getIt<ThemeBloc>()
      .stream
      .map((state) => state.language)
      .distinct()
      .listen(
        (_) => WidgetsBinding.instance.addPostFrameCallback(
          (_) => di.getIt<NotificationBloc>().add(
            const NotificationRefreshSchedule(),
          ),
        ),
      );

  runApp(
    SmartBudgetApp(
      splash: SplashPlan.choose(
        now: DateTime.now(),
        lastFullDay: SplashDays.lastFull(di.getIt<SharedPreferences>()),
        firstLaunch: await firstLaunch,
        fromWidget: peekPendingWidgetRoute() != null,
      ),
    ),
  );
}

/// Configures the home_widget package for iOS App Group data sharing.
///
/// This MUST be called before any `saveWidgetData` calls. On iOS, the
/// `home_widget` plugin requires an App Group identifier to share data
/// between the main app and the WidgetKit extension via shared UserDefaults.
/// Without this call, all iOS data sharing fails silently.
Future<void> _configureHomeWidget() async {
  try {
    await HomeWidget.setAppGroupId('group.com.sufiyan.monivo');
  } catch (e) {
    // Widget data sharing won't work on iOS.
    debugPrint('[error] Configuring the home-screen widget: $e');
  }
}

/// Checks if the app was launched from a home-screen widget and
/// extracts the route to navigate to.
Future<void> _handleWidgetLaunch() async {
  try {
    final launchUri = await HomeWidget.initiallyLaunchedFromHomeWidget();
    if (launchUri != null) {
      final route = resolveWidgetUriToRoute(launchUri);
      if (route != null) {
        setPendingWidgetRoute(route);
      }
    }
  } catch (e) {
    // Not critical: the app opens on its usual screen.
    debugPrint('[error] Reading the widget launch: $e');
  }
}

/// Updates widget data on app startup so the widget (and every other
/// surface outside the app) shows fresh values.
void _updateWidgetDataOnStartup(OutsideSurfaces surfaces) {
  // Run asynchronously — don't block app launch.
  Future.microtask(() async {
    try {
      await surfaces.refresh(reason: 'app start');
    } catch (e) {
      // Best-effort: the next data change updates the widget.
      debugPrint('[error] Updating the widget on startup: $e');
    }
  });
}

/// Deletes receipt files no expense points to any more.
void _deleteUnusedReceiptsOnStartup() {
  // Run asynchronously — don't block app launch.
  Future.microtask(() async {
    try {
      await ReceiptStorageService.instance.deleteUnreferenced(
        di.getIt<AppDatabase>(),
      );
    } catch (e) {
      // Best-effort: the next start tries again.
      debugPrint('[error] Deleting unused receipts: $e');
    }
  });
}

/// Recalculates every budget's stored remaining amount, which the budget
/// list shows, and refreshes the screens if any was stale.
void _repairStoredRemainingAmountsOnStartup() {
  // Run asynchronously — don't block app launch.
  Future.microtask(() async {
    try {
      final updated = await di.getIt<RecalculateRemainingAmountsUseCase>()();
      if (updated > 0) RefreshBuses.budgets.notifyChanged();
    } catch (e) {
      // Best-effort: the next expense change recalculates that budget.
      debugPrint('[error] Repairing stored remaining amounts: $e');
    }
  });
}

// outside: P2
bool _widgetCallbacksRegistered = false;

/// Registers the interactivity callback so widget taps can trigger Dart code.
Future<void> _registerWidgetCallbacks() async {
  // outside: P2 ── once per launch: each registration starts a new iOS
  // background engine and drops the old one, with any tap still running in
  // it.
  if (_widgetCallbacksRegistered) return;
  try {
    await HomeWidget.registerInteractivityCallback(
      homeWidgetCallbackDispatcher,
    );
    _widgetCallbacksRegistered = true; // outside: P2
  } catch (e) {
    // Widget interactivity won't work.
    debugPrint('[error] Registering the widget callback: $e');
  }
}

class SmartBudgetApp extends StatefulWidget {
  /// The launch animation to play; none when null (tests).
  final SplashVersion? splash;

  const SmartBudgetApp({super.key, this.splash});

  @override
  State<SmartBudgetApp> createState() => _SmartBudgetAppState();
}

class _SmartBudgetAppState extends State<SmartBudgetApp> {
  late final ThemeBloc _themeBloc;
  late final AppUpdateBloc _appUpdateBloc;
  StreamSubscription<Uri?>? _widgetClickedSubscription;

  /// Reloads every "today" figure when the app comes back on a new day.
  final DayChangeWatcher _dayChangeWatcher = DayChangeWatcher();

  @override
  void initState() {
    super.initState();
    _themeBloc = di.getIt<ThemeBloc>();
    // Starts loading the saved currency now; screens read it from get_it
    // when they open.
    di.getIt<CurrencyProvider>();
    _appUpdateBloc = di.getIt<AppUpdateBloc>();
    _dayChangeWatcher.start();

    // Listen for widget clicks while app is in background/foreground (warm start).
    //
    // During a cold start the GoRouter `redirect` already consumes the pending
    // widget route and navigates via its own resolution cycle.  The listener
    // must NOT also push the same route, otherwise two Page entries with the
    // same key land in the Navigator → duplicate-page-key assertion.
    //
    // Strategy: try to consume the pending route.  If it was already consumed
    // by the redirect (returns null) we do nothing.  If it is still pending
    // (returns non-null) we own the navigation and push/go directly.
    _widgetClickedSubscription = HomeWidget.widgetClicked.listen((Uri? uri) {
      if (uri != null) {
        final route = resolveWidgetUriToRoute(uri);
        if (route == null) return;

        final lockBloc = di.getIt<AppLockBloc>();
        if (lockBloc.state.status != AppLockStatus.unlocked) {
          // App is locked — stash the route for later; the lock screen will
          // re-trigger navigation once unlocked.
          setPendingWidgetRoute(route);
          return;
        }

        // Stash the route so consumePendingWidgetRoute can pick it up.
        setPendingWidgetRoute(route);

        // Try to consume the pending route.
        // • Cold start: the redirect already consumed it → returns null →
        //   we must NOT push again (the redirect navigated).
        // • Warm start: redirect never ran → returns non-null →
        //   we own the navigation.
        final pending = consumePendingWidgetRoute();
        if (pending == null) return;

        AppRouter.openFromWidget(route);
      }
    });

    // Trigger update check asynchronously after the first frame renders
    // so the app never blocks on a slow network. Store builds leave updates
    // to the store (BuildFlags.storeBuild).
    if (BuildFlags.checksGitHubForUpdates) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _appUpdateBloc.add(const AppUpdateCheckOnLaunch());
      });
    }
  }

  @override
  void dispose() {
    _widgetClickedSubscription?.cancel();
    _outsideRefreshListener?.stopListening();
    _languageSubscription?.cancel();
    _outsideHost?.stop();
    _controlLaunch?.dispose(); // outside: P5
    _shortcutLaunch?.dispose(); // outside: P4
    _dayChangeWatcher.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ThemeBloc sits above the biometric gate so the lock screen is themed
    // with the same palette and brightness as the rest of the app.
    return BlocProvider<ThemeBloc>.value(
      value: _themeBloc,
      child: BlocProvider<AppLockBloc>.value(
        value: di.getIt<AppLockBloc>(),
        child: _withSplash(
          BiometricGateScreen(
            child: BlocProvider<AppUpdateBloc>.value(
              value: _appUpdateBloc,
              child: BlocBuilder<ThemeBloc, ThemeState>(
                builder: (context, state) {
                  return MaterialApp.router(
                    title: 'Monivo',
                    debugShowCheckedModeBanner: false,
                    theme: AppTheme.buildLightTheme(state.palette),
                    darkTheme: AppTheme.buildDarkTheme(state.palette),
                    themeMode: state.mode.toThemeMode(),
                    // The spec changes colours instantly (never animated),
                    // so light ↔ dark and palette switches swap at once.
                    themeAnimationDuration: Duration.zero,
                    // Settings → Language; null follows the phone, English
                    // when the app doesn't speak its language. Arabic turns
                    // the app right to left (lib/l10n/README.md).
                    locale: state.language.locale,
                    localizationsDelegates: L10n.delegates,
                    supportedLocales: L10n.supportedLocales,
                    routerConfig: AppRouter.router,
                    // The builder places a BlocListener *inside* the
                    // MaterialApp tree.  The context here is below
                    // MaterialLocalizations but above the Navigator,
                    // so we must NOT call showDialog with it directly.
                    // Instead we use UpdateDialogService, which obtains a
                    // valid Navigator context through the root navigator key
                    // registered on GoRouter.
                    builder: (context, child) {
                      // Most screens scroll edge-to-edge without an AppBar, so
                      // nothing else claims the status bar. Annotating the
                      // whole app keeps the system icons readable against the
                      // active theme; an AppBar paints over this region and
                      // still wins where one exists.
                      return AnnotatedRegion<SystemUiOverlayStyle>(
                        value: AppTheme.systemOverlayStyle(
                          Theme.of(context).brightness,
                        ),
                        child: BlocListener<AppUpdateBloc, AppUpdateState>(
                          listenWhen: (previous, current) {
                            // Only listen for the *first* time an update is
                            // available after launch; ignore subsequent state
                            // transitions (e.g. up-to-date after manual check).
                            // Never in a store build.
                            if (!BuildFlags.checksGitHubForUpdates) {
                              return false;
                            }
                            if (current is! AppUpdateAvailable) return false;
                            if (previous is AppUpdateAvailable) return false;
                            return true;
                          },
                          listener: (context, state) {
                            if (state is AppUpdateAvailable) {
                              UpdateDialogService.showOnLaunch(state.result);
                            }
                          },
                          child: ScrollEdgeHaptics(
                            child: L10nScope(
                              child: child ?? const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The launch animation goes over the lock gate: its first frame repeats
  /// the native launch frame, and it holds there until the lock check is
  /// done (the gate shows a plain surface meanwhile).
  Widget _withSplash(Widget gate) {
    final planned = widget.splash;
    if (planned == null) return gate;
    return SplashHost(
      planned: planned,
      locked: _lockedAtLaunch,
      onFullStarted: () =>
          SplashDays.recordFull(di.getIt<SharedPreferences>(), DateTime.now()),
      child: gate,
    );
  }

  late final Future<bool> _lockedAtLaunch = _lockedAtStart(
    di.getIt<AppLockBloc>(),
  );

  /// Whether the app opens locked, once the start-up lock check is done.
  /// A check that takes over a second counts as locked (the calm version).
  static Future<bool> _lockedAtStart(AppLockBloc bloc) async {
    bool known(AppLockState s) => s.status != AppLockStatus.checking;
    final state = known(bloc.state)
        ? bloc.state
        : await bloc.stream
              .firstWhere(known)
              .timeout(const Duration(seconds: 1), onTimeout: () => bloc.state);
    return state.status != AppLockStatus.unlocked;
  }
}
