import SwiftUI

/// The daily task card (Emily, Dec 9 pm): a bolder stripe top in the task's color, a 10% wash,
/// chips, the task in Butler 30, roomy bullet steps in Helvetica 17, then a hairline and the
/// note in navy Georgia italic. The card hugs its content so the buttons sit right under it.
struct TaskCard: View {
    let task: TaskItem
    let color: Color
    var titleSize: CGFloat = 30
    var fill = false
    /// Long tasks only: smaller type and closer steps, so every day fits one screen.
    var compact = false
    /// Middle step before compact: same type, closer steps.
    var snug = false

    static let stripeLine: CGFloat = 3   // line = gap, 7 pt tall
    @Environment(\.displayScale) private var scale

    var body: some View {
        let wash = color.tint(0.10)
        VStack(alignment: .leading, spacing: 0) {
            Stripes(color: color, line: Self.stripeLine, gap: Self.stripeLine).frame(height: 7)
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Chip("\(task.minutes) min")
                    Chip("$0")
                }
                Text(task.title.noWidow)
                    .font(Typeface.display(compact ? titleSize - 3 : titleSize))
                    .foregroundStyle(Palette.navy)
                    .lineSpacing(-1)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, compact ? 2 : snug ? 4 : 6)
                    .padding(.bottom, compact ? 0 : snug ? 2 : 6)
                VStack(alignment: .leading, spacing: compact ? 7 : snug ? 11 : 17) {
                    ForEach(Array(task.steps.enumerated()), id: \.offset) { _, step in
                        StepRow(text: step, size: compact ? 15.5 : 17)
                    }
                }
                .padding(.leading, 8)
                if let note = task.permission, !note.isEmpty {
                    Rectangle()
                        .fill(Palette.navy.opacity(0.18))
                        .frame(height: 1 / scale)
                        .padding(.top, compact ? 2 : snug ? 6 : 10)
                    Text(note.noWidow)
                        .font(.custom("Georgia-Italic", size: compact ? 15.5 : 17, relativeTo: .body))
                        .lineSpacing(3)
                        .foregroundStyle(Palette.navy)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, compact ? 2 : 4)
                }
                if fill { Spacer(minLength: 0) }
            }
            .padding(.horizontal, 18)
            .padding(.top, compact ? 13 : 16)
            .padding(.bottom, compact ? 22 : 26)   // the peel sits in this corner
        }
        .frame(maxWidth: .infinity, maxHeight: fill ? .infinity : nil, alignment: .topLeading)
        .background(wash)
        .overlay(alignment: .bottomTrailing) { Peel(card: wash, color: color) }
        .stripeSnapped(line: Self.stripeLine, gap: Self.stripeLine)
        .accessibilityElement(children: .combine)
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
    var size: CGFloat = 17

    private var dot: CGFloat { (size * 0.32 * 2).rounded() / 2 }
    private var xHeight: CGFloat { UIFont(name: "HelveticaNeue", size: size)?.xHeight ?? size * 0.52 }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            // The dot scales with the text (about 5.5 pt at 17) and sits centered on the
            // first line's x-height (Emily, Dec 9 pm).
            Circle()
                .fill(Palette.navy)
                .frame(width: dot, height: dot)
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] + (xHeight - dot) / 2 }
            Text(text.noWidow)
                .font(Typeface.body(size))
                .lineSpacing(4)
                .foregroundStyle(Palette.navy)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// One navy "Start 15-min timer" button, then a quiet "Already did it? Mark it done" line
/// (Emily, Dec 9 pm). Navy is the action color; the day color stays on the card.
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
    @State private var saveTaps = 0

    var body: some View {
        VStack(spacing: 6) {
          if progress.isDone(ref) && showSave {
            // An old task already checked off (from My Tasks or a challenge).
            Button("Mark as not done") { progress.undo(ref) }
                .buttonStyle(OutlineButtonStyle(color: Palette.navy, tall: true))
          } else if AppConfig.markDoneIsPrimary {
            // Board 7B: Mark it done is the big moment; the timer is the quieter option.
            Button { finish() } label: {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark").font(.system(size: 16, weight: .semibold))
                    Text("Mark it done")
                }
            }
            .buttonStyle(ActionButtonStyle(height: 50))
            // Board 7C: two equal buttons that keep the day's color, so the bottom isn't all
            // navy (Emily, Dec 9 pm): Save for later = white with a day-color outline, timer =
            // 22% day-color tint. Navy text on both.
            HStack(spacing: Metrics.buttonGap) {
                if AppConfig.showSaveForLater {
                    Button(progress.isSaved(ref) ? "Saved" : "Save for later") { save() }
                        .buttonStyle(ActionButtonStyle(fill: .white, ink: Palette.navy, stroke: color, height: 42, size: 15))
                }
                Button { showTimer = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "timer").font(.system(size: 14, weight: .medium))
                        Text(AppConfig.showSaveForLater ? "15-min timer" : "Start 15-min timer")
                    }
                }
                .buttonStyle(ActionButtonStyle(fill: color.tint(0.22), ink: Palette.navy, height: 42, size: 15))
            }
            .padding(.top, 4)
          } else {
            Button {
                showTimer = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "timer").font(.system(size: 16, weight: .medium))
                    Text("Start 15-min timer")
                }
            }
            .buttonStyle(ActionButtonStyle())
            Button { finish() } label: {
                Text(markDoneLine)
                    .font(Typeface.body(15))
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Already did it? Mark it done")
            saveButton
          }
        }
        .sensoryFeedback(.success, trigger: progress.isDone(ref))
        .sensoryFeedback(.impact(weight: .medium), trigger: saveTaps)   // feel Save for later too (Emily, Dec 9)
        .fullScreenCover(isPresented: $showTimer) {
            TimerView(ref: ref) { finish() }
        }
    }

    @ViewBuilder private var saveButton: some View {
        if AppConfig.showSaveForLater {
            let saveTitle: String = progress.isSaved(ref) ? "Saved" : "Save for later"
            Button(saveTitle) { save() }
                .buttonStyle(OutlineButtonStyle(color: Palette.navy))
        }
    }

    private func save() {
        saveTaps += 1
        if showSave { progress.toggleSaved(ref) } else { onSaveInstead?() }
    }

    /// "Already did it?" in muted navy, "Mark it done" underlined in navy.
    private var markDoneLine: AttributedString {
        var lead = AttributedString("Already did it? ")
        lead.foregroundColor = Palette.muted
        var link = AttributedString("Mark it done")
        link.foregroundColor = Palette.navy
        link.underlineStyle = .single
        return lead + link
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
    /// The day's color: the Shop pill wears it (Emily, Dec 9 pm).
    var color: Color = Palette.navy
    @Environment(ContentLibrary.self) private var library
    @Environment(\.openURL) private var openURL
    @State private var shown: Upgrade?
    @State private var checked = false

    init(upgrade: Upgrade, color: Color = Palette.navy) {
        primary = upgrade
        self.color = color
    }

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
            // Shop photo as is: its background is the same cream (Emily, Dec 9).
            ProductPhoto(url: upgrade.image)
                .frame(width: 76, height: 76)
            Text(BookTitles.italicized(upgrade.copy.noWidow, size: 13.5))
                .font(Typeface.body(13.5))
                .lineSpacing(2)
                .foregroundStyle(Palette.navy)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.trailing, 8)
            Button("Shop") { openURL(url) }
                .buttonStyle(PillButtonStyle(fill: color))   // day color, white text (Emily, Dec 9 pm)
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

/// Emily's book titles are always in italics where we recommend them (Emily, Dec 9).
enum BookTitles {
    static let all = [
        "Grace Not Perfection for Young Readers", "Grace Not Perfection", "A Simplified Life",
        "When Less Becomes More", "Growing Boldly", "The Simplified Cookbook",
        "You're Always Enough", "You’re Always Enough", "You'll Always Have a Friend",
        "You’ll Always Have a Friend", "Near in the Night", "Sure as the Sunrise",
    ]

    static func italicized(_ text: String, size: CGFloat) -> AttributedString {
        var out = AttributedString(text)
        for title in all {
            // noWidow may have joined the last words with a no-break space or word joiner.
            let pattern = title.split(separator: " ").map { NSRegularExpression.escapedPattern(for: String($0)) }
                .joined(separator: "[ \\u00A0\\u2060]+")
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            for m in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                guard let r = Range(m.range, in: text),
                      let lo = AttributedString.Index(r.lowerBound, within: out),
                      let hi = AttributedString.Index(r.upperBound, within: out) else { continue }
                out[lo..<hi].font = Typeface.body(size).italic()
            }
        }
        return out
    }
}
