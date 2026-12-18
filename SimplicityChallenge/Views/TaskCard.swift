import SwiftUI
import UIKit

/// The daily task card, "the card is the post" (Emily, Dec 12; restyled Dec 15 from the
/// "All 366 Task Cards" review). Two slides like an Instagram carousel, both in the day color:
/// the front has "Day 1 of 365" and the task in big Figtree Bold caps; swipe left for the steps
/// (one short paragraph), a little white squiggle, and the note in Figtree italic. Two dots under
/// the card show which slide is up. No "tap for steps" (it read as a button).
struct TaskCard: View {
    let task: TaskItem
    let color: Color
    /// "Day 1 of 365", or the round's name ("Holiday Prep"), never a round day count (Dec 16).
    let dayLabel: String
    var height: CGFloat = 352
    /// On the Today screen the card grows to take any spare height, so the product strip sits
    /// right on the tab bar with no white gap (Emily, Dec 15). `height` is then the minimum.
    var grows = false
    /// A Bonus Round day: a small white flag (the Bonus tab's icon) sits centered above
    /// the round's name, with no day count (Emily, Dec 16).
    var bonus = false
    /// The round's hand-drawn sticker (from our sticker sheets), shown in place of the flag
    /// when the round has one (Emily, Dec 15). Asset "RoundArt-<round id>-<day>": one sticker per task, each round from one sheet.
    var roundArt: String? = nil
    private var hasArt: Bool { roundArt.map { UIImage(named: $0) != nil } ?? false }

    static let stripeLine: CGFloat = 3   // line = gap, 7 pt tall
    /// Half the white gap between slides while swiping (the gap is 2x this).
    static let slideGap: CGFloat = 8
    @State private var page = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 9) {
            // White space between the two slides while swiping, like an Instagram carousel
            // (Emily, Dec 15): the pager is a little wider than the card, and each slide is
            // inset by the same amount, so at rest the card lines up with the buttons.
            TabView(selection: $page) {
                front
                    .stripeSnapped(line: Self.stripeLine, gap: Self.stripeLine)
                    .padding(.horizontal, Self.slideGap)
                    .tag(0)
                back
                    .stripeSnapped(line: Self.stripeLine, gap: Self.stripeLine)
                    .padding(.horizontal, Self.slideGap)
                    .tag(1)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .padding(.horizontal, -Self.slideGap)
            .frame(minHeight: height, maxHeight: grows ? 560 : height)
            .sensoryFeedback(.selection, trigger: page)

            CarouselDots(count: 2, current: page)
        }
        .onChange(of: task) { _, _ in page = 0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityHint(page == 0 ? "Swipe left or double-tap for the steps." : "Double-tap to go back.")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { withAnimation { page = page == 0 ? 1 : 0 } }
    }

    // MARK: Front

    private var front: some View {
        VStack(spacing: 0) {
            Stripes(color: .white.opacity(0.55), line: Self.stripeLine, gap: Self.stripeLine).frame(height: 7)
            GeometryReader { g in
                // Room above the centered title for the label (and flag), mirrored below.
                let headroom: CGFloat = hasArt ? 112 : bonus ? 66 : 36
                let titleBox = CGSize(width: g.size.width - 44, height: max(60, g.size.height - headroom - 44))
                let title = BoldTitle.layout(task, in: titleBox, largest: BoldTitle.cardLargest, stack: true)
                // Label (and a round's flag) above the title, the group nudged up a little
                // from true center: halfway between "all centered" and "title centered"
                // (Emily, Dec 15).
                VStack(spacing: 20) {
                    VStack(spacing: 12) {
                        if hasArt, let art = roundArt {
                            Image(art)
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: 46, maxHeight: 35)   // 30% smaller; one sticker per round (Emily, Dec 18)
                                // Stuck on, like the gold star stickers: clean white die-cut edge
                                // (baked into the art, the same width on every sticker) and the
                                // same soft shadow as the gold stars.
                                .shadow(color: .black.opacity(0.12), radius: 3, y: 1)
                                .accessibilityHidden(true)
                        } else if bonus {
                            Image(systemName: "bookmark.fill")
                                .font(.system(size: 19))
                                .foregroundStyle(.white.opacity(0.9))
                                .accessibilityLabel("Bonus round")
                        }
                        CardSmallCaps(text: dayLabel)
                            .lineLimit(1)
                    }
                    BoldTitle.view(title)
                        .multilineTextAlignment(.center)
                }
                .offset(y: hasArt ? -16 : bonus ? -16 : -8)
                .padding(.horizontal, 22)
                .frame(width: g.size.width, height: g.size.height)
            }
            CardSmallCaps(text: task.metaLine)
                .padding(.bottom, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(color)
        .overlay(alignment: .bottomTrailing) { Peel(card: color, color: .black) }
        .contentShape(Rectangle())
        .onTapGesture { withAnimation(.easeInOut(duration: 0.3)) { page = 1 } }
    }

    // MARK: Back

    private var back: some View {
        VStack(spacing: 0) {
            Stripes(color: .white.opacity(0.55), line: Self.stripeLine, gap: Self.stripeLine).frame(height: 7)
            ViewThatFits(in: .vertical) {
                backBody(step: 17, noteSize: 15.5, gap: 20)
                backBody(step: 16, noteSize: 14.5, gap: 16)
                backBody(step: 15, noteSize: 13.5, gap: 12)
                backBody(step: 15, noteSize: 13.5, gap: 12, payoff: false)
                ScrollView { backBody(step: 15, noteSize: 13.5, gap: 12) }.scrollIndicators(.hidden)
            }
            .frame(maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(color)
        .overlay(alignment: .bottomTrailing) { Peel(card: color, color: .black) }
        .contentShape(Rectangle())
        .onTapGesture { withAnimation(.easeInOut(duration: 0.3)) { page = 0 } }
    }

    /// The steps run together as one short paragraph with even line spacing, then the squiggle
    /// with the same space above and below it, then the note (Emily, Dec 15).
    private func backBody(step: CGFloat, noteSize: CGFloat, gap: CGFloat, payoff: Bool = true) -> some View {
        VStack(spacing: gap) {
            Text(task.steps.joined(separator: " ").noWidow)
                .font(.custom("HelveticaNeue", size: step, relativeTo: .body))
                .lineSpacing(step * 0.22)
            if let note = task.permission, !note.isEmpty {
                Squiggle()
                    .stroke(.white.opacity(0.8), style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
                    .frame(width: 44, height: 6)
                    .accessibilityHidden(true)
                Text(note.oneLine.noWidow)
                    .font(Typeface.figtree(noteSize, weight: .italic))
                    .lineSpacing(noteSize * 0.25)
                    .opacity(0.9)
            }
            // The payoff: how life feels after this task (Emily, Dec 18). Dropped only when
            // the card is too short to hold it.
            if payoff, let why = task.why, !why.isEmpty {
                Text(why.oneLine.noWidow)
                    .font(Typeface.figtree(noteSize - 1.5, weight: .bold))
                    .lineSpacing(noteSize * 0.2)
                    .opacity(0.95)
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.white)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 26)
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var accessibilityText: String {
        var parts = ["\(dayLabel.replacingOccurrences(of: "\n", with: ", "))."  , task.title]
        if page == 1 || UIAccessibility.isVoiceOverRunning {
            parts += task.steps
            if let note = task.permission, !note.isEmpty { parts.append(note.oneLine) }
            if let why = task.why, !why.isEmpty { parts.append(why.oneLine) }
        }
        return parts.joined(separator: " ")
    }
}

/// Small caps on the cards: "Day 1 of 365", "Today · Fri, Jan 1", "15 min · $0".
/// Figtree Bold, 12 pt, widely spaced, white at 90%: the weight of the gold "Day one, done"
/// caps on the free-week screen. One size everywhere: the same on the Today card and the
/// My Tasks card (Emily, Dec 15: Light at 11 was too dainty).
struct CardSmallCaps: View {
    static let size: CGFloat = 12
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(Typeface.figtree(Self.size, weight: .bold, relativeTo: .caption))
            .tracking(Self.size * 0.2)
            .lineSpacing(Self.size * 0.45)
            .multilineTextAlignment(.center)
            .foregroundStyle(.white.opacity(0.9))
    }
}

/// Two dots under the card, like an Instagram carousel: navy for the slide that's up.
struct CarouselDots: View {
    let count: Int
    let current: Int
    var body: some View {
        HStack(spacing: 7) {
            ForEach(0..<count, id: \.self) { i in
                Circle()
                    .fill(i == current ? Palette.brand : Color(hex: 0xC9D3E0))
                    .frame(width: 7, height: 7)
            }
        }
        .frame(maxWidth: .infinity)
        .animation(.easeOut(duration: 0.2), value: current)
        .accessibilityHidden(true)
    }
}

/// The little hand-drawn squiggle between the steps and the note: shallow, even waves.
struct Squiggle: Shape {
    var waves = 8
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width / CGFloat(waves)
        let mid = r.midY, amp = r.height * 0.45
        p.move(to: CGPoint(x: r.minX, y: mid))
        for i in 0..<waves {
            let x0 = r.minX + CGFloat(i) * w
            let up = i % 2 == 0
            p.addCurve(to: CGPoint(x: x0 + w, y: mid),
                       control1: CGPoint(x: x0 + w * 0.33, y: up ? mid - amp : mid + amp),
                       control2: CGPoint(x: x0 + w * 0.67, y: up ? mid - amp : mid + amp))
        }
        return p
    }
}

/// The big caps title on the bold card and the My Tasks card (Emily, Dec 15 card review).
/// Figtree Bold with a little extra line space. Line breaks are chosen here, not by the system:
///  - three-word titles stack one word per line ("Tackle / your / t-shirts."), card only;
///  - four words go two over two; five or more go on three lines;
///  - two very uneven lines, or a line that runs nearly edge to edge, become three lines;
///  - on three lines the middle line is the longest;
///  - never one word alone on a first or middle line, never a line starting with "a" or "or";
///  - hand picks from the content (exact lines, or a line count) always win.
/// Type stays as big as it can; it steps down only when nothing else fits.
/// Same rules as the "All 366 Task Cards" review page.
enum BoldTitle {
    static let tracking: CGFloat = 0.04
    /// Largest size on the bold card (Figtree Bold, 80% of the old 34).
    static let cardLargest: CGFloat = 27
    /// Largest size on the My Tasks card.
    static let heroLargest: CGFloat = 21
    static let font = "Figtree-Bold"

    struct Layout { let lines: [String]; let size: CGFloat }

    static func extraLineSpace(_ size: CGFloat) -> CGFloat { size * 0.08 }

    /// The title as a Text, one line per line, with the extra line space.
    static func view(_ l: Layout, color: Color = .white) -> some View {
        Text(l.lines.joined(separator: "\n"))
            .font(.custom(font, size: l.size))
            .tracking(l.size * tracking)
            .lineSpacing(extraLineSpace(l.size))
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
    }

    static func layout(_ task: TaskItem, in box: CGSize, largest: CGFloat, stack: Bool) -> Layout {
        let words = caps(task.title).components(separatedBy: " ").filter { !$0.isEmpty }
        let floor = (largest * 0.66).rounded()
        if stack, let exact = task.titleBreaks, !exact.isEmpty {
            let lines = exact.map(caps)
            var size = largest
            while size > floor {
                let a = attrs(size)
                if lines.allSatisfy({ width($0, a) <= box.width }) && fits(lines.count, size, box) { break }
                size -= 1
            }
            return Layout(lines: lines, size: size)
        }
        var force: Int? = stack ? task.titleLines : nil
        let handPicked = force != nil
        if stack, force == nil, words.count > 4 { force = 3 }
        var best = search(words, box: box, largest: largest, stack: stack, force: force)
        if !handPicked, force == 3, best == nil || best!.size < largest * 0.9 {
            if let free = search(words, box: box, largest: largest, stack: stack, force: nil),
               best == nil || free.size > best!.size { best = free }
        }
        return best ?? Layout(lines: [words.joined(separator: " ")], size: floor)
    }

    private static func search(_ words: [String], box: CGSize, largest: CGFloat, stack: Bool, force: Int?) -> Layout? {
        let floor = (largest * 0.66).rounded()
        var best: (layout: Layout, score: CGFloat)?
        var size = largest
        while size >= floor {
            let a = attrs(size)
            var r: (lines: [String], cost: CGFloat)?
            if let force {
                r = breakLines(words, attrs: a, width: box.width, force: force)
            } else if stack, words.count == 3, words.allSatisfy({ width($0, a) <= box.width }) {
                r = (words, 0)
            } else if words.count == 4 {
                let l1 = words[0..<2].joined(separator: " "), l2 = words[2...].joined(separator: " ")
                let w1 = width(l1, a), w2 = width(l2, a)
                if w1 <= box.width && w2 <= box.width {
                    let s = (max(w1, w2) - min(w1, w2)) / box.width
                    r = ([l1, l2], s * s)
                }
            } else {
                r = breakLines(words, attrs: a, width: box.width, force: nil)
            }
            if stack, force == nil, let two = r, two.lines.count == 2, words.count >= 3 {
                let w0 = width(two.lines[0], a), w1 = width(two.lines[1], a)
                if min(w0, w1) / max(w0, w1) < 0.65 || max(w0, w1) > 0.72 * box.width,
                   let three = breakLines(words, attrs: a, width: box.width, force: 3) {
                    r = (three.lines, 0)
                }
            }
            if let r, fits(r.lines.count, size, box) {
                let score = r.cost + 0.1 * CGFloat(max(0, r.lines.count - 2)) + 8 * (largest - size) / largest
                if best == nil || score < best!.score { best = (Layout(lines: r.lines, size: size), score) }
            }
            size -= 1
        }
        return best?.layout
    }

    /// Caps, with hyphenated words held together.
    private static func caps(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            .replacingOccurrences(of: "-", with: "-\u{2060}")
    }

    private static func fits(_ lines: Int, _ size: CGFloat, _ box: CGSize) -> Bool {
        guard box.height > 0 else { return true }
        let lh = (UIFont(name: font, size: size) ?? .systemFont(ofSize: size, weight: .bold)).lineHeight
        return CGFloat(lines) * lh + CGFloat(max(0, lines - 1)) * extraLineSpace(size) <= box.height
    }

    private static func attrs(_ size: CGFloat) -> [NSAttributedString.Key: Any] {
        let f = UIFont(name: font, size: size) ?? .systemFont(ofSize: size, weight: .bold)
        return [.font: f, .kern: size * tracking]
    }

    private static func width(_ s: String, _ a: [NSAttributedString.Key: Any]) -> CGFloat {
        (s as NSString).size(withAttributes: a).width
    }

    /// The most even split into the fewest lines that fit (or exactly `force` lines).
    private static func breakLines(_ words: [String], attrs a: [NSAttributedString.Key: Any],
                                   width maxW: CGFloat, force: Int?) -> (lines: [String], cost: CGFloat)? {
        guard maxW > 0, !words.isEmpty else { return nil }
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
        if let force {
            guard force >= count, force <= n else { return nil }
            count = force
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
                c += 4 * slack * slack
                if !isLast && ends.count > 1 && e - s == 1 { c += 4 }          // a lone word mid-title
                let first = words[s].trimmingCharacters(in: .punctuationCharacters)
                if k > 0 && ["A", "AN", "OR"].contains(first) { c += 3 }     // no line starts on "a" or "or"
                if e - s == 1 && words[s].count <= 2 { c += 3 }                 // no tiny word alone
                s = e
            }
            if widths.count == 3 {                                              // middle line longest
                c += 6 * max(0, (max(widths[0], widths[2]) - widths[1]) / maxW)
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
    @Environment(\.taskStamp) private var stamp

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
                .overlay {
                    // A small, soft burst just around the button (Emily, Dec 18: "not annoying").
                    if stamp?.wrappedValue == true {
                        ConfettiBurst()
                            .frame(width: 220, height: 64)
                            .scaleEffect(0.7)
                            .opacity(0.55)
                            .allowsHitTesting(false)
                    }
                }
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
            // For a task that doesn't fit their life. Quiet, so it never competes (Emily, Dec 18).
            if showSave, case .dated = ref, !progress.isSaved(ref) {
                // Figtree italic, sentence case, soft gray: present but barely there (Emily, Dec 18).
                Button {
                    progress.skip(ref)
                    onDone()
                } label: {
                    Text("Skip this one")
                        .font(Typeface.figtree(14, weight: .italic))
                        .foregroundStyle(Palette.gray)
                        .frame(maxWidth: .infinity, minHeight: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Removes this task. Your streak stays.")
            }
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
        // The buzz the instant you tap and a small, soft burst around the button, then the
        // done screen. No gold star (Emily, Dec 18, last test).
        guard !progress.isDone(ref) else { onDone(); return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        guard let stamp else { progress.markDone(ref); onDone(); return }
        guard !stamp.wrappedValue else { return }   // one tap counts once
        stamp.wrappedValue = true
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.8))
            progress.markDone(ref)
            onDone()
            stamp.wrappedValue = false
        }
    }
}

/// Lets Mark it done press the gold star onto the card above it.
private struct TaskStampKey: EnvironmentKey {
    static let defaultValue: Binding<Bool>? = nil
}

extension EnvironmentValues {
    var taskStamp: Binding<Bool>? {
        get { self[TaskStampKey.self] }
        set { self[TaskStampKey.self] = newValue }
    }
}

/// The perfect gold star from the gold stars page, pressed onto a finished card.
struct CardGoldStar: View {
    var body: some View {
        // No white edge and no tilt (Emily, Dec 18); the card keeps its own color.
        StarShape()
            .fill(StickerView.foil)
            .overlay(StarShape().fill(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0)],
                                                     startPoint: .topLeading, endPoint: .center)))
            .frame(width: 64, height: 64)
            .shadow(color: .black.opacity(0.16), radius: 3, y: 2)
            .accessibilityHidden(true)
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
