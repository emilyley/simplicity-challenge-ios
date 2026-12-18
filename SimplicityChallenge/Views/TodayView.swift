import StoreKit
import SwiftUI

struct TodayView: View {
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: 0) {
            ScallopHeader(date: progress.today)
            content
        }
        .background(Color.white)
    }

    @ViewBuilder
    private var content: some View {
        if progress.data.isPaused {
            Screen { PausedCard() }
        } else if !subscriptions.isSubscribed && progress.doneCount == 0 {
            // Day 1 is free: a real task before any payment (screen 4).
            FirstTask()
        } else if !subscriptions.isSubscribed {
            Screen { LockedCard() }
        } else if let ref = progress.currentRef {
            TodayTask(ref: ref)
        } else if progress.isSkipped(progress.lastHandledRef) {
            Screen { SkippedToday(ref: progress.lastHandledRef) }
        } else {
            Screen { DoneToday(finished: progress.lastHandledRef) }
        }
    }
}

/// A plain screen under the header: 34 pt below the scallop, 20 pt margins, scrolls only if
/// it can't fit (it always fits a regular iPhone).
struct Screen<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            content
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 22)   // the same as My Tasks, Bonuses and Me, so nothing jumps (Emily, Dec 18)
                .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
    }
}

/// Label row: "The Simplicity Challenge" and the gold streak pill.
struct TodayLabelRow: View {
    // Kept for call sites; every tab now wears the same header (Emily, Dec 17).
    var label = "The Simplicity Challenge"
    var labelColor = Palette.french

    var body: some View { TabHeader(title: "Today") }
}

extension ContentLibrary {
    /// The calendar label as shown over the task: "Simplicity Challenge" reads
    /// "The Simplicity Challenge" (approved board).
    /// Emily, Dec 9: always "The Simplicity Challenge" over a daily task (never the sheet's
    /// section name, like "The Original Simplicity Challenge · Day 1"). Only a challenge pack
    /// day shows its own name.
    func displayLabel(_ ref: TaskRef) -> String {
        // A round day says which round you're in: "Car Reset Bonus Round" (Emily, Dec 17).
        if case .challenge = ref { return "\(label(ref)) Bonus Round" }
        let l = label(ref)
        return challenge(forLabel: l) != nil ? l : "The Simplicity Challenge"
    }

    /// Over the big caps title on the card: "Day 1 of 365", or the round's name ("Holiday Prep").
    /// Bonus Rounds never show a day count (Emily, Dec 16).
    func cardLabel(_ ref: TaskRef) -> String {
        switch ref {
        case .dated:
            let cal = Calendar.current
            let date = ref.date ?? Date()
            let n = cal.ordinality(of: .day, in: .year, for: date) ?? 1
            let total = cal.range(of: .day, in: .year, for: date)?.count ?? 365
            return "Day \(n) of \(total)"
        case .challenge(let id, _):
            return challenge(id)?.name ?? "Bonus Round"
        }
    }
}

/// The task layout shared by Today, the free first task, past days and challenge days:
/// the label row, the card filling the space, the buttons, then the product strip pinned
/// above the tab bar. Falls back to scrolling only if a task can't fit.
struct TaskScreen<Top: View>: View {
    let ref: TaskRef
    let color: Color
    var showSave = true
    var showUpgrade = true
    /// 12 pt clear below the scallop bumps (they hang 10 pt), the same 12 pt as between the
    /// label row and the card (Emily, Dec 15: equal spacing, as on the Screen Map).
    var topPadding: CGFloat = 22
    var onSaveInstead: (() -> Void)? = nil
    var onDone: () -> Void = {}
    @ViewBuilder let top: Top
    @Environment(ContentLibrary.self) private var library
    @State private var stamping = false

    var body: some View {
        let task = library.task(ref)
        // One even column, as on the Screen Map (Emily, Dec 15): label row, card, buttons and
        // the product strip right under them, 12 pt apart. The card grows into any spare height
        // so the product strip sits right on the tab bar with no white gap. Scrolling is a last resort
        // (bigger iPhone text sizes).
        ViewThatFits(in: .vertical) {
            column(task, cardHeight: 352)
            column(task, cardHeight: 320)
            column(task, cardHeight: 290)
            column(task, cardHeight: 262)
            ScrollView { column(task, cardHeight: 352) }
                .scrollIndicators(.hidden)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    /// Bonus Round tasks never show a product (Emily, Dec 17); only the 365 do.
    private var upgradeShown: Bool {
        if case .challenge = ref { return false }
        return showUpgrade
    }

    private func column(_ task: TaskItem, cardHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            top
            TaskCard(task: task, color: color, dayLabel: library.cardLabel(ref), height: cardHeight, grows: true,
                     bonus: { if case .challenge = ref { return true }; return false }(),
                     roundArt: { if case .challenge(let id, let day) = ref { return "RoundArt-\(id)-\(day)" }; return nil }())
                .overlay(alignment: .bottomTrailing) {
                    EmptyView()
                }
                .walkAnchor(.card)
            TaskButtons(ref: ref, color: color, showSave: showSave, onSaveInstead: onSaveInstead, onDone: onDone)
                .environment(\.taskStamp, $stamping)
                .walkAnchor(.buttons)
            if upgradeShown, let upgrade = task.upgrade {
                UpgradeRow(upgrade: upgrade, color: color)
                    .padding(.horizontal, -Metrics.margin)
            }
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.top, topPadding)
        // The product strip sits right on the tab bar (Emily, Dec 15); the card takes the spare height.
        .padding(.bottom, upgradeShown && task.upgrade != nil ? 0 : 12)
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

/// Today's task (screen 7): the one for today's date.
struct TodayTask: View {
    let ref: TaskRef
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        TaskScreen(ref: ref, color: library.color(ref)) {
            TodayLabelRow(label: ref == progress.todayRef ? library.displayLabel(ref) : "Tomorrow's task, early",
                          labelColor: library.labelColor(ref))
        }
    }
}

/// Day 1, before any payment (screen 4): the free first task in medium pink, on the Today tab.
/// Mark it done shows the calm "Day one, done" card; the free week opens only from its button.
struct FirstTask: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router

    var body: some View {
        let ref = progress.firstTaskRef
        TaskScreen(ref: ref, color: Palette.firstTask, showSave: false,
                   // No paywall on top of the moment (Brady's review, Emily Dec 18): Today shows
                   // the calm "Day one, done" card with its own Start my free week button.
                   onSaveInstead: {
                       if !progress.isSaved(ref) { progress.toggleSaved(ref) }
                   },
                   onDone: { }) {
            // The same header as every tab (Emily, Dec 18); the card says Day 1.
            TodayLabelRow()
        }
    }
}

/// After today's task (screen 8): a big cheer, then see you tomorrow. Tomorrow stays locked.
struct DoneToday: View {
    let finished: TaskRef
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router
    @State private var showShare = false
    @State private var burst = 0
    /// The confetti plays when the task is done; Close goes to My Tasks (Emily, Dec 18).
    @AppStorage("today.closedDone") private var closedKey = ""
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        let finishedRef = finished
        let wasSaved = !progress.isDone(finishedRef)
        let restKey = finishedRef.key + "@" + DayKey.string(from: progress.today)

        Group {
            if closedKey == restKey && !wasSaved {
                restingView
            } else {
                doneView(finishedRef, wasSaved: wasSaved, restKey: restKey)
            }
        }
        .task(id: finished.key) { await askForRatingIfDue(wasSaved: wasSaved) }
        .sheet(isPresented: $showShare) {
            ShareStorySheet(ref: finishedRef)
        }
        .sensoryFeedback(.success, trigger: burst)
    }

    private func doneView(_ finishedRef: TaskRef, wasSaved: Bool, restKey: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            TodayLabelRow(label: library.displayLabel(progress.todayRef), labelColor: library.labelColor(progress.todayRef))
            VStack(spacing: 12) {
                ZStack {
                    // The confetti plays on the task card; this screen stays calm (Emily, Dec 18).
                    Circle()
                        .fill(Palette.brand)
                        .frame(width: 56, height: 56)
                        .overlay {
                            if wasSaved {
                                SquareBookmark().fill(.white).frame(width: 16, height: 21)   // sharp corners (Emily, Dec 9)
                            } else {
                                Image(systemName: "checkmark").font(.system(size: 24, weight: .bold)).foregroundStyle(.white)
                            }
                        }
                }
                .padding(.top, 6)
                .padding(.bottom, 10)
                Text(wasSaved ? "Saved for later." : "Done!")
                    .font(Typeface.display(Metrics.heroTitle))
                    .foregroundStyle(Palette.navy)
                Text(wasSaved ? "It's waiting in My Tasks." : "See you tomorrow.")
                    .font(Typeface.body(16))
                    .foregroundStyle(Palette.inkSoft)
                    .padding(.top, -6)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 14)
            .padding(.bottom, 6)
            .zIndex(1)      // confetti falls over the buttons, not behind them

            // Bold and easy to spot, not lost in a stack of buttons (Emily, Dec 18).
            BonusPromptCard()

            HStack(spacing: 10) {
                if !wasSaved {
                    Button { showShare = true } label: { Label("Share", systemImage: "camera") }
                        .buttonStyle(OutlineButtonStyle(tall: true))
                }
                Button("My Tasks") { router.tab = .myTasks }
                    .buttonStyle(OutlineButtonStyle(tall: true))
            }

            if !wasSaved {
                // Close takes you somewhere: My Tasks. Today rests behind it (Emily, Dec 18, last test).
                Button("Close") {
                    closedKey = restKey
                    router.tab = .myTasks
                }
                .buttonStyle(PrimaryButtonStyle())
            }

            Button("Undo") {
                withAnimation {
                    if wasSaved { progress.toggleSaved(finishedRef) } else { progress.undo(finishedRef) }
                }
            }
            .buttonStyle(TextLinkStyle())
            .frame(maxWidth: .infinity)
        }
    }

    /// After Close: calm until tomorrow.
    private var restingView: some View {
        VStack(alignment: .leading, spacing: 14) {
            TodayLabelRow()
            VStack(alignment: .leading, spacing: 8) {
                Text("Done for today.")
                    .font(Typeface.display(30))
                    .foregroundStyle(Palette.navy)
                Text("Nice work. See you tomorrow.")
                    .font(Typeface.body(16))
                    .foregroundStyle(Palette.inkSoft)
            }
            .padding(.top, 10)
            TomorrowLine()
            BonusPromptCard()
                .padding(.top, 4)
            // Close stays, in navy, and takes you to My Tasks (Emily, Dec 18).
            Button("Close") { router.tab = .myTasks }
                .buttonStyle(PrimaryButtonStyle())
        }
    }

    /// Apple's rating prompt the first time a member reaches a 7-day streak, on the done
    /// moment. At most once per app version; never on a fresh install (needs 7 days of use).
    private func askForRatingIfDue(wasSaved: Bool) async {
        guard !wasSaved, progress.streak >= 7 else { return }
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1"
        let key = "ratingAskedForVersion"
        guard UserDefaults.standard.string(forKey: key) != version else { return }
        try? await Task.sleep(for: .seconds(1.8))   // let the confetti land first
        UserDefaults.standard.set(version, forKey: key)
        requestReview()
    }
}

/// After "Not now" on the free week (screen 5b). Calm, no pop-ups.
struct LockedCard: View {
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppRouter.self) private var router
    @Environment(ProgressStore.self) private var progress
    @State private var cheer = false

    /// Confetti only on the day the first task was done; later opens stay calm (screen 5b).
    private var justFinished: Bool {
        guard let when = progress.data.done[progress.firstTaskRef.key] else { return false }
        return Calendar.current.isDate(when, inSameDayAs: progress.now)
    }

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                // The celebration plays first, on its own (Dec 18).
                if justFinished { ConfettiBurst().frame(width: 200, height: 120) }
                Circle()
                    .fill(Palette.firstTask)
                    .frame(width: 44, height: 44)
                    .overlay(Image(systemName: "checkmark").font(.system(size: 20, weight: .bold)).foregroundStyle(.white))
            }
            .sensoryFeedback(.success, trigger: cheer)
            .onAppear { if justFinished { cheer = true } }
            Eyebrow("Day one, done", color: Palette.goldInk)
            Text("Your next task is ready when you are.".noWidow)
                .font(Typeface.display(Metrics.heroTitle))
                .foregroundStyle(Palette.navy)
                .multilineTextAlignment(.center)
            Text("Start your free week to unlock a new\u{00A0}15-\u{2060}minute task every day.")
                .font(Typeface.body(15))
                .foregroundStyle(Palette.inkSoft)
                .multilineTextAlignment(.center)
            Button("Start my free week") { router.showPaywall = true }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 4)
            Text("\(AppConfig.freeTrialDays) days free, then \(subscriptions.price(for: .annual)) a year")
                .font(Typeface.body(12))
                .foregroundStyle(Palette.gray)
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 30)
        .frame(maxWidth: .infinity)
        .overlay(Rectangle().strokeBorder(Palette.rule, lineWidth: 1))
    }
}

/// While paused (screen 17): navy stripe top, pause icon and button. The task is hidden.
struct PausedCard: View {
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        VStack(spacing: 0) {
            Stripes(color: Palette.brand).frame(height: 5)
            VStack(spacing: 14) {
                Circle()
                    .fill(Palette.brand)
                    .frame(width: 56, height: 56)
                    .overlay(Image(systemName: "pause.fill").font(.system(size: 22, weight: .bold)).foregroundStyle(.white))
                Eyebrow("Your challenge is paused", color: Palette.goldInk)
                    .padding(.top, 4)
                Text("Back whenever you are.")
                    .font(Typeface.display(Metrics.heroTitle))
                    .foregroundStyle(Palette.navy)
                    .multilineTextAlignment(.center)
                Text(detail.noWidow)
                    .font(Typeface.body(15))
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.center)
                Button("Pick back up") { withAnimation { progress.resume() } }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 4)
            }
            .padding(.horizontal, 26)
            .padding(.top, 24)
            .padding(.bottom, 30)
        }
        .frame(maxWidth: .infinity)
        .background(Palette.brand.tint(0.10))
        .stripeSnapped()
    }

    private var detail: String {
        if let until = progress.data.pausedUntil {
            let day = until.formatted(.dateTime.weekday(.wide))
            return "Reminders are off until \(day). Every task is waiting in My Tasks."
        }
        return "Reminders are off until you're back. Every task is waiting in My Tasks."
    }
}

/// A bookmark with square corners (the SF Symbol's are rounded).
struct SquareBookmark: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY - r.width * 0.42))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}


/// Today after "Skip this one" (Emily, Dec 18): calm, no confetti, streak safe.
struct SkippedToday: View {
    let ref: TaskRef
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            TodayLabelRow()
            VStack(alignment: .leading, spacing: 8) {
                Text("See you tomorrow.")
                    .font(Typeface.display(30))
                    .foregroundStyle(Palette.navy)
                Text("That one's off your list. Your streak is safe.".noWidow)
                    .font(Typeface.body(16))
                    .foregroundStyle(Palette.inkSoft)
            }
            .padding(.top, 10)
            TomorrowLine()
            // A skip can still end in a win (Emily, Dec 18).
            Button {
                router.openChallengeID = "sprint"
                router.tab = .challenges
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "bookmark.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(Palette.brand)
                        .frame(width: 34, height: 34)
                    Text("Need a quick win?\nTry the 1-Hour Sprint")
                        .font(Typeface.label(12))
                        .tracking(1.7)
                        .textCase(.uppercase)
                        .foregroundStyle(Palette.navy)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.navy)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Palette.navyTint, in: RoundedRectangle(cornerRadius: 4))
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Palette.brand, lineWidth: 1.5))
            }
            .buttonStyle(.plain)
            Button("Undo") { progress.unskip(ref) }
                .buttonStyle(TextLinkStyle())
            Spacer(minLength: 0)
        }
    }
}


/// "Want more? Try a Bonus Round" (Emily, Dec 18): its own card with a sticker and an arrow.
struct BonusPromptCard: View {
    @Environment(AppRouter.self) private var router
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress

    /// One round to suggest (Emily, Dec 18, option A): the seasonal round during its month,
    /// otherwise a different anytime round each day.
    private var pick: Challenge? {
        if let c = library.challenges.first(where: { $0.isInSeason(on: progress.today) }) { return c }
        let anytime = library.challenges.filter { $0.anytime }
        guard !anytime.isEmpty else { return library.challenges.first }
        let n = Calendar.current.ordinality(of: .day, in: .year, for: progress.today) ?? 0
        return anytime[n % anytime.count]
    }

    var body: some View {
        if let c = pick {
            Button {
                router.openChallengeID = c.id
                router.tab = .challenges
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Want more?")
                            .font(Typeface.figtree(9.5, weight: .bold))
                            .tracking(1.7)
                            .textCase(.uppercase)
                            .opacity(0.9)
                        Text(c.name.uppercased())
                            .font(Typeface.figtree(17, weight: .bold))
                            .tracking(0.8)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        if let line = BonusTile.feeling[c.id] {
                            Text(line)
                                .font(Typeface.figtree(12.5, weight: .italic))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 15, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.top, 20)
                .padding(.bottom, 14)
                .background(c.color)
                .overlay(alignment: .top) { EqualStripes(color: .white.opacity(0.55)).frame(height: 6) }
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Want more? \(c.name)")
        }
    }
}
