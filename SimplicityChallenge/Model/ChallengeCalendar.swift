import Foundation
import Observation

/// One calendar day and the task that belongs to it.
struct DayEntry: Identifiable, Hashable {
    let date: Date          // start of day
    let season: Season
    let dayNumber: Int      // 1-based within the season
    let seasonStart: Date
    let seasonLength: Int
    let task: ChallengeTask

    var id: String { DayKey.string(from: date) }
    var seasonID: String { "\(season.rawValue)-\(Calendar.current.component(.year, from: seasonStart))" }
}

/// Progress is saved by calendar date ("2026-12-01"), so it works with
/// either calendar style and survives task edits.
enum DayKey {
    static func string(from date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func date(from key: String, calendar: Calendar = .current) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}

/// Maps any date to its task. Tasks are listed per season in tasks.json,
/// in date order starting Dec 1, Mar 1, Jun 1 and Sep 1.
struct ChallengeCalendar {
    let tasks: [Season: [ChallengeTask]]
    var cal = Calendar.current

    func season(for date: Date) -> Season {
        switch cal.component(.month, from: date) {
        case 12, 1, 2: .winter
        case 3, 4, 5: .spring
        case 6, 7, 8: .summer
        default: .fall
        }
    }

    func seasonStart(for date: Date) -> Date {
        let s = season(for: date)
        var year = cal.component(.year, from: date)
        if s == .winter && cal.component(.month, from: date) <= 2 { year -= 1 }
        return cal.date(from: DateComponents(year: year, month: s.startMonth, day: 1)) ?? date
    }

    func entry(for date: Date) -> DayEntry {
        let day = cal.startOfDay(for: date)
        let s = season(for: day)
        let start = seasonStart(for: day)
        let end = cal.date(byAdding: .month, value: 3, to: start) ?? start
        let length = cal.dateComponents([.day], from: start, to: end).day ?? 90
        let n = (cal.dateComponents([.day], from: start, to: day).day ?? 0) + 1
        let list = tasks[s] ?? []
        let task = list.isEmpty ? ChallengeTask.placeholder : list[(n - 1) % list.count]
        return DayEntry(date: day, season: s, dayNumber: n, seasonStart: start, seasonLength: length, task: task)
    }

    func entry(for date: Date, offsetDays: Int) -> DayEntry {
        entry(for: cal.date(byAdding: .day, value: offsetDays, to: date) ?? date)
    }

    /// Every day of the season that contains `date`, in order.
    func seasonEntries(containing date: Date) -> [DayEntry] {
        let first = entry(for: seasonStart(for: date))
        return (0..<first.seasonLength).map { entry(for: first.date, offsetDays: $0) }
    }

    /// Tasks for a whole season, for the Seasons browser.
    func allTasks(for season: Season) -> [ChallengeTask] {
        tasks[season] ?? []
    }

    // MARK: Year-round + drops option

    func drop(on date: Date) -> (drop: ChallengeDrop, day: Int)? {
        let day = cal.startOfDay(for: date)
        let year = cal.component(.year, from: day)
        for drop in ChallengeDrop.all {
            guard let start = cal.date(from: DateComponents(year: year, month: drop.month, day: drop.day)) else { continue }
            let n = (cal.dateComponents([.day], from: start, to: day).day ?? -1) + 1
            if n >= 1 && n <= drop.length { return (drop, n) }
        }
        return nil
    }

    func dayOfYear(_ date: Date) -> Int {
        cal.ordinality(of: .day, in: .year, for: date) ?? 1
    }

    /// The small label above today's task, e.g. "Winter · Day 4".
    func headline(for entry: DayEntry, style: CalendarStyle = AppConfig.calendarStyle) -> String {
        switch style {
        case .seasons:
            return "\(entry.season.name) · Day \(entry.dayNumber)"
        case .yearRoundWithDrops:
            if let d = drop(on: entry.date) {
                return "\(d.drop.shortName) · Day \(d.day) of \(d.drop.length)"
            }
            return "Day \(dayOfYear(entry.date))"
        }
    }
}

/// Loads tasks.json from the app bundle.
@Observable
final class TaskLibrary {
    let calendar: ChallengeCalendar

    init(calendar: ChallengeCalendar) {
        self.calendar = calendar
    }

    static func load(bundle: Bundle = .main) -> TaskLibrary {
        guard
            let url = bundle.url(forResource: AppConfig.tasksFileName, withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let raw = try? JSONDecoder().decode([String: [ChallengeTask]].self, from: data)
        else {
            assertionFailure("tasks.json is missing or malformed")
            return TaskLibrary(calendar: ChallengeCalendar(tasks: [:]))
        }
        var map: [Season: [ChallengeTask]] = [:]
        for (key, list) in raw {
            if let season = Season(rawValue: key) { map[season] = list }
        }
        return TaskLibrary(calendar: ChallengeCalendar(tasks: map))
    }
}
