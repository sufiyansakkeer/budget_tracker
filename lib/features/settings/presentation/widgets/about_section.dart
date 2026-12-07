import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/constants/build_flags.dart';
import '../../../../core/widgets/app_snack.dart';
import '../../../../core/widgets/line_outline_button.dart';
import '../../../app_update/domain/entities/app_update_result.dart';
import '../../../app_update/presentation/bloc/app_update_bloc.dart';
import '../../../app_update/presentation/bloc/app_update_event.dart';
import '../../../app_update/presentation/bloc/app_update_state.dart';
import '../../../app_update/presentation/widgets/update_dialog_service.dart';
import 'settings_section.dart';
import 'settings_tile.dart';

/// The installed version with where updates stand, and the licence page.
///
/// Reads [AppUpdateBloc] from the tree. The version row says "Up to date"
/// only after a check that worked: a launch check that failed leaves the
/// bloc at [AppUpdateInitial], and then the row says nothing about updates.
class AboutSection extends StatefulWidget {
  const AboutSection({super.key});

  @override
  State<AboutSection> createState() => _AboutSectionState();
}

class _AboutSectionState extends State<AboutSection> {
  /// Kept once read, so a rebuild (theme change, settings reload) or a
  /// return to Settings never blanks the version to "…" and fills it in
  /// again. The value is cached rather than the future: a future completes
  /// in the zone that created it, which a later test's zone never drains.
  static PackageInfo? _info;

  bool _isLaunching = false;

  @override
  void initState() {
    super.initState();
    if (_info == null) {
      PackageInfo.fromPlatform().then((info) {
        _info = info;
        if (mounted) setState(() {});
      }, onError: (Object _) {});
    }
  }

  Future<void> _getUpdate(AppUpdateResult result) async {
    if (_isLaunching) return;
    if (result.releaseUrl.trim().isEmpty) {
      AppSnack.show(context, 'This update has no release page.');
      return;
    }
    setState(() => _isLaunching = true);
    final opened = await UpdateDialogService.viewRelease(result);
    if (!mounted) return;
    setState(() => _isLaunching = false);
    if (!opened) {
      AppSnack.show(context, "Couldn't open the release page. Try again.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    final appName = info?.appName ?? 'Monivo';
    final version = info == null
        ? '…'
        : '${info.version}'
              '${info.buildNumber.isNotEmpty ? ' (${info.buildNumber})' : ''}';
    return BlocBuilder<AppUpdateBloc, AppUpdateState>(
      builder: (context, update) {
        final available = update is AppUpdateAvailable ? update.result : null;
        return SettingsSection(
          title: 'About',
          // Store builds leave updates to the store.
          footer:
              !BuildFlags.checksGitHubForUpdates ||
                  update is AppUpdateChecking ||
                  available != null
              ? null
              : TextButton(
                  key: const Key('settingsCheckForUpdates'),
                  onPressed: () => context.read<AppUpdateBloc>().add(
                    const AppUpdateManualCheck(),
                  ),
                  child: const Text('Check for updates'),
                ),
          children: [
            SettingsTile(
              key: const Key('settingsVersion'),
              icon: Icons.info_outline_rounded,
              title: '$appName $version',
              state: available == null
                  ? null
                  : '${available.latestVersion} is out. Nothing installs by '
                        'itself.',
              subtitle: switch (update) {
                AppUpdateChecking() => 'Checking for updates…',
                AppUpdateUpToDate() => 'Up to date',
                AppUpdateCheckFailed() => "Couldn't check for updates",
                _ => null,
              },
              trailing: available == null
                  ? null
                  : LineOutlineButton(
                      key: const Key('settingsGetUpdate'),
                      label: 'Get ${available.latestVersion}',
                      onPressed: _isLaunching
                          ? null
                          : () => _getUpdate(available),
                    ),
            ),
            SettingsTile(
              icon: Icons.description_outlined,
              title: 'Open source licenses',
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showLicensePage(
                context: context,
                applicationName: appName,
                applicationVersion: info?.version,
              ),
            ),
          ],
        );
      },
    );
  }
}
