/// Monivo's outside window, the Dart side of `OutsideActivity.kt`
/// (IMPLEMENT.md §3.3): its own engine, started at `outsideMain` in
/// `lib/main.dart`, which calls [runOutsideWindow].
///
/// The window is see-through: a `MaterialApp` in the user's palette and
/// light/dark mode with nothing painted behind its content. Each opening
/// ([OutsideLaunch]) goes through Monivo's lock when App lock is on
/// ([OutsideLockGate]), then shows the shortcuts' result card
/// ([OutsideCard]) or Quick add ([OutsideQuickAdd]). Saves go down the one
/// outside path (`recordFromOutside`). When the opening is done the window
/// clears itself and closes; the engine stays warm for the next one.
library;

import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/biometric/app_lock_bloc.dart';
import '../../../core/biometric/biometric_initializer.dart';
import '../../../core/di/injection.dart';
import '../../../core/theme/app_theme.dart';
import '../../expenses/presentation/bloc/expense_bloc.dart';
import '../../settings/presentation/bloc/theme/theme_bloc.dart';
import '../../settings/presentation/bloc/theme/theme_state.dart';
import '../domain/outside_request.dart';
import 'outside_card.dart';
import 'outside_launch.dart';
import 'outside_lock_gate.dart';
import 'outside_quick_add.dart';
import 'outside_window_injection.dart';
import 'outside_window_source.dart';
// l10n
import '../../../l10n/l10n.dart';

/// The window engine's `main`: the graph, the theme, then the window.
Future<void> runOutsideWindow() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initOutsideWindowDependencies();
  final theme = getIt<ThemeBloc>();
  // The first frame in the user's palette, never held for long.
  await theme.ready.timeout(const Duration(seconds: 1), onTimeout: () {});
  final host = OutsideWindowChannel(
    devicePixelRatio: () =>
        PlatformDispatcher.instance.implicitView?.devicePixelRatio ?? 1,
  );
  runApp(
    OutsideApp(
      host: host,
      themeBloc: theme,
      source: getIt<OutsideWindowSource>(),
      createLockBloc: () =>
          AppLockBloc(biometricInitializer: getIt<BiometricInitializer>()),
      createExpenseBloc: () => getIt<ExpenseBloc>(),
    ),
  );
  host.start();
}

class OutsideApp extends StatefulWidget {
  final OutsideWindowHost host;
  final ThemeBloc themeBloc;
  final OutsideWindowSource source;
  final AppLockBloc Function() createLockBloc;
  final ExpenseBloc Function() createExpenseBloc;

  const OutsideApp({
    super.key,
    required this.host,
    required this.themeBloc,
    required this.source,
    required this.createLockBloc,
    required this.createExpenseBloc,
  });

  @override
  State<OutsideApp> createState() => _OutsideAppState();
}

class _OutsideAppState extends State<OutsideApp> {
  // One route: the stage. A place the sheet asks for in the app (a new
  // tab, the full form) opens Monivo there instead.
  late final GoRouter _router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => OutsideStage(
          host: widget.host,
          source: widget.source,
          createLockBloc: widget.createLockBloc,
          createExpenseBloc: widget.createExpenseBloc,
        ),
      ),
    ],
    onException: (context, state, router) =>
        widget.host.openApp(state.uri.toString()),
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ThemeBloc>.value(
      value: widget.themeBloc,
      child: BlocBuilder<ThemeBloc, ThemeState>(
        builder: (context, state) => MaterialApp.router(
          title: 'Monivo',
          debugShowCheckedModeBanner: false,
          color: Colors.transparent,
          theme: AppTheme.buildLightTheme(state.palette),
          darkTheme: AppTheme.buildDarkTheme(state.palette),
          themeMode: state.mode.toThemeMode(),
          themeAnimationDuration: Duration.zero,
          // l10n: the app's language and direction here too (Quick add).
          locale: state.language.locale,
          localizationsDelegates: L10n.delegates,
          supportedLocales: L10n.supportedLocales,
          builder: (context, child) =>
              L10nScope(child: child ?? const SizedBox.shrink()),
          routerConfig: _router,
        ),
      ),
    );
  }
}

/// One opening at a time: the lock (when on), then the card or Quick add.
class OutsideStage extends StatefulWidget {
  final OutsideWindowHost host;
  final OutsideWindowSource source;
  final AppLockBloc Function() createLockBloc;
  final ExpenseBloc Function() createExpenseBloc;

  const OutsideStage({
    super.key,
    required this.host,
    required this.source,
    required this.createLockBloc,
    required this.createExpenseBloc,
  });

  @override
  State<OutsideStage> createState() => _OutsideStageState();
}

class _OutsideStageState extends State<OutsideStage> {
  StreamSubscription<OutsideLaunch>? _launches;
  OutsideLaunch? _launch;

  /// Change on the card: Quick add with the purchase it took back.
  ({OutsideRequest request, String currency})? _changing;

  @override
  void initState() {
    super.initState();
    _launches = widget.host.launches.listen((launch) {
      setState(() {
        _launch = launch;
        _changing = null;
      });
    });
  }

  @override
  void dispose() {
    _launches?.cancel();
    super.dispose();
  }

  /// The opening is done: nothing stays drawn for the next one.
  void _close() {
    if (!mounted) return;
    setState(() {
      _launch = null;
      _changing = null;
    });
    widget.host.close();
  }

  void _openApp(String route) {
    if (!mounted) return;
    setState(() {
      _launch = null;
      _changing = null;
    });
    widget.host.openApp(route);
  }

  @override
  Widget build(BuildContext context) {
    final launch = _launch;
    if (launch == null) return const SizedBox.shrink();
    return OutsideLockGate(
      key: ValueKey('outsideGate${launch.id}'),
      createBloc: widget.createLockBloc,
      onCancel: _close,
      builder: (context) {
        final changing = _changing;
        if (changing != null) {
          final r = changing.request;
          final note = r.note ?? (r.title.isEmpty ? null : r.title);
          return OutsideQuickAdd(
            key: ValueKey('outsideChange${launch.id}'),
            initialAmount: r.amount,
            initialNote: note,
            currency: changing.currency,
            createBloc: widget.createExpenseBloc,
            onClosed: _close,
            onOpenApp: _openApp,
          );
        }
        return switch (launch.mode) {
          OutsideWindowMode.card => OutsideCard(
            key: ValueKey('outsideCard${launch.id}'),
            launch: launch,
            source: widget.source,
            onClosed: _close,
            onChange: (request, currency) => setState(
              () => _changing = (request: request, currency: currency),
            ),
            onOpenApp: _openApp,
            onShown: widget.host.shown,
          ),
          OutsideWindowMode.quickAdd => OutsideQuickAdd(
            key: ValueKey('outsideQuickAdd${launch.id}'),
            createBloc: widget.createExpenseBloc,
            onClosed: _close,
            onOpenApp: _openApp,
            // outside: P5 — the tile's opt-in, over the lock screen.
            lockedView: launch.lockScreen,
          ),
        };
      },
    );
  }
}
