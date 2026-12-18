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

    /// Preview tools (time jump, Start over) in Xcode and TestFlight builds.
    /// SET TO false (and bump the build number) for the App Store submission build:
    /// Apple's reviewers also run in the sandbox and must not see test tools.
    static let showTestTools = false

    /// "Save for later" on task screens (board 7C: back as a real button, beside the timer).
    static let showSaveForLater = true

    /// Which button is big on a task (Emily deciding, Dec 9 pm). false = board 7: big navy
    /// "Start 15-min timer" + "Already did it? Mark it done" link. true = board 7B: big navy
    /// "Mark it done" + outlined Save for later / 15-min timer row under it, no link (7C,
    /// Emily picked Mark it done as primary, Dec 9 pm).
    static let markDoneIsPrimary = true

    static var revenueCatIsConfigured: Bool {
        revenueCatAPIKey.hasPrefix("appl_") || revenueCatAPIKey.hasPrefix("test_")
    }

    // MARK: Product decisions

    /// Emily wants streaks featured, so they start on. People can switch them off in Me.
    static let streaksOnByDefault = true

    /// Fun-day stickers (Pineapple Day Jun 27, National Simplicity Day Jul 12) can be earned on
    /// the day or this many days after (Emily, Dec 9: one grace day).
    static let funDayGraceDays = 1

    /// Challenge-complete treat: one shared Shopify code (10% off, once per customer,
    /// Jan 1 to Dec 31 2027). Renew it yearly in Shopify and update here if the code changes.
    static let challengeCouponCode = "TREATYOURSELF10"
    static var challengeCouponURL: URL {
        URL(string: "https://www.emilyley.com/discount/\(challengeCouponCode)")!
    }

    static let defaultReminderHour = 7
    static let defaultReminderMinute = 30

    /// The bundled 365-day calendar (Resources/tasks.json). Swap the file to update tasks.
    /// Today's task is the one for today's date on the phone (Feb 29 only in leap years).
    static let tasksFileName = "tasks"

    /// Emily's pick (2026-12-06): challenges anytime, working ahead allowed.
    /// Today always shows the dated task, the same for everyone.
    ///
    /// SWITCH: true = challenges run only on their dates (Spring Cleaning Mar 1-10, Summer Prep
    /// Jun 1-10, Back to School Aug 1-10, Holiday Prep Dec 1-10). Days ahead stay locked.
    /// false = people can start any challenge anytime and do the days in any order.
    static let challengesOnlyOnTheirDates = false

    /// SWITCH: true = after today's task, offer tomorrow's task early ("Do it now").
    /// false = one task a day, and the next one opens tomorrow.
    static let allowWorkingAhead = false   // tomorrow stays locked (Emily, Dec 9)

    // MARK: Links (fill in before App Store submission)

    static let termsURL = URL(string: "https://www.emilyley.com/pages/simplicity-challenge-terms")!
    static let privacyURL = URL(string: "https://www.emilyley.com/pages/simplicity-challenge-privacy")!
    /// The App Store page (Apple ID 6842181164). Live once the app is approved and released.
    static let appStoreURL = URL(string: "https://apps.apple.com/app/id6842181164")!
    static let shopURL = URL(string: "https://www.emilyley.com")!
    /// Me → Help opens the Support page with the "Ask Simplified" chat already open.
    /// Live (hidden page on emilyley.com). Email fallback: hello@emilyley.com.
    /// Straight to the write-a-review page (Emily, Dec 18).
    static let reviewURL = URL(string: "https://apps.apple.com/app/id6842181164?action=write-review")!
    /// App feedback lands in Gorgias through this inbox (Emily, Dec 18).
    static let feedbackEmail = "hello@emilyley.com"
    static let supportURL = URL(string: "https://www.emilyley.com/pages/simplicity-challenge-support?chat=1")!
    /// Instagram requires a Facebook App ID for "Share to Stories" (developers.facebook.com, free).
    /// Meta app ID (set up Dec 8). If Instagram isn't installed: Save to Photos, then the share sheet.
    static let facebookAppID = "1158151023914985"
    static let instagramURL = URL(string: "https://www.instagram.com/simplified/")!

    // MARK: Simplified news (opt-in pushes)

    /// From OneSignal (free): onesignal.com → your app → Settings → Keys & IDs → "OneSignal App ID".
    /// Leave "" to hide the "Simplified news" switch in Me.
    static let oneSignalAppID = "ffd76852-a876-4d08-919d-478b4895d819"

    // MARK: Remote settings

    /// A small JSON file on the web the team can edit without an app update (today: the
    /// house-default upgrade, the newest planner, swapped yearly). nil = use the one in tasks.json.
    static let remoteConfigURL: URL? = nil

    // MARK: Email opt-in (setup step "Get Simplified news + launch perks")

    /// Klaviyo PUBLIC site key (6 characters, Klaviyo → Settings → API keys) and the list id
    /// to add people to. Empty = the step still shows; emails wait on the phone until filled in.
    static let klaviyoPublicKey = "Kbmdgk"
    static let klaviyoListID = "PKjkJP"

    // MARK: Shop tracking

    /// Tags on every shop link the app opens, so orders from the app show up in
    /// Shopify (Analytics → Reports → Sessions/Sales by UTM). Emily asked for this Dec 7.
    static let utmSource = "simplicity-app"
    static let utmMedium = "app"
}

extension URL {
    /// The same link with the app's shop tracking tags added.
    /// `campaign` says where in the app it was tapped: "task-upgrade", "me-shop", "challenge-done".
    func appTracked(campaign: String, content: String? = nil) -> URL {
        guard var parts = URLComponents(url: self, resolvingAgainstBaseURL: false) else { return self }
        var items = (parts.queryItems ?? []).filter { !$0.name.hasPrefix("utm_") }
        items += [URLQueryItem(name: "utm_source", value: AppConfig.utmSource),
                  URLQueryItem(name: "utm_medium", value: AppConfig.utmMedium),
                  URLQueryItem(name: "utm_campaign", value: campaign)]
        if let content { items.append(URLQueryItem(name: "utm_content", value: content)) }
        parts.queryItems = items
        return parts.url ?? self
    }
}


/// "Send feedback" in Settings: an email with the details a bug report needs already filled in.
enum Feedback {
    static var mailURL: URL {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        var sys = utsname(); uname(&sys)
        let model = withUnsafePointer(to: &sys.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
        }
        let os = ProcessInfo.processInfo.operatingSystemVersion
        let body = "\n\n\n---\nThe Simplicity Challenge \(version) (\(build))\niPhone \(model), iOS \(os.majorVersion).\(os.minorVersion).\(os.patchVersion)"
        var c = URLComponents()
        c.scheme = "mailto"
        c.path = AppConfig.feedbackEmail
        c.queryItems = [URLQueryItem(name: "subject", value: "App feedback: The Simplicity Challenge"),
                        URLQueryItem(name: "body", value: body)]
        return c.url ?? URL(string: "mailto:\(AppConfig.feedbackEmail)")!
    }
}
