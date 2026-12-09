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

    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) {
        completion(entries().first ?? Self.sample)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
        let list = entries()
        // One entry per midnight; ask again after the last day the app handed over.
        completion(Timeline(entries: list.isEmpty ? [Self.sample] : list, policy: .atEnd))
    }

    /// Today and the days after it, each starting at its own midnight.
    private func entries() -> [DayEntry] {
        guard let data = UserDefaults(suiteName: "group.com.emilyley.simplicitychallenge")?.data(forKey: "widgetSnapshot"),
              let days = try? JSONDecoder().decode([StoredDay].self, from: data) else { return [] }
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let parse = DateFormatter()
        parse.calendar = cal
        parse.dateFormat = "yyyy-MM-dd"
        return days.compactMap { d in
            guard let date = parse.date(from: d.date), date >= today else { return nil }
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

    /// Tiny flag, "TODAY'S TASK", the title. No streak.
    private var lockScreen: some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 4) {
                Image(systemName: "flag.fill").font(.system(size: 9, weight: .bold))
                Text(entry.done ? "DONE TODAY" : "TODAY'S TASK")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1)
            }
            Text(entry.done ? "See you tomorrow." : entry.title)
                .font(WidgetFonts.butler(15))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .containerBackground(for: .widget) { Color.clear }
    }

    /// 10% day-color wash, striped topper, gold TODAY, title in Butler. Done: "Done! / See you tomorrow."
    private var homeScreen: some View {
        let navy = Color(hex: "14466C")
        return VStack(alignment: .leading, spacing: 0) {
            WidgetStripes(color: entry.color).frame(height: 5)
            VStack(alignment: entry.done ? .center : .leading, spacing: 6) {
                if entry.done {
                    Spacer(minLength: 0)
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(entry.color))
                    Text("Done!")
                        .font(WidgetFonts.butler(family == .systemSmall ? 24 : 26))
                        .foregroundStyle(navy)
                    Text("See you tomorrow.")
                        .font(.system(size: 12))
                        .foregroundStyle(navy.opacity(0.7))
                    Spacer(minLength: 0)
                } else {
                    Text("TODAY")
                        .font(WidgetFonts.brandon(10))
                        .tracking(2)
                        .foregroundStyle(Color(hex: "B8963E"))
                    Text(entry.title)
                        .font(WidgetFonts.butler(family == .systemSmall ? 19 : 22))
                        .foregroundStyle(navy)
                        .lineLimit(family == .systemSmall ? 4 : 3)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: entry.done ? .center : .topLeading)
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 12)
        }
        .containerBackground(for: .widget) { entry.color.wash(0.10) }
    }
}

/// Fine vertical stripes: every line 2pt, every gap 3pt, on whole pixels (same as the app).
private struct WidgetStripes: View {
    var color: Color
    @Environment(\.displayScale) private var scale

    var body: some View {
        Canvas { context, size in
            let l = (2 * scale).rounded() / scale, g = (3 * scale).rounded() / scale
            let count = max(1, Int(((size.width + g) / (l + g)).rounded(.down)))
            let run = CGFloat(count) * l + CGFloat(count - 1) * g
            var x = (((size.width - run) / 2) * scale).rounded(.down) / scale
            for _ in 0..<count {
                context.fill(Path(CGRect(x: x, y: 0, width: l, height: size.height)), with: .color(color))
                x += l + g
            }
        }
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
