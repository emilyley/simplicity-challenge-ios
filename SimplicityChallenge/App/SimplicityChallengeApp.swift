import SwiftUI

@main
struct SimplicityChallengeApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var library = ContentLibrary.load()
    @State private var progress = ProgressStore()
    @State private var subscriptions = SubscriptionManager()
    @State private var router = AppRouter()

    init() {
        FontRegistrar.registerAll()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(library)
                .environment(progress)
                .environment(subscriptions)
                .environment(router)
                .preferredColorScheme(.light)
                .tint(Palette.navy)
        }
    }
}

enum AppTab: Hashable {
    case today, myTasks, challenges, me
}

/// Big moments that slide up over everything.
enum RootSheet: Identifiable, Hashable {
    case welcomeBack
    case pause
    case task(TaskRef)
    case challenge(String)
    case challengeComplete(String)
    case recap

    var id: String {
        switch self {
        case .welcomeBack: "welcome"
        case .pause: "pause"
        case .task(let r): "task-\(r.key)"
        case .challenge(let id): "challenge-\(id)"
        case .challengeComplete(let id): "complete-\(id)"
        case .recap: "recap"
        }
    }
}

/// Which tab is showing and which big moment (sheet) is open.
@Observable
final class AppRouter {
    /// Every open lands on My Tasks (Emily, Dec 12).
    var tab: AppTab = .myTasks
    var sheet: RootSheet?
    var showPaywall = false
    /// The email ask, right after the free week (screen 3b·2).
    var showEmail = false
    /// Set to open a pack on the Challenges tab (from a sticker on Me).
    var openChallengeID: String?
    /// Bumped to show the Bonuses grid itself, closing any round left open there.
    var bonusesHome = 0
}

extension Notification.Name {
    /// The daily reminder was tapped: open Today.
    static let openToday = Notification.Name("openToday")
    /// The widget or the Lock Screen timer checked off a task while the app was in the back.
    static let pendingDoneArrived = Notification.Name("pendingDoneArrived")
}
