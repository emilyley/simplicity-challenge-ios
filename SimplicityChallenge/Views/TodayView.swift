import SwiftUI

struct TodayView: View {
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: 0) {
            ScallopHeader(date: progress.today)
            ScrollView {
                content
                    .padding(.horizontal, Metrics.margin)
                    .padding(.top, 16)
                    .padding(.bottom, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
        }
        .background(Color.white)
    }

    @ViewBuilder
    private var content: some View {
        if progress.data.isPaused {
            PausedCard()
        } else if !subscriptions.isSubscribed {
            LockedCard()
        } else if let ref = progress.currentRef {
            TodayTask(ref: ref)
        } else {
            DoneToday(finished: progress.lastHandledRef)
        }
    }
}

/// Label row: the day's label from the calendar ("Simplicity Challenge", "Spring Cleaning · Day 3")
/// and the streak pill.
struct TodayLabelRow: View {
    var label = "Simplicity Challenge"
    var labelColor = Palette.french
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        HStack {
            Eyebrow(label, color: labelColor)
            Spacer()
            if progress.data.streaksOn {
                StreakPill(days: progress.streak)
            }
        }
    }
}

/// Today's task (screen 7): the one for today's date.
struct TodayTask: View {
    let ref: TaskRef
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router

    var body: some View {
        let task = library.task(ref)
        let color = library.color(ref)
        VStack(alignment: .leading, spacing: 12) {
            TodayLabelRow(label: ref == progress.todayRef ? library.label(ref) : "Tomorrow's task, early",
                          labelColor: library.labelColor(ref))
            if let challenge = progress.activeChallenge(in: library) {
                ChallengeLine(challenge: challenge, nextDay: progress.nextDay(in: challenge)) {
                    router.sheet = .challenge(challenge.id)
                }
            }
            TaskCard(task: task, color: color)
            TaskButtons(ref: ref, color: color) {}
                .padding(.top, 2)   // 4 pt moved to the gap under the chips
            if let upgrade = task.upgrade {
                UpgradeRow(upgrade: upgrade)
                    .padding(.top, 4)
            }
        }
    }
}

/// Day 1, before any payment (screen 4). No tabs yet.
struct FirstTaskView: View {
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router

    var body: some View {
        let ref = progress.firstTaskRef
        let color = library.color(ref)
        VStack(spacing: 0) {
            ScallopHeader(date: progress.today)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Eyebrow("Your first task is on us")
                        Spacer()
                        StreakPill(days: 0)
                    }
                    .padding(.bottom, 6)   // room under "Start your streak" (Emily, Dec 8)
                    TaskCard(task: library.task(ref), color: color)
                    TaskButtons(ref: ref, color: color, showSave: false) {
                        router.showPaywall = true
                    }
                    .padding(.top, 6)
                }
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 26)   // room under the scallop (Emily, Dec 8)
                .padding(.bottom, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(Color.white)
    }
}

/// After today's task (screen 8): a big cheer. If working ahead is switched on,
/// tomorrow's task is offered, never forced.
struct DoneToday: View {
    let finished: TaskRef
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @AppStorage("today.later") private var laterDay = ""
    @State private var showShare = false

    var body: some View {
        let finishedRef = finished
        let finishedTask = library.task(finishedRef)
        let wasSaved = !progress.isDone(finishedRef)

        VStack(alignment: .leading, spacing: 12) {
            TodayLabelRow(label: library.label(progress.todayRef), labelColor: library.labelColor(progress.todayRef))
            VStack(spacing: 10) {
                ZStack {
                    Confetti().frame(width: 150, height: 96)
                    Circle()
                        .fill(library.color(finishedRef))
                        .frame(width: 56, height: 56)
                        .overlay(Image(systemName: "checkmark").font(.system(size: 24, weight: .bold)).foregroundStyle(.white))
                }
                Text(wasSaved ? "Saved for later." : "Look at you go.")
                    .font(Typeface.display(Metrics.heroTitle))
                    .foregroundStyle(Palette.navy)
                Text(wasSaved ? "\(finishedTask.title) is waiting in My Tasks." : "\(finishedTask.title), done in 15 minutes or less.")
                    .font(Typeface.body(15))
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)

            if let nextRef = progress.upNextRef, laterDay != DayKey.string(from: progress.today) {
                let next = library.task(nextRef)
                let nextColor = library.color(nextRef)
                VStack(alignment: .leading, spacing: 8) {
                    Eyebrow("On a roll? Up next", color: Palette.gold)
                    Text(next.title)
                        .font(Typeface.display(24))
                        .foregroundStyle(Palette.navy)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(next.minutes) min · $0")
                        .font(Typeface.body(14))
                        .foregroundStyle(Palette.inkSoft)
                    HStack(spacing: Metrics.buttonGap) {
                        Button("Do it now") { withAnimation { progress.doItNow() } }
                            .buttonStyle(SmallFilledButtonStyle(fill: nextColor))
                        Button("Tomorrow") { withAnimation { laterDay = DayKey.string(from: progress.today) } }
                            .buttonStyle(OutlineButtonStyle())
                    }
                    .padding(.top, 6)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.sky)
                .overlay(alignment: .top) { Stripes(color: nextColor).frame(height: 6) }
                .scallopedBottom(Palette.sky)
                .padding(.bottom, 10)
            }

            if !wasSaved {
                Button {
                    showShare = true
                } label: {
                    Label("Share to Stories", systemImage: "camera")
                }
                .buttonStyle(OutlineButtonStyle())
                .padding(.top, 6)
            }

            Button("Undo") {
                withAnimation {
                    if wasSaved { progress.toggleSaved(finishedRef) } else { progress.undo(finishedRef) }
                }
            }
            .font(Typeface.label(11))
            .tracking(2)
            .foregroundStyle(Palette.gray)
            .frame(maxWidth: .infinity)
        }
        .sheet(isPresented: $showShare) {
            ShareStorySheet(ref: finishedRef)
        }
    }
}

/// After "Not now" on the free week (screen 5b). Calm, no pop-ups.
struct LockedCard: View {
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: 14) {
            Circle()
                .fill(Palette.done)
                .frame(width: 44, height: 44)
                .overlay(Image(systemName: "checkmark").font(.system(size: 20, weight: .bold)).foregroundStyle(.white))
            Eyebrow("Day one, done", color: Palette.gold)
            Text("Your next task is ready when you are.")
                .font(Typeface.display(Metrics.heroTitle))
                .foregroundStyle(Palette.navy)
                .multilineTextAlignment(.center)
            Text("Start your free week to unlock a new 15-minute task every day.")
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
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.rule, lineWidth: 1))
        .padding(.top, 18)
    }
}

/// While paused (screen 17). The task is hidden.
struct PausedCard: View {
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        VStack(spacing: 14) {
            Text("on a little break")
                .font(Typeface.hand(26))
                .foregroundStyle(Palette.cobalt)
                .rotationEffect(.degrees(-2))
            Eyebrow("Your challenge is paused", color: Palette.gold)
            Text("Back whenever you are.")
                .font(Typeface.display(Metrics.heroTitle))
                .foregroundStyle(Palette.navy)
                .multilineTextAlignment(.center)
            Text(detail)
                .font(Typeface.body(15))
                .foregroundStyle(Palette.inkSoft)
                .multilineTextAlignment(.center)
            Button("Pick back up") { withAnimation { progress.resume() } }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 4)
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 30)
        .frame(maxWidth: .infinity)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.rule, lineWidth: 1))
        .padding(.top, 18)
    }

    private var detail: String {
        if let until = progress.data.pausedUntil {
            let day = until.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
            return "Reminders are off until \(day). Every task is waiting in My Tasks."
        }
        return "Reminders are off until you're back. Every task is waiting in My Tasks."
    }
}
