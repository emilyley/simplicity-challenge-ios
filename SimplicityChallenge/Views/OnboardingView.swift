import SwiftUI

/// First launch: Welcome (screen 2), an optional first name (for "Hi, Emily" on Me), an
/// optional email for Simplified news, then the reminder time (screen 3).
struct OnboardingView: View {
    @State private var step = 0

    var body: some View {
        ZStack {
            switch step {
            case 0:
                WelcomeStep { withAnimation(.easeInOut) { step = 1 } }
                    .transition(.move(edge: .leading))
            case 1:
                NameStep(back: { withAnimation(.easeInOut) { step = 0 } }) { withAnimation(.easeInOut) { step = 2 } }
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
            case 2:
                EmailStep(back: { withAnimation(.easeInOut) { step = 1 } }) { withAnimation(.easeInOut) { step = 3 } }
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
            default:
                ReminderStep { withAnimation(.easeInOut) { step = 2 } }
                    .transition(.move(edge: .trailing))
            }
        }
    }
}

private struct WelcomeStep: View {
    var next: () -> Void

    var body: some View {
        // Full-screen navy Welcome (Emily picked it, Dec 9).
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            SimplifiedLogo(white: true, height: 40)
            GoldPill(text: "Viral on Instagram for 10 years")
                .padding(.top, 28)
            ChallengeTitle(size: 44, color: .white)
                .padding(.top, 26)
            HStack(spacing: 0) {
                PromiseStat(value: "365", label: "New tasks\na year")
                StatDivider()
                PromiseStat(value: "15", label: "Minutes\nor less")
                StatDivider()
                PromiseStat(value: "$0", label: "Ever\nrequired")
            }
            .padding(.top, 34)
            Button("Let's go", action: next)
                .buttonStyle(PrimaryButtonStyle(fill: .white, ink: HappyStripe.all[0]))
                .padding(.top, 44)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(HappyStripe.all[0].ignoresSafeArea())
        .preferredColorScheme(.dark)       // light status bar on the navy
    }
}

/// One stat on the navy Welcome: light Butler number, gold caps on two lines.
private struct PromiseStat: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(Typeface.display(34))
                .foregroundStyle(.white)
            Text(label.uppercased())
                .font(Typeface.label(9.5))
                .tracking(9.5 * 0.18)
                .foregroundStyle(Color(hex: 0xD9B860))
                .multilineTextAlignment(.center)
                .lineSpacing(1)
                .fixedSize()
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

private struct StatDivider: View {
    var body: some View {
        Rectangle().fill(.white.opacity(0.25)).frame(width: 1, height: 64)
    }
}

/// Optional first name, so Me can say "Hi, Emily". Skip is fine ("Hi, friend").
private struct NameStep: View {
    var back: () -> Void
    var next: () -> Void
    @Environment(ProgressStore.self) private var progress
    @State private var name = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 18) {
                Eyebrow("Nice to meet you", color: Palette.gold)
                Text("What should we call you?")
                    .font(Typeface.display(Metrics.heroTitle))
                    .foregroundStyle(Palette.navy)
                    .multilineTextAlignment(.center)
                Text("Just your first name, if you like.")
                    .font(Typeface.body(15))
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 42)
            .padding(.bottom, 30)
            .frame(maxWidth: .infinity)
            .overlay(alignment: .topLeading) {
                BackCircleButton(action: back).padding(.leading, Metrics.margin - 4).padding(.top, 2)
            }
            .background(Palette.sky.ignoresSafeArea(edges: .top))
            .scallopedBottom(Palette.sky)

            TextField("First name", text: $name)
                .font(Typeface.display(28))
                .foregroundStyle(Palette.navy)
                .multilineTextAlignment(.center)
                .textContentType(.givenName)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.continue)
                .focused($focused)
                .onSubmit(save)
                .padding(.vertical, 10)
                .overlay(alignment: .bottom) { Rectangle().fill(Palette.carolina).frame(height: 1.5) }
                .padding(.horizontal, Metrics.margin + 20)
                .padding(.top, 50)

            Spacer(minLength: 20)

            VStack(spacing: Metrics.buttonGap) {
                Button("Continue", action: save)
                    .buttonStyle(PrimaryButtonStyle())
                Button("Skip") { focused = false; next() }
                    .buttonStyle(OutlineButtonStyle())
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.bottom, 24)
        }
        .background(Color.white)
        .onAppear { name = progress.data.firstName ?? "" }
    }

    private func save() {
        let trimmed = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(30))
        progress.update { $0.firstName = trimmed.isEmpty ? nil : trimmed }
        focused = false
        next()
    }
}

/// Optional email for Simplified news + launch perks (Emily, Dec 9). "Not now" is fine.
private struct EmailStep: View {
    var back: () -> Void
    var next: () -> Void
    @State private var email = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 18) {
                Eyebrow("Stay in the loop", color: Palette.gold)
                Text("Get Simplified news + launch perks")
                    .font(Typeface.display(Metrics.heroTitle))
                    .foregroundStyle(Palette.navy)
                    .multilineTextAlignment(.center)
                Text("New products, sales and first dibs. Unsubscribe anytime.".noWidow)
                    .font(Typeface.body(15))
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 42)
            .padding(.bottom, 30)
            .frame(maxWidth: .infinity)
            .overlay(alignment: .topLeading) {
                BackCircleButton(action: back).padding(.leading, Metrics.margin - 4).padding(.top, 2)
            }
            .background(Palette.sky.ignoresSafeArea(edges: .top))
            .scallopedBottom(Palette.sky)

            TextField("Email", text: $email)
                .font(Typeface.display(24))
                .foregroundStyle(Palette.navy)
                .multilineTextAlignment(.center)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.continue)
                .focused($focused)
                .onSubmit(save)
                .padding(.vertical, 10)
                .overlay(alignment: .bottom) { Rectangle().fill(Palette.carolina).frame(height: 1.5) }
                .padding(.horizontal, Metrics.margin + 20)
                .padding(.top, 50)

            Spacer(minLength: 20)

            VStack(spacing: Metrics.buttonGap) {
                Button("Sign me up", action: save)
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(!NewsSignup.isValid(email))
                    .opacity(NewsSignup.isValid(email) ? 1 : 0.5)
                Button("Not now") { focused = false; next() }
                    .buttonStyle(OutlineButtonStyle())
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.bottom, 24)
        }
        .background(Color.white)
    }

    private func save() {
        guard NewsSignup.isValid(email) else { return }
        NewsSignup.subscribe(email)
        focused = false
        next()
    }
}

private struct ReminderStep: View {
    var back: () -> Void
    @Environment(ProgressStore.self) private var progress
    @State private var time = Calendar.current.date(
        from: DateComponents(hour: AppConfig.defaultReminderHour, minute: AppConfig.defaultReminderMinute)
    ) ?? Date()

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 18) {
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
            .overlay(alignment: .topLeading) {
                BackCircleButton(action: back).padding(.leading, Metrics.margin - 4).padding(.top, 2)
            }
            .background(Palette.sky.ignoresSafeArea(edges: .top))
            .scallopedBottom(Palette.sky)

            DatePicker("Reminder time", selection: $time, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel)
                .labelsHidden()
                .padding(.top, 64)      // clear of the scallop, so it shows (Emily, Dec 9)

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
