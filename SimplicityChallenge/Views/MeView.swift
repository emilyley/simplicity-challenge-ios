import SwiftUI
import StoreKit

/// Me (screen 15, approved Dec 9): the sticker book. "Hi, [name]", the 12 stickers, then
/// Settings and Membership. Fits one screen.
struct MeView: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppRouter.self) private var router
    @State private var showManage = false
    @State private var showRedeem = false
    @State private var showSettings = false
    @State private var selected: Sticker?
    @State private var headerCollapsed = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
            ScallopHeader(date: progress.today, collapsed: headerCollapsed)   // on every tab (Emily, Dec 17)
            // In a scroll view like the other tabs, so the banner sits at exactly the same spot
            // on all four (Brady, Dec 18: Me was half a pixel low). It only scrolls if it must.
            GeometryReader { geo in
            ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                TabHeader(title: "Hi, \(greetingName)")
                Text(earnedLine)
                    .font(Typeface.body(15))
                    .foregroundStyle(Palette.inkSoft)
                    .padding(.top, 12)

                Eyebrow("My gold stars", color: Palette.gold)
                    .padding(.top, 26)
                    .padding(.bottom, 19)   // a little more air before the stars (Emily, Dec 15)
                StickerGrid(selected: selected) { sticker in
                    selected = selected == sticker ? nil : sticker
                }

                if let sticker = selected {
                    StickerHint(sticker: sticker, earned: progress.hasSticker(sticker)) { id in
                        selected = nil
                        router.openChallengeID = id
                        router.tab = .challenges
                    }
                    .padding(.top, 16)
                    .transition(.opacity)
                }

                Spacer(minLength: 12)

                HStack(spacing: 12) {
                    Button("Settings") { showSettings = true }
                        .buttonStyle(OutlineButtonStyle(tall: true))
                    Button("Membership") {
                        if subscriptions.isSubscribed && !subscriptions.isPreviewMode { showManage = true }
                        else { router.showPaywall = true }
                    }
                    .buttonStyle(OutlineButtonStyle(tall: true))
                }
                HStack(spacing: 22) {
                    Link("Help", destination: AppConfig.supportURL)
                        .foregroundStyle(Palette.navy)
                    Button("Redeem code") { showRedeem = true }
                        .disabled(subscriptions.isPreviewMode)
                    Link("Terms", destination: AppConfig.termsURL)
                    Link("Privacy", destination: AppConfig.privacyURL)
                }
                .font(Typeface.label(10.5))
                .tracking(1.6)
                .textCase(.uppercase)
                .foregroundStyle(Palette.gray)
                .frame(maxWidth: .infinity, minHeight: 40)
                .padding(.top, 6)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 22)   // same space under the scallop as Today (Emily, Dec 17)
            .padding(.bottom, 24)   // more air above the tab bar (Emily, Dec 17)
            .frame(maxWidth: .infinity, minHeight: geo.size.height, alignment: .top)
            }
            .collapsesHeader($headerCollapsed)
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            }
            }
            .background(Color.white)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showSettings) { SettingsView() }
        }
        // Me always opens on the sticker book: leaving the tab closes Settings
        // (tabs stay alive, so it used to reopen on Settings. Laura, Dec 15).
        .onChange(of: router.tab) { _, tab in
            if tab != .me { showSettings = false }
        }
        .offerCodeRedemption(isPresented: $showRedeem) { _ in
            Task { await subscriptions.codeRedeemed() }
        }
        .manageSubscriptionsSheet(isPresented: $showManage)
    }

    private var greetingName: String {
        let name = progress.data.firstName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? "friend" : name
    }

    private var earnedLine: String {
        let n = Sticker.allCases.filter { progress.hasSticker($0) }.count
        switch n {
        case 0: return "Your first gold star is one task away."
        case 1: return "1 gold star earned. Keep going."
        default: return "\(n) gold stars earned. Look at you go."
        }
    }
}

/// How to earn the tapped sticker: one quiet gray line. Tapping it on a pack sticker opens the pack.
struct StickerHint: View {
    let sticker: Sticker
    let earned: Bool
    var openPack: (String) -> Void

    var body: some View {
        // A quiet gray line on white; tap the sticker again to hide it (Emily, Dec 9).
        Text(sticker.howToEarn(earned: earned).noWidow)
            .font(Typeface.body(13.5))
            .foregroundStyle(Palette.gray)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .onTapGesture { if let id = sticker.packID { openPack(id) } }
    }
}

/// Settings (screen 15b): the old Me tab, one tap from the sticker book.
struct SettingsView: View {
    @Environment(ProgressStore.self) private var progress
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var showManage = false
    @State private var isTestBuild = false
    @State private var newsEmail = ""
    @State private var settingsCollapsed = false
    @AppStorage(NewsSignup.signedUpKey) private var signedUpEmail = ""

    var body: some View {
        VStack(spacing: 0) {
        ScallopHeader(date: progress.today, collapsed: settingsCollapsed)   // Settings too, for continuity (Emily, Dec 17)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                BackCircleButton { dismiss() }
                Text("Settings")
                    .font(Typeface.display(Metrics.pageTitle))
                    .foregroundStyle(Palette.navy)
                    .padding(.top, 4)

                ShopBlock { openURL(AppConfig.shopURL.appTracked(campaign: "me-shop")) }

                SettingsGroup {
                    Button {
                        if subscriptions.isSubscribed && !subscriptions.isPreviewMode { showManage = true }
                        else { router.showPaywall = true }
                    } label: {
                        SettingsRow(title: "Membership", value: subscriptions.activePlanName ?? "Not active")
                    }
                    .buttonStyle(.plain)
                    reminderRow
                    // Back by request (Liz, Dec 18). Apple needs an in-app opt-in for marketing
                    // pushes; off until they turn it on. Daily reminders stay separate.
                    if NewsPush.isAvailable { newsRow }
                    Toggle(isOn: Binding(
                        get: { progress.data.streaksOn },
                        set: { v in progress.update { $0.streaksOn = v } }
                    )) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Show my streak").font(Typeface.body(16, medium: true)).foregroundStyle(Palette.navy)
                            Text("Paused days never break it.").font(Typeface.body(13)).foregroundStyle(Palette.gray)
                        }
                    }
                    .tint(Palette.brand)   // navy switches (Emily, Dec 18)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    Button {
                        if progress.data.isPaused { progress.resume() } else { router.sheet = .pause }
                    } label: {
                        SettingsRow(title: progress.data.isPaused ? "Pick back up" : "Pause my challenge",
                                    value: progress.data.isPaused ? "Paused" : "Anytime")
                    }
                    .buttonStyle(.plain)
                    SettingsRow(title: "iCloud sync", value: "On ✓",
                                note: "Your progress follows you to a new phone.")
                    nameRow
                    newsEmailRow
                }

                SettingsGroup {
                    ShareLink(item: AppConfig.appStoreURL,
                              message: Text("Join me on The Simplicity Challenge® from @simplified: one 15-minute task a day.")) {
                        SettingsRow(title: "Invite a friend", value: "Share")
                    }
                    .buttonStyle(.plain)
                    Link(destination: AppConfig.instagramURL) { SettingsRow(title: "Follow @simplified", value: "›") }
                    Link(destination: AppConfig.supportURL) { SettingsRow(title: "Help", value: "Ask Simplified ›") }
                    // Bugs and ideas go to the team's inbox in Gorgias (Emily, Dec 18).
                    Link(destination: Feedback.mailURL) { SettingsRow(title: "Send feedback", value: "Email us ›") }
                    Link(destination: AppConfig.reviewURL) { SettingsRow(title: "Rate the app", value: "App Store ›") }
                    // A real row, so it looks tappable (Brady's review, Dec 18).
                    Button { Task { await subscriptions.restore() } } label: {
                        SettingsRow(title: "Restore purchases", value: "›")
                    }
                    .buttonStyle(.plain)
                }

                // Xcode and TestFlight builds only; never in the App Store version.
                if isTestBuild {
                    PreviewTools()
                }
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 22)   // back button clear of the scallop (Emily, Dec 18)
            .padding(.bottom, 24)
        }
        // Room for the tab bar, so the last row (Start over) scrolls fully into view.
        .contentMargins(.bottom, 90, for: .scrollContent)
        .collapsesHeader($settingsCollapsed)
        .scrollBounceBehavior(.basedOnSize)
        }
        .background(Color.white)
        .toolbar(.hidden, for: .navigationBar)
        .task { isTestBuild = await BuildInfo.isTestBuild() }
        .manageSubscriptionsSheet(isPresented: $showManage)
    }

    private var newsRow: some View {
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
                Text("News alerts").font(Typeface.body(16, medium: true)).foregroundStyle(Palette.navy)
                Text("New Bonus Rounds, launches, and first dibs.").font(Typeface.body(13)).foregroundStyle(Palette.gray)
            }
        }
        .tint(Palette.brand)   // navy switches (Emily, Dec 18)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    /// Optional first name for "Hi, Emily" on Me.
    /// Join Simplified news later if they tapped Not now in setup (same Klaviyo path).
    private var newsEmailRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Simplified news").font(Typeface.body(16, medium: true)).foregroundStyle(Palette.navy)   // one news setting (Dec 18)
                Spacer()
                if !signedUpEmail.isEmpty {
                    Text("Signed up ✓").font(Typeface.body(15)).foregroundStyle(Palette.inkSoft)
                }
            }
            Text("New planners, launches, and first dibs. Unsubscribe anytime.")
                .font(Typeface.body(13)).foregroundStyle(Palette.gray)
                .fixedSize(horizontal: false, vertical: true)
            if signedUpEmail.isEmpty {
                HStack {
                    TextField("Your email", text: $newsEmail)
                        .font(Typeface.body(15))
                        .foregroundStyle(Palette.navy)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.join)
                        .onSubmit(joinNews)
                    if NewsSignup.isValid(newsEmail) {
                        Button("Join", action: joinNews)
                            .font(Typeface.label(12))
                            .foregroundStyle(Palette.brand)
                    }
                }
                .padding(.vertical, 6)
                .overlay(alignment: .bottom) { Rectangle().fill(Palette.carolina).frame(height: 1) }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
    }

    private func joinNews() {
        guard NewsSignup.isValid(newsEmail) else { return }
        NewsSignup.subscribe(newsEmail)
        signedUpEmail = newsEmail
    }

    private var nameRow: some View {
        HStack {
            Text("Your name").font(Typeface.body(16, medium: true)).foregroundStyle(Palette.navy)
            Spacer()
            TextField("Optional", text: Binding(
                get: { progress.data.firstName ?? "" },
                set: { v in progress.update { $0.firstName = v.isEmpty ? nil : String(v.prefix(30)) } }
            ))
            .font(Typeface.body(15))
            .foregroundStyle(Palette.inkSoft)
            .multilineTextAlignment(.trailing)
            .textContentType(.givenName)
            .submitLabel(.done)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
    }

    private var reminderRow: some View {
        VStack(alignment: .leading, spacing: 0) {
            Toggle(isOn: Binding(
                get: { progress.data.remindersOn },
                set: { on in
                    progress.update { $0.remindersOn = on }
                    if on {
                        Task {
                            // If they said no to iOS before, the only way back is Settings.
                            if await ReminderScheduler.isDenied() {
                                if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                                    await UIApplication.shared.open(url)
                                }
                            } else {
                                _ = await ReminderScheduler.requestPermission()
                            }
                        }
                    }
                }
            )) {
                Text("Daily reminder").font(Typeface.body(16, medium: true)).foregroundStyle(Palette.navy)
            }
            .tint(Palette.brand)   // navy switches (Emily, Dec 18)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            if progress.data.remindersOn {
                DatePicker("Time", selection: reminderTime, displayedComponents: .hourAndMinute)
                    .font(Typeface.body(15))
                    .foregroundStyle(Palette.navy)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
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

/// The navy "Shop Simplified" block at the top of Settings, with the gold Pineapple Crest.
struct ShopBlock: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image("PineappleCrest")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 40, height: 40)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {   // title and line close together (Dec 9)
                    Text("SHOP SIMPLIFIED")
                        .font(Typeface.label(17))
                        .tracking(17 * 0.07)
                        .foregroundStyle(.white)
                    Text("Planners and organizational tools")
                        .font(Typeface.body(13))
                        .foregroundStyle(Color(hexString: "C9DFF0"))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer(minLength: 8)
                Image(systemName: "arrow.right")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(Palette.goldInk, in: Circle())
            }
            .padding(.leading, 18)
            .padding(.trailing, 16)
            .padding(.vertical, 15)
            .background(Palette.brand)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Shop Simplified. Planners and organizational tools.")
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
        .background(.white)
        .overlay(Rectangle().stroke(Palette.rule, lineWidth: 1))
    }
}

struct SettingsRow: View {
    let title: String
    let value: String
    /// Optional one-line explainer under the title (Emily, Dec 15: iCloud sync).
    var note: String? = nil

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Typeface.body(16, medium: true)).foregroundStyle(Palette.navy)
                if let note {
                    Text(note).font(Typeface.body(12.5)).foregroundStyle(Palette.gray)
                        .lineLimit(1).minimumScaleFactor(0.85)
                }
            }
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
            Eyebrow("Pause my challenge", color: Palette.goldInk)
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
            .overlay(Rectangle().stroke(Palette.carolina, lineWidth: 1.5))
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
            ZStack {
                ConfettiBurst().frame(width: 150, height: 96)
                Pineapple(height: 40)
            }
            Eyebrow("So good to see you", color: Palette.goldInk)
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
            Eyebrow("Preview tools · test builds only", color: Palette.goldInk)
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
                Button { router.showEmail = true } label: { SettingsRow(title: "Show email sign-up", value: "›") }
                    .buttonStyle(.plain)
                Button { router.sheet = .recap } label: { SettingsRow(title: "Show monthly recap", value: "›") }
                    .buttonStyle(.plain)
                Button {
                    UserDefaults.standard.set(false, forKey: Walkthrough.seenKey)
                    router.tab = .today
                } label: { SettingsRow(title: "Show walkthrough", value: "›") }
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
                    UserDefaults.standard.removeObject(forKey: Walkthrough.seenKey)
                    subscriptions.signOutOfPreview()
                    subscriptions.startReplay()
                    router.tab = .myTasks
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
