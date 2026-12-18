import SwiftUI

/// My Tasks, home on every open (screens 3c and 10, Emily Dec 12): the week strip, today's task
/// on top as a big card in the day color, a line that tomorrow unlocks at midnight, then
/// Saved for later and Done in navy. On the very first open, three lines on how it works.
struct MyTasksView: View {
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppRouter.self) private var router

    @State private var headerCollapsed = false

    var body: some View {
        let open = openRefs
        let done = doneRefs
        // The blue scallop with the logo and date tops every tab, for continuity (Emily, Dec 17).
        // The logo says "Simplified", so the small eyebrow moved out; the streak sits by the title.
        VStack(spacing: 0) {
        ScallopHeader(date: progress.today, collapsed: headerCollapsed)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                TabHeader(title: "My tasks", onStreakTap: { if progress.streak == 0 { router.tab = .today } })

                WeekStrip()

                WeekRecapCard()

                if let hero = heroRef {
                    // Once today's task is checked off, the big card goes away; the task lives
                    // only in Done, at the top (Emily, Dec 16: "I moved you out of there").
                    if !hero.done {
                        TodayHeroCard(ref: hero.ref, color: hero.color, eyebrow: hero.eyebrow, isDone: false) {
                            router.tab = .today
                        }
                    }
                    if !progress.data.isPaused {
                        TomorrowLine()
                    }
                }

                if open.isEmpty && done.isEmpty {
                    HowItWorks()
                        .padding(.top, 6)
                }
                if !open.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Eyebrow("Saved for later")
                        ForEach(open) { ref in
                            TitleRow(ref: ref, done: false) { router.sheet = .task(ref) }
                        }
                    }
                    .padding(.top, 6)
                }
                if !done.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Eyebrow("Done")
                        ForEach(done) { ref in
                            TitleRow(ref: ref, done: true) { router.sheet = .task(ref) }
                        }
                    }
                    .padding(.top, 6)
                }
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 22)   // same space under the scallop as Today (Emily, Dec 17)
            .padding(.bottom, 32)
        }
        .collapsesHeader($headerCollapsed)
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        }
        .background(Color.white)
    }

    /// The card on top: the free first task for new members, otherwise today's task.
    private var heroRef: (ref: TaskRef, color: Color, eyebrow: String, done: Bool)? {
        if progress.data.isPaused { return nil }
        if !subscriptions.isSubscribed {
            guard progress.doneCount == 0 else { return nil }
            return (progress.firstTaskRef, Palette.firstTask, "First task, on us", false)   // short so it clears the New today tag at 12 pt
        }
        let ref = progress.todayRef
        let eyebrow = "Today · " + progress.today.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        if progress.isSkipped(ref) { return nil }   // skipped: it just goes away (Emily, Dec 18)
        return (ref, library.color(ref), eyebrow, progress.isDone(ref))
    }

    /// Not done: saved tasks plus past days that were skipped, oldest first. Today's task
    /// lives on Today, so it only shows here once saved.
    private var openRefs: [TaskRef] {
        let skipped = progress.pastRefs.filter { ref in
            guard let date = ref.date else { return false }
            return date < progress.today && !progress.isDone(ref) && !progress.isSkipped(ref)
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

    /// Everything checked off, oldest first (by when it was done), except today's task, which
    /// sits at the top once it's done, since its card is gone (Emily, Dec 16).
    private var doneRefs: [TaskRef] {
        let all = progress.data.done
            .sorted { $0.value < $1.value }
            .compactMap { ProgressStore.ref(from: $0.key) }
        guard let today = heroRef?.ref, let i = all.firstIndex(where: { $0.key == today.key }) else { return all }
        var list = all
        list.insert(list.remove(at: i), at: 0)
        return list
    }
}

/// Done and Saved for later tiles: a light Carolina wash, square corners, Brandon label.
struct StatTile: View {
    let value: Int
    let label: String

    var body: some View {
        VStack(spacing: 2) {   // number close to its label (Emily, Dec 9)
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

/// A My Tasks row: a check box on the left (open circle in the day's color for saved, navy
/// check for done; tap it to check or un-check), the title, then a chevron (Dec 9).
struct TitleRow: View {
    let ref: TaskRef
    let done: Bool
    var action: () -> Void
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        HStack(spacing: 0) {
            Button {
                withAnimation { if done { progress.undo(ref) } else { progress.markDone(ref) } }
            } label: {
                // Open circle or check in the task's own day color (a round task: its round's color),
                // so My Tasks reads like a little rainbow (Emily, Dec 17).
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 21, weight: done ? .regular : .light))
                    .foregroundStyle(library.color(ref))
                    .padding(.leading, 4)
                    .frame(width: 40, height: 42, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(done ? "Done. Tap to mark as not done." : "Not done. Tap to mark done.")

            Button(action: action) {
                HStack(spacing: 12) {
                    HStack(spacing: 7) {
                        Text(library.task(ref).title)
                            .font(Typeface.body(15))
                            .foregroundStyle(Palette.navy)
                            .lineLimit(1)
                        // A Bonus Round task: just our little flag in the round's color, after
                        // the title so every title stays left-aligned (Emily, Dec 15).
                        if case .challenge(let id, _) = ref, let round = library.challenge(id) {
                            Image(systemName: "bookmark.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(round.color)
                                .accessibilityLabel("\(round.name) bonus round")
                        }
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.gray)
                }
                .frame(minHeight: 42)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.rule).frame(height: 1) }
    }
}

/// A challenge day row (screen 13): "01" in the pack's color, the title, "Day 1 · 15 min",
/// then a check in the pack's color once done, or a chevron.
struct TaskRow: View {
    let ref: TaskRef
    var number: Int? = nil
    var done: Bool? = nil
    /// Small gray line under the title; nil = title only (challenge days, Dec 9).
    var detail: String? = nil
    var verticalPadding: CGFloat = 6.5
    /// Bonus Round lists: an empty circle checks the task off right from the list, no need
    /// to open it (Laura, Dec 18). Nil keeps the chevron.
    var onCheck: (() -> Void)? = nil
    var action: () -> Void
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        let task = library.task(ref)
        let color = library.color(ref)
        Button(action: action) {
            HStack(spacing: 14) {
                // Day numbers in Figtree Bold like the cards (Emily, Dec 15). Numbers and title are
                // centered on their cap height, so they sit midway between the rules.
                Text(numberText)
                    .font(Typeface.figtree(18, weight: .bold))   // a touch larger (Emily, Dec 15)
                    .tracking(1)
                    .foregroundStyle(color)
                    .monospacedDigit()
                    .frame(width: 34, alignment: .leading)
                    .alignmentGuide(VerticalAlignment.center) { d in
                        d[.firstTextBaseline] - (UIFont(name: "Figtree-Bold", size: 18)?.capHeight ?? 12.6) / 2
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title)
                        .font(Typeface.body(15))
                        .foregroundStyle(Palette.navy)
                        .lineLimit(1)
                    if let detail {
                        Text("\(detail) · \(task.minutes) min")
                            .font(Typeface.body(12))
                            .foregroundStyle(Palette.gray)
                    }
                }
                .alignmentGuide(VerticalAlignment.center) { d in
                    detail == nil
                        ? d[.firstTextBaseline] - (UIFont(name: "HelveticaNeue", size: 15)?.capHeight ?? 10.5) / 2
                        : d[VerticalAlignment.center]
                }
                Spacer(minLength: 8)
                if done ?? progress.isDone(ref) {
                    // Tap the check to un-check it (Dec 9).
                    Button { withAnimation { progress.undo(ref) } } label: {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(color)
                            .frame(width: 44, height: 36)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, -11)
                    .accessibilityLabel("Done. Tap to mark as not done.")
                } else if let onCheck {
                    Button {
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        withAnimation { onCheck() }
                    } label: {
                        Image(systemName: "circle")
                            .font(.system(size: 22, weight: .regular))
                            .foregroundStyle(color.opacity(0.55))
                            .frame(width: 44, height: 36)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, -11)
                    .accessibilityLabel("Mark it done")
                } else {
                    // Same box as the check, so done and not-done rows are the same height (Dec 9).
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.gray)
                        .frame(width: 44, height: 36, alignment: .trailing)
                }
            }
            .padding(.vertical, verticalPadding)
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

/// Today's task on My Tasks (screens 3c, 10; restyled Dec 15): the full day color, thin
/// Figtree caps for the date and "15 min · $0", the title in Figtree Bold caps, and a white
/// "Let's do it" with navy words (pops on every day color). Date, title, time and button sit an
/// equal 16 pt apart; the white "New today" tag doesn't push the title down.
struct TodayHeroCard: View {
    let ref: TaskRef
    let color: Color
    let eyebrow: String
    var isDone = false
    var open: () -> Void
    @Environment(ContentLibrary.self) private var library
    @State private var width: CGFloat = 330

    var body: some View {
        let task = library.task(ref)
        let title = BoldTitle.layout(task, in: CGSize(width: width - 36, height: 110),
                                     largest: BoldTitle.heroLargest, stack: false)
        VStack(spacing: 0) {
            Stripes(color: .white.opacity(0.55), line: TaskCard.stripeLine, gap: TaskCard.stripeLine).frame(height: 7)
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 10) {
                    CardSmallCaps(text: eyebrow)
                        .lineLimit(1)
                        .layoutPriority(1)
                    Spacer(minLength: 0)
                }
                .frame(height: CardSmallCaps.size)
                .overlay(alignment: .trailing) {
                    if !isDone {
                        Text("NEW TODAY")
                            .font(.custom("BrandonGrotesque-Bold", size: 9.5))
                            .tracking(9.5 * 0.16)
                            .foregroundStyle(color)
                            .fixedSize()
                            .padding(.horizontal, 9)
                            .padding(.vertical, 7)
                            // Solid white with the day color: obvious, and gold stays for things you earn (Emily, Dec 18).
                            .background(.white, in: RoundedRectangle(cornerRadius: Metrics.pillRadius))
                    }
                }
                BoldTitle.view(title)
                CardSmallCaps(text: task.metaLine)
                if isDone {
                    // Done: no button, just a quiet check so it reads as finished (Emily, Dec 15).
                    // The card still opens the task when tapped.
                    HStack(spacing: 10) {
                        ZStack {
                            Circle().fill(.white)
                            Image(systemName: "checkmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(color)
                        }
                        .frame(width: 26, height: 26)
                        Text("DONE TODAY")
                            .font(.custom("BrandonGrotesque-Bold", size: 13))
                            .tracking(2.6)
                            .foregroundStyle(.white)
                    }
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .overlay(RoundedRectangle(cornerRadius: Metrics.buttonRadius).strokeBorder(.white.opacity(0.6), lineWidth: 1.5))
                } else {
                    Button("Let's do it", action: open)
                        .buttonStyle(PrimaryButtonStyle(fill: .white, ink: Palette.brand))
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 18)
            .padding(.bottom, 30)   // the 22pt corner peel sits clear below the button (Dec 15)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color)
        .overlay(alignment: .bottomTrailing) { Peel(card: color, color: .black) }
        .stripeSnapped(line: TaskCard.stripeLine, gap: TaskCard.stripeLine)
        // No drop shadow: flat like a post-it, same as the Today card (Emily, Dec 15).
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .contentShape(Rectangle())
        .onTapGesture(perform: open)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// Sunday to Saturday: navy dots with a check for days with a task done, a ring for today.
struct WeekStrip: View {
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        let cal = Calendar.current
        let today = progress.today
        let weekday = cal.component(.weekday, from: today)   // 1 = Sunday
        let sunday = cal.date(byAdding: .day, value: 1 - weekday, to: today) ?? today
        let doneDays = Set(progress.data.done.values.map { cal.startOfDay(for: $0) })
        let letters = ["S", "M", "T", "W", "T", "F", "S"]
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { i in
                let day = cal.date(byAdding: .day, value: i, to: sunday) ?? today
                let isToday = day == today
                let done = doneDays.contains(day)
                VStack(spacing: 7) {
                    Text(letters[i])
                        .font(.custom("BrandonGrotesque-Bold", size: 10))
                        .tracking(1)
                        .foregroundStyle(isToday ? Palette.brand : Palette.french)
                    ZStack {
                        if done {
                            Circle().fill(Palette.brand)
                            Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(.white)
                        } else {
                            Circle().strokeBorder(isToday ? Palette.brand : Color(hex: 0xD5DCE6), lineWidth: isToday ? 2 : 1.5)
                        }
                    }
                    .frame(width: 24, height: 24)
                    // The date under each day, like a planner week (Dec 18).
                    Text("\(cal.component(.day, from: day))")
                        .font(Typeface.figtree(12, weight: isToday ? .bold : .regular))
                        .monospacedDigit()
                        .foregroundStyle(isToday ? Palette.brand : Palette.french)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(day.formatted(.dateTime.weekday(.wide)) + (done ? ", done" : ""))
            }
        }
    }
}

/// "Tomorrow's task unlocks at midnight." Soft gray words in a very light gray box:
/// no outline, no shadow, unassuming (Emily, Dec 15).
struct TomorrowLine: View {
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "lock")
                .font(.system(size: 14))
            Text("Tomorrow's task unlocks at midnight.")
                .font(Typeface.body(14))
        }
        .foregroundStyle(Palette.gray)   // soft gray, 5:1 on white
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(hex: 0xF4F6F9))   // very light gray fill, no outline, no shadow (Emily, Dec 15)
    }
}

/// First open only: three quiet lines on how it works (screen 3c).
struct HowItWorks: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Eyebrow("How it works", color: Palette.french)
            line(1, "A new task lands here every morning.")
            line(2, "Each one takes 15 minutes or less.")
            line(3, "None of them ask you to buy a thing.")
        }
    }

    private func line(_ n: Int, _ text: String) -> some View {
        HStack(spacing: 14) {
            Text("\(n)")
                .font(.custom("BrandonGrotesque-Bold", size: 12))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(Palette.brand, in: Circle())
            Text(text)
                .font(Typeface.body(15.5))
                .foregroundStyle(Palette.navy)
        }
    }
}


/// Sunday recap (Emily, Dec 18): what you got done this week, ready to share.
struct WeekRecapCard: View {
    @Environment(ProgressStore.self) private var progress

    private var count: Int {
        let cal = Calendar.current
        let today = cal.startOfDay(for: progress.today)
        guard let start = cal.date(byAdding: .day, value: -6, to: today) else { return 0 }
        return progress.data.done.values.filter { $0 >= start }.count
    }

    var body: some View {
        let n = count
        if Calendar.current.component(.weekday, from: progress.today) == 1, n > 0 {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your week")
                        .font(Typeface.label(12))
                        .tracking(1.7)
                        .textCase(.uppercase)
                        .foregroundStyle(Palette.goldInk)
                    Text("\(n) \(n == 1 ? "task" : "tasks") done this week. Look at you\u{00A0}go.")
                        .font(Typeface.body(15))
                        .foregroundStyle(Palette.navy)
                }
                Spacer(minLength: 0)
                ShareLink(item: "I finished \(n) Simplicity Challenge \(n == 1 ? "task" : "tasks") this week. 15 minutes a day.") {
                    Text("Share")
                        .font(Typeface.label(12))
                        .tracking(1.7)
                        .textCase(.uppercase)
                        .foregroundStyle(Palette.navy)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Palette.brand, lineWidth: 1.5))
                }
            }
            .padding(14)
            .background(Palette.navyTint, in: RoundedRectangle(cornerRadius: 4))
        }
    }
}
