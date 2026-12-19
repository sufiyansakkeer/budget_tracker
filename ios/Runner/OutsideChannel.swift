import AppIntents
import Flutter
import UIKit
import WidgetKit
import home_widget
import path_provider_foundation
import shared_preferences_foundation
import sqlite3_flutter_libs

// Monivo's iOS side of the surfaces outside the app (Runner target only).
//
// - `monivo/outside`, the method channel lib/features/outside/data/
//   outside_channel.dart calls: isBackgroundLaunch, reloadControls,
//   beginBackgroundTask / endBackgroundTask, takeLaunchAction,
//   setShortcuts.
// - The plugins home_widget's background engine gets (the engine that runs
//   a widget tap's Dart).
// - What `RecordAgainIntent` does in the app's process: turn the tapped
//   slot into a `monivo://record` request, hand it to Dart through
//   home_widget, read Dart's answer, and leave the widget its Undo or
//   failure row.
//
// Started from AppDelegate's `// outside: P2` block.
enum OutsideBridge {
    /// Call once, from `application(_:didFinishLaunchingWithOptions:)`.
    @MainActor
    static func start(appDelegate: FlutterAppDelegate, application: UIApplication) {
        OutsideChannel.launchedInBackground = application.applicationState == .background
        if let registrar = appDelegate.registrar(forPlugin: "MonivoOutside") {
            OutsideChannel.register(with: registrar)
        }
        if #available(iOS 17.0, *) {
            HomeWidgetBackgroundWorker.setPluginRegistrantCallback { registry in
                OutsideBackgroundPlugins.register(with: registry)
            }
            RecordAgainRunner.perform = { intent in
                await RecordAgainPerformer.perform(intent)
            }
        }
    }
}

// MARK: - The background engine's plugins

/// What home_widget's background engine registers: only what a widget tap's
/// Dart can reach (`ensureOutsideReady` and the slim graph in
/// outside_injection.dart): the App Group store, the database's folder,
/// preferences and SQLite, plus Monivo's own channel.
///
/// home_widget's docs register `GeneratedPluginRegistrant` here. That would
/// also put a second flutter_local_notifications, url_launcher and
/// home_widget instance on the app delegate's lifecycle callbacks, so a
/// notification tap or a URL open could be answered by an engine that has
/// no UI. On iOS the tap's Dart hands its save to the app's own isolate
/// (same process), so none of those plugins are needed. Add a plugin here
/// only when the outside Dart starts calling it.
enum OutsideBackgroundPlugins {
    static func register(with registry: FlutterPluginRegistry) {
        if let r = registry.registrar(forPlugin: "HomeWidgetPlugin") {
            HomeWidgetPlugin.register(with: r)
        }
        if let r = registry.registrar(forPlugin: "PathProviderPlugin") {
            PathProviderPlugin.register(with: r)
        }
        if let r = registry.registrar(forPlugin: "SharedPreferencesPlugin") {
            SharedPreferencesPlugin.register(with: r)
        }
        if let r = registry.registrar(forPlugin: "Sqlite3FlutterLibsPlugin") {
            Sqlite3FlutterLibsPlugin.register(with: r)
        }
        if let r = registry.registrar(forPlugin: "MonivoOutside") {
            OutsideChannel.register(with: r)
        }
    }
}

// MARK: - monivo/outside

enum OutsideChannel {
    static let name = "monivo/outside"

    /// The app was launched in the background (a widget intent woke it).
    static var launchedInBackground = false

    /// Background tasks begun from Dart and not yet ended.
    private static var tasks = Set<Int>()

    static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: name, binaryMessenger: registrar.messenger())
        channel.setMethodCallHandler { call, result in
            handle(call, result: result)
        }
    }

    private static func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        let args = call.arguments as? [String: Any]
        switch call.method {
        case "isBackgroundLaunch":
            // Still in the background: the person hasn't opened the app since
            // the intent woke it. Once they do, Dart's normal start runs.
            result(launchedInBackground && UIApplication.shared.applicationState == .background)

        case "reloadControls":
            if #available(iOS 18.0, *) {
                ControlCenter.shared.reloadAllControls()
            }
            result(nil)

        case "beginBackgroundTask":
            let name = args?["name"] as? String ?? "monivo.outside"
            // The expiry handler needs the id that beginBackgroundTask
            // returns, so it reads it from a box filled in just after.
            let box = BackgroundTaskBox()
            let id = UIApplication.shared.beginBackgroundTask(withName: name) {
                // Time is up: end it, or iOS kills the app.
                endTask(box.raw)
            }
            box.raw = id.rawValue
            if id == .invalid {
                result(nil)
            } else {
                tasks.insert(id.rawValue)
                result(id.rawValue)
            }

        case "endBackgroundTask":
            if let id = args?["id"] as? Int { endTask(id) }
            result(nil)

        case "takeLaunchAction":
            let defaults = OutsideStore.defaults
            let action = defaults.string(forKey: OutsideStore.pendingLaunchKey)
            defaults.removeObject(forKey: OutsideStore.pendingLaunchKey)
            result(action)

        case "setShortcuts":
            let items = (args?["items"] as? [[String: Any]] ?? []).compactMap(shortcutItem)
            UIApplication.shared.shortcutItems = items
            result(nil)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private static func endTask(_ raw: Int) {
        guard tasks.remove(raw) != nil else { return }
        UIApplication.shared.endBackgroundTask(UIBackgroundTaskIdentifier(rawValue: raw))
    }

    /// `{type, title, subtitle?, icon?, uri?}`; `icon` is an SF Symbol name.
    private static func shortcutItem(_ map: [String: Any]) -> UIApplicationShortcutItem? {
        guard let type = map["type"] as? String, let title = map["title"] as? String else { return nil }
        let icon = (map["icon"] as? String).map { UIApplicationShortcutIcon(systemImageName: $0) }
        var info: [String: NSSecureCoding]?
        if let uri = map["uri"] as? String { info = ["uri": uri as NSString] }
        return UIApplicationShortcutItem(
            type: type,
            localizedTitle: title,
            localizedSubtitle: map["subtitle"] as? String,
            icon: icon,
            userInfo: info
        )
    }
}

/// Holds a background task's id for its own expiry handler. Both run on the
/// main thread (UIKit calls the handler there), so the box needs no lock.
private final class BackgroundTaskBox: @unchecked Sendable {
    var raw = UIBackgroundTaskIdentifier.invalid.rawValue
}

// MARK: - Record again, in the app's process

/// Runs `RecordAgainIntent` in the app's process, not the widget
/// extension's: only the app's copy of the intent has this conformance (see
/// RecordAgainIntent.swift). Deprecated in the iOS 26 SDK in favour of
/// `supportedModes`; it still works there. **Verify** on an iOS 26 device
/// that a cold tap still wakes the app.
@available(iOS 17.0, *)
extension RecordAgainIntent: ForegroundContinuableIntent {}

@available(iOS 17.0, *)
enum RecordAgainPerformer {
    /// How long a tap waits for Dart. A cold tap starts the app's engine,
    /// opens the database and starts home_widget's engine: about a second
    /// on a recent phone. Past this the widget says it failed, and Dart
    /// refuses the request if it still arrives (`until`).
    static let deadline: TimeInterval = 20

    /// home_widget stores this once Dart registers its callback; its
    /// `run` force-casts it, so a tap before the app's first start would
    /// crash the app without this check.
    private static let dispatcherKey = "home_widget.internal.background.dispatcher"

    static func perform(_ intent: RecordAgainIntent) async {
        let defaults = OutsideStore.defaults
        let payload = OutsidePayload.load()
        let slot = intent.slot
        let op = RecordAgainOp(rawValue: intent.op) ?? .record
        let token = UUID().uuidString
        let until = Date().addingTimeInterval(deadline)
        let untilMs = String(Int64(until.timeIntervalSince1970 * 1000))

        guard defaults.object(forKey: dispatcherKey) != nil else {
            finish(failedFor: op, slot: slot, payload: payload)
            return
        }

        // What the widget showed, so the record is exactly what was tapped.
        let item = payload?.item(slot: slot)
        var url: URL?
        switch op {
        case .record:
            if let item, var parts = URLComponents(string: item.uri) {
                var query = parts.queryItems ?? []
                query.append(URLQueryItem(name: "key", value: UUID().uuidString))
                query.append(URLQueryItem(name: "src", value: "widget"))
                query.append(URLQueryItem(name: "reply", value: token))
                query.append(URLQueryItem(name: "until", value: untilMs))
                parts.queryItems = query
                url = parts.url
            }
        case .undo:
            if let id = intent.expenseId ?? RecordAgainTap.load()?.expenseId {
                var parts = URLComponents()
                parts.scheme = "monivo"
                parts.host = "undo"
                parts.queryItems = [
                    URLQueryItem(name: "id", value: id),
                    URLQueryItem(name: "src", value: "widget"),
                    URLQueryItem(name: "reply", value: token),
                    URLQueryItem(name: "until", value: untilMs),
                ]
                url = parts.url
            }
        }
        guard let url else {
            finish(failedFor: op, slot: slot, payload: payload)
            return
        }

        let answered = await run(url, within: deadline)
        let replyKey = OutsideStore.replyPrefix + token
        let reply = answered ? Reply.read(defaults.string(forKey: replyKey)) : nil
        defaults.removeObject(forKey: replyKey)

        switch (op, reply?.ok == true) {
        case (.record, true):
            RecordAgainTap(
                status: .added, slot: slot, expenseId: reply?.id,
                words: item?.added ?? "",
                detail: item?.after?.over == true ? item?.after?.stays : nil,
                undoSpoken: item?.undoSpoken,
                baseUpdatedAt: payload?.updatedAt,
                until: Date().addingTimeInterval(RecordAgainTap.undoFor)
            ).save()
        case (.undo, true):
            // The figures go back with the app's refresh; Record again returns.
            RecordAgainTap.clear()
        default:
            finish(failedFor: op, slot: slot, payload: payload, reload: false)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: OutsideStore.widgetKind)
    }

    /// A record that didn't happen shows the failure line; an Undo that
    /// didn't happen keeps its row, so it can be tried again.
    private static func finish(
        failedFor op: RecordAgainOp, slot: Int, payload: OutsidePayload?, reload: Bool = true
    ) {
        if op == .record {
            RecordAgainTap.failed(slot: slot, payload: payload).save()
        }
        if reload { WidgetCenter.shared.reloadTimelines(ofKind: OutsideStore.widgetKind) }
    }

    /// Hands [url] to Dart through home_widget, giving up after [seconds].
    /// True when Dart finished with it.
    private static func run(_ url: URL, within seconds: TimeInterval) async -> Bool {
        let once = Once()
        return await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in
            Task {
                // Waits for home_widget's engine (started when Dart registers
                // its callback), then for the Dart callback to return.
                await HomeWidgetBackgroundWorker.run(url: url, appGroup: OutsideStore.appGroup)
                if once.claim() { done.resume(returning: true) }
            }
            Task {
                try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                if once.claim() { done.resume(returning: false) }
            }
        }
    }

    /// Dart's `{status, ok, id}`.
    private struct Reply: Decodable {
        let ok: Bool
        let id: String?

        static func read(_ json: String?) -> Reply? {
            guard let data = json?.data(using: .utf8) else { return nil }
            return try? JSONDecoder().decode(Reply.self, from: data)
        }
    }

    /// The first caller wins.
    private final class Once: @unchecked Sendable {
        private let lock = NSLock()
        private var claimed = false

        func claim() -> Bool {
            lock.lock()
            defer { lock.unlock() }
            if claimed { return false }
            claimed = true
            return true
        }
    }
}
