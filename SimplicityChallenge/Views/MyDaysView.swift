import SwiftUI

struct MyDaysView: View {
    @Environment(TaskLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @State private var openEntry: DayEntry?
    @State private var toast: String?

    var body: some View {
        let today = library.calendar.entry(for: progress.today)
        let seasonEntries = library.calendar.seasonEntries(containing: progress.today)
        let doneEntries = progress.doneEntries(in: seasonEntries)
        let visible = seasonEntries.filter { $0.dayNumber <= today.dayNumber + 6 }.reversed()
        let saved = progress.savedKeys.compactMap { key in DayKey.date(from: key) }
            .filter { $0 <= progress.today }
            .map { library.calendar.entry(for: $0) }

        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow("\(today.season.name) \(Calendar.current.component(.year, from: today.seasonStart))")
                    Text("My days")
                        .font(Typeface.display(40))
                        .foregroundStyle(Palette.navy)
                }

                HStack(spacing: 10) {
                    StatTile(value: "\(doneEntries.count)", label: "Done", fill: Palette.carolina)
                    if progress.data.streaksOn {
                        StatTile(value: "\(progress.streak(asOf: progress.today))", label: "Streak", fill: Palette.doneSoft)
                    } else {
                        StatTile(value: "\(saved.count)", label: "Saved", fill: Palette.skyMid)
                    }
                    StatTile(value: "\(doneEntries.reduce(0) { $0 + $1.task.minutes })", label: "Minutes", fill: Palette.sky)
                }

                if !saved.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Eyebrow("Saved for later", color: Palette.cobalt)
                        ForEach(saved) { entry in
                            DayRow(entry: entry, todayNumber: today.dayNumber, isToday: entry.id == today.id, subtitleOverride: "Saved · \(entry.task.minutes) min") {
                                openEntry = entry
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Eyebrow("Every day, open anytime")
                    ForEach(Array(visible)) { entry in
                        let locked = entry.date > today.date
                        DayRow(entry: entry, todayNumber: today.dayNumber, isToday: entry.id == today.id, locked: locked) {
                            if locked {
                                showToast("Unlocks \(entry.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))")
                            } else {
                                openEntry = entry
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 32)
        }
        .background(Color.white)
        .sheet(item: $openEntry) { entry in
            DaySheet(entry: entry)
        }
        .overlay(alignment: .bottom) {
            if let toast {
                Text(toast)
                    .font(Typeface.body(14))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(Palette.navy, in: Capsule())
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    private func showToast(_ text: String) {
        withAnimation { toast = text }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { if toast == text { toast = nil } }
        }
    }
}

struct StatTile: View {
    let value: String
    let label: String
    let fill: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(Typeface.display(32))
                .foregroundStyle(Palette.navy)
                .monospacedDigit()
                .contentTransition(.numericText())
            Eyebrow(label, color: Palette.inkSoft, size: 10)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(fill, in: RoundedRectangle(cornerRadius: 4))
    }
}

struct DayRow: View {
    let entry: DayEntry
    let todayNumber: Int
    let isToday: Bool
    var locked = false
    var subtitleOverride: String?
    let action: () -> Void
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        let done = progress.isDone(entry)
        Button(action: action) {
            HStack(spacing: 14) {
                Text(String(format: "%02d", entry.dayNumber))
                    .font(Typeface.display(22))
                    .foregroundStyle(isToday ? Palette.cobalt : Palette.french)
                    .monospacedDigit()
                    .frame(width: 40, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.task.title)
                        .font(Typeface.body(16, medium: true))
                        .foregroundStyle(Palette.navy)
                        .lineLimit(1)
                    Text(subtitleOverride ?? subtitle)
                        .font(Typeface.body(13))
                        .foregroundStyle(Palette.gray)
                }
                Spacer(minLength: 8)
                ZStack {
                    if done {
                        Circle().fill(Palette.done)
                        Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
                    } else if locked {
                        Image(systemName: "lock.fill").font(.system(size: 11)).foregroundStyle(Palette.gray)
                    } else {
                        Circle().stroke(Palette.skyMid, lineWidth: 1.5)
                    }
                }
                .frame(width: 24, height: 24)
            }
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(locked ? 0.5 : 1)
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.rule).frame(height: 1) }
        .accessibilityLabel("\(entry.task.title), \(subtitle)\(done ? ", done" : "")")
    }

    private var subtitle: String {
        let date = isToday ? "Today" : entry.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
        return "\(date) · \(entry.task.minutes) min"
    }
}

struct DaySheet: View {
    let entry: DayEntry
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Eyebrow("Day \(entry.dayNumber) · \(entry.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))")
                TaskCard(entry: entry)
                TaskActions(entry: entry)
            }
            .padding(20)
            .padding(.top, 10)
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
    }
}
