import SwiftUI

/// The task card from the site's phone: pinstripe top, chips, serif title,
/// numbered steps, "Give yourself permission" note, scalloped bottom.
struct TaskCard: View {
    let entry: DayEntry

    private var task: ChallengeTask { entry.task }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Pinstripes()
                .frame(height: 8)

            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 6) {
                    Chip("\(task.minutes) min")
                    Chip("$0", fill: Palette.carolina, stroke: Palette.carolina)
                    Chip(entry.season.name)
                }

                VStack(alignment: .leading, spacing: 8) {
                    if let theme = task.theme {
                        Eyebrow(themeLine(theme), color: Palette.cobalt, size: 10)
                    }
                    Text(task.title)
                        .font(Typeface.display(30))
                        .foregroundStyle(Palette.navy)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let why = task.why {
                    Text(why)
                        .font(Typeface.body(16))
                        .foregroundStyle(Palette.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(task.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            StepNumber(number: index + 1)
                            Text(step)
                                .font(Typeface.body(16))
                                .foregroundStyle(Palette.navy)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.top, 2)
                        }
                    }
                }

                if let permission = task.permission {
                    VStack(alignment: .leading, spacing: 6) {
                        Eyebrow("Give yourself permission", color: Palette.cobalt, size: 10)
                        Text(permission)
                            .font(Typeface.permission(16))
                            .foregroundStyle(Palette.navy)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(.white, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.rule, lineWidth: 1))
                }

                if let upgrade = task.upgrade {
                    VStack(alignment: .leading, spacing: 10) {
                        Line()
                            .stroke(style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                            .foregroundStyle(Palette.skyMid)
                            .frame(height: 1)
                        (Text("Optional upgrade: ").font(Typeface.body(14, medium: true))
                         + Text("\(upgrade) Totally skippable."))
                            .font(Typeface.body(14))
                            .foregroundStyle(Palette.gray)
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 6)
        }
        .background(Palette.paper)
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 16, topTrailingRadius: 16))
        .scallopedBottom(Palette.paper)
        .padding(.bottom, 10)
        .accessibilityElement(children: .contain)
    }

    private func themeLine(_ theme: String) -> String {
        if let week = task.week { return "Week \(week) · \(theme)" }
        return theme
    }
}

private struct StepNumber: View {
    let number: Int

    var body: some View {
        Text("\(number)")
            .font(Typeface.display(13, regular: true))
            .foregroundStyle(Palette.french)
            .frame(width: 26, height: 26)
            .overlay(Circle().stroke(Palette.french, lineWidth: 1))
            .accessibilityHidden(true)
    }
}

private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return p
    }
}

/// "Mark it done" + "Save for later" + the little cheer underneath.
struct TaskActions: View {
    let entry: DayEntry
    @Environment(ProgressStore.self) private var progress
    @State private var cheer = ""
    @State private var celebrate = 0

    private static let cheers = [
        "Beautifully done.", "Look at you go.", "One more thing off your plate.",
        "That's a win.", "Done and done.", "Your house thanks you.", "Fifteen minutes, well spent."
    ]

    var body: some View {
        let done = progress.isDone(entry)
        let saved = progress.isSaved(entry)
        VStack(spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                    progress.toggleDone(entry)
                }
                if progress.isDone(entry) {
                    cheer = Self.cheers.randomElement() ?? "Beautifully done."
                    celebrate += 1
                }
            } label: {
                HStack(spacing: 8) {
                    if done { Image(systemName: "checkmark") }
                    Text(done ? "Done" : "Mark it done")
                }
            }
            .buttonStyle(PrimaryButtonStyle(fill: done ? Palette.done : Palette.navy))
            .sensoryFeedback(.success, trigger: celebrate)

            if !done {
                Button(saved ? "Saved for later" : "Save for later") {
                    progress.toggleSaved(entry)
                }
                .buttonStyle(OutlineButtonStyle())
            }

            Text(done ? (cheer.isEmpty ? "Beautifully done." : cheer) : (saved ? "It's in My Days whenever you're ready." : " "))
                .font(Typeface.display(18))
                .foregroundStyle(done ? Palette.doneDeep : Palette.french)
                .multilineTextAlignment(.center)
                .padding(.top, 4)
                .contentTransition(.opacity)
        }
    }
}
