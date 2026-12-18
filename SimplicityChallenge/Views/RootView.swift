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
            } else {
                // New members land on My Tasks with the free first task on top (screen 3c).
                MainTabs()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: subscriptions.isSubscribed)
        .animation(.easeInOut(duration: 0.3), value: progress.data.hasOnboarded)
        .animation(.easeInOut(duration: 0.3), value: launchFinished)
        .fullScreenCover(isPresented: $router.showPaywall, onDismiss: paywallClosed) {
            PaywallView()
        }
        // Right after the free week: the email ask, when people have just had a win (Dec 12).
        .fullScreenCover(isPresented: $router.showEmail, onDismiss: emailClosed) {
            EmailSignupView()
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
            } else if phase == .background {
                // Every open lands on My Tasks (Emily, Dec 12). The daily reminder and the
                // widget still open Today: they set the tab after this.
                router.tab = .myTasks
                router.sheet = nil
            }
        }
        // Tapping the daily reminder opens Today.
        .onReceive(NotificationCenter.default.publisher(for: .openToday)) { _ in
            router.tab = .today
            AppDelegate.openTodayNext = false
        }
        // A check-off from the widget or the Lock Screen timer.
        .onReceive(NotificationCenter.default.publisher(for: .pendingDoneArrived)) { _ in
            progress.mergePendingDone()
        }
        .onChange(of: reminderSignature) { _, _ in reschedule() }
        // Stickers are earned the moment a task is checked off.
        .onChange(of: progress.data.done.count) { _, _ in
            progress.refreshStickers(library)
            WidgetBridge.update(library: library, progress: progress)
            // "Want first dibs on new planners?" once, at a 7-day streak, after the star lands.
            if progress.streak >= 7, !progress.data.askedEmail, subscriptions.isSubscribed {
                Task {
                    try? await Task.sleep(for: .seconds(4))
                    if !router.showPaywall && router.sheet == nil { router.showEmail = true }
                }
            }
        }
        // "You earned a gold star!" slides down for a few seconds; tap it to see your stars.
        .overlay(alignment: .top) {
            if let star = progress.justEarned.first {
                GoldStarBanner(sticker: star, onTap: {
                    router.tab = .me
                    progress.justEarned.removeAll()
                }, onDismiss: {
                    withAnimation { if progress.justEarned.first == star { progress.justEarned.removeFirst() } }
                })
                .id(star)
                .transition(.move(edge: .top).combined(with: .opacity))
                .task {
                    try? await Task.sleep(for: .seconds(3.5))
                    withAnimation { if progress.justEarned.first == star { progress.justEarned.removeFirst() } }
                }
            }
        }
        .animation(.spring(duration: 0.45), value: progress.justEarned)
        // The widget opens Today.
        .onOpenURL { url in
            if url.host() == "today" { router.tab = .today }
        }
    }

    /// Runs every time the app comes to the front.
    private func appBecameActive() {
        Task { await NewsSignup.sendPending() }
        progress.mergePendingDone()
        if AppDelegate.openTodayNext {
            AppDelegate.openTodayNext = false
            router.tab = .today
        }
        WidgetBridge.update(library: library, progress: progress)
        guard progress.data.hasOnboarded else { return }
        Task { await ReminderScheduler.askIfNeverAsked(progress: progress) }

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
        } else if subscriptions.isSubscribed && router.sheet == nil && !router.showEmail
                    && progress.recapIsDue(library) {
            // On the 1st: last month's recap slides up (screen 24).
            router.sheet = .recap
        }
        reschedule()
    }

    /// After the free week screen: straight home. The email ask waits for the 7-day star
    /// (Brady's review, Emily Dec 18), never right after a money screen.
    private func paywallClosed() {
        emailClosed()
    }

    /// Members go to My Tasks; "Not now" on the free week goes to Today (screen 5b).
    private func emailClosed() {
        router.tab = subscriptions.isSubscribed ? .myTasks : .today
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
    @AppStorage(Walkthrough.seenKey) private var sawWalkthrough = false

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
            FlatTabBar(selection: $router.tab, todayColor: library.color(progress.todayRef),
                       day: Calendar.current.component(.day, from: progress.today))
        }
        // First open: the walkthrough over Today, once (Emily, Dec 18).
        .overlayPreferenceValue(WalkAnchorsKey.self) { anchors in
            if !sawWalkthrough, router.tab == .today, router.sheet == nil,
               !router.showPaywall, !router.showEmail,
               anchors[.card] != nil, anchors[.buttons] != nil {
                WalkthroughOverlay(anchors: anchors) {
                    withAnimation(.easeOut(duration: 0.25)) { sawWalkthrough = true }
                }
                .transition(.opacity)
            }
        }
        .onAppear {
            // The very first open starts on Today so the tour can show it.
            if !sawWalkthrough { router.tab = .today }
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
            case .recap:
                MonthRecapSheet()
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
/// The Today icon is a calendar page with today's date (Emily, Dec 12).
struct FlatTabBar: View {
    @Binding var selection: AppTab
    let todayColor: Color
    var day: Int = 1

    var body: some View {
        HStack(spacing: 0) {
            item(.today, "Today") { CalendarIcon(day: day).frame(width: 22, height: 23) }
            item(.myTasks, "My Tasks") { Image(systemName: "checkmark.circle.fill").font(.system(size: 22)) }
                .walkAnchor(.myTasks)
            // A gift, not a star: stars are the gold stars you earn (Emily, Dec 15).
            item(.challenges, "Bonuses") { Image(systemName: "bookmark.fill").font(.system(size: 20)) }
                .walkAnchor(.bonus)
            item(.me, "Me") { Image(systemName: "person.fill").font(.system(size: 21)) }
                .walkAnchor(.me)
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

/// A calendar page with today's date for the Today tab: two rings on top, the date in white.
struct CalendarIcon: View {
    let day: Int

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: w * 0.12)
                    .frame(width: w * 0.84, height: h * 0.8)
                    .offset(y: h * 0.12)
                HStack(spacing: w * 0.3) {
                    Capsule().frame(width: w * 0.1, height: h * 0.2)
                    Capsule().frame(width: w * 0.1, height: h * 0.2)
                }
                Text("\(day)")
                    .font(.system(size: h * 0.36, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .offset(y: h * 0.36)
            }
            .frame(width: w, height: h)
        }
        .accessibilityHidden(true)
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
            Text("A new task every day, all year.")   // one line, as on the Screen Map (Emily, Dec 15)
                .font(Typeface.display(26))
                .foregroundStyle(Palette.navy)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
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
