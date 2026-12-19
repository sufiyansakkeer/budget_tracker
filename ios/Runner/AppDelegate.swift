import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  /// App lock is on: cover the app whenever it stops being active, so the
  /// app switcher's card and snapshot show no figures.
  private var recentsProtected = false

  /// An unlock prompt is up (Face ID makes the app inactive too); the lock
  /// screen under it shows nothing private, so it is not covered.
  private var authenticating = false

  private var privacyCover: UIView?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    registerRecentsPrivacy()
    // outside: P2 ── monivo/outside, home_widget's background-engine
    // plugins, and the hook RecordAgainIntent runs (OutsideChannel.swift).
    OutsideBridge.start(appDelegate: self, application: application)
    // end outside: P2
    // outside: P6 ── the today notification's categories channel and its
    // actions' background-engine plugins (NotificationCategories.swift).
    NotificationActions.start(appDelegate: self)
    // end outside: P6
    // outside: P4 ── the Home Screen quick actions' nudge to Dart
    // (QuickActions.swift).
    QuickActions.start(appDelegate: self)
    // end outside: P4
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // outside: P4 ── a Home Screen quick action, cold or warm: with no scene
  // manifest iOS calls this on both (didFinishLaunching returns true). Not
  // Monivo's: the plugins' turn.
  override func application(
    _ application: UIApplication,
    performActionFor shortcutItem: UIApplicationShortcutItem,
    completionHandler: @escaping (Bool) -> Void
  ) {
    if QuickActions.perform(shortcutItem) {
      completionHandler(true)
      return
    }
    super.application(
      application, performActionFor: shortcutItem, completionHandler: completionHandler)
  }
  // end outside: P4

  private func registerRecentsPrivacy() {
    guard let registrar = self.registrar(forPlugin: "MonivoRecentsPrivacy") else { return }
    let channel = FlutterMethodChannel(
      name: "monivo/privacy",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "setRecentsProtected",
        let args = call.arguments as? [String: Any]
      else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.recentsProtected = args["protect"] as? Bool ?? false
      self?.authenticating = args["authenticating"] as? Bool ?? false
      if self?.recentsProtected != true { self?.removePrivacyCover() }
      result(nil)
    }
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(coverForAppSwitcher),
      name: UIApplication.willResignActiveNotification,
      object: nil
    )
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(uncoverAfterAppSwitcher),
      name: UIApplication.didBecomeActiveNotification,
      object: nil
    )
  }

  @objc private func coverForAppSwitcher() {
    guard recentsProtected, !authenticating, privacyCover == nil,
      let window = self.window
    else { return }
    // The launch screen, so the card looks like Monivo opening.
    let cover =
      UIStoryboard(name: "LaunchScreen", bundle: nil)
      .instantiateInitialViewController()?.view ?? UIView()
    if cover.backgroundColor == nil { cover.backgroundColor = .systemBackground }
    cover.frame = window.bounds
    cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    window.addSubview(cover)
    privacyCover = cover
  }

  @objc private func uncoverAfterAppSwitcher() {
    removePrivacyCover()
  }

  private func removePrivacyCover() {
    privacyCover?.removeFromSuperview()
    privacyCover = nil
  }
}
