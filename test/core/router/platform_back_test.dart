import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/core/constants/app_motion.dart';
import 'package:monivo/core/navigation/tab_back_gesture.dart';
import 'package:monivo/core/router/app_page_transitions.dart';
import 'package:monivo/core/router/app_router.dart';
import 'package:monivo/core/router/app_shell.dart';
import 'package:monivo/core/theme/app_theme.dart';

/// Back and the platform back gestures (the spec's motion limits kept):
/// pages use the platform's transition, so the iOS edge swipe and Android's
/// predictive back work; Back on a tab's root goes to Today first, and
/// leaves the app only from Today.
void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late GoRouter router;
  late List<MethodCall> platformCalls;

  setUp(() {
    // The app reports how it handles Back only once it is running.
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    platformCalls = [];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        platformCalls.add(call);
        return null;
      },
    );
  });

  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
  });

  Widget buildApp({
    TargetPlatform platform = TargetPlatform.android,
    bool reduceMotion = false,
  }) {
    final rootKey = GlobalKey<NavigatorState>();
    router = GoRouter(
      navigatorKey: rootKey,
      initialLocation: AppRouter.homePath,
      routes: [
        GoRoute(
          path: '/detail',
          parentNavigatorKey: rootKey,
          pageBuilder: (context, state) => AppPageTransitions.page(
            context: context,
            state: state,
            child: const Scaffold(body: Center(child: Text('detail page'))),
          ),
        ),
        StatefulShellRoute(
          pageBuilder: (context, state, navigationShell) =>
              AppPageTransitions.page(
                context: context,
                state: state,
                transition: AppTransition.fadeThrough,
                child: AppShell(
                  navigationShell: navigationShell,
                  onAdd: (_) {},
                ),
              ),
          navigatorContainerBuilder: (context, navigationShell, children) =>
              FadeThroughBranchContainer(
                currentIndex: navigationShell.currentIndex,
                children: children,
              ),
          branches: [
            for (final (path, name) in [
              (AppRouter.homePath, 'home'),
              (AppRouter.expensesPath, 'activity'),
              (AppRouter.reportsPath, 'reports'),
              (AppRouter.planPath, 'plan'),
            ])
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: path,
                    builder: (_, _) => Center(child: Text('$name page')),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
    return MaterialApp.router(
      theme: AppTheme.lightTheme.copyWith(platform: platform),
      routerConfig: router,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: child!,
      ),
    );
  }

  Future<void> systemBack(WidgetTester tester) async {
    await binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/navigation',
      const JSONMethodCodec().encodeMethodCall(const MethodCall('popRoute')),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  Future<void> backGesture(String method, [Map<String, Object?>? args]) =>
      binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/backgesture',
        const StandardMethodCodec().encodeMethodCall(MethodCall(method, args)),
        (_) {},
      );

  bool exited() => platformCalls.any((c) => c.method == 'SystemNavigator.pop');

  /// What the app last told Android about Back: true when the app handles
  /// it (predictive back then shows the app's own move, not the
  /// back-to-home one).
  bool? frameworkHandlesBack() =>
      platformCalls
              .lastWhere(
                (c) => c.method == 'SystemNavigator.setFrameworkHandlesBack',
                orElse: () => const MethodCall('none'),
              )
              .arguments
          as bool?;

  group('Back on the tab roots', () {
    testWidgets('Back on Activity, Reports or Plan goes to Today first', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      for (final (path, name) in [
        (AppRouter.expensesPath, 'activity'),
        (AppRouter.reportsPath, 'reports'),
        (AppRouter.planPath, 'plan'),
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(find.text('$name page'), findsOneWidget);
        // Known ahead of time, so predictive back can show it.
        expect(frameworkHandlesBack(), isTrue, reason: name);

        await systemBack(tester);

        expect(find.text('home page'), findsOneWidget, reason: name);
        expect(find.text('$name page'), findsNothing, reason: name);
        expect(exited(), isFalse, reason: name);
        // On Today, Back leaves the app: Android may show it.
        expect(frameworkHandlesBack(), isFalse, reason: name);
      }
    });

    testWidgets('Back on Today leaves the app', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      expect(frameworkHandlesBack(), isNot(isTrue));

      await systemBack(tester);

      expect(exited(), isTrue);
    });

    testWidgets('a page over a tab closes before the tab changes', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      router.go(AppRouter.reportsPath);
      await tester.pumpAndSettle();
      router.push('/detail');
      await tester.pumpAndSettle();

      await systemBack(tester);
      expect(find.text('detail page'), findsNothing);
      expect(find.text('reports page'), findsOneWidget);

      await systemBack(tester);
      expect(find.text('home page'), findsOneWidget);
    });
  });

  group('Platform page transitions', () {
    testWidgets('pages keep the spec durations: in 300 ms, out 200 ms', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      router.push('/detail');
      await tester.pumpAndSettle();

      final route =
          ModalRoute.of(tester.element(find.text('detail page')))!
              as AppPageRoute;
      expect(route.transitionDuration, AppMotion.page);
      expect(route.reverseTransitionDuration, AppMotion.standard);
      expect(route.transition, AppTransition.platform);
    });

    testWidgets('reduced motion: pages swap at once', (tester) async {
      await tester.pumpWidget(buildApp(reduceMotion: true));
      await tester.pumpAndSettle();
      router.push('/detail');
      await tester.pump();

      final route =
          ModalRoute.of(tester.element(find.text('detail page')))!
              as AppPageRoute;
      expect(route.transitionDuration, Duration.zero);
      expect(route.reverseTransitionDuration, Duration.zero);
      expect(route.animation!.value, 1);
    });

    testWidgets('Android: predictive back follows the gesture and pops', (
      tester,
    ) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      router.push('/detail');
      await tester.pumpAndSettle();

      await backGesture('startBackGesture', {
        'touchOffset': <double>[5, 300],
        'progress': 0.0,
        'swipeEdge': 0,
      });
      await tester.pump();
      await backGesture('updateBackGestureProgress', {
        'x': 100.0,
        'y': 300.0,
        'progress': 0.4,
        'swipeEdge': 0,
      });
      await tester.pump();

      // Mid-gesture both pages are on screen: the app below is revealed.
      final route = ModalRoute.of(tester.element(find.text('detail page')))!;
      expect(route.popGestureInProgress, isTrue);
      expect(find.text('home page'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => '${w.runtimeType}' == '_PredictiveBackPageTransition',
        ),
        findsWidgets,
      );

      await backGesture('commitBackGesture');
      await tester.pumpAndSettle();

      expect(find.text('detail page'), findsNothing);
      expect(find.text('home page'), findsOneWidget);
      expect(exited(), isFalse);
    });

    group('Android: Back previews the way home from a tab root', () {
      final gesture = TabBackGesture.instance;
      tearDown(() {
        gesture
          ..end()
          ..consumeCommit();
      });

      Future<void> start(WidgetTester tester, {int edge = 0}) async {
        await backGesture('startBackGesture', {
          'touchOffset': <double>[edge == 0 ? 5 : 395, 300],
          'progress': 0.0,
          'swipeEdge': edge,
        });
        await tester.pump();
      }

      Future<void> move(WidgetTester tester, double progress) async {
        await backGesture('updateBackGestureProgress', {
          'touchOffset': <double>[100, 300],
          'progress': progress,
          'swipeEdge': 0,
        });
        await tester.pump();
      }

      testWidgets('Today shows behind the tab; letting go goes there once', (
        tester,
      ) async {
        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();
        router.go(AppRouter.reportsPath);
        await tester.pumpAndSettle();

        await start(tester);
        await move(tester, 0.5);
        expect(gesture.phase, TabBackPhase.dragging);
        expect(gesture.progress, 0.5);
        expect(find.text('home page'), findsOneWidget, reason: 'behind');
        expect(find.text('reports page'), findsOneWidget);

        await backGesture('commitBackGesture');
        await tester.pumpAndSettle();
        expect(find.text('home page'), findsOneWidget);
        expect(find.text('reports page'), findsNothing);
        // The shell went home itself; Back was not run again on Today.
        expect(exited(), isFalse);
        expect(gesture.previewing, isFalse);
        expect(gesture.committed, isFalse, reason: 'picked up and cleared');
      });

      testWidgets('sliding back eases the preview away and stays', (
        tester,
      ) async {
        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();
        router.go(AppRouter.planPath);
        await tester.pumpAndSettle();

        await start(tester, edge: 1);
        expect(gesture.fromLeft, isFalse);
        await move(tester, 0.6);
        await backGesture('cancelBackGesture');
        await tester.pump();
        expect(gesture.phase, TabBackPhase.settling);
        await tester.pump(const Duration(milliseconds: 80));
        expect(gesture.progress, inExclusiveRange(0, 0.6));
        await tester.pumpAndSettle();
        expect(gesture.phase, TabBackPhase.idle);
        expect(find.text('plan page'), findsOneWidget);
        expect(find.text('home page'), findsNothing);
      });

      testWidgets('reduced motion: no preview; Back still goes home', (
        tester,
      ) async {
        await tester.pumpWidget(buildApp(reduceMotion: true));
        await tester.pumpAndSettle();
        router.go(AppRouter.expensesPath);
        await tester.pumpAndSettle();

        await start(tester);
        await move(tester, 0.5);
        expect(gesture.previewing, isFalse);
        expect(find.text('home page'), findsNothing);

        await backGesture('commitBackGesture');
        await tester.pumpAndSettle();
        expect(find.text('home page'), findsOneWidget);
        expect(exited(), isFalse);
      });

      testWidgets('on Today the system keeps Back (it leaves the app)', (
        tester,
      ) async {
        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();
        await start(tester);
        expect(gesture.previewing, isFalse);
      });
    });

    testWidgets('iOS: a swipe from the left edge goes back', (tester) async {
      await tester.pumpWidget(buildApp(platform: TargetPlatform.iOS));
      await tester.pumpAndSettle();
      router.push('/detail');
      await tester.pumpAndSettle();
      expect(find.text('detail page'), findsOneWidget);

      await tester.dragFrom(const Offset(4, 300), const Offset(600, 0));
      await tester.pumpAndSettle();

      expect(find.text('detail page'), findsNothing);
      expect(find.text('home page'), findsOneWidget);
    });

    testWidgets('dialogs open over a page that stays still', (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      router.push('/detail');
      await tester.pumpAndSettle();
      final route =
          ModalRoute.of(tester.element(find.text('detail page')))!
              as AppPageRoute;

      showDialog<void>(
        context: tester.element(find.text('detail page')),
        builder: (_) => const AlertDialog(content: Text('dialog')),
      );
      await tester.pumpAndSettle();

      expect(find.text('dialog'), findsOneWidget);
      expect(route.secondaryAnimation!.value, 0);
    });
  });
}
