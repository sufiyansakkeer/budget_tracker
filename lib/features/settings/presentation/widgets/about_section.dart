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
import '../../../../l10n/l10n.dart';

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
      AppSnack.show(context, context.l10n.settingsNoReleasePage);
      return;
    }
    setState(() => _isLaunching = true);
    final opened = await UpdateDialogService.viewRelease(result);
    if (!mounted) return;
    setState(() => _isLaunching = false);
    if (!opened) {
      AppSnack.show(context, context.l10n.settingsReleasePageFailed);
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
        final l10n = context.l10n;
        final available = update is AppUpdateAvailable ? update.result : null;
        return SettingsSection(
          title: l10n.settingsAbout,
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
                  child: Text(l10n.settingsCheckUpdates),
                ),
          children: [
            SettingsTile(
              key: const Key('settingsVersion'),
              icon: Icons.info_outline_rounded,
              title: '$appName $version',
              state: available == null
                  ? null
                  : l10n.settingsUpdateOut(available.latestVersion),
              subtitle: switch (update) {
                AppUpdateChecking() => l10n.settingsCheckingUpdates,
                AppUpdateUpToDate() => l10n.settingsUpToDate,
                AppUpdateCheckFailed() => l10n.settingsCheckFailed,
                _ => null,
              },
              trailing: available == null
                  ? null
                  : LineOutlineButton(
                      key: const Key('settingsGetUpdate'),
                      label: l10n.settingsGetVersion(available.latestVersion),
                      onPressed: _isLaunching
                          ? null
                          : () => _getUpdate(available),
                    ),
            ),
            SettingsTile(
              icon: Icons.description_outlined,
              title: l10n.settingsLicenses,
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
