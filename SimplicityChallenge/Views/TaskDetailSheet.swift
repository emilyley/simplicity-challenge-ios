import SwiftUI

/// Any task, opened from My Tasks or a challenge (screen 11). Same card and buttons as Today,
/// so any old task can be done whenever.
struct TaskDetailSheet: View {
    let ref: TaskRef
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let task = library.task(ref)
        let color = library.color(ref)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Eyebrow(label)
                    Spacer()
                    if progress.isDone(ref) {
                        Text("✓ DONE")
                            .font(Typeface.label(10))
                            .tracking(1)
                            .foregroundStyle(Palette.doneDeep)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Palette.doneSoft, in: Capsule())
                    }
                }
                TaskCard(task: task, color: color)
                if progress.isDone(ref) {
                    Button("Mark as not done") { progress.undo(ref) }
                        .buttonStyle(OutlineButtonStyle())
                        .padding(.top, 6)
                } else {
                    TaskButtons(ref: ref, color: color) { dismiss() }
                        .padding(.top, 6)
                }
                if let upgrade = task.upgrade {
                    UpgradeRow(upgrade: upgrade)
                        .padding(.top, 4)
                }
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 34)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDragIndicator(.visible)
    }

    private var label: String {
        let base = library.label(ref)
        if let date = ref.date {
            // A dated task: show its own date ("Simplicity Challenge · Dec 5").
            return "\(base) · \(date.formatted(.dateTime.month(.abbreviated).day()))"
        }
        if let date = progress.doneDate(ref) {
            return "\(base) · \(date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))"
        }
        return base
    }
}
