import AppIntents
import CoreText
import SwiftUI
import WidgetKit

// outside: P5 — Monivo's Control Center control, "The figure, then Quick
// add" (IMPLEMENT.md §3.5), iOS 18. In the widget extension's bundle
// (MonivoWidgetBundle, behind `if #available(iOS 18.0, *)`); the deployment
// target stays 15.0.
//
// It shows today's figure as its title ("₹568.18") and "left today" under
// it, and a tap opens Monivo into Quick add (OpenQuickAddIntent). Every word
// is Dart's (`monivo_outside.control`, `OutsidePayload._control`): over
// today, no budget, not started, ended, and the stale words after midnight.
//
// Apple documents no value line for a button. The label carries the figure
// as its title, so where iOS shows only one line the figure still shows
// (the design's fallback, its last phone). The app asks for a reload after
// every refresh (`ControlCenter.shared.reloadAllControls()`,
// OutsideChannel.swift).
//
// Locked phone: the control may sit on the Lock Screen. Its words are marked
// privacy-sensitive so iOS can hide the figure there, and opening Monivo
// from a locked phone asks for Face ID / the passcode first (iOS's own
// rule), then Monivo's lock when App lock is on.

@available(iOS 18.0, *)
struct MonivoControl: ControlWidget {
    static let kind = "MonivoAddControl"

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: Self.kind, provider: Provider()) { value in
            ControlWidgetButton(action: OpenQuickAddIntent(target: .quickAdd)) {
                Label {
                    Text(value.title)
                    if let line = value.value { Text(line) }
                } icon: {
                    Image(systemName: "plus.circle")
                }
                .privacySensitive()
                .accessibilityLabel(value.spoken)
            }
        }
        .displayName("Monivo")
        .description("Today’s safe spending. Tap to add an expense.")
    }
}

/// What the control draws, read from the App Group payload.
@available(iOS 18.0, *)
struct MonivoControlValue {
    let title: String
    let value: String?
    let spoken: String

    /// Before the app has written the payload (never opened): the way in,
    /// no figure.
    static let fallback = MonivoControlValue(
        title: "Add expense", value: "Monivo", spoken: "Monivo: add an expense"
    )

    /// The payload's words for [today] (yyyy-MM-dd): its stale words when the
    /// payload is from another day, never yesterday's figure.
    static func from(_ payload: ControlPayload?, today: String) -> MonivoControlValue {
        guard let payload else { return fallback }
        let control = payload.control
        if payload.asOf != today, let stale = control.stale {
            return MonivoControlValue(
                title: stale.title, value: stale.value, spoken: stale.spoken ?? stale.title
            )
        }
        return MonivoControlValue(
            title: control.title,
            value: control.value,
            spoken: control.spoken ?? [control.title, control.value].compactMap { $0 }.joined(separator: " ")
        )
    }

    static func today() -> String {
        let format = DateFormatter()
        format.calendar = Calendar(identifier: .gregorian)
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyy-MM-dd"
        return format.string(from: Date())
    }
}

@available(iOS 18.0, *)
extension MonivoControl {
    struct Provider: ControlValueProvider {
        /// The controls gallery: the stored words when there are some.
        var previewValue: MonivoControlValue {
            MonivoControlValue.from(
                ControlPayload.load(transform: ControlSigns.forSystemText),
                today: MonivoControlValue.today()
            )
        }

        func currentValue() async throws -> MonivoControlValue {
            MonivoControlValue.from(
                ControlPayload.load(transform: ControlSigns.forSystemText),
                today: MonivoControlValue.today()
            )
        }
    }
}

/// iOS draws a control's words in its own font, never the extension's
/// bundled ones: a currency sign the system font lacks (the UAE dirham's,
/// the Omani rial's) becomes its code, as notifications do.
enum ControlSigns {
    static func forSystemText(_ text: String) -> String {
        var out = UaeDirhamSign.forSystemFonts(text)
        if out.contains(OmaniRialSign.sign) && !systemDraws(OmaniRialSign.sign) {
            out = out.replacingOccurrences(of: OmaniRialSign.sign + "\u{00A0}", with: OmaniRialSign.fallback)
                .replacingOccurrences(of: OmaniRialSign.sign, with: OmaniRialSign.fallback)
        }
        return out
    }

    private static func systemDraws(_ sign: String) -> Bool {
        guard let system = CTFontCreateUIFontForLanguage(.system, 17, nil) else { return false }
        var chars = Array(sign.utf16)
        var glyphs = [CGGlyph](repeating: 0, count: chars.count)
        return CTFontGetGlyphsForCharacters(system, &chars, &glyphs, chars.count) && glyphs[0] != 0
    }
}
