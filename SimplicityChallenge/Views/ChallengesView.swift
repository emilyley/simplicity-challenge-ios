import SwiftUI

/// Challenges (screen 12): optional 10-day challenges, each its own little brand.
struct ChallengesView: View {
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Eyebrow("Want more?")
                        Text("Challenges")
                            .font(Typeface.display(Metrics.pageTitle))
                            .foregroundStyle(Palette.navy)
                        Text(AppConfig.challengesOnlyOnTheirDates
                             ? "Ten quick tasks, one theme, built right into the calendar."
                             : "Ten quick tasks, one theme. One a day or a few at once.")
                            .font(Typeface.body(15))
                            .foregroundStyle(Palette.inkSoft)
                    }

                    let inProgress = library.challenges.filter { progress.isStarted($0) && !progress.isComplete($0) }
                    let others = library.challenges.filter { !(progress.isStarted($0) && !progress.isComplete($0)) }

                    if !inProgress.isEmpty {
                        Eyebrow("In progress")
                        ForEach(inProgress) { challenge in
                            NavigationLink(value: challenge.id) { ChallengeCard(challenge: challenge) }
                                .buttonStyle(.plain)
                        }
                    }
                    if !others.isEmpty {
                        Eyebrow(AppConfig.challengesOnlyOnTheirDates ? "On the calendar" : "Start one anytime")
                            .padding(.top, inProgress.isEmpty ? 0 : 4)
                        ForEach(others) { challenge in
                            NavigationLink(value: challenge.id) { ChallengeCard(challenge: challenge) }
                                .buttonStyle(.plain)
                        }
                    }
                    Text("More challenges coming.")
                        .font(Typeface.body(13))
                        .foregroundStyle(Palette.gray)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 4)
                }
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 18)
                .padding(.bottom, 32)
            }
            .background(Color.white)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { id in
                ChallengeDetailView(challengeID: id)
            }
        }
    }
}

/// A challenge card tinted in its own color, with a ribbon in its color on top.
struct ChallengeCard: View {
    let challenge: Challenge
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        let done = progress.doneDays(in: challenge)
        let started = progress.isStarted(challenge)
        let complete = progress.isComplete(challenge)
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(challenge.name)
                    .font(Typeface.display(24))
                    .foregroundStyle(Palette.navy)
                Text(subtitle(done: done, started: started, complete: complete))
                    .font(Typeface.body(13))
                    .foregroundStyle(challenge.ink)
                if started && !complete {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(.white)
                            Capsule().fill(challenge.color)
                                .frame(width: geo.size.width * CGFloat(done) / CGFloat(max(1, challenge.days.count)))
                        }
                    }
                    .frame(height: 4)
                    .padding(.top, 6)
                }
            }
            Spacer()
            Text(complete ? "DONE" : started ? "KEEP GOING" : AppConfig.challengesOnlyOnTheirDates ? progress.startText(challenge).uppercased() : "START")
                .font(Typeface.label(9))
                .tracking(1.6)
                .foregroundStyle(started && !complete ? .white : challenge.ink)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(started && !complete ? challenge.color : .white, in: Capsule())
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
        .padding(.bottom, 14)
        .background(challenge.tint)
        .overlay(alignment: .top) { Stripes(color: challenge.color).frame(height: 6) }
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    private func subtitle(done: Int, started: Bool, complete: Bool) -> String {
        if complete { return "All \(challenge.days.count) done" }
        if AppConfig.challengesOnlyOnTheirDates {
            switch progress.timing(challenge) {
            case .upcoming: return "Starts \(progress.startText(challenge)) · \(challenge.blurb)"
            case .running: return "\(done) of \(challenge.days.count) done"
            case .ended: return "\(done) of \(challenge.days.count) done · back next year"
            }
        }
        if started { return "\(done) of \(challenge.days.count) done" }
        // Its "join everyone" opening date, as a hint only: it can be started any day.
        return progress.timing(challenge) == .upcoming
            ? "Opens \(progress.startText(challenge)) · start anytime"
            : "Open now · \(challenge.blurb)"
    }
}

/// One challenge (screen 13): all 10 days. Anytime mode: all open, any order.
/// Dates mode: each day opens on its date.
struct ChallengeDetailView: View {
    let challengeID: String
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss
    @State private var openDay: TaskRef?
    @State private var showComplete = false

    var body: some View {
        if let challenge = library.challenge(challengeID) {
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    Eyebrow("\(challenge.days.count) days · \(progress.doneDays(in: challenge)) done", color: challenge.ink)
                    Text(challenge.name)
                        .font(Typeface.display(30))
                        .foregroundStyle(Palette.navy)
                    Text("\(challenge.blurb.prefix(1).uppercased() + challenge.blurb.dropFirst()). "
                         + (AppConfig.challengesOnlyOnTheirDates ? "One a day from \(progress.startText(challenge))." : "Any order, any pace."))
                        .font(Typeface.body(15))
                        .foregroundStyle(Palette.inkSoft)
                        .padding(.bottom, 12)
                    ForEach(1...max(1, challenge.days.count), id: \.self) { day in
                        let ref = progress.ref(challenge, day: day)
                        if progress.isOpen(challenge, day: day) {
                            let done = progress.isDone(challenge, day: day)
                            TaskRow(ref: ref, number: day, done: done, detail: done ? "Done" : "Day \(day)") {
                                progress.start(challenge)
                                openDay = ref
                            }
                        } else {
                            LockedDayRow(day: day, color: challenge.ink,
                                         opens: challenge.date(ofDay: day, year: Calendar.current.component(.year, from: progress.today)))
                        }
                    }
                }
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 28)
                .padding(.bottom, 32)
            }
            .background(Color.white)
            .overlay(alignment: .top) { Stripes(color: challenge.color).frame(height: 6).ignoresSafeArea(edges: .top) }
            .sheet(item: $openDay) { ref in
                TaskDetailSheet(ref: ref)
            }
            .onChange(of: progress.isComplete(challenge)) { _, complete in
                let key = progress.celebrationKey(challenge)
                guard complete, !progress.data.celebratedChallenges.contains(key) else { return }
                progress.update { $0.celebratedChallenges.append(key) }
                Task {
                    try? await Task.sleep(for: .milliseconds(600))   // let the task sheet close first
                    showComplete = true
                }
            }
            .sheet(isPresented: $showComplete) {
                ChallengeCompleteSheet(challengeID: challenge.id)
            }
        }
    }
}

/// A challenge day that hasn't reached its date yet (dates mode only).
struct LockedDayRow: View {
    let day: Int
    let color: Color
    let opens: Date

    var body: some View {
        HStack(spacing: 14) {
            Text(String(format: "%02d", day))
                .font(Typeface.display(22))
                .foregroundStyle(color.opacity(0.45))
                .frame(width: 34, alignment: .leading)
            Text("Opens \(opens.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))")
                .font(Typeface.body(15))
                .foregroundStyle(Palette.gray)
            Spacer(minLength: 8)
            Image(systemName: "lock.fill")
                .font(.system(size: 12))
                .foregroundStyle(Palette.carolina)
        }
        .padding(.vertical, 12)
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.rule).frame(height: 1) }
    }
}

/// Finished all 10 (screen 14).
struct ChallengeCompleteSheet: View {
    let challengeID: String
    @Environment(ContentLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        if let challenge = library.challenge(challengeID) {
            let next = library.challenges.drop { $0.id != challenge.id }.dropFirst().first ?? library.challenges.first { $0.id != challenge.id }
            VStack(spacing: 14) {
                ZStack {
                    Confetti().frame(width: 150, height: 96)
                    Pineapple(height: 40)
                }
                Eyebrow("\(challenge.name) · \(challenge.days.count) days", color: challenge.ink)
                Text("\(challenge.name): done!")
                    .font(Typeface.display(Metrics.heroTitle))
                    .foregroundStyle(Palette.navy)
                    .multilineTextAlignment(.center)
                Text("Look at everything you checked off. Your home is lighter for it, one drawer at a time.")
                    .font(Typeface.body(15))
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.center)
                HStack(spacing: 10) {
                    StatTile(value: challenge.days.count, label: "Tasks done")
                    StatTile(value: challenge.totalMinutes, label: "Minutes")
                }
                .padding(.top, 6)
                if let next {
                    Text("Next up: \(next.name)?")
                        .font(Typeface.hand(26))
                        .foregroundStyle(Palette.cobalt)
                }
                ShareLink(item: AppConfig.appStoreURL,
                          message: Text("I just finished \(challenge.name) on The Simplicity Challenge®. Join me!")) {
                    Text("Share my challenge")
                }
                .buttonStyle(PrimaryButtonStyle())
                Button("Close") { dismiss() }
                    .buttonStyle(OutlineButtonStyle())
                (Text("Treat yourself for finishing. ") + Text("Shop Simplified ›").foregroundStyle(Palette.cobalt))
                    .font(Typeface.body(13))
                    .foregroundStyle(Palette.gray)
                    .onTapGesture { openURL(AppConfig.shopURL.appTracked(campaign: "challenge-done")) }
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 36)
            .presentationDragIndicator(.visible)
        }
    }
}
