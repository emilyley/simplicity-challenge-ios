import SwiftUI

/// The first-open walkthrough (Emily, Dec 18): five steps, everything dimmed but the one thing
/// being shown, a white card with an X to close. Next or a swipe left moves on, a swipe right
/// goes back. Runs once, on the Today tab, the first time a task card is showing.
enum WalkTarget: Hashable, CaseIterable {
    case card, buttons, myTasks, bonus, me
}

struct WalkAnchorsKey: PreferenceKey {
    static let defaultValue: [WalkTarget: Anchor<CGRect>] = [:]
    static func reduce(value: inout [WalkTarget: Anchor<CGRect>], nextValue: () -> [WalkTarget: Anchor<CGRect>]) {
        value.merge(nextValue()) { _, new in new }
    }
}

extension View {
    /// Marks a view the walkthrough can spotlight.
    func walkAnchor(_ target: WalkTarget) -> some View {
        anchorPreference(key: WalkAnchorsKey.self, value: .bounds) { [target: $0] }
    }
}

struct WalkStep {
    let target: WalkTarget?   // nil: the welcome card, nothing spotlighted
    let title: String
    let text: String
}

enum Walkthrough {
    static let seenKey = "sawWalkthrough"

    static let steps: [WalkStep] = [
        // A welcome first, before the tour (Emily, Dec 18).
        WalkStep(target: nil, title: "Welcome to\nThe Simplicity Challenge.",
                 text: "One small task a day, all year.\nHere’s a quick tour of how it works."),
        WalkStep(target: .card, title: "Here’s today’s task.",
                 text: "This is what you’ll see when you open the app. One new task every morning, 15 minutes, $0. Swipe the card for the steps."),
        WalkStep(target: .buttons, title: "Then get going.",
                 text: "Mark it done, save it for later, or start the 15-min timer. If it doesn’t apply to your life, skip it, and your streak stays."),
        WalkStep(target: .myTasks, title: "Your list lives here.",
                 text: "My Tasks holds what you’ve done and what you’ve saved for later."),
        WalkStep(target: .bonus, title: "Want more? Bonus Rounds.",
                 text: "Ten tasks, one theme, done at your own pace.\nStart one anytime."),
        WalkStep(target: .me, title: "Earn gold stars.",
                 text: "Keep your streak going and hit milestones to earn gold stars. Your collection lives in Me."),
    ]
}

struct WalkthroughOverlay: View {
    let anchors: [WalkTarget: Anchor<CGRect>]
    var onFinish: () -> Void

    @State private var index = 0
    private let tipHeight: CGFloat = 230

    var body: some View {
        GeometryReader { proxy in
            let step = Walkthrough.steps[index]
            let size = proxy.size
            if step.target == nil {
                // The welcome: everything dimmed, the card in the middle.
                ZStack {
                    Color.black.opacity(0.62)
                        .contentShape(Rectangle())
                        .onTapGesture { }
                        .accessibilityHidden(true)
                    tip(step)
                        .padding(.horizontal, Metrics.margin)
                }
            } else if let target = step.target, let anchor = anchors[target] {
                let spot = proxy[anchor].insetBy(dx: -6, dy: -6)
                ZStack(alignment: .topLeading) {
                    // Dim everything but the spot.
                    Color.black.opacity(0.62)
                        .mask {
                            ZStack {
                                Rectangle()
                                RoundedRectangle(cornerRadius: 12)
                                    .frame(width: spot.width, height: spot.height)
                                    .position(x: spot.midX, y: spot.midY)
                                    .blendMode(.destinationOut)
                            }
                            .compositingGroup()
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { }   // nothing underneath is tappable mid-tour
                        .accessibilityHidden(true)

                    tip(step)
                        .padding(.horizontal, Metrics.margin)
                        .frame(width: size.width)
                        .offset(y: tipY(spot: spot, in: size))
                }
                .gesture(
                    DragGesture(minimumDistance: 24).onEnded { value in
                        if value.translation.width < -40 { next() }
                        else if value.translation.width > 40, index > 0 { withAnimation(.easeInOut(duration: 0.25)) { index -= 1 } }
                    }
                )
                .animation(.easeInOut(duration: 0.25), value: index)
            } else {
                // Its target isn't on screen (say, no task today): end quietly.
                Color.clear.onAppear(perform: onFinish)
            }
        }
        .ignoresSafeArea()
    }

    /// Below the spot when it sits in the top half, above it otherwise; always on screen.
    private func tipY(spot: CGRect, in size: CGSize) -> CGFloat {
        if spot.midY < size.height / 2 {
            return min(spot.maxY + 12, size.height - tipHeight - 24)
        }
        return max(spot.minY - 12 - tipHeight, 60)
    }

    private func tip(_ step: WalkStep) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(index == 0 ? "Welcome" : "\(index) of \(Walkthrough.steps.count - 1)")
                    .font(Typeface.label(10))
                    .tracking(2.2)
                    .textCase(.uppercase)
                    .foregroundStyle(Palette.gray)
                Spacer()
                Button(action: onFinish) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.brand)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.trailing, -12)
                .accessibilityLabel("Close the tour")
            }
            .frame(height: 28)
            HStack(alignment: .center, spacing: 10) {
                if step.target == .me {
                    // A real gold star on the gold star step (Emily, Dec 18).
                    StarShape().fill(StickerView.foil).frame(width: 30, height: 30)
                        .offset(y: -4)   // sits level with the words (Emily, Dec 18)
                }
                Text(step.title)
                    .font(Typeface.display(24))
                    .foregroundStyle(Palette.brand)
                    .lineLimit(step.target == nil ? 2 : nil)
                    .minimumScaleFactor(0.8)   // "The Simplicity Challenge." stays on one line
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(step.target == nil ? step.text : step.text.noWidow)
                .font(Typeface.body(15))
                .lineSpacing(2)
                .foregroundStyle(Palette.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                HStack(spacing: 6) {
                    ForEach(1..<Walkthrough.steps.count, id: \.self) { i in
                        Circle()
                            .fill(i == index ? Palette.brand : Palette.brand.opacity(0.22))
                            .frame(width: 7, height: 7)
                    }
                }
                .accessibilityHidden(true)
                Spacer()
                Button(index == 0 ? "Show me" : index == Walkthrough.steps.count - 1 ? "Let’s go" : "Next", action: next)
                    .buttonStyle(PillButtonStyle(fill: Palette.brand))
            }
            .padding(.top, 4)
        }
        .padding(18)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .contain)
    }

    private func next() {
        if index < Walkthrough.steps.count - 1 {
            withAnimation(.easeInOut(duration: 0.25)) { index += 1 }
        } else {
            onFinish()
        }
    }
}
