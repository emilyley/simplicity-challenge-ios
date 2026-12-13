import UserNotifications
import Foundation
import UIKit
#if canImport(OneSignalFramework)
import OneSignalFramework
#endif

/// "Simplified news": opt-in pushes for launches and new challenges, sent by Emily's team
/// from the OneSignal dashboard (onesignal.com → Messages → New Push → "Subscribed Users").
///
/// Apple only allows marketing pushes to people who said yes (App Review 4.5.4), so nobody
/// is subscribed unless they switch "Simplified news" on in Me, and they can switch it off anytime.
/// Daily reminders and challenge start days are separate local notifications on the phone.
enum NewsPush {

    /// Off until AppConfig.oneSignalAppID is filled in; the Me toggle stays hidden until then.
    static var isAvailable: Bool {
        #if canImport(OneSignalFramework)
        return !AppConfig.oneSignalAppID.isEmpty
        #else
        return false
        #endif
    }

    /// Call once at launch. Keeps the subscription in line with the person's choice:
    /// even if they allowed notifications for daily reminders, they are NOT on the news list
    /// unless they turned it on.
    static func start(launchOptions: [UIApplication.LaunchOptionsKey: Any]?, optedIn: Bool) {
        #if canImport(OneSignalFramework)
        guard isAvailable else { return }
        OneSignal.initialize(AppConfig.oneSignalAppID, withLaunchOptions: launchOptions)
        apply(optedIn)
        #endif
    }

    /// Turn news on or off. Turning it on asks for notification permission if needed.
    @MainActor
    static func set(_ on: Bool) async -> Bool {
        #if canImport(OneSignalFramework)
        guard isAvailable else { return false }
        if on {
            let allowed = await ReminderScheduler.requestPermission()
            apply(allowed)
            return allowed
        }
        apply(false)
        #endif
        return false
    }

    private static func apply(_ on: Bool) {
        #if canImport(OneSignalFramework)
        if on {
            OneSignal.User.pushSubscription.optIn()
        } else {
            OneSignal.User.pushSubscription.optOut()
        }
        #endif
    }
}

/// Hands launch details to OneSignal (so a tapped news push opens the app correctly).
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    /// Set when the daily reminder opened the app, in case the screen wasn't up yet.
    @MainActor static var openTodayNext = false

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        NewsPush.start(launchOptions: launchOptions, optedIn: ProgressStore.savedNewsChoice())
        // OneSignal passes taps through to this delegate, so reminders still open Today.
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    /// Every open lands on My Tasks, but tapping the daily reminder opens Today (Emily, Dec 12).
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        let id = response.notification.request.identifier
        if id.hasPrefix("daily-") || id.hasPrefix("challenge-") {
            await MainActor.run {
                AppDelegate.openTodayNext = true
                NotificationCenter.default.post(name: .openToday, object: nil)
            }
        }
    }
}
