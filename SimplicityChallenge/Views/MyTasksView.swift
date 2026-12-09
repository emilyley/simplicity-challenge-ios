import SwiftUI

/// My Tasks (screen 10): two lists matching the two buttons. Saved for later = anything not
/// done yet (saved, or a day that was skipped). Done = everything checked off. Oldest first,
/// titles only, back to their first day; nothing ahead.
struct MyTasksView: View {
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router

    var body: some View {
        let open = openRefs
        let done = doneRefs
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Eyebrow("The Simplicity Challenge")
                        Spacer(minLength: 8)
                        if progress.data.streaksOn { StreakPill(days: progress.streak) }
                    }
                    Text("My tasks")
                        .font(Typeface.display(Metrics.pageTitle))
                        .foregroundStyle(Palette.navy)
                }

                HStack(spacing: 10) {
                    StatTile(value: done.count, label: "Done")
                    StatTile(value: open.count, label: "Saved for later")
                }

                if !open.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Eyebrow("Saved for later")
                        ForEach(open) { ref in
                            TitleRow(ref: ref, done: false) { router.sheet = .task(ref) }
                        }
                    }
                }
                if !done.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Eyebrow("Done")
                        ForEach(done) { ref in
                            TitleRow(ref: ref, done: true) { router.sheet = .task(ref) }
                        }
                    }
                }
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 18)
            .padding(.bottom, 32)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Color.white)
    }

    /// Not done: saved tasks plus past days that were skipped, oldest first. Today's task
    /// lives on Today, so it only shows here once saved.
    private var openRefs: [TaskRef] {
        let skipped = progress.pastRefs.filter { ref in
            guard let date = ref.date else { return false }
            return date < progress.today && !progress.isDone(ref)
        }
        var seen = Set<String>()
        let all = (progress.savedRefs + skipped).filter { seen.insert($0.key).inserted }
        return all.sorted { a, b in
            switch (a.date, b.date) {
            case let (x?, y?): return x < y
            case (_?, nil): return true
            case (nil, _?): return false
            default: return a.key < b.key
            }
        }
    }

    /// Everything checked off, oldest first (by when it was done).
    private var doneRefs: [TaskRef] {
        progress.data.done
            .sorted { $0.value < $1.value }
            .compactMap { ProgressStore.ref(from: $0.key) }
    }
}

/// Done and Saved for later tiles: a light Carolina wash, square corners, Brandon label.
struct StatTile: View {
    let value: Int
    let label: String

    var body: some View {
        VStack(spacing: 8) {
            Text("\(value)")
                .font(Typeface.display(30))
                .foregroundStyle(Palette.navy)
                .monospacedDigit()
            Eyebrow(label, color: Palette.navy, size: 10)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Palette.carolinaWash)
    }
}

/// A My Tasks row: the title only (the date shows when it's opened), then a chevron or a
/// navy check.
struct TitleRow: View {
    let ref: TaskRef
    let done: Bool
    var action: () -> Void
    @Environment(ContentLibrary.self) private var library

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(library.task(ref).title)
                    .font(Typeface.body(15))
                    .foregroundStyle(Palette.navy)
                    .lineLimit(1)
                Spacer(minLength: 8)
                if done {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Palette.brand)
                        .accessibilityLabel("Done")
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.gray)
                }
            }
            .padding(.vertical, 11)
            .overlay(alignment: .bottom) { Rectangle().fill(Palette.rule).frame(height: 1) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A challenge day row (screen 13): "01" in the pack's color, the title, "Day 1 · 15 min",
/// then a check in the pack's color once done, or a chevron.
struct TaskRow: View {
    let ref: TaskRef
    var number: Int? = nil
    var done: Bool? = nil
    let detail: String
    var action: () -> Void
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        let task = library.task(ref)
        let color = library.color(ref)
        Button(action: action) {
            HStack(spacing: 14) {
                Text(numberText)
                    .font(Typeface.display(22))
                    .foregroundStyle(color)
                    .monospacedDigit()
                    .frame(width: 30, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title)
                        .font(Typeface.body(15))
                        .foregroundStyle(Palette.navy)
                        .lineLimit(1)
                    Text("\(detail) · \(task.minutes) min")
                        .font(Typeface.body(12))
                        .foregroundStyle(Palette.gray)
                }
                Spacer(minLength: 8)
                if done ?? progress.isDone(ref) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(color)
                        .accessibilityLabel("Done")
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.gray)
                }
            }
            .padding(.vertical, 6.5)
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
