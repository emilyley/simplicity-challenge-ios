import SwiftUI

/// First launch: Welcome (screen 2), then the reminder time (screen 3).
struct OnboardingView: View {
    @State private var step = 0

    var body: some View {
        ZStack {
            if step == 0 {
                WelcomeStep { withAnimation(.easeInOut) { step = 1 } }
                    .transition(.move(edge: .leading))
            } else {
                ReminderStep()
                    .transition(.move(edge: .trailing))
            }
        }
    }
}

private struct WelcomeStep: View {
    var next: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 24) {
                SimplifiedLogo(height: 44)
                HairlineLabel(text: "Viral on Instagram for 10 years")
                ChallengeTitle(size: 44)
                Text("Declutter in 15 minutes a day.")
                    .font(Typeface.display(22))
                    .foregroundStyle(Palette.navy)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 22)
            .padding(.bottom, 34)
            .frame(maxWidth: .infinity)
            .background(Palette.sky.ignoresSafeArea(edges: .top))
            .scallopedBottom(Palette.sky)

            VStack(spacing: 10) {
                PromiseTile(value: "1", label: "Task a day", note: "just one", edge: DayColor.color(for: 0))
                PromiseTile(value: "15", label: "Minutes", note: "or less", edge: DayColor.color(for: 1))
                PromiseTile(value: "$0", label: "Required", note: "really.", edge: DayColor.color(for: 2))
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 54)

            Button("Let's go", action: next)
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 28)
            Spacer(minLength: 0)
        }
        .background(Color.white)
    }
}

/// White card with a thin edge in a daily color: "1 · TASK A DAY · just one".
/// Each piece is centered by what you see (the numbers' height, the capitals, the
/// handwriting's small letters), not by the font's line box. Butler's line box sits
/// high, so plain centering left the numbers looking high in the row.
private struct PromiseTile: View {
    let value: String
    let label: String
    let note: String
    let edge: Color

    var body: some View {
        HStack(spacing: 0) {
            // Ratios from the font files: where the middle of what you see sits, as a share of
            // the distance from the top of the line to the baseline (works at any text size).
            Text(value)
                .font(Typeface.display(42))
                .foregroundStyle(Palette.navy)
                .alignmentGuide(VerticalAlignment.center) { $0[.firstTextBaseline] * 0.521 }  // Butler: numbers 0.704 em, ascent 0.735
                .frame(width: 92, alignment: .leading)
            Eyebrow(label, color: Palette.navy, size: 12)
                .alignmentGuide(VerticalAlignment.center) { $0[.firstTextBaseline] * 0.667 }  // Brandon: caps 0.70 em, ascent 1.05
            Spacer()
            Text(note)
                .font(Typeface.hand(24))
                .foregroundStyle(Palette.cobalt)
                .alignmentGuide(VerticalAlignment.center) { $0[.firstTextBaseline] * 0.77 }   // Caveat: small letters 0.40 em, ascent 0.96
        }
        .padding(.leading, 20)
        .padding(.trailing, 16)
        .frame(height: 56)
        .background(.white)
        .overlay(alignment: .leading) { Rectangle().fill(edge).frame(width: 4) }
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Palette.rule, lineWidth: 1))
    }
}

private struct ReminderStep: View {
    @Environment(ProgressStore.self) private var progress
    @State private var time = Calendar.current.date(
        from: DateComponents(hour: AppConfig.defaultReminderHour, minute: AppConfig.defaultReminderMinute)
    ) ?? Date()

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 18) {
                Text("we'll keep it quick")
                    .font(Typeface.hand(28))
                    .foregroundStyle(Palette.cobalt)
                    .rotationEffect(.degrees(-2))
                Eyebrow("A nudge at your time", color: Palette.gold)
                Text("When should today's task land?")
                    .font(Typeface.display(Metrics.heroTitle))
                    .foregroundStyle(Palette.navy)
                    .multilineTextAlignment(.center)
                Text("Before coffee, at lunch or after bedtime.\nYou can change it anytime.")
                    .font(Typeface.body(15))
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 42)
            .padding(.bottom, 30)
            .frame(maxWidth: .infinity)
            .background(Palette.sky.ignoresSafeArea(edges: .top))
            .scallopedBottom(Palette.sky)

            DatePicker("Reminder time", selection: $time, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .padding(.top, 50)

            Spacer(minLength: 20)

            VStack(spacing: Metrics.buttonGap) {
                Button("Turn on reminders") {
                    Task {
                        let allowed = await ReminderScheduler.requestPermission()
                        finish(remindersOn: allowed)
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                Button("Maybe later") { finish(remindersOn: false) }
                    .buttonStyle(OutlineButtonStyle())
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.bottom, 24)
        }
        .background(Color.white)
    }

    private func finish(remindersOn: Bool) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: time)
        progress.update { d in
            d.reminderHour = c.hour ?? AppConfig.defaultReminderHour
            d.reminderMinute = c.minute ?? AppConfig.defaultReminderMinute
            d.remindersOn = remindersOn
            d.hasOnboarded = true
        }
    }
}
