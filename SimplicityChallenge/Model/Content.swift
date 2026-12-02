import Foundation
import Observation
import SwiftUI

/// A product link under a task ("Optional upgrade").
struct Upgrade: Decodable, Hashable {
    let copy: String
    let name: String?
    let url: URL
    let image: URL?

    enum CodingKeys: String, CodingKey { case copy, name, url, img }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        copy = try c.decode(String.self, forKey: .copy)
        name = try c.decodeIfPresent(String.self, forKey: .name)
        url = try c.decode(URL.self, forKey: .url)
        image = (try? c.decodeIfPresent(String.self, forKey: .img)).flatMap { $0 }.flatMap { URL(string: $0) }
    }
}

/// One task, as stored in tasks.json (built from the Task Calendar sheet by tools/build_tasks.py).
struct TaskItem: Decodable, Hashable {
    let title: String
    let minutes: Int
    let steps: [String]
    /// "Give yourself permission..." line, stored without the lead-in.
    let permission: String?
    let why: String?
    let upgrade: Upgrade?
    let area: String?

    enum CodingKeys: String, CodingKey {
        case title = "t", minutes = "m", steps = "s", permission = "p", why, upgrade = "up", area
    }

    init(title: String, minutes: Int = 15, steps: [String], permission: String? = nil,
         why: String? = nil, upgrade: Upgrade? = nil, area: String? = nil) {
        self.title = title
        self.minutes = minutes
        self.steps = steps
        self.permission = permission
        self.why = why
        self.upgrade = upgrade
        self.area = area
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = try c.decode(String.self, forKey: .title)
        minutes = try c.decodeIfPresent(Int.self, forKey: .minutes) ?? 15
        steps = try c.decodeIfPresent([String].self, forKey: .steps) ?? []
        permission = try c.decodeIfPresent(String.self, forKey: .permission)
        why = try c.decodeIfPresent(String.self, forKey: .why)
        upgrade = try? c.decodeIfPresent(Upgrade.self, forKey: .upgrade)
        area = try c.decodeIfPresent(String.self, forKey: .area)
    }

    static let placeholder = TaskItem(
        title: "Clear one kitchen counter",
        steps: ["Take everything off one counter.", "Wipe it down.", "Put back only what you use every day."],
        permission: "to let a bare counter stay bare."
    )
}

/// An optional 10-day challenge (Holiday Prep, Spring Cleaning...). All days open, any order.
struct Challenge: Decodable, Hashable, Identifiable {
    let id: String
    let name: String
    let blurb: String
    let colorHex: String
    let tintHex: String
    let inkHex: String
    let days: [TaskItem]

    enum CodingKeys: String, CodingKey { case id, name, blurb, color, tint, ink, days }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        blurb = try c.decodeIfPresent(String.self, forKey: .blurb) ?? ""
        colorHex = try c.decode(String.self, forKey: .color)
        tintHex = try c.decodeIfPresent(String.self, forKey: .tint) ?? "E4ECF7"
        inkHex = try c.decodeIfPresent(String.self, forKey: .ink) ?? colorHex
        days = try c.decode([TaskItem].self, forKey: .days)
    }

    /// Ribbon and accent color.
    var color: Color { Color(hexString: colorHex) }
    /// Soft card background.
    var tint: Color { Color(hexString: tintHex) }
    /// Text color on the tint (darker than `color` for light colors like citron).
    var ink: Color { Color(hexString: inkHex) }
    var totalMinutes: Int { days.reduce(0) { $0 + $1.minutes } }
}

/// Which task we mean: an everyday task by its place in the list, or a challenge day.
enum TaskRef: Hashable, Identifiable {
    case everyday(Int)                    // 0-based
    case challenge(String, Int)           // challenge id, 1-based day

    var id: String { key }

    /// Saved in progress: "e-12", "c-holiday-3".
    var key: String {
        switch self {
        case .everyday(let i): "e-\(i)"
        case .challenge(let id, let day): "c-\(id)-\(day)"
        }
    }
}

/// Everything in tasks.json.
@Observable
final class ContentLibrary {
    let everyday: [TaskItem]
    let challenges: [Challenge]

    init(everyday: [TaskItem], challenges: [Challenge]) {
        self.everyday = everyday.isEmpty ? [TaskItem.placeholder] : everyday
        self.challenges = challenges
    }

    private struct File: Decodable {
        let everyday: [TaskItem]
        let challenges: [Challenge]
    }

    static func load(bundle: Bundle = .main) -> ContentLibrary {
        guard
            let url = bundle.url(forResource: AppConfig.tasksFileName, withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let file = try? JSONDecoder().decode(File.self, from: data)
        else {
            assertionFailure("tasks.json is missing or malformed")
            return ContentLibrary(everyday: [], challenges: [])
        }
        return ContentLibrary(everyday: file.everyday, challenges: file.challenges)
    }

    func challenge(_ id: String) -> Challenge? {
        challenges.first { $0.id == id }
    }

    func task(_ ref: TaskRef) -> TaskItem {
        switch ref {
        case .everyday(let i):
            return everyday[((i % everyday.count) + everyday.count) % everyday.count]
        case .challenge(let id, let day):
            guard let c = challenge(id), day >= 1, day <= c.days.count else { return .placeholder }
            return c.days[day - 1]
        }
    }

    /// Ribbon and button color for a task.
    func color(_ ref: TaskRef) -> Color {
        switch ref {
        case .everyday(let i): DayColor.color(for: i)
        case .challenge(let id, _): challenge(id)?.ink ?? Palette.navy
        }
    }

    /// Small label, e.g. "Day 4" or "Holiday Prep · Day 3".
    func label(_ ref: TaskRef) -> String {
        switch ref {
        case .everyday(let i): "Day \(i + 1)"
        case .challenge(let id, let day): "\(challenge(id)?.name ?? "Challenge") · Day \(day)"
        }
    }
}

/// Progress is saved by calendar date ("2026-12-01") for streaks.
enum DayKey {
    static func string(from date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}
