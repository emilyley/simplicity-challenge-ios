import SwiftUI

struct SeasonsView: View {
    @Environment(TaskLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @State private var openSeason: Season?

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        let current = library.calendar.season(for: progress.today)
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Eyebrow("Four seasons of simple")
                    Text("Made for every season.")
                        .font(Typeface.display(38))
                        .foregroundStyle(Palette.navy)
                    Text("Every task is matched to the time of year, so it's useful the day you get it.")
                        .font(Typeface.body(16))
                        .foregroundStyle(Palette.inkSoft)
                }

                if AppConfig.calendarStyle == .yearRoundWithDrops {
                    DropsSection()
                }

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Season.allCases) { season in
                        Button { openSeason = season } label: {
                            SeasonCard(season: season, isNow: season == current)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 32)
        }
        .background(Palette.sky)
        .sheet(item: $openSeason) { season in
            SeasonSheet(season: season)
        }
    }
}

/// Colors match the site: navy, carolina, soft green, cobalt.
struct SeasonCard: View {
    let season: Season
    let isNow: Bool

    private struct Style {
        let fill: Color
        let text: Color
        let theme: Color
        let soft: Color
    }

    private var style: Style {
        switch season {
        case .winter: Style(fill: Palette.navy, text: Color.white, theme: Palette.carolina, soft: Palette.onNavySoft)
        case .spring: Style(fill: Palette.carolina, text: Palette.navy, theme: Palette.cobalt, soft: Palette.navy)
        case .summer: Style(fill: Palette.doneSoft, text: Palette.navy, theme: Palette.doneDeep, soft: Palette.navy)
        case .fall: Style(fill: Palette.cobalt, text: Color.white, theme: Palette.carolina, soft: Palette.onNavySoft)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Eyebrow(season.months, color: style.soft, size: 10)
                Spacer()
                if isNow {
                    Text("NOW")
                        .font(Typeface.label(9))
                        .tracking(1.8)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Palette.gold, in: Capsule())
                }
            }
            Spacer(minLength: 30)
            Text(season.name)
                .font(Typeface.display(32))
                .foregroundStyle(style.text)
            Text(season.theme)
                .font(Typeface.hand(24))
                .foregroundStyle(style.theme)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 180, alignment: .leading)
        .background(style.fill, in: RoundedRectangle(cornerRadius: 4))
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(season == .summer ? Palette.rule : .clear, lineWidth: 1))
    }
}

struct DropsSection: View {
    @Environment(TaskLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        let active = library.calendar.drop(on: progress.today)
        VStack(alignment: .leading, spacing: 10) {
            Eyebrow("Classic challenge drops", color: Palette.gold)
            ForEach(ChallengeDrop.all) { drop in
                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(drop.name)
                            .font(Typeface.display(22))
                            .foregroundStyle(Palette.navy)
                        Text(drop.blurb)
                            .font(Typeface.body(14))
                            .foregroundStyle(Palette.inkSoft)
                    }
                    Spacer()
                    Text(active?.drop.id == drop.id ? "LIVE" : "\(drop.length) DAYS")
                        .font(Typeface.label(9))
                        .tracking(1.6)
                        .foregroundStyle(active?.drop.id == drop.id ? .white : Palette.navy)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(active?.drop.id == drop.id ? Palette.gold : Palette.sky, in: Capsule())
                }
                .padding(16)
                .background(.white, in: RoundedRectangle(cornerRadius: 4))
            }
        }
    }
}

struct SeasonSheet: View {
    let season: Season
    @Environment(TaskLibrary.self) private var library

    var body: some View {
        let tasks = library.calendar.allTasks(for: season)
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Eyebrow(season.months)
                Text("\(season.name): \(season.theme)")
                    .font(Typeface.display(32))
                    .foregroundStyle(Palette.navy)
                Text(season.blurb)
                    .font(Typeface.body(15))
                    .foregroundStyle(Palette.inkSoft)
                    .padding(.bottom, 10)

                ForEach(Array(tasks.enumerated()), id: \.offset) { index, task in
                    if let theme = task.theme, index == 0 || tasks[index - 1].theme != theme {
                        Text(task.week.map { "Week \($0) · \(theme)" } ?? theme)
                            .font(Typeface.hand(24))
                            .foregroundStyle(Palette.cobalt)
                            .padding(.top, 16)
                    }
                    HStack(spacing: 14) {
                        Text(String(format: "%02d", index + 1))
                            .font(Typeface.display(18))
                            .foregroundStyle(Palette.french)
                            .monospacedDigit()
                            .frame(width: 34, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(task.title)
                                .font(Typeface.body(15, medium: true))
                                .foregroundStyle(Palette.navy)
                            Text("\(task.minutes) min · $0")
                                .font(Typeface.body(12))
                                .foregroundStyle(Palette.gray)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 9)
                    .overlay(alignment: .bottom) { Rectangle().fill(Palette.rule).frame(height: 1) }
                }

                Text("\(tasks.count) days this season.")
                    .font(Typeface.body(12))
                    .foregroundStyle(Palette.gray)
                    .padding(.top, 14)
            }
            .padding(20)
            .padding(.top, 10)
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(.white)
    }
}
