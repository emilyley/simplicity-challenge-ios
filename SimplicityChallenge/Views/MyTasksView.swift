import SwiftUI

/// My Tasks (screen 10): stats, saved tasks, and every task so far, all open.
/// Nothing ahead shows until today's is done.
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

                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow("Every task, open anytime")
                    ForEach(progress.openEverydayIndices, id: \.self) { i in
                        let ref = TaskRef.everyday(i)
                        TaskRow(ref: ref, detail: detail(for: ref, index: i)) { router.sheet = .task(ref) }
                    }
                }
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 18)
            .padding(.bottom, 32)
        }
        .background(Color.white)
    }

    private func detail(for ref: TaskRef, index: Int) -> String {
        if let date = progress.doneDate(ref) {
            return Calendar.current.isDate(date, inSameDayAs: progress.today)
                ? "Today"
                : date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        }
        if progress.isSaved(ref) { return "Saved" }
        return index == progress.currentIndex ? "Today" : "Open"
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

/// "04 · Edit your holiday decor · Today · 15 min", with the number in the task's color.
struct TaskRow: View {
    let ref: TaskRef
    let detail: String
    var action: () -> Void
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        let task = library.task(ref)
        Button(action: action) {
            HStack(spacing: 14) {
                Text(number)
                    .font(Typeface.display(22))
                    .foregroundStyle(library.color(ref))
                    .frame(width: 34, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title)
                        .font(Typeface.body(16, medium: true))
                        .foregroundStyle(Palette.navy)
                        .multilineTextAlignment(.leading)
                    Text("\(detail) · \(task.minutes) min")
                        .font(Typeface.body(13))
                        .foregroundStyle(Palette.gray)
                }
                Spacer(minLength: 8)
                if progress.isDone(ref) {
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

    private var number: String {
        switch ref {
        case .everyday(let i): String(format: "%02d", i + 1)
        case .challenge(_, let day): String(format: "%02d", day)
        }
    }
}
