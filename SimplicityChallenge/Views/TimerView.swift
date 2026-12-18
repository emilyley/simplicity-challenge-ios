import ActivityKit
import AppIntents
import AudioToolbox
import SwiftUI
import UIKit
import WidgetKit

/// Optional 15-minute timer (screen 9). "Done" marks the task done; it waits for Start.
struct TimerView: View {
    let ref: TaskRef
    var onDone: () -> Void

    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss
    @State private var remaining: TimeInterval = 15 * 60
    @State private var endDate: Date?
    @State private var showTimesUp = false
    @State private var celebrate = false
    @State private var doneBurst = 0
    @State private var finishing = false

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
                    // The next thing to tap is the dark button: Start (or Resume) before the
                    // timer runs, Done while it's running (Laura, Dec 18).
                    if endDate == nil {
                        Button(toggleTitle) { toggle() }
                            .buttonStyle(SmallFilledButtonStyle(fill: Palette.brand))
                        Button("Done") { doneTapped() }
                            .buttonStyle(TintButtonStyle(color: Palette.brand))
                    } else {
                        Button(toggleTitle) { toggle() }
                            .buttonStyle(TintButtonStyle(color: Palette.brand))
                        Button("Done") { doneTapped() }
                            .buttonStyle(SmallFilledButtonStyle(fill: Palette.brand))
                    }
                }
                Text("A chime at 0:00. Your screen stays awake.")
                    .font(Typeface.body(13))
                    .foregroundStyle(Palette.gray)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 34)
            Spacer()
        }
        .background(Color.white)
        .onAppear {
            // Waits for Start (Emily, Dec 18, last test).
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
            // A chime and confetti, then the question (Emily, Dec 18).
            celebrate = true
            AudioServicesPlaySystemSound(1025)
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1.4))
                showTimesUp = true
            }
            TimerActivity.show(title: library.task(ref).title, refKey: ref.key,
                               state: .init(endDate: nil, remaining: 0))
        }
    }

    /// Done on the timer: the buzz and the confetti right here, then the done screen (Emily, Dec 18).
    private func doneTapped() {
        guard !finishing else { return }   // one tap counts once
        finishing = true
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        doneBurst += 1
        endDate = nil
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.1))
            finish()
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
/// ombre of the app icon's 12 colors, with a white dot riding its front, so 0:00 is the whole
/// rainbow. No dots around it (Emily: the rainbow is enough).
struct TimerRing: View {
    let elapsed: Double          // 0 at start, 1 at 0:00
    let timeString: String

    var body: some View {
        ZStack {
            Circle().stroke(Palette.brand.tint(0.10), lineWidth: 13)
                .frame(width: 236, height: 236)
            // Starts as a rainbow all the way around, in the order of the icon's dots (navy at
            // the top, then clockwise through the blues, greens, yellow and pinks). As time
            // runs out, the used part disappears; each color stays in its place (Emily, Dec 18).
            Circle()
                .trim(from: min(elapsed, 0.999), to: 1)
                .stroke(AngularGradient(colors: HappyStripe.all + [HappyStripe.all[0]], center: .center,   // pink blends back into navy at the top (Emily, Dec 18)
                                        startAngle: .degrees(0), endAngle: .degrees(360)),
                        lineWidth: 13)
                .rotationEffect(.degrees(-90))
                .frame(width: 236, height: 236)
            // The white dot at the ring's front, rimmed in the color it has reached.
            Circle().fill(.white)
                .overlay(Circle().stroke(HappyStripe.all[min(11, Int(elapsed * 12))], lineWidth: 3))
                .frame(width: 20, height: 20)
                .offset(y: -118)
                .rotationEffect(.degrees(360 * elapsed))
            VStack(spacing: 2) {
                Text(timeString)
                    .font(Typeface.display(60))
                    .foregroundStyle(Palette.navy)
                    .monospacedDigit()
                Eyebrow("left", color: Palette.gray, size: 10)
            }
        }
        .frame(width: 260, height: 260)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(timeString) left")
    }
}
