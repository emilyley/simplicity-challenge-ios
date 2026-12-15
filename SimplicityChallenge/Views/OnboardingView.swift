import SwiftUI

/// First launch (Emily, Dec 12): Welcome (screen 2), then the reminder time (screen 3), then
/// My Tasks with the free first task on top. The email ask comes later, after the free week.
/// The first name is set in Settings ("Hi, Emily" on Me).
struct OnboardingView: View {
    @State private var step = 0

    var body: some View {
        ZStack {
            switch step {
            case 0:
                WelcomeStep { withAnimation(.easeInOut) { step = 1 } }
                    .transition(.move(edge: .leading))
            default:
                ReminderStep { withAnimation(.easeInOut) { step = 0 } }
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
                // A very small ® at the top right of the wordmark (Emily, Dec 15),
                // tucked in as tight to the D as Challenge's ® is to its "e":
                // ® cap top on the letters' cap top, ~1.5 pt right of the D.
                // The SVG artwork spans x 23–497 and y 39.5–100 of its 520 × 139.67 box.
                .overlay(alignment: .topLeading) {
                    let s: CGFloat = 40 / 139.67
                    Text("®")
                        .font(.system(size: 7, weight: .regular))
                        .foregroundStyle(.white)
                        .fixedSize()
                        .alignmentGuide(.top) { d in
                            d[.firstTextBaseline] - UIFont.systemFont(ofSize: 7).capHeight
                        }
                        .offset(x: 497 * s + 1.5, y: 39.5 * s)
                        .accessibilityHidden(true)
                }
            GoldPill(text: "Viral on Instagram for 10 years")
                .padding(.top, 28)
            ChallengeTitle(size: 44, color: .white)
                .padding(.top, 26)
            HStack(spacing: 0) {
                PromiseStat(value: "365", label: "New tasks\na year")
                StatDivider()
                PromiseStat(value: "15", label: "Minutes\nor less")
                StatDivider()
                PromiseStat(value: "$0", label: "Daily tasks\nrequire")  // bonus rounds may cost a little (Dec 15)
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
                Eyebrow("Nice to meet you", color: Palette.goldInk)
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

/// The email ask, right after the first task and the free week (screen 3b·2, Emily Dec 12):
/// a navy envelope with a gold pineapple seal, "Let's be friends." Asked once.
struct EmailSignupView: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 14) {
            Envelope()
                .frame(width: 150, height: 104)
                .padding(.top, 64)
            Eyebrow("Optional, but fun", color: Palette.goldInk)
                .padding(.top, 6)
            Text("Let's be\u{00A0}friends.")
                .font(Typeface.display(34))
                .foregroundStyle(Palette.navy)
                .multilineTextAlignment(.center)
            Text("Be the first to hear about new planners,\nsales and product launches.")   // break per Emily, Dec 15
                .font(Typeface.body(16))
                .foregroundStyle(Palette.inkSoft)
                .multilineTextAlignment(.center)
            TextField("you@email.com", text: $email)
                .font(Typeface.body(16))
                .foregroundStyle(Palette.navy)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($focused)
                .onSubmit(save)
                .padding(.horizontal, 16)
                .padding(.vertical, 15)
                .background(.white)
                .overlay(Rectangle().strokeBorder(Color(hex: 0xC9D3E0), lineWidth: 1.5))
                .padding(.top, 10)
            Spacer(minLength: 12)
            Button("Count me in", action: save)
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!NewsSignup.isValid(email))
                .opacity(NewsSignup.isValid(email) ? 1 : 0.5)
            Button("Not now") { finish() }
                .buttonStyle(OutlineButtonStyle())
            Text("Unsubscribe anytime.")
                .font(Typeface.body(12))
                .foregroundStyle(Palette.gray)
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.bottom, 20)
        .background(Color.white)
        .interactiveDismissDisabled()
    }

    private func save() {
        guard NewsSignup.isValid(email) else { return }
        NewsSignup.subscribe(email)
        finish()
    }

    private func finish() {
        focused = false
        progress.update { $0.askedEmail = true }
        dismiss()
    }
}

/// A navy envelope with a lighter flap and a white seal holding the gold pineapple.
private struct Envelope: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack(alignment: .top) {
                Rectangle().fill(Palette.brand)
                Path { p in
                    p.move(to: .zero)
                    p.addLine(to: CGPoint(x: w / 2, y: h * 0.56))
                    p.addLine(to: CGPoint(x: w, y: 0))
                    p.closeSubpath()
                }
                .fill(Color(hex: 0x1D5A88))
                Circle()
                    .fill(.white)
                    .frame(width: 38, height: 38)
                    .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
                    .overlay { Pineapple(height: 24) }
                    .offset(y: h * 0.56 - 19)
            }
        }
        .accessibilityHidden(true)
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
                Eyebrow("A nudge at your time", color: Palette.goldInk)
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
