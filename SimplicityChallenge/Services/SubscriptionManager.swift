import Foundation
import Observation
import RevenueCat

enum MembershipPlan: String, CaseIterable, Identifiable {
    case annual, monthly
    var id: String { rawValue }
}

/// Talks to RevenueCat. Until an API key is set in AppConfig, runs in
/// Preview mode so the whole app can be tried without real purchases.
@Observable
final class SubscriptionManager {
    var isSubscribed = false
    var hasLoaded = false
    var isWorking = false
    var errorMessage: String?
    var activePlanName: String?

    private var annualPackage: Package?
    private var monthlyPackage: Package?

    @ObservationIgnored private let previewKey = "preview.subscribed"
    /// Test builds, "Start over": act as not subscribed (even with a sandbox membership)
    /// until they tap "Start my free week" or "Restore", so the paywall shows again.
    @ObservationIgnored private let replayKey = "replay.hideMembership"
    private var hidingForReplay: Bool { UserDefaults.standard.bool(forKey: replayKey) }

    func startReplay() {
        UserDefaults.standard.set(true, forKey: replayKey)
        isSubscribed = false
        activePlanName = nil
    }

    private func endReplay() { UserDefaults.standard.removeObject(forKey: replayKey) }

    var isPreviewMode: Bool { !AppConfig.revenueCatIsConfigured }

    init() {
        if isPreviewMode {
            isSubscribed = UserDefaults.standard.bool(forKey: previewKey)
            activePlanName = isSubscribed ? "Preview membership" : nil
            hasLoaded = true
        } else {
            Purchases.logLevel = .warn
            Purchases.configure(withAPIKey: AppConfig.revenueCatAPIKey)
            // Live updates, e.g. a family member's membership shared through Family Sharing
            // (or a renewal on another device) unlocks the app without a relaunch.
            Task { @MainActor [weak self] in
                for await info in Purchases.shared.customerInfoStream { self?.apply(info) }
            }
        }
    }

    @MainActor
    func refresh() async {
        guard !isPreviewMode else { return }
        do {
            let info = try await Purchases.shared.customerInfo()
            apply(info)
        } catch {
            errorMessage = "We couldn't check your membership. Please try again."
        }
        hasLoaded = true
        if let offerings = try? await Purchases.shared.offerings() {
            annualPackage = offerings.current?.annual
            monthlyPackage = offerings.current?.monthly
        }
    }

    @MainActor
    func purchase(_ plan: MembershipPlan) async {
        errorMessage = nil
        endReplay()
        if isPreviewMode {
            setPreviewSubscribed(true, plan: plan)
            return
        }
        guard let package = package(for: plan) else {
            errorMessage = "The App Store isn't responding. Please try again in a moment."
            return
        }
        isWorking = true
        defer { isWorking = false }
        do {
            let result = try await Purchases.shared.purchase(package: package)
            if !result.userCancelled { apply(result.customerInfo) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    func restore() async {
        errorMessage = nil
        endReplay()
        if isPreviewMode {
            setPreviewSubscribed(true, plan: .annual)
            return
        }
        isWorking = true
        defer { isWorking = false }
        do {
            let info = try await Purchases.shared.restorePurchases()
            apply(info)
            if !isSubscribed { errorMessage = "We didn't find a membership on this Apple ID." }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// After Apple's "Redeem code" sheet closes (influencer and promo codes made in App Store
    /// Connect as Offer Codes). RevenueCat sees the purchase on its own; this re-reads it so
    /// the paywall closes right away.
    @MainActor
    func codeRedeemed() async {
        guard !isPreviewMode else { return }
        try? await Task.sleep(for: .seconds(1))
        await refresh()
    }

    /// Test builds: lets you see the paywall again.
    func signOutOfPreview() {
        guard isPreviewMode else { return }
        setPreviewSubscribed(false, plan: nil)
    }

    func price(for plan: MembershipPlan) -> String {
        if let p = package(for: plan) { return p.storeProduct.localizedPriceString }
        return plan == .annual ? AppConfig.fallbackAnnualPrice : AppConfig.fallbackMonthlyPrice
    }

    func perMonthNote() -> String {
        if let p = annualPackage, let monthly = p.storeProduct.localizedPricePerMonth {
            return "about \(monthly) a month"
        }
        return AppConfig.fallbackAnnualPerMonth
    }

    private func package(for plan: MembershipPlan) -> Package? {
        plan == .annual ? annualPackage : monthlyPackage
    }

    private func apply(_ info: CustomerInfo) {
        // Prefer the named entitlement, but any active one counts, so a renamed
        // entitlement in RevenueCat never locks members out. Family Sharing: a shared
        // membership arrives as an active entitlement (ownershipType .familyShared), so it
        // counts the same. The switch itself is per product in App Store Connect.
        let entitlement = info.entitlements[AppConfig.entitlementID]?.isActive == true
            ? info.entitlements[AppConfig.entitlementID]
            : info.entitlements.active.values.first
        isSubscribed = entitlement?.isActive == true && !hidingForReplay
        if isSubscribed, let id = entitlement?.productIdentifier {
            let plan = id.localizedCaseInsensitiveContains("month") ? "Monthly" : "Annual"
            activePlanName = entitlement?.ownershipType == .familyShared ? "\(plan), shared by family" : plan
        } else {
            activePlanName = nil
        }
    }

    private func setPreviewSubscribed(_ on: Bool, plan: MembershipPlan?) {
        isSubscribed = on
        activePlanName = on ? "Preview membership" : nil
        UserDefaults.standard.set(on, forKey: previewKey)
    }
}
