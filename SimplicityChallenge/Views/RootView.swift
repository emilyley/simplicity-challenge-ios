import SwiftUI

struct RootView: View {
    @Environment(TaskLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if !subscriptions.hasLoaded {
                LaunchView()
            } else if !progress.data.hasOnboarded {
                OnboardingView()
            } else if !subscriptions.isSubscribed {
                PaywallView()
            } else {
                MainTabs()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: subscriptions.isSubscribed)
        .animation(.easeInOut(duration: 0.3), value: progress.data.hasOnboarded)
        .task {
            await subscriptions.refresh()
            appBecameActive()
        }
        .onChange(of: progress.data.hasOnboarded) { _, done in
            if done { appBecameActive() }
        }
        .onChange(of: subscriptions.isSubscribed) { _, _ in
            ReminderScheduler.reschedule(progress: progress.data, calendar: library.calendar)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await subscriptions.refresh() }
                appBecameActive()
            }
        }
    }

    /// Runs every time the app comes to the front.
    private func appBecameActive() {
        guard progress.data.hasOnboarded else { return }

        var showWelcome = progress.resumeIfPauseEnded()
        if let last = progress.data.lastOpened, !progress.data.isPaused,
           Date().timeIntervalSince(last) > 3 * 86_400 {
            showWelcome = true
        }
        progress.update { $0.lastOpened = Date() }

        if subscriptions.isSubscribed && router.sheet == nil {
            if showWelcome {
                router.sheet = .welcomeBack
            } else if let season = finaleDue() {
                router.sheet = .seasonFinale(season)
                let seasonID = library.calendar.entry(for: progress.today).seasonID
                progress.update { $0.finalesShown.append(seasonID) }
            }
        }

        ReminderScheduler.reschedule(progress: progress.data, calendar: library.calendar)
    }

    /// The end-of-season celebration shows once, in the last three days of a season,
    /// if at least one task got done.
    private func finaleDue() -> Season? {
        let entry = library.calendar.entry(for: progress.today)
        guard entry.dayNumber >= entry.seasonLength - 2,
              !progress.data.finalesShown.contains(entry.seasonID) else { return nil }
        let entries = library.calendar.seasonEntries(containing: progress.today)
        return progress.doneEntries(in: entries).isEmpty ? nil : entry.season
    }
}

struct MainTabs: View {
    @Environment(AppRouter.self) private var router
    @Environment(ProgressStore.self) private var progress
    @Environment(TaskLibrary.self) private var library

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
            TodayView()
                .tabItem { Label("Today", systemImage: "sun.max.fill") }
                .tag(AppTab.today)
            MyDaysView()
                .tabItem { Label("My Days", systemImage: "calendar") }
                .tag(AppTab.myDays)
            SeasonsView()
                .tabItem {
                    Label(AppConfig.calendarStyle == .seasons ? "Seasons" : "Challenges", systemImage: "leaf.fill")
                }
                .tag(AppTab.seasons)
            MeView()
                .tabItem { Label("Me", systemImage: "person.fill") }
                .tag(AppTab.me)
        }
        .sheet(item: $router.sheet) { sheet in
            switch sheet {
            case .welcomeBack: WelcomeBackSheet()
            case .seasonFinale(let season): SeasonFinaleSheet(season: season)
            case .pause: PauseSheet()
            }
        }
        .fullScreenCover(isPresented: $router.showPaywallPreview) {
            PaywallView(isPreview: true)
        }
        .onChange(of: reminderSignature) { _, _ in
            ReminderScheduler.reschedule(progress: progress.data, calendar: library.calendar)
        }
    }

    /// Changes whenever something that affects reminders changes.
    private var reminderSignature: String {
        let d = progress.data
        return "\(d.remindersOn)-\(d.reminderHour):\(d.reminderMinute)-\(d.isPaused)-\(String(describing: d.pausedUntil))-\(d.done.count)"
    }
}

struct LaunchView: View {
    var body: some View {
        ZStack {
            Palette.sky.ignoresSafeArea()
            SimplifiedLogo(height: 54)
        }
    }
}
