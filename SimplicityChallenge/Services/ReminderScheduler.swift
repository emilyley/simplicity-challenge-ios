import Foundation
import UserNotifications

/// Schedules the daily nudge. Each reminder names the task waiting that day,
/// so we schedule the next 30 days and refresh whenever the app opens or progress changes.
enum ReminderScheduler {

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// iOS lists the app under Settings > Notifications only after it has asked once.
    /// If reminders (or news) are on and iOS was never asked, ask now. Runs every time the app opens.
    @MainActor
    static func askIfNeverAsked(progress: ProgressStore) async {
        let d = progress.data
        guard d.hasOnboarded, d.remindersOn || d.newsOn else { return }
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            _ = await requestPermission()
        }
    }

    /// True when iOS has notifications turned off for the app.
    static func isDenied() async -> Bool {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    /// The pack whose "join everyone" opening day this is (Spring Cleaning Mar 1, Summer Prep
    /// Jun 1, Back to School Aug 1, Holiday Prep Dec 1). Packs start anytime; this is just the
    /// day we invite everyone in. Comes from the pack's own start date, not the calendar.
    static func challengeStarting(on day: Date, library: ContentLibrary) -> Challenge? {
        let c = Calendar.current.dateComponents([.month, .day], from: day)
        return library.challenges.first { !$0.anytime && $0.startMonth == c.month && $0.startDay == c.day }
    }

    static func openingTitle(_ challenge: Challenge) -> String { "\(challenge.name) opens today!" }
    static func openingBody(task: TaskItem, challenge: Challenge) -> String {
        // Titles end with their own punctuation now (Emily, Dec 9), so no period added here.
        "Today: \(task.title.endingPunctuated) Start \(challenge.name) anytime in Bonus."
    }

    private static func scheduleChallengeStarts(progress: ProgressStore, library: ContentLibrary) {
        let center = UNUserNotificationCenter.current()
        let data = progress.data
        let cal = Calendar.current
        let now = Date()
        let today = cal.startOfDay(for: now)
        var count = 0
        for offset in 0..<366 where count < 4 {
            guard let day = cal.date(byAdding: .day, value: offset, to: today),
                  let challenge = challengeStarting(on: day, library: library) else { continue }
            if data.isPaused, let until = data.pausedUntil, day < cal.startOfDay(for: until) { continue }
            var comps = cal.dateComponents([.year, .month, .day], from: day)
            comps.hour = data.reminderHour
            comps.minute = data.reminderMinute
            guard let fireDate = cal.date(from: comps), fireDate > now else { continue }
            let task = library.task(.date(day))
            let content = UNMutableNotificationContent()
            content.title = openingTitle(challenge)
            content.body = openingBody(task: task, challenge: challenge)
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: "challenge-\(DayKey.string(from: day))", content: content, trigger: trigger))
            count += 1
        }
    }

    /// The heads-up 2 days before the free week ends (screen 25), if they left the switch on.
    /// Plain and honest: what's been done, what it costs, how to cancel.
    private static func scheduleTrialHeadsUp(progress: ProgressStore) {
        let data = progress.data
        guard data.trialReminderOn, let started = data.trialStarted else { return }
        let cal = Calendar.current
        let days = AppConfig.freeTrialDays
        guard let headsUpDay = cal.date(byAdding: .day, value: days - 2, to: cal.startOfDay(for: started)),
              let endDay = cal.date(byAdding: .day, value: days, to: cal.startOfDay(for: started)) else { return }
        var comps = cal.dateComponents([.year, .month, .day], from: headsUpDay)
        comps.hour = data.reminderHour
        comps.minute = data.reminderMinute
        guard let fire = cal.date(from: comps), fire > Date() else { return }
        let n = data.done.count
        let content = UNMutableNotificationContent()
        content.title = "Your free week ends \(endDay.formatted(.dateTime.weekday(.wide)))"
        content.body = "You've done \(n) \(n == 1 ? "task" : "tasks") so far. Keep going for \(AppConfig.fallbackAnnualPrice) a year, or cancel anytime in Settings."
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(
            identifier: "trial-heads-up", content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
    }

    static func reschedule(progress: ProgressStore, library: ContentLibrary) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        let data = progress.data
        scheduleTrialHeadsUp(progress: progress)
        // Paused "until I'm ready": no reminders at all.
        if data.isPaused && data.pausedUntil == nil { return }
        guard data.remindersOn else {
            // No daily reminder, but they said yes to Simplified news: still tell them
            // when a challenge starts (the next few start days in the coming year).
            if data.newsOn { scheduleChallengeStarts(progress: progress, library: library) }
            return
        }

        let cal = Calendar.current
        let now = Date()
        var firstDay = cal.startOfDay(for: now)
        if data.isPaused, let until = data.pausedUntil {
            firstDay = max(firstDay, cal.startOfDay(for: until))
        }
        // Each reminder names that date's task, and skips days whose task is already
        // done or saved (including a task done early).
        for offset in 0..<30 {
            guard let day = cal.date(byAdding: .day, value: offset, to: firstDay) else { continue }
            var comps = cal.dateComponents([.year, .month, .day], from: day)
            comps.hour = data.reminderHour
            comps.minute = data.reminderMinute
            guard let fireDate = cal.date(from: comps), fireDate > now else { continue }
            let ref = TaskRef.date(day)
            if progress.isHandled(ref) { continue }

            let task = library.task(ref)

            let content = UNMutableNotificationContent()
            if let challenge = challengeStarting(on: day, library: library) {
                // A pack's opening day (e.g. Spring Cleaning, Mar 1): invite them in.
                content.title = openingTitle(challenge)
                content.body = openingBody(task: task, challenge: challenge)
            } else {
                // No title, so "Today: ..." isn't bold; iOS shows the app name on top (Dec 9).
                content.body = "Today: \(task.title)\n\(task.minutes) minutes, nothing to buy. Let's knock it out."
            }
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: "daily-\(DayKey.string(from: day))", content: content, trigger: trigger))
        }
    }
}

