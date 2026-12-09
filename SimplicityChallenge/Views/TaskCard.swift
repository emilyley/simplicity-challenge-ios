import SwiftUI

/// The task card: colored ribbon on top, chips, title, numbered steps, permission line,
/// and a scalloped bottom edge.
struct TaskCard: View {
    let task: TaskItem
    let color: Color
    var titleSize: CGFloat = 27

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Chip("\(task.minutes) min")
                Chip("$0")
            }
            Text(task.title.noWidow)
                .font(Typeface.display(titleSize))
                .foregroundStyle(Palette.navy)
                .lineSpacing(-2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)   // breathing room under the chips
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Array(task.steps.enumerated()), id: \.offset) { i, step in
                    StepRow(number: i + 1, text: step)
                }
            }
            if let permission = task.permission {
                PermissionText(permission: permission)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white, in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 18)       // tightened 2026-12-06 so long days fit with no scrolling
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.paper)
        .overlay(alignment: .top) {
            Stripes(color: color).frame(height: 6)
        }
        .scallopedBottom(Palette.paper)
        .padding(.bottom, 10)
        .accessibilityElement(children: .combine)
    }
}

struct StepRow: View {
    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(number)")
                .font(Typeface.display(13, regular: true))
                .foregroundStyle(Palette.inkSoft)
                .frame(width: 22, height: 22)
                .overlay(Circle().stroke(Palette.french, lineWidth: 1))
            Text(text.noWidow)
                .font(Typeface.body(16))
                .padding(.top, 1)
                .foregroundStyle(Palette.navy)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// "Give yourself permission" in medium weight, then the line in Georgia italic. No box label.
struct PermissionText: View {
    let permission: String

    var body: some View {
        (Text("Give yourself permission ").font(Typeface.body(15, medium: true))
         + Text(permission.noWidow).font(Typeface.permission(15)))
            .foregroundStyle(Palette.navy)
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Mark it done (in the task's color), then Save for later and the 15-minute timer.
struct TaskButtons: View {
    let ref: TaskRef
    let color: Color
    var showSave = true
    var onDone: () -> Void

    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @State private var showTimer = false

    var body: some View {
        VStack(spacing: Metrics.buttonGap) {
            Button("Mark it done") { finish() }
                .buttonStyle(PrimaryButtonStyle(fill: color))
            HStack(spacing: Metrics.buttonGap) {
                if showSave {
                    let saveTitle: String = progress.isSaved(ref) ? "Saved" : "Save for later"
                    Button(saveTitle) {
                        progress.toggleSaved(ref)
                    }
                    .buttonStyle(OutlineButtonStyle())
                }
                Button {
                    showTimer = true
                } label: {
                    let timerTitle: String = showSave ? "15-min timer" : "Start a 15-min timer"
                    Label(timerTitle, systemImage: "timer")
                }
                .buttonStyle(OutlineButtonStyle())
            }
        }
        .sensoryFeedback(.success, trigger: progress.isDone(ref))
        .fullScreenCover(isPresented: $showTimer) {
            TimerView(ref: ref) { finish() }
        }
    }

    private func finish() {
        progress.markDone(ref)
        onDone()
    }
}

/// Optional upgrade, below the buttons: a tiny product photo that links to that exact product.
/// If it's sold out, a backup shows instead (another colorway, a same-job product, then the
/// house default), each with its own line.
struct UpgradeRow: View {
    let primary: Upgrade
    @Environment(ContentLibrary.self) private var library
    @State private var shown: Upgrade?
    @State private var checked = false

    init(upgrade: Upgrade) { primary = upgrade }

    var body: some View {
        Group {
            if let upgrade = shown {
                row(upgrade)
                    .transition(.opacity)
            } else if checked {
                // Nothing current to suggest (only past-year planners): no row.
                EmptyView()
            } else {
                // Hold the space while stock is checked (a second or two at most).
                Color.clear.frame(height: 56)
            }
        }
        .task(id: primary) {
            let pick = await ShopStock.shared.pick(primary, bundledFallback: library.bundledFallbackUpgrade)
            withAnimation(.easeOut(duration: 0.2)) { shown = pick; checked = true }
        }
    }

    private func row(_ upgrade: Upgrade) -> some View {
        Link(destination: upgrade.url.appTracked(campaign: "task-upgrade", content: upgrade.url.lastPathComponent)) {
            HStack(spacing: 12) {
                AsyncImage(url: upgrade.image) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Palette.sky
                }
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                VStack(alignment: .leading, spacing: 3) {
                    Eyebrow("Optional upgrade", size: 9)
                    // Non-breaking spaces keep "Shop it ›" with the last word, so "›" never sits alone.
                    (Text(upgrade.copy.trimmingCharacters(in: .whitespaces) + "\u{00A0}").foregroundStyle(Palette.navy)
                     + Text("Shop\u{00A0}it\u{00A0}›").foregroundStyle(Palette.cobalt))
                        .font(Typeface.body(13))
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
            }
            .padding(.top, 12)
            .overlay(alignment: .top) { Rectangle().fill(Palette.rule).frame(height: 1) }
        }
        .accessibilityHint("Opens the Simplified shop")
    }
}

/// White line on Today for a challenge in progress: "Holiday Prep · Day 4 of 10 ›".
struct ChallengeLine: View {
    let challenge: Challenge
    let nextDay: Int
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Circle().fill(challenge.color).frame(width: 8, height: 8)
                Text(challenge.name)
                    .font(Typeface.body(15, medium: true))
                    .foregroundStyle(Palette.navy)
                Spacer()
                Text("Day \(nextDay) of \(challenge.days.count) ›")
                    .font(Typeface.body(14))
                    .foregroundStyle(challenge.ink)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(.white, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.rule, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
