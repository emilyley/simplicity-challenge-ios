import SwiftUI
import StoreKit

/// Me (screen 15). Fits one screen.
struct MeView: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppRouter.self) private var router
    @State private var showManage = false
    @State private var showRedeem = false
    @State private var isTestBuild = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Eyebrow("Your challenge")
                    Text("Me")
                        .font(Typeface.display(Metrics.pageTitle))
                        .foregroundStyle(Palette.navy)
                }

                SettingsGroup {
                    SettingsRow(title: "Membership", value: subscriptions.activePlanName ?? "Not active")
                    reminderRow
                    Toggle(isOn: Binding(
                        get: { progress.data.streaksOn },
                        set: { v in progress.update { $0.streaksOn = v } }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Show my streak").font(Typeface.body(16, medium: true)).foregroundStyle(Palette.navy)
                            Text("Paused days never break it.").font(Typeface.body(13)).foregroundStyle(Palette.gray)
                        }
                    }
                    .tint(Palette.cobalt)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    Button {
                        if progress.data.isPaused { progress.resume() } else { router.sheet = .pause }
                    } label: {
                        SettingsRow(title: progress.data.isPaused ? "Pick back up" : "Pause my challenge",
                                    value: progress.data.isPaused ? "Paused" : "Anytime")
                    }
                    .buttonStyle(.plain)
                    if NewsPush.isAvailable {
                        Toggle(isOn: Binding(
                            get: { progress.data.newsOn },
                            set: { on in
                                progress.update { $0.newsOn = on }
                                Task {
                                    let subscribed = await NewsPush.set(on)
                                    if on && !subscribed { progress.update { $0.newsOn = false } }
                                }
                            }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Simplified news").font(Typeface.body(16, medium: true)).foregroundStyle(Palette.navy)
                                Text("New challenges and launches. A few a year.").font(Typeface.body(13)).foregroundStyle(Palette.gray)
                            }
                        }
                        .tint(Palette.cobalt)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    } else {
                        SettingsRow(title: "iCloud sync", value: "On ✓")
                    }
                }

                SettingsGroup {
                    Link(destination: AppConfig.supportURL) { SettingsRow(title: "Help", value: "Ask Simplified ›") }
                    Link(destination: AppConfig.shopURL.appTracked(campaign: "me-shop")) { SettingsRow(title: "Shop Simplified", value: "Planners & more ›") }
                    ShareLink(item: AppConfig.appStoreURL,
                              message: Text("Join me on The Simplicity Challenge® from @simplified: one 15-minute task a day.")) {
                        SettingsRow(title: "Invite a friend", value: "Share")
                    }
                    .buttonStyle(.plain)
                    Link(destination: AppConfig.instagramURL) { SettingsRow(title: "Follow @simplified", value: "›") }
                    Button { showManage = true } label: { SettingsRow(title: "Manage membership", value: "›") }
                        .buttonStyle(.plain)
                        .disabled(subscriptions.isPreviewMode)
                }

                // Same footer as the free-week screen: plain words, small dots between.
                HStack(spacing: 6) {
                    Button("Restore") { Task { await subscriptions.restore() } }
                    Text("·")
                    Button("Redeem code") { showRedeem = true }
                        .disabled(subscriptions.isPreviewMode)
                    Text("·")
                    Link("Terms", destination: AppConfig.termsURL)
                    Text("·")
                    Link("Privacy", destination: AppConfig.privacyURL)
                }
                .font(Typeface.body(12))
                .foregroundStyle(Palette.gray)
                .frame(maxWidth: .infinity)

                // Xcode and TestFlight builds only; never in the App Store version.
                if isTestBuild {
                    PreviewTools()
                }
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 18)
            .padding(.bottom, 32)
        }
        .background(Color.white)
        .task { isTestBuild = await BuildInfo.isTestBuild() }
        .offerCodeRedemption(isPresented: $showRedeem) { _ in
            Task { await subscriptions.codeRedeemed() }
        }
        .manageSubscriptionsSheet(isPresented: $showManage)
    }

    private var reminderRow: some View {
        VStack(alignment: .leading, spacing: 0) {
            Toggle(isOn: Binding(
                get: { progress.data.remindersOn },
                set: { on in
                    progress.update { $0.remindersOn = on }
                    if on { Task { _ = await ReminderScheduler.requestPermission() } }
                }
            )) {
                Text("Daily reminder").font(Typeface.body(16, medium: true)).foregroundStyle(Palette.navy)
            }
            .tint(Palette.cobalt)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            if progress.data.remindersOn {
                DatePicker("Time", selection: reminderTime, displayedComponents: .hourAndMinute)
                    .font(Typeface.body(15))
                    .foregroundStyle(Palette.navy)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 10)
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
                    $0.reminderHour = c.hour ?? AppConfig.defaultReminderHour
                    $0.reminderMinute = c.minute ?? AppConfig.defaultReminderMinute
                }
            }
        )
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
        .background(.white, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.rule, lineWidth: 1))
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
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .contentShape(Rectangle())
    }
}

/// Pause (screen 16): half-height sheet.
struct PauseSheet: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 12) {
            Eyebrow("Pause my challenge", color: Palette.gold)
            Text("How long do you need?")
                .font(Typeface.display(30))
                .foregroundStyle(Palette.navy)
            Text("Reminders stop and your tasks wait right where you left them. Your streak is safe.")
                .font(Typeface.body(15))
                .foregroundStyle(Palette.inkSoft)
                .multilineTextAlignment(.center)
                .padding(.bottom, 6)
            option("One week", days: 7)
            option("One month", days: 31)
            option("Until I'm ready", days: nil)
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.top, 30)
        .presentationDragIndicator(.visible)
    }

    private func option(_ title: String, days: Int?) -> some View {
        Button {
            progress.pause(days: days)
            dismiss()
            router.tab = .today
        } label: {
            HStack {
                Text(title).font(Typeface.body(16, medium: true)).foregroundStyle(Palette.navy)
                Spacer()
                Text(days.map { backDate(days: $0) } ?? "No date")
                    .font(Typeface.body(14))
                    .foregroundStyle(Palette.gray)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Palette.rule, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func backDate(days: Int) -> String {
        let date = Calendar.current.date(byAdding: .day, value: days, to: progress.today) ?? progress.today
        return "Back " + date.formatted(.dateTime.month(.abbreviated).day())
    }
}

/// After 3+ days away, or when a pause ends (screen 18). No catching up required.
struct WelcomeBackSheet: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 14) {
            Text("missed you!")
                .font(Typeface.hand(28))
                .foregroundStyle(Palette.cobalt)
                .rotationEffect(.degrees(-2))
            Eyebrow("So good to see you", color: Palette.gold)
            Text("Welcome back.")
                .font(Typeface.display(Metrics.heroTitle))
                .foregroundStyle(Palette.navy)
            Text(message)
                .font(Typeface.body(15))
                .foregroundStyle(Palette.inkSoft)
                .multilineTextAlignment(.center)
            Button("See today's task") {
                router.tab = .today
                dismiss()
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.top, 6)
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.top, 34)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    private var message: String {
        let saved = progress.savedRefs.count
        let extra = saved == 0 ? "" : ", plus \(saved) saved in My Tasks"
        return "No catching up required. Today's task is ready and takes 15 minutes or less\(extra). Let's go."
    }
}

/// Only in test builds (Xcode and TestFlight): jump around in time and replay big moments.
struct PreviewTools: View {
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
                Button { router.sheet = .welcomeBack } label: { SettingsRow(title: "Show welcome back", value: "›") }
                    .buttonStyle(.plain)
                Button { router.showPaywall = true } label: { SettingsRow(title: "Show free week", value: "›") }
                    .buttonStyle(.plain)
                if subscriptions.isPreviewMode {
                    Button { subscriptions.signOutOfPreview() } label: { SettingsRow(title: "End preview membership", value: "›") }
                        .buttonStyle(.plain)
                }
                Button { progress.update { $0.hasOnboarded = false } } label: { SettingsRow(title: "Replay onboarding", value: "›") }
                    .buttonStyle(.plain)
                Button {
                    // The whole first-time journey again: welcome, reminder time, Day 1, free week.
                    // Clears progress here and in iCloud, and hides a test membership until
                    // "Start my free week" or "Restore" is tapped again.
                    progress.resetAll()
                    UserDefaults.standard.removeObject(forKey: "today.later")
                    subscriptions.signOutOfPreview()
                    subscriptions.startReplay()
                    router.tab = .today
                } label: {
                    SettingsRow(title: "Start over", value: "First-time journey")
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Xcode and TestFlight builds (sandbox), never the App Store version.
enum BuildInfo {
    static func isTestBuild() async -> Bool {
        guard AppConfig.showTestTools else { return false }
        #if DEBUG
        return true
        #else
        guard let result = try? await AppTransaction.shared,
              case .verified(let transaction) = result else { return false }
        return transaction.environment != .production
        #endif
    }
}
