import CoreText
import SwiftUI
import WidgetKit

// Today's task on the Home Screen (small, medium) and Lock Screen (rectangular).
// Approved board screens 19/19b (Emily, Dec 9). Data comes from the app through the
// App Group (WidgetBridge in the app). A tap opens Today.

@main
struct SimplicityWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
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

private struct StoredDay: Codable {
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

    /// 10% day-color wash, solid day-color bar, our flag + gold TODAY, a Helvetica title.
    /// Small: the check circle sits top right, level with the flag; nothing at the bottom.
    /// Medium: circle bottom left with a dainty THE SIMPLICITY CHALLENGE (no ®), centered on
    /// the circle by cap height. Done: same top row with a filled circle, then "Done!" and
    /// "See you tomorrow.", all left-aligned (Emily, Dec 9).
    private var homeScreen: some View {
        let navy = Color(hex: "14466C")
        let small = family == .systemSmall
        return VStack(alignment: .leading, spacing: 0) {
            Rectangle().fill(entry.color).frame(height: 5)   // solid bar, no stripes (Emily, Dec 9)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    WidgetFlag().fill(entry.color).frame(width: 9, height: 12)
                    Text("TODAY")
                        .font(WidgetFonts.brandon(11))
                        .tracking(2)
                        .foregroundStyle(Color(hex: "B8963E"))
                    Spacer(minLength: 0)
                    if small || entry.done { checkCircle }
                }
                if entry.done {
                    Text("Done!")
                        .font(.custom("HelveticaNeue", size: small ? 17 : 20))
                        .foregroundStyle(navy)
                    Text("See you tomorrow.")
                        .font(.custom("HelveticaNeue", size: 13))
                        .foregroundStyle(Color(hex: "5E6E82"))
                    Spacer(minLength: 0)
                } else {
                    Text(entry.title)
                        .font(.custom("HelveticaNeue", size: small ? 17 : 20))   // regular (Emily, Dec 9)
                        .foregroundStyle(navy)
                        .lineLimit(small ? 4 : 3)
                        .minimumScaleFactor(0.75)
                    Spacer(minLength: 0)
                    if !small {
                        HStack(alignment: .center, spacing: 7) {
                            checkCircle
                            Text("THE SIMPLICITY CHALLENGE")
                                .font(WidgetFonts.brandon(8.5))
                                .tracking(1.5)
                                .foregroundStyle(navy.opacity(0.6))
                                // Center the CAPS (not the line box) on the circle.
                                .alignmentGuide(VerticalAlignment.center) { d in
                                    d[.firstTextBaseline] - WidgetFonts.brandonCapHeight(8.5) / 2
                                }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(.horizontal, 15)
            .padding(.top, 12)
            .padding(.bottom, 13)
        }
        .containerBackground(for: .widget) { entry.color.wash(0.10) }
    }

    /// Empty ring to check off; filled day-color circle with a white check once done.
    private var checkCircle: some View {
        ZStack {
            if entry.done {
                Circle().fill(entry.color)
                Image(systemName: "checkmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
            } else {
                Circle().strokeBorder(entry.color, lineWidth: 1.6)
            }
        }
        .frame(width: 18, height: 18)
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
        for name in ["Butler-Light.otf", "BrandonGrotesque-Bold.otf"] {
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
