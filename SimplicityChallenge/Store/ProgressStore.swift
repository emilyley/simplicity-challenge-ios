import Foundation
import Observation

struct PauseRange: Codable, Hashable {
    var start: Date
    var end: Date?
}

/// Everything we remember about one person. Saved on the device and mirrored to iCloud.
struct ProgressData: Codable {
    var done: [String: Date] = [:]            // TaskRef.key -> when it was checked off
    var saved: [String: Date] = [:]           // "Save for later"
    /// "Skip this one" (Emily, Dec 18): the task goes away and the day still counts for the streak.
    var skipped: [String: Date] = [:]
    var aheadDays: [String] = []              // dates whose task they did early ("Do it now"), "2026-12-07"
    var firstDay: Date?                       // first day they opened the app; My Tasks lists from here
    var startedChallenges: [String: Date] = [:]
    var celebratedChallenges: [String] = []
    var isPaused = false
    var pausedUntil: Date?
    var pauseRanges: [PauseRange] = []
    var streaksOn = AppConfig.streaksOnByDefault
    var remindersOn = false
    /// Said yes to "Simplified news" (launch and new-challenge pushes). Off unless they switch it on.
    var newsOn = false
    var reminderHour = AppConfig.defaultReminderHour
    var reminderMinute = AppConfig.defaultReminderMinute
    var lastOpened: Date?
    var hasOnboarded = false
    /// Tapped "Not now" on the free week. Today then shows the calm locked card.
    var declinedFreeWeek = false
    var modified = Date.distantPast
    /// Test builds only: pretend today is N days away.
    var previewDayOffset = 0
    /// Stickers earned (Sticker.id). Once earned, kept for good.
    var stickers: [String] = []
    /// Optional, from setup: "Hi, Emily" on Me.
    var firstName: String?
    /// The year challenge packs were last reset (they reset on January 1).
    var packYear = 0
    /// The email ask (screen 3b·2) has been shown once, after the free week (Dec 12).
    var askedEmail = false
    /// The free week started (from the paywall), for the "ends in 2 days" heads-up.
    var trialStarted: Date?
    /// "Remind me 2 days before my free week ends" (on by default, Dec 12).
    var trialReminderOn = true
    /// The last month whose recap card was shown, "2027-01" (screen 24).
    var recapShown: String?

    init() {}

    // Missing keys fall back to defaults, so adding a field never wipes anyone's progress.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = ProgressData()
        done = try c.decodeIfPresent([String: Date].self, forKey: .done) ?? d.done
        saved = try c.decodeIfPresent([String: Date].self, forKey: .saved) ?? d.saved
        skipped = try c.decodeIfPresent([String: Date].self, forKey: .skipped) ?? d.skipped
        aheadDays = try c.decodeIfPresent([String].self, forKey: .aheadDays) ?? d.aheadDays
        firstDay = try c.decodeIfPresent(Date.self, forKey: .firstDay)
        startedChallenges = try c.decodeIfPresent([String: Date].self, forKey: .startedChallenges) ?? d.startedChallenges
        celebratedChallenges = try c.decodeIfPresent([String].self, forKey: .celebratedChallenges) ?? d.celebratedChallenges
        isPaused = try c.decodeIfPresent(Bool.self, forKey: .isPaused) ?? d.isPaused
        pausedUntil = try c.decodeIfPresent(Date.self, forKey: .pausedUntil)
        pauseRanges = try c.decodeIfPresent([PauseRange].self, forKey: .pauseRanges) ?? d.pauseRanges
        streaksOn = try c.decodeIfPresent(Bool.self, forKey: .streaksOn) ?? d.streaksOn
        remindersOn = try c.decodeIfPresent(Bool.self, forKey: .remindersOn) ?? d.remindersOn
        newsOn = try c.decodeIfPresent(Bool.self, forKey: .newsOn) ?? d.newsOn
        reminderHour = try c.decodeIfPresent(Int.self, forKey: .reminderHour) ?? d.reminderHour
        reminderMinute = try c.decodeIfPresent(Int.self, forKey: .reminderMinute) ?? d.reminderMinute
        lastOpened = try c.decodeIfPresent(Date.self, forKey: .lastOpened)
        hasOnboarded = try c.decodeIfPresent(Bool.self, forKey: .hasOnboarded) ?? d.hasOnboarded
        declinedFreeWeek = try c.decodeIfPresent(Bool.self, forKey: .declinedFreeWeek) ?? d.declinedFreeWeek
        modified = try c.decodeIfPresent(Date.self, forKey: .modified) ?? d.modified
        previewDayOffset = try c.decodeIfPresent(Int.self, forKey: .previewDayOffset) ?? d.previewDayOffset
        stickers = try c.decodeIfPresent([String].self, forKey: .stickers) ?? d.stickers
        firstName = try c.decodeIfPresent(String.self, forKey: .firstName)
        packYear = try c.decodeIfPresent(Int.self, forKey: .packYear) ?? d.packYear
        askedEmail = try c.decodeIfPresent(Bool.self, forKey: .askedEmail) ?? d.askedEmail
        trialStarted = try c.decodeIfPresent(Date.self, forKey: .trialStarted)
        trialReminderOn = try c.decodeIfPresent(Bool.self, forKey: .trialReminderOn) ?? d.trialReminderOn
        recapShown = try c.decodeIfPresent(String.self, forKey: .recapShown)
    }
}

@Observable
final class ProgressStore {
    private(set) var data: ProgressData

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let cloud = NSUbiquitousKeyValueStore.default
    @ObservationIgnored private let storageKey = "progress.v2"
    @ObservationIgnored private let cal = Calendar.current
    @ObservationIgnored private var cloudObserver: NSObjectProtocol?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let local = Self.decode(defaults.data(forKey: storageKey))
        let remote = Self.decode(NSUbiquitousKeyValueStore.default.data(forKey: storageKey))
        data = [local, remote].compactMap { $0 }.max { $0.modified < $1.modified } ?? ProgressData()

        // iCloud sync: progress follows people to a new phone. Needs the iCloud
        // "Key-value storage" capability in Xcode; without it this quietly does nothing.
        cloudObserver = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: NSUbiquitousKeyValueStore.default, queue: .main
        ) { [weak self] _ in
            self?.pullFromCloud()
        }
        cloud.synchronize()
    }

    /// The saved news choice, readable at launch before the store exists.
    static func savedNewsChoice(defaults: UserDefaults = .standard) -> Bool {
        decode(defaults.data(forKey: "progress.v2"))?.newsOn ?? false
    }

    private static func decode(_ raw: Data?) -> ProgressData? {
        guard let raw else { return nil }
        return try? JSONDecoder().decode(ProgressData.self, from: raw)
    }

    private func pullFromCloud() {
        guard let remote = Self.decode(cloud.data(forKey: storageKey)), remote.modified > data.modified else { return }
        data = remote
        defaults.set(cloud.data(forKey: storageKey), forKey: storageKey)
    }

    func update(_ change: (inout ProgressData) -> Void) {
        change(&data)
        data.modified = Date()
        if let raw = try? JSONEncoder().encode(data) {
            defaults.set(raw, forKey: storageKey)
            cloud.set(raw, forKey: storageKey)
        }
    }

    // MARK: Dates

    /// "Now" for the app (real time, unless a preview offset is set in a test build).
    var now: Date {
        cal.date(byAdding: .day, value: data.previewDayOffset, to: Date()) ?? Date()
    }

    var today: Date { cal.startOfDay(for: now) }

    private func isToday(_ date: Date) -> Bool {
        cal.isDate(date, inSameDayAs: today)
    }

    // MARK: Done and saved

    func isDone(_ ref: TaskRef) -> Bool { data.done[ref.key] != nil }
    func isSkipped(_ ref: TaskRef) -> Bool { data.skipped[ref.key] != nil && !isDone(ref) }

    /// "Skip this one": for a task that doesn't fit their life (no kids, no car). It disappears
    /// from Today and My Tasks, isn't counted as done, and the day still counts for the streak.
    func skip(_ ref: TaskRef) {
        let now = self.now
        update { d in
            d.skipped[ref.key] = now
            d.saved[ref.key] = nil
        }
    }

    func unskip(_ ref: TaskRef) {
        update { d in d.skipped[ref.key] = nil }
    }
    func isSaved(_ ref: TaskRef) -> Bool { data.saved[ref.key] != nil && !isDone(ref) }
    func doneDate(_ ref: TaskRef) -> Date? { data.done[ref.key] }

    // Read `now` before `update`: reading `data` inside the update closure would
    // overlap with the write and crash.
    /// The task most recently checked off or saved in this session, so the done screen and its
    /// story card show the task actually finished (Emily, Dec 9), not just today's date.
    private(set) var recentlyFinished: TaskRef?

    func markDone(_ ref: TaskRef) {
        let now = self.now
        recentlyFinished = ref
        update { d in
            d.done[ref.key] = now
            d.saved[ref.key] = nil
        }
    }

    func undo(_ ref: TaskRef) {
        update { d in d.done[ref.key] = nil }
    }

    func toggleSaved(_ ref: TaskRef) {
        let now = self.now
        if data.saved[ref.key] == nil { recentlyFinished = ref }
        update { d in
            d.saved[ref.key] = d.saved[ref.key] == nil ? now : nil
        }
    }

    /// Saved tasks that aren't done yet, oldest first.
    var savedRefs: [TaskRef] {
        data.saved
            .filter { data.done[$0.key] == nil }
            .sorted { $0.value < $1.value }
            .compactMap { Self.ref(from: $0.key) }
    }

    static func ref(from key: String) -> TaskRef? {
        let parts = key.split(separator: "-")
        if parts.first == "d", parts.count == 4 { return .dated(parts[1...].joined(separator: "-")) }
        if parts.first == "c", parts.count >= 3, let day = Int(parts[parts.count - 1]) {
            return .challenge(parts[1..<(parts.count - 1)].joined(separator: "-"), day)
        }
        return nil
    }

    // MARK: Today (fixed 365-day calendar)

    /// Done or saved: either way, it's handled for its day.
    func isHandled(_ ref: TaskRef) -> Bool {
        data.done[ref.key] != nil || data.saved[ref.key] != nil || data.skipped[ref.key] != nil
    }

    var todayRef: TaskRef { .date(today) }

    /// The free first task before sign-up is always Day 1 of the Original Simplicity Challenge
    /// (Jan 1 of this year, a day already past or today), never today's dated task (Emily, Dec 8).
    /// After sign-up the normal calendar applies.
    var firstTaskRef: TaskRef {
        let year = cal.component(.year, from: today)
        return .date(cal.date(from: DateComponents(year: year, month: 1, day: 1)) ?? today)
    }

    private var tomorrowRef: TaskRef {
        .date(cal.date(byAdding: .day, value: 1, to: today) ?? today)
    }

    private var pulledTomorrowAhead: Bool {
        AppConfig.allowWorkingAhead && data.aheadDays.contains(DayKey.string(from: tomorrowRef.date ?? today))
    }

    /// The task to show on Today, or nil once it's done (or saved).
    var currentRef: TaskRef? {
        if !isHandled(todayRef) { return todayRef }
        if pulledTomorrowAhead && !isHandled(tomorrowRef) { return tomorrowRef }
        return nil
    }

    /// The task just finished (or saved), for the done screen.
    var lastHandledRef: TaskRef {
        // Only the free first task, today's or tomorrow's (pulled ahead), and only if it was
        // finished today: a pack day or an old day from My Tasks never takes over Today.
        if let r = recentlyFinished, r == firstTaskRef || r == todayRef || r == tomorrowRef,
           let when = data.done[r.key] ?? data.saved[r.key], cal.isDate(when, inSameDayAs: now) {
            return r
        }
        return pulledTomorrowAhead && isHandled(tomorrowRef) ? tomorrowRef : todayRef
    }

    /// Tomorrow's task, offered early on the done screen. Only when working ahead is switched on.
    var upNextRef: TaskRef? {
        guard AppConfig.allowWorkingAhead, !pulledTomorrowAhead, !isHandled(tomorrowRef) else { return nil }
        return tomorrowRef
    }

    func doItNow() {
        guard let next = upNextRef?.date else { return }
        let key = DayKey.string(from: next)
        update { $0.aheadDays.append(key) }
    }

    /// Remembers the first day, so My Tasks starts there.
    func noteFirstDay() {
        guard data.firstDay == nil else { return }
        let first = ([today] + data.done.values.map { cal.startOfDay(for: $0) }).min() ?? today
        update { $0.firstDay = first }
    }

    /// Dated tasks for My Tasks: every day since they started (up to a year back), newest first.
    /// Past days stay open. Nothing ahead shows, except a task done early.
    var pastRefs: [TaskRef] {
        let yearAgo = cal.date(byAdding: .day, value: -364, to: today) ?? today
        var day = today
        let first = max(cal.startOfDay(for: data.firstDay ?? today), yearAgo)
        var refs: [TaskRef] = pulledTomorrowAhead && isHandled(tomorrowRef) ? [tomorrowRef] : []
        while day >= first {
            refs.append(.date(day))
            guard let previous = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return refs
    }

    // MARK: Challenges

    /// Challenges follow this calendar year: before Day 1 it's coming up, after Day 10 it has ended.
    private var year: Int { cal.component(.year, from: today) }

    /// The task for one day of a challenge: its calendar date this year, or (when
    /// challenges run anytime) the challenge day itself.
    func ref(_ challenge: Challenge, day: Int) -> TaskRef {
        AppConfig.challengesOnlyOnTheirDates
            ? .date(challenge.date(ofDay: day, year: year, calendar: cal))
            : .challenge(challenge.id, day)
    }

    /// Whether a challenge day can be opened yet.
    func isOpen(_ challenge: Challenge, day: Int) -> Bool {
        !AppConfig.challengesOnlyOnTheirDates || challenge.date(ofDay: day, year: year, calendar: cal) <= today
    }

    /// Pack days count only themselves: packs aren't on the 365 calendar, so doing that
    /// date's everyday task never ticks a pack day.
    func isDone(_ challenge: Challenge, day: Int) -> Bool {
        isDone(ref(challenge, day: day))
    }

    enum ChallengeTiming { case upcoming, running, ended }

    func timing(_ challenge: Challenge) -> ChallengeTiming {
        let first = challenge.firstDate(year: year, calendar: cal)
        let last = challenge.date(ofDay: challenge.days.count, year: year, calendar: cal)
        if today < first { return .upcoming }
        return today > last ? .ended : .running
    }

    /// "Mar 1"
    func startText(_ challenge: Challenge) -> String {
        challenge.firstDate(year: year, calendar: cal).formatted(.dateTime.month(.abbreviated).day())
    }

    /// Used to celebrate each challenge once (once a year when they run on their dates).
    func celebrationKey(_ challenge: Challenge) -> String {
        AppConfig.challengesOnlyOnTheirDates ? "\(challenge.id)-\(year)" : challenge.id
    }

    func doneDays(in challenge: Challenge) -> Int {
        (1...max(1, challenge.days.count)).filter { isDone(challenge, day: $0) }.count
    }

    func isStarted(_ challenge: Challenge) -> Bool {
        if AppConfig.challengesOnlyOnTheirDates { return timing(challenge) != .upcoming }
        return data.startedChallenges[challenge.id] != nil || doneDays(in: challenge) > 0
    }

    func isComplete(_ challenge: Challenge) -> Bool {
        !challenge.days.isEmpty && doneDays(in: challenge) == challenge.days.count
    }

    func start(_ challenge: Challenge) {
        guard data.startedChallenges[challenge.id] == nil else { return }
        let now = self.now
        update { $0.startedChallenges[challenge.id] = now }
    }

    /// The challenge line on Today, only when challenges run anytime: started, not finished,
    /// most recent first. (On their dates, Today's task already is the challenge day.)
    func activeChallenge(in library: ContentLibrary) -> Challenge? {
        guard !AppConfig.challengesOnlyOnTheirDates else { return nil }
        return library.challenges
            .filter { isStarted($0) && !isComplete($0) }
            .max { (data.startedChallenges[$0.id] ?? .distantPast) < (data.startedChallenges[$1.id] ?? .distantPast) }
    }

    /// First day of a challenge that isn't done yet.
    func nextDay(in challenge: Challenge) -> Int {
        (1...max(1, challenge.days.count)).first { !isDone(challenge, day: $0) } ?? 1
    }

    // MARK: Stats

    var doneCount: Int { data.done.count }

    func minutesDone(in library: ContentLibrary) -> Int {
        data.done.keys.compactMap(Self.ref(from:)).reduce(0) { $0 + library.task($1).minutes }
    }

    /// Days in a row with at least one finished task (daily or challenge), counting back
    /// from today, or from yesterday if today isn't done yet. Paused days never break a streak.
    var streak: Int {
        // A day counts if something was checked off that day, or if its own task is done
        // (so doing tomorrow's task early still covers tomorrow).
        // A skipped task counts for its day too ("Skip this one", Emily, Dec 18).
        let counted = Array(data.done.keys) + Array(data.skipped.keys)
        // A task's own day counts only from the member's first day on, so the free first task
        // (always Jan 1) never adds a phantom day to a brand-new streak (Emily, Dec 18).
        let startKey = DayKey.string(from: data.firstDay ?? today)
        let datedDone = counted.compactMap { key -> String? in
            if case .dated(let day)? = Self.ref(from: key), day >= startKey { return day }
            return nil
        }
        let days = Set((Array(data.done.values) + Array(data.skipped.values)).map { DayKey.string(from: $0) } + datedDone)
        var day = today
        if !days.contains(DayKey.string(from: day)) {
            day = cal.date(byAdding: .day, value: -1, to: day) ?? day
        }
        // One missed day a week doesn't break the streak (Emily, Dec 12): a sick-kid day
        // shouldn't wipe the count. A second miss within 7 days does.
        var count = 0
        var lastMiss: Date?
        for _ in 0..<2000 {
            if days.contains(DayKey.string(from: day)) {
                count += 1
            } else if !wasPaused(on: day) {
                if lastMiss.map({ (cal.dateComponents([.day], from: day, to: $0).day ?? 0) >= 7 }) ?? true {
                    lastMiss = day
                } else {
                    break
                }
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
            let e = cal.startOfDay(for: range.end ?? now)
            return start >= s && start <= e
        }
    }

    // MARK: Pause

    /// `days == nil` means "until I'm ready".
    func pause(days: Int?) {
        let start = now
        update { d in
            d.isPaused = true
            d.pausedUntil = days.flatMap { cal.date(byAdding: .day, value: $0, to: cal.startOfDay(for: start)) }
            d.pauseRanges.append(PauseRange(start: start, end: nil))
        }
    }

    func resume() {
        let end = now
        update { d in
            d.isPaused = false
            d.pausedUntil = nil
            if let last = d.pauseRanges.indices.last, d.pauseRanges[last].end == nil {
                d.pauseRanges[last].end = end
            }
        }
    }

    /// Ends a dated pause once its date arrives. Returns true if it just ended.
    func resumeIfPauseEnded() -> Bool {
        guard data.isPaused, let until = data.pausedUntil, now >= until else { return false }
        resume()
        return true
    }

    // MARK: Packs reset on January 1

    /// Clears a pack's days so it can be done again ("Do it again").
    func restart(_ challenge: Challenge) {
        let keys = (1...max(1, challenge.days.count)).map { TaskRef.challenge(challenge.id, $0).key }
        let id = challenge.id
        update { d in
            for k in keys { d.done[k] = nil; d.saved[k] = nil }
            d.startedChallenges[id] = nil
            d.celebratedChallenges.removeAll { $0 == id }
        }
    }

    /// Call when the app opens: in a new year, finished packs start fresh ("Done · resets
    /// January 1"). Their stickers stay earned.
    func resetPacksForNewYear(_ library: ContentLibrary) {
        let year = cal.component(.year, from: today)
        guard data.packYear != year else { return }
        if data.packYear != 0 {
            for c in library.challenges where isComplete(c) { restart(c) }
        }
        update { $0.packYear = year }
    }

    // MARK: Stickers

    /// Longest run of days in a row with something checked off (paused days never break it).
    var bestStreak: Int {
        // A skipped task counts for its day too ("Skip this one", Emily, Dec 18).
        let counted = Array(data.done.keys) + Array(data.skipped.keys)
        // A task's own day counts only from the member's first day on, so the free first task
        // (always Jan 1) never adds a phantom day to a brand-new streak (Emily, Dec 18).
        let startKey = DayKey.string(from: data.firstDay ?? today)
        let datedDone = counted.compactMap { key -> String? in
            if case .dated(let day)? = Self.ref(from: key), day >= startKey { return day }
            return nil
        }
        let days = Set((Array(data.done.values) + Array(data.skipped.values)).map { DayKey.string(from: $0) } + datedDone)
            .compactMap { DayKey.date(from: $0) }
            .sorted()
        guard var day = days.first, let last = days.last else { return 0 }
        let set = Set(days.map { DayKey.string(from: $0) })
        var best = 0, run = 0
        while day <= last {
            if set.contains(DayKey.string(from: day)) { run += 1; best = max(best, run) }
            else if !wasPaused(on: day) { run = 0 }
            guard let next = cal.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return best
    }

    /// A fun-day task counts if it was done on its day or the next (grace day, Emily Dec 9).
    private func doneOnFunDay(month: Int, day: Int) -> Bool {
        data.done.contains { key, when in
            guard case .dated(let k)? = Self.ref(from: key), let date = DayKey.date(from: k) else { return false }
            let c = cal.dateComponents([.month, .day], from: date)
            guard c.month == month, c.day == day else { return false }
            let lag = cal.dateComponents([.day], from: date, to: cal.startOfDay(for: when)).day ?? 99
            return lag >= 0 && lag <= AppConfig.funDayGraceDays
        }
    }

    /// Adds any stickers just earned. Never takes one away.
    func refreshStickers(_ library: ContentLibrary) {
        var earned: [Sticker] = []
        if doneCount >= 1 { earned.append(.firstTask) }
        let best = max(bestStreak, streak)
        if best >= 7 { earned.append(.days7) }
        if best >= 30 { earned.append(.days30) }
        if best >= 100 { earned.append(.days100) }
        if doneCount >= 10 { earned.append(.tasks10) }
        if doneOnFunDay(month: 6, day: 27) { earned.append(.pineappleDay) }
        if doneOnFunDay(month: 7, day: 12) { earned.append(.simplicityDay) }
        for c in library.challenges where isComplete(c) {
            if let s = Sticker.forPack(c.id) { earned.append(s) }
        }
        let new = earned.map(\.rawValue).filter { !data.stickers.contains($0) }
        guard !new.isEmpty else { return }
        update { $0.stickers.append(contentsOf: new) }
        // Tell them (Emily, Dec 17). Round stars already get the round-complete sheet.
        let packStars = Set(library.challenges.compactMap { Sticker.forPack($0.id) })
        justEarned += new.compactMap(Sticker.init(rawValue:)).filter { !packStars.contains($0) }
    }

    func hasSticker(_ s: Sticker) -> Bool { data.stickers.contains(s.rawValue) }

    /// Gold stars earned this session, waiting for their banner (not saved).
    var justEarned: [Sticker] = []

    // MARK: Widget and Lock Screen check-offs

    /// Tasks checked off from the Home Screen widget or the Lock Screen timer land in the App
    /// Group (the widget can't reach the app's own storage). Fold them in here.
    func mergePendingDone() {
        guard let group = UserDefaults(suiteName: PendingDone.appGroup),
              let pending = group.dictionary(forKey: PendingDone.key) as? [String: Double],
              !pending.isEmpty else { return }
        group.removeObject(forKey: PendingDone.key)
        let fresh = pending.filter { data.done[$0.key] == nil }
        guard !fresh.isEmpty else { return }
        if let last = fresh.max(by: { $0.value < $1.value }), let ref = Self.ref(from: last.key) {
            recentlyFinished = ref
        }
        update { d in
            for (key, when) in fresh {
                d.done[key] = Date(timeIntervalSince1970: when)
                d.saved[key] = nil
            }
        }
    }

    // MARK: Monthly recap (screen 24)

    struct MonthRecap {
        let month: Date        // first day of the month
        let tasks: Int
        let bestStreak: Int
        let stickers: Int
    }

    /// Last month, for the recap card: tasks done, best run of days in a row, stickers earned.
    func recap(for month: Date) -> MonthRecap {
        let start = cal.date(from: cal.dateComponents([.year, .month], from: month)) ?? month
        let end = cal.date(byAdding: .month, value: 1, to: start) ?? start
        let doneDays = Set(data.done.values.filter { $0 >= start && $0 < end }.map { cal.startOfDay(for: $0) })
        let tasks = data.done.values.filter { $0 >= start && $0 < end }.count
        var best = 0, run = 0
        var day = start
        while day < end {
            run = doneDays.contains(day) ? run + 1 : 0
            best = max(best, run)
            day = cal.date(byAdding: .day, value: 1, to: day) ?? end
        }
        return MonthRecap(month: start, tasks: tasks, bestStreak: best, stickers: data.stickers.count)
    }

    var lastMonth: Date {
        cal.date(byAdding: .month, value: -1, to: today) ?? today
    }

    private func monthKey(_ date: Date) -> String {
        let c = cal.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", c.year ?? 0, c.month ?? 0)
    }

    /// On the first few days of a month, once, if they did at least one task last month.
    func recapIsDue(_ library: ContentLibrary) -> Bool {
        guard cal.component(.day, from: today) <= 3 else { return false }
        let key = monthKey(lastMonth)
        guard data.recapShown != key else { return false }
        return recap(for: lastMonth).tasks > 0
    }

    func markRecapShown() {
        let key = monthKey(lastMonth)
        update { $0.recapShown = key }
    }

    func resetAll() {
        update { d in d = ProgressData() }
        UserDefaults.standard.removeObject(forKey: NewsSignup.signedUpKey)   // setup shows the email step fresh
    }
}

/// Where the widget and the Lock Screen timer leave check-offs for the app (App Group).
enum PendingDone {
    static let appGroup = "group.com.emilyley.simplicitychallenge"
    static let key = "pendingDone"
}
