import SwiftUI

struct RootView: View {
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var launchFinished = false

    var body: some View {
        @Bindable var router = router
        Group {
            if !subscriptions.hasLoaded || !launchFinished {
                LaunchView { launchFinished = true }
            } else if !progress.data.hasOnboarded {
                OnboardingView()
            } else if !subscriptions.isSubscribed && progress.doneCount == 0 {
                // Day 1 is free: a real task before any payment, no tabs yet.
                FirstTaskView()
            } else {
                MainTabs()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: subscriptions.isSubscribed)
        .animation(.easeInOut(duration: 0.3), value: progress.data.hasOnboarded)
        .animation(.easeInOut(duration: 0.3), value: launchFinished)
        .fullScreenCover(isPresented: $router.showPaywall) {
            PaywallView()
        }
        .task {
            Task.detached { await RemoteConfig.refresh() }
            Task.detached { await ShopCatalog.shared.refresh() }
            await subscriptions.refresh()
            appBecameActive()
        }
        .onChange(of: progress.data.hasOnboarded) { _, done in
            if done { appBecameActive() }
        }
        .onChange(of: subscriptions.isSubscribed) { _, subscribed in
            if subscribed { router.showPaywall = false }
            reschedule()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await subscriptions.refresh() }
                appBecameActive()
            }
        }
        .onChange(of: reminderSignature) { _, _ in reschedule() }
    }

    /// Runs every time the app comes to the front.
    private func appBecameActive() {
        guard progress.data.hasOnboarded else { return }

        var showWelcome = progress.resumeIfPauseEnded()
        if let last = progress.data.lastOpened, !progress.data.isPaused,
           progress.now.timeIntervalSince(last) > 3 * 86_400 {
            showWelcome = true
        }
        let now = progress.now
        progress.update { $0.lastOpened = now }
        progress.noteFirstDay()

        if showWelcome && subscriptions.isSubscribed && router.sheet == nil {
            router.tab = .today
            router.sheet = .welcomeBack
        }
        reschedule()
    }

    private func reschedule() {
        ReminderScheduler.reschedule(progress: progress, library: library)
    }

    /// Changes whenever something that affects reminders changes.
    private var reminderSignature: String {
        let d = progress.data
        return "\(d.remindersOn)-\(d.newsOn)-\(d.reminderHour):\(d.reminderMinute)-\(d.isPaused)-\(String(describing: d.pausedUntil))-\(d.done.count)-\(d.saved.count)"
    }
}

struct MainTabs: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
            TodayView()
                .tabItem { Label("Today", systemImage: "sun.max.fill") }
                .tag(AppTab.today)
            MyTasksView()
                .tabItem { Label("My Tasks", systemImage: "checkmark.circle.fill") }
                .tag(AppTab.myTasks)
            ChallengesView()
                .tabItem { Label("Challenges", systemImage: "rosette") }
                .tag(AppTab.challenges)
            MeView()
                .tabItem { Label("Me", systemImage: "person.fill") }
                .tag(AppTab.me)
        }
        .sheet(item: $router.sheet) { sheet in
            switch sheet {
            case .welcomeBack:
                WelcomeBackSheet()
            case .pause:
                PauseSheet()
                    .presentationDetents([.medium])
            case .task(let ref):
                TaskDetailSheet(ref: ref)
            case .challenge(let id):
                NavigationStack { ChallengeDetailView(challengeID: id) }
            case .challengeComplete(let id):
                ChallengeCompleteSheet(challengeID: id)
            }
        }
    }
}

/// Launch: the logo, then a week of checks in the daily colors filling in, left to right.
struct LaunchView: View {
    var onFinish: () -> Void
    @State private var filled = 0
    private let days = ["M", "T", "W", "T", "F", "S", "S"]

    var body: some View {
        VStack(spacing: 0) {
            Pineapple(height: 36)
            SimplifiedLogo(height: 54)
                .padding(.top, 12)
            HStack(spacing: 8) {
                ForEach(0..<7, id: \.self) { i in
                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(i < filled ? DayColor.color(for: i) : .white)
                                .overlay(Circle().stroke(i < filled ? .clear : Palette.rule, lineWidth: 1))
                            Image(systemName: "checkmark")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(.white)
                                .opacity(i < filled ? 1 : 0)
                        }
                        .frame(width: 40, height: 40)
                        Eyebrow(days[i], color: Palette.inkSoft, size: 10)
                    }
                }
            }
            .padding(.top, 84)
            Text("One little task every day.")
                .font(Typeface.display(26))
                .foregroundStyle(Palette.navy)
                .padding(.top, 28)
        }
        .padding(.horizontal, Metrics.margin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white.ignoresSafeArea())
        .task {
            for i in 1...7 {
                try? await Task.sleep(for: .milliseconds(140))
                withAnimation(.spring(duration: 0.25)) { filled = i }
            }
            try? await Task.sleep(for: .milliseconds(350))
            onFinish()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Simplified. The Simplicity Challenge. One little task every day.")
    }
}
