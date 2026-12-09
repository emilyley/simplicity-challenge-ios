import SwiftUI
import UIKit
import WidgetKit

/// Hands the widgets what they show: the next two weeks of task titles and day colors, plus
/// which days are done. Shared through the App Group (the widget can't read the app's data).
enum WidgetBridge {
    static let appGroup = "group.com.emilyley.simplicitychallenge"
    static let key = "widgetSnapshot"

    struct Day: Codable {
        let date: String      // "2027-01-04"
        let title: String
        let color: String     // hex, "14466C"
        let done: Bool
    }

    /// Call when Today changes (task done or undone, new day, app opened).
    static func update(library: ContentLibrary, progress: ProgressStore) {
        guard let defaults = UserDefaults(suiteName: appGroup) else { return }
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let days: [Day] = (0..<14).compactMap { offset in
            guard let date = cal.date(byAdding: .day, value: offset, to: today) else { return nil }
            let ref = TaskRef.date(date)
            return Day(date: DayKey.string(from: date),
                       title: library.task(ref).title,
                       color: hex(library.color(ref)),
                       done: progress.isDone(ref))
        }
        guard let data = try? JSONEncoder().encode(days),
              data != defaults.data(forKey: key) else { return }
        defaults.set(data, forKey: key)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private static func hex(_ color: Color) -> String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }
}
