import SwiftUI

/// Any task, opened from My Tasks (screen 11) or a challenge (screen 13b). Same card, buttons
/// and product strip as Today, with a back button and the task's own label.
struct TaskDetailSheet: View {
    let ref: TaskRef
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(\.dismiss) private var dismiss

    private var isRoundDay: Bool { if case .challenge = ref { return true }; return false }

    var body: some View {
        // The scallop header here too, so the whole app matches (Emily, Dec 17).
        VStack(spacing: 0) {
        ScallopHeader(date: progress.today)
        TaskScreen(ref: ref, color: library.color(ref), topPadding: 22, onDone: { dismiss() }) {
            VStack(alignment: .leading, spacing: 14) {
                BackCircleButton { dismiss() }
                HStack {
                    // A round day: daintier, quiet gray, so the card leads (Emily, Dec 15).
                    Eyebrow(label, color: isRoundDay ? Palette.french : library.labelColor(ref),
                            size: isRoundDay ? 9.5 : 11)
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
        }
        .background(Color.white)
        .presentationDragIndicator(.visible)
    }

    /// "Day 1 of 365 · Monday, Dec 14" for a calendar day; just "Holiday Prep" for a round day (no day count, Emily Dec 16).
    private var label: String {
        switch ref {
        case .dated(_) where ref == progress.firstTaskRef && !subscriptions.isSubscribed:
            return "Day 1 · Your first task"   // no Jan 1 date on someone's first day (Dec 18)
        case .dated(_):
            let date = ref.date ?? progress.today
            let cal = Calendar.current
            let n = cal.ordinality(of: .day, in: .year, for: date) ?? 1
            let total = cal.range(of: .day, in: .year, for: date)?.count ?? 365
            return "Day \(n) of \(total) · " + date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
        case .challenge:
            return library.displayLabel(ref)   // "Car Reset Bonus Round" (Emily, Dec 17)
        }
    }
}
