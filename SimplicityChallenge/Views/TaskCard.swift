import SwiftUI
import UIKit

/// The daily task card, "the card is the post" (Emily, Dec 12): built from the Instagram
/// challenge posts. The front is the full day color with "Day 1 of 365" and the task in big
/// Brandon caps; long titles shrink to fit (never below two-thirds size, never a widow, never a
/// broken word). Tap to flip to the back: the steps and the note in regular type on a pale tint.
struct TaskCard: View {
    let task: TaskItem
    let color: Color
    /// "Day 1 of 365", or "Holiday Prep · Day 4 of 10".
    let dayLabel: String
    var height: CGFloat = 352

    static let stripeLine: CGFloat = 3   // line = gap, 7 pt tall
    @State private var showBack = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 9) {
            ZStack {
                front
                    .rotation3DEffect(.degrees(reduceMotion ? 0 : (showBack ? 180 : 0)), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
                    .opacity(showBack ? 0 : 1)
                back
                    .rotation3DEffect(.degrees(reduceMotion ? 0 : (showBack ? 0 : -180)), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
                    .opacity(showBack ? 1 : 0)
            }
            .frame(height: height)
            .stripeSnapped(line: Self.stripeLine, gap: Self.stripeLine)
            .contentShape(Rectangle())
            .onTapGesture {
                withAnimation(.easeInOut(duration: reduceMotion ? 0.2 : 0.45)) { showBack.toggle() }
            }
            .sensoryFeedback(.selection, trigger: showBack)

            // Says what the tap does, in full-strength navy (was two dots, read as a swipe).
            HStack(spacing: 6) {
                Image(systemName: "hand.tap")
                    .font(.system(size: 13, weight: .semibold))
                Text(showBack ? "TAP TO FLIP BACK" : "TAP FOR STEPS")
                    .font(.custom("BrandonGrotesque-Bold", size: 11.5))
                    .tracking(11.5 * 0.18)
            }
            .foregroundStyle(Palette.brand)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
        }
        .onChange(of: task) { _, _ in showBack = false }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityHint(showBack ? "Double-tap to flip back." : "Double-tap to flip the card.")
        .accessibilityAddTraits(.isButton)
    }

    // MARK: Front

    private var front: some View {
        VStack(spacing: 0) {
            Stripes(color: .white.opacity(0.55), line: Self.stripeLine, gap: Self.stripeLine).frame(height: 7)
            GeometryReader { g in
                let titleBox = CGSize(width: g.size.width - 44, height: max(60, g.size.height - 70))
                let size = BoldTitle.fit(task.title, in: titleBox)
                VStack(spacing: 12) {
                    Text(dayLabel.uppercased())
                        .font(.custom("BrandonGrotesque-Bold", size: 15))   // large-text size
                        .tracking(15 * 0.14)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(BoldTitle.text(task.title))
                        .font(.custom("BrandonGrotesque-Bold", size: size))
                        .tracking(size * BoldTitle.tracking)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 22)
                .frame(width: g.size.width, height: g.size.height)
            }
            Text("15 MIN · $0")
                .font(.custom("BrandonGrotesque-Bold", size: 14))
                .tracking(14 * 0.18)
                .foregroundStyle(.white)
                .padding(.bottom, 18)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(color)
        .overlay(alignment: .bottomTrailing) { Peel(card: color, color: .black) }
    }

    // MARK: Back

    private var back: some View {
        let tint = color.tint(0.10)
        return VStack(spacing: 0) {
            Stripes(color: Palette.brand, line: Self.stripeLine, gap: Self.stripeLine).frame(height: 7)
            ViewThatFits(in: .vertical) {
                backBody(step: 19, noteSize: 16.5, gap: 20)
                backBody(step: 17, noteSize: 15.5, gap: 16)
                backBody(step: 15.5, noteSize: 14.5, gap: 12)
                ScrollView { backBody(step: 15.5, noteSize: 14.5, gap: 12) }.scrollIndicators(.hidden)
            }
            .frame(maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(tint)
        .overlay(alignment: .bottomTrailing) { Peel(card: tint, color: color) }
    }

    private func backBody(step: CGFloat, noteSize: CGFloat, gap: CGFloat) -> some View {
        VStack(spacing: gap) {
            VStack(spacing: 6) {
                ForEach(Array(task.steps.enumerated()), id: \.offset) { _, line in
                    Text(line.noWidow)
                        .font(.custom("HelveticaNeue-Light", size: step, relativeTo: .body))
                        .lineSpacing(2)
                }
            }
            if let note = task.permission, !note.isEmpty {
                Text(note.oneLine.noWidow)
                    .font(.custom("Georgia-Italic", size: noteSize, relativeTo: .body))
                    .lineSpacing(3)
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(Palette.brand)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 26)
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var accessibilityText: String {
        var parts = ["\(dayLabel).", task.title]
        if showBack || UIAccessibility.isVoiceOverRunning {
            parts += task.steps
            if let note = task.permission, !note.isEmpty { parts.append(note.oneLine) }
        }
        return parts.joined(separator: " ")
    }
}

/// Sizing for the big caps titles (task card, My Tasks card). Shrinks a title until every word
/// fits the width and the whole title fits the box, from 40 pt down to two-thirds (Emily, Dec 12).
enum BoldTitle {
    static let tracking: CGFloat = 0.04

    /// The title in caps, its last two words held together and hyphens unbroken.
    static func text(_ title: String) -> String { title.noWidow.uppercased() }

    static func fit(_ title: String, in box: CGSize, largest: CGFloat = 40) -> CGFloat {
        let text = Self.text(title)
        let floor = (largest * 0.66).rounded()
        var size = largest
        while size > floor {
            if fits(text, size: size, box: box) { return size }
            size -= 1
        }
        return floor
    }

    private static func fits(_ text: String, size: CGFloat, box: CGSize) -> Bool {
        guard box.width > 0, box.height > 0 else { return true }
        let font = UIFont(name: "BrandonGrotesque-Bold", size: size) ?? .systemFont(ofSize: size, weight: .bold)
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .kern: size * tracking]
        // Every word (a no-break space joins the last two) must fit on one line.
        let words = text.components(separatedBy: " ")
        for w in words where (w as NSString).size(withAttributes: attrs).width > box.width { return false }
        let para = NSMutableParagraphStyle()
        para.alignment = .center
        var all = attrs
        all[.paragraphStyle] = para
        let rect = (text as NSString).boundingRect(with: CGSize(width: box.width, height: .greatestFiniteMagnitude),
                                                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                                                    attributes: all, context: nil)
        return rect.height <= box.height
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
            // Board 7C in the day color, Brandon caps everywhere (Emily, Dec 9 pm, "back to
            // the original"): Mark it done filled, then Save for later (outline, day-color
            // text) and the 15-min timer (16% tint, day-color text) side by side.
            // Every button is navy; the day color lives on the card (Emily, Dec 12).
            Button("Mark it done") { finish() }
                .buttonStyle(PrimaryButtonStyle(fill: Palette.brand))
            HStack(spacing: Metrics.buttonGap) {
                if AppConfig.showSaveForLater {
                    Button(progress.isSaved(ref) ? "Saved" : "Save for later") { save() }
                        .buttonStyle(OutlineButtonStyle(color: Palette.brand))
                        .background(Color.white, in: RoundedRectangle(cornerRadius: Metrics.buttonRadius))
                }
                Button { showTimer = true } label: {
                    Label(AppConfig.showSaveForLater ? "15-min timer" : "Start 15-min timer", systemImage: "timer")
                }
                .buttonStyle(TintButtonStyle(color: Palette.brand, fill: Palette.navyTint))   // light navy (Emily, Dec 12)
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
                .buttonStyle(PillButtonStyle(fill: Palette.brand))   // navy, white text (Emily, Dec 12)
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
        "Grace Not Perfection for Young Readers", "Grace Not Perfection Study Guide", "Grace Not Perfection", "A Simplified Life",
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
