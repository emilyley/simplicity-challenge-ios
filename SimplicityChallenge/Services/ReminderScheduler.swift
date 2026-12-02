import Foundation
import UserNotifications

/// Schedules the daily nudge. Each reminder names the task waiting that day,
/// so we schedule the next 30 days and refresh whenever the app opens or progress changes.
enum ReminderScheduler {

    static func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func reschedule(progress: ProgressStore, library: ContentLibrary) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        let data = progress.data
        guard data.remindersOn else { return }
        // Paused "until I'm ready": no reminders at all.
        if data.isPaused && data.pausedUntil == nil { return }

        let cal = Calendar.current
        let now = Date()
        var firstDay = cal.startOfDay(for: now)
        if data.isPaused, let until = data.pausedUntil {
            firstDay = max(firstDay, cal.startOfDay(for: until))
        }
        // Skip today if a task is already done today.
        let doneToday = data.done.values.contains { cal.isDate($0, inSameDayAs: now) }

        // A new everyday task each day: today's is the current one, then one more per day.
        var index = progress.currentIndex
        for offset in 0..<30 {
            guard let day = cal.date(byAdding: .day, value: offset, to: firstDay) else { continue }
            var comps = cal.dateComponents([.year, .month, .day], from: day)
            comps.hour = data.reminderHour
            comps.minute = data.reminderMinute
            guard let fireDate = cal.date(from: comps), fireDate > now else { continue }
            if offset == 0 && doneToday { continue }

            let task = library.task(.everyday(index))
            index += 1

            let content = UNMutableNotificationContent()
            content.title = "Today: \(task.title)"
            content.body = "\(task.minutes) minutes, nothing to buy. Let's knock it out."
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            center.add(UNNotificationRequest(identifier: "daily-\(DayKey.string(from: day))", content: content, trigger: trigger))
        }
    }
}
