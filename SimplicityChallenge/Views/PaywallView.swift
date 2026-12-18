import SwiftUI
import StoreKit

/// Free week, navy (screen 5B, Emily's pick Dec 12): the win and a 3-line timeline in the
/// scalloped navy, two plans, a reminder switch (on by default: a heads-up 2 days before the
/// free week ends), one button.
struct PaywallView: View {
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router
    @State private var plan: MembershipPlan = .annual
    @State private var showRedeem = false

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }.scrollIndicators(.hidden)   // bigger iPhone text sizes
        }
        .background(Color.white)
        .offerCodeRedemption(isPresented: $showRedeem) { _ in
            Task { await subscriptions.codeRedeemed() }
        }
    }

    private var content: some View {
        VStack(spacing: 0) {
            VStack(spacing: 16) {
                Eyebrow("Day one, done", color: Palette.goldLight)
                Text("Loved that?\nKeep going with a free\u{00A0}week.")
                    .font(Typeface.display(28))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                VStack(alignment: .leading, spacing: 12) {
                    timelineRow("Today", "Everything unlocked")
                    timelineRow("Day 5", "We'll remind you")
                    timelineRow("Day 7", "Your plan starts")
                }
                .frame(maxWidth: 300, alignment: .leading)
                .padding(.top, 4)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 40)
            .padding(.bottom, 30)
            .frame(maxWidth: .infinity)
            .background(Palette.brand.ignoresSafeArea(edges: .top))
            .scallopedBottom(Palette.brand)

            VStack(spacing: 14) {
                PlanRow(title: "Annual", badge: "Save 37%", detail: "Best value, \(subscriptions.perMonthNote())",
                        price: subscriptions.price(for: .annual), isSelected: plan == .annual) { plan = .annual }
                PlanRow(title: "Monthly", detail: "Cancel anytime",
                        price: subscriptions.price(for: .monthly), isSelected: plan == .monthly) { plan = .monthly }

                Toggle(isOn: Binding(get: { progress.data.trialReminderOn },
                                     set: { on in progress.update { $0.trialReminderOn = on } })) {
                    Text("Remind me 2 days before my free week\u{00A0}ends")
                        .font(Typeface.body(14))
                        .foregroundStyle(Palette.navy)
                }
                .tint(Palette.brand)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Palette.carolinaWash)

                Button {
                    Task { await start() }
                } label: {
                    if subscriptions.isWorking { ProgressView().tint(.white) } else { Text("Start my free week") }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(subscriptions.isWorking)
                .padding(.top, 2)

                // Right under the button, readable, and named (Brady's review, Dec 18).
                Text("Simplicity Challenge membership: \(AppConfig.freeTrialDays) days free, then \(subscriptions.price(for: plan)) \(plan == .annual ? "a year" : "a month"). Cancel anytime in\u{00A0}Settings.")
                    .font(Typeface.body(13))
                    .foregroundStyle(Palette.navy)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Button("Not now") {
                    progress.update { $0.declinedFreeWeek = true }
                    router.showPaywall = false
                }
                .buttonStyle(TextLinkStyle(minHeight: 36))

                if let error = subscriptions.errorMessage {
                    Text(error)
                        .font(Typeface.body(13))
                        .foregroundStyle(Palette.navy)
                        .multilineTextAlignment(.center)
                }
                if subscriptions.isPreviewMode {
                    Text("Preview mode: no real charges until RevenueCat is connected.")
                        .font(Typeface.body(12))
                        .foregroundStyle(Palette.goldInk)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 34)

            Spacer(minLength: 12)

            VStack(spacing: 8) {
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
                .font(Typeface.body(11))
                .foregroundStyle(Palette.gray)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.bottom, 16)
        }
    }

    private func timelineRow(_ when: String, _ what: String) -> some View {
        HStack(spacing: 12) {
            Text(when.uppercased())
                .font(.custom("BrandonGrotesque-Bold", size: 10))
                .tracking(1.6)
                .foregroundStyle(Palette.goldLight)
                .frame(width: 62, alignment: .leading)
            Circle().fill(.white).frame(width: 9, height: 9)
            Text(what)
                .font(Typeface.body(15))
                .foregroundStyle(.white)
        }
        .accessibilityElement(children: .combine)
    }

    /// Starts the free week; remembers when, for the heads-up 2 days before it ends.
    private func start() async {
        await subscriptions.purchase(plan)
        guard subscriptions.isSubscribed else { return }
        let now = progress.now
        progress.update { $0.trialStarted = now }
        if progress.data.trialReminderOn {
            _ = await ReminderScheduler.requestPermission()
            ReminderScheduler.reschedule(progress: progress, library: library)
        }
    }

    @Environment(ContentLibrary.self) private var library
}

private struct PlanRow: View {
    let title: String
    var badge: String? = nil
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
                // Name and subline: a little air between them (Emily, Dec 9 TestFlight pass).
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(title).font(Typeface.body(17, medium: true)).foregroundStyle(Palette.navy)
                        if let badge {
                            Text(badge.uppercased())
                                .font(.custom("BrandonGrotesque-Bold", size: 9.5))
                                .tracking(1.4)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(Palette.goldInk, in: RoundedRectangle(cornerRadius: Metrics.pillRadius))
                        }
                    }
                    Text(detail).font(Typeface.body(13)).foregroundStyle(Palette.inkSoft)
                }
                Spacer()
                Text(price)
                    .font(Typeface.body(17, medium: true))
                    .foregroundStyle(Palette.navy)
                    .monospacedDigit()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(minHeight: 72)
            .background(isSelected ? Palette.sky : .white)
            .overlay(Rectangle().stroke(isSelected ? Palette.navy : Palette.rule, lineWidth: isSelected ? 1.5 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
