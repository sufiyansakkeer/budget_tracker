/// Flags fixed when the app is built (`--dart-define`).
abstract final class BuildFlags {
  /// A build for an app store: `--dart-define=STORE_BUILD=true`.
  ///
  /// The store updates the app, so a store build never checks GitHub for a
  /// newer release: no check on launch, no update dialog and no "Check for
  /// updates" in Settings. GitHub release builds leave it unset (false) and
  /// keep the check.
  static const bool storeBuild = bool.fromEnvironment('STORE_BUILD');

  /// Whether the app checks GitHub for a newer release.
  static const bool checksGitHubForUpdates = !storeBuild;
}
