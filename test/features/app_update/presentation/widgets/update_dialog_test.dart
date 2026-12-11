import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:monivo/features/app_update/domain/entities/app_update_result.dart';
import 'package:monivo/features/app_update/domain/entities/update_status.dart';
import 'package:monivo/features/app_update/presentation/widgets/update_dialog.dart';
import 'package:monivo/features/app_update/presentation/widgets/update_dialog_service.dart';
import 'package:monivo/features/app_update/presentation/widgets/update_prompt_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppUpdateResult testResult;

  setUp(() {
    UpdateDialogService.resetGuard();
    SharedPreferences.setMockInitialValues({});
    testResult = const AppUpdateResult(
      status: UpdateStatus.updateAvailable,
      currentVersion: '1.0.0',
      latestVersion: '1.1.0',
      releaseUrl: 'https://github.com/test/repo/releases/tag/v1.1.0',
      releaseTitle: 'Release 1.1.0',
      releaseNotes: '- Fixed bug A\n- Added feature B',
    );
  });

  /// Build a test app using the service's own root navigator key so that
  /// [UpdateDialogService.show] can locate the Navigator.
  Widget buildTestableApp() {
    return MaterialApp(
      navigatorKey: UpdateDialogService.rootNavigatorKey,
      home: const Scaffold(),
    );
  }

  testWidgets('shows update dialog with correct title', (tester) async {
    await tester.pumpWidget(buildTestableApp());
    await tester.pumpAndSettle();

    UpdateDialogService.show(testResult);
    await tester.pumpAndSettle();

    expect(find.text('Update available'), findsOneWidget);
  });

  testWidgets('displays current and latest version', (tester) async {
    await tester.pumpWidget(buildTestableApp());
    await tester.pumpAndSettle();

    UpdateDialogService.show(testResult);
    await tester.pumpAndSettle();

    expect(find.text('v1.0.0'), findsOneWidget);
    expect(find.text('v1.1.0'), findsWidgets);
  });

  testWidgets('displays release notes', (tester) async {
    await tester.pumpWidget(buildTestableApp());
    await tester.pumpAndSettle();

    UpdateDialogService.show(testResult);
    await tester.pumpAndSettle();

    expect(find.text("What's new"), findsOneWidget);
    expect(find.textContaining('Fixed bug A'), findsOneWidget);
  });

  testWidgets('has Update and Later buttons', (tester) async {
    await tester.pumpWidget(buildTestableApp());
    await tester.pumpAndSettle();

    UpdateDialogService.show(testResult);
    await tester.pumpAndSettle();

    expect(find.text('Update'), findsOneWidget);
    expect(find.text('Later'), findsOneWidget);
  });

  testWidgets('Later button dismisses dialog', (tester) async {
    await tester.pumpWidget(buildTestableApp());
    await tester.pumpAndSettle();

    UpdateDialogService.show(testResult);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();

    expect(find.text('Update available'), findsNothing);
  });

  testWidgets('dialog is not dismissible by tapping outside', (tester) async {
    await tester.pumpWidget(buildTestableApp());
    await tester.pumpAndSettle();

    UpdateDialogService.show(testResult);
    await tester.pumpAndSettle();

    // Try to tap outside the dialog
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Dialog should still be visible (barrierDismissible: false)
    expect(find.text('Update available'), findsOneWidget);
  });

  testWidgets('hides release notes section when notes are empty', (
    tester,
  ) async {
    final noNotesResult = const AppUpdateResult(
      status: UpdateStatus.updateAvailable,
      currentVersion: '1.0.0',
      latestVersion: '1.1.0',
      releaseUrl: 'https://example.com',
      releaseTitle: 'Release',
      releaseNotes: '',
    );

    await tester.pumpWidget(buildTestableApp());
    await tester.pumpAndSettle();

    UpdateDialogService.show(noNotesResult);
    await tester.pumpAndSettle();

    expect(find.text("What's new"), findsNothing);
  });

  testWidgets('prevents duplicate dialogs', (tester) async {
    await tester.pumpWidget(buildTestableApp());
    await tester.pumpAndSettle();

    UpdateDialogService.show(testResult);
    await tester.pumpAndSettle();

    // Show again — should be blocked by the guard
    UpdateDialogService.show(testResult);
    await tester.pumpAndSettle();

    // Should still have exactly one dialog
    expect(find.text('Update available'), findsOneWidget);
  });

  testWidgets('guard resets after dialog is dismissed', (tester) async {
    await tester.pumpWidget(buildTestableApp());
    await tester.pumpAndSettle();

    UpdateDialogService.show(testResult);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();

    // Guard should be cleared — show again
    UpdateDialogService.show(testResult);
    await tester.pumpAndSettle();

    expect(find.text('Update available'), findsOneWidget);
  });

  group('on launch', () {
    var now = DateTime(2026, 10, 10, 9);

    setUp(() {
      now = DateTime(2026, 10, 10, 9);
      UpdatePromptPolicy.clock = () => now;
    });

    tearDown(() => UpdatePromptPolicy.clock = DateTime.now);

    Future<bool> notFromWidget() async => false;

    /// Shows the launch dialog, as main does, and says whether it appeared.
    Future<bool> launch(
      WidgetTester tester, {
      AppUpdateResult? result,
      Future<bool> Function()? openedFromWidget,
    }) async {
      UpdateDialogService.resetGuard();
      await UpdateDialogService.showOnLaunch(
        result ?? testResult,
        openedFromWidget: openedFromWidget ?? notFromWidget,
      );
      await tester.pumpAndSettle();
      return find.text('Update available').evaluate().isNotEmpty;
    }

    testWidgets('"Later" keeps it away for a day', (tester) async {
      await tester.pumpWidget(buildTestableApp());
      expect(await launch(tester), isTrue);
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(find.text('Update available'), findsNothing);

      // The next cold starts that day.
      now = now.add(const Duration(hours: 23));
      expect(await launch(tester), isFalse);

      now = now.add(const Duration(hours: 1));
      expect(await launch(tester), isTrue);
    });

    testWidgets('"Skip this version" keeps it away until a newer release', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestableApp());
      expect(await launch(tester), isTrue);
      await tester.tap(find.text('Skip this version'));
      await tester.pumpAndSettle();
      expect(find.text('Update available'), findsNothing);

      now = now.add(const Duration(days: 30));
      expect(await launch(tester), isFalse);

      const newer = AppUpdateResult(
        status: UpdateStatus.updateAvailable,
        currentVersion: '1.0.0',
        latestVersion: '1.2.0',
        releaseUrl: 'https://github.com/test/repo/releases/tag/v1.2.0',
      );
      expect(await launch(tester, result: newer), isTrue);
    });

    testWidgets('never over a widget or notification link', (tester) async {
      await tester.pumpWidget(buildTestableApp());
      expect(await launch(tester, openedFromWidget: () async => true), isFalse);
    });

    testWidgets('only on Home: never during onboarding or on a linked screen', (
      tester,
    ) async {
      final router = GoRouter(
        navigatorKey: UpdateDialogService.rootNavigatorKey,
        initialLocation: '/onboarding',
        routes: [
          for (final path in ['/onboarding', '/app/home', '/app/expenses/add'])
            GoRoute(
              path: path,
              builder: (context, state) => Scaffold(body: Text(path)),
            ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(await launch(tester), isFalse);

      router.go('/app/expenses/add');
      await tester.pumpAndSettle();
      expect(await launch(tester), isFalse);

      router.go('/app/home');
      await tester.pumpAndSettle();
      expect(await launch(tester), isTrue);
    });

    testWidgets('the dialog scrolls at large text in landscape', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: UpdateDialogService.rootNavigatorKey,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(),
        ),
      );
      UpdateDialogService.show(testResult);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // The buttons stay pinned while the words scroll.
      for (final label in ['Later', 'Update', 'Skip this version']) {
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      await tester.scrollUntilVisible(
        find.textContaining('Fixed bug A'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Fixed bug A').hitTestable(), findsOneWidget);
    });

    testWidgets('"Update" keeps it away for a day once the page opens', (
      tester,
    ) async {
      final opened = <Uri>[];
      UpdateDialog.launch = (uri) async {
        opened.add(uri);
        return true;
      };
      addTearDown(() => UpdateDialog.launch = _realLaunch);
      await tester.pumpWidget(buildTestableApp());
      expect(await launch(tester), isTrue);

      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();
      expect(opened, [Uri.parse(testResult.releaseUrl)]);
      expect(find.text('Update available'), findsNothing);

      now = now.add(const Duration(hours: 23));
      expect(await launch(tester), isFalse);
      now = now.add(const Duration(hours: 1));
      expect(await launch(tester), isTrue);
    });

    testWidgets('Back keeps it away for a day', (tester) async {
      await tester.pumpWidget(buildTestableApp());
      expect(await launch(tester), isTrue);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Update available'), findsNothing);

      now = now.add(const Duration(hours: 23));
      expect(await launch(tester), isFalse);
      now = now.add(const Duration(hours: 1));
      expect(await launch(tester), isTrue);
    });
  });

  group('when the page can\'t open', () {
    final copied = <String>[];

    setUp(() {
      copied.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copied.add((call.arguments as Map)['text'] as String);
            }
            return null;
          });
    });

    tearDown(() {
      UpdateDialog.launch = _realLaunch;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    testWidgets('it says so inside the dialog, with Copy link', (tester) async {
      UpdateDialog.launch = (_) async => false;
      await tester.pumpWidget(buildTestableApp());
      UpdateDialogService.show(testResult);
      await tester.pumpAndSettle();
      final updateAt = tester.getCenter(find.text('Update'));

      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();

      // Inside the dialog, above its buttons, not a notice under the scrim.
      expect(find.byType(SnackBar), findsNothing);
      final failure = find.text(UpdateDialog.openFailed);
      expect(
        find.descendant(of: find.byType(Dialog), matching: failure),
        findsOneWidget,
      );
      expect(
        tester.getBottomLeft(failure).dy,
        lessThan(tester.getTopLeft(find.text('Later')).dy),
      );
      // The dialog grew upwards: Update stays where it was.
      expect(tester.getCenter(find.text('Update')), updateAt);
      // Only the sentence is the live region.
      expect(
        find.ancestor(
          of: failure,
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.liveRegion == true,
          ),
        ),
        findsOneWidget,
      );
      // Copy link sits under the sentence, start-aligned with it.
      final copy = find.text(UpdateDialog.copyLink);
      expect(tester.getTopLeft(copy).dx, tester.getTopLeft(failure).dx);
      expect(
        tester.getSize(find.byKey(const Key('updateCopyLink'))).height,
        greaterThanOrEqualTo(48),
      );

      await tester.tap(copy);
      await tester.pump();
      expect(copied, [testResult.releaseUrl]);
      expect(find.text(UpdateDialog.linkCopied), findsOneWidget);
      expect(find.text(UpdateDialog.copyLink), findsNothing);

      await tester.pump(const Duration(seconds: 2));
      expect(find.text(UpdateDialog.copyLink), findsOneWidget);
      // Still open: the dialog waits for an answer.
      expect(find.text('Update available'), findsOneWidget);
    });

    for (final (url, words) in [
      ('', UpdateDialog.noReleasePage),
      ('ftp://example.com/release', UpdateDialog.invalidLink),
    ]) {
      testWidgets('"$words" in the same place, with no Copy link', (
        tester,
      ) async {
        await tester.pumpWidget(buildTestableApp());
        UpdateDialogService.show(
          AppUpdateResult(
            status: UpdateStatus.updateAvailable,
            currentVersion: '1.0.0',
            latestVersion: '1.1.0',
            releaseUrl: url,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Update'));
        await tester.pumpAndSettle();

        expect(find.byType(SnackBar), findsNothing);
        expect(
          find.descendant(of: find.byType(Dialog), matching: find.text(words)),
          findsOneWidget,
        );
        expect(find.text(UpdateDialog.copyLink), findsNothing);
      });
    }
  });
}

final Future<bool> Function(Uri) _realLaunch = UpdateDialog.launch;
