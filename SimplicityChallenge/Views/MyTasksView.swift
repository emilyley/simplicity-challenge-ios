import SwiftUI

/// My Tasks (screen 10): stats, saved tasks, and every day's task since they started, all open.
/// Nothing ahead shows, except tomorrow's task once it's done early.
struct MyTasksView: View {
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 4) {
                    Eyebrow("The Simplicity Challenge")
                    Text("My tasks")
                        .font(Typeface.display(Metrics.pageTitle))
                        .foregroundStyle(Palette.navy)
                }

                HStack(spacing: 10) {
                    StatTile(value: progress.doneCount, label: "Done")
                    if progress.data.streaksOn {
                        StatTile(value: progress.streak, label: "Streak")
                    } else {
                        StatTile(value: progress.savedRefs.count, label: "Saved")
                    }
                    StatTile(value: progress.minutesDone(in: library), label: "Minutes")
                }

                if !progress.savedRefs.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Eyebrow("Saved for later")
                        ForEach(progress.savedRefs) { ref in
                            TaskRow(ref: ref, detail: "Saved") { router.sheet = .task(ref) }
                        }
                    }
                }

                LazyVStack(alignment: .leading, spacing: 6) {
                    Eyebrow("Every day so far, open anytime")
                    ForEach(progress.pastRefs) { ref in
                        TaskRow(ref: ref, detail: detail(for: ref)) { router.sheet = .task(ref) }
                    }
                }
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 18)
            .padding(.bottom, 32)
        }
        .background(Color.white)
    }

    /// "Today", "Tomorrow" (done early) or the task's own date, "Fri, Dec 5".
    private func detail(for ref: TaskRef) -> String {
        guard let date = ref.date else { return "Open" }
        let cal = Calendar.current
        let day: String = cal.isDate(date, inSameDayAs: progress.today) ? "Today"
            : date > progress.today ? "Tomorrow"
            : date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        return progress.isSaved(ref) ? "\(day) · Saved" : day
    }
}

struct StatTile: View {
    let value: Int
    let label: String

    var body: some View {
        VStack(spacing: 6) {
            Text("\(value)")
                .font(Typeface.display(30))
                .foregroundStyle(Palette.navy)
                .monospacedDigit()
            Eyebrow(label, color: Palette.inkSoft, size: 10)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Palette.rule, lineWidth: 1))
    }
}

/// "06 · Edit your holiday decor · Today · 15 min", with the number (day of the month,
/// or challenge day) in the task's color.
struct TaskRow: View {
    let ref: TaskRef
    /// Shown instead of the date's day of the month (challenge day).
    var number: Int? = nil
    /// Overrides the done check (a challenge day can be done through its calendar date).
    var done: Bool? = nil
    let detail: String
    var action: () -> Void
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        let task = library.task(ref)
        Button(action: action) {
            HStack(spacing: 14) {
                Text(numberText)
                    .font(Typeface.display(22))
                    .foregroundStyle(library.color(ref))
                    .frame(width: 34, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title.noWidow)
                        .font(Typeface.body(16, medium: true))
                        .foregroundStyle(Palette.navy)
                        .multilineTextAlignment(.leading)
                    Text("\(detail) · \(task.minutes) min")
                        .font(Typeface.body(13))
                        .foregroundStyle(Palette.gray)
                }
                Spacer(minLength: 8)
                if done ?? progress.isDone(ref) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Palette.done)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.carolina)
                }
            }
            .padding(.vertical, 10)
            .overlay(alignment: .bottom) { Rectangle().fill(Palette.rule).frame(height: 1) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var numberText: String {
        if let number { return String(format: "%02d", number) }
        return switch ref {
        case .dated: String(format: "%02d", ref.date.map { Calendar.current.component(.day, from: $0) } ?? 0)
        case .challenge(_, let day): String(format: "%02d", day)
        }
    }
}
