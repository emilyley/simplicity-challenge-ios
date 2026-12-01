import SwiftUI

/// Two quick screens on first launch: what this is, then pick a reminder time.
struct OnboardingView: View {
    @Environment(ProgressStore.self) private var progress
    @State private var page = 0
    @State private var time = Calendar.current.date(
        from: DateComponents(hour: AppConfig.defaultReminderHour, minute: AppConfig.defaultReminderMinute)) ?? Date()

    var body: some View {
        ZStack {
            Palette.sky.ignoresSafeArea()
            if page == 0 { welcome.transition(.opacity) } else { reminder.transition(.opacity) }
        }
        .animation(.easeInOut, value: page)
    }

    private var welcome: some View {
        ScrollView {
            VStack(spacing: 22) {
                SimplifiedLogo(height: 44)
                    .padding(.top, 20)
                ViralBadge()
                ChallengeTitle(size: 46)
                    .padding(.horizontal, 8)
                Text("Declutter in 15 minutes a day.")
                    .font(Typeface.display(22))
                    .foregroundStyle(Palette.navy)

                VStack(spacing: 10) {
                    BigNumber(value: "1", label: "Task a day", note: "just one!", fill: Palette.carolina)
                    BigNumber(value: "15", label: "Minutes", note: "or less", fill: Palette.skyMid)
                    BigNumber(value: "$0", label: "Required", note: "really.", fill: .white)
                }

                Button("Let's go") { page = 1 }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 6)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 30)
        }
    }

    private var reminder: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("we'll keep it quick")
                .font(Typeface.hand(28))
                .foregroundStyle(Palette.cobalt)
                .rotationEffect(.degrees(-3))
            Eyebrow("A nudge at your time", color: Palette.gold)
            Text("When should today's task land?")
                .font(Typeface.display(34))
                .foregroundStyle(Palette.navy)
                .multilineTextAlignment(.center)
            Text("Before coffee, at lunch or after bedtime. You can change it anytime.")
                .font(Typeface.body(16))
                .foregroundStyle(Palette.inkSoft)
                .multilineTextAlignment(.center)
            DatePicker("Reminder time", selection: $time, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .frame(maxHeight: 180)
                .background(.white, in: RoundedRectangle(cornerRadius: 4))
            Spacer()
            Button("Turn on reminders") {
                Task {
                    let granted = await ReminderScheduler.requestPermission()
                    finish(remindersOn: granted)
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            Button("Maybe later") { finish(remindersOn: false) }
                .buttonStyle(OutlineButtonStyle())
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 24)
    }

    private func finish(remindersOn: Bool) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: time)
        progress.update {
            $0.reminderHour = c.hour ?? AppConfig.defaultReminderHour
            $0.reminderMinute = c.minute ?? AppConfig.defaultReminderMinute
            $0.remindersOn = remindersOn
            $0.hasOnboarded = true
            $0.lastOpened = Date()
        }
    }
}

/// The 1 / 15 / $0 cards from the site, with a handwritten note.
struct BigNumber: View {
    let value: String
    let label: String
    let note: String
    let fill: Color

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            Text(value)
                .font(Typeface.display(54))
                .foregroundStyle(Palette.navy)
                .frame(minWidth: 70, alignment: .leading)
            Eyebrow(label, color: Palette.navy, size: 12)
            Spacer()
            Text(note)
                .font(Typeface.hand(24))
                .foregroundStyle(Palette.cobalt)
                .rotationEffect(.degrees(4))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(fill, in: RoundedRectangle(cornerRadius: 4))
    }
}
