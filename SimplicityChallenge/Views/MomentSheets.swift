import SwiftUI

struct PauseSheet: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 14) {
            Eyebrow("Pause my challenge", color: Palette.gold)
            Text("How long do you need?")
                .font(Typeface.display(30))
                .foregroundStyle(Palette.navy)
            Text("Reminders stop and your tasks wait right where you left them. Your streak is safe.")
                .font(Typeface.body(15))
                .foregroundStyle(Palette.inkSoft)
                .multilineTextAlignment(.center)
            VStack(spacing: 10) {
                option("One week", days: 7)
                option("One month", days: 30)
                option("Until I'm ready", days: nil)
            }
            .padding(.top, 6)
        }
        .padding(24)
        .padding(.top, 10)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
    }

    private func option(_ title: String, days: Int?) -> some View {
        Button {
            progress.pause(days: days)
            router.tab = .today
            dismiss()
        } label: {
            HStack {
                Text(title).font(Typeface.body(16, medium: true)).foregroundStyle(Palette.navy)
                Spacer()
                Text(backText(days)).font(Typeface.body(14)).foregroundStyle(Palette.gray)
            }
            .padding(16)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.skyMid, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func backText(_ days: Int?) -> String {
        guard let days, let date = Calendar.current.date(byAdding: .day, value: days, to: Date()) else { return "No date" }
        return "Back \(date.formatted(.dateTime.month(.abbreviated).day()))"
    }
}

struct WelcomeBackSheet: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let saved = progress.savedKeys.count
        VStack(spacing: 14) {
            Text("missed you!")
                .font(Typeface.hand(30))
                .foregroundStyle(Palette.cobalt)
                .rotationEffect(.degrees(-4))
            Eyebrow("So good to see you", color: Palette.gold)
            Text("Welcome back.")
                .font(Typeface.display(38))
                .foregroundStyle(Palette.navy)
            Text("No catching up required. Today's task is ready and takes 15 minutes or less\(saved > 0 ? ", plus \(saved) saved in My Days" : ""). Let's go.")
                .font(Typeface.body(16))
                .foregroundStyle(Palette.inkSoft)
                .multilineTextAlignment(.center)
            Button("See today's task") {
                router.tab = .today
                dismiss()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.top, 8)
        }
        .padding(26)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.sky)
    }
}

struct SeasonFinaleSheet: View {
    let season: Season
    @Environment(TaskLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let entries = library.calendar.seasonEntries(containing: progress.today)
        let done = progress.doneEntries(in: entries)
        let minutes = done.reduce(0) { $0 + $1.task.minutes }
        ScrollView {
            VStack(spacing: 16) {
                Image("Pineapple")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 64)
                    .accessibilityHidden(true)
                Eyebrow("\(season.name) · \(season.theme)", color: Palette.gold)
                Text("\(season.name), done and dusted.")
                    .font(Typeface.display(38))
                    .foregroundStyle(Palette.navy)
                    .multilineTextAlignment(.center)
                Text("Look at everything you checked off. Your home is lighter for it, one drawer at a time.")
                    .font(Typeface.body(16))
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.center)
                HStack(spacing: 10) {
                    StatTile(value: "\(done.count)", label: "Tasks done", fill: Palette.doneSoft)
                    StatTile(value: "\(minutes)", label: "Minutes", fill: Palette.carolina)
                }
                .padding(.vertical, 6)
                Text("Next up: \(season.next.name), \(season.next.theme.lowercased()).")
                    .font(Typeface.hand(26))
                    .foregroundStyle(Palette.cobalt)
                ShareLink(item: AppConfig.shareURL,
                          message: Text("I finished \(season.name) in The Simplicity Challenge® from @simplified: \(done.count) things done in \(minutes) minutes.")) {
                    Text("Share my season")
                }
                .buttonStyle(PrimaryButtonStyle())
                Button("Close") { dismiss() }
                    .buttonStyle(OutlineButtonStyle())
            }
            .padding(26)
            .padding(.top, 12)
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
    }
}
