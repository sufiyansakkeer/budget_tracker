import Flutter
import UIKit
import UserNotifications
import flutter_local_notifications
import flutter_timezone

// outside: P6 – the today notification on iOS (IMPLEMENT.md §3.2.1).
//
// - `monivo/notification_categories`: Dart registers the actions of each
//   post as its own category (flutter_local_notifications registers
//   categories only at initialize), and removes delivered notifications
//   without touching pending ones.
// - flutter_local_notifications' plugin registrant: the plugins a
//   notification action's background engine needs, and no more (as P2's
//   `OutsideBackgroundPlugins` does for home_widget's engine).
//
// Started from AppDelegate's `// outside: P6` block.
enum NotificationActions {
    /// Call once, from `application(_:didFinishLaunchingWithOptions:)`.
    static func start(appDelegate: FlutterAppDelegate) {
        if let registrar = appDelegate.registrar(forPlugin: NotificationCategories.pluginKey) {
            NotificationCategories.register(with: registrar)
        }
        // Required for background actions (the plugin's README): without it
        // the action's engine has no plugins and its Dart can't save.
        FlutterLocalNotificationsPlugin.setPluginRegistrantCallback { registry in
            NotificationBackgroundPlugins.register(with: registry)
        }
    }
}

/// What a notification action's background engine registers: what
/// `notificationBackgroundHandler` reaches. The outside save's own set
/// (P2), the notification plugin (to re-post), the time zone (the end of
/// the Undo window is scheduled), and the categories channel.
enum NotificationBackgroundPlugins {
    static func register(with registry: FlutterPluginRegistry) {
        OutsideBackgroundPlugins.register(with: registry)
        if let r = registry.registrar(forPlugin: "FlutterLocalNotificationsPlugin") {
            FlutterLocalNotificationsPlugin.register(with: r)
        }
        if let r = registry.registrar(forPlugin: "FlutterTimezonePlugin") {
            FlutterTimezonePlugin.register(with: r)
        }
        if let r = registry.registrar(forPlugin: NotificationCategories.pluginKey) {
            NotificationCategories.register(with: r)
        }
    }
}

enum NotificationCategories {
    static let pluginKey = "MonivoNotificationCategories"
    static let channelName = "monivo/notification_categories"

    /// flutter_local_notifications sends an action to the background engine
    /// unless its id is in this list (FlutterLocalNotificationsPlugin.m).
    static let foregroundKey =
        "dexterous.com/flutter/local_notifications/foreground_action_identifiers"

    static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: channelName,
            binaryMessenger: registrar.messenger()
        )
        channel.setMethodCallHandler { call, result in
            let args = call.arguments as? [String: Any] ?? [:]
            switch call.method {
            case "setCategories":
                setCategories(args)
                result(nil)
            case "removeDelivered":
                let ids = args["ids"] as? [String] ?? []
                UNUserNotificationCenter.current()
                    .removeDeliveredNotifications(withIdentifiers: ids)
                result(nil)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    /// Replaces every category with `categories` (the call replaces the
    /// whole set, so Dart always sends all of them) and records which
    /// action ids open the app.
    private static func setCategories(_ args: [String: Any]) {
        let raw = args["categories"] as? [[String: Any]] ?? []
        var categories = Set<UNNotificationCategory>()
        for category in raw {
            guard let id = category["id"] as? String else { continue }
            let actions = (category["actions"] as? [[String: Any]] ?? []).compactMap(action)
            categories.insert(
                UNNotificationCategory(
                    identifier: id,
                    actions: actions,
                    intentIdentifiers: [],
                    // A swipe reaches Dart (the plugin's background engine,
                    // no action id), so the Undo end never brings it back.
                    options: [.customDismissAction]
                )
            )
        }
        UNUserNotificationCenter.current().setNotificationCategories(categories)
        let foreground = args["foreground"] as? [String] ?? []
        UserDefaults.standard.set(foreground, forKey: foregroundKey)
    }

    private static func action(_ map: [String: Any]) -> UNNotificationAction? {
        guard let id = map["id"] as? String, let title = map["title"] as? String else {
            return nil
        }
        var options: UNNotificationActionOptions = []
        if map["foreground"] as? Bool == true { options.insert(.foreground) }
        if map["auth"] as? Bool == true { options.insert(.authenticationRequired) }
        if map["type"] as? String == "text" {
            return UNTextInputNotificationAction(
                identifier: id,
                title: title,
                options: options,
                textInputButtonTitle: map["button"] as? String ?? "Add",
                textInputPlaceholder: map["placeholder"] as? String ?? ""
            )
        }
        return UNNotificationAction(identifier: id, title: title, options: options)
    }
}
