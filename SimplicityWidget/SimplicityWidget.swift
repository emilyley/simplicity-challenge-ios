import ActivityKit
import AppIntents
import CoreText
import SwiftUI
import WidgetKit

// Today's task on the Home Screen (small, medium) and Lock Screen (rectangular).
// Approved board screens 19/19b (Emily, Dec 9). Data comes from the app through the
// App Group (WidgetBridge in the app). A tap opens Today; a tap on the circle checks it off
// (screen 22, Dec 12). Also the 15-minute timer on the Lock Screen (screen 23).

@main
struct SimplicityWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        TimerLiveActivity()
    }
}

// MARK: - Check it off from the widget (screen 22)

/// One tap on the circle marks today's task done, no need to open the app. The app folds it in
/// next time it opens (the widget can't reach the app's own storage).
struct CheckOffTodayIntent: AppIntent {
    static var title: LocalizedStringResource = "Mark today's task done"
    static var isDiscoverable: Bool = false

    func perform() async throws -> some IntentResult {
        SharedDone.mark(SharedDone.todayKey())
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// The App Group mailbox the app reads (ProgressStore.mergePendingDone).
enum SharedDone {
    static let appGroup = "group.com.emilyley.simplicitychallenge"

    static func todayKey() -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        return String(format: "d-%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func mark(_ refKey: String) {
        guard let group = UserDefaults(suiteName: appGroup) else { return }
        var pending = group.dictionary(forKey: "pendingDone") as? [String: Double] ?? [:]
        pending[refKey] = Date().timeIntervalSince1970
        group.set(pending, forKey: "pendingDone")
        // Flip the widget's own copy of the day right away.
        guard refKey.hasPrefix("d-"), let data = group.data(forKey: "widgetSnapshot"),
              var days = try? JSONDecoder().decode([StoredDay].self, from: data) else { return }
        let date = String(refKey.dropFirst(2))
        days = days.map { $0.date == date ? StoredDay(date: $0.date, title: $0.title, color: $0.color, done: true) : $0 }
        if let out = try? JSONEncoder().encode(days) { group.set(out, forKey: "widgetSnapshot") }
    }
}

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TodayTask", provider: Provider()) { entry in
            TodayWidgetView(entry: entry)
                .widgetURL(URL(string: "simplicitychallenge://today"))
        }
        .configurationDisplayName("Today's task")
        .description("Today's Simplicity Challenge task.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
        .contentMarginsDisabled()
    }
}

// MARK: - Data

struct DayEntry: TimelineEntry {
    let date: Date
    let title: String
    let color: Color
    let done: Bool
}

struct StoredDay: Codable {
    let date: String
    let title: String
    let color: String
    let done: Bool
}

struct Provider: TimelineProvider {
    private static let sample = DayEntry(date: Date(), title: "Clear out the junk drawer",
                                         color: Color(hex: "14466C"), done: false)

    func placeholder(in context: Context) -> DayEntry { Self.sample }

    /// Before the app has handed anything over (or after two weeks unopened): no made-up task.
    private static let empty = DayEntry(date: Date(), title: "Open the app for today's task",
                                        color: Color(hex: "14466C"), done: false)

    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) {
        // The widget gallery shows the sample; a real widget shows real data or the empty state.
        completion(context.isPreview ? Self.sample : (entries().first ?? Self.empty))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
        let list = entries()
        // One entry per midnight; ask again after the last day the app handed over.
        completion(Timeline(entries: list.isEmpty ? [Self.empty] : list, policy: .atEnd))
    }

    /// Today and the days after it, each starting at its own midnight.
    private func entries() -> [DayEntry] {
        guard let data = UserDefaults(suiteName: "group.com.emilyley.simplicitychallenge")?.data(forKey: "widgetSnapshot"),
              let days = try? JSONDecoder().decode([StoredDay].self, from: data) else { return [] }
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return days.compactMap { d in
            // Same parsing as the app's DayKey (numbers, current calendar), so they always agree.
            let p = d.date.split(separator: "-").compactMap { Int($0) }
            guard p.count == 3, let date = cal.date(from: DateComponents(year: p[0], month: p[1], day: p[2])),
                  date >= today else { return nil }
            return DayEntry(date: date == today ? Date() : date, title: d.title,
                            color: Color(hex: d.color), done: d.done && date == today)
        }
    }
}

// MARK: - Views

struct TodayWidgetView: View {
    let entry: DayEntry
    @Environment(\.widgetFamily) private var family

    init(entry: DayEntry) {
        self.entry = entry
        WidgetFonts.register()
    }

    var body: some View {
        switch family {
        case .accessoryRectangular: lockScreen
        default: homeScreen
        }
    }

    /// Our flag, "TODAY'S TASK", the title in Helvetica (Butler is hard to read small). No streak.
    private var lockScreen: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                WidgetFlag().frame(width: 8, height: 10.5)
                Text(entry.done ? "DONE TODAY" : "TODAY'S TASK")
                    .font(.custom("HelveticaNeue-Bold", size: 11))
                    .tracking(0.8)
            }
            Text(entry.done ? "See you tomorrow." : entry.title)
                .font(.custom("HelveticaNeue-Medium", size: 17))
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) { Color.clear }
    }

    /// A mini task card (Emily, Dec 15, slide 22): the full day color, the stripe ribbon on
    /// top, TODAY in Figtree Bold caps, the title in big Figtree Bold caps with balanced
    /// lines, 15 MIN · $0 at the bottom, and a white circle to tap. Done: a solid white
    /// circle with a day-color check, DONE! and "See you tomorrow." in Figtree italic.
    private var homeScreen: some View {
        let small = family == .systemSmall
        return VStack(spacing: 0) {
            HStack(alignment: .center) {
                Text("TODAY")
                    .font(WidgetFonts.figtree(10, "Figtree-Bold"))
                    .tracking(2)
                    .foregroundStyle(.white.opacity(0.9))
                Spacer(minLength: 0)
                tappableCircle
            }
            Spacer(minLength: 4)
            if entry.done {
                VStack(spacing: 5) {
                    Text("DONE!")
                        .font(WidgetFonts.figtree(small ? 20 : 22, "Figtree-Bold"))
                        .tracking(0.9)
                    Text("See you tomorrow.")
                        .font(WidgetFonts.figtree(13, "Figtree-Italic"))
                }
                .foregroundStyle(.white)
            } else {
                Text(WidgetTitle.balanced(entry.title.uppercased()))
                    .font(WidgetFonts.figtree(small ? 17 : 21, "Figtree-Bold"))
                    .tracking(small ? 0.6 : 0.8)
                    .lineSpacing(1)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .lineLimit(small ? 4 : 3)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 4)
            if !entry.done {
                Text("15 MIN · $0")
                    .font(WidgetFonts.figtree(10, "Figtree-Bold"))
                    .tracking(2)
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, small ? 14 : 16)
        .padding(.top, 18)
        .padding(.bottom, 13)
        .overlay(alignment: .top) { WidgetStripes().frame(height: 7) }
        .containerBackground(for: .widget) { entry.color }
    }

    /// The ring checks the task off in place (iOS 17 and later); a happy buzz is the system's.
    @ViewBuilder private var tappableCircle: some View {
        if entry.done {
            checkCircle
        } else {
            Button(intent: CheckOffTodayIntent()) {
                checkCircle
                    .padding(6)          // a bigger target than the ring
                    .contentShape(Rectangle())
                    .padding(-6)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Mark today's task done")
        }
    }

    /// Open white ring to check off; solid white circle with a day-color check once done.
    private var checkCircle: some View {
        ZStack {
            if entry.done {
                Circle().fill(.white)
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(entry.color)
            } else {
                Circle().strokeBorder(.white, lineWidth: 1.6)
            }
        }
        .frame(width: 20, height: 20)
    }
}

/// The card ribbon: white lines at 55%, every line and every gap the same width, snapped to
/// whole device pixels so they stay equal on every iPhone.
private struct WidgetStripes: View {
    @Environment(\.displayScale) private var scale
    var body: some View {
        Canvas { ctx, size in
            let line = max(2, (2 * scale).rounded()) / scale
            var x: CGFloat = 0
            while x < size.width {
                ctx.fill(Path(CGRect(x: x, y: 0, width: line, height: size.height)),
                         with: .color(.white.opacity(0.55)))
                x += line * 2
            }
        }
    }
}

/// Balanced title lines for the widget, the same idea as the app's cards: no lone word on a
/// line if it can be helped, lines close in length, a 3-line title with the middle longest.
enum WidgetTitle {
    static func balanced(_ title: String) -> String {
        let words = title.split(separator: " ").map(String.init)
        guard words.count > 2 else { return words.count == 2 ? words.joined(separator: "\n") : title }
        func len(_ w: ArraySlice<String>) -> Int { w.joined(separator: " ").count }
        var best = title, bestCost = Int.max
        // Two lines.
        for i in 1..<words.count {
            let a = len(words[0..<i]), b = len(words[i...])
            let cost = abs(a - b) * 2
            if cost < bestCost { bestCost = cost; best = words[0..<i].joined(separator: " ") + "\n" + words[i...].joined(separator: " ") }
        }
        // Three lines for five words or more: top and bottom shorter than the middle.
        if words.count >= 5 {
            for i in 1..<(words.count - 1) {
                for j in (i + 1)..<words.count {
                    let a = len(words[0..<i]), m = len(words[i..<j]), c = len(words[j...])
                    let cost = max(a, m, c) - min(a, m, c) + (max(a, c) > m ? 6 : 0) - 4
                    if cost < bestCost {
                        bestCost = cost
                        best = [words[0..<i], words[i..<j], words[j...]].map { $0.joined(separator: " ") }.joined(separator: "\n")
                    }
                }
            }
        }
        return best
    }
}

/// The Simplified flag (same as the app's Today tab): a banner with a notch at the bottom.
private struct WidgetFlag: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.midX, y: r.minY + r.height * 18.5 / 22.4))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// Uses the app's own Butler and Brandon files (inside the app bundle that holds this widget).
enum WidgetFonts {
    private static var done = false

    static func register() {
        guard !done else { return }
        done = true
        // …/SimplicityChallenge.app/PlugIns/SimplicityWidget.appex -> …/SimplicityChallenge.app
        let app = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
        for name in ["Butler-Light.otf", "BrandonGrotesque-Bold.otf", "Figtree_700Bold.ttf", "Figtree_400Regular_Italic.ttf"] {
            let url = app.appendingPathComponent(name)
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    static func butler(_ size: CGFloat) -> Font {
        UIFont(name: "Butler-Light", size: size) != nil ? .custom("Butler-Light", size: size) : .system(size: size, design: .serif)
    }

    static func brandonCapHeight(_ size: CGFloat) -> CGFloat {
        (UIFont(name: "BrandonGrotesque-Bold", size: size) ?? .systemFont(ofSize: size, weight: .bold)).capHeight
    }

    /// Figtree by PostScript name ("Figtree-Bold", "Figtree-Italic"), system font as a fallback.
    static func figtree(_ size: CGFloat, _ name: String) -> Font {
        UIFont(name: name, size: size) != nil ? .custom(name, size: size)
            : .system(size: size, weight: name.hasSuffix("Bold") ? .bold : .regular)
    }

    static func brandon(_ size: CGFloat) -> Font {
        UIFont(name: "BrandonGrotesque-Bold", size: size) != nil ? .custom("BrandonGrotesque-Bold", size: size) : .system(size: size, weight: .bold)
    }
}

extension Color {
    init(hex: String) {
        let v = UInt32(hex, radix: 16) ?? 0x14466C
        self.init(.sRGB, red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255,
                  blue: Double(v & 0xFF) / 255, opacity: 1)
    }

    /// This color mixed into white: 0.10 = a 10% wash.
    func wash(_ amount: Double) -> Color {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a)
        let k = amount
        return Color(.sRGB, red: 1 - (1 - r) * k, green: 1 - (1 - g) * k, blue: 1 - (1 - b) * k, opacity: 1)
    }
}

// MARK: - The 15-minute timer on the Lock Screen and in the Dynamic Island (screen 23)

/// Same shape as the app's copy in TimerView.swift (the app starts and updates it).
struct TimerActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// Set while running; nil while paused.
        var endDate: Date?
        /// Seconds left when paused.
        var remaining: Double
    }
    var title: String
    var refKey: String
}

/// Pause or resume from the Lock Screen. Runs in the app (a Live Activity intent).
struct TimerPauseIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Pause or resume the timer"
    static var isDiscoverable: Bool = false
    init() {}

    func perform() async throws -> some IntentResult {
        for activity in Activity<TimerActivityAttributes>.activities {
            let s = activity.content.state
            let next: TimerActivityAttributes.ContentState = s.endDate != nil
                ? .init(endDate: nil, remaining: max(0, s.endDate!.timeIntervalSinceNow))
                : .init(endDate: Date().addingTimeInterval(s.remaining), remaining: s.remaining)
            await activity.update(ActivityContent(state: next, staleDate: nil))
            NotificationCenter.default.post(name: Notification.Name("timerStateChanged"), object: nil)
        }
        return .result()
    }
}

/// Mark it done without unlocking. Runs in the app (a Live Activity intent).
struct TimerDoneIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Mark it done"
    static var isDiscoverable: Bool = false
    @Parameter(title: "Task") var refKey: String
    init() {}
    init(refKey: String) { self.refKey = refKey }

    func perform() async throws -> some IntentResult {
        SharedDone.mark(refKey)
        for activity in Activity<TimerActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        NotificationCenter.default.post(name: Notification.Name("pendingDoneArrived"), object: nil)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct TimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerActivityAttributes.self) { context in
            TimerLockScreenView(context: context)
                .activityBackgroundTint(Color(hex: "14466C"))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text("15-MIN TIMER")
                        .font(WidgetFonts.brandon(10))
                        .tracking(1.4)
                        .foregroundStyle(Color(hex: "D9B860"))
                        .padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    TimerClock(state: context.state)
                        .font(.system(size: 22, weight: .semibold).monospacedDigit())
                        .padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(context.attributes.title)
                            .font(.custom("HelveticaNeue", size: 15))
                            .lineLimit(1)
                        TimerButtons(context: context)
                    }
                    .padding(.horizontal, 6)
                }
            } compactLeading: {
                Image(systemName: "timer").foregroundStyle(Color(hex: "D9B860"))
            } compactTrailing: {
                TimerClock(state: context.state)
                    .font(.system(size: 14, weight: .semibold).monospacedDigit())
                    .frame(width: 44)
            } minimal: {
                Image(systemName: "timer").foregroundStyle(Color(hex: "D9B860"))
            }
        }
    }
}

/// Counts down by itself while running; shows the time left while paused.
struct TimerClock: View {
    let state: TimerActivityAttributes.ContentState

    var body: some View {
        if let end = state.endDate, end > Date() {
            Text(timerInterval: Date()...end, countsDown: true)
                .multilineTextAlignment(.trailing)
        } else {
            let s = Int(state.remaining.rounded(.up))
            Text(String(format: "%d:%02d", s / 60, s % 60))
        }
    }
}

struct TimerButtons: View {
    let context: ActivityViewContext<TimerActivityAttributes>

    var body: some View {
        HStack(spacing: 10) {
            Button(intent: TimerPauseIntent()) {
                Text(context.state.endDate == nil ? "RESUME" : "PAUSE")
                    .font(WidgetFonts.brandon(11))
                    .tracking(1.6)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 34)
                    .background(RoundedRectangle(cornerRadius: 9).strokeBorder(.white.opacity(0.6), lineWidth: 1.5))
            }
            .buttonStyle(.plain)
            Button(intent: TimerDoneIntent(refKey: context.attributes.refKey)) {
                Text("MARK IT DONE")
                    .font(WidgetFonts.brandon(11))
                    .tracking(1.6)
                    .foregroundStyle(Color(hex: "14466C"))
                    .frame(maxWidth: .infinity, minHeight: 34)
                    .background(.white, in: RoundedRectangle(cornerRadius: 9))
            }
            .buttonStyle(.plain)
        }
    }
}

struct TimerLockScreenView: View {
    let context: ActivityViewContext<TimerActivityAttributes>

    init(context: ActivityViewContext<TimerActivityAttributes>) {
        self.context = context
        WidgetFonts.register()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                // The app icon, so it's clear whose timer this is (Emily, Dec 15).
                Image("AppMark")
                    .resizable()
                    .frame(width: 24, height: 24)
                    .clipShape(RoundedRectangle(cornerRadius: 5.5, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                        .strokeBorder(.white.opacity(0.25), lineWidth: 0.5))
                Text("15-MINUTE TIMER")
                    .font(WidgetFonts.brandon(11))
                    .tracking(1.8)
                    .foregroundStyle(Color(hex: "D9B860"))
                Spacer()
                TimerClock(state: context.state)
                    .font(.system(size: 30, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white)
            }
            Text(context.attributes.title)
                .font(.custom("HelveticaNeue", size: 16))
                .foregroundStyle(.white)
                .lineLimit(2)
            TimerButtons(context: context)
        }
        .padding(16)
    }
}
