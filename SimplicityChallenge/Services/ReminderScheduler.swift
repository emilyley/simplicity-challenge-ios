import Foundation
import UserNotifications

/// Schedules the daily nudge. Each reminder names the task waiting that day,
/// so we schedule the next 30 days and refresh whenever the app opens or progress changes.
enum ReminderScheduler {

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    /// The challenge whose Day 1 falls on this date on the calendar, if any.
    static func challengeStarting(on day: Date, library: ContentLibrary) -> Challenge? {
        guard let label = library.entry(for: day)?.label,
              let challenge = library.challenge(forLabel: label),
              label.hasSuffix("Day 1") else { return nil }
        return challenge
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
            content.title = "\(challenge.name) starts today!"
            content.body = "Day 1: \(task.title). 15 minutes, nothing to buy."
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: "challenge-\(DayKey.string(from: day))", content: content, trigger: trigger))
            count += 1
        }
    }

    static func reschedule(progress: ProgressStore, library: ContentLibrary) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        let data = progress.data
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
                // Challenge start day (e.g. Spring Cleaning, Day 1): announce it.
                content.title = "\(challenge.name) starts today!"
                content.body = "Day 1: \(task.title). 15 minutes, nothing to buy."
            } else {
                content.title = "Today: \(task.title)"
                content.body = "\(task.minutes) minutes, nothing to buy. Let's knock it out."
            }
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: "daily-\(DayKey.string(from: day))", content: content, trigger: trigger))
        }
    }
}
