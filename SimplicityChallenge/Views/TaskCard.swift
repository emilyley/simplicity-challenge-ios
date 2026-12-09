import SwiftUI

/// The daily task card (approved Dec 9): a stripe top in the task's color, a 10% wash of it,
/// chips, the task in Butler, bullet steps in Helvetica, and a post-it peel at the bottom right.
/// Square corners. With `fill`, the card grows to fill the space it's given (Today).
struct TaskCard: View {
    let task: TaskItem
    let color: Color
    var titleSize: CGFloat = 29
    var fill = false
    /// Long tasks only: 2 pt smaller title and closer steps, so every day fits one screen.
    var compact = false

    var body: some View {
        let wash = color.tint(0.10)
        VStack(alignment: .leading, spacing: 0) {
            Stripes(color: color).frame(height: 5)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Chip("\(task.minutes) min")
                    Chip("$0")
                }
                Text(task.title.noWidow)
                    .font(Typeface.display(compact ? titleSize - 2 : titleSize))
                    .foregroundStyle(Palette.navy)
                    .lineSpacing(-1)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, compact ? 4 : 6)
                    .padding(.bottom, compact ? 0 : 2)
                VStack(alignment: .leading, spacing: compact ? 7 : 9) {
                    ForEach(Array(bullets.enumerated()), id: \.offset) { _, step in
                        StepRow(text: step)
                    }
                }
                .padding(.leading, 8)
                if fill { Spacer(minLength: 0) }
            }
            .padding(.horizontal, 18)
            .padding(.top, compact ? 13 : 15)
            .padding(.bottom, compact ? 22 : 24)   // the peel sits in this corner
        }
        .frame(maxWidth: .infinity, maxHeight: fill ? .infinity : nil, alignment: .topLeading)
        .background(wash)
        .overlay(alignment: .bottomTrailing) { Peel(card: wash, color: color) }
        .accessibilityElement(children: .combine)
    }

    /// The steps, then (until the content rewrite folds it into the steps) the
    /// "Give yourself permission" line as the last bullet.
    private var bullets: [String] {
        guard let p = task.permission, !p.isEmpty else { return task.steps }
        return task.steps + ["Give yourself permission " + p]
    }
}

/// Bottom-right folded corner: a slightly darker shade of the card, no shadow.
struct Peel: View {
    let card: Color
    let color: Color
    var size: CGFloat = 22

    var body: some View {
        ZStack {
            Triangle(upperLeft: false).fill(.white)
            Triangle(upperLeft: true).fill(card.mix(with: color, keep: 0.72))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private struct Triangle: Shape {
        let upperLeft: Bool
        func path(in r: CGRect) -> Path {
            var p = Path()
            if upperLeft {
                p.move(to: CGPoint(x: r.minX, y: r.minY))
                p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
                p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
            } else {
                p.move(to: CGPoint(x: r.maxX, y: r.minY))
                p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
                p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
            }
            p.closeSubpath()
            return p
        }
    }
}

/// One step: a small round bullet and the text in Helvetica.
struct StepRow: View {
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            Circle()
                .fill(Palette.navy)
                .frame(width: 5, height: 5)
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] + 3.2 }   // centered on the first line's small letters
            Text(text.noWidow)
                .font(Typeface.body(15.5))
                .lineSpacing(4)
                .foregroundStyle(Palette.navy)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Mark it done (in the task's color), then Save for later and the 15-minute timer.
struct TaskButtons: View {
    let ref: TaskRef
    let color: Color
    var showSave = true
    /// The free first task: "Save for later" goes on to the free week instead.
    var onSaveInstead: (() -> Void)? = nil
    var onDone: () -> Void

    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @State private var showTimer = false

    var body: some View {
        VStack(spacing: Metrics.buttonGap) {
          if progress.isDone(ref) && showSave {
            // An old task already checked off (from My Tasks or a challenge).
            Button("Mark as not done") { progress.undo(ref) }
                .buttonStyle(OutlineButtonStyle(color: color, tall: true))
          } else {
            Button("Mark it done") { finish() }
                .buttonStyle(PrimaryButtonStyle(fill: color))
            // Save for later and the timer share one line, on the free first task too (Dec 9).
            HStack(spacing: Metrics.buttonGap) {
                let saveTitle: String = progress.isSaved(ref) ? "Saved" : "Save for later"
                Button(saveTitle) {
                    if showSave { progress.toggleSaved(ref) } else { onSaveInstead?() }
                }
                .buttonStyle(OutlineButtonStyle(color: color))
                Button {
                    showTimer = true
                } label: {
                    Label("15-min timer", systemImage: "timer")
                }
                .buttonStyle(TintButtonStyle(color: color))
            }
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

/// The product under a task (approved Dec 9): a cream strip above the tab bar with the photo,
/// the product line and a navy SHOP pill. No "optional upgrade" label. If it's sold out, a
/// backup shows instead (another colorway, a same-job product, then the house default).
/// Physical products only, never Printful.
struct UpgradeRow: View {
    let primary: Upgrade
    @Environment(ContentLibrary.self) private var library
    @Environment(\.openURL) private var openURL
    @State private var shown: Upgrade?
    @State private var checked = false

    init(upgrade: Upgrade) { primary = upgrade }

    var body: some View {
        Group {
            if let upgrade = shown {
                row(upgrade)
                    .transition(.opacity)
            } else if checked {
                EmptyView()
            } else {
                // Hold the space while stock is checked (a second or two at most).
                Palette.cream.frame(height: 90)
            }
        }
        .task(id: primary) {
            let pick = await ShopStock.shared.pick(primary, bundledFallback: library.bundledFallbackUpgrade)
            withAnimation(.easeOut(duration: 0.2)) { shown = pick; checked = true }
        }
    }

    private func row(_ upgrade: Upgrade) -> some View {
        let url = upgrade.url.appTracked(campaign: "task-upgrade", content: upgrade.url.lastPathComponent)
        return HStack(spacing: 12) {
            AsyncImage(url: upgrade.image) { image in
                // Multiply onto the cream: a white photo background turns exactly cream, so
                // the product sits on the strip (Emily, Dec 9).
                image.resizable().scaledToFill().blendMode(.multiply)
            } placeholder: {
                Palette.cream
            }
            .frame(width: 76, height: 76)
            .clipped()
            Text(upgrade.copy.noWidow)
                .font(Typeface.body(13.5))
                .lineSpacing(2)
                .foregroundStyle(Palette.navy)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.trailing, 8)
            Button("Shop") { openURL(url) }
                .buttonStyle(PillButtonStyle())
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity)
        .background(Palette.cream)
        .contentShape(Rectangle())
        .onTapGesture { openURL(url) }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(upgrade.name ?? upgrade.copy)
        .accessibilityHint("Opens the Simplified shop")
        .accessibilityAddTraits(.isLink)
    }
}
