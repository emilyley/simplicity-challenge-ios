import Foundation

/// Everything you're likely to want to change lives here.
/// Plain-English notes are in README.md.
enum AppConfig {

    // MARK: Subscriptions (RevenueCat)

    /// RevenueCat's public SDK key (safe to ship in the app).
    /// `test_...` = RevenueCat Test Store: real purchase screens, no real money, no App Store needed.
    /// Before App Store submission, swap in the Apple key (`appl_...`) from RevenueCat > API keys.
    /// Set it to "" to run in Preview mode (no RevenueCat at all).
    static let revenueCatAPIKey = "test_uQmIeLPTaGGnNYYKRpQpJyykJTf"

    /// The entitlement name you create in RevenueCat.
    static let entitlementID = "premium"

    /// Shown only if the App Store can't be reached. Real prices always come
    /// from App Store Connect, so changing these does NOT change what people pay.
    static let fallbackAnnualPrice = "$29.99"
    static let fallbackMonthlyPrice = "$3.99"
    static let fallbackAnnualPerMonth = "about $2.50 a month"
    static let freeTrialDays = 7

    static var revenueCatIsConfigured: Bool {
        revenueCatAPIKey.hasPrefix("appl_") || revenueCatAPIKey.hasPrefix("test_")
    }

    // MARK: Product decisions

    /// Emily wants streaks featured, so they start on. People can switch them off in Me.
    static let streaksOnByDefault = true

    static let defaultReminderHour = 7
    static let defaultReminderMinute = 30

    /// The bundled task calendar (Resources/tasks.json). Swap the file to update tasks.
    static let tasksFileName = "tasks"

    // MARK: Links (fill in before App Store submission)

    static let termsURL = URL(string: "https://emilyley.com/terms")!
    static let privacyURL = URL(string: "https://emilyley.com/privacy")!
    /// The App Store page. Replace with the real link (apps.apple.com/app/id...) once the app exists.
    static let appStoreURL = URL(string: "https://www.emilyley.com")!
    static let shopURL = URL(string: "https://www.emilyley.com")!
    /// Instagram requires a Facebook App ID for "Share to Stories" (developers.facebook.com, free).
    /// Until it's set, sharing uses the regular iPhone share sheet with the story image.
    static let facebookAppID = ""
    static let instagramURL = URL(string: "https://www.instagram.com/simplified/")!
}
