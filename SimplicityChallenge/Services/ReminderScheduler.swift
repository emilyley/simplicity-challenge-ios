import Foundation
import UserNotifications

/// Schedules the daily nudge. Each reminder names that day's task,
/// so we schedule the next 30 days and refresh whenever the app opens.
enum ReminderScheduler {

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func reschedule(progress: ProgressData, calendar: ChallengeCalendar) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        guard progress.remindersOn else { return }
        // Paused "until I'm ready": no reminders at all.
        if progress.isPaused && progress.pausedUntil == nil { return }

        let cal = Calendar.current
        let now = Date()
        var firstDay = cal.startOfDay(for: now)
        if progress.isPaused, let until = progress.pausedUntil {
            firstDay = max(firstDay, cal.startOfDay(for: until))
        }

        for offset in 0..<30 {
            guard let day = cal.date(byAdding: .day, value: offset, to: firstDay) else { continue }
            var comps = cal.dateComponents([.year, .month, .day], from: day)
            comps.hour = progress.reminderHour
            comps.minute = progress.reminderMinute
            guard let fireDate = cal.date(from: comps), fireDate > now else { continue }

            let entry = calendar.entry(for: day)
            if progress.done[entry.id] != nil { continue }

            let content = UNMutableNotificationContent()
            content.title = "Today: \(entry.task.title)"
            content.body = "\(entry.task.minutes) minutes, nothing to buy. Let's knock it out."
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: "daily-\(entry.id)", content: content, trigger: trigger))
        }
    }
}
