import SwiftUI

/// Any task, opened from My Tasks (screen 11) or a challenge (screen 13b). Same card, buttons
/// and product strip as Today, with a back button and the task's own label.
struct TaskDetailSheet: View {
    let ref: TaskRef
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        TaskScreen(ref: ref, color: library.color(ref), topPadding: 12, onDone: { dismiss() }) {
            VStack(alignment: .leading, spacing: 14) {
                BackCircleButton { dismiss() }
                HStack {
                    Eyebrow(label, color: library.labelColor(ref))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 8)
                    if progress.isDone(ref) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(library.color(ref))
                            .accessibilityLabel("Done")
                    }
                }
            }
        }
        .padding(.top, 8)
        .background(Color.white)
        .presentationDragIndicator(.visible)
    }

    /// "Day 1 of 365 · Monday, Dec 14" for a calendar day; "Holiday Prep · Day 4" for a challenge day.
    private var label: String {
        switch ref {
        case .dated(_):
            let date = ref.date ?? progress.today
            let cal = Calendar.current
            let n = cal.ordinality(of: .day, in: .year, for: date) ?? 1
            let total = cal.range(of: .day, in: .year, for: date)?.count ?? 365
            return "Day \(n) of \(total) · " + date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
        case .challenge:
            return library.label(ref)
        }
    }
}
