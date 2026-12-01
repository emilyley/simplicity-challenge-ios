import SwiftUI

@main
struct SimplicityChallengeApp: App {
    @State private var library = TaskLibrary.load()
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
    case today, myDays, seasons, me
}

enum RootSheet: Identifiable, Hashable {
    case welcomeBack
    case seasonFinale(Season)
    case pause

    var id: String {
        switch self {
        case .welcomeBack: "welcome"
        case .seasonFinale(let s): "finale-\(s.rawValue)"
        case .pause: "pause"
        }
    }
}

/// Which tab is showing and which big moment (sheet) is open.
@Observable
final class AppRouter {
    var tab: AppTab = .today
    var sheet: RootSheet?
    var showPaywallPreview = false
}
