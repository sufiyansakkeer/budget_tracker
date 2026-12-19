import AppIntents
import Foundation

// outside: P5 — what Monivo's Control Center control does (iOS 18): open
// Monivo into Quick add, or into Today when no budget runs today.
//
// TARGET MEMBERSHIP: Runner AND MonivoWidget. Apple: "The system requires
// the Target Membership of the app intent to be set to both the app and the
// widget extension to open the app." The control (MonivoControl.swift, the
// extension) names it; the system opens the app to run it.
//
// It is an `OpenIntent`: `ControlWidgetButton(action:label:)` has an
// initializer for exactly that ("a button template for a control that
// launches an app"), and an OpenIntent opens the app without
// `openAppWhenRun`. OpenIntent needs a `target`; the one screen it opens is
// `MonivoScreen.quickAdd`.
//
// `perform()` only writes the request to the App Group
// (`ControlLaunch.key` in lib/features/outside/presentation/
// control_launch.dart), stamped with the time: the app takes it once, at
// launch or when it comes back, and drops one older than two minutes. No URL
// scheme is needed (Info.plist registers none), and it never touches
// `monivo/outside.takeLaunchAction`'s key, which the quick actions use.

/// The screens the control can open. One for now.
@available(iOS 18.0, *)
enum MonivoScreen: String, AppEnum {
    case quickAdd

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Monivo screen")
    static let caseDisplayRepresentations: [MonivoScreen: DisplayRepresentation] = [
        .quickAdd: DisplayRepresentation(title: "New expense"),
    ]
}

@available(iOS 18.0, *)
struct OpenQuickAddIntent: OpenIntent {
    static let title: LocalizedStringResource = "Add an expense"
    static let description = IntentDescription("Opens Monivo's New expense.")
    /// Only the control makes it; it isn't offered in Shortcuts.
    static let isDiscoverable: Bool = false

    /// The App Group key the app reads (`ControlLaunch.key`).
    static let launchKey = "monivo_control_launch"

    @Parameter(title: "Screen")
    var target: MonivoScreen

    init() {
        target = .quickAdd
    }

    init(target: MonivoScreen) {
        self.target = target
    }

    func perform() async throws -> some IntentResult {
        // With no budget running today the app opens on Today ("Set it up
        // here", "Start December"), as the payload says.
        let opens = ControlPayload.load()?.control.opens == "today" ? "today" : "quickAdd"
        let at = Int64(Date().timeIntervalSince1970 * 1000)
        OutsideStore.defaults.set("\(opens)?at=\(at)", forKey: Self.launchKey)
        return .result()
    }
}

/// The parts of `monivo_outside` (Dart's `OutsidePayload`, v1) the control
/// reads: its words, already worded and formatted by Dart.
struct ControlPayload: Decodable {
    let v: Int
    /// yyyy-MM-dd: the day the figure is for.
    let asOf: String
    let control: Control

    struct Control: Decodable {
        let title: String
        let value: String?
        let spoken: String?
        /// "quickAdd" or "today".
        let opens: String?
        /// After midnight, before a refresh: no figure.
        let stale: Words?
    }

    struct Words: Decodable {
        let title: String
        let value: String?
        let spoken: String?
    }

    static func load(transform: (String) -> String = { $0 }) -> ControlPayload? {
        guard let stored = OutsideStore.defaults.string(forKey: OutsideStore.payloadKey),
              let data = transform(stored).data(using: .utf8),
              let payload = try? JSONDecoder().decode(ControlPayload.self, from: data),
              payload.v == 1
        else { return nil }
        return payload
    }
}
