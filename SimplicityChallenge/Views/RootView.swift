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
                // First time: the launch screen waits for "Get started" (Emily, Dec 9).
                // After that it moves on by itself.
                LaunchView(waitForTap: !progress.data.hasOnboarded) { launchFinished = true }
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
        // Stickers are earned the moment a task is checked off.
        .onChange(of: progress.data.done.count) { _, _ in progress.refreshStickers(library) }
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
        progress.resetPacksForNewYear(library)
        progress.refreshStickers(library)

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
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        @Bindable var router = router
        // All four tabs stay alive (like a TabView), only the chosen one shows. Our own flat,
        // full-width tab bar: never the iOS 26 floating glass bar (Dec 9).
        ZStack {
            tab(.today) { TodayView() }
            tab(.myTasks) { MyTasksView() }
            tab(.challenges) { ChallengesView() }
            tab(.me) { MeView() }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            FlatTabBar(selection: $router.tab, todayColor: library.color(progress.todayRef))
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

    private func tab<Content: View>(_ t: AppTab, @ViewBuilder _ content: () -> Content) -> some View {
        content()
            .opacity(router.tab == t ? 1 : 0)
            .allowsHitTesting(router.tab == t)
            .accessibilityHidden(router.tab != t)
    }
}

/// The Simplified flag (Today tab, Simplicity Day sticker): a banner with a notch at the bottom.
struct FlagShape: Shape {
    func path(in r: CGRect) -> Path {
        // From the 24 pt icon: M3.5 .8 h17 v22.4 l-8.5-3.9 -8.5 3.9z
        let sx = r.width / 17, sy = r.height / 22.4
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX + 17 * sx, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX + 17 * sx, y: r.minY + 22.4 * sy))
        p.addLine(to: CGPoint(x: r.minX + 8.5 * sx, y: r.minY + 18.5 * sy))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + 22.4 * sy))
        p.closeSubpath()
        return p
    }
}

/// Flat, full-width tab bar. Inactive tabs gray; Today wears today's color; the others navy.
struct FlatTabBar: View {
    @Binding var selection: AppTab
    let todayColor: Color

    var body: some View {
        HStack(spacing: 0) {
            item(.today, "Today") { FlagShape().frame(width: 18, height: 23.5) }
            item(.myTasks, "My Tasks") { Image(systemName: "checkmark.circle.fill").font(.system(size: 22)) }
            item(.challenges, "Challenges") { Image(systemName: "star.fill").font(.system(size: 22)) }
            item(.me, "Me") { Image(systemName: "person.fill").font(.system(size: 21)) }
        }
        .padding(.top, 7)
        .padding(.bottom, 2)
        .frame(maxWidth: .infinity)
        .background(Color(white: 0.98).ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(.black.opacity(0.18)).frame(height: 0.5) }
    }

    private func item<Icon: View>(_ tab: AppTab, _ title: String, @ViewBuilder icon: () -> Icon) -> some View {
        let on = selection == tab
        let color: Color = on ? (tab == .today ? todayColor : Palette.brand) : Palette.tabGray
        return Button {
            selection = tab
        } label: {
            VStack(spacing: 3) {
                icon().frame(height: 26)
                Text(title).font(.system(size: 10, weight: .medium))
            }
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(on ? [.isSelected, .isButton] : .isButton)
    }
}

/// Launch: the pineapple and logo, then a week of checks in the daily colors filling in,
/// left to right, then "A new task every day, all year." (Emily, Dec 9)
struct LaunchView: View {
    var waitForTap = false
    var onFinish: () -> Void
    @State private var filled = 0
    @State private var showButton = false
    private let days = ["M", "T", "W", "T", "F", "S", "S"]
    /// Navy, teal, turquoise, kelly, yellow, light pink, raspberry (approved board).
    private let colors: [Color] = [0, 4, 3, 5, 7, 8, 10].map { HappyStripe.all[$0] }

    var body: some View {
        VStack(spacing: 0) {
            Pineapple(height: 30)
            SimplifiedLogo(height: 54)
                .padding(.top, 20)
            HStack(spacing: 10) {
                ForEach(0..<7, id: \.self) { i in
                    VStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(i < filled ? colors[i] : .white)
                                .overlay(Circle().strokeBorder(i < filled ? .clear : Palette.rule, lineWidth: 1))
                            Image(systemName: "checkmark")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                                .opacity(i < filled ? 1 : 0)
                        }
                        .frame(width: 38, height: 38)
                        Eyebrow(days[i], color: Palette.inkSoft, size: 9)
                    }
                }
            }
            .padding(.top, 90)
            Text("A new task\nevery day, all year.")
                .font(Typeface.display(26))
                .foregroundStyle(Palette.navy)
                .multilineTextAlignment(.center)
                .padding(.top, 28)
            if waitForTap {
                Button("Get started", action: onFinish)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 44)
                    .opacity(showButton ? 1 : 0)
                    .disabled(!showButton)
            }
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
            if waitForTap {
                withAnimation(.easeOut(duration: 0.3)) { showButton = true }
            } else {
                onFinish()
            }
        }
    }
}
