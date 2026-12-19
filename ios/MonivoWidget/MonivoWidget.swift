import CoreText
import SwiftUI
import UIKit
import WidgetKit

// The home-screen widget: Today's Safe Spending for the active budget.
//
// The Flutter app works out and formats everything and stores it as one JSON
// payload (lib/features/widgets/home_widget_payload.dart) in the App Group's
// UserDefaults. This extension never formats money or recomputes a budget; it
// decides what to show for the day and lays it out for the widget's size and
// the user's text size.

// MARK: - Payload

struct WidgetPayload: Decodable {
    let v: Int
    let state: String
    /// The day the figures are for, yyyy-MM-dd in local time.
    let asOf: String
    let colors: PaletteColors?
    let stale: WidgetMessage
    let label: String?
    let shortLabel: String?
    let safe: Money?
    let status: Status?
    let today: Today?
    let budget: Budget?
    let summary: String?
    let message: WidgetMessage?

    static let key = "home_widget_payload"
    static let version = 3

    static func load() -> WidgetPayload? {
        let defaults = UserDefaults(suiteName: "group.com.sufiyan.monivo") ?? .standard
        guard let stored = defaults.string(forKey: key),
              let data = UaeDirhamSign.forSystemFonts(stored).data(using: .utf8),
              let payload = try? JSONDecoder().decode(WidgetPayload.self, from: data),
              payload.v == version
        else { return nil }
        return payload
    }

    struct Money: Decodable {
        let text: String
        let spoken: String
        let sign: String
        let prefix: String
        let whole: String
        let fraction: String
        let suffix: String
    }

    struct Status: Decodable {
        let label: String
        let tone: String
    }

    struct Today: Decodable {
        let progress: Double
        let spentLabel: String
        let spent: String
        let restLabel: String
        let rest: String
    }

    struct Budget: Decodable {
        let name: String
        let daysLeft: String
        let left: String
        let progress: Double
        let tone: String
    }
}

struct WidgetMessage: Decodable {
    let title: String
    let body: String
    let short: String?
    /// The message's own action ("Start December"): it takes Add expense's
    /// place and opens the app, where that action lives.
    let action: Action?

    var shortTitle: String { short ?? title }

    struct Action: Decodable {
        let label: String
    }

    static let setup = WidgetMessage(
        title: "Open Monivo",
        body: "Open the app to set up this widget.",
        short: nil,
        action: nil
    )
}

/// The palette's colours for light and dark, as the app ships them.
struct PaletteColors: Decodable {
    let light: [String: String]
    let dark: [String: String]

    /// Monivo's Default palette, until the app has written the user's.
    static let fallback = PaletteColors(
        light: [
            "surface": "#FFFFFFFF", "ink": "#FF17191F", "muted": "#FF66676A",
            "track": "#FFDBDBDB", "accent": "#FF3155D4", "onAccent": "#FFFFFFFF",
            "divider": "#FFCCCCCE", "positive": "#FF1E724D", "caution": "#FF8C591C",
            "critical": "#FFBC2D35", "neutral": "#FF66676A",
        ],
        dark: [
            "surface": "#FF222229", "ink": "#FFF2F2F6", "muted": "#FFA4A4A8",
            "track": "#FF42424E", "accent": "#FF869DEC", "onAccent": "#FF0B1947",
            "divider": "#FF454549", "positive": "#FF5EC999", "caution": "#FFDEB17C",
            "critical": "#FFEA878B", "neutral": "#FFA4A4A8",
        ]
    )

    /// A colour that follows the system appearance.
    func color(_ name: String) -> Color {
        let day = Self.uiColor(light[name] ?? Self.fallback.light[name] ?? "#FF808080")
        let night = Self.uiColor(dark[name] ?? Self.fallback.dark[name] ?? "#FF808080")
        return Color(UIColor { $0.userInterfaceStyle == .dark ? night : day })
    }

    func tone(_ name: String?) -> Color {
        switch name {
        case "positive", "caution", "critical": return color(name!)
        default: return color("neutral")
        }
    }

    /// "#AARRGGBB".
    private static func uiColor(_ hex: String) -> UIColor {
        let value = UInt32(hex.dropFirst(), radix: 16) ?? 0xFF80_8080
        return UIColor(
            red: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: CGFloat((value >> 24) & 0xFF) / 255
        )
    }
}

// MARK: - What to show

enum WidgetContent {
    case figures(WidgetPayload)
    case message(WidgetMessage)

    /// The figures or message for the entry's day; once the day has turned
    /// since the app last wrote, a request to open it instead of yesterday's
    /// amount shown as today's.
    static func resolve(_ payload: WidgetPayload?, on date: Date) -> WidgetContent {
        guard let payload else { return .message(.setup) }
        if payload.asOf != dayFormatter.string(from: date) { return .message(payload.stale) }
        if payload.state == "ready", payload.safe != nil { return .figures(payload) }
        return .message(payload.message ?? .setup)
    }

    static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
}

// MARK: - Timeline

struct SpendingEntry: TimelineEntry {
    let date: Date
    let payload: WidgetPayload?
    /// Record again's data (`monivo_outside`) and the last tap's row.
    var outside: OutsidePayload? = nil
    var tap: RecordAgainTap? = nil

    var content: WidgetContent { .resolve(payload, on: date) }
    var colors: PaletteColors { payload?.colors ?? .fallback }
    var recordAgain: RecordAgainContent? { .resolve(outside, tap: tap, on: date) }
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SpendingEntry {
        SpendingEntry(date: Date(), payload: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (SpendingEntry) -> Void) {
        completion(SpendingEntry(
            date: Date(), payload: WidgetPayload.load(),
            outside: OutsidePayload.load(transform: UaeDirhamSign.forSystemFonts),
            tap: RecordAgainTap.load()
        ))
    }

    /// Now, and again just after midnight, when the figures turn into a
    /// request to open the app. The app also reloads the widget whenever its
    /// data changes, so there is no polling.
    func getTimeline(in context: Context, completion: @escaping (Timeline<SpendingEntry>) -> Void) {
        let now = Date()
        let payload = WidgetPayload.load()
        let calendar = Calendar.current
        let midnight = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: now)!)
        let outside = OutsidePayload.load(transform: UaeDirhamSign.forSystemFonts)
        let tap = RecordAgainTap.load()
        var entries = [
            SpendingEntry(date: now, payload: payload, outside: outside, tap: tap),
            SpendingEntry(date: midnight.addingTimeInterval(5), payload: payload, outside: outside, tap: tap),
        ]
        // Record again's Undo (or failure) row clears itself: an entry just
        // after it ends draws Record again back.
        if let tap, tap.until > now, tap.until < midnight {
            entries.append(SpendingEntry(
                date: tap.until.addingTimeInterval(0.5), payload: payload, outside: outside, tap: tap
            ))
            entries.sort { $0.date < $1.date }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

// MARK: - Views

struct MonivoWidgetEntryView: View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        WidgetBody(
            content: entry.content, colors: entry.colors, family: family,
            recordAgain: family == .systemMedium ? entry.recordAgain : nil
        )
            .widgetSurface(entry.colors.color("surface"))
            .widgetURL(Links.home)
    }
}

enum Links {
    static let home = URL(string: "monivo:///app/home")!
    /// Home with Quick add open (the app's `widgetAddExpensePath`).
    static let addExpense = URL(string: "monivo:///app/home?quickAdd=1")!
}

/// The widget's content for one family. Each family lists its layouts
/// richest first; the first that fits the space at the user's text size is
/// used. Content priority: the amount; what it is and its status; today's
/// spending against it; the budget; Add expense.
struct WidgetBody: View {
    let content: WidgetContent
    let colors: PaletteColors
    let family: WidgetFamily
    /// The medium widget's Record again, when the app has written it for
    /// today and the budget is running.
    var recordAgain: RecordAgainContent? = nil

    var body: some View {
        switch content {
        case .figures(let payload) where recordAgain != nil && payload.safe != nil:
            RecordAgainMedium(p: payload, ra: recordAgain!, colors: colors)
        case .figures(let payload):
            // The figures read as one sentence; Add expense stays its own
            // button beside them.
            let figures = Figures(p: payload, colors: colors, family: family)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(payload.summary ?? payload.safe?.spoken ?? "")
            switch family {
            case .systemSmall:
                // Small widgets have one tap target: the whole widget.
                figures.frame(maxHeight: .infinity, alignment: .top)
            case .systemMedium:
                figures.frame(maxHeight: .infinity, alignment: .top)
                    .overlay(alignment: .topTrailing) { AddButton(colors: colors, compact: true) }
            default:
                VStack(spacing: 12) {
                    figures.frame(maxHeight: .infinity, alignment: .top)
                    AddButton(colors: colors, compact: false)
                }
            }
        case .message(let message):
            Message(message: message, colors: colors, family: family)
        }
    }
}

// MARK: Figures

private struct Figures: View {
    let p: WidgetPayload
    let colors: PaletteColors
    let family: WidgetFamily

    var body: some View {
        switch family {
        case .systemSmall:
            Fitting {
                // The blueprint's small widget: today's ring, what is left
                // in the middle, like Today.
                VStack(alignment: .leading, spacing: 6) {
                    label(short: true)
                    Ring(p: p, colors: colors, diameter: 96, stroke: 9)
                        .frame(maxWidth: .infinity)
                }
                VStack(alignment: .leading, spacing: 4) {
                    label(short: true); amount(.title); statusLine
                    track.padding(.top, 6)
                    InlineMetric(label: p.today?.restLabel, value: p.today?.rest, colors: colors)
                }
                VStack(alignment: .leading, spacing: 4) { label(short: true); amount(.title); statusLine }
                VStack(alignment: .leading, spacing: 2) { label(short: true); amount(.title) }
                amount(.title)
            }
        case .systemMedium:
            // The Add button sits over the top-right corner; the top block
            // keeps that corner free.
            Fitting {
                // Today's ring beside the target and its status (blueprint).
                HStack(alignment: .center, spacing: 14) {
                    Ring(p: p, colors: colors, diameter: 104, stroke: 10)
                    beside(button: VStack(alignment: .leading, spacing: 4) {
                        label(short: false); amount(.title); statusLine
                    })
                }
                VStack(alignment: .leading, spacing: 4) {
                    beside(button: VStack(alignment: .leading, spacing: 0) { label(short: false); amount(.largeTitle) })
                    budgetStatusLine
                    track.padding(.top, 4)
                    HStack(spacing: 8) {
                        InlineMetric(label: p.today?.spentLabel, value: p.today?.spent, colors: colors)
                        Spacer(minLength: 0)
                        InlineMetric(label: p.today?.restLabel, value: p.today?.rest, colors: colors)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    beside(button: VStack(alignment: .leading, spacing: 0) { label(short: true); amount(.largeTitle) })
                    statusLine
                    InlineMetric(label: p.today?.restLabel, value: p.today?.rest, colors: colors)
                }
                beside(button: VStack(alignment: .leading, spacing: 0) { label(short: true); amount(.largeTitle) })
                beside(button: amount(.largeTitle))
            }
        default:
            Fitting {
                large
                VStack(alignment: .leading, spacing: 4) {
                    label(short: false); amount(.largeTitle); budgetStatusLine
                    track.padding(.top, 8)
                    metrics.padding(.top, 4)
                }
                VStack(alignment: .leading, spacing: 4) {
                    label(short: true); amount(.largeTitle); statusLine
                    InlineMetric(label: p.today?.restLabel, value: p.today?.rest, colors: colors)
                }
                VStack(alignment: .leading, spacing: 4) { label(short: true); amount(.largeTitle); statusLine }
                amount(.largeTitle)
            }
        }
    }

    /// [content] with the top-right corner kept free for the Add button.
    private func beside<Content: View>(button content: Content) -> some View {
        HStack(alignment: .top, spacing: 8) {
            content
            Spacer(minLength: 0)
            Color.clear.frame(width: 40, height: 40)
        }
    }

    /// "On track · Food".
    private var budgetStatusLine: some View {
        HStack(spacing: 6) {
            statusLine
            Text(ltr: "· \(p.budget?.name ?? "")")
                .font(.footnote)
                .foregroundStyle(colors.color("muted"))
                .lineLimit(1)
        }
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(ltr: p.budget?.name ?? "")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(colors.color("ink"))
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text(ltr: p.budget?.daysLeft ?? "")
                    .font(.footnote)
                    .foregroundStyle(colors.color("muted"))
                    .lineLimit(1)
            }
            label(short: false).padding(.top, 8)
            amount(.largeTitle, scale: 1.25)
            statusLine
            // Today's ring, what is left in the middle, beside what was spent.
            HStack(alignment: .center, spacing: 16) {
                Ring(p: p, colors: colors, diameter: 96, stroke: 9)
                Metric(label: p.today?.spentLabel ?? "", value: p.today?.spent ?? "", colors: colors, alignment: .leading)
                Spacer(minLength: 0)
            }
            .padding(.top, 10)
            Rectangle().fill(colors.color("divider")).frame(height: 1).padding(.vertical, 8)
            OmaniRialSign.text(p.budget?.left ?? "", style: .subheadline, bold: false)
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(colors.color("ink"))
                .fixedSize(horizontal: false, vertical: true)
            Track(value: p.budget?.progress ?? 0, fill: colors.tone(p.budget?.tone), track: colors.color("track"), height: 4)
                .padding(.top, 4)
        }
    }

    /// The label with the status dot set inline, so it wraps with the text.
    private func label(short: Bool) -> some View {
        (Text("\u{25CF}")
            .foregroundColor(colors.tone(p.status?.tone))
            + Text("  " + ((short ? p.shortLabel : p.label) ?? ""))
            .foregroundColor(colors.color("muted")))
            .font(.subheadline.weight(.medium))
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func amount(_ style: Font.TextStyle, scale: CGFloat = 1) -> some View {
        Amount(money: p.safe!, style: style, scale: scale, color: colors.color("ink"))
    }

    private var statusLine: some View {
        Text(ltr: p.status?.label ?? "")
            .font(.footnote.weight(.medium))
            .foregroundStyle(colors.color("ink"))
            .lineLimit(2)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var track: some View {
        Track(value: p.today?.progress ?? 0, fill: colors.tone(p.status?.tone), track: colors.color("track"), height: 6)
    }

    private var rest: some View {
        Metric(label: p.today?.restLabel ?? "", value: p.today?.rest ?? "", colors: colors, alignment: .leading)
    }

    /// Spent and left today side by side, or one above the other when they
    /// don't fit, so neither figure is cut.
    private var metrics: some View {
        let spent = Metric(label: p.today?.spentLabel ?? "", value: p.today?.spent ?? "", colors: colors, alignment: .leading)
        let rest = { (alignment: HorizontalAlignment) in
            Metric(label: p.today?.restLabel ?? "", value: p.today?.rest ?? "", colors: colors, alignment: alignment)
        }
        return Fitting(axis: .horizontal) {
            HStack(alignment: .top) { spent; Spacer(minLength: 12); rest(.trailing) }
            VStack(alignment: .leading, spacing: 6) { spent; rest(.leading) }
            VStack(alignment: .leading, spacing: 6) { spent; rest(.leading) }.minimumScaleFactor(0.5)
        }
    }
}

/// The hero figure the app's way: the symbol and minor units at half size.
/// It never truncates: when the whole figure doesn't fit at its size it is
/// set smaller, then in whole units (a floored safe amount, so dropping the
/// minor units never promises more), and only then scaled down.
private struct Amount: View {
    let money: WidgetPayload.Money
    let style: Font.TextStyle
    let scale: CGFloat
    let color: Color

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let size = UIFont.preferredFont(forTextStyle: style.uiKit, compatibleWith: UITraitCollection(preferredContentSizeCategory: typeSize.uiKit)).pointSize * scale
        if #available(iOS 16.0, *) {
            Fitting(axis: .horizontal) {
                figure(size: size, fraction: true)
                figure(size: size * 0.8, fraction: true)
                // Last resort, so it may shrink a long way rather than be cut.
            figure(size: size * 0.8, fraction: false).minimumScaleFactor(0.25)
            }
        } else {
            figure(size: size, fraction: true).minimumScaleFactor(0.5)
        }
    }

    private func figure(size: CGFloat, fraction: Bool) -> some View {
        let big = Font.system(size: size, weight: .bold).monospacedDigit()
        let small = Font.system(size: size * 0.5, weight: .bold).monospacedDigit()
        var text = Text(ltr: money.sign).font(big)
            + OmaniRialSign.heroPrefix(money.prefix, size: size, big: big, small: small)
            + Text(money.whole).font(big)
        if fraction { text = text + Text(money.fraction).font(small) }
        text = text + Text(money.suffix).font(small)
        return text.foregroundStyle(color).lineLimit(1)
    }
}

private struct Metric: View {
    let label: String
    let value: String
    let colors: PaletteColors
    let alignment: HorizontalAlignment

    var body: some View {
        VStack(alignment: alignment, spacing: 1) {
            Text(ltr: label).font(.caption).foregroundStyle(colors.color("muted")).lineLimit(1)
            OmaniRialSign.text(value, style: .subheadline, bold: true)
                .font(.subheadline.weight(.semibold)).monospacedDigit()
                .foregroundStyle(colors.color("ink")).lineLimit(1)
        }
    }
}

/// "Left today ₹587.50" on one line, for the compact layouts; stacked when
/// that line doesn't fit, so the figure is never cut.
private struct InlineMetric: View {
    let label: String?
    let value: String?
    let colors: PaletteColors

    var body: some View {
        Fitting(axis: .horizontal) {
            (Text(ltr: (label ?? "") + " ").foregroundColor(colors.color("muted"))
                + OmaniRialSign.text(value ?? "", style: .footnote, bold: true, weight: .semibold)
                .foregroundColor(colors.color("ink")))
                .font(.footnote)
                .monospacedDigit()
                .lineLimit(1)
            stacked
            stacked.minimumScaleFactor(0.6)
        }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(ltr: label ?? "").font(.footnote).foregroundColor(colors.color("muted")).lineLimit(1)
            OmaniRialSign.text(value ?? "", style: .footnote, bold: true)
                .font(.footnote.weight(.semibold)).monospacedDigit()
                .foregroundColor(colors.color("ink")).lineLimit(1)
        }
    }
}

/// Today's target as a ring, like the app's: the track is the whole target
/// and the arc what has been spent, from the top, clockwise. What is left
/// today (or how far over) sits in the middle, set smaller rather than cut.
private struct Ring: View {
    let p: WidgetPayload
    let colors: PaletteColors
    let diameter: CGFloat
    let stroke: CGFloat

    var body: some View {
        let value = min(1, max(0, p.today?.progress ?? 0))
        ZStack {
            Circle().stroke(colors.color("track"), lineWidth: stroke)
            if value > 0 {
                Circle()
                    .trim(from: 0, to: value)
                    .stroke(colors.tone(p.status?.tone), style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .accentable()
            }
            VStack(spacing: 1) {
                OmaniRialSign.text(p.today?.rest ?? "", style: .subheadline, bold: true)
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(colors.color("ink"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text(ltr: p.today?.restLabel ?? "")
                    .font(.caption2)
                    .foregroundStyle(colors.color("muted"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .padding(stroke + 6)
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
    }
}

private struct Track: View {
    let value: Double
    let fill: Color
    let track: Color
    let height: CGFloat

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                if value > 0 {
                    Capsule().fill(fill)
                        .frame(width: max(height, geo.size.width * min(1, value)))
                        .accentable()
                }
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

private struct AddButton: View {
    let colors: PaletteColors
    let compact: Bool

    var body: some View {
        Link(destination: Links.addExpense) {
            if compact {
                Image(systemName: "plus")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(colors.color("onAccent"))
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(colors.color("accent")))
            } else {
                Label("Add expense", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(colors.color("onAccent"))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Capsule().fill(colors.color("accent")))
                    // Large enough to read, small enough to leave the
                    // figures their room.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            }
        }
        .accessibilityLabel("Add expense")
    }
}

/// A message's own action ("Start December"), drawn as Add expense is: it
/// opens the app, where the action and its Undo live.
private struct ActionButton: View {
    let label: String
    let colors: PaletteColors

    var body: some View {
        Link(destination: Links.home) {
            Text(ltr: label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(colors.color("onAccent"))
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(Capsule().fill(colors.color("accent")))
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
        .accessibilityLabel(label)
    }
}

// MARK: Messages

private struct Message: View {
    let message: WidgetMessage
    let colors: PaletteColors
    let family: WidgetFamily

    var body: some View {
        Fitting {
            full(button: family != .systemSmall)
            full(button: false)
            title(message.title)
            title(message.shortTitle).minimumScaleFactor(0.5)
        }
    }

    private func full(button: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            VStack(alignment: .leading, spacing: 4) {
                title(message.title)
                Text(ltr: message.body)
                    .font(.subheadline)
                    .foregroundStyle(colors.color("muted"))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            if button {
                Spacer(minLength: 8)
                if let action = message.action {
                    ActionButton(label: action.label, colors: colors)
                } else {
                    AddButton(colors: colors, compact: false)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func title(_ text: String) -> some View {
        Text(ltr: text)
            .font(.headline)
            .foregroundStyle(colors.color("ink"))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Record again (medium)
//
// Widget A: Today's Safe Spending, left today and the line, with up to three
// of Home's Record again purchases under them, in Dart's order. iOS 17 records
// a purchase with one tap (`RecordAgainIntent`, run in the app); iOS 15–16
// opens Quick add instead. After a tap the row becomes "Lunch ₹120 added, …"
// with Undo for about 10 s, or "Couldn’t record it. Try again." for 4 s.
// Motion (WidgetKit animates between entries): left today rolls
// (numericText), the line's pieces resize 200 ms ease-out, the row pushes up
// (out 160 ms ease-in, in 200 ms ease-out); Reduce Motion cross-fades. While
// the intent runs, left today and the line are drawn pending
// (`invalidatableContent`). Widgets can't play haptics.

/// What the medium widget's Record again shows for one entry.
struct RecordAgainContent {
    let payload: OutsidePayload
    /// The last tap's row, while it lasts.
    let tap: RecordAgainTap?

    /// Today's figures to draw: the tapped item's after-figures until the
    /// app's refresh lands (the payload is still the one the tap saw), then
    /// the payload's own.
    var figures: OutsidePayload.Figures? {
        if let tap, tap.status == .added, tap.baseUpdatedAt == payload.updatedAt,
           let after = payload.item(slot: tap.slot)?.after {
            return after
        }
        return payload.now
    }

    var items: [OutsidePayload.Item] { Array((payload.recordAgain?.items ?? []).prefix(3)) }

    /// Only for a running budget's figures written for [date]'s day.
    static func resolve(_ payload: OutsidePayload?, tap: RecordAgainTap?, on date: Date) -> RecordAgainContent? {
        guard let payload, payload.state == "ready", payload.now != nil, payload.recordAgain != nil,
              payload.asOf == WidgetContent.dayFormatter.string(from: date)
        else { return nil }
        let active = tap.flatMap { $0.until > date ? $0 : nil }
        return RecordAgainContent(payload: payload, tap: active)
    }
}

private struct RecordAgainMedium: View {
    let p: WidgetPayload
    let ra: RecordAgainContent
    let colors: PaletteColors

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var line: PaletteColors { PaletteColors.line(ra.payload.lineColors, base: colors) }

    var body: some View {
        // Three buttons; at larger text one button (the top item) with left
        // today first; at the very largest, the figures and Add only.
        Fitting {
            full
            oneButton(withAction: true)
            oneButton(withAction: false)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    // MARK: Layouts

    private var full: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(ltr: p.label ?? "")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(colors.color("muted"))
                        .lineLimit(1)
                    Amount(money: p.safe!, style: .title, scale: 1, color: colors.color("ink"))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spokenFigures)
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 1) {
                    status
                    leftToday(style: .headline)
                }
                .accessibilityHidden(true)
                .pendable()
                QuickAddLink(colors: colors)
            }
            todayLine
            actions(limit: 3)
        }
    }

    private func oneButton(withAction: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    leftToday(style: .title2)
                    (Text(ltr: (p.label ?? "") + " ")
                        + OmaniRialSign.text(p.safe?.text ?? "", style: .footnote, bold: true, weight: .semibold))
                        .font(.footnote)
                        .foregroundStyle(colors.color("muted"))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spokenFigures)
                .pendable()
                Spacer(minLength: 4)
                QuickAddLink(colors: colors)
            }
            todayLine
            if withAction { actions(limit: 1) }
        }
    }

    // MARK: Pieces

    private var figures: OutsidePayload.Figures? { ra.figures }

    /// Over today's amount, said once; otherwise the app's status.
    @ViewBuilder
    private var status: some View {
        if let f = figures, f.over, let title = f.title {
            Text(ltr: title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(line.color("over"))
                .lineLimit(1)
        } else {
            (Text("\u{25CF} ").foregroundColor(colors.tone(p.status?.tone))
                + Text(ltr: p.status?.label ?? "").foregroundColor(colors.color("ink")))
                .font(.footnote.weight(.medium))
                .lineLimit(1)
        }
    }

    /// "₹568.18" over "left today" (or "₹51.82" over "over today").
    private func leftToday(style: Font.TextStyle) -> some View {
        let f = figures
        return VStack(alignment: style == .headline ? .trailing : .leading, spacing: 0) {
            OmaniRialSign.text(f?.figure ?? "", style: style, bold: true)
                .font(Font.system(style).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(f?.over == true ? line.color("over") : colors.color("ink"))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .rolling(reduceMotion)
            Text(ltr: f?.words ?? "")
                .font(.caption)
                .foregroundStyle(colors.color("muted"))
                .lineLimit(1)
        }
    }

    private var todayLine: some View {
        TodayLine(figures: figures, colors: line)
            .frame(height: 6)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: figures?.progress ?? 0)
            .pendable()
            .accessibilityHidden(true)
    }

    /// Record again's buttons, or the row a tap left.
    @ViewBuilder
    private func actions(limit: Int) -> some View {
        let state = rowState
        ZStack(alignment: .leading) {
            switch state {
            case .added(let tap):
                if #available(iOS 17.0, *) {
                    AddedRow(tap: tap, undo: ra.payload.recordAgain?.undo ?? "", colors: colors, compact: limit == 1)
                }
            case .failed(let tap):
                FailedRow(words: tap.words, colors: colors)
            case .empty(let hint):
                Text(ltr: hint)
                    .font(.footnote)
                    .foregroundStyle(colors.color("muted"))
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            case .buttons:
                HStack(spacing: 8) {
                    ForEach(ra.items.prefix(limit), id: \.slot) { item in
                        UseButton(item: item, colors: colors)
                    }
                }
            }
        }
        .id(state.key)
        .transition(rowTransition)
        .animation(reduceMotion ? .linear(duration: 0.16) : .easeOut(duration: 0.2), value: state.key)
    }

    private var rowTransition: AnyTransition {
        if reduceMotion { return .opacity }
        if #available(iOS 16.0, *) {
            return .asymmetric(
                insertion: .push(from: .bottom).animation(.easeOut(duration: 0.2)),
                removal: .push(from: .bottom).animation(.easeIn(duration: 0.16))
            )
        }
        return .opacity
    }

    private enum RowState {
        case added(RecordAgainTap), failed(RecordAgainTap), empty(String), buttons

        var key: String {
            switch self {
            case .added(let t): return "added-\(t.slot)-\(t.expenseId ?? "")"
            case .failed(let t): return "failed-\(t.slot)"
            case .empty: return "empty"
            case .buttons: return "buttons"
            }
        }
    }

    private var rowState: RowState {
        if let tap = ra.tap {
            switch tap.status {
            case .added: return .added(tap)
            case .failed: return .failed(tap)
            }
        }
        if ra.items.isEmpty { return .empty(ra.payload.recordAgain?.empty ?? "") }
        return .buttons
    }

    private var spokenFigures: String {
        // Dart's own sentences, placed side by side.
        let figure = p.safe?.spoken ?? ""
        let rest = figures?.rest ?? ""
        return [p.label ?? "", figure, rest].filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

/// Today's line in Home's grammar: spent, then what is left, then the stop;
/// over today, spent fills to the stop and the overrun runs past it.
private struct TodayLine: View {
    let figures: OutsidePayload.Figures?
    let colors: PaletteColors

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let stop: CGFloat = 2
            let gap: CGFloat = 2
            if figures?.over == true {
                let overrun = min(36, width * 0.12)
                HStack(spacing: gap) {
                    Capsule().fill(colors.color("spent")).accentable()
                    Rectangle().fill(colors.color("ink")).frame(width: stop)
                    Capsule().fill(colors.color("over")).frame(width: overrun)
                }
            } else {
                let used = CGFloat(min(1, max(0, figures?.progress ?? 0)))
                let room = max(0, width - stop - gap * 2)
                HStack(spacing: gap) {
                    if used > 0 {
                        Capsule().fill(colors.color("spent"))
                            .frame(width: max(6, room * used))
                            .accentable()
                    }
                    if used < 1 {
                        Capsule().fill(colors.color("rest"))
                    }
                    Rectangle().fill(colors.color("ink")).frame(width: stop)
                }
            }
        }
    }
}

/// One Record again purchase: its category and amount, the name below.
private struct UseButton: View {
    let item: OutsidePayload.Item
    let colors: PaletteColors

    var body: some View {
        if #available(iOS 17.0, *) {
            Button(intent: RecordAgainIntent(slot: item.slot, op: .record)) { label }
                .buttonStyle(.plain)
                .accessibilityLabel(item.spoken)
        } else {
            // No interactive widgets before iOS 17: open Quick add.
            Link(destination: Links.addExpense) { label }
                .accessibilityLabel(item.spoken)
        }
    }

    private var label: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Image(systemName: CategorySymbol.name(item.icon))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(colors.color("accent"))
                OmaniRialSign.text(item.amount, style: .footnote, bold: true)
                    .font(.footnote.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(colors.color("ink"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Text(ltr: item.name)
                .font(.caption2)
                .foregroundStyle(colors.color("muted"))
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(colors.color("track").opacity(0.6))
        )
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// "Lunch ₹120 added, on Ravi’s canteen tab" with Undo.
@available(iOS 17.0, *)
private struct AddedRow: View {
    let tap: RecordAgainTap
    let undo: String
    let colors: PaletteColors
    let compact: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.body.weight(.semibold))
                .foregroundStyle(colors.color("positive"))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                OmaniRialSign.text(tap.words, style: .footnote, bold: true, weight: .semibold)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(colors.color("ink"))
                    .lineLimit(compact ? 1 : 2)
                    .minimumScaleFactor(0.85)
                if let detail = tap.detail, !compact {
                    OmaniRialSign.text(detail, style: .caption2, bold: false)
                        .font(.caption2)
                        .foregroundStyle(colors.color("muted"))
                        .lineLimit(1)
                }
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 4)
            Button(intent: RecordAgainIntent(slot: tap.slot, op: .undo, expenseId: tap.expenseId)) {
                Text(ltr: undo)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(colors.color("accent"))
                    .padding(.horizontal, 14)
                    .frame(minWidth: 64, minHeight: 44)
                    .background(Capsule().strokeBorder(colors.color("accent"), lineWidth: 1.5))
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(tap.undoSpoken ?? undo)
        }
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
    }
}

/// "Couldn’t record it. Try again."
private struct FailedRow: View {
    let words: String
    let colors: PaletteColors

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundStyle(colors.color("critical"))
                .accessibilityHidden(true)
            Text(ltr: words)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(colors.color("ink"))
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
    }
}

/// Add expense at 48 pt, opening Quick add.
private struct QuickAddLink: View {
    let colors: PaletteColors

    var body: some View {
        Link(destination: Links.addExpense) {
            Image(systemName: "plus")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(colors.color("onAccent"))
                .frame(width: 48, height: 48)
                .background(Circle().fill(colors.color("accent")))
        }
        .accessibilityLabel("Add expense")
    }
}

/// The app's category icon keys (Material names, category_visuals.dart) as
/// SF Symbols.
enum CategorySymbol {
    static func name(_ key: String?) -> String {
        map[key ?? ""] ?? "tag"
    }

    private static let map: [String: String] = [
        "restaurant": "fork.knife", "fastfood": "takeoutbag.and.cup.and.straw",
        "local_cafe": "cup.and.saucer", "local_grocery_store": "cart", "shopping_cart": "cart",
        "shopping_bag": "bag", "checkroom": "tshirt", "local_gas_station": "fuelpump",
        "directions_car": "car", "directions_bus": "bus", "train": "tram", "flight": "airplane",
        "route": "mappin.and.ellipse", "auto_rickshaw": "car",
        "hotel": "bed.double", "home": "house", "electric_bolt": "bolt", "water_drop": "drop",
        "wifi": "wifi", "phone_android": "iphone", "laptop": "laptopcomputer",
        "subscriptions": "play.rectangle.on.rectangle", "movie": "film", "music_note": "music.note",
        "sports_esports": "gamecontroller", "fitness_center": "dumbbell", "spa": "leaf",
        "favorite": "heart", "local_hospital": "cross.case", "medication": "pills",
        "school": "graduationcap", "child_care": "figure.and.child.holdinghands", "pets": "pawprint",
        "card_giftcard": "gift", "celebration": "party.popper", "volunteer_activism": "hand.raised",
        "construction": "hammer", "cleaning_services": "sparkles", "payments": "banknote",
        "receipt_long": "doc.text", "receipt": "doc.text", "account_balance_wallet": "wallet.pass",
        "savings": "banknote", "work": "briefcase", "help_outline": "questionmark.circle",
        "category": "square.grid.2x2",
    ]
}

extension PaletteColors {
    /// The line's colours (`lineColors`), falling back to the palette's own.
    static func line(_ raw: [String: [String: String]]?, base: PaletteColors) -> PaletteColors {
        func merged(_ palette: [String: String], _ given: [String: String]?) -> [String: String] {
            var out = palette
            out["spent"] = palette["accent"]
            out["rest"] = palette["caution"]
            out["over"] = palette["critical"]
            for (k, v) in given ?? [:] { out[k] = v }
            return out
        }
        let light = base.light.isEmpty ? PaletteColors.fallback.light : base.light
        let dark = base.dark.isEmpty ? PaletteColors.fallback.dark : base.dark
        return PaletteColors(light: merged(light, raw?["light"]), dark: merged(dark, raw?["dark"]))
    }
}

private extension View {
    /// Drawn as pending while a widget intent runs (iOS 17+).
    @ViewBuilder
    func pendable() -> some View {
        if #available(iOS 17.0, *) { invalidatableContent() } else { self }
    }

    /// Changed digits roll on reload; Reduce Motion cross-fades instead.
    @ViewBuilder
    func rolling(_ reduceMotion: Bool) -> some View {
        if #available(iOS 16.0, *), !reduceMotion {
            contentTransition(.numericText())
        } else {
            self
        }
    }
}

// MARK: - UAE dirham sign

/// U+20C3 UAE DIRHAM SIGN (Central Bank of the UAE, 2025). The app formats AED
/// with it and draws it from a bundled font (assets/fonts/currency_signs). The
/// widget doesn't bundle it: until the system font draws the sign, it shows
/// the currency code (as notifications do). Not the Arabic abbreviation: in an
/// English line it reads backwards and its dot runs into the digits.
enum UaeDirhamSign {
    static let sign = "\u{20C3}"
    static let fallback = "AED\u{00A0}"

    static let systemDrawsSign: Bool = {
        let system = CTFontCreateUIFontForLanguage(.system, 17, nil)!
        var chars = Array(sign.utf16)
        var glyphs = [CGGlyph](repeating: 0, count: chars.count)
        return CTFontGetGlyphsForCharacters(system, &chars, &glyphs, chars.count) && glyphs[0] != 0
    }()

    /// [text] with the sign (and its space) replaced when the system can't draw it.
    static func forSystemFonts(_ text: String) -> String {
        guard !systemDrawsSign, text.contains(sign) else { return text }
        return text.replacingOccurrences(of: sign + "\u{00A0}", with: fallback)
            .replacingOccurrences(of: sign, with: fallback)
    }
}

// MARK: - Omani rial sign

/// U+20C4 OMANI RIAL SIGN (Central Bank of Oman, 2025). The app formats OMR
/// with it, but iOS fonts don't draw it yet, so the widget registers the same
/// glyph the app bundles (assets/fonts/omani_rial, embedded below) and sets
/// the sign in it. Should the system font gain the sign, it is used as is; if
/// the font can't be registered, the widget shows the currency code.
enum OmaniRialSign {
    static let sign = "\u{20C4}"
    static let fallback = "OMR\u{00A0}"

    enum Mode { case system, bundled, abbreviated }

    static let mode: Mode = {
        let system = CTFontCreateUIFontForLanguage(.system, 17, nil)!
        var chars = Array(sign.utf16)
        var glyphs = [CGGlyph](repeating: 0, count: chars.count)
        if CTFontGetGlyphsForCharacters(system, &chars, &glyphs, chars.count), glyphs[0] != 0 {
            return .system
        }
        return registerBundled() ? .bundled : .abbreviated
    }()

    private static func registerBundled() -> Bool {
        var registered = true
        for encoded in [medium, bold] {
            guard let data = Data(base64Encoded: encoded),
                  let provider = CGDataProvider(data: data as CFData),
                  let font = CGFont(provider)
            else { registered = false; continue }
            var error: Unmanaged<CFError>?
            if !CTFontManagerRegisterGraphicsFont(font, &error),
               let failure = error?.takeRetainedValue(),
               CFErrorGetCode(failure) != CTFontManagerError.alreadyRegistered.rawValue {
                registered = false
            }
        }
        return registered
    }

    /// [text] set left to right, with the sign in the bundled font when the
    /// system can't draw it. [weight] applies to the rest of the text.
    static func text(_ text: String, style: Font.TextStyle, bold: Bool, weight: Font.Weight? = nil) -> Text {
        func plain(_ s: String) -> Text {
            let t = Text(verbatim: s)
            return weight.map { t.fontWeight($0) } ?? t
        }
        switch mode {
        case .system:
            return plain("\u{200E}" + text)
        case .abbreviated:
            return plain("\u{200E}" + abbreviated(text))
        case .bundled:
            let base = UIFont.preferredFont(
                forTextStyle: style.uiKit,
                compatibleWith: UITraitCollection(preferredContentSizeCategory: .large)
            ).pointSize
            let signFont = Font.custom(fontName(bold: bold), size: base, relativeTo: style)
            let parts = text.components(separatedBy: sign)
            var out = plain("\u{200E}" + parts[0])
            for part in parts.dropFirst() {
                out = out + Text(verbatim: sign).font(signFont) + plain(part)
            }
            return out
        }
    }

    /// The hero figure's symbol: the sign at the figures' height, as its
    /// guidelines require; other symbols (and the fallback) at [small].
    static func heroPrefix(_ prefix: String, size: CGFloat, big: Font, small: Font) -> Text {
        guard prefix.hasPrefix(sign) else { return Text(verbatim: prefix).font(small) }
        switch mode {
        case .system:
            return Text(verbatim: prefix).font(big)
        case .abbreviated:
            return Text(verbatim: abbreviated(prefix)).font(small)
        case .bundled:
            return Text(verbatim: sign).font(.custom(fontName(bold: true), fixedSize: size))
                + Text(verbatim: String(prefix.dropFirst())).font(big)
        }
    }

    private static func abbreviated(_ text: String) -> String {
        text.replacingOccurrences(of: sign + "\u{00A0}", with: fallback)
            .replacingOccurrences(of: sign, with: fallback)
    }

    private static func fontName(bold: Bool) -> String {
        bold ? "MonivoOmaniRial-Bold" : "MonivoOmaniRial-Medium"
    }

    // MonivoOmaniRial-Medium.ttf and -Bold.ttf (assets/fonts/omani_rial),
    // base64. The glyph is the Central Bank of Oman's (public domain).
    private static let medium =
        "AAEAAAAKAIAAAwAgT1MvMmjafecAAAEoAAAAYGNtYXAAtCFOAAABmAAAAERnbHlmjRmCkgAAAegAAAC8aGVhZGqMSnAAAACs" +
        "AAAANmhoZWETzAmHAAAA5AAAACRobXR4E24AZAAAAYgAAAAQbG9jYQBeAAAAAAHcAAAACm1heHAABgBAAAABCAAAACBuYW1l" +
        "JQhAfAAAAqQAAAOlcG9zdGJCckwAAAZMAAAAOgABAAAAAQAAhV5BcF8PPPUAAwfQAAAAAAAAAAAAAAAAAAAAAABkAAALEgWo" +
        "AAAAAwACAAAAAAAAAAEAAAhU/agAAAt2AGQAZAsSAAEAAAAAAAAAAAAAAAAAAAAEAAEAAAAEAD4AAQAAAAAAAgAAAAAAAAAA" +
        "AAAAAAAAAAAABATcAfQABQAEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAATU5WTwDA" +
        "ACAgxAhU/agAAAhUAlgAAAABAAAAAAQ4BaAAAAAgAAAD6AAAAggAAAIIAAALdgBkAAAAAgAAAAMAAAAUAAMAAQAAABQABAAw" +
        "AAAACAAIAAIAAAAgAKAgxP//AAAAIACgIMT////h/2LfPwABAAAAAAAAAAAAAAAAAAAAAABeAAAAAQBkAAALEgWoAD0AAAEC" +
        "Nz4CFhceBRcWDgUHLgUGBw4CHgIXIQMlBhYWFx4GMwUDIRMhJyETIQQXBIwzb4GdYgomLjEqHgQEBxIZGRcPAR1FT1dbXl0t" +
        "KygEFicvFgYElfu4AgMGAworO0JCOy0LAoyW9siVBAeM/NGUAj4CoQEY8ll0MBgyBRggJCMcCQkzSldYTzwPHkVEPS0WCBgW" +
        "NTo9OzcY/vYICQUBAwgUFxcUEAkI/vIBDokBCgAAABAAxgABAAAAAAAAAEMAAAABAAAAAAABABEAQwABAAAAAAACAAYAVAAB" +
        "AAAAAAADABwAWgABAAAAAAAEABgAdgABAAAAAAAFAA0AjgABAAAAAAAGABYAmwABAAAAAAAKAEQAsQADAAEECQAAAIYA9QAD" +
        "AAEECQABACIBewADAAEECQACAAwBnQADAAEECQADADgBqQADAAEECQAEADAB4QADAAEECQAFABoCEQADAAEECQAGACwCKwAD" +
        "AAEECQAKAIgCV0dseXBoOiBPbWFuaSBSaWFsIFNpZ24gYnkgdGhlIENlbnRyYWwgQmFuayBvZiBPbWFuIChwdWJsaWMgZG9t" +
        "YWluKS5Nb25pdm8gT21hbmkgUmlhbE1lZGl1bU1vbml2b09tYW5pUmlhbC1NZWRpdW07MS4wMDBNb25pdm8gT21hbmkgUmlh" +
        "bCBNZWRpdW1WZXJzaW9uIDEuMDAwTW9uaXZvT21hbmlSaWFsLU1lZGl1bVUrMjBDNCBPTUFOSSBSSUFMIFNJR04gb25seSwg" +
        "bWV0cmljcyBtYXRjaGVkIHRvIE1hbnJvcGUsIGZvciBNb25pdm8uAEcAbAB5AHAAaAA6ACAATwBtAGEAbgBpACAAUgBpAGEA" +
        "bAAgAFMAaQBnAG4AIABiAHkAIAB0AGgAZQAgAEMAZQBuAHQAcgBhAGwAIABCAGEAbgBrACAAbwBmACAATwBtAGEAbgAgACgA" +
        "cAB1AGIAbABpAGMAIABkAG8AbQBhAGkAbgApAC4ATQBvAG4AaQB2AG8AIABPAG0AYQBuAGkAIABSAGkAYQBsAE0AZQBkAGkA" +
        "dQBtAE0AbwBuAGkAdgBvAE8AbQBhAG4AaQBSAGkAYQBsAC0ATQBlAGQAaQB1AG0AOwAxAC4AMAAwADAATQBvAG4AaQB2AG8A" +
        "IABPAG0AYQBuAGkAIABSAGkAYQBsACAATQBlAGQAaQB1AG0AVgBlAHIAcwBpAG8AbgAgADEALgAwADAAMABNAG8AbgBpAHYA" +
        "bwBPAG0AYQBuAGkAUgBpAGEAbAAtAE0AZQBkAGkAdQBtAFUAKwAyADAAQwA0ACAATwBNAEEATgBJACAAUgBJAEEATAAgAFMA" +
        "SQBHAE4AIABvAG4AbAB5ACwAIABtAGUAdAByAGkAYwBzACAAbQBhAHQAYwBoAGUAZAAgAHQAbwAgAE0AYQBuAHIAbwBwAGUA" +
        "LAAgAGYAbwByACAATQBvAG4AaQB2AG8ALgAAAAACAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAAADAQIBAwd1" +
        "bmkwMEEwB3VuaTIwQzQAAA=="

    private static let bold =
        "AAEAAAAKAIAAAwAgT1MvMmmifb4AAAEoAAAAYGNtYXAAtCFOAAABmAAAAERnbHlmkTuxWQAAAegAAAC0aGVhZGppSmwAAACs" +
        "AAAANmhoZWETqAljAAAA5AAAACRobXR4E0oAZAAAAYgAAAAQbG9jYQBaAAAAAAHcAAAACm1heHAABgA8AAABCAAAACBuYW1l" +
        "YBazFAAAApwAAAONcG9zdGJCckwAAAYsAAAAOgABAAAAAQAABkr/pF8PPPUAAwfQAAAAAAAAAAAAAAAAAAAAAABkAAAK7gWk" +
        "AAEAAwACAAAAAAAAAAEAAAhU/agAAAtSAGQAZAruAAEAAAAAAAAAAAAAAAAAAAAEAAEAAAAEADoAAQAAAAAAAgAAAAAAAAAA" +
        "AAAAAAAAAAAABATTArwABQAEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAATU5WTwCg" +
        "ACAgxAhU/agAAAhUAlgAAAABAAAAAAQ4BaAAAAAgAAAD6AAAAggAAAIIAAALUgBkAAAAAgAAAAMAAAAUAAMAAQAAABQABAAw" +
        "AAAACAAIAAIAAAAgAKAgxP//AAAAIACgIMT////h/2LfPwABAAAAAAAAAAAAAAAAAAAAAABaAAAAAQBkAAAK7gWkADkAAAET" +
        "JSY+Azc+Ah4CFx4DBwMuBAcOAgcGHgMXIQMhHgIXHgQzIQMhEyEnIQFbngIeAhAhMkEnKVtiZWJbKAgaGhMBayVVXmhxPxMs" +
        "JgoPAxkmKhAF7Z/7zhc4PBwJIiopIQcCjqD3DKED8HP82QG9AR4CPIGBfW8vLzINEik6IwYYHBoJ/mcqVUg0FQoDGSERGTU2" +
        "MSwQ/uAUJR8NBA0QDgn+4AEgnQAAAAAQAMYAAQAAAAAAAABDAAAAAQAAAAAAAQARAEMAAQAAAAAAAgAEAFQAAQAAAAAAAwAa" +
        "AFgAAQAAAAAABAAWAHIAAQAAAAAABQANAIgAAQAAAAAABgAUAJUAAQAAAAAACgBEAKkAAwABBAkAAACGAO0AAwABBAkAAQAi" +
        "AXMAAwABBAkAAgAIAZUAAwABBAkAAwA0AZ0AAwABBAkABAAsAdEAAwABBAkABQAaAf0AAwABBAkABgAoAhcAAwABBAkACgCI" +
        "Aj9HbHlwaDogT21hbmkgUmlhbCBTaWduIGJ5IHRoZSBDZW50cmFsIEJhbmsgb2YgT21hbiAocHVibGljIGRvbWFpbikuTW9u" +
        "aXZvIE9tYW5pIFJpYWxCb2xkTW9uaXZvT21hbmlSaWFsLUJvbGQ7MS4wMDBNb25pdm8gT21hbmkgUmlhbCBCb2xkVmVyc2lv" +
        "biAxLjAwME1vbml2b09tYW5pUmlhbC1Cb2xkVSsyMEM0IE9NQU5JIFJJQUwgU0lHTiBvbmx5LCBtZXRyaWNzIG1hdGNoZWQg" +
        "dG8gTWFucm9wZSwgZm9yIE1vbml2by4ARwBsAHkAcABoADoAIABPAG0AYQBuAGkAIABSAGkAYQBsACAAUwBpAGcAbgAgAGIA" +
        "eQAgAHQAaABlACAAQwBlAG4AdAByAGEAbAAgAEIAYQBuAGsAIABvAGYAIABPAG0AYQBuACAAKABwAHUAYgBsAGkAYwAgAGQA" +
        "bwBtAGEAaQBuACkALgBNAG8AbgBpAHYAbwAgAE8AbQBhAG4AaQAgAFIAaQBhAGwAQgBvAGwAZABNAG8AbgBpAHYAbwBPAG0A" +
        "YQBuAGkAUgBpAGEAbAAtAEIAbwBsAGQAOwAxAC4AMAAwADAATQBvAG4AaQB2AG8AIABPAG0AYQBuAGkAIABSAGkAYQBsACAA" +
        "QgBvAGwAZABWAGUAcgBzAGkAbwBuACAAMQAuADAAMAAwAE0AbwBuAGkAdgBvAE8AbQBhAG4AaQBSAGkAYQBsAC0AQgBvAGwA" +
        "ZABVACsAMgAwAEMANAAgAE8ATQBBAE4ASQAgAFIASQBBAEwAIABTAEkARwBOACAAbwBuAGwAeQAsACAAbQBlAHQAcgBpAGMA" +
        "cwAgAG0AYQB0AGMAaABlAGQAIAB0AG8AIABNAGEAbgByAG8AcABlACwAIABmAG8AcgAgAE0AbwBuAGkAdgBvAC4AAAAAAgAA" +
        "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAAAwECAQMHdW5pMDBBMAd1bmkyMEM0AAA="
}

// MARK: - Helpers

/// The first of its views that fits (ViewThatFits on iOS 16+). iOS 15 has no
/// way to measure, so it picks by text size: the first layout up to xxLarge,
/// the next-to-last above it.
private struct Fitting<A: View, B: View, C: View, D: View, E: View>: View {
    let axis: Axis.Set
    let count: Int
    let a: A, b: B, c: C, d: D, e: E

    init(axis: Axis.Set = .vertical, @ViewBuilder _ views: () -> TupleView<(A, B, C)>)
    where D == EmptyView, E == EmptyView {
        self.axis = axis
        count = 3
        (a, b, c) = views().value
        d = EmptyView(); e = EmptyView()
    }

    init(axis: Axis.Set = .vertical, @ViewBuilder _ views: () -> TupleView<(A, B, C, D)>)
    where E == EmptyView {
        self.axis = axis
        count = 4
        (a, b, c, d) = views().value
        e = EmptyView()
    }

    init(axis: Axis.Set = .vertical, @ViewBuilder _ views: () -> TupleView<(A, B, C, D, E)>) {
        self.axis = axis
        count = 5
        (a, b, c, d, e) = views().value
    }

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if #available(iOS 16.0, *) {
            switch count {
            case 3: ViewThatFits(in: axis) { a; b; c }
            case 4: ViewThatFits(in: axis) { a; b; c; d }
            default: ViewThatFits(in: axis) { a; b; c; d; e }
            }
        } else if typeSize >= .xxxLarge {
            switch count {
            case 3: b
            case 4: c
            default: d
            }
        } else {
            a
        }
    }
}

private extension View {
    /// The widget's background: the palette surface, with iOS 17's system
    /// margins, or this padding before iOS 17.
    @ViewBuilder
    func widgetSurface(_ color: Color) -> some View {
        if #available(iOS 17.0, *) {
            containerBackground(for: .widget) { color }
        } else {
            padding(16).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(color)
        }
    }

    /// Tinted in the accented and vibrant renderings (iOS 16+).
    @ViewBuilder
    func accentable() -> some View {
        if #available(iOS 16.0, *) { widgetAccentable() } else { self }
    }
}

private extension Text {
    /// Text set left to right, like the app: a figure that starts with an
    /// Arabic-script currency symbol (ر.ع.) would otherwise turn the whole
    /// line right to left and move the symbol after the digits.
    init(ltr text: String) {
        self.init(verbatim: "\u{200E}" + text)
    }
}

private extension Font.TextStyle {
    var uiKit: UIFont.TextStyle {
        switch self {
        case .largeTitle: return .largeTitle
        case .title: return .title1
        case .title2: return .title2
        case .title3: return .title3
        case .headline: return .headline
        case .subheadline: return .subheadline
        case .callout: return .callout
        case .footnote: return .footnote
        case .caption: return .caption1
        case .caption2: return .caption2
        default: return .body
        }
    }
}

private extension DynamicTypeSize {
    var uiKit: UIContentSizeCategory {
        switch self {
        case .xSmall: return .extraSmall
        case .small: return .small
        case .medium: return .medium
        case .large: return .large
        case .xLarge: return .extraLarge
        case .xxLarge: return .extraExtraLarge
        case .xxxLarge: return .extraExtraExtraLarge
        case .accessibility1: return .accessibilityMedium
        case .accessibility2: return .accessibilityLarge
        case .accessibility3: return .accessibilityExtraLarge
        case .accessibility4: return .accessibilityExtraExtraLarge
        case .accessibility5: return .accessibilityExtraExtraExtraLarge
        @unknown default: return .large
        }
    }
}

// MARK: - Widget Configuration

struct MonivoWidget: Widget {
    let kind: String = "MonivoWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            MonivoWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Monivo")
        .description("Today's safe spending for your active budget, at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

// MARK: - Widget Bundle (for multiple widgets)

@main
struct MonivoWidgetBundle: WidgetBundle {
    var body: some Widget {
        MonivoWidget()
        // outside: P5 — the Control Center control (MonivoControl.swift).
        if #available(iOS 18.0, *) {
            MonivoControl()
        }
    }
}
