import StoreKit
import SwiftUI

/// Challenges (screen 12, approved Dec 9): optional 10-day packs, separate from the 365.
/// Cream cards with a solid bar on top in the pack's color and a star (outline = not started,
/// soft fill = in progress, solid = done). Navy Keep going, gold Start, outline Do it again.
struct ChallengesView: View {
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(AppRouter.self) private var router
    @Environment(SubscriptionManager.self) private var subscriptions
    @State private var path: [String] = []
    @State private var headerHeight: CGFloat = 0
    @State private var headerCollapsed = false
    /// The screen height with the full header, so tiles keep their size while it shrinks.
    @State private var fullViewport: CGFloat = 0

    /// Bonuses come with the membership, free week included (Dec 18).
    private var locked: Bool { !subscriptions.isSubscribed }

    /// Four rows of tiles fill the first screen exactly.
    private func tileHeight(_ viewport: CGFloat) -> CGFloat {
        let room = viewport - 22 - headerHeight - 14 - 12 - 3 * 12
        return max(104, floor(room / 4))
    }

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 0) {
            ScallopHeader(date: progress.today, collapsed: headerCollapsed)   // on every tab (Emily, Dec 17)
            // Bonuses is the one tab that scrolls (Brady and Emily, Dec 18): 8 rounds fill the
            // first screen, 4 more below, and the tiles always run to the bottom.
            GeometryReader { geo in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        TabHeader(title: "Bonus Rounds")   // the tab bar still says Bonuses (Emily, Dec 18)
                        Text("What do you need today?")
                            .font(Typeface.body(15))
                            .foregroundStyle(Palette.inkSoft)
                            .padding(.top, 12)
                        if locked {
                            BonusLockLine().padding(.top, 14)
                        }
                    }
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }

                    // The in-season round leads, full width with its tag (Emily, Dec 18: "beefy").
                    let featured = library.challenges.first { $0.isInSeason(on: progress.today) }
                    let tileH = tileHeight(headerCollapsed && fullViewport > 0 ? fullViewport : geo.size.height)
                    VStack(spacing: 12) {
                        if let featured {
                            BonusTile(challenge: featured, height: tileH + 8, locked: locked, wide: true) {
                                if locked { router.showPaywall = true } else { path.append(featured.id) }
                            }
                        }
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            ForEach(library.challenges.filter { $0.id != featured?.id }) { challenge in
                                BonusTile(challenge: challenge, height: tileH, locked: locked) {
                                    if locked { router.showPaywall = true } else { path.append(challenge.id) }
                                }
                            }
                        }
                    }
                    .padding(.top, 14)
                }
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 22)   // same space under the scallop as Today (Emily, Dec 17)
                .padding(.bottom, 12)
            }
            .collapsesHeader($headerCollapsed)
            .onChange(of: geo.size.height, initial: true) { _, h in if !headerCollapsed { fullViewport = h } }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            }
            }
            .background(Color.white)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: String.self) { id in
                ChallengeDetailView(challengeID: id)
            }
        }
        // A pack sticker tapped on Me opens that pack here.
        .onChange(of: router.bonusesHome) { _, _ in path = [] }
        .onChange(of: router.openChallengeID) { _, id in
            guard let id else { return }
            path = [id]
            router.openChallengeID = nil
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ challenges: [Challenge]) -> some View {
        if !challenges.isEmpty {
            Eyebrow(title)
                .padding(.top, 22)
                .padding(.bottom, 12)
            VStack(spacing: 14) {
                ForEach(challenges) { challenge in
                    ChallengeCard(challenge: challenge) { path.append(challenge.id) }
                }
            }
        }
    }
}

/// A pack card: solid in the round's own color with white text (Emily, Dec 15), a white stripe ribbon, our flag, the name in Figtree
/// Bold caps like the task cards, one line, and its button (Emily, Dec 15).
struct ChallengeCard: View {
    let challenge: Challenge
    var open: () -> Void
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        let done = progress.doneDays(in: challenge)
        let complete = progress.isComplete(challenge)
        let started = progress.isStarted(challenge) && !complete
        Button(action: open) {
            HStack(spacing: 14) {
                PackFlag(color: .white, state: complete ? .done : started ? .started : .notStarted, size: 22)
                VStack(alignment: .leading, spacing: 3) {   // name close to its line, not tight (Emily, Dec 15)
                    // Figtree Bold caps like the task cards, always one line (Emily, Dec 15).
                    Text(challenge.name.uppercased())
                        .font(Typeface.figtree(18, weight: .bold))
                        .tracking(0.7)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(subline(done: done, started: started, complete: complete))
                        .font(Typeface.body(14))
                        .foregroundStyle(.white.opacity(0.88))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    if started {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Rectangle().fill(.white.opacity(0.3))
                                Rectangle().fill(.white)
                                    .frame(width: geo.size.width * CGFloat(done) / CGFloat(max(1, challenge.days.count)))
                            }
                        }
                        .frame(height: 4)
                        .padding(.top, 4)
                    }
                }
                Spacer(minLength: 6)
                actionPill(started: started, complete: complete)
            }
            .padding(.leading, 16)
            .padding(.trailing, 18)
            .padding(.top, 23)       // roomy; the Bonus tab may scroll (Emily, Dec 15)
            .padding(.bottom, 17)
            .background(challenge.color, in: RoundedRectangle(cornerRadius: 4))
            .overlay(alignment: .top) { EqualStripes(color: .white.opacity(0.55)).frame(height: 8) }
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func actionPill(started: Bool, complete: Bool) -> some View {
        if complete {
            Button("Do it again") { progress.restart(challenge); open() }
                .buttonStyle(PillButtonStyle(fill: .white, outline: true))
        } else if started {
            Button("Keep going", action: open)
                .buttonStyle(PillButtonStyle(fill: .white, ink: challenge.color))
        } else {
            Button("Start") { progress.start(challenge); open() }
                .buttonStyle(PillButtonStyle(fill: .white, ink: challenge.color))
        }
    }

    /// "Together March 1–10, or anytime" (months spelled out).
    private func subline(done: Int, started: Bool, complete: Bool) -> String {
        if complete { return "Done · resets January 1" }
        if started { return "\(done) of \(challenge.days.count) done" }
        if challenge.anytime { return "\(challenge.days.count) quick tasks · \(challenge.totalMinutes == 60 ? "1 hour" : "anytime")" }
        let year = Calendar.current.component(.year, from: progress.today)
        let first = challenge.firstDate(year: year)
        let last = challenge.date(ofDay: challenge.days.count, year: year)
        let month = first.formatted(.dateTime.month(.wide))
        let d1 = Calendar.current.component(.day, from: first), d2 = Calendar.current.component(.day, from: last)
        // Say where the round stands, so nobody thinks they missed it (Dec 12).
        let today = Calendar.current.startOfDay(for: progress.today)
        if today >= Calendar.current.startOfDay(for: first) && today <= Calendar.current.startOfDay(for: last) {
            return "Happening now · join anytime"
        }
        if today > last {
            return "Ran \(month) \(d1)–\(d2) · start anytime"
        }
        return "Together \(month) \(d1)–\(d2), or anytime"
    }
}

/// The pack star: outline (not started), 30% fill (in progress), solid (done).
struct PackFlag: View {
    enum Phase { case notStarted, started, done }
    let color: Color
    let state: Phase
    var size: CGFloat = 22

    /// Our flag (the Bonus tab's ribbon): outline to start, a soft fill in progress, solid when done.
    var body: some View {
        ZStack {
            Image(systemName: "bookmark.fill")
                .foregroundStyle(state == .done ? color : state == .started ? color.opacity(0.3) : .clear)
            if state != .done {
                Image(systemName: "bookmark").foregroundStyle(color)
            }
        }
        .font(.system(size: size, weight: .light))
        .accessibilityLabel(state == .done ? "Done" : state == .started ? "In progress" : "Not started")
    }
}

/// A stripe ribbon: lines and gaps exactly the same width, snapped to whole device pixels.
struct EqualStripes: View {
    var color: Color
    @Environment(\.displayScale) private var scale
    var body: some View {
        Canvas { ctx, size in
            let line = max(2, (2 * scale).rounded()) / scale
            var x: CGFloat = 0
            while x < size.width {
                ctx.fill(Path(CGRect(x: x, y: 0, width: line, height: size.height)), with: .color(color))
                x += line * 2
            }
        }
    }
}

/// One pack (screen 13): back button, all 10 days open, any order. Day numbers in the pack
/// color; done days get a check, the rest a chevron.
struct ChallengeDetailView: View {
    let challengeID: String
    @Environment(ContentLibrary.self) private var library
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss
    @State private var openDay: TaskRef?
    @State private var detailCollapsed = false
    @State private var showComplete = false

    var body: some View {
        if let challenge = library.challenge(challengeID) {
            VStack(spacing: 0) {
            ScallopHeader(date: progress.today, collapsed: detailCollapsed)   // the whole app wears it (Emily, Dec 17)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    BackCircleButton { dismiss() }
                        .padding(.bottom, 18)
                    Eyebrow("\(challenge.days.count) tasks · \(progress.doneDays(in: challenge)) done", color: challenge.ink)   // tasks, not days: any order, any pace (Emily, Dec 18)
                    // Butler: a page title on white commands more than caps here (Emily, Dec 15).
                    Text(challenge.name)
                        .font(Typeface.display(34))
                        .foregroundStyle(Palette.navy)
                        .padding(.top, 6)
                    Text("\(challenge.blurb.prefix(1).uppercased() + challenge.blurb.dropFirst()). "
                         + (AppConfig.challengesOnlyOnTheirDates ? "One a day from \(progress.startText(challenge))." : "Any order, any pace."))
                        .font(Typeface.body(15))
                        .foregroundStyle(Palette.inkSoft)
                        .padding(.top, 12)   // a little air under the title (Emily, Dec 15)
                        .padding(.bottom, 10)
                    ForEach(1...max(1, challenge.days.count), id: \.self) { day in
                        let ref = progress.ref(challenge, day: day)
                        if progress.isOpen(challenge, day: day) {
                            TaskRow(ref: ref, number: day, done: progress.isDone(challenge, day: day), verticalPadding: 13.5,
                                    onCheck: {
                                        progress.start(challenge)
                                        progress.markDone(ref)
                                    }) {
                                progress.start(challenge)
                                openDay = ref
                            }
                        } else {
                            LockedDayRow(day: day, color: challenge.ink,
                                         opens: challenge.date(ofDay: day, year: Calendar.current.component(.year, from: progress.today)))
                        }
                    }
                }
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 22)   // back button clear of the scallop (Emily, Dec 18)
                .padding(.bottom, 24)
            }
            .contentMargins(.bottom, 90, for: .scrollContent)   // clear the tab bar
            .collapsesHeader($detailCollapsed)
            .scrollBounceBehavior(.basedOnSize)
            }
            .background(Color.white)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $openDay) { ref in
                TaskDetailSheet(ref: ref)
            }
            .onChange(of: progress.isComplete(challenge)) { _, complete in
                let key = progress.celebrationKey(challenge)
                guard complete, !progress.data.celebratedChallenges.contains(key) else { return }
                progress.update { $0.celebratedChallenges.append(key) }
                Task {
                    try? await Task.sleep(for: .milliseconds(600))   // let the task sheet close first
                    showComplete = true
                }
            }
            .sheet(isPresented: $showComplete) {
                ChallengeCompleteSheet(challengeID: challenge.id)
            }
        }
    }
}

/// A challenge day that hasn't reached its date yet (dates mode only).
struct LockedDayRow: View {
    let day: Int
    let color: Color
    let opens: Date

    var body: some View {
        HStack(spacing: 14) {
            Text(String(format: "%02d", day))
                .font(Typeface.display(22))
                .foregroundStyle(color.opacity(0.45))
                .frame(width: 30, alignment: .leading)
            Text("Opens \(opens.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()))")
                .font(Typeface.body(15))
                .foregroundStyle(Palette.gray)
            Spacer(minLength: 8)
            Image(systemName: "lock.fill")
                .font(.system(size: 12))
                .foregroundStyle(Palette.carolina)
        }
        .padding(.vertical, 12)
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.rule).frame(height: 1) }
    }
}

/// Finished all 10 (screen 14): the pack's sticker sticks down inside the confetti, one
/// tile, the treat-yourself coupon, Share, and a gold Close.
struct ChallengeCompleteSheet: View {
    let challengeID: String
    @State private var showShare = false
    @Environment(\.requestReview) private var requestReview
    @Environment(ContentLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        content
            .task {
                // A second rating moment: finishing a Bonus Round (Emily, Dec 18). Once per
                // app version; Apple also caps how often the pop-up can show.
                let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1"
                let key = "ratingAskedBonusForVersion"
                guard UserDefaults.standard.string(forKey: key) != version else { return }
                try? await Task.sleep(for: .seconds(2))
                UserDefaults.standard.set(version, forKey: key)
                requestReview()
            }
    }

    @ViewBuilder
    private var content: some View {
        if let challenge = library.challenge(challengeID) {
            VStack(spacing: 0) {
                ZStack {
                    ConfettiBurst().frame(width: 190, height: 122)
                    if let sticker = Sticker.forPack(challenge.id) {
                        StickDown { StickerView(sticker: sticker, earned: true, size: 88) }
                    }
                }
                .frame(height: 130)
                Eyebrow(challenge.name, color: Palette.goldInk)
                    .padding(.top, 12)
                Text("Done!")
                    .font(Typeface.display(Metrics.heroTitle))
                    .foregroundStyle(Palette.navy)
                    .multilineTextAlignment(.center)
                    .padding(.top, 14)
                CouponTicket {
                    openURL(AppConfig.challengeCouponURL.appTracked(campaign: "challenge-done", content: challenge.id))
                }
                .padding(.top, 28)
                Button("Share to Instagram Stories") { showShare = true }
                    .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 20)
                Button("Close") { dismiss() }
                    .buttonStyle(OutlineButtonStyle(color: Palette.goldInk, tall: true))
                    .padding(.top, 12)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 30)
            .presentationDragIndicator(.visible)
            .sheet(isPresented: $showShare) {
                ShareStorySheet(ref: .challenge(challenge.id, challenge.days.count), packName: challenge.name)
            }
        }
    }
}

/// The sticker drops in, turns straight and presses down onto the page.
struct StickDown<Content: View>: View {
    @ViewBuilder let content: Content
    @State private var down = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        content
            .scaleEffect(down ? 1 : 1.5)
            .rotationEffect(.degrees(down ? 0 : -14))
            .offset(y: down ? 0 : -18)
            .opacity(down ? 1 : 0)
            .onAppear {
                if reduceMotion { down = true; return }
                withAnimation(.spring(response: 0.5, dampingFraction: 0.68).delay(0.15)) { down = true }
            }
    }
}

/// The treat-yourself coupon: a notched ticket with a dashed perforation and a small Shop button.
struct CouponTicket: View {
    var shop: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("WE'RE SO PROUD OF YOU")
                    .font(Typeface.label(9.5))
                    .tracking(1.5)
                    .foregroundStyle(Palette.goldInk)
                Text("10% off")
                    .font(Typeface.display(30))
                    .foregroundStyle(Palette.navy)
                Text("CODE: \(AppConfig.challengeCouponCode)")
                    .font(Typeface.label(10))
                    .tracking(1.2)
                    .foregroundStyle(Palette.inkSoft)
                    .textSelection(.enabled)
            }
            .padding(.leading, 24)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            VLine()
                .stroke(.white, style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
                .frame(width: 2)
            Button("Shop", action: shop)
                .buttonStyle(PillButtonStyle(fill: Palette.brand))
                .padding(.leading, 16)
                .padding(.trailing, 22)
        }
        .fixedSize(horizontal: false, vertical: true)   // hug the words; the perforation line was stretching it
        .background(Palette.carolina.tint(0.22))
        .mask(TicketShape(notch: 10).fill(style: FillStyle(eoFill: true)))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("10% off, code \(AppConfig.challengeCouponCode)")
    }
}

/// A rectangle with a half-circle notch cut from the middle of each side.
struct TicketShape: Shape {
    var notch: CGFloat

    func path(in r: CGRect) -> Path {
        var p = Path(r)
        p.addEllipse(in: CGRect(x: r.minX - notch, y: r.midY - notch, width: notch * 2, height: notch * 2))
        p.addEllipse(in: CGRect(x: r.maxX - notch, y: r.midY - notch, width: notch * 2, height: notch * 2))
        return p
    }
}

/// A vertical line down the middle of its frame (the coupon's perforation).
struct VLine: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        return p
    }
}


/// A Bonus Round tile in the 2 × 3 grid (Emily, Dec 17): the round's color, the stripe ribbon,
/// its day-one sticker, the name in Figtree caps and one short status line.
struct BonusTile: View {
    let challenge: Challenge
    var height: CGFloat = 132
    var locked = false
    /// The in-season round, full width at the top.
    var wide = false
    var open: () -> Void
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        let done = progress.doneDays(in: challenge)
        let complete = progress.isComplete(challenge)
        let started = progress.isStarted(challenge) && !complete
        Button {
            if complete && !locked { progress.restart(challenge) }   // a finished round taps to go again
            open()
        } label: {
            VStack(spacing: 8) {
                // No sticker on the tile; each round's sticker lives on its task cards (Emily, Dec 18).
                Text(challenge.name.uppercased())
                    .font(Typeface.figtree(wide ? 19 : 15, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if started || complete {
                    Text(status(done: done, started: started, complete: complete))
                        .font(Typeface.figtree(10, weight: .bold))
                        .tracking(1.6)
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                } else {
                    // What the round is for, in lowercase on one line (Emily, Dec 18).
                    Text(Self.feeling[challenge.id] ?? status(done: done, started: started, complete: complete).lowercased())
                        .font(Typeface.figtree(wide ? 14 : 12.5, weight: .italic))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                if started {
                    // Inside the card in a tint of its color, never a white notch at the edge
                    // (Emily's phone, Dec 18: Summer Prep "2 of 10 done").
                    ZStack(alignment: .leading) {
                        Capsule().fill(.black.opacity(0.18))
                        Capsule().fill(.white.opacity(0.7))
                            .frame(width: 88 * CGFloat(done) / CGFloat(max(1, challenge.days.count)))
                    }
                    .frame(width: 88, height: 4)
                    .padding(.top, 1)
                }
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(challenge.color)
            .overlay(alignment: .top) { EqualStripes(color: .white.opacity(0.55)).frame(height: 6) }
            .overlay(alignment: .topLeading) {
                if inSeason {
                    Text("IN SEASON")
                        .font(Typeface.figtree(9, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(challenge.color)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(.white, in: Capsule())
                        .padding(.top, 14)
                        .padding(.leading, 10)
                }
            }
            .overlay(alignment: .topTrailing) {
                if locked {
                    Image(systemName: "lock")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.top, 14)
                        .padding(.trailing, 10)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(locked ? "Bonus Rounds come with your membership." : "")
    }

    /// A seasonal round during its month: Spring in March, Summer in June, Back to School in
    /// August, Holiday in December (Emily, Dec 18).
    private var inSeason: Bool { challenge.isInSeason(on: progress.today) }

    /// The sticker that stands for each round, from its own sheet (Emily, Dec 17): Spring's
    /// spray bottle, Summer's beach umbrella, Back to School's apple; the rest use day one.
    static let coverDay: [String: Int] = ["spring": 2, "summer": 5, "school": 9,
                                          "room": 2, "phone": 2, "closet": 5, "pantry": 6]   // hand-drawn covers (team, Dec 18)

    /// One line each, lowercase, no wrapping (Emily, Dec 18).
    static let feeling: [String: String] = [
        "sprint": "for when it's all too much",
        "car": "for when the car's a mess",
        "room": "for when you can't relax",
        "desk": "for when you can't think",
        "bag": "for when you can't find it",
        "phone": "for a calmer phone",
        "closet": "for nothing-to-wear days",
        "pantry": "for a pantry you can see",
        "spring": "for a fresh start",
        "summer": "for an easier summer",
        "school": "for a smoother fall",
        "holiday": "for when you want to enjoy the holidays",
    ]

    private func status(done: Int, started: Bool, complete: Bool) -> String {
        if complete { return "DONE · DO IT AGAIN" }
        if started { return "\(done) OF \(challenge.days.count) DONE" }
        if challenge.anytime { return "ANYTIME" }
        let year = Calendar.current.component(.year, from: progress.today)
        let first = challenge.firstDate(year: year)
        let last = challenge.date(ofDay: challenge.days.count, year: year)
        let today = Calendar.current.startOfDay(for: progress.today)
        if today >= Calendar.current.startOfDay(for: first) && today <= Calendar.current.startOfDay(for: last) { return "HAPPENING NOW" }
        // Rounds can always start early: "DEC 1 OR ANYTIME" (Emily, Dec 17).
        return "\(first.formatted(.dateTime.month(.abbreviated).day()).uppercased()) OR ANYTIME"
    }
}


/// For people without a membership (Dec 18): the rounds show, locked, with one way in.
struct BonusLockLine: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        HStack(spacing: 12) {
            Text("Bonus Rounds come with your\u{00A0}membership.")
                .font(Typeface.body(14))
                .foregroundStyle(Palette.navy)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
            Button("Become a member") { router.showPaywall = true }
                .buttonStyle(PillButtonStyle(fill: Palette.brand))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Palette.navyTint, in: RoundedRectangle(cornerRadius: 10))
    }
}


extension Challenge {
    /// True during a seasonal round's opening month (never for anytime rounds).
    func isInSeason(on day: Date) -> Bool {
        guard !anytime else { return false }
        let year = Calendar.current.component(.year, from: day)
        return Calendar.current.component(.month, from: firstDate(year: year)) == Calendar.current.component(.month, from: day)
    }
}
