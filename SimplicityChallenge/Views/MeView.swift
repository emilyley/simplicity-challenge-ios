import SwiftUI
import StoreKit

struct MeView: View {
    @Environment(TaskLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppRouter.self) private var router
    @State private var showManage = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow("Your challenge")
                    Text("Me")
                        .font(Typeface.display(40))
                        .foregroundStyle(Palette.navy)
                }

                SettingsGroup {
                    SettingsRow(title: "Membership", value: subscriptions.activePlanName ?? "Not active")
                    reminderRow
                    toggleRow(
                        title: "Show my streak",
                        subtitle: "Counts days in a row you finish a task. Paused days never break it.",
                        isOn: binding(\.streaksOn)
                    )
                    Button {
                        if progress.data.isPaused { progress.resume(); router.sheet = .welcomeBack }
                        else { router.sheet = .pause }
                    } label: {
                        SettingsRow(title: progress.data.isPaused ? "Resume my challenge" : "Pause my challenge",
                                    value: progress.data.isPaused ? "Paused" : "Anytime")
                    }
                    .buttonStyle(.plain)
                    ShareLink(item: AppConfig.shareURL,
                              message: Text("Join me in The Simplicity Challenge® from @simplified: one 15-minute task a day.")) {
                        SettingsRow(title: "Invite a friend", value: "Share")
                    }
                    .buttonStyle(.plain)
                }

                SettingsGroup {
                    Button { showManage = true } label: {
                        SettingsRow(title: "Manage membership", value: "›")
                    }
                    .buttonStyle(.plain)
                    .disabled(subscriptions.isPreviewMode)
                    Button { Task { await subscriptions.restore() } } label: {
                        SettingsRow(title: "Restore purchases", value: "")
                    }
                    .buttonStyle(.plain)
                    Link(destination: AppConfig.instagramURL) { SettingsRow(title: "Follow @simplified", value: "›") }
                    Link(destination: AppConfig.termsURL) { SettingsRow(title: "Terms of use", value: "›") }
                    Link(destination: AppConfig.privacyURL) { SettingsRow(title: "Privacy policy", value: "›") }
                }

                #if DEBUG
                PreviewTools()
                #endif

                VStack(spacing: 8) {
                    SimplifiedLogo(height: 28)
                    Text("The Simplicity Challenge® · © 2026 Simplified")
                        .font(Typeface.body(12))
                        .foregroundStyle(Palette.gray)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 10)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 32)
        }
        .background(Palette.sky)
        .manageSubscriptionsSheet(isPresented: $showManage)
    }

    private var reminderRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            toggleRow(title: "Daily reminder", subtitle: "A nudge with that day's task.", isOn: Binding(
                get: { progress.data.remindersOn },
                set: { on in
                    progress.update { $0.remindersOn = on }
                    if on { Task { _ = await ReminderScheduler.requestPermission() } }
                }
            ))
            if progress.data.remindersOn {
                DatePicker("Time", selection: reminderTime, displayedComponents: .hourAndMinute)
                    .font(Typeface.body(16))
                    .foregroundStyle(Palette.navy)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            }
        }
    }

    private var reminderTime: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(from: DateComponents(hour: progress.data.reminderHour, minute: progress.data.reminderMinute)) ?? Date()
            },
            set: { date in
                let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                progress.update {
                    $0.reminderHour = c.hour ?? 7
                    $0.reminderMinute = c.minute ?? 30
                }
            }
        )
    }

    private func binding(_ keyPath: WritableKeyPath<ProgressData, Bool>) -> Binding<Bool> {
        Binding(get: { progress.data[keyPath: keyPath] }, set: { v in progress.update { $0[keyPath: keyPath] = v } })
    }

    private func toggleRow(title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Typeface.body(16, medium: true)).foregroundStyle(Palette.navy)
                Text(subtitle).font(Typeface.body(13)).foregroundStyle(Palette.gray)
            }
        }
        .tint(Palette.cobalt)
        .padding(16)
    }
}

struct SettingsGroup<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { subviews in
                ForEach(Array(subviews.enumerated()), id: \.offset) { index, subview in
                    subview
                    if index < subviews.count - 1 {
                        Rectangle().fill(Palette.rule).frame(height: 1).padding(.leading, 16)
                    }
                }
            }
        }
        .background(.white, in: RoundedRectangle(cornerRadius: 4))
    }
}

struct SettingsRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title).font(Typeface.body(16, medium: true)).foregroundStyle(Palette.navy)
            Spacer()
            Text(value).font(Typeface.body(15)).foregroundStyle(Palette.gray)
        }
        .padding(16)
        .contentShape(Rectangle())
    }
}

#if DEBUG
/// Only in test builds from Xcode: jump around the calendar and replay big moments.
struct PreviewTools: View {
    @Environment(TaskLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppRouter.self) private var router

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Eyebrow("Preview tools · test builds only", color: Palette.gold)
            SettingsGroup {
                Stepper(value: Binding(
                    get: { progress.data.previewDayOffset },
                    set: { v in progress.update { $0.previewDayOffset = v } }
                ), in: -400...400) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Pretend today is").font(Typeface.body(16, medium: true)).foregroundStyle(Palette.navy)
                        Text(progress.today.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().year()))
                            .font(Typeface.body(13)).foregroundStyle(Palette.gray)
                    }
                }
                .padding(16)
                HStack(spacing: 8) {
                    ForEach([("−30", -30), ("−7", -7), ("Today", 0), ("+7", 7), ("+30", 30)], id: \.0) { label, delta in
                        Button(label) {
                            progress.update { $0.previewDayOffset = delta == 0 ? 0 : $0.previewDayOffset + delta }
                        }
                        .font(Typeface.label(11))
                        .buttonStyle(.bordered)
                    }
                }
                .padding(12)
                Button { router.sheet = .welcomeBack } label: { SettingsRow(title: "Show welcome back", value: "›") }
                    .buttonStyle(.plain)
                Button { router.sheet = .seasonFinale(library.calendar.season(for: progress.today)) } label: {
                    SettingsRow(title: "Show season celebration", value: "›")
                }
                .buttonStyle(.plain)
                Button { router.showPaywallPreview = true } label: { SettingsRow(title: "Show paywall", value: "›") }
                    .buttonStyle(.plain)
                Button { progress.update { $0.hasOnboarded = false } } label: { SettingsRow(title: "Replay onboarding", value: "›") }
                    .buttonStyle(.plain)
                Button {
                    progress.resetAll()
                    subscriptions.signOutOfPreview()
                } label: {
                    SettingsRow(title: "Reset everything", value: "Clears progress")
                }
                .buttonStyle(.plain)
            }
        }
    }
}
#endif
