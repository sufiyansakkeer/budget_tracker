import Flutter
import UIKit

// Shortcuts A, "Your usuals, one tap", on iOS (IMPLEMENT.md §3.4; Runner
// target only).
//
// Dart sets the Home Screen quick actions (`monivo/outside.setShortcuts`,
// OutsideChannel.swift): up to three usuals ("Add Lunch ₹120", subtitle
// "1 today · Ravi’s canteen"), then New expense. A quick action always opens
// the app. This turns the chosen one into a one-shot launch action in the
// App Group (`OutsideStore.pendingLaunchKey`; the iOS 18 control keeps its
// own), which Dart takes once (`monivo/outside.takeLaunchAction`):
//
// - a usual: its `monivo://record?…` URI with `key` (made here, once per
//   activation, so a repeated delivery is recorded once) and `src=shortcut`;
// - New expense: `quickAdd`.
//
// This app has no UIScene lifecycle (no `UIApplicationSceneManifest`), so
// iOS delivers the item to `application(_:performActionFor:completionHandler:)`
// on a cold launch (after `didFinishLaunching` returns true) and a warm one
// alike: AppDelegate's `// outside: P4` block calls [QuickActions.perform]
// there and nowhere else. If the app moves to scenes, this moves to
// `scene(_:willConnectTo:options:)` and `windowScene(_:performActionFor:)`.
enum QuickActions {
    /// New expense's type; a usual's starts with [usualPrefix].
    static let newExpenseType = "new"
    static let usualPrefix = "usual:"

    /// Monivo's native → Dart nudge: a launch action is waiting.
    static let channelName = "monivo/quick_actions"

    private static var channel: FlutterMethodChannel?

    /// Call once, from `application(_:didFinishLaunchingWithOptions:)`.
    @MainActor
    static func start(appDelegate: FlutterAppDelegate) {
        guard let registrar = appDelegate.registrar(forPlugin: "MonivoQuickActions") else { return }
        channel = FlutterMethodChannel(name: channelName, binaryMessenger: registrar.messenger())
    }

    /// Stores [item] for Dart; false when it isn't one of Monivo's.
    static func perform(_ item: UIApplicationShortcutItem) -> Bool {
        guard let action = launchAction(for: item) else { return false }
        OutsideStore.defaults.set(action, forKey: OutsideStore.pendingLaunchKey)
        // Warm: Dart takes it now. Cold: Dart isn't listening yet and takes
        // it as it starts (the slot is one-shot, so it is handled once).
        channel?.invokeMethod("launchAction", arguments: nil)
        return true
    }

    static func launchAction(for item: UIApplicationShortcutItem) -> String? {
        if item.type == newExpenseType { return "quickAdd" }
        guard item.type.hasPrefix(usualPrefix),
            let uri = item.userInfo?["uri"] as? String,
            var parts = URLComponents(string: uri)
        else { return nil }
        var query = parts.queryItems ?? []
        query.removeAll { $0.name == "key" || $0.name == "src" }
        query.append(URLQueryItem(name: "key", value: UUID().uuidString))
        query.append(URLQueryItem(name: "src", value: "shortcut"))
        parts.queryItems = query
        return parts.url?.absoluteString
    }
}
