import AppIntents
import Foundation

// Record again on the home-screen widget (iOS 17+), and what the app and the
// widget extension share about it.
//
// TARGET MEMBERSHIP: Runner AND MonivoWidget. The widget needs the intent's
// type to draw `Button(intent:)`; the app is where it runs.
//
// ── Why this file has no `import home_widget` (the shared-intent route) ──
// home_widget's docs put `HomeWidgetBackgroundWorker.run` straight into
// `perform()` and add `pod 'home_widget'` to the widget extension so this
// shared file compiles there. That Podfile target broke CocoaPods here
// before (see the Podfile's note), and the project must stay SPM-off.
// IMPLEMENT.md's first idea was `#if canImport(home_widget)` around the
// call. That depends on what the extension's module search paths happen to
// see: if Xcode ever finds the pod's module for the extension, the
// extension links home_widget and Flutter.framework, which dyld then loads
// into a process with a ~30 MB limit, and nothing at compile time says so.
//
// So the intent here only knows a hook, `RecordAgainRunner.perform`, which
// the app installs at launch (OutsideChannel.swift, Runner only, the one
// file that imports home_widget). The extension compiles and links nothing
// new and never needs the hook, because `perform()` never runs there: the
// app's copy of the intent conforms to `ForegroundContinuableIntent` and the
// extension's doesn't, which tells the system to run the intent in the
// app's process (home_widget's documented trick), waking the app in the
// background when it isn't running. The extension can't open the drift
// database in the app's Documents anyway.
//
// home_widget writes that conformance here with
// `@available(iOSApplicationExtension, unavailable)`. With this project's
// iOS 15 deployment target and the intent at iOS 17, swiftc rejects that
// attribute pair under `-application-extension` ("only available in iOS
// 17.0 or newer"), so the conformance lives in OutsideChannel.swift, which
// only the app compiles. Each target ends up with the same code as
// home_widget's version.
//
// The cost is one ordering question: an intent that wakes the app may reach
// `perform()` before `application(_:didFinishLaunchingWithOptions:)` has
// installed the hook, so `RecordAgainRunner.run` waits up to 5 s for it.

/// The App Group store the app, the widget and (later) the controls share.
enum OutsideStore {
    static let appGroup = "group.com.sufiyan.monivo"

    /// What the surfaces outside the app read (Dart's `OutsidePayload`, v1).
    static let payloadKey = "monivo_outside"

    /// The widget's last Record again tap (`RecordAgainTap`).
    static let tapKey = "monivo_widget_tap"

    /// Dart's answer to one request (`OutsideReplies` in
    /// outside_background.dart), suffixed with the request's token.
    static let replyPrefix = "monivo_outside_reply."

    /// A surface's request to open the app somewhere (an iOS quick action
    /// or control writes it, then the app takes it once at launch).
    static let pendingLaunchKey = "monivo_pending_launch"

    /// The widget's kind, for timeline reloads.
    static let widgetKind = "MonivoWidget"

    static var defaults: UserDefaults { UserDefaults(suiteName: appGroup) ?? .standard }
}

// MARK: - The outside payload (the parts the widget and the intent read)

/// `monivo_outside`, version 1 (lib/features/outside/data/outside_payload.dart).
/// Every string is Dart's; nothing here formats money or builds a sentence.
struct OutsidePayload: Decodable {
    let v: Int
    let state: String
    /// yyyy-MM-dd: the day the items may be recorded on.
    let asOf: String
    /// Changes on every refresh; the widget compares it with the tap's.
    let updatedAt: String?
    let locked: Bool?
    let now: Figures?
    let recordAgain: RecordAgain?
    /// `light` / `dark`: spent, rest, over, track (#AARRGGBB).
    let lineColors: [String: [String: String]]?

    static let version = 1

    struct RecordAgain: Decodable {
        let title: String
        let failed: String
        let undo: String
        let namesHidden: String?
        let empty: String?
        let items: [Item]
    }

    struct Item: Decodable {
        let slot: Int
        let id: String
        /// monivo://record?… without key and source.
        let uri: String
        let amount: String
        let name: String
        let icon: String?
        let onTab: Bool?
        let spoken: String
        let undoSpoken: String?
        let added: String
        let after: Figures?
    }

    /// Today's figures, now or after recording an item.
    struct Figures: Decodable {
        let over: Bool
        let figure: String
        let words: String
        let rest: String
        /// 0–1 of today's amount used.
        let progress: Double
        let title: String?
        let stays: String?
    }

    /// The payload in the App Group, when it is one this build reads.
    /// [transform] lets the widget swap currency signs its fonts lack.
    static func load(transform: (String) -> String = { $0 }) -> OutsidePayload? {
        guard let stored = OutsideStore.defaults.string(forKey: OutsideStore.payloadKey),
              let data = transform(stored).data(using: .utf8),
              let payload = try? JSONDecoder().decode(OutsidePayload.self, from: data),
              payload.v == version
        else { return nil }
        return payload
    }

    func item(slot: Int) -> Item? {
        recordAgain?.items.first { $0.slot == slot }
    }
}

// MARK: - The widget's last tap

/// What the widget shows in Record again's place after a tap: the Undo row
/// for about 10 s, or the failure line for 4 s. Written by the app when the
/// intent finishes, read by the widget's timeline.
struct RecordAgainTap: Codable {
    enum Status: String, Codable { case added, failed }

    let status: Status
    let slot: Int
    /// The recorded expense, for Undo.
    let expenseId: String?
    /// Dart's words, kept from the tap so they don't change under the row:
    /// "Lunch ₹120 added, on Ravi’s canteen tab", "Couldn’t record it. Try
    /// again.", and when over "Today’s amount stays ₹868.18".
    let words: String
    let detail: String?
    /// Dart's spoken Undo ("Undo Lunch ₹120").
    let undoSpoken: String?
    /// The payload's `updatedAt` at the tap. While it is unchanged, the app
    /// hasn't refreshed yet and the widget draws the item's `after` figures.
    let baseUpdatedAt: String?
    let until: Date

    static func load() -> RecordAgainTap? {
        guard let data = OutsideStore.defaults.data(forKey: OutsideStore.tapKey) else { return nil }
        return try? JSONDecoder().decode(RecordAgainTap.self, from: data)
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        OutsideStore.defaults.set(data, forKey: OutsideStore.tapKey)
    }

    static func clear() {
        OutsideStore.defaults.removeObject(forKey: OutsideStore.tapKey)
    }

    /// The failure line for [slot], from the payload's own words.
    static func failed(slot: Int, payload: OutsidePayload?) -> RecordAgainTap {
        RecordAgainTap(
            status: .failed, slot: slot, expenseId: nil,
            words: payload?.recordAgain?.failed ?? "",
            detail: nil, undoSpoken: nil,
            baseUpdatedAt: payload?.updatedAt,
            until: Date().addingTimeInterval(RecordAgainTap.failedFor)
        )
    }

    /// How long Undo stays on the widget (the design's "about 10 s"; WidgetKit
    /// may draw the clearing entry a little late).
    static let undoFor: TimeInterval = 10
    /// How long the failure line stays before Record again comes back.
    static let failedFor: TimeInterval = 4
}

// MARK: - The intent

enum RecordAgainOp: String {
    case record, undo
}

@available(iOS 17.0, *)
struct RecordAgainIntent: AppIntent {
    static var title: LocalizedStringResource = "Record again"
    static var description = IntentDescription("Records one of your usual purchases in Monivo.")
    /// Only the widget's buttons make it; it isn't offered in Shortcuts.
    static var isDiscoverable: Bool = false

    /// The Record again item's slot in the payload (0, 1, 2).
    @Parameter(title: "Slot")
    var slot: Int

    /// "record" or "undo".
    @Parameter(title: "Action")
    var op: String

    /// For Undo: the expense the tap recorded.
    @Parameter(title: "Expense")
    var expenseId: String?

    init() {}

    init(slot: Int, op: RecordAgainOp, expenseId: String? = nil) {
        self.slot = slot
        self.op = op.rawValue
        self.expenseId = expenseId
    }

    func perform() async throws -> some IntentResult {
        await RecordAgainRunner.run(self)
        return .result()
    }
}

/// The hook the app installs (OutsideChannel.swift). Nil in the widget
/// extension, which never performs the intent.
@available(iOS 17.0, *)
@MainActor
enum RecordAgainRunner {
    static var perform: ((RecordAgainIntent) async -> Void)?

    static func run(_ intent: RecordAgainIntent) async {
        // A tap that woke the app can arrive before launch has finished.
        var waited = 0
        while perform == nil && waited < 50 {
            try? await Task.sleep(nanoseconds: 100_000_000)
            waited += 1
        }
        guard let perform else {
            RecordAgainTap.failed(slot: intent.slot, payload: OutsidePayload.load()).save()
            return
        }
        await perform(intent)
    }
}
