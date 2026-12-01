import SwiftUI

/// Mirrors the site's Membership section: free week, then annual or monthly.
struct PaywallView: View {
    var isPreview = false
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(\.dismiss) private var dismiss
    @State private var plan: MembershipPlan = .annual

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                hero
                plans
            }
        }
        .background(Color.white)
        .scrollIndicators(.hidden)
        .overlay(alignment: .topTrailing) {
            if isPreview {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.navy)
                        .frame(width: 34, height: 34)
                        .background(.white, in: Circle())
                }
                .padding(16)
                .accessibilityLabel("Close")
            }
        }
        .onChange(of: subscriptions.isSubscribed) { _, subscribed in
            if subscribed && isPreview { dismiss() }
        }
    }

    private var hero: some View {
        VStack(spacing: 18) {
            SimplifiedLogo(height: 40)
            ViralBadge()
            ChallengeTitle(size: 42)
            Text("Declutter in 15 minutes a day.")
                .font(Typeface.display(22))
                .foregroundStyle(Palette.navy)
            HStack(spacing: 0) {
                pillar("1", "Task a day")
                pillar("15", "Minutes or less")
                pillar("$0", "Required")
            }
            .padding(.top, 4)
        }
        .padding(.horizontal, 22)
        .padding(.top, 30)
        .padding(.bottom, 34)
        .frame(maxWidth: .infinity)
        .background(Palette.sky)
        .scallopedBottom(Palette.sky, radius: 12)
    }

    private func pillar(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(Typeface.display(34)).foregroundStyle(Palette.navy)
            Eyebrow(label, color: Palette.inkSoft, size: 9)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private var plans: some View {
        VStack(spacing: 14) {
            Eyebrow("Membership", color: Palette.french)
                .padding(.top, 36)
            Text("Start with a free week.")
                .font(Typeface.display(32))
                .foregroundStyle(Palette.navy)

            VStack(spacing: 10) {
                PlanRow(title: "Annual", detail: "per year, \(subscriptions.perMonthNote())",
                        price: subscriptions.price(for: .annual), badge: "Best value", isSelected: plan == .annual) {
                    plan = .annual
                }
                PlanRow(title: "Monthly", detail: "per month, cancel anytime",
                        price: subscriptions.price(for: .monthly), badge: nil, isSelected: plan == .monthly) {
                    plan = .monthly
                }
            }
            .padding(.top, 4)

            Text("less than one coffee a month")
                .font(Typeface.hand(24))
                .foregroundStyle(Palette.cobalt)
                .rotationEffect(.degrees(-2))

            Button {
                Task { await subscriptions.purchase(plan) }
            } label: {
                if subscriptions.isWorking { ProgressView().tint(.white) } else { Text("Start my free week") }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(subscriptions.isWorking)

            if let error = subscriptions.errorMessage {
                Text(error)
                    .font(Typeface.body(13))
                    .foregroundStyle(Palette.navy)
                    .multilineTextAlignment(.center)
            }

            Text("\(AppConfig.freeTrialDays) days free, then \(subscriptions.price(for: plan)) \(plan == .annual ? "a year" : "a month"). Billed through the App Store. Cancel anytime in Settings at least 24 hours before your free week ends.")
                .font(Typeface.body(12))
                .foregroundStyle(Palette.gray)
                .multilineTextAlignment(.center)

            if subscriptions.isPreviewMode {
                Text("Preview mode: no real charges until RevenueCat is connected.")
                    .font(Typeface.label(10))
                    .tracking(1)
                    .foregroundStyle(Palette.gold)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 18) {
                Button("Restore") { Task { await subscriptions.restore() } }
                Link("Terms", destination: AppConfig.termsURL)
                Link("Privacy", destination: AppConfig.privacyURL)
            }
            .font(Typeface.label(11))
            .tracking(1.8)
            .textCase(.uppercase)
            .foregroundStyle(Palette.gray)
            .padding(.top, 4)
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 34)
    }
}

private struct PlanRow: View {
    let title: String
    let detail: String
    let price: String
    let badge: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(isSelected ? Palette.navy : Palette.skyMid)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(title).font(Typeface.display(24)).foregroundStyle(Palette.navy)
                        if let badge {
                            Text(badge.uppercased())
                                .font(Typeface.label(9))
                                .tracking(1.6)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Palette.done, in: Capsule())
                        }
                    }
                    Text(detail).font(Typeface.body(13)).foregroundStyle(Palette.inkSoft)
                }
                Spacer()
                Text(price)
                    .font(Typeface.display(24))
                    .foregroundStyle(Palette.navy)
                    .monospacedDigit()
            }
            .padding(16)
            .background(isSelected ? Palette.sky : .white, in: RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(isSelected ? Palette.navy : Palette.skyMid, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
