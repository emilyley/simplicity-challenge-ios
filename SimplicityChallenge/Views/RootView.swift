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
                // Slower on first launch so the animation can be enjoyed (Emily, Dec 9).
                LaunchView(slow: !progress.data.hasOnboarded) { launchFinished = true }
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
        .onChange(of: progress.data.done.count) { _, _ in
            progress.refreshStickers(library)
            WidgetBridge.update(library: library, progress: progress)
        }
        // The widget opens Today.
        .onOpenURL { url in
            if url.host() == "today" { router.tab = .today }
        }
    }

    /// Runs every time the app comes to the front.
    private func appBecameActive() {
        Task { await NewsSignup.sendPending() }
        WidgetBridge.update(library: library, progress: progress)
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
            item(.challenges, "Bonus") { Image(systemName: "star.fill").font(.system(size: 22)) }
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
        // Navy is the action color; day colors are decorative only (Emily, Dec 9 pm).
        let color: Color = on ? Palette.navy : Palette.tabGray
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

/// Launch: the app-icon mark: a navy circle whose white check draws in
/// while a ring of 12 Happy Stripe dots fades in one by one and spins into place, then
/// "A new task every day, all year." and a small SIMPLIFIED logo (Emily, Dec 9; the week-of-checks idea is saved for
/// the planner app.)
struct LaunchView: View {
    var slow = false
    var onFinish: () -> Void
    @State private var dots = 0
    @State private var spin: Double = -120
    @State private var check: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                ForEach(0..<12, id: \.self) { i in
                    Circle()
                        .fill(HappyStripe.all[i])
                        .frame(width: 8.4, height: 8.4)
                        .offset(y: -50)
                        .rotationEffect(.degrees(Double(i) * 30))
                        .opacity(i < dots ? 1 : 0)
                }
                .rotationEffect(.degrees(spin))
                Circle()
                    .fill(Palette.navy)
                    .frame(width: 72, height: 72)
                CheckMark()
                    .trim(from: 0, to: check)
                    .stroke(.white, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                    .frame(width: 30, height: 22)
            }
            .frame(width: 110, height: 110)
            .accessibilityHidden(true)
            Text("A new task\nevery day, all year.")
                .font(Typeface.display(26))
                .foregroundStyle(Palette.navy)
                .multilineTextAlignment(.center)
                .padding(.top, 28)
            SimplifiedLogo(height: 36)  // smaller, under the line; no crest (Emily, Dec 9)
                .padding(.top, 10)
        }
        .padding(.horizontal, Metrics.margin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white.ignoresSafeArea())
        .task {
            let total = slow ? 2.0 : 1.0                // about 2s on first launch
            withAnimation(.easeOut(duration: total)) { spin = 0 }
            withAnimation(.easeOut(duration: total * 0.4).delay(total * 0.15)) { check = 1 }
            for i in 1...12 {
                try? await Task.sleep(for: .seconds(total / 12))
                withAnimation(.easeOut(duration: 0.2)) { dots = i }
            }
            try? await Task.sleep(for: .milliseconds(slow ? 1200 : 300))
            onFinish()
        }
    }
}

/// The app icon's check, drawn left to right.
private struct CheckMark: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY + r.height * 0.55))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.36, y: r.maxY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        return p
    }
}
