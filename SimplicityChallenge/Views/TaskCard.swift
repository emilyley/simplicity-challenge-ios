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
                let title = BoldTitle.layout(task.title, in: titleBox)
                let size = title.size
                VStack(spacing: 12) {
                    Text(dayLabel.uppercased())
                        .font(.custom("BrandonGrotesque-Bold", size: 15))   // large-text size
                        .tracking(15 * 0.14)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(title.text)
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
/// The big caps title on the bold card and the My Tasks card.
/// Line breaks are chosen here, not by the system (Emily, Dec 15): lines as even as possible
/// and never one word stranded on a first or middle line. One word alone on the last line is
/// fine at this size. Three-word titles stack one word per line, like the Instagram posts.
/// The type starts a little smaller than before and may step down a size or two when that
/// gives evener lines. Same rule as the "All 366 Task Cards" review page.
enum BoldTitle {
    static let tracking: CGFloat = 0.04
    /// Largest size on the bold Today card (was 40).
    static let cardLargest: CGFloat = 34
    /// Largest size on the My Tasks card (was 30).
    static let heroLargest: CGFloat = 26

    struct Layout { let text: String; let size: CGFloat }

    /// The title in caps with its line breaks, and the size that fits the box.
    static func layout(_ title: String, in box: CGSize, largest: CGFloat = cardLargest) -> Layout {
        let words = title.trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
            .replacingOccurrences(of: "-", with: "-\u{2060}")   // hyphenated words stay whole
            .components(separatedBy: " ").filter { !$0.isEmpty }
        let floor = (largest * 0.66).rounded()
        var best: (lines: [String], size: CGFloat, score: CGFloat)?
        var size = largest
        while size >= floor {
            let a = attrs(size)
            var result: (lines: [String], cost: CGFloat)?
            if words.count == 3, words.allSatisfy({ width($0, a) <= box.width }) {
                result = (words, 0)
            } else {
                result = breakLines(words, attrs: a, width: box.width)
            }
            if let r = result, CGFloat(r.lines.count) * lineHeight(size) <= box.height || box.height <= 0 {
                let score = r.cost + 0.25 * CGFloat(max(0, r.lines.count - 2)) + 2 * (largest - size) / largest
                if best == nil || score < best!.score { best = (r.lines, size, score) }
            }
            size -= 1
        }
        if let best { return Layout(text: best.lines.joined(separator: "\n"), size: best.size) }
        return Layout(text: words.joined(separator: " "), size: floor)
    }

    private static func attrs(_ size: CGFloat) -> [NSAttributedString.Key: Any] {
        let font = UIFont(name: "BrandonGrotesque-Bold", size: size) ?? .systemFont(ofSize: size, weight: .bold)
        return [.font: font, .kern: size * tracking]
    }

    private static func lineHeight(_ size: CGFloat) -> CGFloat {
        (UIFont(name: "BrandonGrotesque-Bold", size: size) ?? .systemFont(ofSize: size, weight: .bold)).lineHeight
    }

    private static func width(_ s: String, _ a: [NSAttributedString.Key: Any]) -> CGFloat {
        (s as NSString).size(withAttributes: a).width
    }

    /// Fewest lines that fit, then the most even split into that many lines.
    private static func breakLines(_ words: [String], attrs a: [NSAttributedString.Key: Any],
                                   width maxW: CGFloat) -> (lines: [String], cost: CGFloat)? {
        guard maxW > 0, !words.isEmpty else { return ([words.joined(separator: " ")], 0) }
        let n = words.count
        var w = Array(repeating: Array(repeating: CGFloat.infinity, count: n + 1), count: n + 1)
        for i in 0..<n {
            for j in (i + 1)...n {
                let lw = width(words[i..<j].joined(separator: " "), a)
                if lw > maxW { break }
                w[i][j] = lw
            }
        }
        if w[0][1] == .infinity { return nil }
        var count = 0, i = 0
        while i < n {
            var j = i + 1
            while j < n && w[i][j + 1] <= maxW { j += 1 }
            if w[i][j] == .infinity { return nil }
            count += 1; i = j
        }
        var best: [Int]?
        var bestCost = CGFloat.infinity
        func cost(_ ends: [Int]) -> CGFloat {
            var widths: [CGFloat] = []
            var s = 0
            for e in ends { widths.append(w[s][e]); s = e }
            let longest = widths.max() ?? maxW
            var c: CGFloat = 0
            s = 0
            for (k, e) in ends.enumerated() {
                let isLast = k == ends.count - 1
                let slack = (longest - widths[k]) / maxW
                c += slack * slack * (isLast ? 0.4 : 1)
                if !isLast && ends.count > 1 && e - s == 1 { c += 4 }   // a lone word mid-title
                s = e
            }
            return c
        }
        func search(_ start: Int, _ breaks: [Int]) {
            if count - breaks.count == 1 {
                guard w[start][n] <= maxW else { return }
                let all = breaks + [n]
                let c = cost(all)
                if c < bestCost { bestCost = c; best = all }
                return
            }
            guard start < n else { return }
            for j in (start + 1)..<n {
                guard w[start][j] <= maxW else { break }
                search(j, breaks + [j])
            }
        }
        search(0, [])
        guard let ends = best else { return nil }
        var lines: [String] = []
        var s = 0
        for e in ends { lines.append(words[s..<e].joined(separator: " ")); s = e }
        return (lines, bestCost)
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
