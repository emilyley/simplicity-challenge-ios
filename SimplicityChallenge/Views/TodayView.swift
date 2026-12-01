import SwiftUI

struct TodayView: View {
    @Environment(TaskLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        let entry = library.calendar.entry(for: progress.today)
        ScrollView {
            VStack(spacing: 0) {
                header(entry)
                if progress.data.isPaused {
                    PausedCard()
                        .padding(.horizontal, 20)
                        .padding(.top, 36)
                } else {
                    content(entry)
                        .padding(.horizontal, 20)
                        .padding(.top, 30)
                }
            }
            .padding(.bottom, 32)
        }
        .background(Color.white)
        .scrollIndicators(.hidden)
    }

    /// Sky-blue masthead with the big Simplified logo, like the site.
    private func header(_ entry: DayEntry) -> some View {
        VStack(spacing: 10) {
            SimplifiedLogo(height: 34)
            Eyebrow(progress.today.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()), color: Palette.inkSoft, size: 10)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 14)
        .padding(.bottom, 20)
        .background(Palette.sky)
        .scallopedBottom(Palette.sky, radius: 12)
    }

    @ViewBuilder
    private func content(_ entry: DayEntry) -> some View {
        let done = progress.isDone(entry)
        let streak = progress.streak(asOf: progress.today)
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Eyebrow(library.calendar.headline(for: entry))
                Spacer()
                StreakPill(entry: entry, streak: streak)
            }

            TaskCard(entry: entry)
            TaskActions(entry: entry)

            if !done {
                GraceNote(streak: streak, streaksOn: progress.data.streaksOn)
            }

            TomorrowRow(entry: library.calendar.entry(for: progress.today, offsetDays: 1))
                .padding(.top, 6)
        }
    }
}

struct StreakPill: View {
    let entry: DayEntry
    let streak: Int
    @Environment(TaskLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        Group {
            if progress.data.streaksOn {
                HStack(spacing: 5) {
                    Image(systemName: "heart.fill").font(.system(size: 9))
                    Text("\(streak) day streak".uppercased())
                        .contentTransition(.numericText())
                }
                .foregroundStyle(Palette.doneDeep)
            } else {
                let count = progress.doneEntries(in: library.calendar.seasonEntries(containing: progress.today)).count
                Text("\(count) done this season".uppercased())
                    .foregroundStyle(Palette.navy)
            }
        }
        .font(Typeface.label(10))
        .tracking(1)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(progress.data.streaksOn ? Palette.doneSoft : Palette.sky))
        .animation(.spring, value: streak)
    }
}

struct GraceNote: View {
    let streak: Int
    let streaksOn: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if streaksOn && streak > 0 {
                Text("Finish today to make it \(streak + 1) in a row!")
                    .font(Typeface.body(15, medium: true))
                    .foregroundStyle(Palette.navy)
            }
            Text("Not today? That's okay. It'll wait for you in My Days.")
                .font(Typeface.body(14))
                .foregroundStyle(Palette.inkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Palette.sky, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct TomorrowRow: View {
    let entry: DayEntry

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Eyebrow("Tomorrow", size: 10)
                Text(entry.task.title)
                    .font(Typeface.body(15))
                    .foregroundStyle(Palette.navy)
            }
            Spacer()
            Image(systemName: "lock.fill")
                .font(.system(size: 12))
                .foregroundStyle(Palette.gray)
                .frame(width: 30, height: 30)
                .background(Palette.paper, in: Circle())
        }
        .padding(16)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.rule, lineWidth: 1))
    }
}

struct PausedCard: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(spacing: 16) {
            Text("on a little break")
                .font(Typeface.hand(28))
                .foregroundStyle(Palette.cobalt)
                .rotationEffect(.degrees(-3))
            Eyebrow("Your challenge is paused", color: Palette.gold)
            Text("Back whenever you are.")
                .font(Typeface.display(34))
                .foregroundStyle(Palette.navy)
                .multilineTextAlignment(.center)
            Text(untilText)
                .font(Typeface.body(16))
                .foregroundStyle(Palette.inkSoft)
                .multilineTextAlignment(.center)
            Button("Pick back up") {
                progress.resume()
                router.sheet = .welcomeBack
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.top, 8)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Palette.sky, in: RoundedRectangle(cornerRadius: 4))
    }

    private var untilText: String {
        if let until = progress.data.pausedUntil {
            return "Reminders are off until \(until.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())). Every task is waiting in My Days."
        }
        return "Reminders are off. Every task is waiting in My Days, and nothing is lost."
    }
}
