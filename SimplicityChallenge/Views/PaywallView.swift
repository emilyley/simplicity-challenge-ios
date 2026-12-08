import SwiftUI
import StoreKit

/// Free week (screen 5): the win and the offer in the scalloped blue, then two plans and one button.
struct PaywallView: View {
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router
    @State private var plan: MembershipPlan = .annual
    @State private var showRedeem = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 16) {
                Eyebrow("Day one, done", color: Palette.gold)
                Text("Loved that? Keep going with a free week.")
                    .font(Typeface.display(Metrics.heroTitle))
                    .foregroundStyle(Palette.navy)
                    .multilineTextAlignment(.center)
                Text("A new 15-minute task every day, plus challenges whenever you want more.")
                    .font(Typeface.body(15))
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 46)
            .padding(.bottom, 34)
            .frame(maxWidth: .infinity)
            .background(Palette.sky.ignoresSafeArea(edges: .top))
            .scallopedBottom(Palette.sky)

            VStack(spacing: 12) {
                PlanRow(title: "Annual", detail: "Best value, \(subscriptions.perMonthNote())",
                        price: subscriptions.price(for: .annual), isSelected: plan == .annual) { plan = .annual }
                PlanRow(title: "Monthly", detail: "Cancel anytime",
                        price: subscriptions.price(for: .monthly), isSelected: plan == .monthly) { plan = .monthly }

                Button {
                    Task { await subscriptions.purchase(plan) }
                } label: {
                    if subscriptions.isWorking { ProgressView().tint(.white) } else { Text("Start my free week") }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(subscriptions.isWorking)
                .padding(.top, 8)

                Button("Not now") {
                    progress.update { $0.declinedFreeWeek = true }
                    router.showPaywall = false
                }
                .font(Typeface.body(15, medium: true))   // plain words, no wide letter spacing
                .foregroundStyle(Palette.navy)
                .frame(minHeight: 36)

                if let error = subscriptions.errorMessage {
                    Text(error)
                        .font(Typeface.body(13))
                        .foregroundStyle(Palette.navy)
                        .multilineTextAlignment(.center)
                }
                if subscriptions.isPreviewMode {
                    Text("Preview mode: no real charges until RevenueCat is connected.")
                        .font(Typeface.label(10))
                        .tracking(1)
                        .foregroundStyle(Palette.gold)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 34)

            Spacer(minLength: 12)

            VStack(spacing: 8) {
                Text("\(AppConfig.freeTrialDays) days free, then \(subscriptions.price(for: plan)) \(plan == .annual ? "a year" : "a month"). Cancel anytime in Settings.")
                    .font(Typeface.body(12))
                    .foregroundStyle(Palette.gray)
                    .multilineTextAlignment(.center)
                HStack(spacing: 6) {
                    Button("Restore") { Task { await subscriptions.restore() } }
                    Text("·")
                    Button("Redeem code") { showRedeem = true }
                        .disabled(subscriptions.isPreviewMode)
                    Text("·")
                    Link("Terms", destination: AppConfig.termsURL)
                    Text("·")
                    Link("Privacy", destination: AppConfig.privacyURL)
                }
                .font(Typeface.body(12))
                .foregroundStyle(Palette.gray)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.bottom, 16)
        }
        .background(Color.white)
        .offerCodeRedemption(isPresented: $showRedeem) { _ in
            Task { await subscriptions.codeRedeemed() }
        }
    }
}

private struct PlanRow: View {
    let title: String
    let detail: String
    let price: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(isSelected ? Palette.navy : Palette.carolina)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Typeface.display(24)).foregroundStyle(Palette.navy)
                    Text(detail).font(Typeface.body(13)).foregroundStyle(Palette.inkSoft)
                }
                Spacer()
                Text(price)
                    .font(Typeface.display(24))
                    .foregroundStyle(Palette.navy)
                    .monospacedDigit()
            }
            .padding(16)
            .background(.white, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(isSelected ? Palette.navy : Palette.rule, lineWidth: isSelected ? 1.5 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
