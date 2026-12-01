import Foundation
import Observation

struct PauseRange: Codable, Hashable {
    var start: Date
    var end: Date?
}

/// Everything we remember about one person's challenge. Saved on the device.
struct ProgressData: Codable {
    var done: [String: Date] = [:]          // day key -> when it was checked off
    var saved: [String: Date] = [:]         // "Save for later"
    var isPaused = false
    var pausedUntil: Date?
    var pauseRanges: [PauseRange] = []
    var streaksOn = AppConfig.streaksOnByDefault
    var remindersOn = true
    var reminderHour = AppConfig.defaultReminderHour
    var reminderMinute = AppConfig.defaultReminderMinute
    var lastOpened: Date?
    var finalesShown: [String] = []
    var hasOnboarded = false
    /// Test builds only: pretend today is N days away, to preview other seasons.
    var previewDayOffset = 0
}

@Observable
final class ProgressStore {
    private(set) var data: ProgressData

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let storageKey = "progress.v1"
    @ObservationIgnored private let cal = Calendar.current

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let raw = defaults.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode(ProgressData.self, from: raw) {
            data = decoded
        } else {
            data = ProgressData()
        }
    }

    func update(_ change: (inout ProgressData) -> Void) {
        change(&data)
        if let raw = try? JSONEncoder().encode(data) {
            defaults.set(raw, forKey: storageKey)
        }
    }

    /// "Today" for the app (real date, unless a preview offset is set in a test build).
    var today: Date {
        let real = cal.startOfDay(for: Date())
        return cal.date(byAdding: .day, value: data.previewDayOffset, to: real) ?? real
    }

    // MARK: Done / saved

    func isDone(_ entry: DayEntry) -> Bool { data.done[entry.id] != nil }
    func isSaved(_ entry: DayEntry) -> Bool { data.saved[entry.id] != nil && !isDone(entry) }

    func toggleDone(_ entry: DayEntry) {
        update { d in
            if d.done[entry.id] != nil {
                d.done[entry.id] = nil
            } else {
                d.done[entry.id] = Date()
                d.saved[entry.id] = nil
            }
        }
    }

    func toggleSaved(_ entry: DayEntry) {
        update { d in
            d.saved[entry.id] = d.saved[entry.id] == nil ? Date() : nil
        }
    }

    var savedKeys: [String] {
        data.saved.keys.filter { data.done[$0] == nil }.sorted()
    }

    // MARK: Streaks

    /// Days in a row with a finished task, counting back from today
    /// (or yesterday, if today isn't done yet). Paused days never break a streak.
    func streak(asOf today: Date) -> Int {
        var day = cal.startOfDay(for: today)
        if data.done[DayKey.string(from: day)] == nil {
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        var count = 0
        for _ in 0..<1000 {
            if data.done[DayKey.string(from: day)] != nil {
                count += 1
            } else if !wasPaused(on: day) {
                break
            }
            guard let previous = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    func wasPaused(on day: Date) -> Bool {
        let start = cal.startOfDay(for: day)
        return data.pauseRanges.contains { range in
            let s = cal.startOfDay(for: range.start)
            let e = cal.startOfDay(for: range.end ?? Date())
            return start >= s && start <= e
        }
    }

    // MARK: Pause

    /// `days == nil` means "until I'm ready".
    func pause(days: Int?) {
        let now = Date()
        update { d in
            d.isPaused = true
            d.pausedUntil = days.flatMap { cal.date(byAdding: .day, value: $0, to: cal.startOfDay(for: now)) }
            d.pauseRanges.append(PauseRange(start: now, end: nil))
        }
    }

    func resume() {
        update { d in
            d.isPaused = false
            d.pausedUntil = nil
            if let last = d.pauseRanges.indices.last, d.pauseRanges[last].end == nil {
                d.pauseRanges[last].end = Date()
            }
        }
    }

    /// Ends a dated pause once its date arrives. Returns true if it just ended.
    func resumeIfPauseEnded() -> Bool {
        guard data.isPaused, let until = data.pausedUntil, Date() >= until else { return false }
        resume()
        return true
    }

    // MARK: Season stats

    func doneEntries(in entries: [DayEntry]) -> [DayEntry] {
        entries.filter { isDone($0) }
    }

    func resetAll() {
        let keepOnboarded = data.hasOnboarded
        update { d in
            d = ProgressData()
            d.hasOnboarded = keepOnboarded
        }
    }
}
