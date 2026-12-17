import Foundation
import Observation
import SwiftUI

/// A product link under a task ("Optional upgrade").
struct Upgrade: Codable, Hashable {
    let copy: String
    let name: String?
    let url: URL
    let image: URL?
    /// Backups if this one is sold out, in order: another colorway, then a product that
    /// does the same job (from the "Upgrade Backups" tab). Each has its own line.
    let alternates: [Upgrade]

    enum CodingKeys: String, CodingKey { case copy, name, url, img, alts }

    init(copy: String, name: String?, url: URL, image: URL?, alternates: [Upgrade] = []) {
        self.copy = copy
        self.name = name
        self.url = url
        self.image = image
        self.alternates = alternates
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        copy = try c.decode(String.self, forKey: .copy)
        name = try c.decodeIfPresent(String.self, forKey: .name)
        url = try c.decode(URL.self, forKey: .url)
        image = (try? c.decodeIfPresent(String.self, forKey: .img)).flatMap { $0 }.flatMap { URL(string: $0) }
        alternates = (try? c.decodeIfPresent([Upgrade].self, forKey: .alts)) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(copy, forKey: .copy)
        try c.encodeIfPresent(name, forKey: .name)
        try c.encode(url, forKey: .url)
        try c.encodeIfPresent(image?.absoluteString, forKey: .img)
        if !alternates.isEmpty { try c.encode(alternates, forKey: .alts) }
    }

    /// This product, then its backups.
    var chain: [Upgrade] { [self] + alternates }

    /// A real thing to hold (Emily, Dec 9): never a printable, digital planner, gift card, Frame TV art
    /// or anything Printful makes (the Printful tag is checked with stock, in ShopStock).
    var isPhysical: Bool { ProductRule.isPhysical(handle: url.lastPathComponent) }
}

/// Task upgrades are always physical products (Emily, Dec 9). One rule for the build script's
/// data, the shop feed, backups, the Shopify-tagged default and the remote file alike.
enum ProductRule {
    /// Shopify product types that are never shown under a task.
    static let excludedTypes: Set<String> = ["printables", "digital planners", "gift cards", "frame tv art", "tumblers"]
    /// Shopify tags that are never shown: "printful" marks print-on-demand items (Emily, Dec 9).
    /// Not every Printful item is tagged (Misty Meadow isn't), so tumblers, which are all
    /// Printful, are also blocked by type and by "tumbler" in the link.
    static let excludedTags: Set<String> = ["printful"]

    static func isPhysical(handle: String, type: String? = nil, tags: [String] = []) -> Bool {
        if let type, excludedTypes.contains(type.lowercased()) { return false }
        if tags.contains(where: { excludedTags.contains($0.lowercased()) }) { return false }
        let h = handle.lowercased()
        // "prinable" is a real misspelled link in the shop.
        return !["printable", "prinable", "digital", "frame-tv", "tv-art", "tumbler"].contains { h.contains($0) }
    }
}

/// One task, as stored in tasks.json (built from the "365 Calendar" tab by tools/build_tasks.py).
struct TaskItem: Decodable, Hashable {
    let title: String
    let minutes: Int
    let steps: [String]
    /// The italic note under the bullets, word for word (Emily, Dec 9 pm).
    let permission: String?
    let why: String?
    let upgrade: Upgrade?
    let area: String?
    /// Past tense, first person, for the story card: "Edited my holiday decor" (sheet col Y).
    let doneLine: String?
    /// Hand-picked line count for the big caps title (Emily, Dec 15 card review).
    var titleLines: Int? = nil
    /// Hand-picked exact lines for the big caps title.
    var titleBreaks: [String]? = nil
    /// What it costs, when it isn't $0 (a few bonus-round tasks, like a car wash; Dec 15).
    var cost: String? = nil

    /// "15 min · $0" for the card.
    var metaLine: String { "\(minutes) min · \(cost ?? "$0")" }

    enum CodingKeys: String, CodingKey {
        case title = "t", minutes = "m", steps = "s", permission = "p", why, upgrade = "up", area, doneLine = "dn"
        case titleLines = "tl", titleBreaks = "tb", cost = "c"
    }

    init(title: String, minutes: Int = 15, steps: [String], permission: String? = nil,
         why: String? = nil, upgrade: Upgrade? = nil, area: String? = nil, doneLine: String? = nil) {
        self.title = title
        self.minutes = minutes
        self.steps = steps
        self.permission = permission
        self.why = why
        self.upgrade = upgrade
        self.area = area
        self.doneLine = doneLine
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // Every task title ends with a period (Emily, Dec 9); safety net for the content.
        title = try c.decode(String.self, forKey: .title).endingPunctuated
        minutes = try c.decodeIfPresent(Int.self, forKey: .minutes) ?? 15
        // One paragraph each: never a hard line break inside a step (Emily, Dec 9).
        steps = (try c.decodeIfPresent([String].self, forKey: .steps) ?? []).map(\.oneLine)
        permission = try c.decodeIfPresent(String.self, forKey: .permission)?.oneLine
        why = try c.decodeIfPresent(String.self, forKey: .why)
        upgrade = try? c.decodeIfPresent(Upgrade.self, forKey: .upgrade)
        area = try c.decodeIfPresent(String.self, forKey: .area)
        doneLine = try c.decodeIfPresent(String.self, forKey: .doneLine)?.endingPunctuated
        titleLines = try? c.decodeIfPresent(Int.self, forKey: .titleLines)
        titleBreaks = try? c.decodeIfPresent([String].self, forKey: .titleBreaks)
        cost = try? c.decodeIfPresent(String.self, forKey: .cost)
    }

    static let placeholder = TaskItem(
        title: "Clear one kitchen counter",
        steps: ["Take everything off one counter.", "Wipe it down.", "Put back only what you use every day."],
        permission: "to let a bare counter stay bare."
    )
}

/// One date on the 365-day calendar. Same task for everyone on that date.
struct CalendarDay: Decodable, Hashable {
    let month: Int
    let day: Int
    /// Small label over the task, from the sheet's "App label" column:
    /// "Simplicity Challenge", "Spring Cleaning · Day 3", "The Original Simplicity Challenge · Day 5".
    let label: String
    let task: TaskItem

    enum CodingKeys: String, CodingKey { case month = "mo", day = "d", label }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        month = try c.decode(Int.self, forKey: .month)
        day = try c.decode(Int.self, forKey: .day)
        label = try c.decodeIfPresent(String.self, forKey: .label) ?? "Simplicity Challenge"
        task = try TaskItem(from: decoder)
    }
}

/// A 10-day challenge (Spring Cleaning, Holiday Prep...). Its days are also on the
/// calendar, starting on `startMonth`/`startDay` every year.
struct Challenge: Decodable, Hashable, Identifiable {
    let id: String
    let name: String
    let blurb: String
    let colorHex: String
    let tintHex: String
    let inkHex: String
    let startMonth: Int
    let startDay: Int
    /// No season: start whenever (the 1-Hour Sprint, Dec 15). No "opens today" reminder.
    let anytime: Bool
    let days: [TaskItem]

    enum CodingKeys: String, CodingKey { case id, name, blurb, color, tint, ink, start, days, anytime }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        blurb = try c.decodeIfPresent(String.self, forKey: .blurb) ?? ""
        colorHex = try c.decode(String.self, forKey: .color)
        tintHex = try c.decodeIfPresent(String.self, forKey: .tint) ?? "E4ECF7"
        inkHex = try c.decodeIfPresent(String.self, forKey: .ink) ?? colorHex
        let start = try c.decodeIfPresent([Int].self, forKey: .start) ?? [1, 1]
        startMonth = start.first ?? 1
        startDay = start.count > 1 ? start[1] : 1
        days = try c.decode([TaskItem].self, forKey: .days)
        anytime = try c.decodeIfPresent(Bool.self, forKey: .anytime) ?? false
    }

    /// Ribbon and accent color.
    var color: Color { Color(hexString: colorHex) }
    /// Soft card background.
    var tint: Color { Color(hexString: tintHex) }
    /// Text color on the tint (darker than `color` for light colors like citron).
    var ink: Color { Color(hexString: inkHex) }
    var totalMinutes: Int { days.reduce(0) { $0 + $1.minutes } }

    /// Day 1 of this challenge in a given year.
    func firstDate(year: Int, calendar: Calendar = .current) -> Date {
        calendar.date(from: DateComponents(year: year, month: startMonth, day: startDay)) ?? Date()
    }

    /// The calendar date of `day` (1-based) in a given year.
    func date(ofDay day: Int, year: Int, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: day - 1, to: firstDate(year: year, calendar: calendar)) ?? Date()
    }
}

/// Which task we mean: the task for a calendar date, or a challenge day done "anytime".
enum TaskRef: Hashable, Identifiable {
    case dated(String)                    // "2026-12-06"
    case challenge(String, Int)           // challenge id, 1-based day (only when challenges run anytime)

    var id: String { key }

    /// Saved in progress: "d-2026-12-06", "c-holiday-3".
    var key: String {
        switch self {
        case .dated(let day): "d-\(day)"
        case .challenge(let id, let day): "c-\(id)-\(day)"
        }
    }

    static func date(_ date: Date) -> TaskRef { .dated(DayKey.string(from: date)) }

    /// The real date for a dated task.
    var date: Date? {
        guard case .dated(let key) = self else { return nil }
        return DayKey.date(from: key)
    }
}

/// Everything in tasks.json.
@Observable
final class ContentLibrary {
    let calendar: [CalendarDay]
    let challenges: [Challenge]
    /// Last-resort pick when a day's product and its backups are all sold out. Ships in
    /// tasks.json; at run time ShopCatalog.houseDefault swaps in the newest planner (or a
    /// Shopify "app-default" tag, or RemoteConfig), so this only matters offline.
    let bundledFallbackUpgrade: Upgrade?
    private let byDate: [Int: CalendarDay]

    init(calendar: [CalendarDay], challenges: [Challenge], fallbackUpgrade: Upgrade? = nil) {
        self.calendar = calendar
        self.challenges = challenges
        self.bundledFallbackUpgrade = fallbackUpgrade
        byDate = Dictionary(calendar.map { ($0.month * 100 + $0.day, $0) }, uniquingKeysWith: { a, _ in a })
    }

    private struct File: Decodable {
        let calendar: [CalendarDay]
        let challenges: [Challenge]
        let fallbackUpgrade: Upgrade?
    }

    static func load(bundle: Bundle = .main) -> ContentLibrary {
        guard
            let url = bundle.url(forResource: AppConfig.tasksFileName, withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let file = try? JSONDecoder().decode(File.self, from: data)
        else {
            assertionFailure("tasks.json is missing or malformed")
            return ContentLibrary(calendar: [], challenges: [])
        }
        return ContentLibrary(calendar: file.calendar, challenges: file.challenges, fallbackUpgrade: file.fallbackUpgrade)
    }

    func challenge(_ id: String) -> Challenge? {
        challenges.first { $0.id == id }
    }

    /// The calendar entry for a date (its month and day; Feb 29 only comes up in leap years).
    func entry(for date: Date) -> CalendarDay? {
        let c = Calendar.current.dateComponents([.month, .day], from: date)
        return byDate[(c.month ?? 1) * 100 + (c.day ?? 1)]
    }

    func entry(_ ref: TaskRef) -> CalendarDay? {
        ref.date.flatMap { entry(for: $0) }
    }

    func task(_ ref: TaskRef) -> TaskItem {
        switch ref {
        case .dated:
            return entry(ref)?.task ?? .placeholder
        case .challenge(let id, let day):
            guard let c = challenge(id), day >= 1, day <= c.days.count else { return .placeholder }
            return c.days[day - 1]
        }
    }

    /// The challenge a calendar label belongs to ("Spring Cleaning · Day 3" -> Spring Cleaning).
    func challenge(forLabel label: String) -> Challenge? {
        challenges.first { label.hasPrefix($0.name + " ·") }
    }

    /// Ribbon and button color for a task.
    func color(_ ref: TaskRef) -> Color {
        switch ref {
        case .dated:
            guard let date = ref.date else { return Palette.navy }
            if let label = entry(for: date)?.label, let c = challenge(forLabel: label) { return c.ink }
            return DayColor.color(for: Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 0)
        case .challenge(let id, _):
            return challenge(id)?.ink ?? Palette.navy
        }
    }

    /// The label over the task: "Simplicity Challenge", or just the round's name, "Holiday Prep".
    /// Bonus Rounds never show a day count (Emily, Dec 16).
    func label(_ ref: TaskRef) -> String {
        switch ref {
        case .dated: entry(ref)?.label ?? "Simplicity Challenge"
        case .challenge(let id, _): challenge(id)?.name ?? "Bonus Round"
        }
    }

    /// Label color: the challenge's color during a challenge, French blue otherwise.
    func labelColor(_ ref: TaskRef) -> Color {
        if case .challenge(let id, _) = ref { return challenge(id)?.ink ?? Palette.french }
        return challenge(forLabel: label(ref))?.ink ?? Palette.french
    }
}

/// Progress is saved by calendar date ("2026-12-01") for streaks.
enum DayKey {
    static func string(from date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func date(from key: String, calendar: Calendar = .current) -> Date? {
        let p = key.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: p[0], month: p[1], day: p[2]))
    }
}

extension String {
    /// Line breaks and runs of spaces become one space.
    var oneLine: String {
        split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }
}

extension String {
    /// The title as a sentence: keeps its own ending (". ! ? .\"" ), adds a period if it has none.
    var endingPunctuated: String {
        let t = trimmingCharacters(in: .whitespaces)
        let stripped = t.trimmingCharacters(in: CharacterSet(charactersIn: "\"”’)"))
        if let last = stripped.last, ".!?".contains(last) { return t }
        return t + "."
    }
}
