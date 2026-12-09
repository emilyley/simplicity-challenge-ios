import SwiftUI
import UIKit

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
                Eyebrow("15-minute timer", color: Palette.gold)
                Text(task.title.noWidow)
                    .font(Typeface.display(24))
                    .foregroundStyle(Palette.navy)
                    .multilineTextAlignment(.center)
                ZStack {
                    Circle().stroke(Palette.brand.tint(0.10), lineWidth: 10)
                    Circle()
                        .trim(from: 0, to: remaining / total)
                        .stroke(Palette.brand, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 2) {
                        Text(timeString)
                            .font(Typeface.display(44))
                            .foregroundStyle(Palette.navy)
                            .monospacedDigit()
                        Eyebrow("left", color: Palette.gray, size: 10)
                    }
                }
                .frame(width: 220, height: 220)
                .padding(.vertical, 12)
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
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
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
    }

    private func tick() {
        guard let end = endDate else { return }
        remaining = max(0, end.timeIntervalSinceNow)
        if remaining == 0 {
            endDate = nil
            showTimesUp = true
        }
    }

    private func finish() {
        dismiss()
        onDone()
    }
}
