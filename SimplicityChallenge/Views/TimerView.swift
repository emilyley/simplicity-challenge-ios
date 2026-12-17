import ActivityKit
import AppIntents
import SwiftUI
import UIKit
import WidgetKit

/// Optional 15-minute timer (screen 9). "Done early!" marks the task done.
struct TimerView: View {
    let ref: TaskRef
    var onDone: () -> Void

    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss
    @State private var remaining: TimeInterval = 15 * 60
    @State private var endDate: Date?
    @State private var showTimesUp = false

    private let total: TimeInterval = 15 * 60

    var body: some View {
        let task = library.task(ref)
        VStack(spacing: 0) {
            ScallopHeader(date: progress.today)
                .overlay(alignment: .topLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.navy)
                            .frame(width: 34, height: 34)
                            .background(.white, in: Circle())
                    }
                    .padding(.leading, Metrics.margin)
                    .accessibilityLabel("Close timer")
                }
            VStack(spacing: 16) {
                Eyebrow("15-minute timer", color: Palette.goldInk)
                // The task in Figtree Bold caps with the card's balanced lines (Emily, Dec 15:
                // Butler means a page, Figtree caps mean a task).
                BoldTitle.view(BoldTitle.layout(task, in: CGSize(width: 300, height: 90), largest: 21, stack: false),
                               color: Palette.navy)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 300)
                TimerRing(elapsed: 1 - remaining / total, timeString: timeString)
                    .padding(.vertical, 6)
                HStack(spacing: Metrics.buttonGap) {
                    Button(toggleTitle) { toggle() }
                        .buttonStyle(TintButtonStyle(color: Palette.brand))
                    Button("Done early!") { finish() }
                        .buttonStyle(SmallFilledButtonStyle(fill: Palette.brand))
                }
                Text("A gentle buzz at 0:00. Your screen stays awake.")
                    .font(Typeface.body(13))
                    .foregroundStyle(Palette.gray)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 34)
            Spacer()
        }
        .background(Color.white)
        .onAppear {
            toggle()
            UIApplication.shared.isIdleTimerDisabled = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            TimerActivity.end()
        }
        // Pause or resume from the Lock Screen.
        .onReceive(NotificationCenter.default.publisher(for: .timerStateChanged)) { _ in
            Task { @MainActor in
                guard let state = TimerActivity.current?.content.state else { return }
                endDate = state.endDate
                remaining = state.endDate.map { max(0, $0.timeIntervalSinceNow) } ?? state.remaining
            }
        }
        // "Mark it done" from the Lock Screen.
        .onReceive(NotificationCenter.default.publisher(for: .pendingDoneArrived)) { _ in
            progress.mergePendingDone()
            if progress.isDone(ref) { finish() }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                tick()
            }
        }
        .sensoryFeedback(.success, trigger: showTimesUp)
        .alert("Time! Mark it done?", isPresented: $showTimesUp) {
            Button("Mark it done") { finish() }
            Button("Not yet", role: .cancel) { dismiss() }
        }
    }

    private var toggleTitle: String {
        if endDate != nil { return "Pause" }
        return remaining == total ? "Start" : "Resume"
    }

    private var timeString: String {
        let s = Int(remaining.rounded(.up))
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    private func toggle() {
        if let end = endDate {
            remaining = max(0, end.timeIntervalSinceNow)
            endDate = nil
        } else if remaining > 0 {
            endDate = Date().addingTimeInterval(remaining)
        }
        // The countdown on the Lock Screen and in the Dynamic Island follows along.
        TimerActivity.show(title: library.task(ref).title, refKey: ref.key,
                           state: .init(endDate: endDate, remaining: remaining))
    }

    private func tick() {
        guard let end = endDate else { return }
        remaining = max(0, end.timeIntervalSinceNow)
        if remaining == 0 {
            endDate = nil
            showTimesUp = true
            TimerActivity.show(title: library.task(ref).title, refKey: ref.key,
                               state: .init(endDate: nil, remaining: 0))
        }
    }

    private func finish() {
        TimerActivity.end()
        dismiss()
        onDone()
    }
}

// MARK: - Live Activity (screen 23)

/// The timer as a Live Activity. Keep in step with the widget's copy in SimplicityWidget.swift.
struct TimerActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// Set while running; nil while paused.
        var endDate: Date?
        /// Seconds left when paused.
        var remaining: Double
    }
    var title: String
    var refKey: String
}

enum TimerActivity {
    static var current: Activity<TimerActivityAttributes>? {
        Activity<TimerActivityAttributes>.activities.first
    }

    /// Starts the Live Activity, or updates the one already showing.
    static func show(title: String, refKey: String, state: TimerActivityAttributes.ContentState) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let content = ActivityContent(state: state, staleDate: nil)
        if let activity = current, activity.attributes.refKey == refKey {
            Task { await activity.update(content) }
        } else {
            end()
            _ = try? Activity.request(attributes: TimerActivityAttributes(title: title, refKey: refKey),
                                      content: content, pushType: nil)
        }
    }

    static func end() {
        for activity in Activity<TimerActivityAttributes>.activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }
}

/// Pause or resume from the Lock Screen (runs here, in the app).
struct TimerPauseIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Pause or resume the timer"
    static var isDiscoverable: Bool = false
    init() {}

    func perform() async throws -> some IntentResult {
        for activity in Activity<TimerActivityAttributes>.activities {
            let s = activity.content.state
            let next: TimerActivityAttributes.ContentState = s.endDate != nil
                ? .init(endDate: nil, remaining: max(0, s.endDate!.timeIntervalSinceNow))
                : .init(endDate: Date().addingTimeInterval(s.remaining), remaining: s.remaining)
            await activity.update(ActivityContent(state: next, staleDate: nil))
        }
        await MainActor.run { NotificationCenter.default.post(name: .timerStateChanged, object: nil) }
        return .result()
    }
}

/// Mark it done without unlocking (runs here, in the app).
struct TimerDoneIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Mark it done"
    static var isDiscoverable: Bool = false
    @Parameter(title: "Task") var refKey: String
    init() {}
    init(refKey: String) { self.refKey = refKey }

    func perform() async throws -> some IntentResult {
        if let group = UserDefaults(suiteName: PendingDone.appGroup) {
            var pending = group.dictionary(forKey: PendingDone.key) as? [String: Double] ?? [:]
            pending[refKey] = Date().timeIntervalSince1970
            group.set(pending, forKey: PendingDone.key)
        }
        for activity in Activity<TimerActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        await MainActor.run { NotificationCenter.default.post(name: .pendingDoneArrived, object: nil) }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

extension Notification.Name {
    /// The timer was paused or resumed from the Lock Screen.
    static let timerStateChanged = Notification.Name("timerStateChanged")
}


/// The timer ring (Emily, Dec 17: "really fun"). The ring fills clockwise from the top in an
/// ombre of the app icon's 12 colors, a white dot rides its front, and 12 dots light up one at
/// a time as the minutes pass, so 0:00 is the whole rainbow.
struct TimerRing: View {
    let elapsed: Double          // 0 at start, 1 at 0:00
    let timeString: String

    private var lit: Int { min(12, Int((elapsed * 12).rounded(.down))) }

    var body: some View {
        ZStack {
            Circle().stroke(Palette.brand.tint(0.10), lineWidth: 13)
                .frame(width: 236, height: 236)
            // The ring fills with the rainbow as time passes, an ombre of the icon's 12 colors
            // that is a full circle at 0:00 (Emily, Dec 17).
            Circle()
                .trim(from: 0, to: max(elapsed, 0.001))
                .stroke(AngularGradient(colors: HappyStripe.all, center: .center,
                                        startAngle: .degrees(0), endAngle: .degrees(360)),
                        style: StrokeStyle(lineWidth: 13, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .frame(width: 236, height: 236)
            // The white dot at the ring's front, rimmed in the color it has reached.
            Circle().fill(.white)
                .overlay(Circle().stroke(HappyStripe.all[min(11, Int(elapsed * 12))], lineWidth: 3))
                .frame(width: 20, height: 20)
                .offset(y: -118)
                .rotationEffect(.degrees(360 * elapsed))
            ForEach(0..<12, id: \.self) { i in
                Group {
                    if i < lit {
                        Circle().fill(HappyStripe.all[i]).frame(width: 16, height: 16)
                            .transition(.scale.combined(with: .opacity))
                    } else {
                        Circle().stroke(Color(hex: 0xD5DCE6), lineWidth: 1.5).frame(width: 14, height: 14)
                    }
                }
                .offset(y: -141)
                .rotationEffect(.degrees(Double(i) * 30))
            }
            VStack(spacing: 2) {
                Text(timeString)
                    .font(Typeface.display(60))
                    .foregroundStyle(Palette.navy)
                    .monospacedDigit()
                Eyebrow("left", color: Palette.gray, size: 10)
            }
        }
        .frame(width: 300, height: 300)
        .animation(.spring(duration: 0.5, bounce: 0.4), value: lit)
        .sensoryFeedback(.impact(weight: .light), trigger: lit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(timeString) left")
    }
}
