import Foundation

/// Everything you're likely to want to change lives here.
/// Plain-English notes are in README.md.
enum AppConfig {

    // MARK: Subscriptions (RevenueCat)

    /// RevenueCat public SDK keys (safe to ship in the app).
    /// Debug builds from Xcode use the Test Store (`test_...`): purchase screens work, no real money.
    /// TestFlight and App Store builds use the App Store key (`appl_...`): real products, sandbox on TestFlight.
    /// Set either to "" to run in Preview mode (no RevenueCat at all).
    #if DEBUG
    static let revenueCatAPIKey = "test_uQmIeLPTaGGnNYYKRpQpJyykJTf"
    #else
    static let revenueCatAPIKey = "appl_qvkcbPVZvXRQKYaVZYRkyeUngLt"
    #endif

    /// The entitlement name you create in RevenueCat.
    static let entitlementID = "the_simplicity_challenge_pro"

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

    /// The bundled 365-day calendar (Resources/tasks.json). Swap the file to update tasks.
    /// Today's task is the one for today's date on the phone (Feb 29 only in leap years).
    static let tasksFileName = "tasks"

    /// Emily's pick (2026-12-06): challenges anytime, working ahead allowed.
    /// Today always shows the dated task, the same for everyone.
    ///
    /// SWITCH: true = challenges run only on their dates (Spring Cleaning May 22-31, Summer Prep
    /// Jun 1-10, Back to School Aug 1-10, Holiday Prep Dec 1-10). Days ahead stay locked.
    /// false = people can start any challenge anytime and do the days in any order.
    static let challengesOnlyOnTheirDates = false

    /// SWITCH: true = after today's task, offer tomorrow's task early ("Do it now").
    /// false = one task a day, and the next one opens tomorrow.
    static let allowWorkingAhead = true

    // MARK: Links (fill in before App Store submission)

    static let termsURL = URL(string: "https://www.emilyley.com/pages/simplicity-challenge-terms")!
    static let privacyURL = URL(string: "https://www.emilyley.com/pages/simplicity-challenge-privacy")!
    /// The App Store page. Replace with the real link (apps.apple.com/app/id...) once the app exists.
    static let appStoreURL = URL(string: "https://www.emilyley.com")!
    static let shopURL = URL(string: "https://www.emilyley.com")!
    /// Me → Help opens the Support page with the "Ask Simplified" chat already open.
    /// Live (hidden page on emilyley.com). Email fallback: hello@emilyley.com.
    static let supportURL = URL(string: "https://www.emilyley.com/pages/simplicity-challenge-support?chat=1")!
    /// Instagram requires a Facebook App ID for "Share to Stories" (developers.facebook.com, free).
    /// Until it's set, sharing uses the regular iPhone share sheet with the story image.
    static let facebookAppID = ""
    static let instagramURL = URL(string: "https://www.instagram.com/simplified/")!
}
